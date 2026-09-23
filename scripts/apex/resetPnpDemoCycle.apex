/*
 * Deja la quote de la demo Plug & Play lista para otro pase.
 *
 * Borra todo lo que cuelga del ciclo que dispara PnP_Contract_Signed_Automation
 * (fulfillment, factura, billing schedules, assets, pedido y contrato) para que
 * vuelva a aparecer el boton "Create Contract" en la quote y para que el
 * orquestador no reutilice el pedido anterior: PnP_ContractSignedOrchestrator es
 * idempotente y, si encuentra un pedido de esa quote, no crea otro.
 *
 * El orden de borrado es el que documenta RLM_AccountUtilities. Importa: el
 * pedido y el contrato no se pueden borrar mientras sobreviva cualquier
 * FulfillmentLineSourceRel, y un asset de bundle no se puede borrar mientras
 * tenga AssetRelationship con sus componentes.
 *
 * Cada borrado es tolerante a fallos para que un registro atascado no impida
 * limpiar el resto; lo que no se pueda borrar se reporta.
 */

Quote q = [
    SELECT Id, QuoteNumber, AccountId
    FROM Quote
    WHERE Name = 'Presupuesto AI CoE 2026'
      AND Opportunity.Name = 'S4G - AI CoE'
    LIMIT 1
];

Set<Id> orderIds = new Map<Id, Order>([SELECT Id FROM Order WHERE QuoteId = :q.Id]).keySet();
Set<Id> orderItemIds = new Map<Id, OrderItem>([
    SELECT Id FROM OrderItem WHERE OrderId IN :orderIds
]).keySet();
Set<Id> contractIds = new Map<Id, Contract>([SELECT Id FROM Contract WHERE SourceQuoteId = :q.Id]).keySet();
Set<Id> foIds = new Map<Id, FulfillmentOrder>([
    SELECT Id FROM FulfillmentOrder WHERE OrderId IN :orderIds
]).keySet();
Set<Id> foliIds = new Map<Id, FulfillmentOrderLineItem>([
    SELECT Id FROM FulfillmentOrderLineItem WHERE FulfillmentOrderId IN :foIds
]).keySet();

// Facturas alcanzables desde los billing schedules del pedido, mas las de la
// cuenta de la demo: un pase interrumpido a medias puede dejar la factura sin
// schedules que la referencien, y entonces por el primer camino no se alcanza.
Set<Id> scheduleIds = new Map<Id, BillingSchedule>([
    SELECT Id FROM BillingSchedule WHERE ReferenceEntityId IN :orderIds
]).keySet();
Set<Id> invoiceIds = new Set<Id>();
for (InvoiceLine il : [
    SELECT InvoiceId FROM InvoiceLine WHERE BillingScheduleId IN :scheduleIds AND InvoiceId != null
]) {
    invoiceIds.add(il.InvoiceId);
}
for (Invoice inv : [SELECT Id FROM Invoice WHERE BillingAccountId = :q.AccountId]) {
    invoiceIds.add(inv.Id);
}

// Assets generados por la activacion, via el puente AssetActionSource.
Set<Id> assetIds = new Set<Id>();
for (AssetActionSource aas : [
    SELECT AssetAction.AssetId
    FROM AssetActionSource
    WHERE ReferenceEntityItemId IN :orderItemIds
]) {
    if (aas.AssetAction.AssetId != null) {
        assetIds.add(aas.AssetAction.AssetId);
    }
}

// Una factura emitida es inmutable: la plataforma solo deja borrar Draft y
// Canceled, Status no es escribible y no hay accion estandar que la cancele.
// Se quedan en la org, pero no estorban: cuelgan del contrato del pase anterior,
// que si se borra, asi que no aparecen por el camino que recorre la demo.
List<Invoice> emitidas = [
    SELECT Id, InvoiceNumber FROM Invoice
    WHERE Id IN :invoiceIds AND Status NOT IN ('Draft', 'Canceled')
];
for (Invoice inv : emitidas) {
    invoiceIds.remove(inv.Id);
    System.debug('Invoice ' + inv.InvoiceNumber + ': emitida, se queda (no es borrable)');
}

// Un pedido activado no se borra: hay que devolverlo a Draft primero.
List<Order> activados = [SELECT Id, Status FROM Order WHERE Id IN :orderIds AND Status != 'Draft'];
if (!activados.isEmpty()) {
    for (Order o : activados) {
        o.Status = 'Draft';
    }
    Database.update(activados, false);
}

List<String> etiquetas = new List<String>{
    'FulfillmentLineSourceRel', 'FulfillmentStepSource', 'FulfillmentOrderLineItem',
    'FulfillmentOrder', 'Invoice', 'BillingSchedule', 'AssetRelationship', 'Asset',
    'Order', 'Contract'
};

Map<String, List<SObject>> porBorrar = new Map<String, List<SObject>>{
    'FulfillmentLineSourceRel' => [
        SELECT Id FROM FulfillmentLineSourceRel
        WHERE SourceLineItemId IN :orderItemIds OR FulfilmentOrderLineId IN :foliIds
    ],
    'FulfillmentStepSource' => [
        SELECT Id FROM FulfillmentStepSource WHERE SourceLineItemId IN :orderItemIds
    ],
    'FulfillmentOrderLineItem' => [SELECT Id FROM FulfillmentOrderLineItem WHERE Id IN :foliIds],
    'FulfillmentOrder' => [SELECT Id FROM FulfillmentOrder WHERE Id IN :foIds],
    'Invoice' => [SELECT Id FROM Invoice WHERE Id IN :invoiceIds],
    'BillingSchedule' => [SELECT Id FROM BillingSchedule WHERE Id IN :scheduleIds],
    'AssetRelationship' => [
        SELECT Id FROM AssetRelationship
        WHERE AssetId IN :assetIds OR RelatedAssetId IN :assetIds
    ],
    'Asset' => [SELECT Id FROM Asset WHERE Id IN :assetIds],
    'Order' => [SELECT Id FROM Order WHERE Id IN :orderIds],
    'Contract' => [SELECT Id FROM Contract WHERE Id IN :contractIds]
};

for (String etiqueta : etiquetas) {
    List<SObject> registros = porBorrar.get(etiqueta);
    if (registros.isEmpty()) {
        System.debug(etiqueta + ': nada que borrar');
        continue;
    }
    // Algunos objetos de facturacion dejan de ser borrables segun el estado en
    // que este el ciclo. Se avisa y se sigue: el borrado del pedido y del
    // contrato suele arrastrarlos, y si no, el siguiente pase lo reporta.
    if (!registros[0].getSObjectType().getDescribe().isDeletable()) {
        System.debug(LoggingLevel.WARN,
            etiqueta + ': la plataforma no permite borrarlo ahora (' + registros.size() + ' registros)');
        continue;
    }
    List<Database.DeleteResult> resultados = Database.delete(registros, false);
    Integer ok = 0;
    for (Integer i = 0; i < resultados.size(); i++) {
        if (resultados[i].isSuccess()) {
            ok++;
        } else {
            String motivo = '';
            for (Database.Error e : resultados[i].getErrors()) {
                motivo += e.getStatusCode() + ': ' + e.getMessage() + ' | ';
            }
            System.debug(LoggingLevel.WARN,
                etiqueta + ' ' + registros[i].Id + ' no se pudo borrar -> ' + motivo);
        }
    }
    System.debug(etiqueta + ': borrados ' + ok + ' de ' + registros.size());
}

System.debug('Quote ' + q.QuoteNumber + ' lista para otro pase de la demo');
