Class constructor

Function search($queryText : Text; $scope : Text; $filters : Object) : Object
	// Real persisted ORDA global & faceted search across Projects, Sites, Visits, Samples, Custody, Results, Reports.
	var $q : Text
	var $pat : Text
	var $sc : Text
	var $hits : Collection
	var $facets : Object
	var $p : cs.ProjectsEntity
	var $s : cs.SitesEntity
	var $v : cs.FieldVisitsEntity
	var $sm : cs.SamplesEntity
	var $ce : cs.CustodyEventsEntity
	var $ar : cs.AnalyticalResultsEntity
	var $rp : cs.ReportsEntity
	$q:=($queryText#"") ? $queryText : ""
	$pat:="@"+$q+"@"
	$sc:=($scope#"") ? $scope : "All"
	$hits:=New collection
	$facets:={Projects: 0; Sites: 0; Visits: 0; Samples: 0; Custody: 0; Results: 0; Reports: 0}
	var $statusFilter : Text
	var $matrixFilter : Text
	var $projectCodeFilter : Text
	$statusFilter:=($filters#Null) && ($filters.status#Null) ? String($filters.status) : ""
	$matrixFilter:=($filters#Null) && ($filters.matrix#Null) ? String($filters.matrix) : ""
	$projectCodeFilter:=($filters#Null) && ($filters.projectCode#Null) ? String($filters.projectCode) : ""
	// Projects
	If ($sc="All") || ($sc="Projects")
		var $ps : cs.ProjectsSelection
		$ps:=($q="") ? ds.Projects.all() : ds.Projects.query("projectCode = :1 or projectName = :1 or siteCategory = :1 or objectives = :1"; $pat)
		If ($projectCodeFilter#"")
			$ps:=$ps.query("projectCode = :1"; $projectCodeFilter)
		End if 
		$facets.Projects:=$ps.length
		For each ($p; $ps)
			$hits.push({entityType: "Projects"; entityID: $p.ID; code: String($p.projectCode); title: String($p.projectName); status: String($p.projectStatus); detail: String($p.siteCategory)+" · "+String($p.clientName); targetPage: 1})
		End for each 
	End if 
	// Sites
	If ($sc="All") || ($sc="Sites")
		var $ss : cs.SitesSelection
		$ss:=($q="") ? ds.Sites.all() : ds.Sites.query("siteCode = :1 or siteName = :1 or locationDesc = :1 or municipality = :1 or matrixDefault = :1"; $pat)
		If ($matrixFilter#"")
			$ss:=$ss.query("matrixDefault = :1"; $matrixFilter)
		End if 
		If ($projectCodeFilter#"")
			$ss:=$ss.query("project.projectCode = :1"; $projectCodeFilter)
		End if 
		$facets.Sites:=$ss.length
		For each ($s; $ss)
			$hits.push({entityType: "Sites"; entityID: $s.ID; code: String($s.siteCode); title: String($s.siteName); status: String($s.siteStatus); detail: String($s.matrixDefault)+" · "+String($s.coordsDisplay); targetPage: 3})
		End for each 
	End if 
	// Field Visits
	If ($sc="All") || ($sc="Visits")
		var $vs : cs.FieldVisitsSelection
		$vs:=($q="") ? ds.FieldVisits.all() : ds.FieldVisits.query("visitCode = :1 or weatherCondition = :1 or siteCondition = :1 or deviations = :1 or notes = :1"; $pat)
		If ($projectCodeFilter#"")
			$vs:=$vs.query("project.projectCode = :1"; $projectCodeFilter)
		End if 
		$facets.Visits:=$vs.length
		For each ($v; $vs)
			$hits.push({entityType: "Visits"; entityID: $v.ID; code: String($v.visitCode); title: String($v.siteCode)+" · "+String($v.visitDate); status: String($v.visitStatus); detail: String($v.weatherSummary); targetPage: 4})
		End for each 
	End if 
	// Samples
	If ($sc="All") || ($sc="Samples")
		var $sms : cs.SamplesSelection
		$sms:=($q="") ? ds.Samples.all() : ds.Samples.query("sampleCode = :1 or matrixType = :1 or containerType = :1 or sealNumber = :1 or notes = :1 or site.siteCode = :1"; $pat)
		If ($statusFilter#"")
			$sms:=$sms.query("lifecycleStatus = :1"; $statusFilter)
		End if 
		If ($matrixFilter#"")
			$sms:=$sms.query("matrixType = :1"; $matrixFilter)
		End if 
		If ($projectCodeFilter#"")
			$sms:=$sms.query("project.projectCode = :1"; $projectCodeFilter)
		End if 
		$facets.Samples:=$sms.length
		For each ($sm; $sms)
			$hits.push({entityType: "Samples"; entityID: $sm.ID; code: String($sm.sampleCode); title: String($sm.sampleKind)+" · "+String($sm.matrixType); status: String($sm.lifecycleStatus); detail: "Custodian: "+String($sm.custodianName)+" · "+String($sm.sealNumber); targetPage: 5})
		End for each 
	End if 
	// Custody
	If ($sc="All") || ($sc="Custody")
		var $ces : cs.CustodyEventsSelection
		$ces:=($q="") ? ds.CustodyEvents.all() : ds.CustodyEvents.query("eventCode = :1 or eventKind = :1 or locationLabel = :1 or exceptionDetail = :1 or conditionNotes = :1 or sample.sampleCode = :1"; $pat)
		$facets.Custody:=$ces.length
		For each ($ce; $ces)
			$hits.push({entityType: "Custody"; entityID: $ce.ID; code: String($ce.eventCode); title: String($ce.sampleCode)+" · "+String($ce.eventKind); status: Bool($ce.exceptionFlag) ? "Exception" : "OK"; detail: String($ce.fromName)+" → "+String($ce.toName)+" @ "+String($ce.eventTimestamp); targetPage: 6})
		End for each 
	End if 
	// Analytical Results
	If ($sc="All") || ($sc="Results")
		var $ars : cs.AnalyticalResultsSelection
		$ars:=($q="") ? ds.AnalyticalResults.all() : ds.AnalyticalResults.query("resultCode = :1 or analyte.analyteName = :1 or analyte.analyteCode = :1 or method.methodCode = :1 or exceedanceStatus = :1 or sample.sampleCode = :1"; $pat)
		If ($statusFilter#"")
			$ars:=$ars.query("exceedanceStatus = :1 or reviewStatus = :1"; $statusFilter)
		End if 
		If ($projectCodeFilter#"")
			$ars:=$ars.query("sample.project.projectCode = :1"; $projectCodeFilter)
		End if 
		$facets.Results:=$ars.length
		For each ($ar; $ars)
			$hits.push({entityType: "Results"; entityID: $ar.ID; code: String($ar.resultCode); title: String($ar.sampleCode)+" · "+String($ar.analyteName); status: String($ar.exceedanceStatus); detail: String($ar.displayValue)+" ("+String($ar.revisionLabel)+")"; targetPage: 8})
		End for each 
	End if 
	// Reports
	If ($sc="All") || ($sc="Reports")
		var $rps : cs.ReportsSelection
		$rps:=($q="") ? ds.Reports.all() : ds.Reports.query("reportCode = :1 or reportTitle = :1 or reportStatus = :1 or summaryNotes = :1"; $pat)
		If ($projectCodeFilter#"")
			$rps:=$rps.query("project.projectCode = :1"; $projectCodeFilter)
		End if 
		$facets.Reports:=$rps.length
		For each ($rp; $rps)
			$hits.push({entityType: "Reports"; entityID: $rp.ID; code: String($rp.reportCode); title: String($rp.reportTitle); status: String($rp.reportStatus); detail: String($rp.criteriaLabel)+" · "+String($rp.snapshotRowCount)+" rows"; targetPage: 10})
		End for each 
	End if 
	return {query: $q; scope: $sc; total: $hits.length; facets: $facets; hits: $hits}

Function saveSearch($name : Text; $scope : Text; $queryText : Text; $filters : Object; $pinned : Boolean; $createdBy : Text) : Object
	var $util : cs.FL_Util
	var $ss : cs.SavedSearchesEntity
	$util:=cs.FL_Util.new()
	If ($name="")
		return $util.fail("Search name is required."; "ERR_REQUIRED")
	End if 
	$ss:=ds.SavedSearches.new()
	$ss.searchName:=$name
	$ss.entityScope:=($scope#"") ? $scope : "All"
	$ss.queryText:=$queryText
	$ss.filterJson:=($filters#Null) ? $filters : {}
	$ss.isPinned:=$pinned
	$ss.lastUsedAt:=$util.nowIso()
	$ss.useCount:=1
	$ss.createdBy:=($createdBy#"") ? $createdBy : "Project Scientist"
	var $st : Object
	$st:=$ss.save()
	If (Not($st.success))
		return $util.fail("Failed to save search."; "ERR_SAVE")
	End if 
	return $util.ok({savedSearchID: $ss.ID})

Function exportHitsToCsv($hits : Collection; $targetPath : Text) : Object
	var $util : cs.FL_Util
	var $lines : Collection
	var $h : Object
	var $file : 4D.File
	$util:=cs.FL_Util.new()
	$lines:=New collection("EntityType,Code,Title,Status,Detail")
	For each ($h; $hits)
		$lines.push("\""+Replace string(String($h.entityType); "\""; "\"\"")+"\",\""+Replace string(String($h.code); "\""; "\"\"")+"\",\""+Replace string(String($h.title); "\""; "\"\"")+"\",\""+Replace string(String($h.status); "\""; "\"\"")+"\",\""+Replace string(String($h.detail); "\""; "\"\"")+"\"")
	End for each 
	If (Substring($targetPath; 1; 9)="/PACKAGE/") || (Substring($targetPath; 1; 6)="/DATA/") || (Substring($targetPath; 1; 11)="/RESOURCES/")
		$file:=File($targetPath)
	Else 
		$file:=File($targetPath; fk posix path)
	End if 
	$file.parent.create()
	$file.setText($lines.join("\n"))
	return $util.ok({path: $file.path; rows: $hits.length})
