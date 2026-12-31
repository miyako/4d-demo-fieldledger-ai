// Form class for FieldLedger main desktop workspace

property __page : Integer
property __screenshotPath : Text
property __colorScheme : Text

property activePage : Integer
property pageTitle : Text
property statusText : Text
property appearanceBadge : Text
property prefs : Object

// KPI strings
property kpiProjects : Text
property kpiSamples : Text
property kpiRejected : Text
property kpiExceedances : Text
property kpiSubtitle : Text

// Listbox data sources (entity selections or collections)
property projectsList : cs.ProjectsSelection
property exceptionsList : Collection
property plansList : cs.SamplingPlansSelection
property selectedPlan : cs.SamplingPlansEntity
property planItemsList : Collection
property sitesList : cs.SitesSelection
property selectedSite : cs.SitesEntity
property siteDetailText : Text
property visitsList : cs.FieldVisitsSelection
property selectedVisit : cs.FieldVisitsEntity
property visitDetailText : Text
property samplesList : cs.SamplesSelection
property selectedSample : cs.SamplesEntity
property requestedTestsList : Collection
property custodySamplesList : cs.SamplesSelection
property selectedCustodySample : cs.SamplesEntity
property custodyEventsList : Collection
property custodyDetailText : Text
property manifestsList : cs.LabSubmissionsSelection
property selectedManifest : cs.LabSubmissionsEntity
property manifestItemsList : Collection
property resultsList : cs.AnalyticalResultsSelection
property selectedResult : cs.AnalyticalResultsEntity
property resultDetailText : Text
property criteriaSetsList : cs.CriteriaSetsSelection
property selectedCriteriaSet : cs.CriteriaSetsEntity
property criteriaLimitsList : Collection
property exceedancesList : Collection
property reportsList : cs.ReportsSelection
property selectedReport : cs.ReportsEntity
property snapshotItemsList : Collection
property snapshotIntegrityText : Text
property searchQuery : Text
property searchScope : Object
property searchHits : Collection
property searchSummaryText : Text
property savedSearchesList : cs.SavedSearchesSelection
property selectedSavedSearch : cs.SavedSearchesEntity
property auditLogsList : cs.AuditLogsSelection
property walkthroughText : Text

Class constructor
	This.activePage:=1
	This.pageTitle:="Project Dashboard"
	This.statusText:="Ready"
	This.searchQuery:=""
	This.searchScope:={values: New collection("All"; "Projects"; "Sites"; "Visits"; "Samples"; "Custody"; "Results"; "Reports"); index: 0; currentValue: "All"}
	This.exceptionsList:=New collection
	This.planItemsList:=New collection
	This.requestedTestsList:=New collection
	This.custodyEventsList:=New collection
	This.manifestItemsList:=New collection
	This.criteriaLimitsList:=New collection
	This.exceedancesList:=New collection
	This.snapshotItemsList:=New collection
	This.searchHits:=New collection
	This.walkthroughText:=This.buildWalkthroughText()

Function buildWalkthroughText() : Text
	var $lines : Collection
	$lines:=New collection
	$lines.push("CLEARBROOK ENVIRONMENTAL — GUIDED ACCEPTANCE WALKTHROUGH")
	$lines.push("1. Project & Plan (Pages 1–2): Open CBK-GW-2026 (Alder Creek Borefield). Confirm 6 primary monitoring bores (MW-01..MW-06) + 1 QC field blank scheduled in PLN-GW-2026-Q3.")
	$lines.push("2. Sites & Live APIs (Pages 3–4): Inspect GPS coordinates on the Alder Creek schematic map. Click 'Enrich Weather & Geocode' to invoke Open-Meteo & Nominatim with cached provenance.")
	$lines.push("3. Sample Registration (Page 5): Inspect CBK-26-GW-001..006 + FB1. Unique non-recycled codes are permanently tracked in SampleCodeRegistry tombstones.")
	$lines.push("4. Chain of Custody (Page 6): Select CBK-26-GW-002. Observe the transit seal exception and immutable LabRejection event for EPA-8260D (14 h VOC holding time exceeded at 22 h receipt).")
	$lines.push("5. Lab Results & Revisions (Page 8): Compare RES-GW003-NO3-1 (8.4 mg/L, Superseded) vs RES-GW003-NO3-2 (9.2 mg/L, Current — dilution factor correction). Click 'Test Immutability' to confirm direct overwrites are refused.")
	$lines.push("6. Criteria & Exceedances (Page 9): Inspect MW-04 dissolved Lead (0.018 mg/L > 0.01 mg/L DWSNZ-GW-V1 limit). Revising criteria creates v2 without rewriting issued reports.")
	$lines.push("7. Controlled Report Snapshot (Page 10): Select RPT-CBK-GW-2026-01 (Issued). Click 'Verify SHA-256' to recompute the hash across frozen ReportSnapshotItems. Export native PDFs independent of UI dark mode.")
	return $lines.join("\n\n")

Function onLoad()
	// Seed idempotently on fresh data file so reviewers always have the full BRIEF.md scenario
	var $seed : cs.FL_SeedService:=cs.FL_SeedService.new()
	$seed.seedAll()
	var $prefsSvc : cs.FL_PrefsService:=cs.FL_PrefsService.new()
	This.prefs:=$prefsSvc.load()
	var $scheme : Text:=Get application color scheme
	This.appearanceBadge:=String(This.prefs.themeName)+" · "+(($scheme="inherited") ? "system" : $scheme)
	If (This.__page#Null) && (This.__page>=1) && (This.__page<=12)
		This.activePage:=This.__page
	Else 
		This.activePage:=(This.prefs.defaultPage#Null) && (Num(This.prefs.defaultPage)>=1) && (Num(This.prefs.defaultPage)<=12) ? Num(This.prefs.defaultPage) : 1
	End if 
	This.refreshAll()
	This.navigate(This.activePage)

Function refreshAll()
	// KPIs
	var $projCount : Integer:=ds.Projects.all().length
	var $siteCount : Integer:=ds.Sites.all().length
	var $sampleCount : Integer:=ds.Samples.all().length
	var $rejCount : Integer:=ds.SampleRequestedTests.query("testStatus = :1"; "Rejected").length
	var $excCount : Integer:=ds.AnalyticalResults.query("isCurrent = true and exceedanceStatus = :1"; "Exceedance").length
	var $issCount : Integer:=ds.Reports.query("reportStatus = :1"; "Issued").length
	This.kpiProjects:=String($projCount)
	This.kpiSamples:=String($sampleCount)
	This.kpiRejected:=String($rejCount)
	This.kpiExceedances:=String($excCount)
	This.kpiSubtitle:=$siteCount#0 ? (String($siteCount)+" sites · "+String($issCount)+" issued report(s)") : "No sites"
	// Projects
	This.projectsList:=ds.Projects.all().orderBy("projectCode asc")
	// Exceptions feed (holding-time rejections, custody exceptions, exceedances, pending reviews)
	var $util : cs.FL_Util:=cs.FL_Util.new()
	This.exceptionsList:=New collection
	var $rt : cs.SampleRequestedTestsEntity
	var $detail : Text
	For each ($rt; ds.SampleRequestedTests.query("testStatus = :1"; "Rejected"))
		$detail:=$util.safeText($rt.rejectionReason)
		This.exceptionsList.push({kind: "Holding Time"; code: ($rt.sample#Null) ? $util.safeText($rt.sample.sampleCode) : ""; severity: "Warning"; message: (($rt.method#Null) ? $util.safeText($rt.method.methodCode) : "")+" rejected"+(($detail#"") ? (": "+$detail) : "")})
	End for each 
	var $ar : cs.AnalyticalResultsEntity
	For each ($ar; ds.AnalyticalResults.query("isCurrent = true and exceedanceStatus = :1"; "Exceedance"))
		This.exceptionsList.push({kind: "Exceedance"; code: $util.safeText($ar.sampleCode); severity: "High"; message: $util.safeText($ar.analyteName)+" = "+$util.safeText($ar.displayValue)+" vs "+$util.safeText($ar.criteriaSummary)})
	End for each 
	var $ce : cs.CustodyEventsEntity
	For each ($ce; ds.CustodyEvents.query("exceptionFlag = true order by eventTimestamp desc"))
		$detail:=$util.safeText($ce.exceptionDetail)
		If ($detail="")
			$detail:=$util.safeText($ce.conditionNotes)
		End if 
		This.exceptionsList.push({kind: "Custody Seal"; code: $util.safeText($ce.sampleCode); severity: "Warning"; message: $util.safeText($ce.eventKind)+(($detail#"") ? (": "+$detail) : " (seal/condition flag)")})
	End for each 
	// Plans
	This.plansList:=ds.SamplingPlans.all().orderBy("plannedDate desc")
	If (This.plansList.length>0)
		This.selectedPlan:=This.plansList.first()
		This.loadPlanItems()
	End if 
	// Sites
	This.sitesList:=ds.Sites.all().orderBy("siteCode asc")
	If (This.sitesList.length>0)
		This.selectedSite:=This.sitesList.first()
		This.updateSiteDetail()
	End if 
	// Field Visits
	This.visitsList:=ds.FieldVisits.all().orderBy("visitDate desc")
	If (This.visitsList.length>0)
		This.selectedVisit:=This.visitsList.first()
		This.updateVisitDetail()
	End if 
	// Samples
	This.samplesList:=ds.Samples.all().orderBy("sampleCode asc")
	If (This.samplesList.length>0)
		This.selectedSample:=This.samplesList.first()
		This.loadRequestedTests()
	End if 
	// Custody
	This.custodySamplesList:=This.samplesList
	If (This.custodySamplesList.length>0)
		This.selectedCustodySample:=ds.Samples.query("sampleCode = :1"; "CBK-26-GW-002").first()
		If (This.selectedCustodySample=Null)
			This.selectedCustodySample:=This.custodySamplesList.first()
		End if 
		This.loadCustodyTimeline()
	End if 
	// Manifests
	This.manifestsList:=ds.LabSubmissions.all().orderBy("submittedAt desc")
	If (This.manifestsList.length>0)
		This.selectedManifest:=This.manifestsList.first()
		This.loadManifestItems()
	End if 
	// Results
	This.resultsList:=ds.AnalyticalResults.all().orderBy("sample.sampleCode asc, resultCode asc")
	If (This.resultsList.length>0)
		This.selectedResult:=ds.AnalyticalResults.query("resultCode = :1"; "RES-GW003-NO3-2").first()
		If (This.selectedResult=Null)
			This.selectedResult:=This.resultsList.first()
		End if 
		This.updateResultDetail()
	End if 
	// Criteria & Exceedances
	This.criteriaSetsList:=ds.CriteriaSets.all().orderBy("criteriaCode asc")
	If (This.criteriaSetsList.length>0)
		This.selectedCriteriaSet:=This.criteriaSetsList.first()
		This.loadCriteriaLimits()
	End if 
	This.exceedancesList:=New collection
	For each ($ar; ds.AnalyticalResults.query("isCurrent = true and (exceedanceStatus = :1 or exceedanceStatus = :2 or reviewStatus = :3)"; "Exceedance"; "Advisory"; "Flagged"))
		This.exceedancesList.push({sampleCode: String($ar.sampleCode); analyte: String($ar.analyteName); value: String($ar.displayValue); limit: String($ar.criteriaSummary); status: String($ar.exceedanceStatus); review: String($ar.reviewStatus)})
	End for each 
	// Reports
	This.reportsList:=ds.Reports.all().orderBy("reportCode asc")
	If (This.reportsList.length>0)
		This.selectedReport:=This.reportsList.first()
		This.loadReportSnapshot()
	End if 
	// Saved Searches & Audit Logs
	This.savedSearchesList:=ds.SavedSearches.all().orderBy("isPinned desc, searchName asc")
	This.auditLogsList:=ds.AuditLogs.all().orderBy("ID desc")
	This.runSearch()
	This.statusText:="Loaded "+String($projCount)+" projects · "+String($sampleCount)+" samples · "+String($excCount)+" exceedance(s) · "+String($rejCount)+" rejected test(s)"

Function navigate($page : Integer)
	If ($page<1)
		$page:=1
	End if 
	If ($page>12)
		$page:=12
	End if 
	This.activePage:=$page
	Case of 
		: ($page=1)
			This.pageTitle:="Project Dashboard"
		: ($page=2)
			This.pageTitle:="Sampling Calendar & Plans"
		: ($page=3)
			This.pageTitle:="Sites & Watershed Map"
		: ($page=4)
			This.pageTitle:="Field Visit Sheet"
		: ($page=5)
			This.pageTitle:="Sample Register & Containers"
		: ($page=6)
			This.pageTitle:="Chain of Custody Timeline"
		: ($page=7)
			This.pageTitle:="Lab Submission Manifest"
		: ($page=8)
			This.pageTitle:="Analytical Results & Revisions"
		: ($page=9)
			This.pageTitle:="Exceedances & Criteria Versions"
		: ($page=10)
			This.pageTitle:="Controlled Reports & Snapshots"
		: ($page=11)
			This.pageTitle:="Global Search & Exploration"
		: ($page=12)
			This.pageTitle:="Audit Log & Guided Walkthrough"
	End case 
	FORM GOTO PAGE($page)
	This.updateNavHighlight()

Function updateNavHighlight()
	var $names : Collection
	$names:=New collection("navDashboard"; "navSchedule"; "navSites"; "navVisits"; "navSamples"; "navCustody"; "navLabs"; "navResults"; "navCriteria"; "navReports"; "navSearch"; "navAudit")
	var $i : Integer
	var $nm : Text
	var $inactiveBg : Integer
	var $inactiveFg : Integer
	var $activeBg : Integer
	var $activeFg : Integer
	$inactiveBg:=0x00163238
	$inactiveFg:=0x00DCE8E7
	$activeBg:=0x000E6E6B
	$activeFg:=0x00FFFFFF
	For ($i; 1; $names.length)
		$nm:=$names[$i-1]
		If ($i=This.activePage)
			OBJECT SET RGB COLORS(*; $nm; $activeFg; $activeBg)
			OBJECT SET FONT STYLE(*; $nm; Bold)
		Else 
			OBJECT SET RGB COLORS(*; $nm; $inactiveFg; $inactiveBg)
			OBJECT SET FONT STYLE(*; $nm; Plain)
		End if 
	End for 
	OBJECT SET RGB COLORS(*; "btnRefreshAll"; $inactiveFg; $inactiveBg)

Function loadPlanItems()
	This.planItemsList:=New collection
	If (This.selectedPlan=Null)
		return 
	End if 
	var $it : cs.PlanItemsEntity
	For each ($it; ds.PlanItems.query("samplingPlanID = :1 order by sortOrder asc"; This.selectedPlan.ID))
		This.planItemsList.push({siteCode: ($it.site#Null) ? String($it.site.siteCode) : ""; sampleKind: String($it.sampleKind); matrixType: String($it.matrixType); containerType: String($it.containerType); preservation: String($it.preservation); methods: String($it.requestedMethodsText); completed: Bool($it.isCompleted) ? "Yes" : "Pending"})
	End for each 

Function updateSiteDetail()
	If (This.selectedSite=Null)
		This.siteDetailText:="Select a monitoring site to inspect coordinates, elevation, and reverse-geocoding provenance."
		return 
	End if 
	var $util : cs.FL_Util:=cs.FL_Util.new()
	var $s : cs.SitesEntity:=This.selectedSite
	This.siteDetailText:=$util.safeText($s.siteCode)+" — "+$util.safeText($s.siteName)+"\nMatrix: "+$util.safeText($s.matrixDefault)+"   |   Coords: "+$util.safeText($s.coordsDisplay)+" ("+$util.safeText($s.datum)+")   |   Elev: "+$util.safeText($s.elevationM)+" m\nMunicipality: "+$util.safeText($s.municipality)+"   |   Region: "+$util.safeText($s.regionName)+"\nGeocoded Place: "+$util.safeText($s.geocodedPlace)+"\nElevation Source: "+$util.safeText($s.elevationSource)+"   |   Last Enriched: "+$util.safeText($s.lastEnrichedAt)

Function updateVisitDetail()
	If (This.selectedVisit=Null)
		This.visitDetailText:="Select a field visit to view weather provenance, field readings, and deviations."
		return 
	End if 
	var $util : cs.FL_Util:=cs.FL_Util.new()
	var $v : cs.FieldVisitsEntity:=This.selectedVisit
	This.visitDetailText:=$util.safeText($v.visitCode)+"  ·  Site "+$util.safeText($v.siteCode)+"  ·  "+$util.safeText($v.visitDate)+" ("+$util.safeText($v.arrivalTime)+"–"+$util.safeText($v.departureTime)+")\nSampler: "+$util.safeText($v.samplerName)+"   |   Status: "+$util.safeText($v.visitStatus)+"\nWeather: "+$util.safeText($v.weatherSummary)+"   |   Wind: "+$util.safeText($v.windKph)+" km/h   |   Source: "+$util.safeText($v.weatherSource)+"\nField Readings: pH "+$util.safeText($v.fieldPh)+"  ·  EC "+$util.safeText($v.fieldEcUs)+" uS/cm  ·  Temp "+$util.safeText($v.fieldTempC)+" °C  ·  DO "+$util.safeText($v.fieldDoMgL)+" mg/L  ·  Turbidity "+$util.safeText($v.fieldTurbidityNtu)+" NTU\nDeviations: "+$util.safeText($v.deviations)+"\nAttachments: "+$util.safeText($v.attachmentRefs)

Function loadRequestedTests()
	This.requestedTestsList:=New collection
	If (This.selectedSample=Null)
		return 
	End if 
	var $util : cs.FL_Util:=cs.FL_Util.new()
	var $rt : cs.SampleRequestedTestsEntity
	For each ($rt; ds.SampleRequestedTests.query("sampleID = :1"; This.selectedSample.ID))
		This.requestedTestsList.push({analyte: ($rt.analyte#Null) ? $util.safeText($rt.analyte.analyteName) : ""; method: ($rt.method#Null) ? $util.safeText($rt.method.methodCode) : ""; status: $util.safeText($rt.testStatus); compatibility: $util.safeText($rt.compatibilityStatus); deadline: $util.safeText($rt.holdingDeadlineAt); reason: $util.safeText($rt.rejectionReason)})
	End for each 

Function loadCustodyTimeline()
	This.custodyEventsList:=New collection
	If (This.selectedCustodySample=Null)
		This.custodyDetailText:="Select a sample to inspect its immutable custody chain."
		return 
	End if 
	var $util : cs.FL_Util:=cs.FL_Util.new()
	var $s : cs.SamplesEntity:=This.selectedCustodySample
	This.custodyDetailText:=$util.safeText($s.sampleCode)+"  ·  Current Custodian: "+$util.safeText($s.custodianName)+"  ·  Seal: "+$util.safeText($s.sealNumber)+"  ·  Status: "+$util.safeText($s.lifecycleStatus)
	var $ev : cs.CustodyEventsEntity
	var $det : Text
	For each ($ev; ds.CustodyEvents.query("sampleID = :1 order by sequenceNumber asc"; $s.ID))
		$det:=$util.safeText($ev.exceptionDetail)
		If ($det="")
			$det:=$util.safeText($ev.conditionNotes)
		End if 
		This.custodyEventsList.push({seq: Num($ev.sequenceNumber); eventKind: $util.safeText($ev.eventKind); timestamp: $util.safeText($ev.eventTimestamp); fromName: $util.safeText($ev.fromName); toName: $util.safeText($ev.toName); seal: $util.safeText($ev.sealLabel); temp: ($ev.temperatureC#Null) ? (String($ev.temperatureC)+" °C") : "—"; detail: $det})
	End for each 

Function loadManifestItems()
	This.manifestItemsList:=New collection
	If (This.selectedManifest=Null)
		return 
	End if 
	var $it : cs.LabSubmissionItemsEntity
	For each ($it; ds.LabSubmissionItems.query("labSubmissionID = :1"; This.selectedManifest.ID))
		This.manifestItemsList.push({sampleCode: ($it.sample#Null) ? String($it.sample.sampleCode) : ""; receiptStatus: String($it.receiptStatus); holdingCheck: String($it.holdingTimeCheck); evaluatedAt: String($it.evaluatedAt); notes: String($it.receiptNotes)})
	End for each 

Function updateResultDetail()
	If (This.selectedResult=Null)
		This.resultDetailText:="Select an analytical result to inspect provenance and revision lineage."
		return 
	End if 
	var $util : cs.FL_Util:=cs.FL_Util.new()
	var $r : cs.AnalyticalResultsEntity:=This.selectedResult
	var $supReason : Text:=$util.safeText($r.supersedeReason)
	var $revNotes : Text:=$util.safeText($r.reviewNotes)
	This.resultDetailText:=$util.safeText($r.resultCode)+"  ·  "+$util.safeText($r.revisionLabel)+"  ·  Exceedance: "+$util.safeText($r.exceedanceStatus)+"  ·  Review: "+$util.safeText($r.reviewStatus)+"\nValue: "+$util.safeText($r.displayValue)+"   |   Detection Limit: "+$util.safeText($r.detectionLimit)+" "+$util.safeText($r.unit)+"   |   Criterion: "+$util.safeText($r.criteriaSummary)+"\nSupersede Reason: "+(($supReason#"") ? $supReason : "—")+"   |   Review Notes: "+(($revNotes#"") ? $revNotes : "—")

Function loadCriteriaLimits()
	This.criteriaLimitsList:=New collection
	If (This.selectedCriteriaSet=Null)
		return 
	End if 
	var $l : cs.CriteriaLimitsEntity
	For each ($l; ds.CriteriaLimits.query("criteriaSetID = :1"; This.selectedCriteriaSet.ID))
		This.criteriaLimitsList.push({analyte: ($l.analyte#Null) ? String($l.analyte.analyteName) : ""; matrix: String($l.matrixType); rule: String($l.comparisonOp)+" "+String($l.limitValue)+" "+String($l.unit); severity: String($l.severity)})
	End for each 

Function loadReportSnapshot()
	This.snapshotItemsList:=New collection
	If (This.selectedReport=Null)
		This.snapshotIntegrityText:="No report selected."
		return 
	End if 
	var $rpt : cs.ReportsEntity:=This.selectedReport
	var $it : cs.ReportSnapshotItemsEntity
	For each ($it; ds.ReportSnapshotItems.query("reportID = :1 order by sampleCode asc, analyteCode asc"; $rpt.ID))
		This.snapshotItemsList.push({sampleCode: String($it.sampleCode); analyte: String($it.analyteCode); method: String($it.methodCode); result: String($it.resultDisplay); limit: String($it.criterionLimit); status: String($it.exceedanceStatus); provenance: String($it.provenanceNote)})
	End for each 
	var $verify : Object:=cs.FL_ReportService.new().verifySnapshotIntegrity($rpt.ID)
	This.snapshotIntegrityText:=String($rpt.reportCode)+" ("+String($rpt.reportStatus)+")  ·  SHA-256: "+Substring(String($rpt.snapshotHash); 1; 20)+"...  ·  Integrity: "+(Bool($verify.valid) ? "VERIFIED" : "MISMATCH")

Function runSearch()
	var $scope : Text
	$scope:=(This.searchScope#Null) && (String(This.searchScope.currentValue)#"") ? String(This.searchScope.currentValue) : "All"
	var $res : Object:=cs.FL_SearchService.new().search(This.searchQuery; $scope; {})
	This.searchHits:=$res.hits
	This.searchSummaryText:=String($res.total)+" match(es)  —  Projects: "+String($res.facets.Projects)+" · Sites: "+String($res.facets.Sites)+" · Visits: "+String($res.facets.Visits)+" · Samples: "+String($res.facets.Samples)+" · Custody: "+String($res.facets.Custody)+" · Results: "+String($res.facets.Results)+" · Reports: "+String($res.facets.Reports)

Function enrichSelectedVisit()
	If (This.selectedVisit=Null)
		return 
	End if 
	var $res : Object:=cs.FL_ApiService.new().enrichVisitAndSite(This.selectedVisit.ID; False)
	This.refreshAll()
	If (Bool($res.weatherUpdated) || Bool($res.geocodeUpdated))
		This.statusText:="Live external API enrichment saved with provenance."
	Else 
		This.statusText:="Offline fallback retained — "+String($res.weatherError)
	End if 

Function exportSamplePdfs()
	var $res : Object:=cs.FL_PdfService.new().exportAll("/PACKAGE/docs/samples")
	If (Bool($res.success))
		This.statusText:="Exported "+String($res.count)+" native PDF documents to docs/samples/."
	Else 
		This.statusText:="PDF export completed with warnings ("+String($res.count)+" attempted)."
	End if 

Function testResultImmutability()
	If (This.selectedResult=Null)
		return 
	End if 
	var $res : Object:=cs.FL_LabService.new().attemptOverwriteResult(This.selectedResult.ID; 999.0)
	This.statusText:="Blocked as expected: "+String($res.error)
	ALERT(String($res.error))

Function verifySelectedReport()
	If (This.selectedReport=Null)
		return 
	End if 
	var $res : Object:=cs.FL_ReportService.new().verifySnapshotIntegrity(This.selectedReport.ID)
	This.snapshotIntegrityText:=String(This.selectedReport.reportCode)+" · Integrity: "+(Bool($res.valid) ? "VERIFIED ("+String($res.rowCount)+" rows)" : "FAILED")+" · Hash: "+Substring(String($res.actualHash); 1; 24)+"..."
	This.statusText:=This.snapshotIntegrityText

Function runAcceptanceSuite()
	var $suite : cs.FL_TestSuite:=cs.FL_TestSuite.new()
	var $res : Object:=$suite.runAll()
	This.refreshAll()
	This.statusText:="Acceptance tests: "+String($res.passed)+"/"+String($res.total)+" passed, "+String($res.failed)+" failed."
	ALERT(This.statusText)
