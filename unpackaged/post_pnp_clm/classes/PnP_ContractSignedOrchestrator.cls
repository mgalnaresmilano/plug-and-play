/**
 * Encadena el resto del ciclo de ingresos cuando el contrato Plug & Play pasa a
 * Signed: activa el pedido, activa el contrato y emite la factura nativa.
 *
 * El pedido lo crea el propio flow PnP_Contract_Signed_Automation con la accion
 * estandar createOrderFromQuote, que no esta disponible desde Apex via
 * Invocable.Action.createStandardAction. De ahi el reparto: el flow hace lo que
 * sabe hacer nativamente y esta clase se encarga de lo que un flow no puede,
 * que es esperar a procesos asincronos de la plataforma y llamar a ConnectApi.
 *
 * Va por Queueable encadenado porque al activar el pedido saltan
 * RLM_Submit_Order_on_Activation (que lo manda a DRO y assetiza) y
 * RLM_Order_to_Billing_Schedule_Flow (que crea los billing schedules), y la
 * factura no se puede emitir hasta que esos schedules existen. Cada paso se
 * reencola hasta que el anterior ha materializado su resultado.
 *
 * El encadenado solo cubre el caso rapido: son segundos, y la plataforma corta
 * la cadena a los cinco eslabones. Los billing schedules suelen tardar mas, y
 * ahi la espera la hace el camino programado del flow, que vuelve a llamar a
 * esta misma clase a los cinco minutos. Esperar desde Apex no es viable:
 * System.enqueueJob no admite retardo al encadenar desde otro Queueable, y la
 * via del job programado se descarto porque desde ese contexto el trabajo que
 * se encola nunca llega a correr.
 *
 * La activacion del pedido se hace con DML sobre Status y no con la accion
 * activateOrderAction porque es el camino que usa el resto del repo
 * (scripts/apex/activatePnpS4GOrders.apex y el harness de transacciones) y es el
 * que dispara los dos flows de arriba.
 */
public with sharing class PnP_ContractSignedOrchestrator implements Queueable, Database.AllowsCallouts {

    /** Estados de BillingSchedule que ya admiten facturacion. */
    private static final Set<String> BILLING_FACTURABLE = new Set<String>{
        'ReadyForInvoicing', 'CompletelyBilled'
    };

    /**
     * Sondeos maximos por paso de espera. Encadenar Queueables cuesta segundos,
     * no minutos, y la plataforma corta la cadena a los cinco eslabones, asi que
     * esto solo cubre el caso rapido. Lo que tarde mas lo recoge el camino
     * programado del flow.
     */
    @TestVisible
    private static final Integer MAX_SONDEOS = 3;

    private static final String PASO_ESPERAR_PEDIDO = 'EsperarPedido';
    private static final String PASO_ACTIVAR = 'Activar';
    private static final String PASO_FACTURAR = 'Facturar';

    private final Id contractId;
    private final String paso;
    private final Id orderId;
    private final Integer sondeo;

    public PnP_ContractSignedOrchestrator(Id contractId, Id orderId) {
        this(
            contractId,
            orderId == null ? PASO_ESPERAR_PEDIDO : PASO_ACTIVAR,
            orderId,
            0
        );
    }

    private PnP_ContractSignedOrchestrator(Id contractId, String paso, Id orderId, Integer sondeo) {
        this.contractId = contractId;
        this.paso = paso;
        this.orderId = orderId;
        this.sondeo = sondeo;
    }

    // ------------------------------------------------------------------
    // Entrada desde el flow
    // ------------------------------------------------------------------

    public class Request {
        @InvocableVariable(required=true label='Contract Id')
        public Id contractId;

        @InvocableVariable(label='Order Id' description='Pedido recien creado. Si viene vacio se busca por la quote de origen.')
        public Id orderId;
    }

    public class Result {
        @InvocableVariable(label='Mensaje')
        public String message;
    }

    @InvocableMethod(
        label='Arrancar el ciclo de ingresos del contrato firmado'
        description='Activa el pedido y el contrato, espera a los billing schedules y emite la factura nativa en Posted.'
        category='Plug and Play'
    )
    public static List<Result> start(List<Request> requests) {
        List<Result> resultados = new List<Result>();
        // Un unico enqueue: desde un contexto asincrono la plataforma solo
        // permite encolar un Queueable por transaccion.
        for (Integer i = 0; i < requests.size(); i++) {
            Result res = new Result();
            res.message = (i == 0)
                ? 'Ciclo de ingresos encolado.'
                : 'Ignorado: solo se procesa un contrato por transaccion.';
            resultados.add(res);
        }
        if (!requests.isEmpty() && requests[0].contractId != null && !Test.isRunningTest()) {
            System.enqueueJob(
                new PnP_ContractSignedOrchestrator(requests[0].contractId, requests[0].orderId)
            );
        }
        return resultados;
    }

    // ------------------------------------------------------------------
    // Maquina de estados
    // ------------------------------------------------------------------

    public void execute(QueueableContext contexto) {
        ejecutarPaso();
    }

    private void ejecutarPaso() {
        try {
            if (paso == PASO_ESPERAR_PEDIDO) {
                esperarPedido();
            } else if (paso == PASO_ACTIVAR) {
                activar();
            } else {
                facturar();
            }
        } catch (Exception e) {
            // El contrato ya esta firmado cuando corre esta cadena, asi que
            // dejar escapar el fallo solo produciria un correo al administrador
            // sin arreglar nada. Queda en el log para diagnostico.
            System.debug(LoggingLevel.ERROR,
                'PnP_ContractSignedOrchestrator fallo en ' + paso + ': ' + e.getMessage());
        }
    }

    /**
     * Paso 1: localiza el pedido de la quote de origen. Solo se llega aqui si el
     * flow no pudo pasar el id, porque createOrderFromQuote puede resolverse de
     * forma asincrona y devolver solo el identificador de la peticion.
     */
    private void esperarPedido() {
        List<Contract> contratos = [
            SELECT Id, SourceQuoteId
            FROM Contract
            WHERE Id = :contractId
            LIMIT 1
        ];
        if (contratos.isEmpty() || contratos[0].SourceQuoteId == null) {
            System.debug(LoggingLevel.WARN, 'El contrato no procede de una quote; no hay pedido que activar.');
            return;
        }

        Id pedido = pedidoDeQuote(contratos[0].SourceQuoteId);
        if (pedido != null) {
            encolar(PASO_ACTIVAR, pedido, 0);
        } else if (sondeo < MAX_SONDEOS) {
            encolar(PASO_ESPERAR_PEDIDO, null, sondeo + 1);
        } else {
            System.debug(LoggingLevel.WARN,
                'La quote ' + contratos[0].SourceQuoteId + ' no genero pedido tras ' + MAX_SONDEOS + ' sondeos.');
        }
    }

    /** Paso 2: activa pedido y contrato. La activacion del pedido dispara DRO, assets y billing. */
    private void activar() {
        List<Order> pedidos = [SELECT Id, Status FROM Order WHERE Id = :orderId LIMIT 1];
        if (!pedidos.isEmpty() && pedidos[0].Status != 'Activated') {
            update new Order(Id = orderId, Status = 'Activated');
        }

        List<Contract> contratos = [SELECT Id, Status FROM Contract WHERE Id = :contractId LIMIT 1];
        if (!contratos.isEmpty() && contratos[0].Status == 'Signed') {
            update new Contract(Id = contractId, Status = 'Activated');
        }

        encolar(PASO_FACTURAR, orderId, 0);
    }

    /** Paso 3: espera a los billing schedules y emite la factura en Posted. */
    private void facturar() {
        List<Id> facturables = new List<Id>();
        Boolean hayPendientes = false;
        for (BillingSchedule bs : [
            SELECT Id, Status
            FROM BillingSchedule
            WHERE ReferenceEntityId = :orderId
        ]) {
            if (BILLING_FACTURABLE.contains(bs.Status)) {
                facturables.add(bs.Id);
            } else if (bs.Status != 'Error') {
                hayPendientes = true;
            }
        }

        // Facturamos cuando ya no queda ninguno generandose, o en el ultimo
        // sondeo con lo que haya: mejor una factura parcial que ninguna.
        Boolean listo = !facturables.isEmpty() && (!hayPendientes || sondeo >= MAX_SONDEOS - 1);
        if (!listo) {
            if (sondeo < MAX_SONDEOS) {
                encolar(PASO_FACTURAR, orderId, sondeo + 1);
            } else {
                System.debug(LoggingLevel.WARN,
                    'Sin billing schedules facturables para el pedido ' + orderId +
                    ' tras ' + MAX_SONDEOS + ' sondeos.');
            }
            return;
        }

        // Idempotencia: si esos schedules ya tienen factura no generamos otra.
        List<InvoiceLine> yaFacturado = [
            SELECT Id
            FROM InvoiceLine
            WHERE BillingScheduleId IN :facturables AND InvoiceId != null
            LIMIT 1
        ];
        if (!yaFacturado.isEmpty()) {
            return;
        }

        emitir(facturables);
    }

    /**
     * Emite la factura. Va por @future(callout=true) porque a este paso se
     * puede llegar desde un job programado, y ahi la plataforma rechaza
     * ConnectApi.Billing.generateInvoices por contar como callout.
     */
    @future(callout=true)
    private static void emitir(List<Id> facturables) {
        // Una sola llamada con todos los schedules para que salga una factura
        // y no una por linea del pedido.
        String hoy = Datetime.now().formatGmt('yyyy-MM-dd');
        ConnectApi.InvoiceInputRepresentation peticion = new ConnectApi.InvoiceInputRepresentation();
        peticion.action = ConnectApi.InvoiceAction.Posted;
        peticion.billingScheduleIds = new List<String>();
        for (Id bsId : facturables) {
            peticion.billingScheduleIds.add(String.valueOf(bsId));
        }
        peticion.invoiceDate = hoy;
        peticion.targetDate = hoy;
        ConnectApi.Billing.generateInvoices(peticion);
    }

    // ------------------------------------------------------------------
    // Utilidades
    // ------------------------------------------------------------------

    private static Id pedidoDeQuote(Id quoteId) {
        List<Order> pedidos = [SELECT Id FROM Order WHERE QuoteId = :quoteId ORDER BY CreatedDate DESC LIMIT 1];
        return pedidos.isEmpty() ? null : pedidos[0].Id;
    }

    /** Encola el siguiente paso. */
    private void encolar(String siguiente, Id pedido, Integer proximoSondeo) {
        if (Test.isRunningTest()) {
            return;
        }
        System.enqueueJob(
            new PnP_ContractSignedOrchestrator(contractId, siguiente, pedido, proximoSondeo)
        );
    }
}
