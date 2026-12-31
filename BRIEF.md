## 3. FieldLedger --- environmental sampling and laboratory chain of custody

**Business:** Clearbrook Environmental is a consultancy conducting
river, groundwater, soil, and industrial-site sampling for councils and
commercial clients. Clients require defensible sample provenance and
clear links between field observations, laboratory results, and issued
reports.

**Product objective:** Build a field-to-laboratory records system that
manages projects, sampling plans, sample containers, custody transfers,
laboratory submissions, analytical results, and controlled reports.

**Core users:** Project scientist, field technician, sample custodian,
laboratory coordinator, reviewing scientist.

**Principal workflows:** 1. Create a client project with sites,
objectives, analytes, reporting limits, sampling frequency, and approved
methods. 2. Generate a sampling plan with locations, sample types,
containers, preservatives, and required field measurements. 3. Record a
field visit, GPS coordinates, weather, site condition, photographs or
attachment references, and deviations from plan. 4. Register samples
with unique identifiers, collection time, matrix, depth, sampler,
container, preservation, and requested analyses. 5. Generate labels and
a chain-of-custody manifest. Record every transfer, seal, receipt, and
custody exception. 6. Record laboratory receipt condition,
accepted/rejected tests, analytical method, result, unit, detection
limit, and qualifier. 7. Compare results with project-specific criteria
and flag exceedances without changing the underlying measured value. 8.
Review and approve a report, then issue a fixed snapshot containing
methods, results, qualifiers, criteria, and revision metadata.

**Rules the application must enforce:** - Sample identifiers are unique
and never recycled. - Custody transfers require a current custodian,
timestamp, and receiving party; only the current custodian can initiate
the next transfer. - A sample cannot be submitted for an analysis
incompatible with its matrix, container, preservation, or holding
time. - Original laboratory results are immutable. Corrections require a
superseding result with provenance. - Exceedance status is derived from
the applicable criterion and result qualifier; criteria revisions must
not rewrite issued reports. - A report cannot be issued until required
reviews and data-quality checks are complete.

**Key screens and outputs:** Project dashboard; sampling calendar; site
register/map; field visit sheet; sample register; custody timeline; lab
submission manifest; result validation; exceedance review; controlled
PDF report; audit log.

**Demonstration scenario:** A groundwater sampling round creates six
samples and one field blank. One sample arrives outside its holding time
and is rejected for a particular analysis. The remaining results include
an exceedance, which is reviewed and included in a signed report
snapshot.

**Acceptance evidence:** Custody sequence tests; holding-time
boundaries; matrix/container validation; result revision history;
criteria versioning; report snapshot verification; incomplete-review
issue prevention; restart persistence.
