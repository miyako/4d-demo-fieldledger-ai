Class extends Entity

Function get projectCode() : Text
	If (This.project#Null)
		return String(This.project.projectCode)
	End if 
	return ""

Function get coordinatorName() : Text
	If (This.labCoordinator#Null)
		return String(This.labCoordinator.fullName)
	End if 
	return ""

Function get itemCount() : Integer
	If (This.items#Null)
		return This.items.length
	End if 
	return 0
