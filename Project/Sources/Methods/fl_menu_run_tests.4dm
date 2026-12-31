//%attributes = {}
var $res : Object:=cs.FL_TestSuite.new().runAll()
ALERT("Acceptance tests: "+String($res.passed)+"/"+String($res.total)+" passed, "+String($res.failed)+" failed.")
