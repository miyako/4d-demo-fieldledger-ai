Class constructor

Function evaluateExceedance($measuredValue : Variant; $qualifier : Text; $detectionLimit : Variant; $criteriaLimit : cs.CriteriaLimitsEntity) : Text
	// Pure derived evaluation: NEVER alters the underlying measured value.
	var $q : Text
	var $val : Real
	var $lim : Real
	var $low : Real
	var $op : Text
	var $sev : Text
	$q:=($qualifier#"") ? $qualifier : "="
	If ($q="R")
		return "Rejected"
	End if 
	If ($criteriaLimit=Null)
		If (($q="<") || ($q="U"))
			return "NonDetect"
		End if 
		return "NotEvaluated"
	End if 
	If (($q="<") || ($q="U"))
		return "NonDetect"
	End if 
	If ($measuredValue=Null)
		return "NotEvaluated"
	End if 
	$val:=Num($measuredValue)
	$lim:=($criteriaLimit.limitValue#Null) ? Num($criteriaLimit.limitValue) : 0
	$op:=($criteriaLimit.comparisonOp#Null) ? String($criteriaLimit.comparisonOp) : "<="
	$sev:=($criteriaLimit.severity#Null) ? String($criteriaLimit.severity) : "Regulatory"
	var $isExceed : Boolean
	$isExceed:=False
	Case of 
		: ($op="<=")
			$isExceed:=($val>$lim)
		: ($op="<")
			$isExceed:=($val>=$lim)
		: ($op=">=")
			$isExceed:=($val<$lim)
		: ($op=">")
			$isExceed:=($val<=$lim)
		: ($op="range")
			$low:=($criteriaLimit.lowerBound#Null) ? Num($criteriaLimit.lowerBound) : 0
			$isExceed:=($val<$low) || ($val>$lim)
		Else 
			$isExceed:=($val>$lim)
	End case 
	If ($isExceed)
		If ($sev="Advisory")
			return "Advisory"
		End if 
		return "Exceedance"
	End if 
	return "Compliant"

Function findApplicableLimit($criteriaSetID : Integer; $analyteID : Integer; $matrixType : Text) : cs.CriteriaLimitsEntity
	If ($criteriaSetID<=0) || ($analyteID<=0)
		return Null
	End if 
	var $sel : cs.CriteriaLimitsSelection
	If ($matrixType#"")
		$sel:=ds.CriteriaLimits.query("criteriaSetID = :1 and analyteID = :2 and matrixType = :3"; $criteriaSetID; $analyteID; $matrixType)
		If ($sel.length>0)
			return $sel.first()
		End if 
	End if 
	$sel:=ds.CriteriaLimits.query("criteriaSetID = :1 and analyteID = :2"; $criteriaSetID; $analyteID)
	If ($sel.length>0)
		return $sel.first()
	End if 
	return Null

Function activeCriteriaForProject($projectID : Integer) : cs.CriteriaSetsEntity
	var $sel : cs.CriteriaSetsSelection
	$sel:=ds.CriteriaSets.query("projectID = :1 and criteriaStatus = :2 order by versionNumber desc"; $projectID; "Active")
	If ($sel.length>0)
		return $sel.first()
	End if 
	return Null

Function reviseCriteriaSet($oldCriteriaSetID : Integer; $newCode : Text; $newName : Text; $effectiveDate : Date; $limitOverrides : Collection; $actorID : Integer) : Object
	// Creates a new versioned CriteriaSet and marks old one Superseded.
	// NEVER modifies issued Reports or ReportSnapshotItems.
	var $util : cs.FL_Util
	var $audit : cs.FL_AuditService
	var $oldSet : cs.CriteriaSetsEntity
	var $newSet : cs.CriteriaSetsEntity
	var $oldLimit : cs.CriteriaLimitsEntity
	var $newLimit : cs.CriteriaLimitsEntity
	var $override : Object
	var $st : Object
	$util:=cs.FL_Util.new()
	$audit:=cs.FL_AuditService.new()
	$oldSet:=ds.CriteriaSets.get($oldCriteriaSetID)
	If ($oldSet=Null)
		return $util.fail("Criteria set not found."; "ERR_NOT_FOUND")
	End if 
	If (ds.CriteriaSets.query("criteriaCode = :1"; $newCode).length>0)
		return $util.fail("Criteria code already exists: "+$newCode; "ERR_DUPLICATE_CODE")
	End if 
	ds.startTransaction()
	Try
		$oldSet.criteriaStatus:="Superseded"
		$oldSet.supersededDate:=$effectiveDate
		$st:=$oldSet.save()
		If (Not($st.success))
			ds.cancelTransaction()
			return $util.fail("Failed to supersede previous criteria set: "+String($st.statusText); "ERR_SAVE")
		End if 
		$newSet:=ds.CriteriaSets.new()
		$newSet.criteriaCode:=$newCode
		$newSet.criteriaName:=($newName#"") ? $newName : String($oldSet.criteriaName)+" (Rev "+String(Num($oldSet.versionNumber)+1)+")"
		$newSet.projectID:=$oldSet.projectID
		$newSet.versionNumber:=Num($oldSet.versionNumber)+1
		$newSet.effectiveDate:=$effectiveDate
		$newSet.authorityRef:=String($oldSet.authorityRef)
		$newSet.criteriaStatus:="Active"
		$newSet.notes:="Supersedes "+String($oldSet.criteriaCode)+" (v"+String($oldSet.versionNumber)+"). Issued reports remain frozen."
		$st:=$newSet.save()
		If (Not($st.success))
			ds.cancelTransaction()
			return $util.fail("Failed to save new criteria set: "+String($st.statusText); "ERR_SAVE")
		End if 
		For each ($oldLimit; $oldSet.limits)
			$newLimit:=ds.CriteriaLimits.new()
			$newLimit.criteriaSetID:=$newSet.ID
			$newLimit.analyteID:=$oldLimit.analyteID
			$newLimit.matrixType:=$oldLimit.matrixType
			$newLimit.limitValue:=$oldLimit.limitValue
			$newLimit.unit:=$oldLimit.unit
			$newLimit.comparisonOp:=$oldLimit.comparisonOp
			$newLimit.lowerBound:=$oldLimit.lowerBound
			$newLimit.severity:=$oldLimit.severity
			$newLimit.notes:=$oldLimit.notes
			If ($limitOverrides#Null)
				For each ($override; $limitOverrides)
					If (Num($override.analyteID)=Num($oldLimit.analyteID))
						If ($override.limitValue#Null)
							$newLimit.limitValue:=Num($override.limitValue)
						End if 
						If ($override.comparisonOp#Null)
							$newLimit.comparisonOp:=String($override.comparisonOp)
						End if 
						If ($override.lowerBound#Null)
							$newLimit.lowerBound:=Num($override.lowerBound)
						End if 
						If ($override.severity#Null)
							$newLimit.severity:=String($override.severity)
						End if 
						If ($override.notes#Null)
							$newLimit.notes:=String($override.notes)
						End if 
					End if 
				End for each 
			End if 
			$st:=$newLimit.save()
			If (Not($st.success))
				ds.cancelTransaction()
				return $util.fail("Failed to copy criteria limit: "+String($st.statusText); "ERR_SAVE")
			End if 
		End for each 
		$audit.log("CriteriaSets"; $newSet.ID; String($newSet.criteriaCode); "CriteriaRevised"; $actorID; "Info"; "Revised from "+String($oldSet.criteriaCode)+" v"+String($oldSet.versionNumber)+" to v"+String($newSet.versionNumber)+". Issued reports untouched."; String($oldSet.criteriaCode); String($newSet.criteriaCode))
		ds.validateTransaction()
		return $util.ok({criteriaSetID: $newSet.ID; criteriaCode: String($newSet.criteriaCode); versionNumber: Num($newSet.versionNumber)})
	Catch
		ds.cancelTransaction()
		return $util.fail("Transaction rolled back revising criteria set: "+((Last errors#Null) && (Last errors.length>0) ? String(Last errors.first().message) : "Unknown error"); "ERR_TXN")
	End try
