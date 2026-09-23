// Attribute-based pricing for the PNP-ECOSYSTEM bundle.
//
// The Net Unit Price moves with two price-impacting Text attributes:
//   Number of Workshops (2/4/6/8) and Marketing Hours (8/16/24/40).
// The engine matches a runtime hash across ALL price-impacting attributes, so
// every combination needs its own rule with one condition per attribute.
// 4 x 4 = 16 rules, 32 conditions, 48 adjustments (USD/EUR/JPY).
//
// Workshops value "10" is deliberately excluded: the CML model rejects it, so
// it never needs a price.
//
// Idempotent: rules are cleaned up by name prefix on every run.

final String PREFIX = 'PNPECO';

Product2 prod = [SELECT Id, BasedOnId FROM Product2 WHERE StockKeepingUnit = 'PNP-ECOSYSTEM' LIMIT 1];
Id attrWorkshops = [SELECT Id FROM AttributeDefinition WHERE Code = 'ATTR-PNP-WORKSHOPS' LIMIT 1].Id;
Id attrHours = [SELECT Id FROM AttributeDefinition WHERE Code = 'ATTR-PNP-MKTGHOURS' LIMIT 1].Id;

PriceAdjustmentSchedule sched = [
    SELECT Id, EffectiveFrom FROM PriceAdjustmentSchedule
    WHERE ScheduleType = 'Attribute' AND Name = 'Standard Attribute Based Adjustment'
    ORDER BY IsActive DESC LIMIT 1
];

Id psmId = [
    SELECT ProductSellingModelId FROM PricebookEntry
    WHERE Product2Id = :prod.Id AND Pricebook2.IsStandard = true
      AND ProductSellingModel.SellingModelType = 'TermDefined'
    LIMIT 1
].ProductSellingModelId;

// Additive uplift over the PricebookEntry base, in USD. The base values
// (2 workshops, 8 hours) are already included in the list price.
Map<String, Decimal> workshopUplift = new Map<String, Decimal>{
    '2' => 0, '4' => 15000, '6' => 30000, '8' => 45000
};
Map<String, Decimal> hoursUplift = new Map<String, Decimal>{
    '8' => 0, '16' => 8000, '24' => 16000, '40' => 32000
};
// Same ratios as the base price: 200000 USD / 176000 EUR / 32600000 JPY.
Map<String, Decimal> fxRate = new Map<String, Decimal>{
    'USD' => 1, 'EUR' => 0.88, 'JPY' => 163
};

List<String> workshopValues = new List<String>{ '2', '4', '6', '8' };
List<String> hoursValues = new List<String>{ '8', '16', '24', '40' };

// --- Idempotent cleanup ---------------------------------------------------
// AttributeAdjustmentCondition cannot be deleted directly; it cascades from
// the rule.
List<AttributeBasedAdjRule> oldRules = [
    SELECT Id FROM AttributeBasedAdjRule WHERE Name LIKE :(PREFIX + ' %')
];
if (!oldRules.isEmpty()) {
    Set<Id> oldRuleIds = new Map<Id, AttributeBasedAdjRule>(oldRules).keySet();
    List<AttributeBasedAdjustment> oldAdjs = [
        SELECT Id FROM AttributeBasedAdjustment WHERE AttributeBasedAdjRuleId IN :oldRuleIds
    ];
    if (!oldAdjs.isEmpty()) { delete oldAdjs; }
    delete oldRules;
}

// --- Classification attributes must never be price-impacting --------------
if (prod.BasedOnId != null) {
    List<ProductClassificationAttr> pcasToFix = new List<ProductClassificationAttr>();
    for (ProductClassificationAttr pca : [
        SELECT Id, IsPriceImpacting FROM ProductClassificationAttr
        WHERE ProductClassificationId = :prod.BasedOnId
    ]) {
        if (pca.IsPriceImpacting) { pca.IsPriceImpacting = false; pcasToFix.add(pca); }
    }
    if (!pcasToFix.isEmpty()) { update pcasToFix; }
}

// --- One rule per combination ---------------------------------------------
List<String> comboWorkshops = new List<String>();
List<String> comboHours = new List<String>();
List<AttributeBasedAdjRule> rules = new List<AttributeBasedAdjRule>();
for (String w : workshopValues) {
    for (String h : hoursValues) {
        comboWorkshops.add(w);
        comboHours.add(h);
        rules.add(new AttributeBasedAdjRule(
            Name = PREFIX + ' W' + w + ' H' + h,
            UsageType = 'Pricing'
        ));
    }
}
insert rules;

// --- Two conditions per rule (one per price-impacting attribute) ----------
List<AttributeAdjustmentCondition> conditions = new List<AttributeAdjustmentCondition>();
for (Integer i = 0; i < rules.size(); i++) {
    conditions.add(new AttributeAdjustmentCondition(
        AttributeBasedAdjRuleId = rules[i].Id,
        AttributeDefinitionId = attrWorkshops,
        ProductId = prod.Id,
        Operator = 'equals',
        StringValue = comboWorkshops[i]
    ));
    conditions.add(new AttributeAdjustmentCondition(
        AttributeBasedAdjRuleId = rules[i].Id,
        AttributeDefinitionId = attrHours,
        ProductId = prod.Id,
        Operator = 'equals',
        StringValue = comboHours[i]
    ));
}
insert conditions;

// --- One adjustment per rule and currency ---------------------------------
List<AttributeBasedAdjustment> adjustments = new List<AttributeBasedAdjustment>();
for (Integer i = 0; i < rules.size(); i++) {
    Decimal upliftUsd = workshopUplift.get(comboWorkshops[i]) + hoursUplift.get(comboHours[i]);
    for (String iso : fxRate.keySet()) {
        adjustments.add(new AttributeBasedAdjustment(
            AttributeBasedAdjRuleId = rules[i].Id,
            PriceAdjustmentScheduleId = sched.Id,
            ProductId = prod.Id,
            ProductSellingModelId = psmId,
            AdjustmentType = 'Amount',
            AdjustmentValue = (upliftUsd * fxRate.get(iso)).setScale(0),
            EffectiveFrom = sched.EffectiveFrom,
            CurrencyIsoCode = iso
        ));
    }
}
insert adjustments;

System.debug('Created ' + rules.size() + ' rules, ' + conditions.size()
    + ' conditions and ' + adjustments.size() + ' adjustments.');
