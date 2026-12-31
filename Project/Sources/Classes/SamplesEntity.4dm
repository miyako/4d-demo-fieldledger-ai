Class extends Entity

Function get siteCode() : Text
	If (This.site#Null)
		return String(This.site.siteCode)
	End if 
	return ""

Function get projectCode() : Text
	If (This.project#Null)
		return String(This.project.projectCode)
	End if 
	return ""

Function get custodianName() : Text
	If (This.currentCustodian#Null)
		return String(This.currentCustodian.fullName)
	End if 
	return "Unassigned"

Function get samplerName() : Text
	If (This.sampler#Null)
		return String(This.sampler.fullName)
	End if 
	return ""

Function get latestEventKind() : Text
	var $ev : cs.CustodyEventsSelection
	$ev:=ds.CustodyEvents.query("sampleID = :1 order by sequenceNumber desc"; This.ID)
	If ($ev.length>0)
		return String($ev.first().eventKind)
	End if 
	return "None"

Function get requestedTestCount() : Integer
	If (This.requestedTests#Null)
		return This.requestedTests.length
	End if 
	return 0

Function get resultCount() : Integer
	If (This.results#Null)
		return This.results.query("isCurrent = true").length
	End if 
	return 0

Function get isRejected() : Boolean
	return (String(This.lifecycleStatus)="Partially Rejected") || (String(This.lifecycleStatus)="Voided")

Function get displaySummary() : Text
	return String(This.sampleCode)+" · "+String(This.matrixType)+" ("+String(This.sampleKind)+")"
