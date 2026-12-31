//%attributes = {"invisible":true}
#DECLARE() : Object
If (Storage.printPayload#Null)
	return OB Copy(Storage.printPayload)
End if 
return {}
