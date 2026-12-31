Class extends Entity

Function get sampleCode() : Text
	If (This.sample#Null)
		return String(This.sample.sampleCode)
	End if 
	return ""

Function get analyteCode() : Text
	If (This.analyte#Null)
		return String(This.analyte.analyteCode)
	End if 
	return ""

Function get analyteName() : Text
	If (This.analyte#Null)
		return String(This.analyte.analyteName)
	End if 
	return ""

Function get methodCode() : Text
	If (This.method#Null)
		return String(This.method.methodCode)
	End if 
	return ""

Function get displayValue() : Text
	var $qual : Text
	var $unit : Text
	$qual:=(This.qualifier#Null) ? String(This.qualifier) : ""
	$unit:=(This.unit#Null) ? String(This.unit) : ""
	If ($qual="R")
		return "REJECTED"
	End if 
	If (($qual="<") || ($qual="U")) && (This.detectionLimit#Null)
		return "< "+String(This.detectionLimit)+" "+$unit
	End if 
	If (This.resultText#Null) && (String(This.resultText)#"")
		return String(This.resultText)
	End if 
	If (This.measuredValue#Null)
		If ($qual=">") || ($qual="J") || ($qual="E")
			return $qual+" "+String(This.measuredValue)+" "+$unit
		End if 
		return String(This.measuredValue)+" "+$unit
	End if 
	return "—"

Function get criteriaSummary() : Text
	If (This.criteriaLimit#Null)
		var $op : Text
		var $lim : Text
		$op:=(This.criteriaLimit.comparisonOp#Null) ? String(This.criteriaLimit.comparisonOp) : "<="
		$lim:=(This.criteriaLimit.limitValue#Null) ? String(This.criteriaLimit.limitValue) : ""
		return $op+" "+$lim+" "+String(This.criteriaLimit.unit)
	End if 
	return "—"

Function get isSuperseded() : Boolean
	return Not(Bool(This.isCurrent))

Function get revisionLabel() : Text
	var $rev : Integer
	$rev:=(This.revisionNumber#Null) ? Num(This.revisionNumber) : 1
	If (Bool(This.isCurrent))
		return "Rev "+String($rev)+" (Current)"
	End if 
	return "Rev "+String($rev)+" (Superseded)"
