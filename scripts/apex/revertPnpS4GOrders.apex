/*
 * Prepara los pedidos de la cuenta de demo S4G para que su activación sí
 * enganche el motor de Revenue Cloud:
 *   1) crea la AppUsageAssignment que falta en cada pedido
 *   2) los devuelve a Draft
 * La reactivación se hace después con activatePnpS4GOrders.apex, en otra
 * transacción, para que la plataforma vea la transición Draft -> Activated.
 * No se borra ningún pedido.
 */

List<Order> pedidos = [SELECT Id, OrderNumber, Status FROM Order WHERE Account.Name = 'S4G'];
System.debug('Pedidos de S4G: ' + pedidos.size());

Set<Id> yaAsignados = new Set<Id>();
for (AppUsageAssignment a : [
    SELECT RecordId FROM AppUsageAssignment
    WHERE AppUsageType = 'RevenueLifecycleManagement' AND RecordId IN :pedidos
]) {
    yaAsignados.add(a.RecordId);
}

List<AppUsageAssignment> nuevas = new List<AppUsageAssignment>();
for (Order o : pedidos) {
    if (!yaAsignados.contains(o.Id)) {
        nuevas.add(new AppUsageAssignment(
            AppUsageType = 'RevenueLifecycleManagement',
            RecordId = o.Id
        ));
    }
}
if (!nuevas.isEmpty()) {
    insert nuevas;
}
System.debug('AppUsageAssignment creadas: ' + nuevas.size());

List<Order> aRevertir = new List<Order>();
for (Order o : pedidos) {
    if (o.Status == 'Activated') {
        o.Status = 'Draft';
        aRevertir.add(o);
    }
}
if (aRevertir.isEmpty()) {
    System.debug('No hay pedidos activados que revertir');
} else {
    List<Database.SaveResult> res = Database.update(aRevertir, false);
    Integer ok = 0;
    for (Integer i = 0; i < res.size(); i++) {
        if (res[i].isSuccess()) {
            ok++;
        } else {
            String msg = '';
            for (Database.Error e : res[i].getErrors()) {
                msg += e.getStatusCode() + ': ' + e.getMessage();
            }
            System.debug('No se pudo revertir ' + aRevertir[i].OrderNumber + ' -> ' + msg);
        }
    }
    System.debug('Revertidos a Draft: ' + ok + ' de ' + aRevertir.size());
}
