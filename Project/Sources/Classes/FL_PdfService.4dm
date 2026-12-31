Class constructor

Function exportAll($outputDir : Text) : Object
	var $util : cs.FL_Util
	var $results : Collection
	var $out : Object
	var $base : Text
	$util:=cs.FL_Util.new()
	$base:=($outputDir#"") ? $outputDir : "/PACKAGE/docs/samples"
	If (Substring($base; 1; 9)="/PACKAGE/") || (Substring($base; 1; 6)="/DATA/") || (Substring($base; 1; 11)="/RESOURCES/")
		Folder($base).create()
	Else 
		Folder($base; fk posix path).create()
	End if 
	$results:=New collection
	// 1. Chain-of-Custody Manifest PDF
	var $manifest : cs.LabSubmissionsEntity
	$manifest:=ds.LabSubmissions.query("manifestCode = :1"; "COC-CBK-GW-2026-01").first()
	If ($manifest=Null)
		$manifest:=ds.LabSubmissions.all().first()
	End if 
	If ($manifest#Null)
		$out:=This.exportCustodyManifest($manifest.ID; $base+"/Chain-of-Custody-Manifest.pdf")
		$results.push($out)
	End if 
	// 2. Controlled Analytical Report Snapshot PDF
	var $report : cs.ReportsEntity
	$report:=ds.Reports.query("reportCode = :1"; "RPT-CBK-GW-2026-01").first()
	If ($report=Null)
		$report:=ds.Reports.all().first()
	End if 
	If ($report#Null)
		$out:=This.exportReportSnapshot($report.ID; $base+"/Analytical-Report-Snapshot.pdf")
		$results.push($out)
	End if 
	// 3. Sample Container Labels PDF
	var $proj : cs.ProjectsEntity
	$proj:=ds.Projects.query("projectCode = :1"; "CBK-GW-2026").first()
	If ($proj=Null)
		$proj:=ds.Projects.all().first()
	End if 
	If ($proj#Null)
		$out:=This.exportContainerLabels($proj.ID; $base+"/Sample-Container-Labels.pdf")
		$results.push($out)
		// 4. Executive Project Summary / Brochure PDF
		$out:=This.exportProjectBrochure($proj.ID; $base+"/FieldLedger-Project-Brochure.pdf")
		$results.push($out)
	End if 
	var $allOk : Boolean
	var $r : Object
	$allOk:=($results.length>0)
	For each ($r; $results)
		If (Not(Bool($r.success)))
			$allOk:=False
		End if 
	End for each 
	return {success: $allOk; count: $results.length; documents: $results}

Function printFormToPdf($formName : Text; $payload : Object; $targetPath : Text) : Object
	var $util : cs.FL_Util
	var $file : 4D.File
	var $height : Integer
	$util:=cs.FL_Util.new()
	If (Substring($targetPath; 1; 9)="/PACKAGE/") || (Substring($targetPath; 1; 6)="/DATA/") || (Substring($targetPath; 1; 11)="/RESOURCES/")
		$file:=File($targetPath)
	Else 
		$file:=File($targetPath; fk posix path)
	End if 
	$file.parent.create()
	If ($file.exists)
		$file.delete()
	End if 
	Try
		// Share payload via process variable read during Print form On Load / On Printing Detail
		fl_set_print_payload($payload)
		SET PRINT OPTION(Destination option; 3; $file.platformPath)
		OPEN PRINTING JOB
		FORM LOAD($formName)
		$height:=Print form($formName; Form detail)
		FORM UNLOAD
		CLOSE PRINTING JOB
		fl_set_print_payload(Null)
		If ($file.exists) && ($file.size>0)
			return $util.ok({form: $formName; path: $file.path; sizeBytes: $file.size; printedHeight: $height})
		End if 
		return $util.fail("PDF file was not created or is empty for form "+$formName; "ERR_PDF_EMPTY")
	Catch
		fl_set_print_payload(Null)
		return $util.fail("Failed printing "+$formName+" to PDF: "+((Last errors#Null) && (Last errors.length>0) ? String(Last errors.first().message) : "Unknown error"); "ERR_PDF_PRINT")
	End try

Function exportCustodyManifest($manifestID : Integer; $targetPath : Text) : Object
	var $util : cs.FL_Util
	var $m : cs.LabSubmissionsEntity
	var $rows : Collection
	var $it : cs.LabSubmissionItemsEntity
	var $s : cs.SamplesEntity
	var $ev : cs.CustodyEventsEntity
	var $transfers : Collection
	$util:=cs.FL_Util.new()
	$m:=ds.LabSubmissions.get($manifestID)
	If ($m=Null)
		return $util.fail("Manifest not found."; "ERR_NOT_FOUND")
	End if 
	$rows:=New collection
	$transfers:=New collection
	For each ($it; $m.items)
		$s:=$it.sample
		If ($s#Null)
			$rows.push($util.safeText($s.sampleCode)+"  |  "+$util.safeText($s.sampleKind)+"  |  "+$util.safeText($s.matrixType)+"  |  Seal: "+$util.safeText($s.sealNumber)+"  |  "+$util.safeText($it.receiptStatus))
			$rows.push("    Container: "+$util.safeText($s.containerType)+"  ·  Preservative: "+$util.safeText($s.preservation))
			For each ($ev; ds.CustodyEvents.query("sampleID = :1 order by sequenceNumber asc"; $s.ID))
				If ($transfers.length<16)
					$transfers.push("#"+String($ev.sequenceNumber)+" "+$util.safeText($s.sampleCode)+"  "+$util.safeText($ev.eventKind)+"  "+$util.safeText($ev.eventTimestamp)+"  "+$util.safeText($ev.fromName)+" → "+$util.safeText($ev.toName))
				End if 
			End for each 
		End if 
	End for each 
	var $payload : Object
	$payload:={title: "CHAIN OF CUSTODY MANIFEST"; subtitle: $util.safeText($m.manifestCode)+"  ·  "+$util.safeText($m.labName); metaLeft: "Project: "+$util.safeText($m.projectCode)+"\nSubmitted: "+$util.safeText($m.submittedAt)+"\nReceived: "+$util.safeText($m.receivedAt); metaRight: "Status: "+$util.safeText($m.manifestStatus)+"\nCooler Temp: "+$util.safeText($m.coolerTempC)+" °C\nSeals Intact: "+(Bool($m.sealIntactOnReceipt) ? "YES" : "NO (Exception)"); bodyLines: $rows.join("\n"); secondaryHeading: "IMMUTABLE CUSTODY TRANSFER LOG"; secondaryLines: $transfers.join("\n"); footerNote: "Clearbrook Environmental · FieldLedger Native Print Output · Independent of UI Appearance Theme · Printed "+$util.nowIso()}
	return This.printFormToPdf("Print_CustodyManifest"; $payload; $targetPath)

Function exportReportSnapshot($reportID : Integer; $targetPath : Text) : Object
	var $util : cs.FL_Util
	var $rpt : cs.ReportsEntity
	var $snap : cs.ReportSnapshotItemsSelection
	var $it : cs.ReportSnapshotItemsEntity
	var $lines : Collection
	var $excLines : Collection
	$util:=cs.FL_Util.new()
	$rpt:=ds.Reports.get($reportID)
	If ($rpt=Null)
		return $util.fail("Report not found."; "ERR_NOT_FOUND")
	End if 
	$snap:=ds.ReportSnapshotItems.query("reportID = :1 order by sampleCode asc, analyteCode asc"; $rpt.ID)
	$lines:=New collection
	$excLines:=New collection
	var $rejNote : Text
	var $provNote : Text
	var $combinedNote : Text
	For each ($it; $snap)
		$lines.push($util.safeText($it.sampleCode)+"  |  "+$util.safeText($it.analyteCode)+" ("+$util.safeText($it.methodCode)+")  |  "+$util.safeText($it.resultDisplay)+"  |  Limit: "+$util.safeText($it.criterionLimit)+"  |  "+$util.safeText($it.exceedanceStatus))
		If ($util.safeText($it.exceedanceStatus)="Exceedance") || ($util.safeText($it.exceedanceStatus)="Rejected")
			$rejNote:=$util.safeText($it.rejectionReason)
			$provNote:=$util.safeText($it.provenanceNote)
			$combinedNote:=(($rejNote#"") && ($provNote#"")) ? ($rejNote+" — "+$provNote) : ($rejNote+$provNote)
			$excLines.push("• "+$util.safeText($it.sampleCode)+" · "+$util.safeText($it.analyteName)+": "+$util.safeText($it.resultDisplay)+" ["+$util.safeText($it.exceedanceStatus)+"]"+(($combinedNote#"") ? ("\n   "+$combinedNote) : ""))
		End if 
	End for each 
	var $payload : Object
	$payload:={title: "CONTROLLED ANALYTICAL REPORT SNAPSHOT"; subtitle: $util.safeText($rpt.reportCode)+"  ·  "+$util.safeText($rpt.reportTitle); metaLeft: "Project: "+$util.safeText($rpt.projectCode)+"\nCriteria Frozen: "+$util.safeText($rpt.criteriaLabel)+"\nSamples: "+String($rpt.totalSamples)+"  ·  Results: "+String($rpt.totalResults)+"  ·  Exc.: "+String($rpt.exceedanceCount)+"  ·  Rej.: "+String($rpt.rejectedCount); metaRight: "Status: "+$util.safeText($rpt.reportStatus)+" (v"+String($rpt.versionNumber)+")\nIssued: "+$util.safeText($rpt.issuedAt)+"\nSHA-256: "+Substring($util.safeText($rpt.snapshotHash); 1; 22)+"..."; bodyLines: $lines.join("\n"); secondaryHeading: "EXCEEDANCES, REJECTIONS & REVISION PROVENANCE"; secondaryLines: $excLines.join("\n"); signatureBlock: "Prepared: "+$util.safeText($rpt.preparedByName)+"   |   Reviewed: "+$util.safeText($rpt.reviewedByName)+"   |   Approved: "+$util.safeText($rpt.approvedByName)+"\n"+$util.safeText($rpt.signatureText); footerNote: "Controlled Immutable Snapshot — Future criteria revisions will NOT rewrite this issued report. Clearbrook Environmental."}
	return This.printFormToPdf("Print_ReportSnapshot"; $payload; $targetPath)

Function exportContainerLabels($projectID : Integer; $targetPath : Text) : Object
	var $util : cs.FL_Util
	var $proj : cs.ProjectsEntity
	var $samples : cs.SamplesSelection
	var $s : cs.SamplesEntity
	var $labels : Collection
	$util:=cs.FL_Util.new()
	$proj:=ds.Projects.get($projectID)
	If ($proj=Null)
		return $util.fail("Project not found."; "ERR_NOT_FOUND")
	End if 
	$samples:=ds.Samples.query("projectID = :1 order by sampleCode asc"; $projectID)
	$labels:=New collection
	For each ($s; $samples)
		$labels.push({code: String($s.sampleCode); project: String($proj.projectCode); site: String($s.siteCode); matrix: String($s.matrixType)+" ("+String($s.sampleKind)+")"; collected: String($s.collectionTimestamp); container: String($s.containerType); preservation: String($s.preservation); seal: String($s.sealNumber)})
	End for each 
	var $lines : Collection
	var $lbl : Object
	$lines:=New collection
	For each ($lbl; $labels)
		$lines.push("["+$lbl.code+"]  "+$lbl.site+"  |  "+$lbl.matrix+"  |  "+$lbl.collected+"\n    Container: "+$lbl.container+"  |  Preservation: "+$lbl.preservation+"  |  Seal: "+$lbl.seal)
	End for each 
	var $payload : Object
	$payload:={title: "SAMPLE CONTAINER LABELS"; subtitle: "Project "+String($proj.projectCode)+"  ·  "+String($proj.projectName); metaLeft: "Client: "+String($proj.clientName)+"\nContainers: "+String($samples.length)+" unique non-recyclable IDs"; metaRight: "Generated: "+$util.nowIso()+"\nClearbrook Environmental Field Operations"; bodyLines: $lines.join("\n\n"); secondaryHeading: "HANDLING & CUSTODY REMINDER"; secondaryLines: "Keep chilled samples at 4 °C (±2 °C). Do not break tamper-evident seals prior to laboratory reception. Record every custodian handover in FieldLedger Chain of Custody."; footerNote: "Verify seal number matches Chain-of-Custody Manifest before shipping."}
	return This.printFormToPdf("Print_ContainerLabels"; $payload; $targetPath)

Function exportProjectBrochure($projectID : Integer; $targetPath : Text) : Object
	var $util : cs.FL_Util
	var $proj : cs.ProjectsEntity
	var $sites : cs.SitesSelection
	var $s : cs.SitesEntity
	var $siteLines : Collection
	$util:=cs.FL_Util.new()
	$proj:=ds.Projects.get($projectID)
	If ($proj=Null)
		return $util.fail("Project not found."; "ERR_NOT_FOUND")
	End if 
	$sites:=ds.Sites.query("projectID = :1 order by siteCode asc"; $projectID)
	$siteLines:=New collection
	For each ($s; $sites)
		$siteLines.push(String($s.siteCode)+" — "+String($s.siteName)+" ("+String($s.matrixDefault)+", "+String($s.coordsDisplay)+")")
	End for each 
	var $payload : Object
	$payload:={title: "FIELDLEDGER BY CLEARBROOK ENVIRONMENTAL"; subtitle: "Defensible Environmental Sampling & Laboratory Chain of Custody"; metaLeft: "Featured Project: "+$util.safeText($proj.projectCode)+"\nClient: "+$util.safeText($proj.clientName)+"\nProjects: "+String(ds.Projects.all().length)+"  ·  Sites: "+String(ds.Sites.all().length)+"  ·  Samples: "+String(ds.Samples.all().length)+"\nCustody: "+String(ds.CustodyEvents.all().length)+"  ·  Results: "+String(ds.AnalyticalResults.all().length)+"  ·  Issued: "+String(ds.Reports.query("reportStatus = :1"; "Issued").length); metaRight: "Native 4D 21 Desktop Application\n24-Table Relational ORDA Schema\nSHA-256 Frozen Report Snapshots\nOpen-Meteo & Nominatim Live APIs"; bodyLines: $siteLines.join("\n"); summary: $util.safeText($proj.objectives)+"\n\nKey Controls Enforced:\n• Unique, never-recycled sample IDs\n  (SampleCodeRegistry tombstones)\n• Sequential custodian-verified CoC\n  with seal & temperature tracking\n• Matrix, container, preservation &\n  holding-time validation gates\n• Immutable lab results with linked\n  superseding revision provenance\n• Versioned regulatory criteria that\n  never rewrite issued reports\n• Mandatory QA & dual-scientist\n  sign-off before report issuance"; footerNote: "Clearbrook Environmental · Native 4D Print Output · "+$util.nowIso()}
	return This.printFormToPdf("Print_ProjectBrochure"; $payload; $targetPath)
