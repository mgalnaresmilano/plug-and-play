import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, getRecordNotifyChange } from 'lightning/uiRecordApi';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

import LEVEL_FIELD from '@salesforce/schema/Quote.RLM_Approval_Level__c';
import STATUS_FIELD from '@salesforce/schema/Quote.RLM_Approval_Status__c';

import getApprovalInfo from '@salesforce/apex/RLM_QuoteApprovalController.getApprovalInfo';
import submitForApproval from '@salesforce/apex/RLM_QuoteApprovalController.submitForApproval';

const FIELDS = [LEVEL_FIELD, STATUS_FIELD];

export default class RlmQuoteApprovalBanner extends LightningElement {
    @api recordId;

    @track info = { approvalLevel: 0, status: '', maxDiscountPercent: 0, approverText: '' };
    submitting = false;
    _wiredInfo;

    // Reactividad: cuando cambia el descuento de línea y se recalcula el roll-up
    // Quote.RLM_Approval_Level__c, LDS refresca este wire y con él el banner.
    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    wiredQuote() {
        // La fuente de verdad de nivel/estado/%/aprobadores es el Apex (una sola
        // consulta). El wire de getRecord solo actúa de disparador de refresco.
        if (this._wiredInfo) {
            refreshApex(this._wiredInfo);
        }
    }

    @wire(getApprovalInfo, { quoteId: '$recordId' })
    wiredApproval(result) {
        this._wiredInfo = result;
        if (result.data) {
            this.info = result.data;
        }
    }

    // --- Estado visual derivado --------------------------------------------------
    get isPending() {
        return this.info.status === 'Pending';
    }
    get isApproved() {
        return this.info.status === 'Approved';
    }
    get isRejected() {
        return this.info.status === 'Rejected';
    }
    get needsSubmit() {
        // Requiere aprobación y todavía no se ha sometido.
        return this.info.needsApproval && !this.info.status;
    }
    get showBanner() {
        return this.needsSubmit || this.isPending || this.isApproved || this.isRejected;
    }

    get containerClass() {
        let theme = 'slds-theme_warning';
        if (this.isPending) theme = 'slds-theme_info';
        else if (this.isApproved) theme = 'slds-theme_success';
        else if (this.isRejected) theme = 'slds-theme_error';
        return `slds-scoped-notification slds-media slds-media_center ${theme} slds-var-m-around_x-small`;
    }

    get iconName() {
        if (this.isPending) return 'utility:clock';
        if (this.isApproved) return 'utility:success';
        if (this.isRejected) return 'utility:error';
        return 'utility:warning';
    }

    get title() {
        if (this.isPending) return 'Pendiente de aprobación';
        if (this.isApproved) return 'Descuento aprobado';
        if (this.isRejected) return 'Descuento rechazado';
        return 'Necesita aprobación';
    }

    get message() {
        if (this.isPending) {
            return 'La quote está en aprobación. Revísala en la pestaña Approvals para aprobarla o rechazarla.';
        }
        if (this.isApproved) {
            return 'El descuento ha sido aprobado. Ya puedes continuar con la quote.';
        }
        if (this.isRejected) {
            return 'El descuento ha sido rechazado. Ajusta el descuento y vuelve a someterlo.';
        }
        const pct = this.info.maxDiscountPercent;
        const who = this.info.approverText || 'Manager';
        return `El descuento del ${pct}% supera el umbral del 10%. Requiere aprobación de ${who}. Pulsa "Submit for Approval".`;
    }

    // --- Acción ------------------------------------------------------------------
    async handleSubmit() {
        this.submitting = true;
        try {
            await submitForApproval({ quoteId: this.recordId, comments: 'Sometido desde el banner de aprobación' });
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Enviado a aprobación',
                    message: 'La quote se ha sometido correctamente y ha quedado en Pending.',
                    variant: 'success'
                })
            );
            // Refrescar LDS (para el highlights) y el propio banner.
            getRecordNotifyChange([{ recordId: this.recordId }]);
            if (this._wiredInfo) {
                await refreshApex(this._wiredInfo);
            }
        } catch (error) {
            const msg =
                (error && error.body && error.body.message) ||
                (error && error.message) ||
                'No se ha podido someter la quote.';
            this.dispatchEvent(
                new ShowToastEvent({ title: 'Error al someter', message: msg, variant: 'error' })
            );
        } finally {
            this.submitting = false;
        }
    }
}
