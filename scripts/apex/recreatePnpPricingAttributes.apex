// Rebuild the two numeric PNP-ECOSYSTEM attributes as Text picklists.
//
// Attribute-based pricing matches a runtime hash built from the selected
// price-impacting attribute values. Numeric attributes never match that hash,
// so the adjustment is silently skipped and the price stays at the base.
// AttributeDefinition.DataType and PicklistId are not updateable, so the
// definitions have to be dropped and rebuilt as Picklist/Text.
//
// Idempotent: re-running once the attributes are already Picklist-backed
// leaves the org untouched.

Id classificationId = [SELECT Id FROM ProductClassification WHERE Code = 'PC-PNP-MEMBERSHIP' LIMIT 1].Id;
Id productId = [SELECT Id FROM Product2 WHERE StockKeepingUnit = 'PNP-ECOSYSTEM' LIMIT 1].Id;
Id categoryId = [SELECT Id FROM AttributeCategory WHERE Name = 'Configuration' LIMIT 1].Id;

// Ordered list: index alignment below depends on a stable iteration order,
// which a Set does not guarantee.
List<String> codeList = new List<String>{ 'ATTR-PNP-WORKSHOPS', 'ATTR-PNP-MKTGHOURS' };
Set<String> codes = new Set<String>(codeList);

Map<String, List<String>> valuesByCode = new Map<String, List<String>>{
    'ATTR-PNP-WORKSHOPS' => new List<String>{ '2', '4', '6', '8' },
    'ATTR-PNP-MKTGHOURS' => new List<String>{ '8', '16', '24', '40' }
};
Map<String, String> picklistNameByCode = new Map<String, String>{
    'ATTR-PNP-WORKSHOPS' => 'PNP Number of Workshops Picklist',
    'ATTR-PNP-MKTGHOURS' => 'PNP Marketing Hours Picklist'
};
Map<String, String> valueCodePrefixByCode = new Map<String, String>{
    'ATTR-PNP-WORKSHOPS' => 'PNP-WSH-',
    'ATTR-PNP-MKTGHOURS' => 'PNP-MKH-'
};
Map<String, String> attrNameByCode = new Map<String, String>{
    'ATTR-PNP-WORKSHOPS' => 'Number of Workshops',
    'ATTR-PNP-MKTGHOURS' => 'Marketing Hours'
};
Map<String, String> devNameByCode = new Map<String, String>{
    'ATTR-PNP-WORKSHOPS' => 'Number_of_Workshops',
    'ATTR-PNP-MKTGHOURS' => 'Marketing_Hours'
};
Map<String, String> defaultByCode = new Map<String, String>{
    'ATTR-PNP-WORKSHOPS' => '2',
    'ATTR-PNP-MKTGHOURS' => '8'
};
Map<String, Integer> seqByCode = new Map<String, Integer>{
    'ATTR-PNP-WORKSHOPS' => 1,
    'ATTR-PNP-MKTGHOURS' => 2
};

// --- Skip if already converted -------------------------------------------
List<AttributeDefinition> current = [
    SELECT Id, Code, DataType FROM AttributeDefinition WHERE Code IN :codes
];
Boolean needsRebuild = false;
for (AttributeDefinition ad : current) {
    if (ad.DataType != 'Picklist') { needsRebuild = true; }
}
if (!needsRebuild && current.size() == codes.size()) {
    System.debug('Both attributes are already Picklist-backed. Nothing to do.');
    return;
}

// --- Tear down child -> parent -------------------------------------------
List<ProductAttributeDefinition> oldPads = [
    SELECT Id FROM ProductAttributeDefinition
    WHERE Product2Id = :productId AND AttributeDefinition.Code IN :codes
];
if (!oldPads.isEmpty()) { delete oldPads; }

// ProductClassificationAttr must go before AttributeCategoryAttribute: the
// platform refuses to delete a category/attribute pair that a classification
// still references.
List<ProductClassificationAttr> oldPcas = [
    SELECT Id FROM ProductClassificationAttr
    WHERE ProductClassificationId = :classificationId AND AttributeDefinition.Code IN :codes
];
if (!oldPcas.isEmpty()) { delete oldPcas; }

List<AttributeCategoryAttribute> oldAcas = [
    SELECT Id FROM AttributeCategoryAttribute WHERE AttributeDefinition.Code IN :codes
];
if (!oldAcas.isEmpty()) { delete oldAcas; }

if (!current.isEmpty()) { delete current; }

// --- Rebuild: picklists ---------------------------------------------------
List<AttributePicklist> picklists = new List<AttributePicklist>();
for (String code : codeList) {
    picklists.add(new AttributePicklist(
        Name = picklistNameByCode.get(code),
        Code = picklistNameByCode.get(code),
        DataType = 'Text',
        Status = 'Active'
    ));
}
insert picklists;

Map<String, Id> picklistIdByCode = new Map<String, Id>();
for (Integer i = 0; i < codeList.size(); i++) {
    picklistIdByCode.put(codeList[i], picklists[i].Id);
}

// --- Rebuild: picklist values --------------------------------------------
List<AttributePicklistValue> pickValues = new List<AttributePicklistValue>();
for (String code : codeList) {
    List<String> vals = valuesByCode.get(code);
    for (Integer i = 0; i < vals.size(); i++) {
        pickValues.add(new AttributePicklistValue(
            PicklistId = picklistIdByCode.get(code),
            Name = vals[i],
            Code = valueCodePrefixByCode.get(code) + vals[i],
            Value = vals[i],
            DisplayValue = vals[i],
            Sequence = i + 1,
            IsDefault = (vals[i] == defaultByCode.get(code)),
            Status = 'Active'
        ));
    }
}
insert pickValues;

// --- Rebuild: attribute definitions --------------------------------------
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

// --- Rewire: category, classification, product ----------------------------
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

Map<String, Id> pcaIdByCode = new Map<String, Id>();
for (ProductClassificationAttr p : pcas) { pcaIdByCode.put(p.AttributeDefinitionId, p.Id); }

List<ProductAttributeDefinition> pads = new List<ProductAttributeDefinition>();
for (String code : codeList) {
    pads.add(new ProductAttributeDefinition(
        Name = attrNameByCode.get(code),
        Product2Id = productId,
        AttributeDefinitionId = defIdByCode.get(code),
        AttributeCategoryId = categoryId,
        ProductClassificationAttributeId = pcaIdByCode.get(defIdByCode.get(code)),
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

System.debug('Rebuilt ' + defs.size() + ' attributes as Text picklists with '
    + pickValues.size() + ' values.');
