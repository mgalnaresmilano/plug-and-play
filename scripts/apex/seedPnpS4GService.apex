/*
 * Crea los casos de servicio y toda la actividad (tareas, llamadas, emails y reuniones)
 * de la cuenta de demo S4G, más los emails recibidos sobre los casos.
 * Idempotente: hace match por asunto.
 */

Account acc = [SELECT Id FROM Account WHERE Name = 'S4G' LIMIT 1];

Map<String, Id> contactByLastName = new Map<String, Id>();
for (Contact c : [SELECT Id, LastName FROM Contact WHERE AccountId = :acc.Id]) {
    contactByLastName.put(c.LastName, c.Id);
}
Map<String, Id> oppByName = new Map<String, Id>();
for (Opportunity o : [SELECT Id, Name FROM Opportunity WHERE AccountId = :acc.Id]) {
    oppByName.put(o.Name, o.Id);
}

/* ---------- Casos ---------- */

Set<String> existingCases = new Set<String>();
for (Case c : [SELECT Subject FROM Case WHERE AccountId = :acc.Id]) {
    existingCases.add(c.Subject);
}

List<Case> cases = new List<Case>{
    new Case(
        Subject = 'Acceso al Playbook no disponible para tres usuarios',
        Description = 'Tres usuarios del equipo de innovación no pueden acceder al Playbook incluido '
            + 'en la membresía. El error aparece al validar el correo corporativo.',
        Status = 'Closed', Origin = 'Phone', Priority = 'High', Type = 'Problem',
        Reason = 'Existing problem', ContactId = contactByLastName.get('Vidal')
    ),
    new Case(
        Subject = 'Solicitud de cambio de fecha del Expo Day',
        Description = 'El socio pide adelantar el Expo Day dos semanas para hacerlo coincidir '
            + 'con su comité de innovación trimestral.',
        Status = 'Closed', Origin = 'Email', Priority = 'Medium', Type = 'Question',
        Reason = 'Instructions not clear', ContactId = contactByLastName.get('Rivera')
    ),
    new Case(
        Subject = 'Retraso en la publicación de la nota de prensa',
        Description = 'La nota de prensa del partnership se publicó con dos días de retraso '
            + 'respecto a lo acordado. Marta Ruiz solicita revisión del proceso de difusión.',
        Status = 'Escalated', Origin = 'Email', Priority = 'High', Type = 'Problem',
        Reason = 'New problem', ContactId = contactByLastName.get('Ruiz')
    ),
    new Case(
        Subject = 'Duda sobre el desglose de la factura anual',
        Description = 'Finanzas solicita el detalle por servicio de la factura de la membresía '
            + 'anual para poder imputarla a los centros de coste internos.',
        Status = 'On Hold', Origin = 'Phone', Priority = 'Medium', Type = 'Question',
        Reason = 'Complex functionality', ContactId = contactByLastName.get('Ortega')
    ),
    new Case(
        Subject = 'Petición de informe de mercado adicional',
        Description = 'El socio pide un informe de mercado extra sobre observabilidad de modelos, '
            + 'fuera del alcance contratado. Pendiente de valorar como add-on.',
        Status = 'New', Origin = 'Web', Priority = 'Low', Type = 'Feature Request',
        ContactId = contactByLastName.get('Weber')
    ),
    new Case(
        Subject = 'Error en el enlace de registro del evento',
        Description = 'El enlace de registro de la landing del evento devolvía un error 404 '
            + 'para los asistentes externos. Corregido por el equipo de marketing.',
        Status = 'Closed', Origin = 'Web', Priority = 'Medium', Type = 'Problem',
        Reason = 'Existing problem', ContactId = contactByLastName.get('Ruiz')
    )
};

List<Case> casesToInsert = new List<Case>();
for (Case c : cases) {
    if (existingCases.contains(c.Subject)) { continue; }
    c.AccountId = acc.Id;
    casesToInsert.add(c);
}
if (!casesToInsert.isEmpty()) { insert casesToInsert; }
System.debug('Casos creados: ' + casesToInsert.size());

/* ---------- Emails recibidos sobre los casos ---------- */

Map<String, Id> caseBySubject = new Map<String, Id>();
for (Case c : [SELECT Id, Subject FROM Case WHERE AccountId = :acc.Id]) {
    caseBySubject.put(c.Subject, c.Id);
}
Set<String> existingEmails = new Set<String>();
for (EmailMessage e : [SELECT Subject FROM EmailMessage WHERE Parent.AccountId = :acc.Id]) {
    existingEmails.add(e.Subject);
}

List<EmailMessage> emails = new List<EmailMessage>();
if (caseBySubject.containsKey('Retraso en la publicación de la nota de prensa')
    && !existingEmails.contains('RE: Nota de prensa del partnership')) {
    emails.add(new EmailMessage(
        ParentId = caseBySubject.get('Retraso en la publicación de la nota de prensa'),
        Subject = 'RE: Nota de prensa del partnership',
        TextBody = 'Buenos días,\n\nOs confirmo que la nota se publicó el jueves en lugar del martes. '
            + 'Nos gustaría entender qué pasó para que no vuelva a ocurrir en el próximo evento.\n\n'
            + 'Gracias,\nMarta Ruiz\nDirectora de Marketing Corporativo, S4G',
        FromAddress = 'marta.ruiz@s4g.example.com', FromName = 'Marta Ruiz',
        ToAddress = 'partners@pnptc.example.com',
        Incoming = true, Status = '1',
        MessageDate = Datetime.newInstance(2026, 6, 18, 9, 24, 0)
    ));
}
if (caseBySubject.containsKey('Duda sobre el desglose de la factura anual')
    && !existingEmails.contains('Detalle por servicio de la factura anual')) {
    emails.add(new EmailMessage(
        ParentId = caseBySubject.get('Duda sobre el desglose de la factura anual'),
        Subject = 'Detalle por servicio de la factura anual',
        TextBody = 'Hola,\n\nPara poder imputar la membresía a nuestros centros de coste necesitamos '
            + 'el desglose por servicio del bundle Ecosystem.\n\n¿Podéis enviarlo antes del cierre de mes?'
            + '\n\nUn saludo,\nJavier Ortega\nDirector Financiero, S4G',
        FromAddress = 'javier.ortega@s4g.example.com', FromName = 'Javier Ortega',
        ToAddress = 'billing@pnptc.example.com',
        Incoming = true, Status = '1',
        MessageDate = Datetime.newInstance(2026, 7, 29, 16, 5, 0)
    ));
}
if (!emails.isEmpty()) { insert emails; }
System.debug('Emails de caso creados: ' + emails.size());

/* ---------- Tareas, llamadas y emails de la cuenta ---------- */

Set<String> existingTasks = new Set<String>();
for (Task t : [SELECT Subject FROM Task WHERE AccountId = :acc.Id]) {
    existingTasks.add(t.Subject);
}

Id cRivera = contactByLastName.get('Rivera');
Id cVidal  = contactByLastName.get('Vidal');
Id cOrtega = contactByLastName.get('Ortega');
Id cRuiz   = contactByLastName.get('Ruiz');
Id cWeber  = contactByLastName.get('Weber');
Id oppAiCoe    = oppByName.get('S4G - AI CoE');
Id oppWorkshop = oppByName.get('S4G - Workshops adicionales Q3');
Id oppEvento   = oppByName.get('S4G - Evento de innovación Madrid');
Id oppRenov    = oppByName.get('S4G - Renovación Ecosystem 2027');

List<Task> tasks = new List<Task>{
    new Task(Subject = 'Llamada de arranque del programa AI CoE', TaskSubtype = 'Call',
        Status = 'Completed', Priority = 'Normal', ActivityDate = Date.newInstance(2026, 2, 10),
        WhoId = cRivera, WhatId = acc.Id,
        Description = 'Repaso de objetivos del año y calendario de Expo Days. Alex confirma '
            + 'el foco en IA generativa aplicada a atención al cliente.'),
    new Task(Subject = 'Enviar dossier de startups preseleccionadas', TaskSubtype = 'Email',
        Status = 'Completed', Priority = 'Normal', ActivityDate = Date.newInstance(2026, 3, 4),
        WhoId = cVidal, WhatId = acc.Id,
        Description = 'Enviadas 18 fichas de startups de las tres verticales prioritarias.'),
    new Task(Subject = 'Preparar sesión técnica de evaluación', TaskSubtype = 'Task',
        Status = 'Completed', Priority = 'Normal', ActivityDate = Date.newInstance(2026, 3, 20),
        WhoId = cWeber, WhatId = acc.Id,
        Description = 'Agenda de la sesión de evaluación técnica con el equipo de ingeniería.'),
    new Task(Subject = 'Seguimiento post Expo Day', TaskSubtype = 'Call',
        Status = 'Completed', Priority = 'High', ActivityDate = Date.newInstance(2026, 4, 28),
        WhoId = cVidal, WhatId = acc.Id,
        Description = 'Seis startups pasan a reunión de seguimiento. Se detecta margen de mejora '
            + 'en la difusión en redes.'),
    new Task(Subject = 'Email: propuesta de ampliación AI CoE', TaskSubtype = 'Email',
        Status = 'Completed', Priority = 'High', ActivityDate = Date.newInstance(2026, 6, 2),
        WhoId = cRivera, WhatId = oppAiCoe,
        Description = 'Enviada la propuesta de ampliación con el detalle de workshops y soporte de marketing.'),
    new Task(Subject = 'Revisar condiciones de descuento con el responsable comercial',
        TaskSubtype = 'Task', Status = 'Completed', Priority = 'High',
        ActivityDate = Date.newInstance(2026, 6, 10), WhatId = oppAiCoe,
        Description = 'El descuento solicitado supera el umbral y requiere aprobación de HQ.'),
    new Task(Subject = 'Email: confirmación de condiciones de pago Net 45', TaskSubtype = 'Email',
        Status = 'Completed', Priority = 'Normal', ActivityDate = Date.newInstance(2026, 7, 1),
        WhoId = cOrtega, WhatId = acc.Id,
        Description = 'Javier confirma Net 45 y facturación anual anticipada contra Plug & Play, LLC.'),
    new Task(Subject = 'Enviar informe trimestral de mercado', TaskSubtype = 'Email',
        Status = 'Completed', Priority = 'Normal', ActivityDate = Date.newInstance(2026, 7, 22),
        WhoId = cWeber, WhatId = acc.Id,
        Description = 'Informe de tendencias de IA generativa del segundo trimestre.'),
    new Task(Subject = 'Cerrar fechas de los dos workshops adicionales', TaskSubtype = 'Task',
        Status = 'In Progress', Priority = 'High', ActivityDate = Date.newInstance(2026, 9, 5),
        WhoId = cVidal, WhatId = oppWorkshop,
        Description = 'Pendiente de confirmar disponibilidad de los facilitadores.'),
    new Task(Subject = 'Preparar propuesta de formato del evento de Madrid', TaskSubtype = 'Task',
        Status = 'Not Started', Priority = 'Normal', ActivityDate = Date.newInstance(2026, 9, 18),
        WhoId = cRuiz, WhatId = oppEvento,
        Description = 'Formato, aforo y plan de medios del demo day.'),
    new Task(Subject = 'Llamada de seguimiento de la asignación presupuestaria', TaskSubtype = 'Call',
        Status = 'Not Started', Priority = 'High', ActivityDate = Date.newInstance(2026, 8, 28),
        WhoId = cRivera, WhatId = oppAiCoe,
        Description = 'Confirmar si el comité de innovación ha liberado el presupuesto.'),
    new Task(Subject = 'Preparar revisión anual de valor para la renovación', TaskSubtype = 'Task',
        Status = 'Not Started', Priority = 'Normal', ActivityDate = Date.newInstance(2026, 10, 15),
        WhoId = cRivera, WhatId = oppRenov,
        Description = 'Recopilar métricas de dealflow, eventos y cobertura para justificar el incremento.')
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
for (Event e : [SELECT Subject FROM Event WHERE AccountId = :acc.Id]) {
    existingEvents.add(e.Subject);
}

List<Event> events = new List<Event>{
    new Event(Subject = 'Kick-off del programa AI CoE', DurationInMinutes = 90,
        ActivityDateTime = Datetime.newInstance(2026, 2, 10, 10, 0, 0),
        WhoId = cRivera, WhatId = acc.Id,
        Description = 'Sesión inicial con el patrocinador ejecutivo y el equipo de innovación.'),
    new Event(Subject = 'Expo Day de primavera', DurationInMinutes = 480,
        ActivityDateTime = Datetime.newInstance(2026, 4, 23, 9, 0, 0),
        WhoId = cVidal, WhatId = acc.Id,
        Description = '18 startups presentadas ante el equipo de innovación y tecnología.'),
    new Event(Subject = 'Revisión de propuesta de ampliación', DurationInMinutes = 60,
        ActivityDateTime = Datetime.newInstance(2026, 6, 5, 16, 0, 0),
        WhoId = cRivera, WhatId = oppAiCoe,
        Description = 'Presentación de la propuesta de ampliación del Centro de Excelencia.'),
    new Event(Subject = 'Comité trimestral de seguimiento', DurationInMinutes = 60,
        ActivityDateTime = Datetime.newInstance(2026, 9, 10, 11, 0, 0),
        WhoId = cVidal, WhatId = acc.Id,
        Description = 'Seguimiento de KPIs del programa y priorización del siguiente ciclo.')
};

List<Event> eventsToInsert = new List<Event>();
for (Event e : events) {
    if (existingEvents.contains(e.Subject)) { continue; }
    eventsToInsert.add(e);
}
if (!eventsToInsert.isEmpty()) { insert eventsToInsert; }
System.debug('Reuniones creadas: ' + eventsToInsert.size());
