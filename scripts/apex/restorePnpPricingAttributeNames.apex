// PHASE 1 of 2 - tear down the two PNP-ECOSYSTEM pricing attributes and release
// their reserved DeveloperName.
//
// Why this exists: recreatePnpPricingAttributes.apex dropped and rebuilt these
// attributes to turn them into Text picklists. The soft-deleted originals kept
// reserving their DeveloperName, so the rebuilt records came back as
// Number_of_Workshops1 / Marketing_Hours1. The constraint engine binds a CML
// variable to an attribute by DeveloperName, so those suffixed names left
// Number_of_Workshops and Marketing_Hours unbound in PlugAndPlayEcosystem_V1:
// their rules never evaluated and no error surfaced anywhere. Event_Format kept
// its clean name and its rules kept firing, which is what isolated the cause.
//
// DeveloperName is not updateable, so the only way back is delete + purge +
// re-insert.
//
// MUST run as its own transaction, before restorePnpPricingAttributeNames2.apex.
// Purging and re-inserting in a single transaction does NOT work: the name stays
// reserved until commit, so the insert just earns the next suffix. That is
// exactly how this script's first version turned "...1" into "...2".
//
//   sf apex run --target-org plug-and-play --file scripts/apex/restorePnpPricingAttributeNames.apex
//   sf apex run --target-org plug-and-play --file scripts/apex/restorePnpPricingAttributeNames2.apex
//   sf apex run --target-org plug-and-play --file scripts/apex/seedPnpEcosystemAttributePricing.apex
//
// Idempotent: safe to re-run once the attributes are already gone.

final String PREFIX = 'PNPECO %';

Set<String> codes = new Set<String>{ 'ATTR-PNP-WORKSHOPS', 'ATTR-PNP-MKTGHOURS' };

// --- Drop the pricing matrix -------------------------------------------------
// Its conditions point at the AttributeDefinition rows about to be deleted.
// AttributeAdjustmentCondition cascades from the rule and cannot be deleted on
// its own. seedPnpEcosystemAttributePricing.apex rebuilds all of it afterwards.
List<AttributeBasedAdjRule> oldRules = [
    SELECT Id FROM AttributeBasedAdjRule WHERE Name LIKE :PREFIX
];
if (!oldRules.isEmpty()) {
    Set<Id> oldRuleIds = new Map<Id, AttributeBasedAdjRule>(oldRules).keySet();
    List<AttributeBasedAdjustment> oldAdjs = [
        SELECT Id FROM AttributeBasedAdjustment WHERE AttributeBasedAdjRuleId IN :oldRuleIds
    ];
    if (!oldAdjs.isEmpty()) { delete oldAdjs; }
    delete oldRules;
}

// --- Tear down child -> parent -----------------------------------------------
// ProductClassificationAttr must go before AttributeCategoryAttribute: the
// platform refuses to delete a category/attribute pair a classification still
// references.
List<ProductAttributeDefinition> oldPads = [
    SELECT Id FROM ProductAttributeDefinition WHERE AttributeDefinition.Code IN :codes
];
if (!oldPads.isEmpty()) { delete oldPads; }

List<ProductClassificationAttr> oldPcas = [
    SELECT Id FROM ProductClassificationAttr WHERE AttributeDefinition.Code IN :codes
];
if (!oldPcas.isEmpty()) { delete oldPcas; }

List<AttributeCategoryAttribute> oldAcas = [
    SELECT Id FROM AttributeCategoryAttribute WHERE AttributeDefinition.Code IN :codes
];
if (!oldAcas.isEmpty()) { delete oldAcas; }

List<AttributeDefinition> current = [
    SELECT Id FROM AttributeDefinition WHERE Code IN :codes
];
if (!current.isEmpty()) { delete current; }

// --- Release every reserved DeveloperName ------------------------------------
List<AttributeDefinition> purgeable = [
    SELECT Id, DeveloperName FROM AttributeDefinition
    WHERE Code IN :codes AND IsDeleted = true ALL ROWS
];
if (!purgeable.isEmpty()) {
    Database.emptyRecycleBin(purgeable);
}
System.debug('Phase 1 done. Purged ' + purgeable.size()
    + ' attribute definitions. Now run restorePnpPricingAttributeNames2.apex.');
