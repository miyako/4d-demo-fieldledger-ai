//%attributes = {}
var $res : Object:=cs.FL_PdfService.new().exportAll("/PACKAGE/docs/samples")
If (Bool($res.success))
	ALERT("Exported "+String($res.count)+" native PDF documents to docs/samples/.")
Else 
	ALERT("PDF export finished with warnings. Check docs/samples/ and logs.")
End if 
