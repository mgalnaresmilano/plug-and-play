# post_pnp_ux — Plug & Play UX (demo mock)

Bundle de UX específico de la demo **Plug & Play**. Aísla del repo base todo lo
que es "cara visible": la home page, los paneles de registro y la imagen del
catálogo.

## Contenido

| Componente | Tipo | Expuesto | Uso |
|---|---|---|---|
| `pnpSalesCockpit` | LWC | Sí (`lightning__HomePage`, `lightning__AppPage`) | Dashboard de apertura para el jefe de ventas |
| `pnpAccountBrief` | LWC | Sí (`lightning__RecordPage` sobre `Account`, `lightning__AppPage`) | Panel de cuenta: KPIs, resumen del agente y sugerencias |
| `pnpOpportunityBrief` | LWC | Sí (`lightning__RecordPage` sobre `Opportunity`, `lightning__AppPage`) | Panel de oportunidad: KPIs, diagnóstico y próxima mejor acción |
| `pnpCockpitData` | Módulo LWC de servicio | No | **Datos mock** del dashboard |
| `pnpBriefData` | Módulo LWC de servicio | No | **Datos mock** de los dos paneles de registro |
| `pnpBriefMotion` | Módulo LWC de servicio | No | Motor compartido de contadores y barras animadas |
| `PnP_Logo` | Static resource | — | Logo reducido, cabecera del cockpit |
| `PnP_*` (18) | Static resources | — | Fichas de producto del catálogo PNP-*, referenciadas desde `Product2.DisplayUrl` |

### Fichas de producto (`PnP_ECOSYSTEM`, `PnP_SVC_*`, `PnP_ADDON_*`, …)

Una imagen 800x800 por SKU del catálogo Plug & Play, con la paleta tomada del
logo (cian `#02F4E4`, azul `#30A2CD`, navy `#1D2A57`). Se generan — junto con sus
`.resource-meta.xml`, el plan `pnp-product-images` y la columna `DisplayUrl` de
`pnp-pcm` — con:

```bash
python scripts/pnp/generate_product_images.py
```

Para añadir o cambiar un producto, edita la tabla `PRODUCTS` de ese script y
vuelve a ejecutarlo; no edites los PNG ni los CSV a mano. Tras el deploy, aplica
las URLs con `cci task run insert_pnp_product_image_data --org pnp` (ver
`datasets/sfdmu/pnp/en-US/pnp-product-images/README.md`).

### `pnpSalesCockpit` — Sales Cockpit

Dashboard tipo "cockpit" con los KPIs relevantes que salieron de la discovery
(`discovery/findings.md`) y del guión (`demo/demo-script.md`). **100% mock**: no
llama a Apex, ni `@wire`, ni SOQL. Si la org todavía no tiene datos Plug & Play,
se ve exactamente igual — es una pieza de narrativa, no de reporting real.

KPIs incluidos (con la cita de discovery que los justifica):

- **Hero:** Pipeline abierto (42:52, R11) · ARR contratado (01:13) · Facturado
  vs objetivo (R9/R11) · Renovaciones en riesgo (50:35).
- **Gobierno comercial:** Descuento medio con umbral 10/25% (k033, R3) · Quotes
  por aprobar (k034, R7) · % fuera de política (R3) · Ciclo Quote→Contrato (R8).
- **Delivery & cash:** Milestones por confirmar (44:34, R10) · Facturas vencidas
  (k104, R9) · Backlog no facturado (R9) · Adopción del configurador (R13).
- **Widgets:** Forecast del trimestre · Embudo por etapa (09:17) · Servicios más
  vendidos del bundle Ecosystem (48:57) · Mix por vertical/programa · Bandeja de
  aprobaciones (cuentas del seed: S4G, Bosch Murrhardt, ACA, Orix) · Próximas
  renovaciones.

Interacción: hover con elevación/sombra en tarjetas, botones y filas; contadores
animados; sparklines y barras que crecen; donut CSS; filtros de **periodo**
(QTD/YTD/L12M) y **divisa** (USD/EUR/JPY) que reescalan los mocks y relanzan las
animaciones. Respeta `prefers-reduced-motion`.

#### Desglose del embudo (drill-down navegable)

Cada etapa de **Embudo por etapa** es clicable. Al pinchar se abre un panel con
las cuentas de esa etapa, ordenadas **por número de oportunidades de más a
menos**, y dentro de cada una sus oportunidades con importe, probabilidad y
fecha de cierre. En `Proposal` la primera es **S4G**, con la oportunidad
**AI CoE** marcada como *Cierre vencido*.

Lo relevante para la demo: **los enlaces navegan de verdad**. Al pinchar el
nombre de una cuenta o una oportunidad se hace `NavigationMixin.Navigate` al
registro real, así que desde el dashboard se puede saltar a la cuenta S4G y
continuar la demo allí.

Para que eso funcione, el bloque `IDS` de `pnpCockpitData.js` guarda los IDs
reales de la org de demo. **Es lo único que no es mock del módulo.** Las filas
sin `recordId` se pintan como texto plano, sin cursor ni chevron, de forma que
nunca hay un clic que no lleve a ningún sitio.

> Si se reconstruye la org, los IDs cambian. Refresca el bloque `IDS` con:
>
> ```bash
> sf data query -q "SELECT Id, Name FROM Account ORDER BY Name" --target-org plug-and-play
> sf data query -q "SELECT Id, Name FROM Opportunity WHERE Account.Name='S4G'" --target-org plug-and-play
> ```
>
> Mientras no se refresquen, la navegación fallará pero el resto del panel
> seguirá funcionando igual.

### `pnpAccountBrief` — Radar de cuenta

Panel para la página de registro de **Account**. Como el cockpit, es **100%
mock**, pero las cifras están cableadas para cuadrar con la cuenta **S4G** que
siembran `seedPnpS4GAccount.apex` y `seedPnpS4GService.apex`: si el usuario abre
el related list de oportunidades o de casos, ve exactamente los mismos números.

Secciones:

- **KPIs (8):** ARR vigente 200K · Valor de vida 600K · Pipeline abierto 580K ·
  Health score 82 · Tasa de éxito 75% · Renovación en 297 días · Consumo del
  bundle 68% · Casos abiertos 3.
- **Resumen del agente:** tres párrafos sobre el estado de la relación, con
  barra de confianza.
- **Qué hacer ahora:** 4 sugerencias ordenadas por impacto, clicables (emiten el
  evento `briefaction`).
- **Mapa de relación:** los 5 contactos reales con rol, sentimiento y última
  interacción.
- **Señales de riesgo:** caso escalado, bundle infrautilizado, duda de
  facturación en espera.
- **Oportunidades abiertas** (ver abajo) y **Historia de la relación**
  (desde jul-2023).

Cada fila de **Oportunidades abiertas** es clicable y abre una ficha con 8
KPIs de esa oportunidad (importe, probabilidad, cierre, días en etapa,
descuento, presupuesto, actividades y última interacción), una lectura del
agente, la próxima acción, el contacto clave y el bloqueante. Los KPIs se
colorean según su estado, así que en `S4G - AI CoE` el cierre vencido sale en
rojo y el descuento en ámbar.

La ficha termina con **"Abrir la oportunidad"**, que navega al registro real
para continuar la demo allí. Los IDs viven en el bloque `IDS` de
`pnpBriefData.js`, igual que en `pnpCockpitData.js`.

### `pnpOpportunityBrief` — Radar de oportunidad

Panel para la página de registro de **Opportunity**, escrito contra **S4G - AI
CoE**. Las 18 actividades que menciona existen de verdad: las crea
`scripts/apex/seedPnpS4GAiCoeActivities.apex` (ver abajo).

Secciones:

- **Ruta de etapas** Discovery → Closed Won, con la actual resaltada.
- **KPIs (8):** importe 180K · probabilidad 80% que la IA recalcula al 72% ·
  **cierre vencido hace 6 días** (tarjeta en rojo) · 41 días en etapa ·
  descuento 14% sobre umbral · presupuesto `In Review` · 18 actividades
  (14 cerradas) · última interacción hace 7 días.
- **Diagnóstico del agente:** por qué baja la probabilidad, apoyado en la
  actividad real.
- **Próxima mejor acción:** las tres jugadas del guión de la demo — someter a
  aprobación componible, generar la propuesta con DocGen, y contrato + firma.
- **Riesgos detectados** con su mitigación, **mapa de decisores** con barra de
  influencia, **checklist de cierre** y **timeline** de la actividad.

## Actividades de la oportunidad AI CoE

El panel de oportunidad presupone que la oportunidad tiene historia. Se siembra
con:

```bash
sf apex run -f scripts/apex/seedPnpS4GAiCoeActivities.apex --target-org plug-and-play
```

Es idempotente (hace match por asunto) y además **repara** las tres tareas y el
evento que `seedPnpS4GService.apex` creó con `WhatId` vacío, porque en su
momento se ejecutó antes de que existiera la oportunidad.

Resultado: 13 tareas + 5 eventos en `S4G - AI CoE`, 14 cerradas y 4 abiertas,
del 12/05/2026 al 30/09/2026.

## Despliegue

La org `plug-and-play` está autenticada en `sf` CLI. Ruta directa (recomendada,
no requiere importar la org en CumulusCI):

```bash
sf project deploy start -d unpackaged/post_pnp_ux --target-org plug-and-play
```

Si la org está registrada en CumulusCI (alias `pnp`, ver
`demo/build-spec.md` §I.1), también puedes usar la task del repo:

```bash
cci task run deploy_pnp_ux --org pnp
```

### Colocación en App Builder

Los tres componentes se colocan **a mano** para no pisar los layouts existentes.

**Home:**

1. Setup → Lightning App Builder → nueva **Home Page** (o edita la de la app
   Plug & Play).
2. Arrastra **"Plug & Play Sales Cockpit"** a una región a ancho completo.
3. **Activate** → asígnala como Home de la app Plug & Play.

**Cuenta y oportunidad:**

1. Abre el registro de **S4G** (o de la oportunidad **S4G - AI CoE**) →
   engranaje → **Edit Page**.
2. Arrastra **"Plug & Play Account Brief"** / **"Plug & Play Opportunity
   Brief"**. Los dos paneles son anchos: ponlos en una región a ancho completo,
   idealmente como **primera pestaña** del contenedor central.
3. **Activate** → *Assign as Org Default* (o solo para la app Plug & Play).

Los paneles no leen el registro: aunque reciben `recordId`, todo el contenido es
mock. Colocarlos en otra cuenta u oportunidad seguirá mostrando los datos de S4G.

## Propiedades (App Builder)

**Plug & Play Sales Cockpit**

| Propiedad | Default | Descripción |
|---|---|---|
| Título del panel | `Sales Cockpit` | Título mostrado en la cabecera |
| Nombre para el saludo | `Nacho` | Se usa en "Buenos días, …" |
| Periodo por defecto | `YTD` | `QTD`, `YTD` o `L12M` |
| Divisa por defecto | `USD` | `USD`, `EUR` o `JPY` |
| Ocultar Forecast / Embudo / Servicios / Mix / Aprobaciones / Renovaciones | `false` | Toggles para recortar el panel en directo |

**Plug & Play Account Brief**

| Propiedad | Default | Descripción |
|---|---|---|
| Rótulo del panel | `Radar de cuenta` | Texto pequeño sobre el nombre de la cuenta |
| Ocultar Resumen del agente / Qué hacer ahora / Mapa de relación / Señales de riesgo / Oportunidades abiertas / Historia de la relación | `false` | Toggles por sección |

**Plug & Play Opportunity Brief**

| Propiedad | Default | Descripción |
|---|---|---|
| Rótulo del panel | `Radar de oportunidad` | Texto pequeño sobre el nombre de la oportunidad |
| Ocultar Diagnóstico del agente / Próxima mejor acción / Riesgos detectados / Mapa de decisores / Checklist de cierre / Actividad del trato | `false` | Toggles por sección |

## Ajustar las cifras antes de una demo

**Dashboard** — edita solo `lwc/pnpCockpitData/pnpCockpitData.js`:

- `KPIS[]` — cada KPI tiene `base` (valor en USD, modo YTD), `delta`,
  `deltaDir`, `spark[]` (serie de la sparkline) y `note` (la cita de discovery).
- `scalable: true` hace que el valor se multiplique por el factor de periodo
  (`PERIOD_FACTORS`); ponlo en `false` para tasas, plazos o conteos.
- `FORECAST`, `FUNNEL`, `TOP_SERVICES`, `VERTICAL_MIX`, `APPROVALS` y `RENEWALS`
  controlan los widgets.
- `CURRENCIES` define símbolo y tipo de cambio de cada divisa.

**Paneles de cuenta y oportunidad** — edita solo
`lwc/pnpBriefData/pnpBriefData.js`:

- `ACCOUNT_KPIS[]` y `OPP_KPIS[]` — cada KPI lleva `value` (número al que sube
  el contador), `display` (texto final exacto), `format`
  (`currency`/`percent`/`days`/`number`/`text`), `delta` + `deltaLabel` +
  `deltaTone`, y opcionalmente `progress` y `note`. `alert: true` pinta la
  tarjeta en rojo.
- `ACCOUNT_SUMMARY` / `OPP_DIAGNOSIS` — el texto del agente y su confianza.
- `ACCOUNT_SUGGESTIONS` / `OPP_NEXT_ACTIONS`, `ACCOUNT_RISKS` / `OPP_RISKS`,
  `ACCOUNT_CONTACTS` / `OPP_STAKEHOLDERS`, `OPP_CHECKLIST` y las dos timelines.
- `DEMO_TODAY` documenta la fecha de referencia del guión (21/09/2026), que es
  de donde salen los "hace N días". Si la demo se mueve mucho de fecha, revisa
  los KPIs `renewal`, `overdue`, `stageage` y `lasttouch`.

No hace falta tocar los componentes ni el CSS para cambiar los números.
