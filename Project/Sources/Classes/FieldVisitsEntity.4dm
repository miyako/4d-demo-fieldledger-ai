Class extends Entity

Function get projectCode() : Text
	If (This.project#Null)
		return String(This.project.projectCode)
	End if 
	return ""

Function get siteCode() : Text
	If (This.site#Null)
		return String(This.site.siteCode)
	End if 
	return ""

Function get samplerName() : Text
	If (This.sampler#Null)
		return String(This.sampler.fullName)
	End if 
	return ""

Function get weatherSummary() : Text
	var $parts : Collection
	$parts:=New collection
	If (This.weatherCondition#Null) && (String(This.weatherCondition)#"")
		$parts.push(String(This.weatherCondition))
	End if 
	If (This.airTempC#Null)
		$parts.push(String(Round(This.airTempC; 1))+" °C")
	End if 
	If (This.rainfallMm#Null)
		$parts.push(String(Round(This.rainfallMm; 1))+" mm")
	End if 
	If ($parts.length=0)
		return "Not recorded"
	End if 
	return $parts.join(" · ")
