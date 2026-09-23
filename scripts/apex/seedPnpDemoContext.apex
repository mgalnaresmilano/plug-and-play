/*
 * Rellena los campos de contexto Plug & Play de la oportunidad S4G - AI CoE y
 * de su presupuesto "Presupuesto AI CoE 2026".
 *
 * Idempotente: hace match por nombre y sobrescribe siempre los mismos valores.
 *
 * Los valores de entrega estan atados a lo que hay en la quote:
 *  - Ecosystem se cotiza a 200.000 USD, que es el precio base sin uplift de
 *    atributos, y esa combinacion es 2 workshops / 8 horas de marketing.
 *  - La quote incluye Event Design & Branding Materials, servicio presencial
 *    que la regla CML R3 excluye cuando el formato del evento es Virtual.
 */

// Filtrado por cuenta, no solo por nombre: en la org quedo una oportunidad
// huerfana con el mismo nombre y sin Account de una carga anterior.
List<Opportunity> opps = [
    SELECT Id, Name
    FROM Opportunity
    WHERE Name = 'S4G - AI CoE'
      AND Account.Name = 'S4G'
];

if (opps.isEmpty()) {
    throw new IllegalArgumentException('No existe la oportunidad S4G - AI CoE');
}

for (Opportunity o : opps) {
    o.PnP_Executive_Sponsor__c = 'Elena Ferrer - Chief Innovation Officer, S4G';
    o.PnP_Innovation_Committee_Date__c = Date.newInstance(2026, 9, 15);
    o.PnP_Main_Competitor__c = 'Mind the Bridge';
    o.PnP_Competitive_Position__c = 'Líder';
    o.PnP_Risk_Level__c = 'Medio';
    o.PnP_Decision_Process__c =
        'Elena Ferrer (CIO) presenta el caso al comité de innovación del 15 de septiembre. '
        + 'El comité valida el encaje estratégico y libera la partida presupuestaria; '
        + 'a partir de ahí Javier Ruiz (CFO) firma si el importe no supera los 200.000 USD, '
        + 'umbral por encima del cual haría falta aprobación del consejo. '
        + 'Compras solo interviene para validar las condiciones de pago (Net 30).';
    o.PnP_Business_Case__c =
        'S4G quiere pasar de proyectos de IA aislados a un Centro de Excelencia con gobierno propio. '
        + 'Objetivo declarado: cerrar 3 pilotos con startups del ecosistema en los primeros 12 meses '
        + 'y reducir de 9 a 4 meses el tiempo medio entre la idea y el piloto en producción. '
        + 'Miden el retorno con el número de pilotos que pasan a producción y el coste medio por piloto, '
        + 'que hoy se les va a unos 120.000 USD cuando lo hacen con una consultora externa.';
    o.PnP_Expected_Scope__c =
        'Renovación de la membresía Ecosystem más un paquete de servicios de apoyo al CoE: '
        + 'informe de investigación de mercado e industria, presencia en el Expo anual, '
        + 'acceso al Playbook y diseño y materiales de marca para el evento de lanzamiento en Madrid. '
        + 'Fuera de alcance en esta fase: programa a medida y horas adicionales de POC, '
        + 'que se cotizarían por separado en 2027.';
    o.PnP_Risk_Notes__c =
        'Riesgo principal: la partida presupuestaria depende del comité de innovación y aún no está asignada. '
        + 'Mitigación: la propuesta mantiene el precio hasta el 15 de octubre y se ha preparado una versión '
        + 'reducida sin el evento de Madrid por si el comité recorta. '
        + 'Riesgo secundario: Mind the Bridge ha ofrecido un programa de scouting más barato. '
        + 'Mitigación: ninguno de sus programas da acceso a la red de corporates de Silicon Valley, '
        + 'que es el motivo por el que S4G entró en el ecosistema en 2024.';
}

update opps;
System.debug('Oportunidades actualizadas: ' + opps.size());

// Filtrado por oportunidad, no solo por nombre: en la org hay un presupuesto
// huerfano con el mismo nombre y sin descuento al que esta narrativa no aplica.
List<Quote> quotes = [
    SELECT Id, Name, QuoteNumber
    FROM Quote
    WHERE Name = 'Presupuesto AI CoE 2026'
      AND Opportunity.Name = 'S4G - AI CoE'
];

if (quotes.isEmpty()) {
    throw new IllegalArgumentException('No existe el presupuesto Presupuesto AI CoE 2026');
}

for (Quote q : quotes) {
    q.PnP_Membership_Term__c = '12 meses';
    q.PnP_Workshops_Included__c = 2;
    q.PnP_Marketing_Hours__c = 8;
    q.PnP_Event_Format__c = 'Presencial';
    q.PnP_Kickoff_Date__c = Date.newInstance(2026, 11, 2);
    q.PnP_Program_Manager__c = 'Diego Salas - Program Manager, Plug & Play Silicon Valley';
    q.PnP_Discount_Approver__c = 'Marta Ibáñez - Sales Manager, Plug & Play';
    q.PnP_Approval_Date__c = Date.newInstance(2026, 9, 11);
    q.PnP_Discount_Rationale__c =
        'Descuento del 15% sobre la membresía Ecosystem (30.000 USD sobre 200.000) que deja '
        + 'el presupuesto en 310.000 USD y un descuento efectivo del 8,82% sobre los 340.000 de lista. '
        + 'Contrapartidas acordadas: S4G firma 12 meses con preferencia de renovación para 2027, '
        + 'autoriza publicar el caso de éxito del Centro de Excelencia y participa como ponente '
        + 'en el Expo. Al ser un descuento de línea superior al 10% entra en el nivel 1 de la matriz '
        + 'de aprobación, que aprueba el Sales Manager. Los servicios de apoyo van a precio de lista.';
    q.PnP_Delivery_Scope__c =
        'Membresía Ecosystem de 12 meses con 2 workshops y 8 horas de soporte de marketing, '
        + 'que es lo que cubre el precio base sin recargo por atributos. '
        + 'Además: un informe de investigación de mercado e industria al semestre, '
        + 'un stand en el Expo anual, acceso nominal al Playbook para 5 usuarios de S4G '
        + 'y el diseño de los materiales de marca del evento de lanzamiento, que es presencial en Madrid. '
        + 'No incluye producción audiovisual ni horas de POC: se cotizan como add-on.';
}

update quotes;
System.debug('Presupuestos actualizados: ' + quotes.size());
