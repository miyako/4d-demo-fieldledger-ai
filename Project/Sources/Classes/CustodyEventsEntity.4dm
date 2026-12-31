Class extends Entity

Function get sampleCode() : Text
	If (This.sample#Null)
		return String(This.sample.sampleCode)
	End if 
	return ""

Function get fromName() : Text
	If (This.fromCustodian#Null)
		return String(This.fromCustodian.fullName)
	End if 
	return "—"

Function get toName() : Text
	If (This.toCustodian#Null)
		return String(This.toCustodian.fullName)
	End if 
	return "—"

Function get sealLabel() : Text
	var $num : Text
	$num:=(This.sealNumber#Null) ? String(This.sealNumber) : "No seal"
	If (Bool(This.sealIntact))
		return $num+" (Intact)"
	End if 
	return $num+" (Broken/Unsealed)"
