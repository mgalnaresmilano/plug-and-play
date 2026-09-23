/**
 * pnpBriefMotion — Motor de animación compartido por los paneles de la demo.
 *
 * Replica el comportamiento de `pnpSalesCockpit` (contadores que suben desde 0
 * y barras que crecen con transición CSS) para que los dos paneles nuevos
 * se muevan exactamente igual, sin duplicar el código en cada componente.
 *
 * Contrato con los templates:
 *  - `[data-counter]` con `data-value`, `data-display`, `data-format` y
 *    opcionalmente `data-symbol` -> número animado.
 *  - `[data-bar]` con `data-width` (porcentaje sin unidad) -> barra que crece.
 */

const DURATION = 900;

/**
 * Indica si el usuario ha pedido reducir el movimiento en su sistema operativo.
 * @returns {boolean} true si hay que desactivar las animaciones.
 */
export function prefersReducedMotion() {
    return (
        typeof window !== 'undefined' &&
        Boolean(window.matchMedia) &&
        window.matchMedia('(prefers-reduced-motion: reduce)').matches
    );
}

/**
 * Deja los elementos animables en su estado final, sin transición.
 * @param {ShadowRoot} template this.template del componente que llama.
 */
export function settleStatic(template) {
    template.querySelectorAll('[data-counter]').forEach((node) => {
        node.textContent = node.dataset.display;
    });
    template.querySelectorAll('[data-bar]').forEach((bar) => {
        bar.style.width = bar.dataset.width + '%';
    });
}

/**
 * Lanza contadores y barras. Si el usuario pidió menos movimiento, pinta el
 * estado final directamente.
 * @param {ShadowRoot} template this.template del componente que llama.
 */
export function playEntrance(template) {
    if (prefersReducedMotion()) {
        settleStatic(template);
        return;
    }
    animateCounters(template);
    replayBars(template);
}

/**
 * Anima los números de KPI de 0 al valor destino con easing cúbico.
 * @param {ShadowRoot} template this.template del componente que llama.
 */
export function animateCounters(template) {
    template.querySelectorAll('[data-counter]').forEach((node) => {
        const target = parseFloat(node.dataset.value || '0');
        const format = node.dataset.format || 'number';
        const symbol = node.dataset.symbol || '';
        const start = performance.now();
        const step = (now) => {
            const t = Math.min(1, (now - start) / DURATION);
            const eased = 1 - Math.pow(1 - t, 3);
            node.textContent = formatCounter(target * eased, format, symbol);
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

/**
 * Reinicia el ancho de las barras a 0 y las deja crecer vía transición CSS.
 * @param {ShadowRoot} template this.template del componente que llama.
 */
export function replayBars(template) {
    template.querySelectorAll('[data-bar]').forEach((bar) => {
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

function formatCounter(value, format, symbol) {
    if (format === 'currency') {
        return symbol + compact(value);
    }
    if (format === 'percent') {
        return value.toFixed(1).replace(/\.0$/, '') + '%';
    }
    if (format === 'days') {
        return Math.round(value) + ' d';
    }
    return String(Math.round(value));
}

function compact(v) {
    const abs = Math.abs(v);
    if (abs >= 1000000) {
        return (v / 1000000).toFixed(2).replace(/\.0+$/, '') + 'M';
    }
    if (abs >= 1000) {
        return (v / 1000).toFixed(1).replace(/\.0$/, '') + 'K';
    }
    return String(Math.round(v));
}
