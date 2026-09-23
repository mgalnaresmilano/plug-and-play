import { LightningElement, api, track } from 'lwc';
import { getOpportunityBrief } from 'c/pnpBriefData';
import { playEntrance, settleStatic, prefersReducedMotion } from 'c/pnpBriefMotion';

/**
 * Panel de oportunidad para la demo de Plug & Play.
 *
 * Todo lo que pinta es MOCK (viene de `c/pnpBriefData`), pero está cuadrado con
 * la oportunidad real 'S4G - AI CoE' y con las 18 actividades que crea
 * seedPnpS4GAiCoeActivities.apex, para que el panel y los related lists cuadren.
 */
export default class PnpOpportunityBrief extends LightningElement {
    // --- Config expuesta a App Builder ---
    @api cardTitle = 'Radar de oportunidad';
    @api hideDiagnosis = false;
    @api hideNextActions = false;
    @api hideRisks = false;
    @api hideStakeholders = false;
    @api hideChecklist = false;
    @api hideTimeline = false;

    // La record page lo inyecta. No se usa para leer datos: el panel es mock.
    @api recordId;

    @track data = getOpportunityBrief();

    _rendered = false;

    renderedCallback() {
        if (this._rendered) {
            return;
        }
        this._rendered = true;
        playEntrance(this.template);
    }

    // --- Derivadas para el template ---
    get showDiagnosis() {
        return !this.hideDiagnosis;
    }
    get showNextActions() {
        return !this.hideNextActions;
    }
    get showRisks() {
        return !this.hideRisks;
    }
    get showStakeholders() {
        return !this.hideStakeholders;
    }
    get showChecklist() {
        return !this.hideChecklist;
    }
    get showTimeline() {
        return !this.hideTimeline;
    }

    get recalculatedLabel() {
        return `${this.data.diagnosis.recalculated}% recalculado`;
    }

    get checklistProgress() {
        const done = this.data.checklist.filter((k) => k.state === 'done').length;
        return Math.round((done / this.data.checklist.length) * 100);
    }

    get checklistLabel() {
        const done = this.data.checklist.filter((k) => k.state === 'done').length;
        return `${done} de ${this.data.checklist.length} hitos cerrados`;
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

    handleActionClick(event) {
        const id = event.currentTarget.dataset.id;
        this.dispatchEvent(
            new CustomEvent('briefaction', {
                detail: { scope: 'opportunity', action: 'nextbest', id }
            })
        );
    }
}
