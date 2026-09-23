/*
 * Rellena de actividad la oportunidad de demo 'S4G - AI CoE': reuniones, llamadas,
 * emails y tareas que van del descubrimiento hasta los siguientes pasos de cierre
 * (aprobación del descuento, propuesta DocGen, contrato y firma).
 *
 * Además repara las actividades que seedPnpS4GService.apex creó cuando la
 * oportunidad todavía no existía y que quedaron con WhatId vacío.
 *
 * Idempotente: hace match por asunto.
 */

Account acc = [SELECT Id FROM Account WHERE Name = 'S4G' LIMIT 1];

// La oportunidad se resuelve SIEMPRE a través de la cuenta. En la org quedó una
// copia huérfana de un seed antiguo con AccountId vacío y buscar solo por nombre
// cargaba los datos en la copia equivocada.
Opportunity opp = [
    SELECT Id FROM Opportunity
    WHERE Name = 'S4G - AI CoE' AND AccountId = :acc.Id
    LIMIT 1
];

/* ---------- Migrar lo que quedó colgado de la copia huérfana ---------- */

List<Opportunity> strayOpps = [
    SELECT Id FROM Opportunity
    WHERE Name = 'S4G - AI CoE' AND AccountId = null
];

if (!strayOpps.isEmpty()) {
    Set<Id> strayIds = new Map<Id, Opportunity>(strayOpps).keySet();

    List<Task> strayTasks = [SELECT Id, WhatId FROM Task WHERE WhatId IN :strayIds];
    for (Task t : strayTasks) {
        t.WhatId = opp.Id;
    }
    if (!strayTasks.isEmpty()) { update strayTasks; }

    List<Event> strayEvents = [SELECT Id, WhatId FROM Event WHERE WhatId IN :strayIds];
    for (Event e : strayEvents) {
        e.WhatId = opp.Id;
    }
    if (!strayEvents.isEmpty()) { update strayEvents; }

    System.debug('Actividades migradas desde la oportunidad huérfana: '
        + (strayTasks.size() + strayEvents.size()));
}

// El presupuesto de la demo también quedó sin oportunidad en el seed antiguo.
List<Quote> strayQuotes = [
    SELECT Id, OpportunityId FROM Quote
    WHERE Name = 'Presupuesto AI CoE 2026' AND OpportunityId = null
];
for (Quote q : strayQuotes) {
    q.OpportunityId = opp.Id;
}
if (!strayQuotes.isEmpty()) {
    // Parcial: si el presupuesto no comparte catálogo con la oportunidad, el
    // resto del script debe seguir adelante igualmente.
    Database.update(strayQuotes, false);
}

Map<String, Id> contactByLastName = new Map<String, Id>();
for (Contact c : [SELECT Id, LastName FROM Contact WHERE AccountId = :acc.Id]) {
    contactByLastName.put(c.LastName, c.Id);
}

Id cRivera = contactByLastName.get('Rivera');
Id cVidal  = contactByLastName.get('Vidal');
Id cOrtega = contactByLastName.get('Ortega');
Id cWeber  = contactByLastName.get('Weber');

/* ---------- Reparar las actividades huérfanas ---------- */

Set<String> orphanTaskSubjects = new Set<String>{
    'Email: propuesta de ampliación AI CoE',
    'Revisar condiciones de descuento con el responsable comercial',
    'Llamada de seguimiento de la asignación presupuestaria'
};

List<Task> orphanTasks = [
    SELECT Id, Subject, Status, WhatId FROM Task
    WHERE Subject IN :orphanTaskSubjects AND (WhatId = null OR WhatId = :opp.Id)
];
for (Task t : orphanTasks) {
    t.WhatId = opp.Id;
    // La llamada de seguimiento de agosto ya se hizo: es la que desembocó en la
    // petición de desglose de finanzas y en el ajuste de descuento de septiembre.
    if (t.Subject == 'Llamada de seguimiento de la asignación presupuestaria') {
        t.Status = 'Completed';
    }
}
if (!orphanTasks.isEmpty()) { update orphanTasks; }

List<Event> orphanEvents = [
    SELECT Id, WhatId FROM Event
    WHERE Subject = 'Revisión de propuesta de ampliación' AND WhatId = null
];
for (Event e : orphanEvents) {
    e.WhatId = opp.Id;
}
if (!orphanEvents.isEmpty()) { update orphanEvents; }

System.debug('Actividades huérfanas reasignadas: '
    + (orphanTasks.size() + orphanEvents.size()));

/* ---------- Tareas, llamadas y emails de la oportunidad ---------- */

Set<String> existingTasks = new Set<String>();
for (Task t : [SELECT Subject FROM Task WHERE WhatId = :opp.Id OR AccountId = :acc.Id]) {
    existingTasks.add(t.Subject);
}

List<Task> tasks = new List<Task>{
    new Task(Subject = 'Llamada: Alex Rivera plantea ampliar el AI CoE', TaskSubtype = 'Call',
        Status = 'Completed', Priority = 'Normal', ActivityDate = Date.newInstance(2026, 5, 12),
        WhoId = cRivera, WhatId = opp.Id,
        Description = 'Alex traslada que el comité quiere escalar el Centro de Excelencia de IA '
            + 'con más workshops y refuerzo de marketing. Pide una propuesta para el comité de junio.'),
    new Task(Subject = 'Enviar borrador de alcance y casos de uso del CoE', TaskSubtype = 'Email',
        Status = 'Completed', Priority = 'Normal', ActivityDate = Date.newInstance(2026, 6, 16),
        WhoId = cVidal, WhatId = opp.Id,
        Description = 'Borrador con los cinco casos de uso priorizados y el alcance de servicios '
            + 'del bundle Ecosystem que cubre cada uno.'),
    new Task(Subject = 'Validar requisitos técnicos con el equipo de ingeniería', TaskSubtype = 'Task',
        Status = 'Completed', Priority = 'Normal', ActivityDate = Date.newInstance(2026, 7, 14),
        WhoId = cWeber, WhatId = opp.Id,
        Description = 'Thomas valida la integración con su plataforma de datos. Sin bloqueantes '
            + 'técnicos para arrancar en el cuarto trimestre.'),
    new Task(Subject = 'Configurar el bundle Ecosystem con los add-ons del CoE', TaskSubtype = 'Task',
        Status = 'Completed', Priority = 'High', ActivityDate = Date.newInstance(2026, 7, 29),
        WhatId = opp.Id,
        Description = 'Configuración en el Product Configurator: Ecosystem más workshops '
            + 'adicionales y soporte de marketing. Las reglas de compatibilidad validan el alcance.'),
    new Task(Subject = 'Enviar el presupuesto AI CoE 2026 al comité', TaskSubtype = 'Email',
        Status = 'Completed', Priority = 'High', ActivityDate = Date.newInstance(2026, 8, 11),
        WhoId = cRivera, WhatId = opp.Id,
        Description = 'Enviada la propuesta generada desde el presupuesto, con el desglose por '
            + 'servicio y las condiciones económicas.'),
    new Task(Subject = 'Email: Javier Ortega pide el desglose de pago Net 45', TaskSubtype = 'Email',
        Status = 'Completed', Priority = 'Normal', ActivityDate = Date.newInstance(2026, 9, 3),
        WhoId = cOrtega, WhatId = opp.Id,
        Description = 'Finanzas pide el desglose por servicio para imputar la ampliación a los '
            + 'centros de coste y confirmar el calendario de facturación.'),
    new Task(Subject = 'Ajustar el descuento tras la revisión de márgenes', TaskSubtype = 'Task',
        Status = 'Completed', Priority = 'High', ActivityDate = Date.newInstance(2026, 9, 14),
        WhatId = opp.Id,
        Description = 'El descuento baja del 18% al 14% tras la revisión con el responsable '
            + 'comercial. Sigue por encima del umbral, así que exige aprobación de nivel 1.'),
    new Task(Subject = 'Confirmar la asignación presupuestaria con Javier Ortega', TaskSubtype = 'Call',
        Status = 'In Progress', Priority = 'High', ActivityDate = Date.newInstance(2026, 9, 22),
        WhoId = cOrtega, WhatId = opp.Id,
        Description = 'Es el último bloqueante para cerrar. La fecha de cierre ya ha vencido: '
            + 'confirmar liberación del presupuesto y replanificar el cierre.'),
    new Task(Subject = 'Someter el presupuesto a aprobación de descuento', TaskSubtype = 'Task',
        Status = 'Not Started', Priority = 'High', ActivityDate = Date.newInstance(2026, 9, 25),
        WhatId = opp.Id,
        Description = 'Una única submission que compone pricing y alcance. El 14% de descuento '
            + 'cae en el nivel 1 y lo aprueba el responsable comercial.'),
    new Task(Subject = 'Generar el contrato y enviarlo a firma', TaskSubtype = 'Task',
        Status = 'Not Started', Priority = 'Normal', ActivityDate = Date.newInstance(2026, 9, 30),
        WhoId = cOrtega, WhatId = opp.Id,
        Description = 'Contrato generado desde el presupuesto con las líneas de servicio incluidas '
            + 'y enviado a firma con el conector de DocuSign.')
};

List<Task> tasksToInsert = new List<Task>();
for (Task t : tasks) {
    if (existingTasks.contains(t.Subject)) { continue; }
    tasksToInsert.add(t);
}
if (!tasksToInsert.isEmpty()) { insert tasksToInsert; }
System.debug('Tareas creadas: ' + tasksToInsert.size());

/* ---------- Reuniones ---------- */

Set<String> existingEvents = new Set<String>();
for (Event e : [SELECT Subject FROM Event WHERE WhatId = :opp.Id OR AccountId = :acc.Id]) {
    existingEvents.add(e.Subject);
}

List<Event> events = new List<Event>{
    new Event(Subject = 'Sesión de descubrimiento del AI CoE', DurationInMinutes = 90,
        ActivityDateTime = Datetime.newInstance(2026, 5, 28, 10, 0, 0),
        WhoId = cRivera, WhatId = opp.Id,
        Description = 'Alex Rivera y Elena Vidal detallan los objetivos del Centro de Excelencia '
            + 'para el próximo ejercicio y el encaje con la membresía vigente.'),
    new Event(Subject = 'Workshop de priorización de casos de uso de IA', DurationInMinutes = 240,
        ActivityDateTime = Datetime.newInstance(2026, 6, 30, 9, 30, 0),
        WhoId = cVidal, WhatId = opp.Id,
        Description = 'Sesión de trabajo con innovación e ingeniería. Salen cinco casos de uso '
            + 'priorizados y la necesidad de dos workshops adicionales.'),
    new Event(Subject = 'Presentación de la propuesta al comité de innovación',
        DurationInMinutes = 60,
        ActivityDateTime = Datetime.newInstance(2026, 8, 25, 16, 0, 0),
        WhoId = cRivera, WhatId = opp.Id,
        Description = 'Defensa de la propuesta ante el comité. Buena acogida del alcance; '
            + 'queda pendiente la validación presupuestaria de finanzas.'),
    new Event(Subject = 'Reunión de cierre con el comité de innovación', DurationInMinutes = 60,
        ActivityDateTime = Datetime.newInstance(2026, 9, 23, 11, 0, 0),
        WhoId = cRivera, WhatId = opp.Id,
        Description = 'Cierre de condiciones y confirmación de la fecha de arranque del programa.')
};

List<Event> eventsToInsert = new List<Event>();
for (Event e : events) {
    if (existingEvents.contains(e.Subject)) { continue; }
    eventsToInsert.add(e);
}
if (!eventsToInsert.isEmpty()) { insert eventsToInsert; }
System.debug('Reuniones creadas: ' + eventsToInsert.size());
