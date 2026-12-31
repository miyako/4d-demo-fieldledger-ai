Class constructor

Function createManifest($payload : Object; $sampleIDs : Collection) : Object
	// Validates ALL requested tests for compatibility and holding time BEFORE committing manifest.
	var $util : cs.FL_Util
	var $sampleSvc : cs.FL_SampleService
	var $audit : cs.FL_AuditService
	var $code : Text
	var $submittedAt : Text
	var $sid : Integer
	var $sample : cs.SamplesEntity
	var $rt : cs.SampleRequestedTestsEntity
	var $check : Object
	var $manifest : cs.LabSubmissionsEntity
	var $item : cs.LabSubmissionItemsEntity
	var $st : Object
	$util:=cs.FL_Util.new()
	$sampleSvc:=cs.FL_SampleService.new()
	$audit:=cs.FL_AuditService.new()
	$code:=($payload.manifestCode#Null) ? String($payload.manifestCode) : ""
	If ($code="")
		return $util.fail("Manifest code is required."; "ERR_REQUIRED")
	End if 
	If (ds.LabSubmissions.query("manifestCode = :1"; $code).length>0)
		return $util.fail("Manifest code already exists: "+$code; "ERR_DUPLICATE_CODE")
	End if 
	If ($sampleIDs=Null) || ($sampleIDs.length=0)
		return $util.fail("At least one sample is required for a lab submission."; "ERR_EMPTY_MANIFEST")
	End if 
	$submittedAt:=($payload.submittedAt#Null) && (String($payload.submittedAt)#"") ? String($payload.submittedAt) : $util.nowIso()
	// Pre-validate compatibility & holding time for every sample before starting transaction
	For each ($sid; $sampleIDs)
		$sample:=ds.Samples.get(Num($sid))
		If ($sample=Null)
			return $util.fail("Sample ID "+String($sid)+" not found."; "ERR_NOT_FOUND")
		End if 
		For each ($rt; $sample.requestedTests)
			If (String($rt.testStatus)#"Cancelled") && (String($rt.testStatus)#"Rejected")
				$check:=$sampleSvc.validateCompatibility($sample; $rt.method; $submittedAt)
				If (Not($check.valid))
					return $util.fail("Cannot submit "+String($sample.sampleCode)+": "+String($check.reason); String($check.code))
				End if 
			End if 
		End for each 
	End for each 
	ds.startTransaction()
	Try
		$manifest:=ds.LabSubmissions.new()
		$manifest.manifestCode:=$code
		$manifest.projectID:=Num($payload.projectID)
		$manifest.labName:=($payload.labName#Null) ? String($payload.labName) : "Clearbrook Partner Analytics"
		$manifest.labCoordinatorID:=Num($payload.labCoordinatorID)
		$manifest.submittedByID:=Num($payload.submittedByID)
		$manifest.submittedAt:=$submittedAt
		$manifest.sealIntactOnReceipt:=True
		$manifest.manifestStatus:="Submitted"
		$manifest.notes:=($payload.notes#Null) ? String($payload.notes) : ""
		$st:=$manifest.save()
		If (Not($st.success))
			ds.cancelTransaction()
			return $util.fail("Failed to create manifest: "+String($st.statusText); "ERR_SAVE")
		End if 
		For each ($sid; $sampleIDs)
			$sample:=ds.Samples.get(Num($sid))
			$item:=ds.LabSubmissionItems.new()
			$item.labSubmissionID:=$manifest.ID
			$item.sampleID:=$sample.ID
			$item.receiptStatus:="Pending"
			$item.holdingTimeCheck:="Pending"
			$st:=$item.save()
			If (Not($st.success))
				ds.cancelTransaction()
				return $util.fail("Failed to attach sample to manifest."; "ERR_SAVE")
			End if 
			For each ($rt; $sample.requestedTests)
				If (String($rt.testStatus)="Requested")
					$rt.testStatus:="Submitted"
					$rt.save()
				End if 
			End for each 
		End for each 
		$audit.log("LabSubmissions"; $manifest.ID; $code; "ManifestSubmitted"; Num($payload.submittedByID); "Info"; "Submitted "+String($sampleIDs.length)+" sample(s) to "+String($manifest.labName)+"."; ""; "Submitted")
		ds.validateTransaction()
		return $util.ok({manifestID: $manifest.ID; manifestCode: $code})
	Catch
		ds.cancelTransaction()
		return $util.fail("Transaction rolled back creating manifest: "+((Last errors#Null) && (Last errors.length>0) ? String(Last errors.first().message) : "Unknown error"); "ERR_TXN")
	End try

Function receiveManifest($manifestID : Integer; $receivedAtIso : Text; $receivedCondition : Text; $coolerTempC : Real; $sealIntact : Boolean; $coordinatorID : Integer) : Object
	// Evaluates holding-time boundaries for EVERY sample & requested test on receipt.
	// Rejects out-of-holding-time tests automatically and records immutable LabRejection custody events.
	var $util : cs.FL_Util
	var $sampleSvc : cs.FL_SampleService
	var $custodySvc : cs.FL_CustodyService
	var $audit : cs.FL_AuditService
	var $manifest : cs.LabSubmissionsEntity
	var $item : cs.LabSubmissionItemsEntity
	var $sample : cs.SamplesEntity
	var $rt : cs.SampleRequestedTestsEntity
	var $check : Object
	var $rejectedTotal : Integer
	var $acceptedTotal : Integer
	var $sampleRejected : Integer
	var $sampleAccepted : Integer
	var $st : Object
	$util:=cs.FL_Util.new()
	$sampleSvc:=cs.FL_SampleService.new()
	$custodySvc:=cs.FL_CustodyService.new()
	$audit:=cs.FL_AuditService.new()
	$manifest:=ds.LabSubmissions.get($manifestID)
	If ($manifest=Null)
		return $util.fail("Lab submission manifest not found."; "ERR_NOT_FOUND")
	End if 
	$rejectedTotal:=0
	$acceptedTotal:=0
	ds.startTransaction()
	Try
		$manifest.receivedAt:=$receivedAtIso
		$manifest.receivedCondition:=$receivedCondition
		$manifest.coolerTempC:=$coolerTempC
		$manifest.sealIntactOnReceipt:=$sealIntact
		For each ($item; $manifest.items)
			$sample:=$item.sample
			$sampleRejected:=0
			$sampleAccepted:=0
			For each ($rt; $sample.requestedTests)
				If (String($rt.testStatus)="Submitted") || (String($rt.testStatus)="Requested")
					$check:=$sampleSvc.validateCompatibility($sample; $rt.method; $receivedAtIso)
					If (Not($check.valid))
						$rt.testStatus:="Rejected"
						$rt.compatibilityStatus:=String($check.code)
						$rt.rejectionReason:=String($check.reason)
						$rt.save()
						$sampleRejected:=$sampleRejected+1
						$rejectedTotal:=$rejectedTotal+1
						$custodySvc.recordEvent($sample.ID; "LabRejection"; String($sample.sealNumber); $sealIntact; $coolerTempC; String($manifest.labName); "Test "+String($rt.method.methodCode)+" rejected on receipt: "+String($check.reason); $coordinatorID; $receivedAtIso)
					Else 
						$rt.testStatus:="Accepted"
						$rt.compatibilityStatus:="Valid"
						$rt.save()
						$sampleAccepted:=$sampleAccepted+1
						$acceptedTotal:=$acceptedTotal+1
					End if 
				End if 
			End for each 
			$item.evaluatedAt:=$receivedAtIso
			If ($sampleRejected>0) && ($sampleAccepted>0)
				$item.receiptStatus:="Partially Rejected"
				$item.holdingTimeCheck:="Exceeded"
				$item.receiptNotes:=String($sampleRejected)+" test(s) rejected; "+String($sampleAccepted)+" accepted."
				$sample.lifecycleStatus:="Partially Rejected"
			Else 
				If ($sampleRejected>0)
					$item.receiptStatus:="Rejected"
					$item.holdingTimeCheck:="Exceeded"
					$item.receiptNotes:="All requested tests rejected."
					$sample.lifecycleStatus:="Partially Rejected"
				Else 
					$item.receiptStatus:="Accepted"
					$item.holdingTimeCheck:="WithinLimit"
					$item.receiptNotes:="All requested tests accepted within holding time."
					$sample.lifecycleStatus:="At Lab"
				End if 
			End if 
			$item.save()
			$sample.save()
		End for each 
		$manifest.manifestStatus:=($rejectedTotal>0) ? "Partially Rejected" : "Received"
		$st:=$manifest.save()
		If (Not($st.success))
			ds.cancelTransaction()
			return $util.fail("Failed to save manifest receipt."; "ERR_SAVE")
		End if 
		$audit.log("LabSubmissions"; $manifest.ID; String($manifest.manifestCode); "ManifestReceived"; $coordinatorID; ($rejectedTotal>0) ? "Warning" : "Info"; "Accepted "+String($acceptedTotal)+" test(s), rejected "+String($rejectedTotal)+" test(s). Cooler "+String($coolerTempC)+" C."; "Submitted"; String($manifest.manifestStatus))
		ds.validateTransaction()
		return $util.ok({manifestID: $manifest.ID; status: String($manifest.manifestStatus); acceptedTests: $acceptedTotal; rejectedTests: $rejectedTotal})
	Catch
		ds.cancelTransaction()
		return $util.fail("Transaction rolled back receiving manifest: "+((Last errors#Null) && (Last errors.length>0) ? String(Last errors.first().message) : "Unknown error"); "ERR_TXN")
	End try

Function recordOriginalResult($payload : Object) : Object
	// Creates revision 1 of an immutable analytical result.
	var $util : cs.FL_Util
	var $critSvc : cs.FL_CriteriaService
	var $audit : cs.FL_AuditService
	var $code : Text
	var $sample : cs.SamplesEntity
	var $analyte : cs.AnalytesEntity
	var $method : cs.AnalyticalMethodsEntity
	var $limit : cs.CriteriaLimitsEntity
	var $res : cs.AnalyticalResultsEntity
	var $critSet : cs.CriteriaSetsEntity
	var $qual : Text
	var $st : Object
	$util:=cs.FL_Util.new()
	$critSvc:=cs.FL_CriteriaService.new()
	$audit:=cs.FL_AuditService.new()
	$code:=($payload.resultCode#Null) ? String($payload.resultCode) : ""
	If ($code="")
		return $util.fail("Result code is required."; "ERR_REQUIRED")
	End if 
	If (ds.AnalyticalResults.query("resultCode = :1"; $code).length>0)
		return $util.fail("Result code already exists: "+$code; "ERR_DUPLICATE_CODE")
	End if 
	$sample:=ds.Samples.get(Num($payload.sampleID))
	$analyte:=ds.Analytes.get(Num($payload.analyteID))
	$method:=ds.AnalyticalMethods.get(Num($payload.methodID))
	If ($sample=Null) || ($analyte=Null) || ($method=Null)
		return $util.fail("Valid sample, analyte, and method are required."; "ERR_REQUIRED_REF")
	End if 
	// Block creating a second original result for the same requested test
	If ($payload.sampleRequestedTestID#Null) && (Num($payload.sampleRequestedTestID)>0)
		If (ds.AnalyticalResults.query("sampleRequestedTestID = :1"; Num($payload.sampleRequestedTestID)).length>0)
			return $util.fail("Original laboratory result already exists and is immutable. Use supersedeResult() to record a revision."; "ERR_RESULT_IMMUTABLE")
		End if 
	End if 
	$qual:=($payload.qualifier#Null) && (String($payload.qualifier)#"") ? String($payload.qualifier) : "="
	$critSet:=$critSvc.activeCriteriaForProject(Num($sample.projectID))
	If ($critSet#Null)
		$limit:=$critSvc.findApplicableLimit($critSet.ID; $analyte.ID; String($sample.matrixType))
	End if 
	$res:=ds.AnalyticalResults.new()
	$res.resultCode:=$code
	$res.sampleID:=$sample.ID
	If ($payload.sampleRequestedTestID#Null) && (Num($payload.sampleRequestedTestID)>0)
		$res.sampleRequestedTestID:=Num($payload.sampleRequestedTestID)
	End if 
	$res.analyteID:=$analyte.ID
	$res.methodID:=$method.ID
	If ($payload.labSubmissionID#Null) && (Num($payload.labSubmissionID)>0)
		$res.labSubmissionID:=Num($payload.labSubmissionID)
	End if 
	$res.revisionNumber:=1
	$res.isCurrent:=True
	If ($payload.measuredValue#Null) && ($qual#"R")
		$res.measuredValue:=Num($payload.measuredValue)
	End if 
	$res.unit:=($payload.unit#Null) && (String($payload.unit)#"") ? String($payload.unit) : String($analyte.defaultUnit)
	If ($payload.detectionLimit#Null)
		$res.detectionLimit:=Num($payload.detectionLimit)
	End if 
	If ($payload.reportingLimit#Null)
		$res.reportingLimit:=Num($payload.reportingLimit)
	Else 
		$res.reportingLimit:=$analyte.defaultReportingLimit
	End if 
	$res.qualifier:=$qual
	$res.resultText:=($payload.resultText#Null) ? String($payload.resultText) : ""
	$res.analysisTimestamp:=($payload.analysisTimestamp#Null) && (String($payload.analysisTimestamp)#"") ? String($payload.analysisTimestamp) : $util.nowIso()
	If ($payload.enteredByID#Null) && (Num($payload.enteredByID)>0)
		$res.enteredByID:=Num($payload.enteredByID)
	End if 
	If ($limit#Null)
		$res.criteriaLimitID:=$limit.ID
	End if 
	$res.exceedanceStatus:=$critSvc.evaluateExceedance($res.measuredValue; $qual; $res.detectionLimit; $limit)
	$res.reviewStatus:=($qual="R") ? "Flagged" : "Pending"
	$res.reviewNotes:=($payload.reviewNotes#Null) ? String($payload.reviewNotes) : ""
	$st:=$res.save()
	If (Not($st.success))
		return $util.fail("Failed to save analytical result: "+String($st.statusText); "ERR_SAVE")
	End if 
	$audit.log("AnalyticalResults"; $res.ID; $code; "ResultRecorded"; Num($payload.enteredByID); (String($res.exceedanceStatus)="Exceedance") ? "Warning" : "Info"; String($analyte.analyteName)+" = "+String($res.displayValue)+" ("+String($res.exceedanceStatus)+")"; ""; String($res.exceedanceStatus))
	return $util.ok({resultID: $res.ID; resultCode: $code; exceedanceStatus: String($res.exceedanceStatus); revisionNumber: 1})

Function attemptOverwriteResult($resultID : Integer; $newValue : Real) : Object
	// Explicitly refuses destructive overwrite of an original laboratory result.
	var $util : cs.FL_Util
	$util:=cs.FL_Util.new()
	return $util.fail("Original laboratory results are immutable and cannot be overwritten. Record a superseding revision with provenance instead."; "ERR_RESULT_IMMUTABLE")

Function supersedeResult($originalResultID : Integer; $newCode : Text; $newValue : Variant; $newQualifier : Text; $newDetectionLimit : Variant; $reason : Text; $enteredByID : Integer; $timestampIso : Text) : Object
	// Preserves original row's measuredValue/qualifier/limits intact; marks isCurrent=false
	// and appends a new revision row linked by supersedesResultID with provenance.
	var $util : cs.FL_Util
	var $critSvc : cs.FL_CriteriaService
	var $audit : cs.FL_AuditService
	var $orig : cs.AnalyticalResultsEntity
	var $next : cs.AnalyticalResultsEntity
	var $limit : cs.CriteriaLimitsEntity
	var $st : Object
	$util:=cs.FL_Util.new()
	$critSvc:=cs.FL_CriteriaService.new()
	$audit:=cs.FL_AuditService.new()
	$orig:=ds.AnalyticalResults.get($originalResultID)
	If ($orig=Null)
		return $util.fail("Original result not found."; "ERR_NOT_FOUND")
	End if 
	If ($reason="")
		return $util.fail("A documented reason is required to supersede a laboratory result."; "ERR_REASON_REQUIRED")
	End if 
	If (Not(Bool($orig.isCurrent)))
		return $util.fail("Only the current revision of a result can be superseded."; "ERR_STALE_REVISION")
	End if 
	If (ds.AnalyticalResults.query("resultCode = :1"; $newCode).length>0)
		return $util.fail("Result code already exists: "+$newCode; "ERR_DUPLICATE_CODE")
	End if 
	$limit:=($orig.criteriaLimitID#Null) ? ds.CriteriaLimits.get(Num($orig.criteriaLimitID)) : Null
	ds.startTransaction()
	Try
		$orig.isCurrent:=False
		$st:=$orig.save()
		If (Not($st.success))
			ds.cancelTransaction()
			return $util.fail("Failed to mark previous revision superseded."; "ERR_SAVE")
		End if 
		$next:=ds.AnalyticalResults.new()
		$next.resultCode:=$newCode
		$next.sampleID:=$orig.sampleID
		$next.sampleRequestedTestID:=$orig.sampleRequestedTestID
		$next.analyteID:=$orig.analyteID
		$next.methodID:=$orig.methodID
		$next.labSubmissionID:=$orig.labSubmissionID
		$next.revisionNumber:=Num($orig.revisionNumber)+1
		$next.supersedesResultID:=$orig.ID
		$next.isCurrent:=True
		If ($newValue#Null) && ($newQualifier#"R")
			$next.measuredValue:=Num($newValue)
		End if 
		$next.unit:=String($orig.unit)
		$next.detectionLimit:=($newDetectionLimit#Null) ? Num($newDetectionLimit) : $orig.detectionLimit
		$next.reportingLimit:=$orig.reportingLimit
		$next.qualifier:=($newQualifier#"") ? $newQualifier : String($orig.qualifier)
		$next.analysisTimestamp:=($timestampIso#"") ? $timestampIso : $util.nowIso()
		$next.enteredByID:=$enteredByID
		$next.supersedeReason:=$reason
		If ($limit#Null)
			$next.criteriaLimitID:=$limit.ID
		End if 
		$next.exceedanceStatus:=$critSvc.evaluateExceedance($next.measuredValue; String($next.qualifier); $next.detectionLimit; $limit)
		$next.reviewStatus:="Pending"
		$st:=$next.save()
		If (Not($st.success))
			ds.cancelTransaction()
			return $util.fail("Failed to save superseding result revision."; "ERR_SAVE")
		End if 
		$audit.log("AnalyticalResults"; $next.ID; $newCode; "ResultSuperseded"; $enteredByID; "Warning"; "Rev "+String($next.revisionNumber)+" supersedes "+String($orig.resultCode)+". Reason: "+$reason; String($orig.displayValue); String($next.displayValue))
		ds.validateTransaction()
		return $util.ok({resultID: $next.ID; resultCode: $newCode; revisionNumber: Num($next.revisionNumber); supersedesResultID: $orig.ID; exceedanceStatus: String($next.exceedanceStatus)})
	Catch
		ds.cancelTransaction()
		return $util.fail("Transaction rolled back superseding result: "+((Last errors#Null) && (Last errors.length>0) ? String(Last errors.first().message) : "Unknown error"); "ERR_TXN")
	End try

Function reviewResult($resultID : Integer; $reviewerID : Integer; $reviewStatus : Text; $notes : Text) : Object
	var $util : cs.FL_Util
	var $audit : cs.FL_AuditService
	var $res : cs.AnalyticalResultsEntity
	var $st : Object
	$util:=cs.FL_Util.new()
	$audit:=cs.FL_AuditService.new()
	$res:=ds.AnalyticalResults.get($resultID)
	If ($res=Null)
		return $util.fail("Analytical result not found."; "ERR_NOT_FOUND")
	End if 
	$res.reviewStatus:=$reviewStatus
	$res.reviewedByID:=$reviewerID
	$res.reviewedAt:=$util.nowIso()
	$res.reviewNotes:=$notes
	$st:=$res.save()
	If (Not($st.success))
		return $util.fail("Failed to update review status."; "ERR_SAVE")
	End if 
	$audit.log("AnalyticalResults"; $res.ID; String($res.resultCode); "ResultReviewed"; $reviewerID; "Info"; $notes; ""; $reviewStatus)
	return $util.ok({resultID: $res.ID; reviewStatus: $reviewStatus})
