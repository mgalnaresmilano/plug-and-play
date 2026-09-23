/**
 * pnpBriefData — Datos MOCK para los paneles de cuenta y oportunidad de la demo.
 *
 * NO hay backend ni Apex detrás: todo son constantes. Las cifras están cuadradas
 * a mano con los registros reales que seedPnpS4GAccount.apex, seedPnpS4GService.apex
 * y seedPnpS4GAiCoeActivities.apex dejan en la org, de modo que lo que muestra el
 * panel coincide con lo que el usuario ve en los related lists de la página.
 *
 * Para ajustar la demo, edita SOLO este fichero.
 *
 * Consumido por `pnpAccountBrief` y `pnpOpportunityBrief`.
 *
 * Convención de cada KPI:
 *  - `value`   -> número destino para el contador animado
 *  - `display` -> texto final exacto que se pinta al terminar la animación
 *  - `format`  -> currency | percent | days | number (cómo se interpola)
 *  - `symbol`  -> prefijo de divisa cuando format es currency
 */

// Fecha de referencia del guion de la demo. Los "hace N días" salen de aquí.
const DEMO_TODAY = '21 de septiembre de 2026';

// ---------------------------------------------------------------------------
// CUENTA — S4G
// ---------------------------------------------------------------------------

const ACCOUNT_HEADER = {
    name: 'S4G',
    tier: 'Ecosystem',
    vertical: 'Enterprise & AI',
    program: 'AI Center of Excellence EMEA',
    partnerSince: 'Socio desde julio de 2023',
    renewal: 'Renueva el 15/07/2027',
    entity: 'Plug & Play, LLC',
    owner: 'Nacho Galnares'
};

const ACCOUNT_KPIS = [
    {
        id: 'arr',
        label: 'ARR vigente',
        sublabel: 'Membresía Ecosystem 2026',
        icon: 'utility:recurring_exception',
        accent: '#7c3aed',
        value: 200000,
        display: '$200K',
        format: 'currency',
        symbol: '$',
        delta: 0,
        deltaLabel: 'Plano vs. 2025',
        deltaTone: 'neutral',
        note: 'Tres años seguidos al mismo importe. La ampliación del AI CoE es la primera subida real desde 2023.'
    },
    {
        id: 'lifetime',
        label: 'Valor de vida',
        sublabel: '3 renovaciones consecutivas',
        icon: 'utility:success',
        accent: '#0891b2',
        value: 600000,
        display: '$600K',
        format: 'currency',
        symbol: '$',
        delta: 50,
        deltaLabel: '+50% desde 2024',
        deltaTone: 'good',
        note: 'Membresías 2024, 2025 y 2026 cerradas a 200K cada una, sin ningún churn por el camino.'
    },
    {
        id: 'pipeline',
        label: 'Pipeline abierto',
        sublabel: '4 oportunidades activas',
        icon: 'utility:opportunity',
        accent: '#2563eb',
        value: 580000,
        display: '$580K',
        format: 'currency',
        symbol: '$',
        delta: 2.9,
        deltaLabel: '2,9x el ARR actual',
        deltaTone: 'good',
        note: 'AI CoE 180K, Workshops Q3 80K, Evento Madrid 100K y Renovación 2027 220K.'
    },
    {
        id: 'health',
        label: 'Health score',
        sublabel: 'Relación, consumo y soporte',
        icon: 'utility:heart',
        accent: '#16a34a',
        value: 82,
        display: '82',
        format: 'number',
        delta: -4,
        deltaLabel: '-4 pts este trimestre',
        deltaTone: 'bad',
        progress: 82,
        progressColor: '#16a34a',
        progressLabel: '82 sobre 100 · baja por el caso escalado',
        note: 'Penalizado por la incidencia de la nota de prensa, que sigue escalada y sin resolver.'
    },
    {
        id: 'winrate',
        label: 'Tasa de éxito',
        sublabel: '3 ganadas de 4 cerradas',
        icon: 'utility:trending',
        accent: '#0ea5e9',
        value: 75,
        display: '75%',
        format: 'percent',
        delta: 12,
        deltaLabel: '+12 pts vs. media de cartera',
        deltaTone: 'good',
        note: 'La única pérdida fue el Piloto de programa Fintech, descartado por prioridades internas del cliente.'
    },
    {
        id: 'renewal',
        label: 'Renovación en',
        sublabel: 'Vence el 15/07/2027',
        icon: 'utility:clock',
        accent: '#d97706',
        value: 297,
        display: '297 d',
        format: 'days',
        delta: 0,
        deltaLabel: 'Ya en pipeline',
        deltaTone: 'neutral',
        note: 'La Renovación Ecosystem 2027 ya está abierta en Discovery por 220K, con subida de 20K sobre el importe actual.'
    },
    {
        id: 'adoption',
        label: 'Consumo del bundle',
        sublabel: 'Servicios del Ecosystem usados',
        icon: 'utility:knowledge_base',
        accent: '#2563eb',
        value: 68,
        display: '68%',
        format: 'percent',
        delta: -9,
        deltaLabel: '-9 pts vs. el año pasado',
        deltaTone: 'bad',
        progress: 68,
        progressColor: '#2563eb',
        progressLabel: '68% consumido · quedan 2 Expo Days y 1 informe',
        note: 'Hay servicios pagados sin consumir. Es el argumento más fuerte para justificar la subida de la renovación.'
    },
    {
        id: 'cases',
        label: 'Casos abiertos',
        sublabel: '1 escalado · 1 en espera · 1 nuevo',
        icon: 'utility:priority',
        accent: '#dc2626',
        value: 3,
        display: '3',
        format: 'number',
        delta: 1,
        deltaLabel: '+1 esta semana',
        deltaTone: 'bad',
        note: 'El caso escalado de la nota de prensa lleva abierto desde junio y lo sufre Marta Ruiz, la prescriptora de marketing.'
    }
];

const ACCOUNT_SUMMARY = {
    headline: 'Cuenta sana con expansión en curso y un frente de soporte que conviene cerrar',
    confidence: 88,
    paragraphs: [
        'S4G lleva tres años renovando la membresía Ecosystem sin interrupciones, siempre a 200.000 USD. ' +
            'Es una de las cuentas más estables de la cartera y su tasa de éxito del 75% lo confirma.',
        'Ahora mismo hay 580.000 USD abiertos repartidos en cuatro oportunidades, y la más avanzada, ' +
            'la ampliación del AI CoE, está a un paso de cerrarse: solo le falta la aprobación del descuento ' +
            'y la confirmación presupuestaria de finanzas.',
        'El punto débil es el soporte. Quedan tres casos abiertos y el de la nota de prensa sigue escalado ' +
            'desde junio, justo con la persona que marca el criterio de marketing. Además el consumo del bundle ' +
            'ha bajado al 68%, así que hay servicios pagados que no se están usando.'
    ]
};

const ACCOUNT_SUGGESTIONS = [
    {
        id: 'a1',
        rank: 1,
        priority: 'Alta',
        title: 'Meter a Javier Ortega en la conversación antes del cierre',
        detail:
            'El director financiero solo ha aparecido por email y por el caso de facturación. Es quien libera ' +
            'el presupuesto del AI CoE y no ha tenido ninguna reunión directa.',
        impact: 'Desbloquea 180K',
        impactTone: 'good',
        icon: 'utility:user'
    },
    {
        id: 'a2',
        rank: 2,
        priority: 'Alta',
        title: 'Cerrar el caso escalado de la nota de prensa',
        detail:
            'Lleva abierto desde el 18 de junio y es el que más pesa en la caída del health score. ' +
            'Marta Ruiz pidió explicaciones y aún no las ha recibido.',
        impact: '+6 pts de health',
        impactTone: 'good',
        icon: 'utility:priority'
    },
    {
        id: 'a3',
        rank: 3,
        priority: 'Media',
        title: 'Programar los dos Expo Days pendientes del bundle',
        detail:
            'Con el consumo al 68% quedan servicios sin usar. Consumirlos antes de la renovación de 2027 ' +
            'es lo que justifica el salto de 200K a 220K.',
        impact: 'Asegura 220K',
        impactTone: 'good',
        icon: 'utility:event'
    },
    {
        id: 'a4',
        rank: 4,
        priority: 'Media',
        title: 'Aprovechar el evento de Madrid para el comité de innovación',
        detail:
            'La oportunidad del evento de Madrid sigue en Qualification desde hace semanas. ' +
            'Encajarla en la misma reunión de cierre del AI CoE la mueve sin coste adicional.',
        impact: 'Acelera 100K',
        impactTone: 'neutral',
        icon: 'utility:megaphone'
    }
];

const ACCOUNT_CONTACTS = [
    {
        id: 'c1',
        name: 'Alex Rivera',
        title: 'Chief Innovation Officer',
        role: 'Patrocinador ejecutivo',
        roleTone: 'champion',
        sentiment: 'Favorable',
        sentimentTone: 'good',
        lastTouch: 'Comité del 25/08',
        initials: 'AR',
        accent: '#16a34a'
    },
    {
        id: 'c2',
        name: 'Javier Ortega',
        title: 'Director Financiero',
        role: 'Decisor económico',
        roleTone: 'economic',
        sentiment: 'Cauto',
        sentimentTone: 'warn',
        lastTouch: 'Email del 03/09',
        initials: 'JO',
        accent: '#d97706'
    },
    {
        id: 'c3',
        name: 'Elena Vidal',
        title: 'VP de Estrategia de Innovación',
        role: 'Usuaria principal',
        roleTone: 'user',
        sentiment: 'Favorable',
        sentimentTone: 'good',
        lastTouch: 'Workshop del 30/06',
        initials: 'EV',
        accent: '#2563eb'
    },
    {
        id: 'c4',
        name: 'Thomas Weber',
        title: 'VP de Ingeniería',
        role: 'Prescriptor técnico',
        roleTone: 'technical',
        sentiment: 'Neutral',
        sentimentTone: 'neutral',
        lastTouch: 'Validación del 14/07',
        initials: 'TW',
        accent: '#0891b2'
    },
    {
        id: 'c5',
        name: 'Marta Ruiz',
        title: 'Directora de Marketing Corporativo',
        role: 'Prescriptora',
        roleTone: 'user',
        sentiment: 'Molesta',
        sentimentTone: 'bad',
        lastTouch: 'Caso escalado del 18/06',
        initials: 'MR',
        accent: '#dc2626'
    }
];

const ACCOUNT_RISKS = [
    {
        id: 'r1',
        severity: 'Alto',
        severityTone: 'bad',
        title: 'Caso escalado sin resolver desde junio',
        detail: 'Retraso en la nota de prensa del partnership. Afecta a la prescriptora de marketing.'
    },
    {
        id: 'r2',
        severity: 'Medio',
        severityTone: 'warn',
        title: 'Servicios del bundle infrautilizados',
        detail: 'Consumo al 68%: quedan dos Expo Days y un informe de mercado sin programar.'
    },
    {
        id: 'r3',
        severity: 'Medio',
        severityTone: 'warn',
        title: 'Duda de facturación en espera',
        detail: 'Finanzas pidió el desglose por servicio de la factura anual y sigue en On Hold.'
    }
];

const ACCOUNT_TIMELINE = [
    {
        id: 't1',
        date: 'Jul 2023',
        title: 'Alta como socio Ecosystem',
        detail: 'Entrada al programa con la entidad Plug & Play, LLC.',
        tone: 'done'
    },
    {
        id: 't2',
        date: 'Jul 2024',
        title: 'Primera renovación · 200K',
        detail: 'Membresía Ecosystem 2024 cerrada ganada.',
        tone: 'done'
    },
    {
        id: 't3',
        date: 'Jul 2025',
        title: 'Segunda renovación · 200K',
        detail: 'Membresía Ecosystem 2025 cerrada ganada.',
        tone: 'done'
    },
    {
        id: 't4',
        date: 'Mar 2026',
        title: 'Piloto Fintech perdido · 100K',
        detail: 'Descartado por un cambio de prioridades internas del cliente.',
        tone: 'lost'
    },
    {
        id: 't5',
        date: 'Jul 2026',
        title: 'Tercera renovación · 200K',
        detail: 'Membresía Ecosystem 2026 cerrada ganada.',
        tone: 'done'
    },
    {
        id: 't6',
        date: 'Sep 2026',
        title: 'Ampliación del AI CoE en propuesta',
        detail: '180K en Proposal/Quote, pendiente de aprobación de descuento.',
        tone: 'active'
    }
];

// IDs reales de la org de demo. Son lo único que no es mock en este módulo:
// hacen que el botón "Abrir la oportunidad" de la ficha lleve al registro de
// verdad. Si se reconstruye la org hay que refrescarlos (ver README del bundle).
const IDS = {
    oppAiCoe: '006g8000006QexdAAC',
    oppWorkshops: '006g8000006PtlzAAC',
    oppEvento: '006g8000006Ptm0AAC',
    oppRenovacion: '006g8000006Ptm1AAC'
};

const ACCOUNT_OPPS = [
    {
        id: 'o1',
        name: 'S4G - AI CoE',
        recordId: IDS.oppAiCoe,
        stage: 'Proposal/Quote',
        amount: '$180K',
        close: '15/09/2026',
        probability: 80,
        barWidth: 82,
        tone: 'risk',
        meta: 'Cierre vencido',
        detail: {
            accent: '#dc2626',
            headline: 'A un trámite de cerrarse, pero con la fecha ya vencida',
            kpis: [
                { id: 'd1', label: 'Importe', value: '$180K', tone: 'neutral' },
                { id: 'd2', label: 'Probabilidad', value: '80%', tone: 'neutral', foot: 'La IA la baja al 72%' },
                { id: 'd3', label: 'Cierre', value: 'Vencido 6 d', tone: 'bad', foot: 'Previsto el 15/09/2026' },
                { id: 'd4', label: 'Días en etapa', value: '41 d', tone: 'warn', foot: '+17 d sobre la media' },
                { id: 'd5', label: 'Descuento', value: '14%', tone: 'warn', foot: 'Aprobación de nivel 1' },
                { id: 'd6', label: 'Presupuesto', value: 'In Review', tone: 'neutral', foot: 'Presupuesto AI CoE 2026' },
                { id: 'd7', label: 'Actividades', value: '18', tone: 'good', foot: '14 cerradas · 4 pendientes' },
                { id: 'd8', label: 'Última interacción', value: 'Hace 7 d', tone: 'warn', foot: 'Ajuste de descuento del 14/09' }
            ],
            insight:
                'Las 14 actividades cerradas cubren todo el ciclo y el alcance no lo discute nadie. ' +
                'Lo que frena el trato son dos trámites internos: la fecha de cierre venció hace seis días ' +
                'y el descuento del 14% sigue sin someterse a aprobación.',
            nextAction: 'Someter el presupuesto a aprobación y replanificar el cierre al 30/09',
            contact: 'Alex Rivera · Chief Innovation Officer',
            blocker: 'Javier Ortega (finanzas) no ha tenido ninguna reunión directa'
        }
    },
    {
        id: 'o2',
        name: 'S4G - Workshops adicionales Q3',
        recordId: IDS.oppWorkshops,
        stage: 'Negotiation',
        amount: '$80K',
        close: '30/09/2026',
        probability: 70,
        barWidth: 36,
        tone: 'watch',
        meta: 'Cierra en 9 días',
        detail: {
            accent: '#d97706',
            headline: 'Cierra en nueve días y depende de cuadrar agendas',
            kpis: [
                { id: 'd1', label: 'Importe', value: '$80K', tone: 'neutral' },
                { id: 'd2', label: 'Probabilidad', value: '70%', tone: 'neutral' },
                { id: 'd3', label: 'Cierre', value: 'En 9 d', tone: 'warn', foot: '30/09/2026' },
                { id: 'd4', label: 'Días en etapa', value: '22 d', tone: 'neutral', foot: 'En Negotiation' },
                { id: 'd5', label: 'Descuento', value: '8%', tone: 'good', foot: 'Bajo el umbral' },
                { id: 'd6', label: 'Presupuesto', value: 'Presented', tone: 'good', foot: 'Presupuesto workshops Q3' },
                { id: 'd7', label: 'Actividades', value: '3', tone: 'neutral', foot: '2 cerradas · 1 pendiente' },
                { id: 'd8', label: 'Última interacción', value: 'Hace 16 d', tone: 'warn', foot: 'Sin seguimiento reciente' }
            ],
            insight:
                'Sale del workshop de priorización de junio y el descuento está dentro de política, ' +
                'así que no necesita aprobación. El único bloqueante es logístico: faltan por confirmar ' +
                'las fechas de los facilitadores.',
            nextAction: 'Cerrar las fechas de los dos workshops con Elena Vidal',
            contact: 'Elena Vidal · VP de Estrategia de Innovación',
            blocker: 'Disponibilidad de los facilitadores sin confirmar'
        }
    },
    {
        id: 'o3',
        name: 'S4G - Evento de innovación Madrid',
        recordId: IDS.oppEvento,
        stage: 'Qualification',
        amount: '$100K',
        close: '30/11/2026',
        probability: 40,
        barWidth: 46,
        tone: 'ok',
        meta: 'Sin actividad reciente',
        detail: {
            accent: '#64748b',
            headline: 'Parada en Qualification y sin movimiento desde hace un mes',
            kpis: [
                { id: 'd1', label: 'Importe', value: '$100K', tone: 'neutral' },
                { id: 'd2', label: 'Probabilidad', value: '40%', tone: 'warn' },
                { id: 'd3', label: 'Cierre', value: 'En 70 d', tone: 'neutral', foot: '30/11/2026' },
                { id: 'd4', label: 'Días en etapa', value: '48 d', tone: 'bad', foot: 'El doble de la media' },
                { id: 'd5', label: 'Descuento', value: '—', tone: 'neutral', foot: 'Sin cotizar todavía' },
                { id: 'd6', label: 'Presupuesto', value: 'Draft', tone: 'warn', foot: 'Presupuesto evento Madrid' },
                { id: 'd7', label: 'Actividades', value: '1', tone: 'bad', foot: '0 cerradas · 1 pendiente' },
                { id: 'd8', label: 'Última interacción', value: 'Hace 34 d', tone: 'bad', foot: 'Riesgo de enfriamiento' }
            ],
            insight:
                'Es la oportunidad más descuidada de la cuenta: casi siete semanas en Qualification ' +
                'con una sola tarea abierta y el presupuesto todavía en borrador. No corre prisa por ' +
                'fecha, pero sin actividad no va a avanzar sola.',
            nextAction: 'Encajarla en la reunión de cierre del AI CoE del 23/09 y no abrir otro hilo',
            contact: 'Marta Ruiz · Directora de Marketing Corporativo',
            blocker: 'Formato y aforo del evento sin definir'
        }
    },
    {
        id: 'o4',
        name: 'S4G - Renovación Ecosystem 2027',
        recordId: IDS.oppRenovacion,
        stage: 'Discovery',
        amount: '$220K',
        close: '30/06/2027',
        probability: 60,
        barWidth: 100,
        tone: 'ok',
        meta: '+20K sobre el ARR actual',
        detail: {
            accent: '#16a34a',
            headline: 'La renovación más grande hasta la fecha, con margen de sobra',
            kpis: [
                { id: 'd1', label: 'Importe', value: '$220K', tone: 'good', foot: '+20K sobre el ARR actual' },
                { id: 'd2', label: 'Probabilidad', value: '60%', tone: 'neutral' },
                { id: 'd3', label: 'Cierre', value: 'En 282 d', tone: 'good', foot: '30/06/2027' },
                { id: 'd4', label: 'Días en etapa', value: '31 d', tone: 'neutral', foot: 'En Discovery' },
                { id: 'd5', label: 'Histórico', value: '3 de 3', tone: 'good', foot: 'Renovaciones ganadas' },
                { id: 'd6', label: 'Presupuesto', value: '—', tone: 'neutral', foot: 'Aún sin generar' },
                { id: 'd7', label: 'Actividades', value: '1', tone: 'neutral', foot: '0 cerradas · 1 pendiente' },
                { id: 'd8', label: 'Consumo del bundle', value: '68%', tone: 'warn', foot: 'Justifica la subida' }
            ],
            insight:
                'S4G ha renovado tres años seguidos a 200K, así que la base es sólida. La subida a 220K ' +
                'se sostiene si antes se consumen los servicios pendientes del bundle: con el consumo al 68% ' +
                'hoy sería difícil de defender.',
            nextAction: 'Programar los dos Expo Days pendientes antes de la revisión anual de valor',
            contact: 'Alex Rivera · Chief Innovation Officer',
            blocker: 'Consumo del bundle por debajo de lo contratado'
        }
    }
];

// ---------------------------------------------------------------------------
// OPORTUNIDAD — S4G - AI CoE
// ---------------------------------------------------------------------------

const OPP_HEADER = {
    name: 'S4G - AI CoE',
    account: 'S4G',
    stage: 'Proposal/Quote',
    amount: '$180.000',
    closeDate: '15/09/2026',
    probability: '80%',
    quote: 'Presupuesto AI CoE 2026 · In Review',
    owner: 'Nacho Galnares',
    type: 'Ampliación del bundle Ecosystem'
};

// Ruta de etapas del ciclo de venta, para la barra de progreso de la cabecera.
const OPP_STAGES = [
    { id: 's1', label: 'Discovery', state: 'done' },
    { id: 's2', label: 'Qualification', state: 'done' },
    { id: 's3', label: 'Proposal/Quote', state: 'current' },
    { id: 's4', label: 'Negotiation', state: 'todo' },
    { id: 's5', label: 'Closed Won', state: 'todo' }
];

const OPP_KPIS = [
    {
        id: 'amount',
        label: 'Importe',
        sublabel: 'Ampliación del Ecosystem',
        icon: 'utility:moneybag',
        accent: '#2563eb',
        value: 180000,
        display: '$180K',
        format: 'currency',
        symbol: '$',
        delta: 0,
        deltaLabel: 'Sin cambios desde el 11/08',
        deltaTone: 'neutral',
        note: 'Bundle Ecosystem con workshops adicionales y soporte de marketing del Centro de Excelencia.'
    },
    {
        id: 'probability',
        label: 'Probabilidad',
        sublabel: 'La IA la recalcula al 72%',
        icon: 'utility:einstein',
        accent: '#7c3aed',
        value: 80,
        display: '80%',
        format: 'percent',
        delta: -8,
        deltaLabel: '-8 pts según el agente',
        deltaTone: 'bad',
        progress: 72,
        progressColor: '#7c3aed',
        progressLabel: '72% recalculado · la etapa dice 80%',
        note: 'El agente descuenta puntos por la fecha de cierre vencida y por el descuento sin aprobar.'
    },
    {
        id: 'overdue',
        label: 'Cierre vencido',
        sublabel: 'Estaba previsto el 15/09/2026',
        icon: 'utility:warning',
        accent: '#dc2626',
        value: 6,
        display: '6 d',
        format: 'days',
        delta: -6,
        deltaLabel: 'Fuera de plazo',
        deltaTone: 'bad',
        alert: true,
        note: 'Distorsiona el forecast del trimestre. Hay que replanificar la fecha en cuanto finanzas confirme.'
    },
    {
        id: 'stageage',
        label: 'Días en etapa',
        sublabel: 'En Proposal/Quote desde el 11/08',
        icon: 'utility:clock',
        accent: '#d97706',
        value: 41,
        display: '41 d',
        format: 'days',
        delta: 17,
        deltaLabel: '+17 d sobre la media',
        deltaTone: 'bad',
        note: 'La media de la cartera en esta etapa son 24 días. Lleva casi el doble.'
    },
    {
        id: 'discount',
        label: 'Descuento aplicado',
        sublabel: 'Requiere aprobación de nivel 1',
        icon: 'utility:percent',
        accent: '#d97706',
        value: 14,
        display: '14%',
        format: 'percent',
        delta: -4,
        deltaLabel: 'Bajado desde el 18%',
        deltaTone: 'good',
        progress: 70,
        progressColor: '#d97706',
        progressLabel: 'Umbral del 10% superado · aprueba el responsable comercial',
        note: 'Tras la revisión de márgenes del 14/09 bajó del 18% al 14%, pero sigue por encima del umbral.'
    },
    {
        id: 'quote',
        label: 'Presupuesto',
        sublabel: 'Presupuesto AI CoE 2026',
        icon: 'utility:quote',
        accent: '#0891b2',
        value: 1,
        display: 'In Review',
        format: 'text',
        delta: 0,
        deltaLabel: 'Listo para someter',
        deltaTone: 'neutral',
        note: 'Pricing y alcance ya están cuadrados: se puede someter todo en una única submission componible.'
    },
    {
        id: 'activities',
        label: 'Actividades',
        sublabel: '14 completadas · 4 pendientes',
        icon: 'utility:checkin',
        accent: '#16a34a',
        value: 18,
        display: '18',
        format: 'number',
        delta: 14,
        deltaLabel: '78% completado',
        deltaTone: 'good',
        progress: 78,
        progressColor: '#16a34a',
        progressLabel: '14 de 18 cerradas',
        note: 'Cinco reuniones, cuatro emails y nueve tareas desde el descubrimiento de mayo.'
    },
    {
        id: 'lasttouch',
        label: 'Última interacción',
        sublabel: 'Ajuste de descuento del 14/09',
        icon: 'utility:activity',
        accent: '#64748b',
        value: 7,
        display: '7 d',
        format: 'days',
        delta: -7,
        deltaLabel: 'Sin contacto esta semana',
        deltaTone: 'bad',
        note: 'Una semana de silencio con el cierre ya vencido es el mayor riesgo de enfriamiento del trato.'
    }
];

const OPP_DIAGNOSIS = {
    headline: 'Trato maduro y bien trabajado, frenado por un trámite interno',
    recalculated: 72,
    stageProbability: 80,
    confidence: 84,
    paragraphs: [
        'Las 14 actividades cerradas dibujan un ciclo completo y sin agujeros: descubrimiento en mayo, ' +
            'workshop de priorización en junio, validación técnica en julio y defensa ante el comité de innovación ' +
            'el 25 de agosto. El alcance está cerrado y nadie lo discute.',
        'Bajo la probabilidad del 80% al 72% por dos motivos concretos: la fecha de cierre venció hace seis días ' +
            'y el descuento del 14% sigue sin someterse a aprobación. Ninguno es un problema comercial, ' +
            'los dos son trámites que dependen de nosotros.',
        'El único frente realmente externo es Javier Ortega. El director financiero libera el presupuesto ' +
            'y hasta ahora solo ha participado por email. Cerrar eso en la reunión del 23 devuelve el trato a la senda de cierre.'
    ]
};

const OPP_NEXT_ACTIONS = [
    {
        id: 'n1',
        rank: 1,
        title: 'Someter el presupuesto a aprobación',
        detail:
            'Una única submission componible que agrupa pricing y alcance. El 14% cae en el nivel 1 ' +
            'y lo aprueba el responsable comercial, así que se resuelve el mismo día.',
        eta: 'Hoy',
        impact: 'Desbloquea el cierre',
        impactTone: 'good',
        icon: 'utility:approval'
    },
    {
        id: 'n2',
        rank: 2,
        title: 'Generar la propuesta desde el presupuesto',
        detail:
            'Con la plantilla de documento del AI CoE, para que el comité del día 23 tenga el desglose ' +
            'por servicio que pidió finanzas el 03/09.',
        eta: '22/09',
        impact: 'Responde a finanzas',
        impactTone: 'good',
        icon: 'utility:file'
    },
    {
        id: 'n3',
        rank: 3,
        title: 'Generar el contrato y enviarlo a firma',
        detail:
            'Contrato creado desde el presupuesto con las líneas de servicio incluidas y enviado ' +
            'a firma electrónica en cuanto el comité dé el visto bueno.',
        eta: '30/09',
        impact: 'Cierra 180K',
        impactTone: 'good',
        icon: 'utility:signature'
    }
];

const OPP_RISKS = [
    {
        id: 'or1',
        severity: 'Alto',
        severityTone: 'bad',
        title: 'Fecha de cierre vencida hace 6 días',
        detail: 'Ensucia el forecast del trimestre. Replanificar al 30/09 en cuanto finanzas confirme.',
        mitigation: 'Replanificar tras la reunión del 23'
    },
    {
        id: 'or2',
        severity: 'Alto',
        severityTone: 'bad',
        title: 'Descuento del 14% sin aprobar',
        detail: 'Por encima del umbral del 10%. Sin la aprobación no se puede generar el contrato.',
        mitigation: 'Someter hoy mismo'
    },
    {
        id: 'or3',
        severity: 'Medio',
        severityTone: 'warn',
        title: 'El decisor económico no ha tenido reunión',
        detail: 'Javier Ortega solo ha interactuado por email. Es quien libera el presupuesto.',
        mitigation: 'Invitarle al comité del 23'
    },
    {
        id: 'or4',
        severity: 'Bajo',
        severityTone: 'ok',
        title: 'Duda de facturación abierta en soporte',
        detail: 'El caso del desglose de la factura anual sigue en On Hold y lo lleva el mismo contacto.',
        mitigation: 'Cerrarlo junto a la propuesta'
    }
];

const OPP_STAKEHOLDERS = [
    {
        id: 'sh1',
        name: 'Alex Rivera',
        title: 'Chief Innovation Officer',
        role: 'Champion',
        roleTone: 'champion',
        stance: 'A favor',
        stanceTone: 'good',
        influence: 90,
        lastTouch: 'Comité del 25/08',
        initials: 'AR',
        accent: '#16a34a'
    },
    {
        id: 'sh2',
        name: 'Javier Ortega',
        title: 'Director Financiero',
        role: 'Decisor económico',
        roleTone: 'economic',
        stance: 'Sin posicionar',
        stanceTone: 'warn',
        influence: 100,
        lastTouch: 'Email del 03/09',
        initials: 'JO',
        accent: '#d97706'
    },
    {
        id: 'sh3',
        name: 'Thomas Weber',
        title: 'VP de Ingeniería',
        role: 'Prescriptor técnico',
        roleTone: 'technical',
        stance: 'Validado',
        stanceTone: 'good',
        influence: 55,
        lastTouch: 'Validación del 14/07',
        initials: 'TW',
        accent: '#0891b2'
    },
    {
        id: 'sh4',
        name: 'Elena Vidal',
        title: 'VP de Estrategia de Innovación',
        role: 'Usuaria principal',
        roleTone: 'user',
        stance: 'A favor',
        stanceTone: 'good',
        influence: 65,
        lastTouch: 'Workshop del 30/06',
        initials: 'EV',
        accent: '#2563eb'
    }
];

const OPP_CHECKLIST = [
    { id: 'k1', label: 'Alcance y casos de uso validados', state: 'done' },
    { id: 'k2', label: 'Requisitos técnicos confirmados', state: 'done' },
    { id: 'k3', label: 'Configuración del bundle cerrada', state: 'done' },
    { id: 'k4', label: 'Presupuesto presentado al comité', state: 'done' },
    { id: 'k5', label: 'Descuento revisado con el responsable comercial', state: 'done' },
    { id: 'k6', label: 'Aprobación del descuento obtenida', state: 'pending' },
    { id: 'k7', label: 'Presupuesto presupuestariamente confirmado', state: 'pending' },
    { id: 'k8', label: 'Contrato generado y enviado a firma', state: 'todo' }
];

const OPP_TIMELINE = [
    {
        id: 'ot1',
        date: '12 may',
        type: 'Llamada',
        icon: 'utility:call',
        title: 'Alex Rivera plantea ampliar el AI CoE',
        detail: 'Pide una propuesta para el comité de junio.',
        tone: 'done'
    },
    {
        id: 'ot2',
        date: '28 may',
        type: 'Reunión',
        icon: 'utility:event',
        title: 'Sesión de descubrimiento del AI CoE',
        detail: 'Objetivos del Centro de Excelencia y encaje con la membresía.',
        tone: 'done'
    },
    {
        id: 'ot3',
        date: '16 jun',
        type: 'Email',
        icon: 'utility:email',
        title: 'Borrador de alcance y casos de uso',
        detail: 'Cinco casos priorizados enviados a Elena Vidal.',
        tone: 'done'
    },
    {
        id: 'ot4',
        date: '30 jun',
        type: 'Reunión',
        icon: 'utility:event',
        title: 'Workshop de priorización de casos de uso',
        detail: 'Sale la necesidad de dos workshops adicionales.',
        tone: 'done'
    },
    {
        id: 'ot5',
        date: '14 jul',
        type: 'Tarea',
        icon: 'utility:check',
        title: 'Requisitos técnicos validados',
        detail: 'Thomas Weber confirma que no hay bloqueantes.',
        tone: 'done'
    },
    {
        id: 'ot6',
        date: '29 jul',
        type: 'Tarea',
        icon: 'utility:setup',
        title: 'Bundle Ecosystem configurado con los add-ons',
        detail: 'Las reglas de compatibilidad validan el alcance.',
        tone: 'done'
    },
    {
        id: 'ot7',
        date: '11 ago',
        type: 'Email',
        icon: 'utility:email',
        title: 'Presupuesto AI CoE 2026 enviado al comité',
        detail: 'Desglose por servicio y condiciones económicas.',
        tone: 'done'
    },
    {
        id: 'ot8',
        date: '25 ago',
        type: 'Reunión',
        icon: 'utility:event',
        title: 'Propuesta presentada al comité de innovación',
        detail: 'Buena acogida; falta la validación de finanzas.',
        tone: 'done'
    },
    {
        id: 'ot9',
        date: '3 sep',
        type: 'Email',
        icon: 'utility:email',
        title: 'Finanzas pide el desglose de pago Net 45',
        detail: 'Javier Ortega necesita imputarlo a centros de coste.',
        tone: 'done'
    },
    {
        id: 'ot10',
        date: '14 sep',
        type: 'Tarea',
        icon: 'utility:percent',
        title: 'Descuento ajustado del 18% al 14%',
        detail: 'Sigue por encima del umbral: exige aprobación.',
        tone: 'done'
    },
    {
        id: 'ot11',
        date: '22 sep',
        type: 'Llamada',
        icon: 'utility:call',
        title: 'Confirmar la asignación presupuestaria',
        detail: 'En curso con Javier Ortega. Último bloqueante.',
        tone: 'active'
    },
    {
        id: 'ot12',
        date: '23 sep',
        type: 'Reunión',
        icon: 'utility:event',
        title: 'Reunión de cierre con el comité',
        detail: 'Cierre de condiciones y fecha de arranque.',
        tone: 'next'
    },
    {
        id: 'ot13',
        date: '25 sep',
        type: 'Tarea',
        icon: 'utility:approval',
        title: 'Someter el presupuesto a aprobación',
        detail: 'Descuento del 14%, nivel 1.',
        tone: 'next'
    },
    {
        id: 'ot14',
        date: '30 sep',
        type: 'Tarea',
        icon: 'utility:signature',
        title: 'Generar el contrato y enviarlo a firma',
        detail: 'Con las líneas de servicio incluidas.',
        tone: 'next'
    }
];

// ---------------------------------------------------------------------------
// API pública del módulo
// ---------------------------------------------------------------------------

/**
 * Devuelve el modelo de vista completo del panel de cuenta.
 * @returns {object} cabecera, KPIs, resumen del agente, sugerencias, contactos,
 *                   riesgos, línea de tiempo y oportunidades abiertas.
 */
export function getAccountBrief() {
    return {
        today: DEMO_TODAY,
        header: ACCOUNT_HEADER,
        kpis: ACCOUNT_KPIS.map(decorateKpi),
        summary: withParagraphIds(ACCOUNT_SUMMARY),
        suggestions: ACCOUNT_SUGGESTIONS.map(decorateRanked),
        contacts: ACCOUNT_CONTACTS.map(decorateContact),
        risks: ACCOUNT_RISKS.map(decorateRisk),
        timeline: ACCOUNT_TIMELINE.map(decorateTimeline),
        opportunities: ACCOUNT_OPPS.map(decorateOpp)
    };
}

/**
 * Devuelve el modelo de vista completo del panel de oportunidad.
 * @returns {object} cabecera, ruta de etapas, KPIs, diagnóstico del agente,
 *                   próximas acciones, riesgos, decisores, checklist y timeline.
 */
export function getOpportunityBrief() {
    return {
        today: DEMO_TODAY,
        header: OPP_HEADER,
        stages: OPP_STAGES.map(decorateStage),
        kpis: OPP_KPIS.map(decorateKpi),
        diagnosis: withParagraphIds(OPP_DIAGNOSIS),
        nextActions: OPP_NEXT_ACTIONS.map(decorateRanked),
        risks: OPP_RISKS.map(decorateRisk),
        stakeholders: OPP_STAKEHOLDERS.map(decorateStakeholder),
        checklist: OPP_CHECKLIST.map(decorateChecklist),
        timeline: OPP_TIMELINE.map(decorateTimeline)
    };
}

// ---------------------------------------------------------------------------
// Decoradores: precalculan clases y estilos para que los templates no hagan lógica
// ---------------------------------------------------------------------------

// LWC no admite el índice de for:each como key, así que cada párrafo lleva id.
function withParagraphIds(block) {
    return Object.assign({}, block, {
        paragraphs: block.paragraphs.map((text, i) => ({ id: `p${i}`, text }))
    });
}

function decorateKpi(kpi) {
    const deltaClass =
        kpi.deltaTone === 'good' ? 'delta-good' : kpi.deltaTone === 'bad' ? 'delta-bad' : 'delta-neutral';
    return Object.assign({}, kpi, {
        deltaClass,
        showUp: kpi.delta > 0,
        showDown: kpi.delta < 0,
        cardClass: kpi.alert ? 'kpi-card is-alert' : 'kpi-card',
        iconStyle: `background:${kpi.accent};`,
        valueStyle: kpi.alert ? `color:${kpi.accent};` : '',
        hasProgress: typeof kpi.progress === 'number',
        progressStyle: `background:${kpi.progressColor || kpi.accent};`,
        progressWidth: String(kpi.progress || 0),
        isAnimated: kpi.format !== 'text',
        isStatic: kpi.format === 'text'
    });
}

function decorateRanked(item) {
    return Object.assign({}, item, {
        impactClass: item.impactTone === 'good' ? 'impact-good' : 'impact-neutral',
        priorityClass: item.priority === 'Alta' ? 'prio-high' : 'prio-med'
    });
}

function decorateContact(c) {
    return Object.assign({}, c, {
        avatarStyle: `background:${hexToSoft(c.accent)};color:${c.accent};`,
        sentimentClass: toneClass(c.sentimentTone, 'sent'),
        roleClass: `role-${c.roleTone}`
    });
}

function decorateStakeholder(s) {
    return Object.assign({}, s, {
        avatarStyle: `background:${hexToSoft(s.accent)};color:${s.accent};`,
        stanceClass: toneClass(s.stanceTone, 'sent'),
        roleClass: `role-${s.roleTone}`,
        influenceWidth: String(s.influence),
        influenceStyle: `background:${s.accent};`
    });
}

function decorateRisk(r) {
    return Object.assign({}, r, {
        severityClass: toneClass(r.severityTone, 'sev'),
        hasMitigation: Boolean(r.mitigation)
    });
}

function decorateTimeline(t) {
    return Object.assign({}, t, {
        itemClass: `tl-item tl-${t.tone}`,
        isFuture: t.tone === 'next' || t.tone === 'active'
    });
}

function decorateChecklist(k) {
    const icons = { done: 'utility:check', pending: 'utility:clock', todo: 'utility:routing_offline' };
    return Object.assign({}, k, {
        itemClass: `check-item check-${k.state}`,
        icon: icons[k.state] || 'utility:routing_offline'
    });
}

function decorateStage(s) {
    return Object.assign({}, s, {
        stageClass: `stage-step stage-${s.state}`
    });
}

function decorateOpp(o) {
    return Object.assign({}, o, {
        toneClass: `status-${o.tone}`,
        barWidthStr: String(o.barWidth),
        isLinked: Boolean(o.recordId),
        detail: Object.assign({}, o.detail, {
            name: o.name,
            stage: o.stage,
            amount: o.amount,
            close: o.close,
            recordId: o.recordId,
            headStyle: `background:${o.detail.accent};`,
            kpis: o.detail.kpis.map((k) =>
                Object.assign({}, k, {
                    tileClass: `od-tile od-${k.tone}`,
                    hasFoot: Boolean(k.foot)
                })
            )
        })
    });
}

// Convierte un hex en su versión suave (fondo de icono) sin dependencias externas.
function hexToSoft(hex) {
    const r = parseInt(hex.slice(1, 3), 16);
    const g = parseInt(hex.slice(3, 5), 16);
    const b = parseInt(hex.slice(5, 7), 16);
    return `rgba(${r}, ${g}, ${b}, 0.12)`;
}

function toneClass(tone, prefix) {
    if (tone === 'good') {
        return `${prefix}-good`;
    }
    if (tone === 'bad') {
        return `${prefix}-bad`;
    }
    if (tone === 'warn') {
        return `${prefix}-warn`;
    }
    return `${prefix}-neutral`;
}
