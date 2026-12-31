Class constructor

Function log($entityType : Text; $entityID : Integer; $entityCode : Text; $actionName : Text; $actorID : Integer; $severity : Text; $details : Text; $beforeSummary : Text; $afterSummary : Text) : Object
	var $util : cs.FL_Util
	var $entry : cs.AuditLogsEntity
	var $actor : cs.PeopleEntity
	var $status : Object
	$util:=cs.FL_Util.new()
	$entry:=ds.AuditLogs.new()
	$entry.auditTimestamp:=$util.nowIso()
	$entry.entityType:=$entityType
	$entry.entityID:=$entityID
	$entry.entityCode:=$entityCode
	$entry.actionName:=$actionName
	$entry.severity:=($severity#"") ? $severity : "Info"
	$entry.details:=$details
	$entry.beforeSummary:=$beforeSummary
	$entry.afterSummary:=$afterSummary
	If ($actorID>0)
		$actor:=ds.People.get($actorID)
		If ($actor#Null)
			$entry.actorID:=$actor.ID
			$entry.actorName:=String($actor.fullName)
		Else 
			$entry.actorName:="System"
		End if 
	Else 
		$entry.actorName:="System"
	End if 
	$status:=$entry.save()
	return $status
