Class constructor

Function isMatrixCompatible($sampleMatrix : Text; $methodMatrix : Text) : Boolean
	If ($methodMatrix="") || ($methodMatrix="Any")
		return True
	End if 
	return ($sampleMatrix=$methodMatrix)

Function isContainerCompatible($sampleContainer : Text; $methodContainer : Text) : Boolean
	If ($methodContainer="") || ($methodContainer="Any")
		return True
	End if 
	return (Position($methodContainer; $sampleContainer)>0) || ($sampleContainer=$methodContainer)

Function isPreservationCompatible($samplePres : Text; $methodPres : Text) : Boolean
	If ($methodPres="") || ($methodPres="Any") || ($methodPres="None")
		return True
	End if 
	return (Position($methodPres; $samplePres)>0) || ($samplePres=$methodPres)

Function validateCompatibility($sample : cs.SamplesEntity; $method : cs.AnalyticalMethodsEntity; $asOfIso : Text) : Object
	var $util : cs.FL_Util
	var $deadlineIso : Text
	var $elapsedHrs : Real
	var $maxHrs : Real
	$util:=cs.FL_Util.new()
	If ($sample=Null) || ($method=Null)
		return {valid: False; code: "MissingRecord"; reason: "Sample or analytical method is missing."; deadlineIso: ""}
	End if 
	$maxHrs:=($method.holdingTimeHours#Null) ? Num($method.holdingTimeHours) : 0
	$deadlineIso:=($maxHrs>0) ? $util.addHoursIso(String($sample.collectionTimestamp); $maxHrs) : ""
	If (Not(This.isMatrixCompatible(String($sample.matrixType); String($method.matrixType))))
		return {valid: False; code: "MatrixMismatch"; reason: "Sample matrix ("+String($sample.matrixType)+") is incompatible with method "+String($method.methodCode)+" (requires "+String($method.matrixType)+")."; deadlineIso: $deadlineIso}
	End if 
	If (Not(This.isContainerCompatible(String($sample.containerType); String($method.requiredContainer))))
		return {valid: False; code: "ContainerMismatch"; reason: "Container ("+String($sample.containerType)+") is incompatible with method "+String($method.methodCode)+" (requires "+String($method.requiredContainer)+")."; deadlineIso: $deadlineIso}
	End if 
	If (Not(This.isPreservationCompatible(String($sample.preservation); String($method.requiredPreservation))))
		return {valid: False; code: "PreservationMismatch"; reason: "Preservation ("+String($sample.preservation)+") is incompatible with method "+String($method.methodCode)+" (requires "+String($method.requiredPreservation)+")."; deadlineIso: $deadlineIso}
	End if 
	If ($asOfIso#"") && ($maxHrs>0)
		$elapsedHrs:=$util.hoursBetween(String($sample.collectionTimestamp); $asOfIso)
		If ($elapsedHrs>$maxHrs)
			return {valid: False; code: "HoldingTimeExceeded"; reason: "Holding time exceeded ("+String(Round($elapsedHrs; 1))+" h elapsed > "+String($maxHrs)+" h limit for "+String($method.methodCode)+")."; deadlineIso: $deadlineIso; elapsedHours: $elapsedHrs; limitHours: $maxHrs}
		End if 
	End if 
	return {valid: True; code: "Valid"; reason: ""; deadlineIso: $deadlineIso}

Function registerSample($payload : Object) : Object
	// Atomic sample registration with tombstone SampleCodeRegistry enforcement
	// and initial CustodyEvents sequence #1.
	var $util : cs.FL_Util
	var $audit : cs.FL_AuditService
	var $code : Text
	var $project : cs.ProjectsEntity
	var $site : cs.SitesEntity
	var $sampler : cs.PeopleEntity
	var $sample : cs.SamplesEntity
	var $reg : cs.SampleCodeRegistryEntity
	var $ev : cs.CustodyEventsEntity
	var $st : Object
	var $ts : Text
	$util:=cs.FL_Util.new()
	$audit:=cs.FL_AuditService.new()
	$code:=($payload.sampleCode#Null) ? String($payload.sampleCode) : ""
	If ($code="")
		return $util.fail("Sample identifier is required."; "ERR_REQUIRED")
	End if 
	// Enforce unique and NEVER-RECYCLED sample code via SampleCodeRegistry AND Samples
	If (ds.SampleCodeRegistry.query("sampleCode = :1"; $code).length>0) || (ds.Samples.query("sampleCode = :1"; $code).length>0)
		return $util.fail("Sample identifier '"+$code+"' has already been used and cannot be recycled."; "ERR_DUPLICATE_SAMPLE_CODE")
	End if 
	$project:=ds.Projects.get(Num($payload.projectID))
	$site:=ds.Sites.get(Num($payload.siteID))
	$sampler:=ds.People.get(Num($payload.samplerID))
	If ($project=Null) || ($site=Null) || ($sampler=Null)
		return $util.fail("Valid project, site, and sampler are required to register a sample."; "ERR_REQUIRED_REF")
	End if 
	$ts:=($payload.collectionTimestamp#Null) && (String($payload.collectionTimestamp)#"") ? String($payload.collectionTimestamp) : $util.nowIso()
	ds.startTransaction()
	Try
		$reg:=ds.SampleCodeRegistry.new()
		$reg.sampleCode:=$code
		$reg.projectCode:=String($project.projectCode)
		$reg.registeredAt:=$util.nowIso()
		$reg.registryStatus:="Active"
		$reg.notes:="Registered in FieldLedger"
		$st:=$reg.save()
		If (Not($st.success))
			ds.cancelTransaction()
			return $util.fail("Failed to reserve sample code: "+String($st.statusText); "ERR_SAVE")
		End if 
		$sample:=ds.Samples.new()
		$sample.sampleCode:=$code
		$sample.projectID:=$project.ID
		$sample.siteID:=$site.ID
		If ($payload.fieldVisitID#Null) && (Num($payload.fieldVisitID)>0)
			$sample.fieldVisitID:=Num($payload.fieldVisitID)
		End if 
		If ($payload.planItemID#Null) && (Num($payload.planItemID)>0)
			$sample.planItemID:=Num($payload.planItemID)
		End if 
		$sample.samplerID:=$sampler.ID
		$sample.currentCustodianID:=$sampler.ID
		$sample.sampleKind:=($payload.sampleKind#Null) && (String($payload.sampleKind)#"") ? String($payload.sampleKind) : "Primary"
		$sample.matrixType:=($payload.matrixType#Null) && (String($payload.matrixType)#"") ? String($payload.matrixType) : String($site.matrixDefault)
		$sample.collectionDate:=($payload.collectionDate#Null) ? Date($payload.collectionDate) : Current date
		$sample.collectionTime:=($payload.collectionTime#Null) ? String($payload.collectionTime) : Substring($ts; 12; 5)
		$sample.collectionTimestamp:=$ts
		If ($payload.depthM#Null)
			$sample.depthM:=Num($payload.depthM)
		End if 
		$sample.containerType:=($payload.containerType#Null) ? String($payload.containerType) : ""
		$sample.containerCount:=($payload.containerCount#Null) && (Num($payload.containerCount)>0) ? Num($payload.containerCount) : 1
		$sample.sealNumber:=($payload.sealNumber#Null) ? String($payload.sealNumber) : ""
		$sample.preservation:=($payload.preservation#Null) ? String($payload.preservation) : "None"
		If ($payload.sampleTempC#Null)
			$sample.sampleTempC:=Num($payload.sampleTempC)
		End if 
		$sample.lifecycleStatus:="Registered"
		$sample.isLocked:=False
		$sample.notes:=($payload.notes#Null) ? String($payload.notes) : ""
		$st:=$sample.save()
		If (Not($st.success))
			ds.cancelTransaction()
			return $util.fail("Failed to save sample: "+String($st.statusText); "ERR_SAVE")
		End if 
		$ev:=ds.CustodyEvents.new()
		$ev.eventCode:="COC-"+$code+"-01"
		$ev.sampleID:=$sample.ID
		$ev.eventKind:="Registered"
		$ev.fromCustodianID:=$sampler.ID
		$ev.toCustodianID:=$sampler.ID
		$ev.recordedByID:=$sampler.ID
		$ev.eventTimestamp:=$ts
		$ev.sealNumber:=$sample.sealNumber
		$ev.sealIntact:=($sample.sealNumber#"")
		If ($sample.sampleTempC#Null)
			$ev.temperatureC:=$sample.sampleTempC
		End if 
		$ev.locationLabel:=String($site.siteCode)+" · "+String($site.siteName)
		$ev.conditionNotes:="Sample registered in field by "+String($sampler.fullName)
		$ev.exceptionFlag:=False
		$ev.sequenceNumber:=1
		$st:=$ev.save()
		If (Not($st.success))
			ds.cancelTransaction()
			return $util.fail("Failed to create initial custody event: "+String($st.statusText); "ERR_SAVE")
		End if 
		$audit.log("Samples"; $sample.ID; $code; "SampleRegistered"; $sampler.ID; "Info"; "Registered "+String($sample.sampleKind)+" "+String($sample.matrixType)+" sample at "+String($site.siteCode)+"."; ""; $code)
		ds.validateTransaction()
		return $util.ok({sampleID: $sample.ID; sampleCode: $code})
	Catch
		ds.cancelTransaction()
		return $util.fail("Transaction rolled back registering sample: "+((Last errors#Null) && (Last errors.length>0) ? String(Last errors.first().message) : "Unknown error"); "ERR_TXN")
	End try

Function voidSample($sampleID : Integer; $actorID : Integer; $reason : Text) : Object
	// Voids a sample without deleting its SampleCodeRegistry tombstone.
	var $util : cs.FL_Util
	var $audit : cs.FL_AuditService
	var $sample : cs.SamplesEntity
	var $reg : cs.SampleCodeRegistryEntity
	var $st : Object
	$util:=cs.FL_Util.new()
	$audit:=cs.FL_AuditService.new()
	$sample:=ds.Samples.get($sampleID)
	If ($sample=Null)
		return $util.fail("Sample not found."; "ERR_NOT_FOUND")
	End if 
	ds.startTransaction()
	Try
		$sample.lifecycleStatus:="Voided"
		$sample.notes:=String($sample.notes)+" | VOIDED: "+$reason
		$st:=$sample.save()
		If (Not($st.success))
			ds.cancelTransaction()
			return $util.fail("Failed to void sample."; "ERR_SAVE")
		End if 
		$reg:=ds.SampleCodeRegistry.query("sampleCode = :1"; String($sample.sampleCode)).first()
		If ($reg#Null)
			$reg.registryStatus:="Voided"
			$reg.notes:="Voided: "+$reason+" (identifier permanently retired)"
			$reg.save()
		End if 
		$audit.log("Samples"; $sample.ID; String($sample.sampleCode); "SampleVoided"; $actorID; "Warning"; "Sample voided; identifier remains retired. Reason: "+$reason; "Active"; "Voided")
		ds.validateTransaction()
		return $util.ok({sampleID: $sample.ID; sampleCode: String($sample.sampleCode)})
	Catch
		ds.cancelTransaction()
		return $util.fail("Transaction rolled back voiding sample."; "ERR_TXN")
	End try

Function addRequestedTest($sampleID : Integer; $analyteID : Integer; $methodID : Integer; $actorID : Integer; $asOfIso : Text) : Object
	var $util : cs.FL_Util
	var $audit : cs.FL_AuditService
	var $sample : cs.SamplesEntity
	var $analyte : cs.AnalytesEntity
	var $method : cs.AnalyticalMethodsEntity
	var $check : Object
	var $rt : cs.SampleRequestedTestsEntity
	var $st : Object
	$util:=cs.FL_Util.new()
	$audit:=cs.FL_AuditService.new()
	$sample:=ds.Samples.get($sampleID)
	$analyte:=ds.Analytes.get($analyteID)
	$method:=ds.AnalyticalMethods.get($methodID)
	If ($sample=Null) || ($analyte=Null) || ($method=Null)
		return $util.fail("Valid sample, analyte, and method are required."; "ERR_REQUIRED_REF")
	End if 
	$check:=This.validateCompatibility($sample; $method; $asOfIso)
	If (Not($check.valid))
		$audit.log("SampleRequestedTests"; $sample.ID; String($sample.sampleCode); "IncompatibleTestBlocked"; $actorID; "Warning"; String($check.reason); ""; String($check.code))
		return $util.fail(String($check.reason); String($check.code))
	End if 
	If (ds.SampleRequestedTests.query("sampleID = :1 and analyteID = :2 and methodID = :3 and testStatus # :4"; $sampleID; $analyteID; $methodID; "Cancelled").length>0)
		return $util.fail("This analyte/method is already requested for sample "+String($sample.sampleCode)+"."; "ERR_DUPLICATE_TEST")
	End if 
	$rt:=ds.SampleRequestedTests.new()
	$rt.sampleID:=$sample.ID
	$rt.analyteID:=$analyte.ID
	$rt.methodID:=$method.ID
	$rt.testStatus:="Requested"
	$rt.compatibilityStatus:="Valid"
	$rt.holdingDeadlineAt:=String($check.deadlineIso)
	$st:=$rt.save()
	If (Not($st.success))
		return $util.fail("Failed to save requested test: "+String($st.statusText); "ERR_SAVE")
	End if 
	return $util.ok({requestedTestID: $rt.ID; holdingDeadlineAt: String($rt.holdingDeadlineAt)})
