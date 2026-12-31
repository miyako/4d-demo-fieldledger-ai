# Design Rationale

## Interface Concepts Evaluated

### Concept A — Classic MDI Table Windows
Separate floating Input/Output windows per table (`Projects`, `Samples`, `CustodyEvents`, `AnalyticalResults`, `Reports`), driven by menu items.
- **Pros:** Fast to scaffold in traditional 4D.
- **Cons:** High context-switching cost; obscures the field-to-lab provenance chain; feels like a database browser rather than an environmental consultancy application.

### Concept B — Unified Mission-Control Sidebar Shell *(Selected)*
A single 1280×800 native 4D desktop workspace (`FieldLedger`) with a persistent deep slate-pine left navigation rail (Page 0), adaptive topbar/statusbar, 12 focused workflow pages following the chronological sampling-to-report lifecycle, inline master-detail inspectors, live KPI cards, embedded custom SVG hydrology map, and direct PDF/test triggers.
- **Pros:** Mirrors Clearbrook Environmental's real workflow (`Plan → Visit → Sample → Custody → Lab → Review → Snapshot`), keeps exceptions visible at launch, scales cleanly across light/dark macOS appearances, and preserves instant keyboard menu navigation (`⌘1`–`⌘9`, `⌘F`, `⌘,`).
- **Cons:** Larger single form definition (`form.4DForm`) requiring careful CSS/JSON discipline and form-class typing (`FL_WorkspaceController`).

### Concept C — Kanban Custody Board
Horizontal swimlanes (`Registered → Sealed → In Transit → At Lab → Analyzed → Reported`) with drag-and-drop sample cards.
- **Pros:** Strong visual status tracking for couriers.
- **Cons:** Poor fit for high-density analytical results tables, multi-criteria comparisons, and detailed audit timelines; drag-and-drop bypasses explicit transfer verification (custodian identity, timestamp, seal check, cooler temperature).

## Visual Identity: Clearbrook Environmental

- **Mineral Teal (`#0E6E6B` / `#4AB7B2` dark):** Precision water science and primary actions.
- **Deep Slate-Pine (`#163238` / `#0B1518` dark):** Authoritative persistent navigation rail and archival PDF banners.
- **Warm Limestone (`#F4F1EA` / `#132024` dark):** Calm, organic field-notebook canvas replacing sterile default greys.
- **Brass (`#B8862D` / `#DFB05A` dark):** Controlled report seals, signatures, and PDF export actions.
- **Theme Independence for Print:** All `Print_*` forms bind exclusively to `.fl-print-*` classes outside `@media (prefers-color-scheme: ...)` so dark mode never leaks into issued PDF documents.
