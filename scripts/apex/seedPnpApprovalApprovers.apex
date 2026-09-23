/*
 * Puebla los grupos aprobadores del proceso de descuentos de Quote para la demo
 * Plug & Play. El flow RLM_Quote_Smart_Approval asigna cada paso a un Public Group
 * (Manager / Director / VP), pero el repo los despliega vacíos, así que sin esto
 * ninguna sumisión encuentra aprobador.
 *
 * Reparto de la demo (el admin hace la demo y autoaprueba el nivel 1):
 *   - Grupo Manager  -> Manuel Galnares Milano (admin). Somete y autoaprueba 10-20% (nivel 1).
 *   - Grupo Director -> Kristen O'Reilly (RLM Sales Representative). Aprueba >20% (nivel 2).
 *
 * Idempotente: crea la membresía deseada si falta y elimina cualquier membresía de
 * USUARIO incorrecta en esos grupos (p.ej. el reparto invertido anterior). NO toca
 * los grupos anidados (roles) que ya cuelgan de cada Public Group.
 */

final String REP_PROFILE   = 'RLM Sales Representative';
final String ADMIN_PROFILE = 'System Administrator';

// Una sola query por usuario, sin SOQL en bucle.
List<User> reps = [
    SELECT Id, Name
    FROM User
    WHERE Profile.Name = :REP_PROFILE AND IsActive = true
    ORDER BY CreatedDate ASC
    LIMIT 1
];
List<User> admins = [
    SELECT Id, Name
    FROM User
    WHERE Profile.Name = :ADMIN_PROFILE AND IsActive = true
    ORDER BY CreatedDate ASC
    LIMIT 1
];

if (reps.isEmpty()) {
    System.debug('ABORT: no hay usuario activo con perfil ' + REP_PROFILE);
    return;
}
if (admins.isEmpty()) {
    System.debug('ABORT: no hay usuario activo con perfil ' + ADMIN_PROFILE);
    return;
}

User rep = reps[0];       // Kristen -> Director (nivel 2)
User admin = admins[0];   // Manuel  -> Manager  (nivel 1, hace la demo)
System.debug('Nivel 1 (Manager)  -> ' + admin.Name);
System.debug('Nivel 2 (Director) -> ' + rep.Name);

// Usuario deseado por grupo.
Map<String, Id> desired = new Map<String, Id>{
    'Manager'  => admin.Id,
    'Director' => rep.Id
};

// Resolver los Public Groups por DeveloperName.
Map<String, Id> groupIdByName = new Map<String, Id>();
Map<Id, String> groupNameById = new Map<Id, String>();
for (Group g : [
    SELECT Id, DeveloperName
    FROM Group
    WHERE Type = 'Regular' AND DeveloperName IN :desired.keySet()
]) {
    groupIdByName.put(g.DeveloperName, g.Id);
    groupNameById.put(g.Id, g.DeveloperName);
}

// Membresías actuales de esos grupos (una sola query).
Set<String> existingPairs = new Set<String>();      // "GroupName|UserId"
List<GroupMember> toDelete = new List<GroupMember>();
for (GroupMember gm : [
    SELECT Id, GroupId, UserOrGroupId
    FROM GroupMember
    WHERE GroupId IN :groupNameById.keySet()
]) {
    String gName = groupNameById.get(gm.GroupId);
    // Solo miramos membresías de USUARIO (Id empieza por 005). Los grupos anidados
    // (00G) se dejan intactos.
    if (String.valueOf(gm.UserOrGroupId).startsWith('005')) {
        if (gm.UserOrGroupId == desired.get(gName)) {
            existingPairs.add(gName + '|' + gm.UserOrGroupId);
        } else {
            toDelete.add(gm);   // membresía de usuario incorrecta -> fuera
        }
    }
}

// Borrar membresías de usuario incorrectas.
if (!toDelete.isEmpty()) {
    List<Database.DeleteResult> dr = Database.delete(toDelete, false);
    for (Integer i = 0; i < dr.size(); i++) {
        System.debug(dr[i].isSuccess()
            ? 'Membresía incorrecta eliminada: ' + toDelete[i].Id
            : 'FALLO al borrar membresía: ' + dr[i].getErrors());
    }
} else {
    System.debug('No hay membresías de usuario incorrectas que borrar');
}

// Insertar la membresía deseada si falta.
List<GroupMember> toInsert = new List<GroupMember>();
for (String gName : desired.keySet()) {
    Id gId = groupIdByName.get(gName);
    if (gId == null) {
        System.debug('AVISO: no existe el Public Group ' + gName + ', se omite');
        continue;
    }
    Id wantedUser = desired.get(gName);
    if (existingPairs.contains(gName + '|' + wantedUser)) {
        System.debug('OK ya presente: ' + gName + ' <- ' + wantedUser);
        continue;
    }
    toInsert.add(new GroupMember(GroupId = gId, UserOrGroupId = wantedUser));
}

if (!toInsert.isEmpty()) {
    List<Database.SaveResult> results = Database.insert(toInsert, false);
    for (Integer i = 0; i < results.size(); i++) {
        if (results[i].isSuccess()) {
            System.debug('Membresía creada: grupo ' + toInsert[i].GroupId + ' <- ' + toInsert[i].UserOrGroupId);
        } else {
            String msg = '';
            for (Database.Error e : results[i].getErrors()) {
                msg += e.getStatusCode() + ': ' + e.getMessage() + ' | ';
            }
            System.debug('FALLO membresía -> ' + msg);
        }
    }
} else {
    System.debug('No hay membresías nuevas que crear');
}
