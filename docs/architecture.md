# FieldLedger — System Architecture

FieldLedger is a native 4D 21 desktop application (`compatibilityVersion: 2130`, `tokenizedText: false`) for **Clearbrook Environmental**. It uses **ORDA** as the sole data-access interface, **object-oriented domain services** (`FL_*` classes), **entity classes** with null-safe computed attributes, **native project forms**, **4D CSS** with light/dark appearance switching, **built-in `4D.HTTPRequest`**, and **native PDF printing**.

No 4D Web Server, REST Server, SQL Server, Qodly Pro, 4D Write Pro, 4D View Pro, paid APIs, or third-party plugins are used.

## Layer Overview

```mermaid
flowchart TB
  UI[Native Forms: FieldLedger 12-page Shell, Preferences, 4 Print Forms]
  CTRL[FL_WorkspaceController Form Class]
  SVC[Domain Services: Sample, Custody, Lab, Criteria, Report, Search, Audit]
  API[FL_ApiService: 4D.HTTPRequest + ApiCache]
  PDF[FL_PdfService: Fixed-Light Native Print]
  PREFS[FL_PrefsService: External JSON Preferences]
  ORDA[ORDA DataStore + 8 Entity Classes]
  CAT[catalog.4DCatalog: 24 Tables, 51 Relations, 91 Indexes]
  EXT[(Open-Meteo & Nominatim Public APIs)]

  UI --> CTRL
  CTRL --> SVC
  CTRL --> API
  CTRL --> PDF
  CTRL --> PREFS
  SVC --> ORDA
  API --> ORDA
  API --> EXT
  PDF --> ORDA
  ORDA --> CAT
```

## Separation of Responsibilities

| Layer | Location | Responsibility |
|---|---|---|
| Schema | `Project/Sources/catalog.4DCatalog` | 24 relational tables, PKs, FKs, 51 ORDA relations, 91 indexes, journaling enabled |
| Entity classes | `Project/Sources/Classes/*Entity.4dm` | 8 classes providing null-safe display/computed getters (`displayValue`, `custodianName`, `canIssue`, `weatherSummary`, etc.) |
| Domain services | `Project/Sources/Classes/FL_*Service.4dm` | Pure business rules, transactional boundaries, immutability guards, SHA-256 snapshot hashing |
| External APIs | `Project/Sources/Classes/FL_ApiService.4dm` | Isolated `4D.HTTPRequest`, JSON parsing, caching (`ApiCache`), provenance timestamps, offline fallback |
| Document generation | `Project/Sources/Classes/FL_PdfService.4dm` + `Print_*` forms | Fixed-light archival native PDF rendering independent of UI dark mode |
| Preferences | `Project/Sources/Classes/FL_PrefsService.4dm` | Persisted outside business tables at `/DATA/fieldledger_prefs.json` |
| Presentation | `Project/Sources/Forms/FieldLedger/` + `FL_WorkspaceController.4dm` | Unified 12-page desktop workspace shell with page-0 navigation & hidden color refs |
| Seed & Tests | `FL_SeedService.4dm`, `FL_TestSuite.4dm`, `fl_ci_runner.4dm` | Idempotent deterministic dataset, 22+ acceptance assertions, headless CLI automation |

## Transactional Integrity

Every multi-record state transition executes inside `ds.startTransaction()` / `ds.validateTransaction()` / `ds.cancelTransaction()` with preconditions validated *before* opening writes:

- **Sample Registration** (`FL_SampleService.registerSample`): Reserves `SampleCodeRegistry` tombstone + inserts `Samples` + appends `CustodyEvents` sequence `#1` atomically.
- **Custody Transfer** (`FL_CustodyService.transferCustody`): Verifies current custodian ownership, non-empty recipient, valid monotonic timestamp, increments `sequenceNumber`, appends immutable `CustodyEvents` row, and updates `Samples.currentCustodianID` + `lifecycleStatus`.
- **Lab Manifest Submission & Receipt** (`FL_LabService.createManifest`, `receiveManifest`): Blocks submission if any test is incompatible with matrix/container/preservation or already past holding time; on receipt, rejects expired tests automatically and appends immutable `LabRejection` custody events.
- **Result Revision** (`FL_LabService.supersedeResult`): Leaves original measured values, qualifiers, and limits untouched; marks `isCurrent = false` and appends a linked revision row with mandatory reason.
- **Criteria Revision** (`FL_CriteriaService.reviseCriteriaSet`): Creates a new `CriteriaSets` version (`versionNumber + 1`), copies/updates limits, marks old version `Superseded`, and **never** touches issued reports or `ReportSnapshotItems`.
- **Report Issuance** (`FL_ReportService.issueReport`): Refuses issuance unless `reportStatus = "Approved"`, `qaChecksComplete = true`, reviewers/approvers are assigned, and zero project results are `Pending`. Freezes normalized `ReportSnapshotItems` + `frozenSnapshot` object + canonical sorted SHA-256 `snapshotHash`.
