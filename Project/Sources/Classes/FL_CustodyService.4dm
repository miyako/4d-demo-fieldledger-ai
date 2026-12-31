Class constructor

Function transferCustody($payload : Object) : Object
	// Enforces:
	// 1. Sample must have a current custodian.
	// 2. Only the current custodian can initiate the next transfer.
	// 3. Valid timestamp and receiving party are required.
	// 4. Atomic sequence increment + CustodyEvent append + Samples.currentCustodianID update.
	var $util : cs.FL_Util
	var $audit : cs.FL_AuditService
	var $sample : cs.SamplesEntity
	var $fromPerson : cs.PeopleEntity
	var $toPerson : cs.PeopleEntity
	var $recorder : cs.PeopleEntity
	var $lastEvents : cs.CustodyEventsSelection
	var $nextSeq : Integer
	var $ts : Text
	var $ev : cs.CustodyEventsEntity
	var $st : Object
	var $eventKind : Text
	$util:=cs.FL_Util.new()
	$audit:=cs.FL_AuditService.new()
	$sample:=ds.Samples.get(Num($payload.sampleID))
	If ($sample=Null)
		return $util.fail("Sample not found."; "ERR_NOT_FOUND")
	End if 
	If ($sample.currentCustodianID=Null) || (Num($sample.currentCustodianID)<=0)
		return $util.fail("Sample "+String($sample.sampleCode)+" has no current custodian assigned."; "ERR_NO_CUSTODIAN")
	End if 
	If (Num($payload.fromCustodianID)<=0)
		return $util.fail("Initiating custodian is required."; "ERR_FROM_REQUIRED")
	End if 
	If (Num($payload.fromCustodianID)#Num($sample.currentCustodianID))
		var $actual : cs.PeopleEntity
		$actual:=ds.People.get(Num($sample.currentCustodianID))
		var $actualName : Text
		$actualName:=($actual#Null) ? String($actual.fullName) : "Unknown"
		$audit.log("CustodyEvents"; $sample.ID; String($sample.sampleCode); "UnauthorizedTransferBlocked"; Num($payload.fromCustodianID); "Security"; "Only current custodian ("+$actualName+") may initiate transfer."; ""; "AttemptedByID="+String(Num($payload.fromCustodianID)))
		return $util.fail("Only the current custodian ("+$actualName+") can initiate the next custody transfer."; "ERR_NOT_CURRENT_CUSTODIAN")
	End if 
	If (Num($payload.toCustodianID)<=0)
		return $util.fail("Receiving party is required for a custody transfer."; "ERR_TO_REQUIRED")
	End if 
	If (Num($payload.toCustodianID)=Num($payload.fromCustodianID))
		return $util.fail("Receiving party must differ from current custodian."; "ERR_SAME_CUSTODIAN")
	End if 
	$ts:=($payload.eventTimestamp#Null) ? String($payload.eventTimestamp) : ""
	If ($ts="") || ($util.isoToEpochSeconds($ts)<=0)
		return $util.fail("A valid ISO timestamp is required for a custody transfer."; "ERR_INVALID_TIMESTAMP")
	End if 
	$fromPerson:=ds.People.get(Num($payload.fromCustodianID))
	$toPerson:=ds.People.get(Num($payload.toCustodianID))
	If ($fromPerson=Null) || ($toPerson=Null)
		return $util.fail("Valid sending and receiving parties are required."; "ERR_PARTY_NOT_FOUND")
	End if 
	$eventKind:=($payload.eventKind#Null) && (String($payload.eventKind)#"") ? String($payload.eventKind) : "Transfer"
	$recorder:=($payload.recordedByID#Null) && (Num($payload.recordedByID)>0) ? ds.People.get(Num($payload.recordedByID)) : $fromPerson
	ds.startTransaction()
	Try
		$lastEvents:=ds.CustodyEvents.query("sampleID = :1 order by sequenceNumber desc"; $sample.ID)
		$nextSeq:=($lastEvents.length>0) ? (Num($lastEvents.first().sequenceNumber)+1) : 1
		// Enforce monotonic custody timestamp
		If ($lastEvents.length>0)
			var $prevEpoch : Real
			var $newEpoch : Real
			$prevEpoch:=$util.isoToEpochSeconds(String($lastEvents.first().eventTimestamp))
			$newEpoch:=$util.isoToEpochSeconds($ts)
			If ($newEpoch<$prevEpoch)
				ds.cancelTransaction()
				return $util.fail("Custody transfer timestamp cannot precede the previous event ("+String($lastEvents.first().eventTimestamp)+")."; "ERR_TIMESTAMP_ORDER")
			End if 
		End if 
		$ev:=ds.CustodyEvents.new()
		$ev.eventCode:="COC-"+String($sample.sampleCode)+"-"+String($nextSeq; "00")
		$ev.sampleID:=$sample.ID
		$ev.eventKind:=$eventKind
		$ev.fromCustodianID:=$fromPerson.ID
		$ev.toCustodianID:=$toPerson.ID
		$ev.recordedByID:=($recorder#Null) ? $recorder.ID : $fromPerson.ID
		$ev.eventTimestamp:=$ts
		$ev.sealNumber:=($payload.sealNumber#Null) ? String($payload.sealNumber) : String($sample.sealNumber)
		$ev.sealIntact:=($payload.sealIntact#Null) ? Bool($payload.sealIntact) : True
		If ($payload.temperatureC#Null)
			$ev.temperatureC:=Num($payload.temperatureC)
		End if 
		$ev.locationLabel:=($payload.locationLabel#Null) ? String($payload.locationLabel) : ""
		$ev.conditionNotes:=($payload.conditionNotes#Null) ? String($payload.conditionNotes) : ""
		$ev.exceptionFlag:=($payload.exceptionFlag#Null) ? Bool($payload.exceptionFlag) : Not(Bool($ev.sealIntact))
		$ev.exceptionDetail:=($payload.exceptionDetail#Null) ? String($payload.exceptionDetail) : ""
		$ev.sequenceNumber:=$nextSeq
		$st:=$ev.save()
		If (Not($st.success))
			ds.cancelTransaction()
			return $util.fail("Failed to save custody event: "+String($st.statusText); "ERR_SAVE")
		End if 
		$sample.currentCustodianID:=$toPerson.ID
		If ($ev.sealNumber#"")
			$sample.sealNumber:=$ev.sealNumber
		End if 
		Case of 
			: ($eventKind="Receipt")
				$sample.lifecycleStatus:="At Lab"
			: ($eventKind="Transfer")
				$sample.lifecycleStatus:="In Transit"
			: ($eventKind="Archived")
				$sample.lifecycleStatus:="Archived"
		End case 
		$st:=$sample.save()
		If (Not($st.success))
			ds.cancelTransaction()
			return $util.fail("Failed to update sample custodian: "+String($st.statusText); "ERR_SAVE")
		End if 
		$audit.log("CustodyEvents"; $ev.ID; String($ev.eventCode); "CustodyTransferred"; $fromPerson.ID; Bool($ev.exceptionFlag) ? "Warning" : "Info"; String($fromPerson.fullName)+" -> "+String($toPerson.fullName)+" ("+$eventKind+")"; String($fromPerson.fullName); String($toPerson.fullName))
		ds.validateTransaction()
		return $util.ok({eventID: $ev.ID; eventCode: String($ev.eventCode); sequenceNumber: $nextSeq; currentCustodianID: $toPerson.ID})
	Catch
		ds.cancelTransaction()
		return $util.fail("Transaction rolled back transferring custody: "+((Last errors#Null) && (Last errors.length>0) ? String(Last errors.first().message) : "Unknown error"); "ERR_TXN")
	End try

Function recordEvent($sampleID : Integer; $eventKind : Text; $sealNumber : Text; $sealIntact : Boolean; $tempC : Variant; $locationLabel : Text; $exceptionDetail : Text; $actorID : Integer; $timestampIso : Text) : Object
	// Records a non-transfer custody event (Sealed, SealCheck, Exception, LabRejection).
	var $util : cs.FL_Util
	var $audit : cs.FL_AuditService
	var $sample : cs.SamplesEntity
	var $lastEvents : cs.CustodyEventsSelection
	var $nextSeq : Integer
	var $ev : cs.CustodyEventsEntity
	var $ts : Text
	var $st : Object
	$util:=cs.FL_Util.new()
	$audit:=cs.FL_AuditService.new()
	$sample:=ds.Samples.get($sampleID)
	If ($sample=Null)
		return $util.fail("Sample not found."; "ERR_NOT_FOUND")
	End if 
	$ts:=($timestampIso#"") ? $timestampIso : $util.nowIso()
	$lastEvents:=ds.CustodyEvents.query("sampleID = :1 order by sequenceNumber desc"; $sample.ID)
	$nextSeq:=($lastEvents.length>0) ? (Num($lastEvents.first().sequenceNumber)+1) : 1
	$ev:=ds.CustodyEvents.new()
	$ev.eventCode:="COC-"+String($sample.sampleCode)+"-"+String($nextSeq; "00")
	$ev.sampleID:=$sample.ID
	$ev.eventKind:=$eventKind
	$ev.fromCustodianID:=$sample.currentCustodianID
	$ev.toCustodianID:=$sample.currentCustodianID
	$ev.recordedByID:=$actorID
	$ev.eventTimestamp:=$ts
	$ev.sealNumber:=($sealNumber#"") ? $sealNumber : String($sample.sealNumber)
	$ev.sealIntact:=$sealIntact
	If ($tempC#Null)
		$ev.temperatureC:=Num($tempC)
	End if 
	$ev.locationLabel:=$locationLabel
	$ev.exceptionFlag:=($eventKind="Exception") || ($eventKind="LabRejection") || Not($sealIntact)
	$ev.exceptionDetail:=$exceptionDetail
	$ev.conditionNotes:=$exceptionDetail
	$ev.sequenceNumber:=$nextSeq
	$st:=$ev.save()
	If (Not($st.success))
		return $util.fail("Failed to save custody event: "+String($st.statusText); "ERR_SAVE")
	End if 
	If ($eventKind="Sealed") && ($sealNumber#"")
		$sample.sealNumber:=$sealNumber
		If (String($sample.lifecycleStatus)="Registered")
			$sample.lifecycleStatus:="Sealed"
		End if 
		$sample.save()
	End if 
	$audit.log("CustodyEvents"; $ev.ID; String($ev.eventCode); "Custody"+$eventKind; $actorID; Bool($ev.exceptionFlag) ? "Warning" : "Info"; $exceptionDetail; ""; $eventKind)
	return $util.ok({eventID: $ev.ID; eventCode: String($ev.eventCode); sequenceNumber: $nextSeq})

Function getTimeline($sampleID : Integer) : cs.CustodyEventsSelection
	return ds.CustodyEvents.query("sampleID = :1 order by sequenceNumber asc"; $sampleID)
