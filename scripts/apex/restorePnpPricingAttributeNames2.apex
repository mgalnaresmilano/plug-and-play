// PHASE 2 of 2 - re-create the two PNP-ECOSYSTEM pricing attributes with the
// DeveloperName the CML model expects, and rewire them to the product.
//
// Run only after restorePnpPricingAttributeNames.apex has committed: that script
// purges the records still reserving Number_of_Workshops / Marketing_Hours.
// Follow with seedPnpEcosystemAttributePricing.apex to rebuild the pricing
// matrix against the new attribute Ids.
//
// The existing AttributePicklist records are reused, so the picklist values
// (2/4/6/8/10 and 8/16/24/40) survive untouched.
//
// Idempotent: exits early if the attributes already exist with clean names.

List<String> codeList = new List<String>{ 'ATTR-PNP-WORKSHOPS', 'ATTR-PNP-MKTGHOURS' };
Set<String> codes = new Set<String>(codeList);

Map<String, String> attrNameByCode = new Map<String, String>{
    'ATTR-PNP-WORKSHOPS' => 'Number of Workshops',
    'ATTR-PNP-MKTGHOURS' => 'Marketing Hours'
};
Map<String, String> devNameByCode = new Map<String, String>{
    'ATTR-PNP-WORKSHOPS' => 'Number_of_Workshops',
    'ATTR-PNP-MKTGHOURS' => 'Marketing_Hours'
};
Map<String, String> picklistNameByCode = new Map<String, String>{
    'ATTR-PNP-WORKSHOPS' => 'PNP Number of Workshops Picklist',
    'ATTR-PNP-MKTGHOURS' => 'PNP Marketing Hours Picklist'
};
Map<String, String> defaultByCode = new Map<String, String>{
    'ATTR-PNP-WORKSHOPS' => '2',
    'ATTR-PNP-MKTGHOURS' => '8'
};
Map<String, Integer> seqByCode = new Map<String, Integer>{
    'ATTR-PNP-WORKSHOPS' => 1,
    'ATTR-PNP-MKTGHOURS' => 2
};

List<AttributeDefinition> existing = [
    SELECT Id, Code, DeveloperName FROM AttributeDefinition WHERE Code IN :codes
];
if (!existing.isEmpty()) {
    Boolean allClean = existing.size() == codes.size();
    for (AttributeDefinition ad : existing) {
        if (ad.DeveloperName != devNameByCode.get(ad.Code)) { allClean = false; }
    }
    if (allClean) {
        System.debug('Attributes already exist with clean names. Nothing to do.');
        return;
    }
    throw new System.NoAccessException();  // phase 1 did not run; refuse to add another suffix
}

Id classificationId = [SELECT Id FROM ProductClassification WHERE Code = 'PC-PNP-MEMBERSHIP' LIMIT 1].Id;
Id productId = [SELECT Id FROM Product2 WHERE StockKeepingUnit = 'PNP-ECOSYSTEM' LIMIT 1].Id;
Id categoryId = [SELECT Id FROM AttributeCategory WHERE Name = 'Configuration' LIMIT 1].Id;

Map<String, Id> picklistIdByCode = new Map<String, Id>();
for (AttributePicklist pl : [
    SELECT Id, Name FROM AttributePicklist WHERE Name IN :picklistNameByCode.values()
]) {
    for (String code : codeList) {
        if (picklistNameByCode.get(code) == pl.Name) { picklistIdByCode.put(code, pl.Id); }
    }
}

List<AttributeDefinition> defs = new List<AttributeDefinition>();
for (String code : codeList) {
    defs.add(new AttributeDefinition(
        Name = attrNameByCode.get(code),
        Code = code,
        Label = attrNameByCode.get(code),
        DeveloperName = devNameByCode.get(code),
        DataType = 'Picklist',
        PicklistId = picklistIdByCode.get(code),
        DefaultValue = defaultByCode.get(code),
        IsActive = true
    ));
}
insert defs;

Map<String, Id> defIdByCode = new Map<String, Id>();
for (AttributeDefinition ad : defs) { defIdByCode.put(ad.Code, ad.Id); }

List<AttributeCategoryAttribute> acas = new List<AttributeCategoryAttribute>();
for (String code : codeList) {
    acas.add(new AttributeCategoryAttribute(
        AttributeCategoryId = categoryId,
        AttributeDefinitionId = defIdByCode.get(code)
    ));
}
insert acas;

List<ProductClassificationAttr> pcas = new List<ProductClassificationAttr>();
for (String code : codeList) {
    pcas.add(new ProductClassificationAttr(
        Name = 'PNP ' + attrNameByCode.get(code),
        ProductClassificationId = classificationId,
        AttributeDefinitionId = defIdByCode.get(code),
        AttributeCategoryId = categoryId,
        Sequence = seqByCode.get(code),
        DefaultValue = defaultByCode.get(code),
        IsRequired = false,
        IsHidden = false,
        IsReadOnly = false,
        IsPriceImpacting = false,   // must stay false at classification level
        Status = 'Active'
    ));
}
insert pcas;

Map<Id, Id> pcaIdByDefId = new Map<Id, Id>();
for (ProductClassificationAttr p : pcas) { pcaIdByDefId.put(p.AttributeDefinitionId, p.Id); }

List<ProductAttributeDefinition> pads = new List<ProductAttributeDefinition>();
for (String code : codeList) {
    pads.add(new ProductAttributeDefinition(
        Name = attrNameByCode.get(code),
        Product2Id = productId,
        AttributeDefinitionId = defIdByCode.get(code),
        AttributeCategoryId = categoryId,
        ProductClassificationAttributeId = pcaIdByDefId.get(defIdByCode.get(code)),
        Sequence = seqByCode.get(code),
        DefaultValue = defaultByCode.get(code),
        IsRequired = false,
        IsHidden = false,
        IsReadOnly = false,
        IsPriceImpacting = true,    // these two drive the price
        Status = 'Active'
    ));
}
insert pads;

for (AttributeDefinition ad : [
    SELECT Code, DeveloperName FROM AttributeDefinition WHERE Code IN :codes
]) {
    System.debug(ad.Code + ' -> ' + ad.DeveloperName);
}
