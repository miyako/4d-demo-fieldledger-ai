Class extends Entity

Function get clientName() : Text
	If (This.client#Null)
		return String(This.client.clientName)
	End if 
	return ""

Function get leadName() : Text
	If (This.leadScientist#Null)
		return String(This.leadScientist.fullName)
	End if 
	return ""

Function get siteCount() : Integer
	If (This.sites#Null)
		return This.sites.length
	End if 
	return 0

Function get sampleCount() : Integer
	If (This.samples#Null)
		return This.samples.length
	End if 
	return 0

Function get openExceedanceCount() : Integer
	If (This.samples#Null)
		return ds.AnalyticalResults.query("sample.projectID = :1 and isCurrent = true and exceedanceStatus = :2"; This.ID; "Exceedance").length
	End if 
	return 0

Function get latestReportStatus() : Text
	var $reports : cs.ReportsSelection
	$reports:=ds.Reports.query("projectID = :1 order by versionNumber desc"; This.ID)
	If ($reports.length>0)
		return String($reports.first().reportStatus)
	End if 
	return "No Report"
