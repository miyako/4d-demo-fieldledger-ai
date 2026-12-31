# User Guide & Acceptance Walkthrough

## Launching FieldLedger

1. Open `Project/FieldLedger.4DProject` in **4D 21 R3+ / 21.3 LTS / 21 R5**.
2. `On Startup` calls `fl_start`, which opens the unified workspace in worker 1 via `CALL WORKER(1; Current method name; {})` and installs the menu bar.
3. On a fresh data file, `FL_SeedService.seedAll()` idempotently initializes the deterministic Clearbrook Environmental dataset (4 projects, 12 sites, 9 samples including the 6+1 groundwater demo round, custody events, lab manifest, immutable results with revision history, and signed issued report snapshot `RPT-CBK-GW-2026-01`).

## Primary Screens (`Navigate` menu or Left Rail)

1. **Dashboard (`⌘1`)** — Hero overview, 4 live KPIs, 7-stage workflow strip, projects list, and live operational exceptions feed.
2. **Schedule & Plans (`⌘2`)** — Sampling plans and planned location/container/preservation specs.
3. **Sites & Map (`⌘3`)** — Alder Creek & Waimakariri schematic vector SVG map + monitoring site register + Open-Meteo/Nominatim enrichment.
4. **Field Visits (`⌘4`)** — Visit sheet inspector with GPS, weather provenance, field readings, deviations, and attachment references.
5. **Samples & Containers (`⌘5`)** — Sample register (non-recycled tombstone IDs) + requested tests compatibility & holding-time deadlines.
6. **Chain of Custody (`⌘6`)** — Sequential immutable custody timeline per sample including seal checks and transit exceptions.
7. **Lab Submissions (`⌘7`)** — Submission manifests and receipt holding-time evaluations.
8. **Results & Revisions (`⌘8`)** — Analytical results showing original vs superseding revisions (`RES-GW003-NO3-1` → `RES-GW003-NO3-2`) + live immutability guard button.
9. **Exceedances & Criteria (`⌘9`)** — Versioned criteria sets, threshold rules, and derived exceedances (`MW-04` Lead `0.018 > 0.01 mg/L`).
10. **Reports & Snapshots** — Controlled issued report `RPT-CBK-GW-2026-01`, normalized frozen rows, SHA-256 verification, and native PDF export.
11. **Global Search (`⌘F`)** — Real persisted ORDA search across 7 entity scopes with facet counts and saved searches.
12. **Audit Log & Walkthrough** — Append-only audit trail + 7-step guided reviewer walkthrough + in-app acceptance suite runner.

## Headless CLI Runner (`fl_ci_runner`)

Invoke via `tool4d`:

```bash
TOOL4D="/Applications/tool4d/tool4d/21R5B/100227/tool4d.app/Contents/MacOS/tool4d"
PROJ="Project/FieldLedger.4DProject"

"$TOOL4D" --project "$PROJ" --skip-onstartup --startup-method fl_ci_runner --user-param compile --dataless
"$TOOL4D" --project "$PROJ" --skip-onstartup --startup-method fl_ci_runner --user-param seed
"$TOOL4D" --project "$PROJ" --skip-onstartup --startup-method fl_ci_runner --user-param test
"$TOOL4D" --project "$PROJ" --skip-onstartup --startup-method fl_ci_runner --user-param api_live
"$TOOL4D" --project "$PROJ" --skip-onstartup --startup-method fl_ci_runner --user-param export_pdfs
"$TOOL4D" --project "$PROJ" --skip-onstartup --startup-method fl_ci_runner --user-param verify_persistence
```

Outputs are written to `tmp/ci/*.json` (`compile.json`, `seed.json`, `tests.json`, `api_live.json`, `pdfs.json`, `persistence.json`) and generated PDFs to `docs/samples/*.pdf`.

## Runtime GUI Screenshots (`fl_screenshot_workspace`)

Run with full `4D.app` (no `--headless`):

```bash
"/Applications/4D 21.3 LTS (100719)/4D.app/Contents/MacOS/4D" \
  --project "$PROJ" \
  --skip-onstartup \
  --startup-method fl_screenshot_workspace \
  --user-param "1:/PACKAGE/docs/screenshots/dashboard.png"
```
