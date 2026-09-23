/*
 * Crea el histórico y el pipeline de oportunidades de la cuenta de demo S4G,
 * más los presupuestos (Quote + QuoteLineItem) de las oportunidades abiertas.
 * Idempotente: hace match por nombre de oportunidad y de presupuesto.
 */

Account acc = [SELECT Id FROM Account WHERE Name = 'S4G' LIMIT 1];
Pricebook2 pb = [SELECT Id FROM Pricebook2 WHERE IsStandard = true LIMIT 1];

Map<String, Id> contactByLastName = new Map<String, Id>();
for (Contact c : [SELECT Id, LastName FROM Contact WHERE AccountId = :acc.Id]) {
    contactByLastName.put(c.LastName, c.Id);
}

Map<String, Opportunity> existingOpps = new Map<String, Opportunity>();
for (Opportunity o : [SELECT Id, Name FROM Opportunity WHERE AccountId = :acc.Id]) {
    existingOpps.put(o.Name, o);
}

List<Opportunity> opps = new List<Opportunity>{
    new Opportunity(
        Name = 'S4G - AI CoE', StageName = 'Proposal/Quote', Amount = 180000,
        CloseDate = Date.newInstance(2026, 9, 15), Probability = 80,
        Type = 'Existing Customer - Upgrade', LeadSource = 'Referral',
        NextStep = 'A la espera de la asignación presupuestaria del comité de innovación',
        Description = 'Ampliación del Centro de Excelencia de IA sobre la membresía Ecosystem. '
            + 'Incluye workshops adicionales y refuerzo del soporte de marketing.',
        PnP_Opportunity_Type__c = 'Expansion', PnP_Primary_Location__c = 'Silicon Valley',
        PnP_Primary_Vertical__c = 'Enterprise & AI'
    ),
    new Opportunity(
        Name = 'S4G - Membresía Ecosystem 2024', StageName = 'Closed Won', Amount = 200000,
        CloseDate = Date.newInstance(2024, 7, 15), Probability = 100,
        Type = 'New Customer', LeadSource = 'Referral',
        Description = 'Alta inicial como socio corporativo del ecosistema. Primer año de membresía Ecosystem.',
        PnP_Opportunity_Type__c = 'New Partner', PnP_Primary_Location__c = 'Silicon Valley',
        PnP_Primary_Vertical__c = 'Enterprise & AI'
    ),
    new Opportunity(
        Name = 'S4G - Membresía Ecosystem 2025', StageName = 'Closed Won', Amount = 200000,
        CloseDate = Date.newInstance(2025, 7, 15), Probability = 100,
        Type = 'Existing Customer - Renewal', LeadSource = 'Partner',
        Description = 'Renovación de la membresía Ecosystem para el segundo año, sin cambios de alcance.',
        PnP_Opportunity_Type__c = 'Renewal', PnP_Primary_Location__c = 'Silicon Valley',
        PnP_Primary_Vertical__c = 'Enterprise & AI'
    ),
    new Opportunity(
        Name = 'S4G - Membresía Ecosystem 2026', StageName = 'Closed Won', Amount = 200000,
        CloseDate = Date.newInstance(2026, 7, 15), Probability = 100,
        Type = 'Existing Customer - Renewal', LeadSource = 'Partner',
        Description = 'Renovación de la membresía Ecosystem para el tercer año. Es el contrato vigente '
            + 'que genera la facturación anual en curso.',
        PnP_Opportunity_Type__c = 'Renewal', PnP_Primary_Location__c = 'Silicon Valley',
        PnP_Primary_Vertical__c = 'Enterprise & AI'
    ),
    new Opportunity(
        Name = 'S4G - Workshops adicionales Q3', StageName = 'Negotiation', Amount = 80000,
        CloseDate = Date.newInstance(2026, 9, 30), Probability = 70,
        Type = 'Existing Customer - Upgrade', LeadSource = 'Partner',
        NextStep = 'Cerrar fechas de los dos workshops con Elena Vidal',
        Description = 'Dos workshops adicionales de diseño de casos de uso de IA generativa, '
            + 'fuera del alcance incluido en la membresía.',
        PnP_Opportunity_Type__c = 'Upsell', PnP_Primary_Location__c = 'Madrid',
        PnP_Primary_Vertical__c = 'Enterprise & AI'
    ),
    new Opportunity(
        Name = 'S4G - Evento de innovación Madrid', StageName = 'Qualification', Amount = 100000,
        CloseDate = Date.newInstance(2026, 11, 30), Probability = 40,
        Type = 'Existing Customer - Upgrade', LeadSource = 'Marketing Event',
        NextStep = 'Presentar propuesta de formato y aforo a Marta Ruiz',
        Description = 'Evento de innovación propio en la delegación de Madrid, con demo day '
            + 'de startups y cobertura de prensa.',
        PnP_Opportunity_Type__c = 'Upsell', PnP_Primary_Location__c = 'Madrid',
        PnP_Primary_Vertical__c = 'Enterprise & AI'
    ),
    new Opportunity(
        Name = 'S4G - Renovación Ecosystem 2027', StageName = 'Discovery', Amount = 220000,
        CloseDate = Date.newInstance(2027, 6, 30), Probability = 60,
        Type = 'Existing Customer - Renewal', LeadSource = 'Partner',
        NextStep = 'Preparar la revisión anual de valor antes de la propuesta de renovación',
        Description = 'Renovación del cuarto año con incremento de alcance previsto en servicios '
            + 'de marketing y un segundo Expo Day.',
        PnP_Opportunity_Type__c = 'Renewal', PnP_Primary_Location__c = 'Silicon Valley',
        PnP_Primary_Vertical__c = 'Enterprise & AI'
    ),
    new Opportunity(
        Name = 'S4G - Piloto programa Fintech', StageName = 'Closed Lost', Amount = 100000,
        CloseDate = Date.newInstance(2026, 3, 15), Probability = 0,
        Type = 'New Customer', LeadSource = 'Website',
        Description = 'Piloto para incorporar la vertical Fintech al programa. Descartado: '
            + 'el socio prioriza concentrar la inversión en la vertical de IA.',
        PnP_Opportunity_Type__c = 'New Partner', PnP_Primary_Location__c = 'Madrid',
        PnP_Primary_Vertical__c = 'Fintech'
    )
};

for (Opportunity o : opps) {
    o.Pricebook2Id = pb.Id;
    if (existingOpps.containsKey(o.Name)) {
        o.Id = existingOpps.get(o.Name).Id;
    }
    // Se asigna siempre: en un update, dejarlo a null borraria la cuenta.
    o.AccountId = acc.Id;
}
upsert opps;
System.debug('Oportunidades procesadas: ' + opps.size());

Map<String, Id> oppByName = new Map<String, Id>();
for (Opportunity o : [SELECT Id, Name FROM Opportunity WHERE AccountId = :acc.Id]) {
    oppByName.put(o.Name, o.Id);
}

Map<String, Id> pbeBySku = new Map<String, Id>();
Map<String, Decimal> priceBySku = new Map<String, Decimal>();
Map<String, String> modelTypeBySku = new Map<String, String>();
for (PricebookEntry e : [
    SELECT Id, UnitPrice, Product2.StockKeepingUnit, ProductSellingModel.SellingModelType
    FROM PricebookEntry
    WHERE Pricebook2Id = :pb.Id
      AND CurrencyIsoCode = 'USD'
      AND IsActive = true
      AND Product2.StockKeepingUnit IN ('PNP-ECOSYSTEM', 'PNP-ADDON-WORKSHOP', 'PNP-ADDON-EVENT')
]) {
    String sku = e.Product2.StockKeepingUnit;
    String modelType = e.ProductSellingModel.SellingModelType;
    // Ecosystem se vende como Term-Defined; los add-ons como One-Time.
    Boolean wanted = (sku == 'PNP-ECOSYSTEM') ? (modelType == 'TermDefined') : (modelType == 'OneTime');
    if (wanted) {
        pbeBySku.put(sku, e.Id);
        priceBySku.put(sku, e.UnitPrice);
        modelTypeBySku.put(sku, modelType);
    }
}

Set<String> existingQuotes = new Set<String>();
for (Quote q : [SELECT Name FROM Quote WHERE Opportunity.AccountId = :acc.Id]) {
    existingQuotes.add(q.Name);
}

List<Quote> quotes = new List<Quote>();
Map<String, String> quoteToOpp = new Map<String, String>();
Map<String, String> quoteToSku = new Map<String, String>();
Map<String, Integer> quoteToQty = new Map<String, Integer>();

quotes.add(new Quote(
    Name = 'Presupuesto AI CoE 2026', Status = 'In Review',
    ExpirationDate = Date.newInstance(2026, 10, 15),
    Description = 'Propuesta de ampliación del Centro de Excelencia de IA sobre la membresía Ecosystem.',
    ContactId = contactByLastName.get('Rivera')
));
quoteToOpp.put('Presupuesto AI CoE 2026', 'S4G - AI CoE');
quoteToSku.put('Presupuesto AI CoE 2026', 'PNP-ECOSYSTEM');
quoteToQty.put('Presupuesto AI CoE 2026', 1);

quotes.add(new Quote(
    Name = 'Presupuesto workshops Q3', Status = 'Presented',
    ExpirationDate = Date.newInstance(2026, 10, 31),
    Description = 'Dos workshops adicionales de diseño de casos de uso de IA generativa.',
    ContactId = contactByLastName.get('Vidal')
));
quoteToOpp.put('Presupuesto workshops Q3', 'S4G - Workshops adicionales Q3');
quoteToSku.put('Presupuesto workshops Q3', 'PNP-ADDON-WORKSHOP');
quoteToQty.put('Presupuesto workshops Q3', 2);

quotes.add(new Quote(
    Name = 'Presupuesto evento Madrid', Status = 'Draft',
    ExpirationDate = Date.newInstance(2026, 12, 15),
    Description = 'Evento de innovación propio en Madrid con demo day y cobertura de prensa.',
    ContactId = contactByLastName.get('Ruiz')
));
quoteToOpp.put('Presupuesto evento Madrid', 'S4G - Evento de innovación Madrid');
quoteToSku.put('Presupuesto evento Madrid', 'PNP-ADDON-EVENT');
quoteToQty.put('Presupuesto evento Madrid', 1);

List<Quote> quotesToInsert = new List<Quote>();
for (Quote q : quotes) {
    if (existingQuotes.contains(q.Name)) { continue; }
    q.OpportunityId = oppByName.get(quoteToOpp.get(q.Name));
    q.Pricebook2Id = pb.Id;
    quotesToInsert.add(q);
}

if (!quotesToInsert.isEmpty()) {
    insert quotesToInsert;
    List<QuoteLineItem> lines = new List<QuoteLineItem>();
    for (Quote q : quotesToInsert) {
        String sku = quoteToSku.get(q.Name);
        if (pbeBySku.containsKey(sku)) {
            QuoteLineItem li = new QuoteLineItem(
                QuoteId = q.Id,
                PricebookEntryId = pbeBySku.get(sku),
                Quantity = quoteToQty.get(q.Name),
                UnitPrice = priceBySku.get(sku)
            );
            if (modelTypeBySku.get(sku) == 'TermDefined') {
                li.BillingFrequency = 'Annual';
                li.StartDate = Date.newInstance(2026, 7, 16);
                li.EndDate = Date.newInstance(2027, 7, 15);
            }
            lines.add(li);
        }
    }
    if (!lines.isEmpty()) { insert lines; }
    System.debug('Presupuestos creados: ' + quotesToInsert.size() + ' con ' + lines.size() + ' líneas');
} else {
    System.debug('Presupuestos ya existentes, nada que crear');
}
