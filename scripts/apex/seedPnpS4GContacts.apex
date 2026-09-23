/*
 * Crea el equipo de contactos y las notas de la cuenta de demo S4G.
 * Idempotente: hace match por nombre completo (contactos) y por titulo (notas).
 */

Account acc = [SELECT Id FROM Account WHERE Name = 'S4G' LIMIT 1];

Map<String, Contact> existing = new Map<String, Contact>();
for (Contact c : [SELECT Id, FirstName, LastName FROM Contact WHERE AccountId = :acc.Id]) {
    existing.put(((c.FirstName == null ? '' : c.FirstName) + ' ' + c.LastName).trim().toLowerCase(), c);
}

List<Contact> desired = new List<Contact>{
    new Contact(
        FirstName = 'Alex', LastName = 'Rivera',
        Title = 'Chief Innovation Officer',
        Department = 'Innovación Corporativa',
        Email = 'alex.rivera@s4g.example.com',
        Phone = '+1 650 555 0150', MobilePhone = '+1 650 555 0151',
        LeadSource = 'Referral',
        Description = 'Patrocinador ejecutivo del programa. Es quien firma la renovación '
            + 'y el interlocutor principal con el equipo de Partners Access.'
    ),
    new Contact(
        FirstName = 'Elena', LastName = 'Vidal',
        Title = 'VP de Estrategia de Innovación',
        Department = 'Innovación Corporativa',
        Email = 'elena.vidal@s4g.example.com',
        Phone = '+34 91 555 0120', MobilePhone = '+34 600 555 120',
        LeadSource = 'Partner',
        Description = 'Responsable del día a día del programa desde la delegación de Madrid. '
            + 'Define las prioridades de dealflow y valida los workshops.'
    ),
    new Contact(
        FirstName = 'Javier', LastName = 'Ortega',
        Title = 'Director Financiero',
        Department = 'Finanzas',
        Email = 'javier.ortega@s4g.example.com',
        Phone = '+34 91 555 0122',
        LeadSource = 'Referral',
        Description = 'Contacto de facturación. Valida condiciones de pago (Net 45) y '
            + 'recibe las facturas de la membresía.'
    ),
    new Contact(
        FirstName = 'Marta', LastName = 'Ruiz',
        Title = 'Directora de Marketing Corporativo',
        Department = 'Marketing',
        Email = 'marta.ruiz@s4g.example.com',
        Phone = '+34 91 555 0124', MobilePhone = '+34 600 555 124',
        LeadSource = 'Marketing Event',
        Description = 'Coordina los servicios de marketing del bundle: notas de prensa, '
            + 'redes sociales y diseño de los eventos de partnership.'
    ),
    new Contact(
        FirstName = 'Thomas', LastName = 'Weber',
        Title = 'VP de Ingeniería',
        Department = 'Tecnología',
        Email = 'thomas.weber@s4g.example.com',
        Phone = '+49 89 555 0130',
        LeadSource = 'Website',
        Description = 'Evaluador técnico de las startups presentadas en el dealflow. '
            + 'Participa en las sesiones de proof of concept.'
    )
};

List<Contact> toSave = new List<Contact>();
for (Contact c : desired) {
    String key = (c.FirstName + ' ' + c.LastName).toLowerCase();
    if (existing.containsKey(key)) {
        c.Id = existing.get(key).Id;
    } else {
        c.AccountId = acc.Id;
    }
    toSave.add(c);
}
upsert toSave;
System.debug('Contactos procesados: ' + toSave.size());

Set<String> existingTitles = new Set<String>();
for (ContentDocumentLink l : [
    SELECT ContentDocument.Title FROM ContentDocumentLink WHERE LinkedEntityId = :acc.Id
]) {
    existingTitles.add(l.ContentDocument.Title);
}

Map<String, String> noteBodies = new Map<String, String>{
    'Reunión de arranque del programa AI CoE' =>
        '<p>Sesión inicial con Alex Rivera y Elena Vidal para fijar los objetivos del primer año '
      + 'de membresía Ecosystem.</p><p>Acuerdos: dos Expo Days al año, foco de dealflow en IA generativa '
      + 'aplicada a atención al cliente, y un informe trimestral de mercado. Se descarta por ahora el '
      + 'servicio de POC hasta cerrar el presupuesto de innovación.</p>',
    'Prioridades de dealflow para el próximo ciclo' =>
        '<p>Elena Vidal traslada las tres verticales prioritarias: agentes conversacionales, '
      + 'observabilidad de modelos y gobierno del dato.</p><p>Pide que el dealflow filtre startups '
      + 'con producto en producción y clientes de referencia en Europa. Thomas Weber se incorpora '
      + 'como evaluador técnico de las sesiones.</p>',
    'Feedback del Expo Day de primavera' =>
        '<p>Valoración muy positiva del Expo Day: 18 startups presentadas, 6 pasaron a reunión '
      + 'de seguimiento.</p><p>Punto de mejora señalado por Marta Ruiz: la difusión en redes se '
      + 'publicó con dos días de retraso. Se acuerda ampliar el servicio de soporte de marketing '
      + 'en el siguiente ciclo.</p>',
    'Condiciones comerciales para la renovación' =>
        '<p>Javier Ortega confirma condiciones de pago Net 45 y facturación anual anticipada '
      + 'contra la entidad Plug &amp; Play, LLC.</p><p>Solicita mantener el descuento del ciclo '
      + 'anterior en la renovación y añadir dos workshops adicionales. Queda pendiente la '
      + 'aprobación del responsable comercial por superar el umbral de descuento.</p>'
};

List<ContentNote> newNotes = new List<ContentNote>();
for (String title : noteBodies.keySet()) {
    if (!existingTitles.contains(title)) {
        newNotes.add(new ContentNote(Title = title, Content = Blob.valueOf(noteBodies.get(title))));
    }
}

if (!newNotes.isEmpty()) {
    insert newNotes;
    List<ContentDocumentLink> links = new List<ContentDocumentLink>();
    for (ContentNote n : newNotes) {
        links.add(new ContentDocumentLink(
            ContentDocumentId = n.Id,
            LinkedEntityId = acc.Id,
            ShareType = 'V',
            Visibility = 'AllUsers'
        ));
    }
    insert links;
}
System.debug('Notas nuevas creadas: ' + newNotes.size());
