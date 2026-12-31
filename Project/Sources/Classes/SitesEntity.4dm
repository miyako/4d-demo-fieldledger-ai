Class extends Entity

Function get projectCode() : Text
	If (This.project#Null)
		return String(This.project.projectCode)
	End if 
	return ""

Function get coordsDisplay() : Text
	If (This.latitude#Null) && (This.longitude#Null)
		return String(Round(This.latitude; 5))+", "+String(Round(This.longitude; 5))
	End if 
	return "—"

Function get sampleCount() : Integer
	If (This.samples#Null)
		return This.samples.length
	End if 
	return 0
