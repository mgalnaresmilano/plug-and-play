/**
 * Controlador del LWC rlmQuoteApprovalBanner (demo Plug & Play).
 *
 * Expone al banner la información de aprobación de una Quote y permite lanzar el
 * "Submit for Approval" replicando lo que hace la quick action estándar
 * (flow RLM_Quote_Approval_Comments -> RLM_AA_Submit_Approval).
 *
 * El nivel se lee del mismo campo roll-up que usa el flow de aprobación
 * (Quote.RLM_Approval_Level__c = MAX de QuoteLineItem.RLM_Approval_Level_Calc__c),
 * así el banner y la orquestación nunca se contradicen.
 */
public with sharing class RLM_QuoteApprovalController {

    // OJO con la dualidad del campo Percent QuoteLineItem.Discount: en Apex/SOQL
    // devuelve el número entero (15 para un 15%), mientras que en la fórmula
    // RLM_Approval_Level_Calc__c se trata como fracción (0.15). Aquí, en Apex,
    // 100 == 100% (componente de bundle) y el valor ya está en escala de %.
    private static final Decimal BUNDLE_GUARD = 100; // >= 100% -> componente de bundle, se ignora

    public class ApprovalInfo {
        @AuraEnabled public Integer approvalLevel;      // 0, 1, 2 (3 = VP, no usado en demo)
        @AuraEnabled public String  status;            // RLM_Approval_Status__c: '', Pending, Approved, Rejected
        @AuraEnabled public Decimal maxDiscountPercent; // mayor descuento de línea, en %, ignorando componentes al 100%
        @AuraEnabled public Boolean needsApproval;      // approvalLevel > 0
        @AuraEnabled public String  approverText;      // "Manager" / "Manager y Director"
    }

    @AuraEnabled(cacheable=true)
    public static ApprovalInfo getApprovalInfo(Id quoteId) {
        ApprovalInfo info = new ApprovalInfo();

        Quote q = [
            SELECT Id, RLM_Approval_Level__c, RLM_Approval_Status__c
            FROM Quote
            WHERE Id = :quoteId
            WITH USER_MODE
            LIMIT 1
        ];

        info.approvalLevel = (q.RLM_Approval_Level__c == null)
            ? 0
            : Integer.valueOf(q.RLM_Approval_Level__c);
        info.status = (q.RLM_Approval_Status__c == null) ? '' : q.RLM_Approval_Status__c;
        info.needsApproval = info.approvalLevel > 0;

        // Mayor descuento de línea (ya en % en Apex), ignorando componentes de bundle al 100%.
        Decimal maxDiscount = 0;
        for (AggregateResult ar : [
            SELECT MAX(Discount) maxDisc
            FROM QuoteLineItem
            WHERE QuoteId = :quoteId AND Discount < :BUNDLE_GUARD
            WITH USER_MODE
        ]) {
            Object v = ar.get('maxDisc');
            if (v != null) {
                maxDiscount = (Decimal) v;
            }
        }
        info.maxDiscountPercent = maxDiscount.setScale(0);

        if (info.approvalLevel >= 2) {
            info.approverText = 'Manager y Director';
        } else if (info.approvalLevel == 1) {
            info.approverText = 'Manager';
        } else {
            info.approverText = '';
        }

        return info;
    }

    @AuraEnabled
    public static void submitForApproval(Id quoteId, String comments) {
        Quote q = [
            SELECT Id, RLM_Approval_Level__c
            FROM Quote
            WHERE Id = :quoteId
            WITH USER_MODE
            LIMIT 1
        ];

        RLM_AA_Submit_Approval.svcParameter p = new RLM_AA_Submit_Approval.svcParameter();
        p.flowName = 'RLM_Quote_Smart_Approval';
        p.recordId = quoteId;
        p.approvalLevel = String.valueOf(q.RLM_Approval_Level__c);
        p.comments = comments;

        RLM_AA_Submit_Approval.callFlow(
            new List<RLM_AA_Submit_Approval.svcParameter>{ p }
        );
    }
}
