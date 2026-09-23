// Activate the latest version of each repo-owned DocumentTemplate
// Queries all RLM_ and PlugAndPlay_ templates, finds the highest version per
// name, activates it. Templates only surface in the Create Proposal picker when
// IsActive = true, so a fresh deploy leaves them invisible without this.

Map<String, DocumentTemplate> latestByName = new Map<String, DocumentTemplate>();

for (DocumentTemplate t : [
    SELECT Id, Name, VersionNumber, IsActive
    FROM DocumentTemplate
    WHERE Name LIKE 'RLM_%' OR Name LIKE 'PlugAndPlay_%'
    ORDER BY Name ASC, VersionNumber ASC
]) {
    latestByName.put(t.Name, t); // last write wins → highest version
}

List<DocumentTemplate> toActivate = new List<DocumentTemplate>();
for (DocumentTemplate t : latestByName.values()) {
    if (!t.IsActive) {
        t.IsActive = true;
        toActivate.add(t);
    }
}

if (!toActivate.isEmpty()) {
    update toActivate;
    for (DocumentTemplate t : toActivate) {
        System.debug('Activated: ' + t.Name + ' v' + t.VersionNumber);
    }
} else {
    System.debug('All repo-owned DocumentTemplates already active.');
}
