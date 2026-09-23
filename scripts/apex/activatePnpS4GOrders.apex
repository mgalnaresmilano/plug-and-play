/*
 * Activa los pedidos de la cuenta de demo S4G. La activación es la que dispara
 * el motor de Revenue Cloud: genera Billing Schedules y assetiza las líneas.
 * Idempotente: solo toca los pedidos que siguen en Draft.
 */

List<Order> drafts = [
    SELECT Id, OrderNumber, Status, Description
    FROM Order
    WHERE Account.Name = 'S4G' AND Status = 'Draft'
];

if (drafts.isEmpty()) {
    System.debug('No hay pedidos en Draft que activar');
} else {
    for (Order o : drafts) {
        o.Status = 'Activated';
    }
    List<Database.SaveResult> results = Database.update(drafts, false);
    Integer ok = 0;
    for (Integer i = 0; i < results.size(); i++) {
        if (results[i].isSuccess()) {
            ok++;
        } else {
            String msg = '';
            for (Database.Error e : results[i].getErrors()) {
                msg += e.getStatusCode() + ': ' + e.getMessage() + ' | ';
            }
            System.debug('FALLO al activar ' + drafts[i].Description + ' -> ' + msg);
        }
    }
    System.debug('Pedidos activados: ' + ok + ' de ' + drafts.size());
}
