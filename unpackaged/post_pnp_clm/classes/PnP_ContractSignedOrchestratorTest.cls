/**
 * Cobertura de PnP_ContractSignedOrchestrator.
 *
 * La cadena real depende de acciones nativas de Revenue Cloud
 * (createOrderFromQuote, el motor de billing y ConnectApi.Billing) que no son
 * ejercitables desde un test unitario, asi que aqui se cubre lo que si se puede:
 * la forma de Request/Result y el camino en el que el contrato no procede de una
 * quote y por tanto no hay pedido que crear. El bundle se despliega con
 * --test-level NoTestRun.
 */
@IsTest
private class PnP_ContractSignedOrchestratorTest {

    @IsTest
    static void noActivaNadaCuandoElContratoNoVieneDeQuote() {
        Account cuenta = new Account(Name = 'PnP Test Account');
        insert cuenta;

        Contract contrato = new Contract(
            AccountId = cuenta.Id,
            Status = 'Draft',
            StartDate = Date.today(),
            ContractTerm = 12
        );
        insert contrato;

        Test.startTest();
        new PnP_ContractSignedOrchestrator(contrato.Id, null).execute(null);
        Test.stopTest();

        System.assertEquals(
            0,
            [SELECT COUNT() FROM Order WHERE AccountId = :cuenta.Id],
            'Sin SourceQuoteId no hay pedido que activar'
        );
        System.assertEquals(
            'Draft',
            [SELECT Status FROM Contract WHERE Id = :contrato.Id].Status,
            'El contrato no se toca si no hay quote de origen'
        );
    }

    @IsTest
    static void encolaSoloElPrimerContratoDeLaPeticion() {
        PnP_ContractSignedOrchestrator.Request primero = new PnP_ContractSignedOrchestrator.Request();
        primero.contractId = contratoFicticio('001');
        PnP_ContractSignedOrchestrator.Request segundo = new PnP_ContractSignedOrchestrator.Request();
        segundo.contractId = contratoFicticio('002');

        Test.startTest();
        List<PnP_ContractSignedOrchestrator.Result> resultados =
            PnP_ContractSignedOrchestrator.start(
                new List<PnP_ContractSignedOrchestrator.Request>{ primero, segundo }
            );
        Test.stopTest();

        System.assertEquals(2, resultados.size(), 'Un resultado por peticion');
        System.assert(
            resultados[0].message.contains('encolado'),
            'El primero arranca la cadena: ' + resultados[0].message
        );
        System.assert(
            resultados[1].message.contains('Ignorado'),
            'Desde un contexto asincrono solo cabe un Queueable: ' + resultados[1].message
        );
    }

    @IsTest
    static void toleraPeticionesSinContrato() {
        PnP_ContractSignedOrchestrator.Request req = new PnP_ContractSignedOrchestrator.Request();

        Test.startTest();
        List<PnP_ContractSignedOrchestrator.Result> resultados =
            PnP_ContractSignedOrchestrator.start(
                new List<PnP_ContractSignedOrchestrator.Request>{ req }
            );
        Test.stopTest();

        System.assertEquals(1, resultados.size(), 'Devuelve un resultado aunque falte el id');
    }

    /** Id de contrato de 15 caracteres, sin tocar la base de datos. */
    private static Id contratoFicticio(String sufijo) {
        return Id.valueOf('800000000000' + sufijo);
    }
}
