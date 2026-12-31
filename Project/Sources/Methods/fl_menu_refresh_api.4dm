//%attributes = {}
var $v : cs.FieldVisitsEntity:=ds.FieldVisits.query("visitCode = :1"; "FV-GW-260914-01").first()
If ($v#Null)
	var $res : Object:=cs.FL_ApiService.new().enrichVisitAndSite($v.ID; False)
	ALERT("Weather updated: "+String($res.weatherUpdated)+" | Geocode updated: "+String($res.geocodeUpdated))
Else 
	ALERT("No field visits found. Seed demo data first.")
End if 
