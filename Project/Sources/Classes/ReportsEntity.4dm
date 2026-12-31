Class extends Entity

Function get projectCode() : Text
	If (This.project#Null)
		return String(This.project.projectCode)
	End if 
	return ""

Function get projectName() : Text
	If (This.project#Null)
		return String(This.project.projectName)
	End if 
	return ""

Function get criteriaLabel() : Text
	If (This.criteriaSet#Null)
		return String(This.criteriaSet.criteriaCode)+" v"+String(This.criteriaSet.versionNumber)
	End if 
	return "None"

Function get preparedByName() : Text
	If (This.preparedBy#Null)
		return String(This.preparedBy.fullName)
	End if 
	return ""

Function get reviewedByName() : Text
	If (This.reviewedBy#Null)
		return String(This.reviewedBy.fullName)
	End if 
	return ""

Function get approvedByName() : Text
	If (This.approvedBy#Null)
		return String(This.approvedBy.fullName)
	End if 
	return ""

Function get canIssue() : Boolean
	return (String(This.reportStatus)="Approved") && (Bool(This.qaChecksComplete)) && (This.reviewedByID#Null) && (This.approvedByID#Null)

Function get snapshotRowCount() : Integer
	If (This.snapshotItems#Null)
		return This.snapshotItems.length
	End if 
	return 0
