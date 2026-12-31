//%attributes = {"invisible":true}
#DECLARE($payload : Object)
Use (Storage)
	If ($payload=Null)
		Storage.printPayload:=Null
	Else 
		Storage.printPayload:=OB Copy($payload; ck shared)
	End if 
End use 
