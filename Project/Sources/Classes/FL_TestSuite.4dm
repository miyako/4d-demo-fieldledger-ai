Class constructor

property results : Collection
property passed : Integer
property failed : Integer

Function runAll() : Object
	// Comprehensive deterministic acceptance tests covering every BRIEF.md rule.
	// Uses isolated temporary test records tagged "TEST-*" and cleans them up at the end
	// (except permanent SampleCodeRegistry check verified within its own namespace).
	This.results:=New collection
	This.passed:=0
	This.failed:=0
	var $seed : cs.FL_SeedService:=cs.FL_SeedService.new()
	$seed.seedAll()
	This.testSampleDataIntegrity()
	This.testUniqueNonRecycledSampleId()
	This.testCustodySequenceAndAuth()
	This.testMatrixContainerPreservationValidation()
	This.testHoldingTimeBoundaries()
	This.testResultImmutabilityAndRevisionHistory()
	This.testCriteriaVersioningDoesNotRewriteIssuedReport()
	This.testReportSnapshotHashVerification()
	This.testIncompleteReviewBlocksReportIssue()
	This.testExternalApiResponseParsing()
	This.testGlobalSearchAgainstPersistedData()
	This.testPreferencesPersistence()
	This.cleanupTestRecords()
	return {success: (This.failed=0); passed: This.passed; failed: This.failed; total: (This.passed+This.failed); tests: This.results; runAt: cs.FL_Util.new().nowIso()}

Function record($name : Text; $ok : Boolean; $detail : Text)
	If ($ok)
		This.passed:=This.passed+1
	Else 
		This.failed:=This.failed+1
	End if 
	This.results.push({name: $name; passed: $ok; detail: $detail})

Function testSampleDataIntegrity()
	var $gw : cs.ProjectsEntity:=ds.Projects.query("projectCode = :1"; "CBK-GW-2026").first()
	This.record("Seed: GW project exists"; $gw#Null; "CBK-GW-2026")
	If ($gw=Null)
		return 
	End if 
	var $gwSamples : cs.SamplesSelection:=ds.Samples.query("projectID = :1"; $gw.ID)
	var $prim : Integer:=$gwSamples.query("sampleKind = :1"; "Primary").length
	var $blank : Integer:=$gwSamples.query("sampleKind = :1"; "Field Blank").length
	This.record("Seed: 6 primary samples + 1 field blank"; ($prim=6) && ($blank=1); "primary="+String($prim)+", blank="+String($blank))
	var $s2 : cs.SamplesEntity:=ds.Samples.query("sampleCode = :1"; "CBK-26-GW-002").first()
	var $rejVoc : Integer:=($s2#Null) ? ds.SampleRequestedTests.query("sampleID = :1 and testStatus = :2 and compatibilityStatus = :3"; $s2.ID; "Rejected"; "HoldingTimeExceeded").length : 0
	This.record("Seed: 1 sample rejected for holding-time exceeded"; $rejVoc=1; "CBK-26-GW-002 rejectedTests="+String($rejVoc))
	var $excCount : Integer:=ds.AnalyticalResults.query("sample.projectID = :1 and isCurrent = true and exceedanceStatus = :2"; $gw.ID; "Exceedance").length
	This.record("Seed: GW round contains exceedance"; $excCount>=1; "exceedances="+String($excCount))
	var $rpt : cs.ReportsEntity:=ds.Reports.query("reportCode = :1"; "RPT-CBK-GW-2026-01").first()
	This.record("Seed: Signed issued report snapshot exists"; ($rpt#Null) && (String($rpt.reportStatus)="Issued") && ($rpt.snapshotRowCount>=9); "rows="+String(($rpt#Null) ? $rpt.snapshotRowCount : 0))

Function testUniqueNonRecycledSampleId()
	var $svc : cs.FL_SampleService:=cs.FL_SampleService.new()
	var $gw : cs.ProjectsEntity:=ds.Projects.query("projectCode = :1"; "CBK-GW-2026").first()
	var $site : cs.SitesEntity:=ds.Sites.query("siteCode = :1"; "MW-01").first()
	var $tech : cs.PeopleEntity:=ds.People.query("personCode = :1"; "P-TECH").first()
	// Duplicate existing ID must fail
	var $dup : Object:=$svc.registerSample({sampleCode: "CBK-26-GW-001"; projectID: $gw.ID; siteID: $site.ID; samplerID: $tech.ID; matrixType: "Groundwater"; containerType: "HDPE 250mL"; preservation: "HNO3 pH<2"})
	This.record("SampleID: Duplicate code rejected"; Not(Bool($dup.success)) && (String($dup.code)="ERR_DUPLICATE_SAMPLE_CODE"); String($dup.error))
	// Register -> void -> attempt recycle must fail (tombstone enforcement)
	var $code : Text:="TEST-RECYCLE-"+Substring(Generate UUID; 1; 8)
	var $r1 : Object:=$svc.registerSample({sampleCode: $code; projectID: $gw.ID; siteID: $site.ID; samplerID: $tech.ID; matrixType: "Groundwater"; containerType: "HDPE 250mL"; preservation: "HNO3 pH<2"; collectionTimestamp: "2026-09-20T09:00:00Z"})
	If (Bool($r1.success))
		$svc.voidSample(Num($r1.sampleID); $tech.ID; "Broken bottle in field")
		var $r2 : Object:=$svc.registerSample({sampleCode: $code; projectID: $gw.ID; siteID: $site.ID; samplerID: $tech.ID; matrixType: "Groundwater"; containerType: "HDPE 250mL"; preservation: "HNO3 pH<2"})
		This.record("SampleID: Voided code cannot be recycled"; Not(Bool($r2.success)) && (String($r2.code)="ERR_DUPLICATE_SAMPLE_CODE"); $code+" rejected on reuse")
	Else 
		This.record("SampleID: Voided code cannot be recycled"; False; "Initial test registration failed: "+String($r1.error))
	End if 

Function testCustodySequenceAndAuth()
	var $sampleSvc : cs.FL_SampleService:=cs.FL_SampleService.new()
	var $custSvc : cs.FL_CustodyService:=cs.FL_CustodyService.new()
	var $gw : cs.ProjectsEntity:=ds.Projects.query("projectCode = :1"; "CBK-GW-2026").first()
	var $site : cs.SitesEntity:=ds.Sites.query("siteCode = :1"; "MW-01").first()
	var $tech : cs.PeopleEntity:=ds.People.query("personCode = :1"; "P-TECH").first()
	var $cust : cs.PeopleEntity:=ds.People.query("personCode = :1"; "P-CUST").first()
	var $lab : cs.PeopleEntity:=ds.People.query("personCode = :1"; "P-LAB").first()
	var $code : Text:="TEST-COC-"+Substring(Generate UUID; 1; 8)
	var $reg : Object:=$sampleSvc.registerSample({sampleCode: $code; projectID: $gw.ID; siteID: $site.ID; samplerID: $tech.ID; matrixType: "Groundwater"; containerType: "HDPE 250mL"; preservation: "HNO3 pH<2"; collectionTimestamp: "2026-09-20T08:00:00Z"})
	var $sid : Integer:=Num($reg.sampleID)
	// Unauthorized transfer (lab coordinator is NOT current custodian)
	var $badAuth : Object:=$custSvc.transferCustody({sampleID: $sid; fromCustodianID: $lab.ID; toCustodianID: $cust.ID; eventTimestamp: "2026-09-20T10:00:00Z"})
	This.record("Custody: Non-custodian transfer blocked"; Not(Bool($badAuth.success)) && (String($badAuth.code)="ERR_NOT_CURRENT_CUSTODIAN"); String($badAuth.code))
	// Missing recipient blocked
	var $badRecip : Object:=$custSvc.transferCustody({sampleID: $sid; fromCustodianID: $tech.ID; toCustodianID: 0; eventTimestamp: "2026-09-20T10:00:00Z"})
	This.record("Custody: Missing recipient blocked"; Not(Bool($badRecip.success)) && (String($badRecip.code)="ERR_TO_REQUIRED"); String($badRecip.code))
	// Timestamp earlier than previous event rolled back
	var $badTs : Object:=$custSvc.transferCustody({sampleID: $sid; fromCustodianID: $tech.ID; toCustodianID: $cust.ID; eventTimestamp: "2026-09-20T07:00:00Z"})
	This.record("Custody: Backward timestamp rolled back"; Not(Bool($badTs.success)) && (String($badTs.code)="ERR_TIMESTAMP_ORDER"); String($badTs.code))
	// Valid transfer advances custodian & sequence
	var $good : Object:=$custSvc.transferCustody({sampleID: $sid; fromCustodianID: $tech.ID; toCustodianID: $cust.ID; eventTimestamp: "2026-09-20T10:00:00Z"; sealIntact: True; temperatureC: 3.5; locationLabel: "Depot"})
	var $sAfter : cs.SamplesEntity:=ds.Samples.get($sid)
	This.record("Custody: Valid transfer updates custodian & seq #2"; Bool($good.success) && (Num($good.sequenceNumber)=2) && (Num($sAfter.currentCustodianID)=$cust.ID); "seq="+String($good.sequenceNumber))
	// Old custodian can no longer transfer after handing off
	var $stale : Object:=$custSvc.transferCustody({sampleID: $sid; fromCustodianID: $tech.ID; toCustodianID: $lab.ID; eventTimestamp: "2026-09-20T12:00:00Z"})
	This.record("Custody: Former custodian blocked after handoff"; Not(Bool($stale.success)) && (String($stale.code)="ERR_NOT_CURRENT_CUSTODIAN"); String($stale.code))

Function testMatrixContainerPreservationValidation()
	var $sampleSvc : cs.FL_SampleService:=cs.FL_SampleService.new()
	var $gw : cs.ProjectsEntity:=ds.Projects.query("projectCode = :1"; "CBK-GW-2026").first()
	var $site : cs.SitesEntity:=ds.Sites.query("siteCode = :1"; "MW-01").first()
	var $tech : cs.PeopleEntity:=ds.People.query("personCode = :1"; "P-TECH").first()
	var $aTph : cs.AnalytesEntity:=ds.Analytes.query("analyteCode = :1"; "TPH").first()
	var $aBenz : cs.AnalytesEntity:=ds.Analytes.query("analyteCode = :1"; "BENZ").first()
	var $mSoil : cs.AnalyticalMethodsEntity:=ds.AnalyticalMethods.query("methodCode = :1"; "EPA-8015D").first()
	var $mVoc : cs.AnalyticalMethodsEntity:=ds.AnalyticalMethods.query("methodCode = :1"; "EPA-8260D").first()
	var $code : Text:="TEST-MAT-"+Substring(Generate UUID; 1; 8)
	var $reg : Object:=$sampleSvc.registerSample({sampleCode: $code; projectID: $gw.ID; siteID: $site.ID; samplerID: $tech.ID; matrixType: "Groundwater"; containerType: "HDPE 250mL"; preservation: "HNO3 pH<2"; collectionTimestamp: "2026-09-20T08:00:00Z"})
	var $sid : Integer:=Num($reg.sampleID)
	// Matrix mismatch: Groundwater sample vs Soil TPH method
	var $badMat : Object:=$sampleSvc.addRequestedTest($sid; $aTph.ID; $mSoil.ID; $tech.ID; "2026-09-20T09:00:00Z")
	This.record("Validation: Matrix mismatch rejected"; Not(Bool($badMat.success)) && (String($badMat.code)="MatrixMismatch"); String($badMat.code))
	// Container mismatch: HDPE 250mL vs VOC Amber Glass 40mL VOA
	var $badCont : Object:=$sampleSvc.addRequestedTest($sid; $aBenz.ID; $mVoc.ID; $tech.ID; "2026-09-20T09:00:00Z")
	This.record("Validation: Container mismatch rejected"; Not(Bool($badCont.success)) && (String($badCont.code)="ContainerMismatch"); String($badCont.code))
	// Preservation mismatch: right container, wrong preservative
	var $code2 : Text:="TEST-PRES-"+Substring(Generate UUID; 1; 8)
	var $reg2 : Object:=$sampleSvc.registerSample({sampleCode: $code2; projectID: $gw.ID; siteID: $site.ID; samplerID: $tech.ID; matrixType: "Groundwater"; containerType: "Amber Glass 40mL VOA"; preservation: "Unpreserved"; collectionTimestamp: "2026-09-20T08:00:00Z"})
	var $badPres : Object:=$sampleSvc.addRequestedTest(Num($reg2.sampleID); $aBenz.ID; $mVoc.ID; $tech.ID; "2026-09-20T09:00:00Z")
	This.record("Validation: Preservation mismatch rejected"; Not(Bool($badPres.success)) && (String($badPres.code)="PreservationMismatch"); String($badPres.code))

Function testHoldingTimeBoundaries()
	var $sampleSvc : cs.FL_SampleService:=cs.FL_SampleService.new()
	var $util : cs.FL_Util:=cs.FL_Util.new()
	var $gw : cs.ProjectsEntity:=ds.Projects.query("projectCode = :1"; "CBK-GW-2026").first()
	var $site : cs.SitesEntity:=ds.Sites.query("siteCode = :1"; "MW-01").first()
	var $tech : cs.PeopleEntity:=ds.People.query("personCode = :1"; "P-TECH").first()
	var $mVoc : cs.AnalyticalMethodsEntity:=ds.AnalyticalMethods.query("methodCode = :1"; "EPA-8260D").first()
	var $code : Text:="TEST-HT-"+Substring(Generate UUID; 1; 8)
	var $reg : Object:=$sampleSvc.registerSample({sampleCode: $code; projectID: $gw.ID; siteID: $site.ID; samplerID: $tech.ID; matrixType: "Groundwater"; containerType: "Amber Glass 40mL VOA"; preservation: "HCl + Zero Headspace 4C"; collectionTimestamp: "2026-09-20T08:00:00Z"})
	var $s : cs.SamplesEntity:=ds.Samples.get(Num($reg.sampleID))
	// Exact boundary 14.0h -> valid
	var $atExact : Object:=$sampleSvc.validateCompatibility($s; $mVoc; "2026-09-20T22:00:00Z")
	// 14.02h (1 minute over) -> exceeded
	var $over : Object:=$sampleSvc.validateCompatibility($s; $mVoc; "2026-09-20T22:01:00Z")
	var $hrs : Real:=$util.hoursBetween("2026-09-20T08:00:00Z"; "2026-09-20T22:01:00Z")
	This.record("HoldingTime: Exact 14.0h boundary valid"; Bool($atExact.valid); "elapsed=14.0h")
	This.record("HoldingTime: 14h01m exceeds limit & rejected"; Not(Bool($over.valid)) && (String($over.code)="HoldingTimeExceeded"); "elapsed="+String(Round($hrs; 3))+"h")

Function testResultImmutabilityAndRevisionHistory()
	var $labSvc : cs.FL_LabService:=cs.FL_LabService.new()
	var $orig : cs.AnalyticalResultsEntity:=ds.AnalyticalResults.query("resultCode = :1"; "RES-GW003-NO3-1").first()
	var $rev2 : cs.AnalyticalResultsEntity:=ds.AnalyticalResults.query("resultCode = :1"; "RES-GW003-NO3-2").first()
	This.record("Results: Original row preserved intact on supersede"; ($orig#Null) && ($rev2#Null) && (Num($orig.measuredValue)=8.4) && (Num($rev2.measuredValue)=9.2) && Not(Bool($orig.isCurrent)) && Bool($rev2.isCurrent) && (Num($rev2.supersedesResultID)=$orig.ID); "orig=8.4, rev2=9.2")
	var $blockOverwrite : Object:=$labSvc.attemptOverwriteResult($orig.ID; 99.9)
	This.record("Results: Direct overwrite refused"; Not(Bool($blockOverwrite.success)) && (String($blockOverwrite.code)="ERR_RESULT_IMMUTABLE"); String($blockOverwrite.code))
	var $noReason : Object:=$labSvc.supersedeResult($rev2.ID; "RES-TEST-NOREASON"; 9.5; "="; 0.05; ""; 1; "2026-09-20T10:00:00Z")
	This.record("Results: Supersede without reason rejected"; Not(Bool($noReason.success)) && (String($noReason.code)="ERR_REASON_REQUIRED"); String($noReason.code))

Function testCriteriaVersioningDoesNotRewriteIssuedReport()
	var $critSvc : cs.FL_CriteriaService:=cs.FL_CriteriaService.new()
	var $rpt : cs.ReportsEntity:=ds.Reports.query("reportCode = :1"; "RPT-CBK-GW-2026-01").first()
	var $oldCrit : cs.CriteriaSetsEntity:=ds.CriteriaSets.query("criteriaCode = :1"; "DWSNZ-GW-V1").first()
	var $aPb : cs.AnalytesEntity:=ds.Analytes.query("analyteCode = :1"; "PB").first()
	var $snapBefore : cs.ReportSnapshotItemsEntity:=ds.ReportSnapshotItems.query("reportID = :1 and analyteCode = :2 and sampleCode = :3"; $rpt.ID; "PB"; "CBK-26-GW-004").first()
	var $beforeLimit : Text:=String($snapBefore.criterionLimit)
	var $beforeExc : Text:=String($snapBefore.exceedanceStatus)
	// Revise criteria so Lead limit rises from 0.01 to 0.05 (in a test revision)
	var $newCode : Text:="TEST-CRIT-V2-"+Substring(Generate UUID; 1; 8)
	var $rev : Object:=$critSvc.reviseCriteriaSet($oldCrit.ID; $newCode; "Test Revised Criteria v2"; !2026-10-01!; New collection({analyteID: $aPb.ID; limitValue: 0.05}); 1)
	// Re-read issued snapshot row — MUST be untouched!
	var $snapAfter : cs.ReportSnapshotItemsEntity:=ds.ReportSnapshotItems.query("reportID = :1 and analyteCode = :2 and sampleCode = :3"; $rpt.ID; "PB"; "CBK-26-GW-004").first()
	This.record("Criteria: Revision does not rewrite issued report"; Bool($rev.success) && (String($snapAfter.criterionLimit)=$beforeLimit) && (String($snapAfter.exceedanceStatus)=$beforeExc) && (Num($snapAfter.criterionVersion)=1); "issued limit stayed "+$beforeLimit+" ("+$beforeExc+")")
	// Restore original active criteria status after test
	If (Bool($rev.success))
		var $newSet : cs.CriteriaSetsEntity:=ds.CriteriaSets.get(Num($rev.criteriaSetID))
		If ($newSet#Null)
			$newSet.drop()
		End if 
		$oldCrit.criteriaStatus:="Active"
		$oldCrit.supersededDate:=!00-00-00!
		$oldCrit.save()
	End if 

Function testReportSnapshotHashVerification()
	var $rptSvc : cs.FL_ReportService:=cs.FL_ReportService.new()
	var $rpt : cs.ReportsEntity:=ds.Reports.query("reportCode = :1"; "RPT-CBK-GW-2026-01").first()
	var $verify : Object:=$rptSvc.verifySnapshotIntegrity($rpt.ID)
	This.record("Report: Issued snapshot SHA-256 hash verifies"; Bool($verify.success) && Bool($verify.valid) && (Num($verify.rowCount)>=9); "rows="+String($verify.rowCount)+" hash="+Substring(String($verify.actualHash); 1; 12)+"...")

Function testIncompleteReviewBlocksReportIssue()
	var $rptSvc : cs.FL_ReportService:=cs.FL_ReportService.new()
	var $prIN : cs.ProjectsEntity:=ds.Projects.query("projectCode = :1"; "CBK-IN-2026").first()
	var $crIN : cs.CriteriaSetsEntity:=ds.CriteriaSets.query("criteriaCode = :1"; "ANZG-SW-V1").first()
	var $pSci : cs.PeopleEntity:=ds.People.query("personCode = :1"; "P-SCI").first()
	var $code : Text:="TEST-RPT-INCOMP-"+Substring(Generate UUID; 1; 8)
	var $draft : Object:=$rptSvc.createDraft($prIN.ID; $crIN.ID; $code; "Incomplete Test Report"; $pSci.ID; "Draft test")
	// Issuing Draft directly must fail
	var $issueDraft : Object:=$rptSvc.issueReport(Num($draft.reportID); $pSci.ID; "Attempted early sign")
	This.record("Report: Cannot issue unapproved Draft"; Not(Bool($issueDraft.success)) && (String($issueDraft.code)="ERR_NOT_APPROVED"); String($issueDraft.code))
	// Approving while Pending result exists (RES-IN001-ZN-1 is Pending!) must fail
	var $appPending : Object:=$rptSvc.completeReviewAndApprove(Num($draft.reportID); $pSci.ID; $pSci.ID; True)
	This.record("Report: Pending result review blocks approval"; Not(Bool($appPending.success)) && (String($appPending.code)="ERR_PENDING_RESULTS"); String($appPending.error))
	// Clean up draft test report
	var $dr : cs.ReportsEntity:=ds.Reports.get(Num($draft.reportID))
	If ($dr#Null)
		$dr.drop()
	End if 

Function testExternalApiResponseParsing()
	var $api : cs.FL_ApiService:=cs.FL_ApiService.new()
	var $wxJson : Text:="{\"elevation\":21.0,\"timezone\":\"Pacific/Auckland\",\"current\":{\"temperature_2m\":15.4,\"precipitation\":0.2,\"weather_code\":2,\"wind_speed_10m\":12.8}}"
	var $wx : Object:=$api.parseOpenMeteoWeather($wxJson)
	This.record("API Parse: Open-Meteo weather payload"; Bool($wx.success) && (Num($wx.temperatureC)=15.4) && (String($wx.condition)="Partly cloudy") && (Num($wx.elevationM)=21); String($wx.condition)+" "+String($wx.temperatureC)+"C")
	var $badWx : Object:=$api.parseOpenMeteoWeather("{not-json")
	This.record("API Parse: Malformed JSON handled cleanly"; Not(Bool($badWx.success)) && (String($badWx.code)="ERR_PARSE"); String($badWx.code))
	var $geoJson : Text:="{\"display_name\":\"Alder Creek, Christchurch, Canterbury, New Zealand\",\"address\":{\"city\":\"Christchurch\",\"state\":\"Canterbury\",\"country\":\"New Zealand\"}}"
	var $geo : Object:=$api.parseNominatimPlace($geoJson)
	This.record("API Parse: Nominatim reverse-geocode payload"; Bool($geo.success) && (String($geo.municipality)="Christchurch") && (String($geo.regionName)="Canterbury"); String($geo.municipality))

Function testGlobalSearchAgainstPersistedData()
	var $search : cs.FL_SearchService:=cs.FL_SearchService.new()
	var $res : Object:=$search.search("CBK-26-GW-004"; "All"; {})
	This.record("Search: Global ORDA query finds sample & results"; (Num($res.total)>=2) && (Num($res.facets.Samples)>=1) && (Num($res.facets.Results)>=1); "total="+String($res.total))

Function testPreferencesPersistence()
	var $prefsSvc : cs.FL_PrefsService:=cs.FL_PrefsService.new()
	var $orig : Object:=$prefsSvc.load()
	var $test : Object:=JSON Parse(JSON Stringify($orig))
	$test.themeName:="Limestone Field"
	$test.appearance:="dark"
	$prefsSvc.save($test)
	var $reloaded : Object:=$prefsSvc.load()
	This.record("Prefs: Save & reload outside business data"; (String($reloaded.themeName)="Limestone Field") && (String($reloaded.appearance)="dark"); String($reloaded.themeName)+" / "+String($reloaded.appearance))
	$prefsSvc.save($orig)

Function cleanupTestRecords()
	// Remove temporary TEST-* samples/events/tests while keeping permanent demo records intact.
	// Note: SampleCodeRegistry tombstones for TEST-* remain per non-recycle policy.
	var $ts : cs.SamplesSelection:=ds.Samples.query("sampleCode = :1"; "TEST-@")
	var $s : cs.SamplesEntity
	var $ev : cs.CustodyEventsEntity
	For each ($s; $ts)
		For each ($ev; ds.CustodyEvents.query("sampleID = :1"; $s.ID))
			$ev.drop()
		End for each 
		$s.drop()
	End for each 
	var $al : cs.AuditLogsEntity
	For each ($al; ds.AuditLogs.query("entityCode = :1"; "TEST-@"))
		$al.drop()
	End for each 
