/**
 * Cobertura de PnP_ContractFromQuote.
 *
 * El contrato de la demo lo crea la accion nativa createClmContract, que no es
 * ejercitable desde un test unitario, asi que aqui se cubre lo que si se puede:
 * la forma de Request/Result y el camino en el que el contrato no procede de una
 * quote. El bundle se despliega con --test-level NoTestRun.
 */
@IsTest
private class PnP_ContractFromQuoteTest {

    @IsTest
    static void devuelveMensajeCuandoElContratoNoVieneDeQuote() {
        Account account = new Account(Name = 'PnP Test Account');
        insert account;

        Contract contrato = new Contract(
            AccountId = account.Id,
            Status = 'Draft',
            StartDate = Date.today(),
            ContractTerm = 12
        );
        insert contrato;

        PnP_ContractFromQuote.Request req = new PnP_ContractFromQuote.Request();
        req.contractId = contrato.Id;

        Test.startTest();
        List<PnP_ContractFromQuote.Result> results =
            PnP_ContractFromQuote.apply(new List<PnP_ContractFromQuote.Request>{ req });
        Test.stopTest();

        System.assertEquals(1, results.size(), 'Se espera un resultado por peticion');
        System.assertEquals(contrato.Id, results[0].contractId, 'Devuelve el contrato recibido');
        System.assert(
            results[0].message.contains('no procede de una quote'),
            'Sin SourceQuoteId no se rellena el contexto: ' + results[0].message
        );

        Contract sinTocar = [SELECT Status, PnP_Source_Quote_Number__c FROM Contract WHERE Id = :contrato.Id];
        System.assertEquals('Draft', sinTocar.Status, 'El estado se queda en Draft');
        System.assertEquals(null, sinTocar.PnP_Source_Quote_Number__c, 'No se rellena nada');
    }

    @IsTest
    static void ignoraPeticionesSinContrato() {
        PnP_ContractFromQuote.Request req = new PnP_ContractFromQuote.Request();

        Test.startTest();
        List<PnP_ContractFromQuote.Result> results =
            PnP_ContractFromQuote.apply(new List<PnP_ContractFromQuote.Request>{ req });
        Test.stopTest();

        System.assertEquals(1, results.size(), 'Devuelve un resultado aunque falte el id');
        System.assertEquals(null, results[0].contractId, 'Sin contrato no hay id de salida');
    }
}
