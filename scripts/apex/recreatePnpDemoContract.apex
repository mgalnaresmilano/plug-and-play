// Recrea el contrato de la demo desde la quote "Presupuesto AI CoE 2026".
//
// Reproduce exactamente lo que hace el boton nativo "Create Contract" de la
// quote: invoca la accion estandar createClmContract. Sirve para probar el flow
// PnP_Contract_From_Quote sin tener que pasar por la UI.
//
// Borra antes cualquier contrato que ya cuelgue de esa quote, porque Revenue
// Cloud no deja contratar dos veces el mismo presupuesto.

Quote q = [
    SELECT Id, QuoteNumber
    FROM Quote
    WHERE Name = 'Presupuesto AI CoE 2026'
      AND Opportunity.Name = 'S4G - AI CoE'
    LIMIT 1
];

List<Contract> previos = [SELECT Id, ContractNumber FROM Contract WHERE SourceQuoteId = :q.Id];
if (!previos.isEmpty()) {
    // Los ContractDocumentVersion se borran en cascada con el contrato.
    delete previos;
    System.debug('Contratos borrados: ' + previos.size());
}

Invocable.Action accion = Invocable.Action.createStandardAction('createClmContract');
accion.setInvocationParameter('sourceRecordId', String.valueOf(q.Id));
accion.setInvocationParameter('contractRecordType', 'ContractLifecycleManagement');
accion.setInvocationParameter('isCreateContractDocument', false);

List<Invocable.Action.Result> res = accion.invoke();
if (res.isEmpty() || !res.get(0).isSuccess()) {
    String detalle = res.isEmpty() ? 'sin respuesta' : String.valueOf(res.get(0).getErrors());
    throw new CalloutException('createClmContract fallo: ' + detalle);
}
System.debug('Contrato creado desde ' + q.QuoteNumber + ': ' + res.get(0).getOutputParameters());
