import { LightningElement, api, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { getAccountBrief } from 'c/pnpBriefData';
import { playEntrance, settleStatic, prefersReducedMotion } from 'c/pnpBriefMotion';

/**
 * Panel de cuenta para la demo de Plug & Play.
 *
 * Todo lo que pinta es MOCK (viene de `c/pnpBriefData`), pero está cuadrado con
 * los registros reales de la cuenta S4G para que coincida con los related lists
 * de la propia página de registro.
 */
export default class PnpAccountBrief extends NavigationMixin(LightningElement) {
    // --- Config expuesta a App Builder ---
    @api cardTitle = 'Radar de cuenta';
    @api hideSummary = false;
    @api hideSuggestions = false;
    @api hideContacts = false;
    @api hideRisks = false;
    @api hideTimeline = false;
    @api hideOpportunities = false;

    // La record page lo inyecta. No se usa para leer datos: el panel es mock.
    @api recordId;

    @track data = getAccountBrief();

    // Oportunidad cuya ficha está abierta, o null si no hay ninguna.
    @track openOppId = null;

    _rendered = false;

    renderedCallback() {
        if (this._rendered) {
            return;
        }
        this._rendered = true;
        playEntrance(this.template);
    }

    // --- Derivadas para el template ---
    get showSummary() {
        return !this.hideSummary;
    }
    get showSuggestions() {
        return !this.hideSuggestions;
    }
    get showContacts() {
        return !this.hideContacts;
    }
    get showRisks() {
        return !this.hideRisks;
    }
    get showTimeline() {
        return !this.hideTimeline;
    }
    get showOpportunities() {
        return !this.hideOpportunities;
    }

    get confidenceStyle() {
        return `width:${this.data.summary.confidence}%;`;
    }

    get oppDetail() {
        if (!this.openOppId) {
            return null;
        }
        const opp = this.data.opportunities.find((o) => o.id === this.openOppId);
        return opp ? opp.detail : null;
    }

    // --- Handlers ---

    // Relanza contadores y barras: da sensación de panel vivo al reanalizar.
    handleRefresh() {
        if (prefersReducedMotion()) {
            settleStatic(this.template);
            return;
        }
        playEntrance(this.template);
    }

    // --- Ficha de oportunidad ---

    handleOppClick(event) {
        this.openOppId = event.currentTarget.dataset.id;
    }

    handleCloseOpp() {
        this.openOppId = null;
    }

    // Evita que el clic dentro de la ficha la cierre al burbujear hasta el fondo.
    handleModalClick(event) {
        event.stopPropagation();
    }

    // Abre el registro real de la oportunidad para seguir la demo allí.
    handleOpenOpportunity(event) {
        event.stopPropagation();
        const recordId = event.currentTarget.dataset.recordId;
        if (!recordId) {
            return;
        }
        this.openOppId = null;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: { recordId, actionName: 'view' }
        });
    }

    handleSuggestionClick(event) {
        const id = event.currentTarget.dataset.id;
        this.dispatchEvent(
            new CustomEvent('briefaction', {
                detail: { scope: 'account', action: 'suggestion', id }
            })
        );
    }
}
