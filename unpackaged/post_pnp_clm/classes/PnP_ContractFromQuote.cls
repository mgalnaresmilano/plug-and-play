/**
 * Rellena el contexto Plug & Play de un contrato recien creado desde la quote.
 *
 * El boton "Create Contract" de la quote es la accion nativa de Revenue Cloud,
 * asi que no se puede interceptar: el flow PnP_Contract_From_Quote dispara esta
 * clase cuando el contrato ya existe y trae SourceQuoteId informado.
 *
 * La clase NO genera el documento. Devuelve el templateId para que el flow llame
 * a la accion estandar createContractDocumentVersion, que es la unica via que
 * produce un ContractDocumentVersion valido para el viewer de CLM.
 */
public with sharing class PnP_ContractFromQuote {

    private static final String TEMPLATE_NAME = 'PlugAndPlay_Contract_Template';
    private static final String TEMPLATE_USAGE = 'Contract_Lifecycle_Management';

    public class Request {
        @InvocableVariable(required=true label='Contract Id')
        public Id contractId;
    }

    public class Result {
        @InvocableVariable(label='Contract Id')
        public Id contractId;

        @InvocableVariable(label='Template Id')
        public Id templateId;

        @InvocableVariable(label='Mensaje')
        public String message;
    }

    @InvocableMethod(
        label='Rellenar contexto Plug & Play del contrato'
        description='Copia los datos de la quote y la oportunidad al contrato y devuelve el template de contrato.'
        category='Plug and Play'
    )
    public static List<Result> apply(List<Request> requests) {
        Set<Id> contractIds = new Set<Id>();
        for (Request req : requests) {
            if (req.contractId != null) {
                contractIds.add(req.contractId);
            }
        }

        Map<Id, Contract> contracts = new Map<Id, Contract>([
            SELECT Id,
                   StartDate,
                   SourceQuoteId,
                   SourceQuote.QuoteNumber,
                   SourceQuote.TotalPrice,
                   SourceQuote.PnP_Membership_Term__c,
                   SourceQuote.PnP_Workshops_Included__c,
                   SourceQuote.PnP_Marketing_Hours__c,
                   SourceQuote.PnP_Event_Format__c,
                   SourceQuote.PnP_Kickoff_Date__c,
                   SourceQuote.PnP_Program_Manager__c,
                   SourceQuote.PnP_Discount_Approver__c,
                   SourceQuote.PnP_Discount_Rationale__c,
                   SourceQuote.Opportunity.Name,
                   SourceQuote.Opportunity.PnP_Executive_Sponsor__c,
                   SourceQuote.Opportunity.PnP_Business_Case__c
            FROM Contract
            WHERE Id IN :contractIds
        ]);

        Id templateId = findTemplateId();
        Map<Id, Date> inicioDeLineas = inicioDeLineasPorQuote(contracts.values());

        List<Contract> updates = new List<Contract>();
        List<Result> results = new List<Result>();

        for (Request req : requests) {
            Result res = new Result();
            res.contractId = req.contractId;
            res.templateId = templateId;

            Contract source = contracts.get(req.contractId);
            if (source == null || source.SourceQuoteId == null) {
                res.message = 'El contrato no procede de una quote: no se rellena el contexto.';
                results.add(res);
                continue;
            }

            updates.add(buildUpdate(source, inicioDeLineas.get(source.SourceQuoteId)));
            res.message = 'Contexto Plug & Play aplicado desde ' + source.SourceQuote.QuoteNumber + '.';
            results.add(res);
        }

        if (!updates.isEmpty()) {
            update updates;
        }
        return results;
    }

    /**
     * Fecha de inicio mas temprana de las lineas de cada quote.
     *
     * Es la que ancla el contrato: createOrderFromQuote rechaza el pedido si su
     * fecha de inicio (la de las lineas) es anterior a la del contrato, asi que
     * el contrato no puede empezar despues que los servicios que ampara.
     */
    private static Map<Id, Date> inicioDeLineasPorQuote(List<Contract> contracts) {
        Set<Id> quoteIds = new Set<Id>();
        for (Contract c : contracts) {
            if (c.SourceQuoteId != null) {
                quoteIds.add(c.SourceQuoteId);
            }
        }
        Map<Id, Date> inicios = new Map<Id, Date>();
        for (AggregateResult ar : [
            SELECT QuoteId quoteId, MIN(StartDate) inicio
            FROM QuoteLineItem
            WHERE QuoteId IN :quoteIds AND StartDate != null
            GROUP BY QuoteId
        ]) {
            inicios.put((Id) ar.get('quoteId'), (Date) ar.get('inicio'));
        }
        return inicios;
    }

    /** El estado se deja intacto: el contrato tiene que seguir en Draft. */
    private static Contract buildUpdate(Contract source, Date inicioDeLineas) {
        Quote q = source.SourceQuote;
        Integer months = monthsFromTerm(q.PnP_Membership_Term__c);
        Date anchor = inicioDeLineas != null ? inicioDeLineas : q.PnP_Kickoff_Date__c;

        Contract target = new Contract(Id = source.Id);
        target.PnP_Source_Quote_Number__c = q.QuoteNumber;
        target.PnP_Contract_Value__c = q.TotalPrice;
        target.PnP_Membership_Term__c = q.PnP_Membership_Term__c;
        target.PnP_Workshops_Included__c = q.PnP_Workshops_Included__c;
        target.PnP_Marketing_Hours__c = q.PnP_Marketing_Hours__c;
        target.PnP_Event_Format__c = q.PnP_Event_Format__c;
        target.PnP_Kickoff_Date__c = q.PnP_Kickoff_Date__c;
        target.PnP_Program_Manager__c = q.PnP_Program_Manager__c;
        target.PnP_Discount_Approver__c = q.PnP_Discount_Approver__c;
        target.PnP_Discount_Rationale__c = q.PnP_Discount_Rationale__c;

        if (q.Opportunity != null) {
            target.PnP_Opportunity_Name__c = q.Opportunity.Name;
            target.PnP_Executive_Sponsor__c = q.Opportunity.PnP_Executive_Sponsor__c;
            target.PnP_Business_Case__c = q.Opportunity.PnP_Business_Case__c;
        }

        // La quote de la demo no lleva StartDate, asi que la accion nativa crea el
        // contrato sin fecha de inicio y EndDate se queda vacia con ella. Se ancla
        // en el inicio de las lineas, y se adelanta si el contrato empezara mas
        // tarde que ellas, porque en ese caso createOrderFromQuote rechaza el
        // pedido con "Order Start Date can't be earlier than the contract's
        // start date".
        if (anchor != null && (source.StartDate == null || source.StartDate > anchor)) {
            target.StartDate = anchor;
        }

        if (months != null) {
            // EndDate es de solo lectura: Salesforce la calcula desde ContractTerm.
            target.ContractTerm = months;
            if (anchor != null) {
                target.PnP_Renewal_Date__c = anchor.addMonths(months).addDays(-1);
            }
        }
        return target;
    }

    /** Traduce la permanencia de la quote ("12 meses") al numero de meses. */
    private static Integer monthsFromTerm(String term) {
        if (String.isBlank(term)) {
            return null;
        }
        Matcher m = Pattern.compile('(\\d+)').matcher(term);
        return m.find() ? Integer.valueOf(m.group(1)) : null;
    }

    private static Id findTemplateId() {
        List<DocumentTemplate> templates = [
            SELECT Id
            FROM DocumentTemplate
            WHERE Name = :TEMPLATE_NAME
              AND UsageType = :TEMPLATE_USAGE
              AND IsActive = true
            ORDER BY LastModifiedDate DESC
            LIMIT 1
        ];
        return templates.isEmpty() ? null : templates[0].Id;
    }
}
