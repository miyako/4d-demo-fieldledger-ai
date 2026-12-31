Class constructor

Function createDraft($projectID : Integer; $criteriaSetID : Integer; $reportCode : Text; $title : Text; $preparedByID : Integer; $summaryNotes : Text) : Object
	var $util : cs.FL_Util
	var $audit : cs.FL_AuditService
	var $rpt : cs.ReportsEntity
	var $existing : cs.ReportsSelection
	var $st : Object
	$util:=cs.FL_Util.new()
	$audit:=cs.FL_AuditService.new()
	If (ds.Reports.query("reportCode = :1"; $reportCode).length>0)
		return $util.fail("Report code already exists: "+$reportCode; "ERR_DUPLICATE_CODE")
	End if 
	$existing:=ds.Reports.query("projectID = :1 order by versionNumber desc"; $projectID)
	$rpt:=ds.Reports.new()
	$rpt.reportCode:=$reportCode
	$rpt.reportTitle:=$title
	$rpt.projectID:=$projectID
	$rpt.criteriaSetID:=$criteriaSetID
	$rpt.versionNumber:=($existing.length>0) ? (Num($existing.first().versionNumber)+1) : 1
	$rpt.reportStatus:="Draft"
	$rpt.preparedByID:=$preparedByID
	$rpt.preparedAt:=$util.nowIso()
	$rpt.qaChecksComplete:=False
	$rpt.summaryNotes:=$summaryNotes
	$st:=$rpt.save()
	If (Not($st.success))
		return $util.fail("Failed to create draft report."; "ERR_SAVE")
	End if 
	$audit.log("Reports"; $rpt.ID; $reportCode; "ReportDrafted"; $preparedByID; "Info"; $title; ""; "Draft")
	return $util.ok({reportID: $rpt.ID; reportCode: $reportCode; versionNumber: Num($rpt.versionNumber)})

Function completeReviewAndApprove($reportID : Integer; $reviewerID : Integer; $approverID : Integer; $qaChecksComplete : Boolean) : Object
	var $util : cs.FL_Util
	var $audit : cs.FL_AuditService
	var $rpt : cs.ReportsEntity
	var $pendingCount : Integer
	var $st : Object
	$util:=cs.FL_Util.new()
	$audit:=cs.FL_AuditService.new()
	$rpt:=ds.Reports.get($reportID)
	If ($rpt=Null)
		return $util.fail("Report not found."; "ERR_NOT_FOUND")
	End if 
	If (String($rpt.reportStatus)="Issued")
		return $util.fail("Issued reports are frozen and cannot be modified."; "ERR_REPORT_FROZEN")
	End if 
	If ($reviewerID<=0) || ($approverID<=0)
		return $util.fail("Both reviewing scientist and approving scientist are required."; "ERR_SIGNERS_REQUIRED")
	End if 
	If (Not($qaChecksComplete))
		return $util.fail("Data-quality checks must be completed before approval."; "ERR_QA_INCOMPLETE")
	End if 
	$pendingCount:=ds.AnalyticalResults.query("sample.projectID = :1 and isCurrent = true and reviewStatus = :2"; $rpt.projectID; "Pending").length
	If ($pendingCount>0)
		return $util.fail("Cannot approve report: "+String($pendingCount)+" current result(s) remain unreviewed (Pending)."; "ERR_PENDING_RESULTS")
	End if 
	$rpt.reviewedByID:=$reviewerID
	$rpt.reviewedAt:=$util.nowIso()
	$rpt.approvedByID:=$approverID
	$rpt.approvedAt:=$util.nowIso()
	$rpt.qaChecksComplete:=True
	$rpt.reportStatus:="Approved"
	$st:=$rpt.save()
	If (Not($st.success))
		return $util.fail("Failed to approve report."; "ERR_SAVE")
	End if 
	$audit.log("Reports"; $rpt.ID; String($rpt.reportCode); "ReportApproved"; $approverID; "Info"; "QA complete; reviewed and approved for controlled snapshot issuance."; "Draft"; "Approved")
	return $util.ok({reportID: $rpt.ID; reportStatus: "Approved"})

Function issueReport($reportID : Integer; $issuerID : Integer; $signatureText : Text) : Object
	// Atomically freezes normalized ReportSnapshotItems + frozenSnapshot JSON + SHA-256 hash.
	// Refuses issuance if reviews, approvals, QA checks, or result reviews are incomplete.
	var $util : cs.FL_Util
	var $critSvc : cs.FL_CriteriaService
	var $audit : cs.FL_AuditService
	var $rpt : cs.ReportsEntity
	var $samples : cs.SamplesSelection
	var $sample : cs.SamplesEntity
	var $results : cs.AnalyticalResultsSelection
	var $res : cs.AnalyticalResultsEntity
	var $rt : cs.SampleRequestedTestsEntity
	var $snapItem : cs.ReportSnapshotItemsEntity
	var $critSet : cs.CriteriaSetsEntity
	var $limit : cs.CriteriaLimitsEntity
	var $pendingCount : Integer
	var $excCount : Integer
	var $rejCount : Integer
	var $resCount : Integer
	var $rows : Collection
	var $rowObj : Object
	var $payloadText : Text
	var $hash : Text
	var $st : Object
	var $issuedAt : Text
	$util:=cs.FL_Util.new()
	$critSvc:=cs.FL_CriteriaService.new()
	$audit:=cs.FL_AuditService.new()
	$rpt:=ds.Reports.get($reportID)
	If ($rpt=Null)
		return $util.fail("Report not found."; "ERR_NOT_FOUND")
	End if 
	If (String($rpt.reportStatus)="Issued")
		return $util.fail("Report is already issued and immutable."; "ERR_REPORT_FROZEN")
	End if 
	If (String($rpt.reportStatus)#"Approved")
		return $util.fail("Report cannot be issued until it has been reviewed and approved."; "ERR_NOT_APPROVED")
	End if 
	If (Not(Bool($rpt.qaChecksComplete))) || ($rpt.reviewedByID=Null) || ($rpt.approvedByID=Null)
		return $util.fail("Required reviews and data-quality checks must be complete before issuance."; "ERR_QA_INCOMPLETE")
	End if 
	$pendingCount:=ds.AnalyticalResults.query("sample.projectID = :1 and isCurrent = true and reviewStatus = :2"; $rpt.projectID; "Pending").length
	If ($pendingCount>0)
		return $util.fail("Cannot issue report: "+String($pendingCount)+" result(s) still pending review."; "ERR_PENDING_RESULTS")
	End if 
	$critSet:=($rpt.criteriaSetID#Null) ? ds.CriteriaSets.get(Num($rpt.criteriaSetID)) : $critSvc.activeCriteriaForProject(Num($rpt.projectID))
	$issuedAt:=$util.nowIso()
	$samples:=ds.Samples.query("projectID = :1 order by sampleCode asc"; $rpt.projectID)
	$rows:=New collection
	$excCount:=0
	$rejCount:=0
	$resCount:=0
	ds.startTransaction()
	Try
		// Clear any draft snapshot rows just in case
		For each ($snapItem; $rpt.snapshotItems)
			$snapItem.drop()
		End for each 
		For each ($sample; $samples)
			// Snapshot current analytical results
			$results:=ds.AnalyticalResults.query("sampleID = :1 and isCurrent = true order by resultCode asc"; $sample.ID)
			For each ($res; $results)
				$limit:=($critSet#Null) ? $critSvc.findApplicableLimit($critSet.ID; Num($res.analyteID); String($sample.matrixType)) : Null
				var $derivedExc : Text
				$derivedExc:=$critSvc.evaluateExceedance($res.measuredValue; String($res.qualifier); $res.detectionLimit; $limit)
				$snapItem:=ds.ReportSnapshotItems.new()
				$snapItem.reportID:=$rpt.ID
				$snapItem.sampleCode:=String($sample.sampleCode)
				$snapItem.siteCode:=($sample.site#Null) ? String($sample.site.siteCode) : ""
				$snapItem.sampleKind:=String($sample.sampleKind)
				$snapItem.matrixType:=String($sample.matrixType)
				$snapItem.collectionTimestamp:=String($sample.collectionTimestamp)
				$snapItem.analyteCode:=($res.analyte#Null) ? String($res.analyte.analyteCode) : ""
				$snapItem.analyteName:=($res.analyte#Null) ? String($res.analyte.analyteName) : ""
				$snapItem.methodCode:=($res.method#Null) ? String($res.method.methodCode) : ""
				$snapItem.resultCode:=String($res.resultCode)
				$snapItem.revisionNumber:=Num($res.revisionNumber)
				$snapItem.resultDisplay:=String($res.displayValue)
				If ($res.measuredValue#Null)
					$snapItem.measuredValue:=$res.measuredValue
				End if 
				$snapItem.unit:=String($res.unit)
				If ($res.detectionLimit#Null)
					$snapItem.detectionLimit:=$res.detectionLimit
				End if 
				$snapItem.qualifier:=String($res.qualifier)
				$snapItem.criterionCode:=($critSet#Null) ? String($critSet.criteriaCode) : "NONE"
				$snapItem.criterionVersion:=($critSet#Null) ? Num($critSet.versionNumber) : 0
				$snapItem.criterionLimit:=($limit#Null) ? (String($limit.comparisonOp)+" "+String($limit.limitValue)+" "+String($limit.unit)) : "—"
				$snapItem.exceedanceStatus:=$derivedExc
				$snapItem.testStatus:=($res.qualifier="R") ? "Rejected" : "Completed"
				$snapItem.rejectionReason:=""
				$snapItem.provenanceNote:=(Num($res.revisionNumber)>1) ? ("Supersedes Rev "+String(Num($res.revisionNumber)-1)+": "+String($res.supersedeReason)) : "Original lab result"
				$st:=$snapItem.save()
				If (Not($st.success))
					ds.cancelTransaction()
					return $util.fail("Failed to save snapshot row."; "ERR_SAVE")
				End if 
				$rowObj:={sampleCode: $snapItem.sampleCode; analyteCode: $snapItem.analyteCode; methodCode: $snapItem.methodCode; resultCode: $snapItem.resultCode; revisionNumber: $snapItem.revisionNumber; resultDisplay: $snapItem.resultDisplay; qualifier: $snapItem.qualifier; criterionCode: $snapItem.criterionCode; criterionVersion: $snapItem.criterionVersion; criterionLimit: $snapItem.criterionLimit; exceedanceStatus: $snapItem.exceedanceStatus; testStatus: $snapItem.testStatus}
				$rows.push($rowObj)
				$resCount:=$resCount+1
				If ($derivedExc="Exceedance")
					$excCount:=$excCount+1
				End if 
			End for each 
			// Also snapshot any rejected requested tests with no analytical result row
			For each ($rt; $sample.requestedTests)
				If (String($rt.testStatus)="Rejected") && (ds.AnalyticalResults.query("sampleRequestedTestID = :1"; $rt.ID).length=0)
					$snapItem:=ds.ReportSnapshotItems.new()
					$snapItem.reportID:=$rpt.ID
					$snapItem.sampleCode:=String($sample.sampleCode)
					$snapItem.siteCode:=($sample.site#Null) ? String($sample.site.siteCode) : ""
					$snapItem.sampleKind:=String($sample.sampleKind)
					$snapItem.matrixType:=String($sample.matrixType)
					$snapItem.collectionTimestamp:=String($sample.collectionTimestamp)
					$snapItem.analyteCode:=($rt.analyte#Null) ? String($rt.analyte.analyteCode) : ""
					$snapItem.analyteName:=($rt.analyte#Null) ? String($rt.analyte.analyteName) : ""
					$snapItem.methodCode:=($rt.method#Null) ? String($rt.method.methodCode) : ""
					$snapItem.resultCode:="REJ-"+String($sample.sampleCode)+"-"+String($rt.analyte.analyteCode)
					$snapItem.revisionNumber:=0
					$snapItem.resultDisplay:="REJECTED"
					$snapItem.qualifier:="R"
					$snapItem.criterionCode:=($critSet#Null) ? String($critSet.criteriaCode) : "NONE"
					$snapItem.criterionVersion:=($critSet#Null) ? Num($critSet.versionNumber) : 0
					$snapItem.criterionLimit:="—"
					$snapItem.exceedanceStatus:="Rejected"
					$snapItem.testStatus:="Rejected"
					$snapItem.rejectionReason:=String($rt.rejectionReason)
					$snapItem.provenanceNote:="Holding-time or compatibility rejection at laboratory receipt"
					$st:=$snapItem.save()
					If (Not($st.success))
						ds.cancelTransaction()
						return $util.fail("Failed to save rejected test snapshot row."; "ERR_SAVE")
					End if 
					$rowObj:={sampleCode: $snapItem.sampleCode; analyteCode: $snapItem.analyteCode; methodCode: $snapItem.methodCode; resultCode: $snapItem.resultCode; revisionNumber: 0; resultDisplay: "REJECTED"; qualifier: "R"; criterionCode: $snapItem.criterionCode; criterionVersion: $snapItem.criterionVersion; criterionLimit: "—"; exceedanceStatus: "Rejected"; testStatus: "Rejected"}
					$rows.push($rowObj)
					$rejCount:=$rejCount+1
				End if 
			End for each 
		End for each 
		$payloadText:=This.canonicalSnapshotText($rpt.reportCode; ($critSet#Null) ? String($critSet.criteriaCode) : "NONE"; ($critSet#Null) ? Num($critSet.versionNumber) : 0; $rows)
		$hash:=$util.sha256($payloadText)
		$rpt.issuedAt:=$issuedAt
		$rpt.reportStatus:="Issued"
		$rpt.totalSamples:=$samples.length
		$rpt.totalResults:=$resCount
		$rpt.exceedanceCount:=$excCount
		$rpt.rejectedCount:=$rejCount
		$rpt.signatureText:=($signatureText#"") ? $signatureText : "Digitally signed by "+String($rpt.approvedBy.fullName)+" on "+$issuedAt
		$rpt.snapshotHash:=$hash
		$rpt.frozenSnapshot:={reportCode: String($rpt.reportCode); issuedAt: $issuedAt; criteriaCode: ($critSet#Null) ? String($critSet.criteriaCode) : "NONE"; criteriaVersion: ($critSet#Null) ? Num($critSet.versionNumber) : 0; totalSamples: $samples.length; totalResults: $resCount; exceedanceCount: $excCount; rejectedCount: $rejCount; snapshotHash: $hash; rows: $rows}
		$st:=$rpt.save()
		If (Not($st.success))
			ds.cancelTransaction()
			return $util.fail("Failed to finalize issued report."; "ERR_SAVE")
		End if 
		$audit.log("Reports"; $rpt.ID; String($rpt.reportCode); "ReportIssued"; $issuerID; "Info"; "Issued immutable snapshot ("+String($rows.length)+" rows, "+String($excCount)+" exceedance(s), "+String($rejCount)+" rejection(s)). SHA-256: "+Substring($hash; 1; 16)+"..."; "Approved"; "Issued")
		ds.validateTransaction()
		return $util.ok({reportID: $rpt.ID; reportCode: String($rpt.reportCode); snapshotHash: $hash; rowCount: $rows.length; exceedanceCount: $excCount; rejectedCount: $rejCount})
	Catch
		ds.cancelTransaction()
		return $util.fail("Transaction rolled back issuing report: "+((Last errors#Null) && (Last errors.length>0) ? String(Last errors.first().message) : "Unknown error"); "ERR_TXN")
	End try

Function canonicalSnapshotText($reportCode : Text; $criteriaCode : Text; $criteriaVersion : Integer; $rows : Collection) : Text
	var $parts : Collection
	var $r : Object
	$parts:=New collection
	$parts.push("RPT:"+$reportCode+"|CRIT:"+$criteriaCode+"|VER:"+String($criteriaVersion))
	var $sorted : Collection
	$sorted:=$rows.orderBy("sampleCode asc, analyteCode asc, resultCode asc")
	For each ($r; $sorted)
		$parts.push(String($r.sampleCode)+"|"+String($r.analyteCode)+"|"+String($r.methodCode)+"|"+String($r.resultCode)+"|"+String($r.revisionNumber)+"|"+String($r.resultDisplay)+"|"+String($r.qualifier)+"|"+String($r.criterionCode)+"|"+String($r.criterionVersion)+"|"+String($r.criterionLimit)+"|"+String($r.exceedanceStatus)+"|"+String($r.testStatus))
	End for each 
	return $parts.join("\n")

Function verifySnapshotIntegrity($reportID : Integer) : Object
	var $util : cs.FL_Util
	var $rpt : cs.ReportsEntity
	var $items : cs.ReportSnapshotItemsSelection
	var $it : cs.ReportSnapshotItemsEntity
	var $rows : Collection
	var $payloadText : Text
	var $actualHash : Text
	var $critCode : Text
	var $critVer : Integer
	$util:=cs.FL_Util.new()
	$rpt:=ds.Reports.get($reportID)
	If ($rpt=Null)
		return $util.fail("Report not found."; "ERR_NOT_FOUND")
	End if 
	$items:=ds.ReportSnapshotItems.query("reportID = :1 order by sampleCode asc, analyteCode asc, resultCode asc"; $rpt.ID)
	$rows:=New collection
	$critCode:="NONE"
	$critVer:=0
	For each ($it; $items)
		$critCode:=String($it.criterionCode)
		$critVer:=Num($it.criterionVersion)
		$rows.push({sampleCode: String($it.sampleCode); analyteCode: String($it.analyteCode); methodCode: String($it.methodCode); resultCode: String($it.resultCode); revisionNumber: Num($it.revisionNumber); resultDisplay: String($it.resultDisplay); qualifier: String($it.qualifier); criterionCode: $critCode; criterionVersion: $critVer; criterionLimit: String($it.criterionLimit); exceedanceStatus: String($it.exceedanceStatus); testStatus: String($it.testStatus)})
	End for each 
	If ($rpt.frozenSnapshot#Null)
		$critCode:=String($rpt.frozenSnapshot.criteriaCode)
		$critVer:=Num($rpt.frozenSnapshot.criteriaVersion)
	End if 
	$payloadText:=This.canonicalSnapshotText(String($rpt.reportCode); $critCode; $critVer; $rows)
	$actualHash:=$util.sha256($payloadText)
	return {success: True; valid: ($actualHash=String($rpt.snapshotHash)); expectedHash: String($rpt.snapshotHash); actualHash: $actualHash; rowCount: $items.length}
