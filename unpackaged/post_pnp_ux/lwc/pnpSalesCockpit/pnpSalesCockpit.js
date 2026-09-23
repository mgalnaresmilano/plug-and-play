import { LightningElement, api, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { getCockpitData } from 'c/pnpCockpitData';
import PNP_LOGO from '@salesforce/resourceUrl/PnP_Logo';

const PERIOD_OPTIONS = [
    { label: 'Trimestre (QTD)', value: 'QTD' },
    { label: 'Año en curso (YTD)', value: 'YTD' },
    { label: 'Últimos 12 meses', value: 'L12M' }
];

const CURRENCY_OPTIONS = [
    { label: 'USD ($)', value: 'USD' },
    { label: 'EUR (\u20AC)', value: 'EUR' },
    { label: 'JPY (\u00A5)', value: 'JPY' }
];

export default class PnpSalesCockpit extends NavigationMixin(LightningElement) {
    // --- Config expuesta a App Builder ---
    @api cardTitle = 'Sales Cockpit';
    @api userGreeting = 'Nacho';
    @api defaultPeriod = 'YTD';
    @api defaultCurrency = 'USD';
    @api hideForecast = false;
    @api hideFunnel = false;
    @api hideServices = false;
    @api hideVertical = false;
    @api hideApprovals = false;
    @api hideRenewals = false;

    @track period = 'YTD';
    @track currency = 'USD';
    @track data;

    // Etapa del embudo cuyo desglose está abierto, o null si no hay ninguno.
    // Se guarda el id (y no el objeto) para que el panel se recalcule solo al
    // cambiar de divisa o de periodo mientras está abierto.
    @track openStageId = null;

    _rendered = false;
    _reduceMotion = false;
    updatedLabel = 'hace 2 min';
    logoUrl = PNP_LOGO;

    periodOptions = PERIOD_OPTIONS;
    currencyOptions = CURRENCY_OPTIONS;

    connectedCallback() {
        this.period = this.normalizePeriod(this.defaultPeriod);
        this.currency = this.normalizeCurrency(this.defaultCurrency);
        this._reduceMotion =
            typeof window !== 'undefined' &&
            window.matchMedia &&
            window.matchMedia('(prefers-reduced-motion: reduce)').matches;
        this.recompute();
    }

    renderedCallback() {
        if (this._rendered) {
            return;
        }
        this._rendered = true;
        this.playEntrance();
    }

    // --- Derivadas ---
    get greetingLine() {
        const hour = new Date().getHours();
        let salute = 'Buenos días';
        if (hour >= 14) {
            salute = 'Buenas tardes';
        }
        if (hour >= 21 || hour < 6) {
            salute = 'Buenas noches';
        }
        return `${salute}, ${this.userGreeting}`;
    }

    get showForecast() {
        return !this.hideForecast;
    }
    get showFunnel() {
        return !this.hideFunnel;
    }
    get showServices() {
        return !this.hideServices;
    }
    get showVertical() {
        return !this.hideVertical;
    }
    get showApprovals() {
        return !this.hideApprovals;
    }
    get showRenewals() {
        return !this.hideRenewals;
    }

    get drilldown() {
        if (!this.data || !this.openStageId) {
            return null;
        }
        const stage = this.data.funnel.find((f) => f.id === this.openStageId);
        return stage ? stage.drilldown : null;
    }

    get donutStyle() {
        return this.data ? `background:${this.data.vertical.gradient};` : '';
    }

    get forecastAttainmentLabel() {
        return this.data ? `${this.data.forecast.attainmentPct}% del objetivo` : '';
    }

    // --- Handlers ---
    handlePeriodChange(event) {
        this.period = event.detail.value;
        this.refreshWithAnimation();
    }

    handleCurrencyChange(event) {
        this.currency = event.detail.value;
        this.refreshWithAnimation();
    }

    handleRowClick(event) {
        const account = event.currentTarget.dataset.account;
        this.dispatchEvent(
            new CustomEvent('cockpitaction', {
                detail: { action: 'open', account }
            })
        );
    }

    // --- Desglose del embudo ---

    // Abre la etapa pinchada y muestra sus cuentas, de más a menos oportunidades.
    handleFunnelClick(event) {
        this.openStageId = event.currentTarget.dataset.stage;
    }

    handleCloseDrilldown() {
        this.openStageId = null;
    }

    // Evita que el clic dentro del panel lo cierre al burbujear hasta el fondo.
    handleModalClick(event) {
        event.stopPropagation();
    }

    // Navega al registro real. Las filas sin data-record-id no son navegables.
    handleOpenRecord(event) {
        event.stopPropagation();
        const recordId = event.currentTarget.dataset.recordId;
        if (!recordId) {
            return;
        }
        this.openStageId = null;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: { recordId, actionName: 'view' }
        });
    }

    // --- Core ---
    normalizePeriod(p) {
        return PERIOD_OPTIONS.some((o) => o.value === p) ? p : 'YTD';
    }

    normalizeCurrency(c) {
        return CURRENCY_OPTIONS.some((o) => o.value === c) ? c : 'USD';
    }

    recompute() {
        this.data = getCockpitData(this.period, this.currency);
    }

    refreshWithAnimation() {
        this.recompute();
        if (this._reduceMotion) {
            return;
        }
        // Deja que el DOM se actualice y relanza contadores + barras.
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        window.requestAnimationFrame(() => {
            this.animateCounters();
            this.replayBars();
        });
    }

    playEntrance() {
        if (this._reduceMotion) {
            this.markStatic();
            return;
        }
        this.animateCounters();
        this.replayBars();
    }

    markStatic() {
        const anim = this.template.querySelectorAll('[data-anim]');
        anim.forEach((el) => el.classList.add('is-visible'));
    }

    // Anima los números de KPI de 0 al valor destino con easing.
    animateCounters() {
        const nodes = this.template.querySelectorAll('[data-counter]');
        const duration = 900;
        nodes.forEach((node) => {
            const target = parseFloat(node.dataset.value || '0');
            const format = node.dataset.format || 'number';
            const start = performance.now();
            const step = (now) => {
                const t = Math.min(1, (now - start) / duration);
                const eased = 1 - Math.pow(1 - t, 3);
                node.textContent = this.formatCounter(target * eased, format, node);
                if (t < 1) {
                    // eslint-disable-next-line @lwc/lwc/no-async-operation
                    window.requestAnimationFrame(step);
                } else {
                    node.textContent = node.dataset.display;
                }
            };
            // eslint-disable-next-line @lwc/lwc/no-async-operation
            window.requestAnimationFrame(step);
        });
    }

    formatCounter(value, format, node) {
        const symbol = node.dataset.symbol || '';
        if (format === 'currency') {
            return symbol + this.compact(value);
        }
        if (format === 'percent') {
            return value.toFixed(1).replace(/\.0$/, '') + '%';
        }
        if (format === 'days') {
            return Math.round(value) + ' d';
        }
        return String(Math.round(value));
    }

    compact(v) {
        const abs = Math.abs(v);
        if (abs >= 1000000000) {
            return (v / 1000000000).toFixed(2).replace(/\.0+$/, '') + 'B';
        }
        if (abs >= 1000000) {
            return (v / 1000000).toFixed(2).replace(/\.0+$/, '') + 'M';
        }
        if (abs >= 1000) {
            return (v / 1000).toFixed(1).replace(/\.0+$/, '') + 'K';
        }
        return String(Math.round(v));
    }

    // Reinicia el ancho de las barras a 0 y las deja crecer vía transición CSS.
    replayBars() {
        const bars = this.template.querySelectorAll('[data-bar]');
        bars.forEach((bar) => {
            const target = bar.dataset.width;
            bar.style.width = '0%';
            // Fuerza un reflow (lectura de layout) para reiniciar la transición CSS.
            bar.getBoundingClientRect();
            // eslint-disable-next-line @lwc/lwc/no-async-operation
            window.requestAnimationFrame(() => {
                bar.style.width = target + '%';
            });
        });
    }
}
