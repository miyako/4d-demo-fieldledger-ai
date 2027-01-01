export interface ScreenshotItem {
  title: string;
  src: string;
  kind: 'runtime' | 'static';
  caption: string;
}

export interface DocumentItem {
  title: string;
  subtitle: string;
  href: string;
  sizeLabel: string;
}

export interface TelemetryRow {
  phase: string;
  session: string;
  tokens: string;
  duration: string;
  notes: string;
}

export const siteData = {
  target4D: '4D 21.3 LTS · tool4d 21 R5',
  compileStatus: '0 errors (tool4d 21R5.100227)',
  testSummary: '29 / 29 passed',
  apiSummary: 'Open-Meteo (HTTP 200) · Nominatim OSM (HTTP 200) · Cached locally',
  totalTokens: '22,145,446',
  totalDuration: '26m 2s',
  screenshots: [
    {
      title: 'Project Dashboard (Light Mode)',
      src: 'screenshots/runtime-dashboard.png',
      kind: 'runtime',
      caption: 'Live 4D 21.3 LTS capture: hero banner, 4 KPI cards, 7-stage lifecycle pipeline, 4 seeded projects, and live operational exceptions.',
    },
    {
      title: 'Project Dashboard (Dark Mode)',
      src: 'screenshots/runtime-dashboard-dark.png',
      kind: 'runtime',
      caption: 'Live 4D 21.3 LTS capture using native SET APPLICATION COLOR SCHEME dark theme — zero leakage into printed PDF styling.',
    },
    {
      title: 'Sites & Native SVG Watershed Map',
      src: 'screenshots/runtime-sites.png',
      kind: 'runtime',
      caption: '12 monitoring sites plotted over an original watershed SVG, enriched live via Open-Meteo DEM (18 m) and Nominatim reverse geocoding.',
    },
    {
      title: 'Chain of Custody & Tamper Seals',
      src: 'screenshots/runtime-custody.png',
      kind: 'runtime',
      caption: 'Sequential transfer log enforcing active-custodian checks, seal numbers, temperature logs, and holding-time exceptions.',
    },
    {
      title: 'Lab Results & Superseding Revisions',
      src: 'screenshots/runtime-results.png',
      kind: 'runtime',
      caption: 'Immutable original results paired with linked superseding revision provenance and derived exceedance evaluation.',
    },
    {
      title: 'Controlled Reports & SHA-256 Snapshots',
      src: 'screenshots/runtime-reports.png',
      kind: 'runtime',
      caption: 'Frozen RPT-CBK-GW-2026-01 snapshot displaying embedded geological cover art, live SHA-256 verification, and 10 immutable rows.',
    },
    {
      title: 'Audit Log & Guided Walkthrough',
      src: 'screenshots/runtime-audit.png',
      kind: 'runtime',
      caption: 'Append-only audit trail recording every sample registration, transfer, rejection, revision, and report issuance event.',
    },
    {
      title: 'Report Print Form Layout (Reference)',
      src: 'screenshots/static-print-report.png',
      kind: 'static',
      caption: 'Static fourdform 0.1.0 reference preview of Print_ReportSnapshot — rendered independently of desktop light/dark mode.',
    },
  ] as ScreenshotItem[],
  documents: [
    {
      title: 'Executive Brochure (4-Page A4)',
      subtitle: 'Astro print-ready monograph PDF with custom artwork',
      href: 'samples/fieldledger-brochure.pdf',
      sizeLabel: 'PDF · 4p',
    },
    {
      title: 'Controlled Analytical Report Snapshot',
      subtitle: 'Native 4D PDF · RPT-CBK-GW-2026-01 with SHA-256 hash',
      href: 'samples/Analytical-Report-Snapshot.pdf',
      sizeLabel: '4D PDF',
    },
    {
      title: 'Chain-of-Custody Manifest',
      subtitle: 'Native 4D PDF · COC-CBK-GW-2026-01 & transfer log',
      href: 'samples/Chain-of-Custody-Manifest.pdf',
      sizeLabel: '4D PDF',
    },
    {
      title: 'Sample Container Labels',
      subtitle: 'Native 4D PDF · Unique non-recycled IDs & seal tags',
      href: 'samples/Sample-Container-Labels.pdf',
      sizeLabel: '4D PDF',
    },
    {
      title: 'FieldLedger Project Brochure (Native 4D)',
      subtitle: 'Native 4D PDF · Embedded geological cross-section cover',
      href: 'samples/FieldLedger-Project-Brochure.pdf',
      sizeLabel: '4D PDF',
    },
  ] as DocumentItem[],
  telemetry: [
    {
      phase: 'Native 4D Application',
      session: 'Child build session (gemini-helium)',
      tokens: '10,583,158',
      duration: '22m 26s',
      notes: '24-table ORDA catalog, 22 classes, 27 methods, 6 forms, 29 tests, 6 docs, 2 visual polish rounds (55 calls)',
    },
    {
      phase: 'Graphics, Verification & Site',
      session: 'Coordinator session (gemini-helium)',
      tokens: '11,562,288',
      duration: '26m 2s',
      notes: '5 generated graphics, tool4d compile/test/API/PDF checks, 7 live 4D screenshots, Astro site & brochure (74 calls)',
    },
    {
      phase: 'Combined Total (wall-clock)',
      session: '2027-01-01 08:33:48 – 08:59:50 JST',
      tokens: '22,145,446',
      duration: '26m 2s',
      notes: '129 calls · 21,899,576 input (19,993,230 cache read + 1,906,346 uncached) + 245,870 output',
    },
  ] as TelemetryRow[],
};
