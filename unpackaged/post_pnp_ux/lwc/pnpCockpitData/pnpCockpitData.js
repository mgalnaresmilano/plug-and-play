/**
 * pnpCockpitData — Datos MOCK para el dashboard de la home page de Plug & Play.
 *
 * NO hay backend: todos los valores son constantes de demo. Para ajustar las
 * cifras antes de una demo, edita SOLO este fichero. El componente
 * `pnpSalesCockpit` consume `getCockpitData(period, currency)`.
 *
 * Convención de escala:
 *  - Los valores base están expresados en USD y en modo "YTD".
 *  - `scalable: true`  -> el valor se multiplica por el factor de periodo.
 *  - `scalable: false` -> es una tasa/ratio/plazo y NO se escala por periodo.
 *  - La divisa reescala los importes (isCurrency) por su tipo de cambio.
 */

// ---------------------------------------------------------------------------
// Factores de escala (mock, deterministas)
// ---------------------------------------------------------------------------
const PERIOD_FACTORS = {
    QTD: 0.34,
    YTD: 1,
    L12M: 1.58
};

const CURRENCIES = {
    USD: { symbol: '$', rate: 1, decimals: 2, code: 'USD' },
    EUR: { symbol: '\u20AC', rate: 0.92, decimals: 2, code: 'EUR' },
    JPY: { symbol: '\u00A5', rate: 152, decimals: 0, code: 'JPY' }
};

// ---------------------------------------------------------------------------
// KPIs — 3 filas de 4 tarjetas
// ---------------------------------------------------------------------------
const KPIS = [
    // --- Fila 1: hero ---
    {
        id: 'pipeline',
        row: 'hero',
        label: 'Pipeline abierto',
        sublabel: 'Por vender (fuente única forecast)',
        icon: 'utility:opportunity',
        accent: '#2563eb',
        format: 'currency',
        base: 8450000,
        scalable: true,
        delta: 6.4,
        deltaDir: 'up',
        goodWhen: 'up',
        note: 'El CFO quiere que Salesforce sea la fuente del forecast (42:52).',
        spark: [58, 61, 60, 64, 67, 69, 72, 74, 79, 83, 81, 86]
    },
    {
        id: 'arr',
        row: 'hero',
        label: 'ARR contratado',
        sublabel: 'Memberships recurrentes 3 años',
        icon: 'utility:recurring_exception',
        accent: '#7c3aed',
        format: 'currency',
        base: 6200000,
        scalable: true,
        delta: 4.1,
        deltaDir: 'up',
        goodWhen: 'up',
        note: 'Negocio en torno a contratos con renovaciones (01:13).',
        spark: [40, 42, 44, 45, 48, 50, 52, 54, 55, 57, 60, 62]
    },
    {
        id: 'billed',
        row: 'hero',
        label: 'Facturado vs objetivo',
        sublabel: 'Progreso hacia el goal',
        icon: 'utility:moneybag',
        accent: '#0d9488',
        format: 'currency',
        base: 4780000,
        goal: 6000000,
        scalable: true,
        delta: 3.2,
        deltaDir: 'up',
        goodWhen: 'up',
        showProgress: true,
        note: 'Facturación nativa frente al alta manual de Invoice (R9).',
        spark: [30, 33, 36, 38, 41, 44, 46, 48, 51, 53, 56, 60]
    },
    {
        id: 'renewalsRisk',
        row: 'hero',
        label: 'Renovaciones en riesgo',
        sublabel: 'Próximos 90 días',
        icon: 'utility:warning',
        accent: '#d97706',
        format: 'currency',
        base: 1350000,
        countBase: 7,
        scalable: false,
        delta: 2,
        deltaDir: 'up',
        goodWhen: 'down',
        note: 'Contratos "en draft porque nadie lo movió" (50:35).',
        spark: [12, 14, 13, 15, 16, 15, 17, 18, 17, 19, 20, 21]
    },
    // --- Fila 2: gobierno comercial ---
    {
        id: 'avgDiscount',
        row: 'governance',
        label: 'Descuento medio',
        sublabel: 'Umbral aprobación 10% / 25%',
        icon: 'utility:percent',
        accent: '#db2777',
        format: 'percent',
        base: 12.4,
        scalable: false,
        threshold: [10, 25],
        delta: -1.8,
        deltaDir: 'down',
        goodWhen: 'down',
        note: 'Frente al 75,27% aplicado a mano en Innovation Framework (k033, R3).',
        spark: [22, 20, 19, 18, 16, 15, 14, 14, 13, 13, 12, 12]
    },
    {
        id: 'pendingApprovals',
        row: 'governance',
        label: 'Quotes por aprobar',
        sublabel: 'Antigüedad media 4,2 días',
        icon: 'utility:approval',
        accent: '#2563eb',
        format: 'number',
        base: 9,
        scalable: false,
        delta: -3,
        deltaDir: 'down',
        goodWhen: 'down',
        note: 'La Opp S4G acumuló 40 ciclos de aprobación (k034, R7).',
        spark: [18, 16, 15, 14, 13, 12, 11, 11, 10, 10, 9, 9]
    },
    {
        id: 'outOfPolicy',
        row: 'governance',
        label: 'Quotes fuera de política',
        sublabel: 'Descuento > umbral',
        icon: 'utility:shield',
        accent: '#dc2626',
        format: 'percent',
        base: 18,
        scalable: false,
        delta: -4.5,
        deltaDir: 'down',
        goodWhen: 'down',
        note: 'Precio gobernado por regla, no por criterio individual (R3).',
        spark: [31, 29, 27, 26, 24, 23, 22, 21, 20, 19, 18, 18]
    },
    {
        id: 'quoteToContract',
        row: 'governance',
        label: 'Ciclo Quote → Contrato',
        sublabel: 'Días de media',
        icon: 'utility:clock',
        accent: '#0d9488',
        format: 'days',
        base: 21,
        scalable: false,
        delta: -5,
        deltaDir: 'down',
        goodWhen: 'down',
        note: 'Contrato nativo desde el Quote con líneas de servicio (R8).',
        spark: [34, 32, 31, 29, 28, 27, 26, 25, 24, 23, 22, 21]
    },
    // --- Fila 3: delivery y cash ---
    {
        id: 'milestonesPending',
        row: 'delivery',
        label: 'Milestones por confirmar',
        sublabel: 'Bloquean $920K de factura',
        icon: 'utility:milestone',
        accent: '#d97706',
        format: 'number',
        base: 6,
        blockedAmount: 920000,
        scalable: false,
        delta: 2,
        deltaDir: 'up',
        goodWhen: 'down',
        note: '"No es un to have, es un must have: si se cumple, facturamos" (44:34, R10).',
        spark: [3, 4, 4, 5, 5, 6, 6, 7, 6, 6, 6, 6]
    },
    {
        id: 'overdueInvoices',
        row: 'delivery',
        label: 'Facturas vencidas',
        sublabel: 'Pendientes de cobro',
        icon: 'utility:file',
        accent: '#dc2626',
        format: 'currency',
        base: 185000,
        countBase: 3,
        scalable: false,
        delta: -1,
        deltaDir: 'down',
        goodWhen: 'down',
        note: 'Financial Position nativo del Account (k104, R9).',
        spark: [26, 25, 24, 22, 21, 20, 19, 20, 19, 18, 18, 18]
    },
    {
        id: 'backlogUnbilled',
        row: 'delivery',
        label: 'Backlog no facturado',
        sublabel: 'Contratado pendiente de facturar',
        icon: 'utility:database',
        accent: '#7c3aed',
        format: 'currency',
        base: 3120000,
        scalable: true,
        delta: 1.5,
        deltaDir: 'up',
        goodWhen: 'neutral',
        note: 'Billing Schedule nativo sustituye a Segments custom (R9).',
        spark: [24, 26, 27, 28, 29, 30, 30, 31, 31, 32, 31, 31]
    },
    {
        id: 'configuratorAdoption',
        row: 'delivery',
        label: 'Adopción del configurador',
        sublabel: '% de quotes desde configurador',
        icon: 'utility:builder',
        accent: '#16a34a',
        format: 'percent',
        base: 64,
        scalable: false,
        delta: 11,
        deltaDir: 'up',
        goodWhen: 'up',
        note: 'Dato estructurado end-to-end para poder hacer forecast (R13).',
        spark: [28, 33, 38, 42, 46, 50, 53, 56, 58, 60, 62, 64]
    }
];

// ---------------------------------------------------------------------------
// Widgets de detalle
// ---------------------------------------------------------------------------
const FORECAST = {
    // Trimestre en curso; importes base en USD, escalables por divisa.
    target: 5200000,
    segments: [
        { key: 'billed', label: 'Facturado', base: 2600000, color: '#0d9488' },
        { key: 'contracted', label: 'Contratado', base: 1450000, color: '#7c3aed' },
        { key: 'weighted', label: 'Pipeline ponderado', base: 980000, color: '#2563eb' }
    ]
};

// ---------------------------------------------------------------------------
// IDs reales de la org de demo `plug-and-play`.
//
// Es lo ÚNICO que no es mock en este módulo: son los que hacen que al pinchar
// una cuenta o una oportunidad del desglose del embudo se navegue al registro
// de verdad y la demo pueda continuar allí. Las filas sin `recordId` se pintan
// como texto plano, sin enlace, así nunca hay un clic que no lleve a ningún
// sitio. Si se reconstruye la org hay que refrescar este bloque (ver README).
// ---------------------------------------------------------------------------
const IDS = {
    accS4G: '001g800000bVqhmAAC',
    accACA: '001g800000bVqhoAAC',
    accBosch: '001g800000bVqhnAAC',
    accCoralbay: '001g800000aiHVAAA2',
    accNorthlight: '001g800000aiHVBAA2',
    accRheintech: '001g800000aiHV9AAM',
    accSakura: '001g800000aiHVDAA2',
    accHelvetia: '001g800000aiHVCAA2',
    accInfinitech: '001g800000aiHV6AAM',
    accKingsbridge: '001g800000aiHV8AAM',
    accApex: '001g800000aiHV7AAM',
    accCloudDist: '001g800000aiHVGAA2',
    oppS4GAiCoe: '006g8000006QexdAAC',
    oppS4GRenovacion: '006g8000006Ptm1AAC',
    oppS4GEvento: '006g8000006Ptm0AAC',
    oppS4GWorkshops: '006g8000006PtlzAAC',
    oppS4GMembresia2026: '006g8000006PtlyAAC',
    oppAcaRfp: '006g80000069xF8AAI'
};

// Desglose que se abre al pinchar una etapa del embudo. Las cuentas van
// ordenadas por número de oportunidades, de más a menos.
const FUNNEL = [
    {
        id: 'nurturing',
        stage: 'Nurturing',
        count: 42,
        base: 9800000,
        color: '#93c5fd',
        restCount: 32,
        restAccounts: 14,
        restBase: 5800000,
        accounts: [
            {
                id: 'n-coralbay',
                name: 'Coralbay Technologies',
                recordId: IDS.accCoralbay,
                tier: 'Corporate',
                owner: 'Laura Sanz',
                count: 3,
                base: 980000,
                opps: [
                    { id: 'n-c1', name: 'Coralbay - Programa Fintech 2027', base: 520000, probability: 20, close: '31/01/2027' },
                    { id: 'n-c2', name: 'Coralbay - Dealflow ampliado', base: 280000, probability: 15, close: '28/02/2027' },
                    { id: 'n-c3', name: 'Coralbay - Playbook Access', base: 180000, probability: 15, close: '31/03/2027' }
                ]
            },
            {
                id: 'n-rheintech',
                name: 'Rheintech Solutions',
                recordId: IDS.accRheintech,
                tier: 'Ecosystem',
                owner: 'Marc Oliver',
                count: 2,
                base: 1200000,
                opps: [
                    { id: 'n-r1', name: 'Rheintech - Centro de innovación DACH', base: 850000, probability: 20, close: '15/02/2027' },
                    { id: 'n-r2', name: 'Rheintech - Expo Day Múnich', base: 350000, probability: 15, close: '30/03/2027' }
                ]
            },
            {
                id: 'n-sakura',
                name: 'Sakura Systems',
                recordId: IDS.accSakura,
                tier: 'Corporate',
                owner: 'Yuki Tanaka',
                count: 2,
                base: 860000,
                opps: [
                    { id: 'n-s1', name: 'Sakura - Programa Mobility APAC', base: 610000, probability: 20, close: '31/01/2027' },
                    { id: 'n-s2', name: 'Sakura - Informe de mercado anual', base: 250000, probability: 15, close: '15/03/2027' }
                ]
            },
            {
                id: 'n-s4g',
                name: 'S4G',
                recordId: IDS.accS4G,
                tier: 'Ecosystem',
                owner: 'Nacho Galnares',
                count: 2,
                base: 320000,
                opps: [
                    { id: 'n-g1', name: 'S4G - Renovación Ecosystem 2027', recordId: IDS.oppS4GRenovacion, base: 220000, probability: 60, close: '30/06/2027' },
                    { id: 'n-g2', name: 'S4G - Evento de innovación Madrid', recordId: IDS.oppS4GEvento, base: 100000, probability: 40, close: '30/11/2026' }
                ]
            },
            {
                id: 'n-infinitech',
                name: 'Infinitech',
                recordId: IDS.accInfinitech,
                tier: 'Startup',
                owner: 'Paula Ferrer',
                count: 1,
                base: 640000,
                opps: [
                    { id: 'n-i1', name: 'Infinitech - Acceso a corporates EMEA', base: 640000, probability: 20, close: '28/02/2027' }
                ]
            }
        ]
    },
    {
        id: 'proposal',
        stage: 'Proposal',
        count: 28,
        base: 7200000,
        color: '#60a5fa',
        restCount: 18,
        restAccounts: 12,
        restBase: 2660000,
        accounts: [
            {
                id: 'p-s4g',
                name: 'S4G',
                recordId: IDS.accS4G,
                tier: 'Ecosystem',
                owner: 'Nacho Galnares',
                count: 3,
                base: 520000,
                opps: [
                    { id: 'p-g1', name: 'S4G - AI CoE', recordId: IDS.oppS4GAiCoe, base: 180000, probability: 80, close: '15/09/2026', flag: 'Cierre vencido' },
                    { id: 'p-g2', name: 'S4G - Ampliación Playbook Access', base: 210000, probability: 55, close: '30/10/2026' },
                    { id: 'p-g3', name: 'S4G - Media kit corporativo 2027', base: 130000, probability: 45, close: '20/11/2026' }
                ]
            },
            {
                id: 'p-aca',
                name: 'ACA - Arizona Commerce Authority',
                recordId: IDS.accACA,
                tier: 'Government',
                owner: 'Nacho Galnares',
                count: 2,
                base: 1950000,
                opps: [
                    { id: 'p-a1', name: 'ACA RFP - Innovation Program', recordId: IDS.oppAcaRfp, base: 1500000, probability: 65, close: '31/10/2026' },
                    { id: 'p-a2', name: 'ACA - Programa de mentoring 2027', base: 450000, probability: 40, close: '15/12/2026' }
                ]
            },
            {
                id: 'p-bosch',
                name: 'Bosch Murrhardt',
                recordId: IDS.accBosch,
                tier: 'Ecosystem',
                owner: 'Marc Oliver',
                count: 2,
                base: 890000,
                opps: [
                    { id: 'p-b1', name: 'Bosch - Renovación Ecosystem 2027', base: 540000, probability: 70, close: '31/10/2026' },
                    { id: 'p-b2', name: 'Bosch - Expo Day Stuttgart', base: 350000, probability: 50, close: '30/11/2026' }
                ]
            },
            {
                id: 'p-coralbay',
                name: 'Coralbay Technologies',
                recordId: IDS.accCoralbay,
                tier: 'Corporate',
                owner: 'Laura Sanz',
                count: 2,
                base: 760000,
                opps: [
                    { id: 'p-c1', name: 'Coralbay - Membresía Corporate 2027', base: 480000, probability: 60, close: '30/11/2026' },
                    { id: 'p-c2', name: 'Coralbay - Workshops de IA aplicada', base: 280000, probability: 45, close: '15/12/2026' }
                ]
            },
            {
                id: 'p-northlight',
                name: 'Northlight Systems',
                recordId: IDS.accNorthlight,
                tier: 'Corporate',
                owner: 'Paula Ferrer',
                count: 1,
                base: 420000,
                opps: [
                    { id: 'p-n1', name: 'Northlight - Programa Energy 2027', base: 420000, probability: 55, close: '31/12/2026' }
                ]
            }
        ]
    },
    {
        id: 'contracting',
        stage: 'Contracting',
        count: 17,
        base: 5100000,
        color: '#3b82f6',
        restCount: 11,
        restAccounts: 8,
        restBase: 1970000,
        accounts: [
            {
                id: 'c-helvetia',
                name: 'Helvetia Cloud',
                recordId: IDS.accHelvetia,
                tier: 'Corporate',
                owner: 'Marc Oliver',
                count: 2,
                base: 1350000,
                opps: [
                    { id: 'c-h1', name: 'Helvetia - Membresía Corporate 2027', base: 900000, probability: 80, close: '15/10/2026' },
                    { id: 'c-h2', name: 'Helvetia - Expo Day Zúrich', base: 450000, probability: 75, close: '31/10/2026' }
                ]
            },
            {
                id: 'c-kingsbridge',
                name: 'Kingsbridge Digital',
                recordId: IDS.accKingsbridge,
                tier: 'Corporate',
                owner: 'Laura Sanz',
                count: 2,
                base: 980000,
                opps: [
                    { id: 'c-k1', name: 'Kingsbridge - Programa Retail UK', base: 620000, probability: 80, close: '30/09/2026' },
                    { id: 'c-k2', name: 'Kingsbridge - Dealflow trimestral', base: 360000, probability: 75, close: '31/10/2026' }
                ]
            },
            {
                id: 'c-apex',
                name: 'Apex Dynamics',
                recordId: IDS.accApex,
                tier: 'Startup',
                owner: 'Paula Ferrer',
                count: 1,
                base: 720000,
                opps: [
                    { id: 'c-a1', name: 'Apex Dynamics - Aceleración Serie B', base: 720000, probability: 80, close: '15/10/2026' }
                ]
            },
            {
                id: 'c-s4g',
                name: 'S4G',
                recordId: IDS.accS4G,
                tier: 'Ecosystem',
                owner: 'Nacho Galnares',
                count: 1,
                base: 80000,
                opps: [
                    { id: 'c-g1', name: 'S4G - Workshops adicionales Q3', recordId: IDS.oppS4GWorkshops, base: 80000, probability: 70, close: '30/09/2026' }
                ]
            }
        ]
    },
    {
        id: 'legal',
        stage: 'Legal',
        count: 9,
        base: 3400000,
        color: '#2563eb',
        restCount: 5,
        restAccounts: 4,
        restBase: 1140000,
        accounts: [
            {
                id: 'l-northlight',
                name: 'Northlight Systems',
                recordId: IDS.accNorthlight,
                tier: 'Corporate',
                owner: 'Paula Ferrer',
                count: 2,
                base: 1100000,
                opps: [
                    { id: 'l-n1', name: 'Northlight - Membresía Corporate 2027', base: 780000, probability: 90, close: '30/09/2026' },
                    { id: 'l-n2', name: 'Northlight - Informe de mercado', base: 320000, probability: 90, close: '15/10/2026' }
                ]
            },
            {
                id: 'l-bosch',
                name: 'Bosch Murrhardt',
                recordId: IDS.accBosch,
                tier: 'Ecosystem',
                owner: 'Marc Oliver',
                count: 1,
                base: 620000,
                opps: [
                    { id: 'l-b1', name: 'Bosch - Programa Mobility 2027', base: 620000, probability: 90, close: '30/09/2026' }
                ]
            },
            {
                id: 'l-clouddist',
                name: 'Cloud Distributors',
                recordId: IDS.accCloudDist,
                tier: 'Corporate',
                owner: 'Laura Sanz',
                count: 1,
                base: 540000,
                opps: [
                    { id: 'l-c1', name: 'Cloud Distributors - Membresía 2027', base: 540000, probability: 90, close: '31/10/2026' }
                ]
            }
        ]
    },
    {
        id: 'closedwon',
        stage: 'Closed Won',
        count: 6,
        base: 2600000,
        color: '#1d4ed8',
        restCount: 1,
        restAccounts: 1,
        restBase: 320000,
        accounts: [
            {
                id: 'w-rheintech',
                name: 'Rheintech Solutions',
                recordId: IDS.accRheintech,
                tier: 'Ecosystem',
                owner: 'Marc Oliver',
                count: 2,
                base: 980000,
                opps: [
                    { id: 'w-r1', name: 'Rheintech - Membresía Ecosystem 2026', base: 700000, probability: 100, close: '31/07/2026' },
                    { id: 'w-r2', name: 'Rheintech - Expo Day Berlín', base: 280000, probability: 100, close: '15/08/2026' }
                ]
            },
            {
                id: 'w-sakura',
                name: 'Sakura Systems',
                recordId: IDS.accSakura,
                tier: 'Corporate',
                owner: 'Yuki Tanaka',
                count: 1,
                base: 620000,
                opps: [
                    { id: 'w-s1', name: 'Sakura - Membresía Corporate 2026', base: 620000, probability: 100, close: '30/06/2026' }
                ]
            },
            {
                id: 'w-coralbay',
                name: 'Coralbay Technologies',
                recordId: IDS.accCoralbay,
                tier: 'Corporate',
                owner: 'Laura Sanz',
                count: 1,
                base: 480000,
                opps: [
                    { id: 'w-c1', name: 'Coralbay - Dealflow 2026', base: 480000, probability: 100, close: '31/05/2026' }
                ]
            },
            {
                id: 'w-s4g',
                name: 'S4G',
                recordId: IDS.accS4G,
                tier: 'Ecosystem',
                owner: 'Nacho Galnares',
                count: 1,
                base: 200000,
                opps: [
                    { id: 'w-g1', name: 'S4G - Membresía Ecosystem 2026', recordId: IDS.oppS4GMembresia2026, base: 200000, probability: 100, close: '15/07/2026' }
                ]
            }
        ]
    }
];

// Los 12 servicios reales del bundle Ecosystem (build-spec §A.3)
const TOP_SERVICES = [
    { name: 'Expo', group: 'Innovation', base: 640000 },
    { name: 'Playbook Access', group: 'Complementary', base: 520000 },
    { name: 'Dealflow', group: 'Innovation', base: 470000 },
    { name: 'Press Release & Media', group: 'Marketing', base: 355000 },
    { name: 'Social Media Posts', group: 'Marketing', base: 310000 },
    { name: 'Event Page Creation', group: 'Marketing', base: 265000 },
    { name: 'Email promotion & support', group: 'Marketing', base: 240000 },
    { name: 'Market & Industry Analysis', group: 'Educational', base: 205000 },
    { name: 'Event Design & Branding', group: 'Marketing', base: 180000 },
    { name: 'Written content & video', group: 'Marketing', base: 150000 },
    { name: 'Report Design Support', group: 'Marketing', base: 120000 },
    { name: 'General Marketing Support', group: 'Marketing', base: 95000 }
];

const VERTICAL_MIX = [
    { label: 'Stuttgart-Mobility', pct: 32, color: '#2563eb' },
    { label: 'Frisco-Sportstech', pct: 24, color: '#7c3aed' },
    { label: 'Silicon Valley', pct: 26, color: '#0d9488' },
    { label: 'Government (RFP)', pct: 18, color: '#d97706' }
];

// Cuentas reales del seed (build-spec §H)
const APPROVALS = [
    {
        id: 'a1',
        account: 'S4G – AI CoE',
        program: 'Silicon Valley · Ecosystem',
        base: 180000,
        discount: 14,
        level: 'Nivel 1 · Sales Manager',
        levelClass: 'lvl1',
        age: '2 h'
    },
    {
        id: 'a2',
        account: 'Bosch Murrhardt',
        program: 'Stuttgart-Mobility · Ecosystem',
        base: 210000,
        discount: 22,
        level: 'Nivel 1 · Sales Manager',
        levelClass: 'lvl1',
        age: '5 h'
    },
    {
        id: 'a3',
        account: 'ACA – Arizona Commerce Authority',
        program: 'Government · RFP milestone',
        base: 1500000,
        discount: 28,
        level: 'Nivel 2 · HQ / Regional Lead',
        levelClass: 'lvl2',
        age: '1 d'
    },
    {
        id: 'a4',
        account: 'Orix Real Estate',
        program: 'Japón · Ecosystem (JPY)',
        base: 200000,
        discount: 9,
        level: 'Auto-aprobado',
        levelClass: 'auto',
        age: '3 h'
    }
];

const RENEWALS = [
    {
        id: 'r1',
        account: 'Zallpy Group',
        program: 'Frisco-Sportstech',
        base: 50000,
        daysLeft: 18,
        status: 'risk'
    },
    {
        id: 'r2',
        account: 'S4G',
        program: 'Silicon Valley · Ecosystem',
        base: 200000,
        daysLeft: 47,
        status: 'watch'
    },
    {
        id: 'r3',
        account: 'Porsche Digital',
        program: 'Stuttgart-Mobility',
        base: 350000,
        daysLeft: 63,
        status: 'watch'
    },
    {
        id: 'r4',
        account: 'Mercedes-Benz Lab1886',
        program: 'Stuttgart-Mobility',
        base: 280000,
        daysLeft: 85,
        status: 'ok'
    }
];

// ---------------------------------------------------------------------------
// Formateadores
// ---------------------------------------------------------------------------
function getCurrency(code) {
    return CURRENCIES[code] || CURRENCIES.USD;
}

function formatCompactCurrency(value, code) {
    const cur = getCurrency(code);
    const v = Math.round(value * cur.rate);
    const abs = Math.abs(v);
    let out;
    if (abs >= 1000000000) {
        out = (v / 1000000000).toFixed(2).replace(/\.0+$/, '') + 'B';
    } else if (abs >= 1000000) {
        out = (v / 1000000).toFixed(2).replace(/\.0+$/, '') + 'M';
    } else if (abs >= 1000) {
        out = (v / 1000).toFixed(1).replace(/\.0+$/, '') + 'K';
    } else {
        out = String(v);
    }
    return cur.symbol + out;
}

function formatValue(kpi, code) {
    switch (kpi.format) {
        case 'currency':
            return formatCompactCurrency(kpi.value, code);
        case 'percent':
            return kpi.value.toFixed(1).replace(/\.0$/, '') + '%';
        case 'days':
            return Math.round(kpi.value) + ' d';
        case 'number':
        default:
            return String(Math.round(kpi.value));
    }
}

// ---------------------------------------------------------------------------
// API principal
// ---------------------------------------------------------------------------
function scaleAmount(base, scalable, period) {
    return scalable ? base * PERIOD_FACTORS[period] : base;
}

/**
 * Devuelve una copia de los datos ya escalados por periodo y divisa,
 * lista para pintar (con strings formateados).
 */
function getCockpitData(period, currency) {
    const p = PERIOD_FACTORS[period] ? period : 'YTD';
    const c = CURRENCIES[currency] ? currency : 'USD';
    const cur = getCurrency(c);

    const kpis = KPIS.map((k, idx) => {
        const value = scaleAmount(k.base, k.scalable, p);
        const kpi = {
            ...k,
            value,
            display: formatValue({ ...k, value }, c),
            deltaLabel: (k.delta > 0 ? '+' : '') + k.delta + (k.format === 'percent' || k.format === 'days' || k.format === 'number' ? '' : '%'),
            isUp: k.deltaDir === 'up',
            deltaClass: computeDeltaClass(k),
            sparkPath: buildSparkPath(k.spark),
            currencySymbol: cur.symbol,
            accentStyle: `background:${k.accent};`,
            accentBg: `background:${k.accent};`,
            accentStroke: `stroke:${k.accent};`,
            cardStyle: `animation-delay:${idx * 55}ms;`
        };
        if (k.showProgress && k.goal) {
            kpi.progressPct = Math.min(100, Math.round((value / k.goal) * 100));
            kpi.goalDisplay = formatCompactCurrency(k.goal, c);
        }
        if (k.countBase != null) {
            kpi.countDisplay = k.countBase + (k.id === 'renewalsRisk' ? ' cuentas' : ' facturas');
        }
        if (k.blockedAmount != null) {
            kpi.blockedDisplay = formatCompactCurrency(k.blockedAmount, c);
        }
        if (k.threshold) {
            kpi.overThreshold = value > k.threshold[0];
            kpi.overHardThreshold = value > k.threshold[1];
        }
        return kpi;
    });

    const forecastTarget = FORECAST.target * PERIOD_FACTORS[p];
    const forecastSegments = FORECAST.segments.map((s) => {
        const val = s.base * PERIOD_FACTORS[p];
        const display = formatCompactCurrency(s.base, c);
        return {
            ...s,
            value: val,
            display,
            tooltip: `${s.label}: ${display}`,
            widthPct: Math.round((val / forecastTarget) * 100),
            segStyle: `background:${s.color};`,
            dotStyle: `background:${s.color};`
        };
    });
    const forecastTotal = forecastSegments.reduce((a, s) => a + s.value, 0);

    const funnelMax = Math.max(...FUNNEL.map((f) => f.base));
    const funnel = FUNNEL.map((f) => {
        const display = formatCompactCurrency(f.base, c);
        return {
            ...f,
            display,
            tooltip: `${f.stage}: ${display} · ${f.count} oportunidades · pincha para ver las cuentas`,
            widthPct: Math.round((f.base / funnelMax) * 100),
            fillStyle: `background:${f.color};`,
            drilldown: buildDrilldown(f, display, c)
        };
    });

    const servicesMax = Math.max(...TOP_SERVICES.map((s) => s.base));
    const services = TOP_SERVICES.map((s, i) => {
        const display = formatCompactCurrency(s.base, c);
        return {
            ...s,
            key: 'svc-' + i,
            display,
            tooltip: `${s.name} (${s.group}): ${display}`,
            widthPct: Math.round((s.base / servicesMax) * 100),
            delay: i * 60
        };
    });

    const approvals = APPROVALS.map((a) => ({
        ...a,
        display: formatCompactCurrency(a.base, c),
        discountLabel: a.discount + '%',
        discountClass: a.discount > 25 ? 'disc-hard' : a.discount > 10 ? 'disc-soft' : 'disc-ok'
    }));

    const renewals = RENEWALS.map((r) => ({
        ...r,
        display: formatCompactCurrency(r.base, c),
        daysLabel: r.daysLeft + ' d',
        statusClass: 'status-' + r.status
    }));

    const vertical = buildDonut(VERTICAL_MIX);

    return {
        period: p,
        currency: cur,
        kpis,
        heroKpis: kpis.filter((k) => k.row === 'hero'),
        governanceKpis: kpis.filter((k) => k.row === 'governance'),
        deliveryKpis: kpis.filter((k) => k.row === 'delivery'),
        forecast: {
            targetDisplay: formatCompactCurrency(FORECAST.target, c),
            attainmentPct: Math.round((forecastTotal / forecastTarget) * 100),
            segments: forecastSegments
        },
        funnel,
        services,
        vertical,
        approvals,
        renewals
    };
}

// Prepara el desglose de una etapa: cuentas ordenadas por número de
// oportunidades y, dentro de cada una, sus oportunidades por importe.
// Las filas con `recordId` se marcan como navegables; el resto son texto plano.
function buildDrilldown(stage, stageDisplay, c) {
    const accountMax = Math.max(...stage.accounts.map((a) => a.base));
    const accounts = stage.accounts.map((a) => {
        const opps = a.opps.map((o) => ({
            ...o,
            display: formatCompactCurrency(o.base, c),
            probLabel: o.probability + '%',
            hasFlag: Boolean(o.flag),
            isLinked: Boolean(o.recordId),
            rowClass: o.recordId ? 'dd-opp is-linked' : 'dd-opp'
        }));
        return {
            ...a,
            opps,
            display: formatCompactCurrency(a.base, c),
            countLabel: a.count === 1 ? '1 oportunidad' : `${a.count} oportunidades`,
            // El ancho va en el style porque esta barra no la mueve el motor de
            // `[data-bar]`: crece sola con una animación CSS al abrirse el panel.
            barStyle:
                `background:${stage.color};` +
                `width:${Math.round((a.base / accountMax) * 100)}%;`,
            isLinked: Boolean(a.recordId),
            nameClass: a.recordId ? 'dd-acc-name is-linked' : 'dd-acc-name'
        };
    });

    return {
        stage: stage.stage,
        color: stage.color,
        headStyle: `background:${stage.color};`,
        countLabel: `${stage.count} oportunidades`,
        totalDisplay: stageDisplay,
        shownLabel: `Top ${accounts.length} cuentas por número de oportunidades`,
        accounts,
        restLabel:
            `+${stage.restCount} oportunidades en ${stage.restAccounts} cuentas más`,
        restDisplay: formatCompactCurrency(stage.restBase, c)
    };
}

function computeDeltaClass(k) {
    if (k.goodWhen === 'neutral') {
        return 'delta-neutral';
    }
    const good =
        (k.goodWhen === 'up' && k.deltaDir === 'up') ||
        (k.goodWhen === 'down' && k.deltaDir === 'down');
    return good ? 'delta-good' : 'delta-bad';
}

// Construye un path SVG (0..100 en X, invertido en Y) para una sparkline.
function buildSparkPath(points) {
    if (!points || !points.length) {
        return '';
    }
    const min = Math.min(...points);
    const max = Math.max(...points);
    const range = max - min || 1;
    const stepX = 100 / (points.length - 1);
    return points
        .map((v, i) => {
            const x = (i * stepX).toFixed(2);
            const y = (30 - ((v - min) / range) * 26 - 2).toFixed(2);
            return (i === 0 ? 'M' : 'L') + x + ' ' + y;
        })
        .join(' ');
}

// Calcula los offsets del donut (conic) para el mix por vertical.
function buildDonut(items) {
    let acc = 0;
    const stops = [];
    const decorated = items.map((it) => {
        const start = acc;
        acc += it.pct;
        stops.push(`${it.color} ${start}% ${acc}%`);
        return { ...it, dotStyle: `background:${it.color};` };
    });
    return {
        gradient: `conic-gradient(${stops.join(', ')})`,
        items: decorated
    };
}

export { getCockpitData, PERIOD_FACTORS, CURRENCIES };
