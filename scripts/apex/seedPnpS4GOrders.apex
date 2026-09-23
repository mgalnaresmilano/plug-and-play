/*
 * Crea el histórico de pedidos de la cuenta de demo S4G en estado Draft.
 * Se crean por DML directo (no vía Sales Transaction) porque el servicio de
 * Product Discovery de la org no resuelve productos, lo que bloquea el
 * endpoint sales-transaction/actions/place.
 * La activación se hace en un segundo paso (activatePnpS4GOrders.apex).
 * Idempotente: hace match por Description del pedido.
 */

Account acc = [SELECT Id, CurrencyIsoCode FROM Account WHERE Name = 'S4G' LIMIT 1];
Pricebook2 pb = [SELECT Id FROM Pricebook2 WHERE IsStandard = true LIMIT 1];

Map<String, PricebookEntry> pbeBySku = new Map<String, PricebookEntry>();
for (PricebookEntry e : [
    SELECT Id, UnitPrice, Product2Id, Product2.StockKeepingUnit,
           ProductSellingModel.SellingModelType
    FROM PricebookEntry
    WHERE Pricebook2Id = :pb.Id
      AND CurrencyIsoCode = 'USD'
      AND IsActive = true
      AND Product2.StockKeepingUnit IN ('PNP-ECOSYSTEM', 'PNP-ADDON-WORKSHOP')
]) {
    String sku = e.Product2.StockKeepingUnit;
    String mt = e.ProductSellingModel.SellingModelType;
    Boolean wanted = (sku == 'PNP-ECOSYSTEM') ? (mt == 'TermDefined') : (mt == 'OneTime');
    if (wanted) { pbeBySku.put(sku, e); }
}
System.debug('PricebookEntries resueltas: ' + pbeBySku.keySet());

// Se rehacen desde cero: un pedido ya activado no puede volver a Draft, y la
// AppUsageAssignment tiene que existir ANTES de activar para que el motor
// de Revenue Cloud genere Billing Schedules y assets.
List<Order> previos = [SELECT Id FROM Order WHERE AccountId = :acc.Id];
if (!previos.isEmpty()) {
    delete previos;
    System.debug('Pedidos previos eliminados: ' + previos.size());
}
Set<String> existing = new Set<String>();

// descripcion => [sku, cantidad, fecha inicio, fecha fin]
List<String> descs = new List<String>{
    'Membresía Ecosystem 2024-2025',
    'Membresía Ecosystem 2025-2026',
    'Membresía Ecosystem 2026-2027',
    'Workshops adicionales de diseño de casos de uso'
};
Map<String, String> skuByDesc = new Map<String, String>{
    descs[0] => 'PNP-ECOSYSTEM', descs[1] => 'PNP-ECOSYSTEM',
    descs[2] => 'PNP-ECOSYSTEM', descs[3] => 'PNP-ADDON-WORKSHOP'
};
Map<String, Integer> qtyByDesc = new Map<String, Integer>{
    descs[0] => 1, descs[1] => 1, descs[2] => 1, descs[3] => 2
};
Map<String, Date> startByDesc = new Map<String, Date>{
    descs[0] => Date.newInstance(2024, 7, 16),
    descs[1] => Date.newInstance(2025, 7, 16),
    descs[2] => Date.newInstance(2026, 7, 16),
    descs[3] => Date.newInstance(2026, 5, 10)
};
Map<String, Date> endByDesc = new Map<String, Date>{
    descs[0] => Date.newInstance(2025, 7, 15),
    descs[1] => Date.newInstance(2026, 7, 15),
    descs[2] => Date.newInstance(2027, 7, 15),
    descs[3] => null
};

List<Order> orders = new List<Order>();
for (String d : descs) {
    if (existing.contains(d)) { continue; }
    orders.add(new Order(
        AccountId = acc.Id,
        Pricebook2Id = pb.Id,
        CurrencyIsoCode = 'USD',
        Status = 'Draft',
        Description = d,
        EffectiveDate = startByDesc.get(d),
        OrderedDate = Datetime.newInstance(startByDesc.get(d), Time.newInstance(9, 0, 0, 0)),
        Type = 'New'
    ));
}

if (orders.isEmpty()) {
    System.debug('Pedidos ya existentes, nada que crear');
} else {
    insert orders;
    List<OrderItem> items = new List<OrderItem>();
    for (Order o : orders) {
        String sku = skuByDesc.get(o.Description);
        PricebookEntry e = pbeBySku.get(sku);
        if (e == null) { continue; }
        OrderItem li = new OrderItem(
            OrderId = o.Id,
            PricebookEntryId = e.Id,
            Product2Id = e.Product2Id,
            Quantity = qtyByDesc.get(o.Description),
            UnitPrice = e.UnitPrice,
            ServiceDate = startByDesc.get(o.Description)
        );
        if (e.ProductSellingModel.SellingModelType == 'TermDefined') {
            li.BillingFrequency2 = 'Annual';
            li.EndDate = endByDesc.get(o.Description);
            li.PeriodBoundary = 'Anniversary';
        }
        items.add(li);
    }
    insert items;

    // Marca cada pedido como pedido de Revenue Lifecycle Management. Sin esta
    // fila, Order.Status = 'Activated' no engancha el pipeline de assetizacion.
    List<AppUsageAssignment> usages = new List<AppUsageAssignment>();
    for (Order o : orders) {
        usages.add(new AppUsageAssignment(
            AppUsageType = 'RevenueLifecycleManagement',
            RecordId = o.Id
        ));
    }
    insert usages;

    System.debug('Pedidos creados: ' + orders.size() + ' con ' + items.size()
        + ' líneas y ' + usages.size() + ' AppUsageAssignment');
}
