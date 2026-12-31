//%attributes = {}
// Headless CLI automation runner invoked via:
//   tool4d --project Project/FieldLedger.4DProject --skip-onstartup --startup-method fl_ci_runner --user-param <step>
// Supported steps: compile | seed | test | api_live | export_pdfs | verify_persistence | all

var $param : Text
var $unused : Integer
$unused:=Get database parameter(User param value; $param)
If ($param="")
	$param:="all"
End if 

var $outDir : 4D.Folder
$outDir:=Folder("/PACKAGE/tmp/ci")
$outDir.create()

var $util : cs.FL_Util:=cs.FL_Util.new()
var $summary : Object:={step: $param; startedAt: $util.nowIso(); success: True}
var $res : Object

Case of 
	: ($param="compile")
		$res:=Compile project
		var $cf : 4D.File:=File("/PACKAGE/tmp/ci/compile.json")
		$cf.setText(JSON Stringify($res; *))
		$summary.compile:=$res
		$summary.success:=Bool($res.success)
		
	: ($param="seed")
		$res:=cs.FL_SeedService.new().seedAll()
		var $sf : 4D.File:=File("/PACKAGE/tmp/ci/seed.json")
		$sf.setText(JSON Stringify($res; *))
		$summary.seed:=$res
		$summary.success:=Bool($res.success)
		
	: ($param="test")
		$res:=cs.FL_TestSuite.new().runAll()
		var $tf : 4D.File:=File("/PACKAGE/tmp/ci/tests.json")
		$tf.setText(JSON Stringify($res; *))
		$summary.tests:=$res
		$summary.success:=Bool($res.success)
		
	: ($param="api_live")
		cs.FL_SeedService.new().seedAll()
		var $api : cs.FL_ApiService:=cs.FL_ApiService.new()
		var $v : cs.FieldVisitsEntity:=ds.FieldVisits.query("visitCode = :1"; "FV-GW-260914-01").first()
		var $apiRes : Object
		If ($v#Null)
			$apiRes:=$api.enrichVisitAndSite($v.ID; False)
		Else 
			$apiRes:=$api.fetchOpenMeteoWeather(-43.5124; 172.5812; False)
		End if 
		var $af : 4D.File:=File("/PACKAGE/tmp/ci/api_live.json")
		$af.setText(JSON Stringify($apiRes; *))
		$summary.apiLive:=$apiRes
		$summary.success:=Bool($apiRes.success)
		
	: ($param="export_pdfs")
		cs.FL_SeedService.new().seedAll()
		$res:=cs.FL_PdfService.new().exportAll("/PACKAGE/docs/samples")
		var $pf : 4D.File:=File("/PACKAGE/tmp/ci/pdfs.json")
		$pf.setText(JSON Stringify($res; *))
		$summary.pdfs:=$res
		$summary.success:=Bool($res.success)
		
	: ($param="verify_persistence")
		var $counts : Object:=cs.FL_SeedService.new().counts()
		var $rpt : cs.ReportsEntity:=ds.Reports.query("reportCode = :1"; "RPT-CBK-GW-2026-01").first()
		var $hashOk : Boolean:=False
		If ($rpt#Null)
			var $vr : Object:=cs.FL_ReportService.new().verifySnapshotIntegrity($rpt.ID)
			$hashOk:=Bool($vr.valid)
		End if 
		$res:={success: (Num($counts.projects)>=4) && (Num($counts.samples)>=9) && $hashOk; counts: $counts; reportSnapshotVerified: $hashOk; checkedAt: $util.nowIso()}
		var $vf : 4D.File:=File("/PACKAGE/tmp/ci/persistence.json")
		$vf.setText(JSON Stringify($res; *))
		$summary.persistence:=$res
		$summary.success:=Bool($res.success)
		
	Else 
		// "all" executes compile -> seed -> test -> export_pdfs -> verify_persistence
		var $cRes : Object:=Compile project
		File("/PACKAGE/tmp/ci/compile.json").setText(JSON Stringify($cRes; *))
		var $sRes : Object:=cs.FL_SeedService.new().seedAll()
		File("/PACKAGE/tmp/ci/seed.json").setText(JSON Stringify($sRes; *))
		var $tRes : Object:=cs.FL_TestSuite.new().runAll()
		File("/PACKAGE/tmp/ci/tests.json").setText(JSON Stringify($tRes; *))
		var $pRes : Object:=cs.FL_PdfService.new().exportAll("/PACKAGE/docs/samples")
		File("/PACKAGE/tmp/ci/pdfs.json").setText(JSON Stringify($pRes; *))
		$summary.compile:=$cRes
		$summary.seed:=$sRes
		$summary.tests:=$tRes
		$summary.pdfs:=$pRes
		$summary.success:=Bool($cRes.success) && Bool($tRes.success) && Bool($pRes.success)
End case 

$summary.finishedAt:=$util.nowIso()
LOG EVENT(Into system standard outputs; JSON Stringify({step: $param; success: $summary.success})+"\n"; Information message)
If ($summary.success)
	LOG EVENT(Into system standard outputs; "PASS\n"; Information message)
Else 
	LOG EVENT(Into system standard outputs; "FAIL\n"; Error message)
End if 

If (Application info.headless)
	QUIT 4D
End if 
