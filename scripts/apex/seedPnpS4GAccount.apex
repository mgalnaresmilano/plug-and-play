/*
 * Enriquece la ficha de la cuenta de demo S4G (hilo A del demo-script Plug & Play).
 * Idempotente: solo hace update sobre la cuenta existente.
 */

Account acc = [SELECT Id, OwnerId FROM Account WHERE Name = 'S4G' LIMIT 1];

acc.Type = 'Customer';
acc.AccountNumber = 'PNP-S4G-0041';
acc.Site = 'Sede corporativa Silicon Valley';
acc.Rating = 'Hot';
acc.Industry = 'Technology';
acc.Sic = '7372';
acc.SicDesc = 'Desarrollo y comercialización de software empresarial';
acc.Ownership = 'Private';
acc.AnnualRevenue = 48500000;
acc.NumberOfEmployees = 260;
acc.Phone = '+1 650 555 0142';
acc.Fax = '+1 650 555 0143';
acc.Website = 'https://www.s4g.example.com';
acc.AccountSource = 'Referral';
acc.CurrencyIsoCode = 'USD';
acc.NameLocal = 'Solutions for Growth';
acc.IsActive = true;
acc.EffectiveDate = Datetime.newInstance(2023, 7, 16, 9, 0, 0);
acc.SourceSystemIdentifier = 'PNPTC-CRM-S4G-0041';
acc.SourceSystemModifiedDate = Datetime.now();

acc.Description =
    'Socio corporativo del ecosistema Plug & Play desde julio de 2023, adscrito al programa '
  + 'AI Center of Excellence EMEA. Compañía de software empresarial con sede en Silicon Valley '
  + 'y delegación en Madrid, especializada en plataformas de datos e inteligencia artificial '
  + 'aplicada a procesos de negocio.\n\n'
  + 'Contrata la membresía Ecosystem (bundle de 12 servicios) con facturación anual anticipada. '
  + 'El objetivo declarado del socio es acceder a dealflow cualificado de startups de IA generativa '
  + 'y reforzar su posicionamiento de marca dentro del ecosistema de innovación.\n\n'
  + 'Cuenta en expansión: en el último ciclo amplió el alcance con workshops adicionales y un evento '
  + 'de innovación propio. La renovación está prevista para julio de 2027 y el equipo de Partners Access '
  + 'mantiene seguimiento quincenal con el patrocinador ejecutivo.';

acc.BillingStreet = '440 N Wolfe Road';
acc.BillingCity = 'Sunnyvale';
acc.BillingState = 'California';
acc.BillingPostalCode = '94085';
acc.BillingCountry = 'Estados Unidos';
acc.BillingLatitude = 37.394682;
acc.BillingLongitude = -122.040000;
acc.BillingGeocodeAccuracy = 'Address';

acc.ShippingStreet = 'Calle de Alcalá 61, planta 4';
acc.ShippingCity = 'Madrid';
acc.ShippingState = 'Madrid';
acc.ShippingPostalCode = '28014';
acc.ShippingCountry = 'España';
acc.ShippingLatitude = 40.419600;
acc.ShippingLongitude = -3.694500;
acc.ShippingGeocodeAccuracy = 'Address';

acc.PnP_Account_Tier__c = 'Ecosystem';
acc.PnP_Primary_Location__c = 'Silicon Valley';
acc.PnP_Primary_Vertical__c = 'Enterprise & AI';
acc.PnP_Program__c = 'AI Center of Excellence EMEA';
acc.PnP_Entity__c = 'Plug & Play, LLC';
acc.PnP_Legal_Fiscal_Name__c = 'Solutions for Growth, S.L.U.';
acc.PnP_Member_Since__c = Date.newInstance(2023, 7, 16);
acc.PnP_Renewal_Date__c = Date.newInstance(2027, 7, 15);

update acc;
System.debug('Cuenta S4G actualizada: ' + acc.Id);
