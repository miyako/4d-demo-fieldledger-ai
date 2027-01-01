# FieldLedger — Environmental Sampling & Laboratory Chain of Custody

**Clearbrook Environmental** · Built with native **4D 21**, **ORDA**, **object-oriented domain services**, **4D CSS** (light & dark mode), **`4D.HTTPRequest`**, and **native PDF printing**.

- **Featured Astro Site:** https://miyako.github.io/4d-demo-fieldledger-ai/
- **Executive Brochure (4-Page A4):** https://miyako.github.io/4d-demo-fieldledger-ai/brochure/ · [PDF](docs/samples/fieldledger-brochure.pdf)

---

## Screenshots (Live `4D 21.3 LTS` Runtime)

| Light Mode — Project Dashboard | Dark Mode — Project Dashboard |
| :---: | :---: |
| ![Project Dashboard Light](docs/screenshots/runtime-dashboard.png) | ![Project Dashboard Dark](docs/screenshots/runtime-dashboard-dark.png) |

| Sites & Native SVG Watershed Map | Controlled Reports & SHA-256 Snapshots |
| :---: | :---: |
| ![Sites & Map](docs/screenshots/runtime-sites.png) | ![Reports & Snapshots](docs/screenshots/runtime-reports.png) |

Additional captures:
- [Chain of Custody & Tamper Seals](docs/screenshots/runtime-custody.png) · [Lab Results & Superseding Revisions](docs/screenshots/runtime-results.png) · [Audit Log & Walkthrough](docs/screenshots/runtime-audit.png) *(all live `4D 21.3 LTS` runtime captures)*
- [Print Report Layout Reference](docs/screenshots/static/print-report.png) *(static `fourdform` 0.1.0 reference preview)*

---

## Overview

FieldLedger manages the complete environmental field-to-laboratory provenance chain: client projects, monitoring sites, versioned regulatory criteria, sampling plans, GPS field visits with live weather/geocoding provenance, non-recycled sample IDs, sequential custody transfers, laboratory manifests, holding-time checks, immutable analytical results with superseding revisions, controlled SHA-256 report snapshots, global ORDA search, preferences, and append-only auditing.

### Core Business Rules Enforced Transactionally
- **Unique, never-recycled sample IDs** enforced via append-only `SampleCodeRegistry` tombstones.
- **Sequential custody transfers** requiring current custodian ownership, monotonic timestamp, and receiving party.
- **Matrix, container, preservation, and holding-time validation** at both test request and laboratory manifest submission/receipt.
- **Immutable original laboratory results** — direct overwrites are refused; corrections append a linked superseding revision with mandatory reason.
- **Derived exceedance evaluation & versioned criteria** — revising criteria creates a new version and never rewrites issued reports.
- **Controlled report issuance gate** — blocks issuance until QA checks, result reviews, and reviewer/approver sign-offs are complete; freezes normalized `ReportSnapshotItems` + canonical sorted SHA-256 hash.

---

## Verification Evidence

| Check | Engine | Result |
| :--- | :--- | :--- |
| Project Compilation | `tool4d 21 R5 (21R5.100227)` | **PASS** — `{"success": true, "errors": []}` |
| Automated Acceptance Suite | `tool4d 21 R5` (isolated DB) | **PASS** — **29 / 29 passed**, 0 failed |
| Live External APIs | `4D.HTTPRequest` | **PASS** — Open-Meteo (HTTP 200: `16.9 °C`, `18 m`, `Partly cloudy`) & Nominatim OSM (HTTP 200: `Christchurch, Canterbury, NZ`), cached in `ApiCache` |
| Native 4D PDF Generation | `tool4d` + `Print form` | **PASS** — 4 PDFs generated from persisted records |
| Restart Persistence | Fresh `tool4d` reopen | **PASS** — all 22 seeded tables, `apiCache: 2`, and `reportSnapshotVerified: true` |
| Live Desktop UI & Dark Mode | `4D 21.3 LTS (100719)` | **PASS** — 7 runtime screenshots captured cleanly |
| Featured Astro Site & Brochure | Astro 5 + GitHub Pages | Built from `site/` and deployed via `.github/workflows/pages.yml` |

### Generated Documents (`docs/samples/`)
- [Analytical-Report-Snapshot.pdf](docs/samples/Analytical-Report-Snapshot.pdf) — Native 4D controlled snapshot PDF (`RPT-CBK-GW-2026-01`, SHA-256 verified)
- [Chain-of-Custody-Manifest.pdf](docs/samples/Chain-of-Custody-Manifest.pdf) — Native 4D COC manifest PDF (`COC-CBK-GW-2026-01`)
- [Sample-Container-Labels.pdf](docs/samples/Sample-Container-Labels.pdf) — Native 4D bottle labels PDF
- [FieldLedger-Project-Brochure.pdf](docs/samples/FieldLedger-Project-Brochure.pdf) — Native 4D summary brochure PDF with embedded cover artwork
- [fieldledger-brochure.pdf](docs/samples/fieldledger-brochure.pdf) — 4-page A4 executive brochure PDF (rendered from Astro `/brochure/`)

---

## Tokens Spent & Work Time

Tracked directly from `~/.copilot/session-store.db` (`assistant_usage_events`; snapshot taken `2027-01-01 08:59:50 +0900` right before final commit & Pages deploy):

| Session | Model | Calls | Input Tokens | Cache Read | Output Tokens | Total Tokens | Work Time (JST) |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: | :--- |
| Native 4D App Build (child) | `gemini-helium` | 55 | 10,414,253 | 10,059,488 | 168,905 | **10,583,158** | `08:36:28 – 08:58:54` (`22m 26s`) |
| Coordinator (graphics, `tool4d` checks, screenshots, Astro site & brochure) | `gemini-helium` | 74 | 11,485,323 | 9,933,742 | 76,965 | **11,562,288** | `08:33:48 – 08:59:50` (`26m 2s`) |
| **Combined Total (wall-clock)** | `gemini-helium` | **129** | **21,899,576** | **19,993,230** | **245,870** | **22,145,446** | **`08:33:48 – 08:59:50` (`26m 2s`)** |

*Note: `input_tokens` includes `cache_read_tokens` (uncached input: 1,906,346; cache write: 0). Sub-agent/tool calls inside each session are already included in the rows above.*

---

## Visual Assets & Architecture Documentation
- **Bespoke Graphics (`assets/graphics/`):** `hero-fieldledger.png`, `brochure-cover.png`, `lab-custody.png`, `hydrology-network.png`, `field-cooler.png`
- **Custom SVGs (`Resources/svg/`):** `clearbrook-logo.svg`, `clearbrook-logo_dark.svg`, `alder-creek-map.svg`, `workflow-strip.svg`
- [Architecture & Transaction Model](docs/architecture.md)
- [Relational Schema & ER Diagram (24 tables, 51 relations, 91 indexes)](docs/schema.md)
- [Design Rationale (3 UI concepts compared)](docs/design-rationale.md)
- [External API Integrations (Open-Meteo & Nominatim)](docs/external-apis.md)
- [User Guide & Acceptance Walkthrough](docs/acceptance-guide.md)
- [Candid Limitations & Deferred Items](docs/limitations.md)

## Quick Start

1. Open `Project/FieldLedger.4DProject` in **4D 21.3 LTS / 21 R5**.
2. On first launch, `On Startup` runs `fl_start`, idempotently seeds the `BRIEF.md` groundwater demonstration round (6 primary bores + 1 field blank, holding-time rejection on `CBK-26-GW-002` EPA-8260D, Lead exceedance on `MW-04`, revision lineage on `RES-GW003-NO3`, and signed report snapshot `RPT-CBK-GW-2026-01`), and opens the 12-page desktop workspace.
3. For headless verification (`compile`, `seed`, `test`, `api_live`, `export_pdfs`, `verify_persistence`) and runtime screenshot capture, see [docs/acceptance-guide.md](docs/acceptance-guide.md).
