# Relational Data Model & Schema

`Project/Sources/catalog.4DCatalog` defines **24 tables**, **51 ORDA relations**, and **91 indexes** (all primary keys, unique business identifiers, and foreign keys indexed). Validated against `base.dtd` with `xmllint` and zero duplicate UUIDs.

## Entity Relationship Overview

```mermaid
erDiagram
  Clients ||--o{ Projects : commissions
  People ||--o{ Projects : leads
  Projects ||--o{ Sites : contains
  Projects ||--o{ SamplingPlans : schedules
  SamplingPlans ||--o{ PlanItems : specifies
  Sites ||--o{ PlanItems : located_at
  Projects ||--o{ FieldVisits : records
  Sites ||--o{ FieldVisits : visited_at
  Projects ||--o{ Samples : owns
  Sites ||--o{ Samples : collected_at
  FieldVisits ||--o{ Samples : logged_in
  Samples ||--o{ SampleRequestedTests : requests
  Analytes ||--o{ SampleRequestedTests : measures
  AnalyticalMethods ||--o{ SampleRequestedTests : governs
  Samples ||--o{ CustodyEvents : tracks
  Projects ||--o{ LabSubmissions : ships
  LabSubmissions ||--o{ LabSubmissionItems : includes
  Samples ||--o{ LabSubmissionItems : listed_on
  Samples ||--o{ AnalyticalResults : yields
  AnalyticalResults ||--o| AnalyticalResults : supersedes
  Projects ||--o{ CriteriaSets : evaluates_with
  CriteriaSets ||--o{ CriteriaLimits : defines
  Projects ||--o{ Reports : produces
  CriteriaSets ||--o{ Reports : frozen_against
  Reports ||--o{ ReportSnapshotItems : freezes
```

## Table Catalog Summary

| # | Table | Purpose | Key Constraints |
|---:|---|---|---|
| 1 | `Clients` | Councils, utilities, commercial clients | Unique `clientCode` |
| 2 | `People` | Staff across all 5 roles + lab signatories | Unique `personCode` |
| 3 | `Projects` | Environmental monitoring engagements | Unique `projectCode`; FK `clientID`, `leadScientistID` |
| 4 | `Sites` | Physical bores, river stations, soil pads, outfalls | Unique `siteCode`; GPS + elevation + geocode provenance |
| 5 | `Analytes` | Chemical/microbiological parameters | Unique `analyteCode` |
| 6 | `AnalyticalMethods` | Approved methods + container/preservation/holding time | Unique `methodCode`, `holdingTimeHours` |
| 7 | `CriteriaSets` | Versioned regulatory criteria headers | Unique `criteriaCode`, `versionNumber`, `criteriaStatus` |
| 8 | `CriteriaLimits` | Individual thresholds per analyte/matrix | FK `criteriaSetID`, `analyteID`, `comparisonOp`, `severity` |
| 9 | `ProjectAnalytes` | Approved analyte/method/RL junction per project | FK `projectID`, `analyteID`, `methodID` |
| 10 | `SamplingPlans` | Scheduled sampling campaigns | Unique `planCode` |
| 11 | `PlanItems` | Planned sample locations, containers, preservatives | FK `samplingPlanID`, `siteID` |
| 12 | `FieldVisits` | Field readings, GPS, weather provenance, deviations | Unique `visitCode`, `weatherSource`, `weatherFetchedAt` |
| 13 | `Samples` | Registered samples & QC blanks | Unique `sampleCode`, `currentCustodianID`, `lifecycleStatus` |
| 14 | `SampleRequestedTests` | Sample × analyte × method junction | `compatibilityStatus`, `holdingDeadlineAt`, `rejectionReason` |
| 15 | `CustodyEvents` | Immutable custody transfers, seals, exceptions | Unique `eventCode`, `sequenceNumber`, `exceptionFlag` |
| 16 | `LabSubmissions` | Lab manifests, receipt condition, cooler temp | Unique `manifestCode` |
| 17 | `LabSubmissionItems` | Manifest × sample receipt evaluation junction | `receiptStatus`, `holdingTimeCheck` |
| 18 | `AnalyticalResults` | Immutable results + self-referencing revisions | Unique `resultCode`, `supersedesResultID`, `isCurrent` |
| 19 | `Reports` | Controlled reports, approvals, SHA-256 hash | Unique `reportCode`, `snapshotHash`, justified `frozenSnapshot` |
| 20 | `ReportSnapshotItems` | Normalized frozen rows at issuance | FK `reportID`; never rewritten by criteria revisions |
| 21 | `AuditLogs` | Append-only operational & security audit log | Actor, severity, entity, before/after summary |
| 22 | `SavedSearches` | Persisted ORDA queries & filters | `entityScope`, `queryText`, `filterJson` |
| 23 | `ApiCache` | Cached public HTTP responses + TTL | Unique `cacheKey`, `providerName`, `fetchedAt`, `expiresAt` |
| 24 | `SampleCodeRegistry` | Append-only tombstones guaranteeing IDs never recycle | Unique `sampleCode`, `registryStatus` (`Active`/`Voided`) |

## Justified Historical Snapshot Exception

Relationships are **not** flattened into JSON. The single `Object` snapshot field `Reports.frozenSnapshot` is explicitly paired with normalized `ReportSnapshotItems` rows so an issued report retains an exact, auditable, cryptographically hashed (SHA-256) copy of the data, methods, qualifiers, and criteria version in force at the moment of issuance.
