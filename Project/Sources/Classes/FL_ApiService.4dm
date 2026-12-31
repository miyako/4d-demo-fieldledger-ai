Class constructor

Function getCached($cacheKey : Text) : Object
	var $util : cs.FL_Util
	var $entry : cs.ApiCacheEntity
	$util:=cs.FL_Util.new()
	$entry:=ds.ApiCache.query("cacheKey = :1"; $cacheKey).first()
	If ($entry=Null)
		return Null
	End if 
	If (String($entry.expiresAt)#"") && ($util.isoToEpochSeconds(String($entry.expiresAt))<$util.isoToEpochSeconds($util.nowIso()))
		return Null
	End if 
	return {payload: $entry.responsePayload; fetchedAt: String($entry.fetchedAt); providerName: String($entry.providerName); requestUrl: String($entry.requestUrl); fromCache: True; httpStatus: Num($entry.httpStatus)}

Function putCache($cacheKey : Text; $provider : Text; $url : Text; $payload : Object; $httpStatus : Integer; $ttlHours : Real; $notes : Text)
	var $util : cs.FL_Util
	var $entry : cs.ApiCacheEntity
	$util:=cs.FL_Util.new()
	$entry:=ds.ApiCache.query("cacheKey = :1"; $cacheKey).first()
	If ($entry=Null)
		$entry:=ds.ApiCache.new()
		$entry.cacheKey:=$cacheKey
	End if 
	$entry.providerName:=$provider
	$entry.requestUrl:=$url
	$entry.responsePayload:=$payload
	$entry.httpStatus:=$httpStatus
	$entry.fetchedAt:=$util.nowIso()
	$entry.expiresAt:=$util.addHoursIso($entry.fetchedAt; $ttlHours)
	$entry.notes:=$notes
	$entry.save()

Function parseOpenMeteoWeather($rawJson : Text) : Object
	// Pure parser separated for deterministic automated unit testing.
	var $util : cs.FL_Util
	var $doc : Object
	$util:=cs.FL_Util.new()
	Try
		$doc:=JSON Parse($rawJson)
	Catch
		return $util.fail("Invalid JSON returned by Open-Meteo weather API."; "ERR_PARSE")
	End try
	If (Value type($doc)#Is object)
		return $util.fail("Unexpected Open-Meteo payload shape."; "ERR_PARSE")
	End if 
	var $temp : Variant
	var $rain : Variant
	var $wind : Variant
	var $wcode : Integer
	var $cond : Text
	If ($doc.current#Null)
		$temp:=$doc.current.temperature_2m
		$rain:=$doc.current.precipitation
		$wind:=$doc.current.wind_speed_10m
		$wcode:=Num($doc.current.weather_code)
	Else 
		If ($doc.daily#Null) && ($doc.daily.temperature_2m_max#Null) && ($doc.daily.temperature_2m_max.length>0)
			$temp:=$doc.daily.temperature_2m_max[0]
			$rain:=($doc.daily.precipitation_sum#Null) && ($doc.daily.precipitation_sum.length>0) ? $doc.daily.precipitation_sum[0] : 0
			$wind:=($doc.daily.wind_speed_10m_max#Null) && ($doc.daily.wind_speed_10m_max.length>0) ? $doc.daily.wind_speed_10m_max[0] : 0
			$wcode:=($doc.daily.weather_code#Null) && ($doc.daily.weather_code.length>0) ? Num($doc.daily.weather_code[0]) : 0
		Else 
			return $util.fail("Open-Meteo response missing current or daily weather block."; "ERR_SCHEMA")
		End if 
	End if 
	$cond:=This.wmoCodeToLabel($wcode)
	return $util.ok({temperatureC: Num($temp); rainfallMm: Num($rain); windKph: Num($wind); weatherCode: $wcode; condition: $cond; elevationM: ($doc.elevation#Null) ? Num($doc.elevation) : Null; timezone: ($doc.timezone#Null) ? String($doc.timezone) : ""})

Function parseNominatimPlace($rawJson : Text) : Object
	// Pure parser separated for deterministic automated unit testing.
	var $util : cs.FL_Util
	var $doc : Object
	var $addr : Object
	$util:=cs.FL_Util.new()
	Try
		$doc:=JSON Parse($rawJson)
	Catch
		return $util.fail("Invalid JSON returned by Nominatim reverse geocoder."; "ERR_PARSE")
	End try
	If (Value type($doc)#Is object) || ($doc.display_name=Null)
		return $util.fail("Nominatim payload missing display_name."; "ERR_SCHEMA")
	End if 
	$addr:=($doc.address#Null) ? $doc.address : {}
	var $muni : Text
	$muni:=($addr.city#Null) ? String($addr.city) : (($addr.town#Null) ? String($addr.town) : (($addr.suburb#Null) ? String($addr.suburb) : (($addr.county#Null) ? String($addr.county) : "")))
	var $region : Text
	$region:=($addr.state#Null) ? String($addr.state) : (($addr.region#Null) ? String($addr.region) : "")
	return $util.ok({displayName: String($doc.display_name); municipality: $muni; regionName: $region; country: ($addr.country#Null) ? String($addr.country) : ""})

Function wmoCodeToLabel($code : Integer) : Text
	Case of 
		: ($code=0)
			return "Clear sky"
		: ($code>=1) && ($code<=3)
			return "Partly cloudy"
		: ($code>=45) && ($code<=48)
			return "Fog / Mist"
		: ($code>=51) && ($code<=57)
			return "Drizzle"
		: ($code>=61) && ($code<=67)
			return "Rain"
		: ($code>=71) && ($code<=77)
			return "Snow"
		: ($code>=80) && ($code<=82)
			return "Rain showers"
		: ($code>=95)
			return "Thunderstorm"
		Else 
			return "Observed (WMO "+String($code)+")"
	End case 

Function fetchOpenMeteoWeather($lat : Real; $lon : Real; $allowCache : Boolean) : Object
	var $util : cs.FL_Util
	var $cacheKey : Text
	var $cached : Object
	var $url : Text
	var $req : 4D.HTTPRequest
	var $parsed : Object
	$util:=cs.FL_Util.new()
	$cacheKey:="openmeteo:wx:"+String(Round($lat; 3))+":"+String(Round($lon; 3))
	If ($allowCache)
		$cached:=This.getCached($cacheKey)
		If ($cached#Null)
			return $util.ok({data: $cached.payload; source: "Open-Meteo (Cached)"; fetchedAt: $cached.fetchedAt; cacheKey: $cacheKey; httpStatus: $cached.httpStatus; fromCache: True})
		End if 
	End if 
	$url:="https://api.open-meteo.com/v1/forecast?latitude="+String(Round($lat; 4))+"&longitude="+String(Round($lon; 4))+"&current=temperature_2m,precipitation,weather_code,wind_speed_10m&timezone=auto"
	Try
		var $hdr : Object
		$hdr:=New object("User-Agent"; "FieldLedger-4D-Demo/1.0 (Clearbrook Environmental)")
		$req:=4D.HTTPRequest.new($url; {method: "GET"; dataType: "text"; timeout: 10; headers: $hdr}).wait()
		If ($req.response=Null)
			return $util.fail("No HTTP response from Open-Meteo."; "ERR_HTTP_EMPTY")
		End if 
		If (Num($req.response.status)#200)
			return $util.fail("Open-Meteo returned HTTP "+String($req.response.status); "ERR_HTTP_STATUS")
		End if 
		$parsed:=This.parseOpenMeteoWeather(String($req.response.body))
		If (Not($parsed.success))
			return $parsed
		End if 
		This.putCache($cacheKey; "OpenMeteoWeather"; $url; $parsed; Num($req.response.status); 6; "Live Open-Meteo forecast/current observation")
		return $util.ok({data: $parsed; source: "Open-Meteo (Live)"; fetchedAt: $util.nowIso(); cacheKey: $cacheKey; httpStatus: Num($req.response.status); fromCache: False; url: $url})
	Catch
		return $util.fail("Open-Meteo request failed (offline fallback available): "+((Last errors.length>0) ? String(Last errors.first().message) : "Network error"); "ERR_HTTP_EXCEPTION")
	End try

Function fetchNominatimPlace($lat : Real; $lon : Real; $allowCache : Boolean) : Object
	var $util : cs.FL_Util
	var $cacheKey : Text
	var $cached : Object
	var $url : Text
	var $req : 4D.HTTPRequest
	var $parsed : Object
	$util:=cs.FL_Util.new()
	$cacheKey:="nominatim:rev:"+String(Round($lat; 3))+":"+String(Round($lon; 3))
	If ($allowCache)
		$cached:=This.getCached($cacheKey)
		If ($cached#Null)
			return $util.ok({data: $cached.payload; source: "Nominatim OSM (Cached)"; fetchedAt: $cached.fetchedAt; cacheKey: $cacheKey; httpStatus: $cached.httpStatus; fromCache: True})
		End if 
	End if 
	$url:="https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat="+String(Round($lat; 5))+"&lon="+String(Round($lon; 5))
	Try
		// Nominatim usage policy requires identifying User-Agent and low request rate (>=1s gap)
		var $hdr : Object
		$hdr:=New object("User-Agent"; "FieldLedger-4D-Demo/1.0 (Clearbrook Environmental; educational demo)")
		$req:=4D.HTTPRequest.new($url; {method: "GET"; dataType: "text"; timeout: 10; headers: $hdr}).wait()
		If ($req.response=Null)
			return $util.fail("No HTTP response from Nominatim."; "ERR_HTTP_EMPTY")
		End if 
		If (Num($req.response.status)#200)
			return $util.fail("Nominatim returned HTTP "+String($req.response.status); "ERR_HTTP_STATUS")
		End if 
		$parsed:=This.parseNominatimPlace(String($req.response.body))
		If (Not($parsed.success))
			return $parsed
		End if 
		This.putCache($cacheKey; "Nominatim"; $url; $parsed; Num($req.response.status); 168; "Live OpenStreetMap Nominatim reverse geocode")
		return $util.ok({data: $parsed; source: "Nominatim OSM (Live)"; fetchedAt: $util.nowIso(); cacheKey: $cacheKey; httpStatus: Num($req.response.status); fromCache: False; url: $url})
	Catch
		return $util.fail("Nominatim request failed (offline fallback available): "+((Last errors.length>0) ? String(Last errors.first().message) : "Network error"); "ERR_HTTP_EXCEPTION")
	End try

Function enrichVisitAndSite($visitID : Integer; $allowCache : Boolean) : Object
	var $util : cs.FL_Util
	var $visit : cs.FieldVisitsEntity
	var $site : cs.SitesEntity
	var $wx : Object
	var $geo : Object
	var $updated : Object
	$util:=cs.FL_Util.new()
	$visit:=ds.FieldVisits.get($visitID)
	If ($visit=Null)
		return $util.fail("Field visit not found."; "ERR_NOT_FOUND")
	End if 
	$updated:={weatherUpdated: False; geocodeUpdated: False}
	$wx:=This.fetchOpenMeteoWeather(Num($visit.latitude); Num($visit.longitude); $allowCache)
	If ($wx.success)
		$visit.weatherCondition:=String($wx.data.condition)
		$visit.airTempC:=Num($wx.data.temperatureC)
		$visit.rainfallMm:=Num($wx.data.rainfallMm)
		$visit.windKph:=Num($wx.data.windKph)
		If ($wx.data.elevationM#Null)
			$visit.elevationM:=Num($wx.data.elevationM)
		End if 
		$visit.weatherSource:=String($wx.source)
		$visit.weatherFetchedAt:=String($wx.fetchedAt)
		$visit.weatherCacheKey:=String($wx.cacheKey)
		$visit.save()
		$updated.weatherUpdated:=True
		$updated.weather:=$wx
	Else 
		$updated.weatherError:=String($wx.error)
	End if 
	$site:=$visit.site
	If ($site#Null)
		$geo:=This.fetchNominatimPlace(Num($site.latitude); Num($site.longitude); $allowCache)
		If ($geo.success)
			$site.geocodedPlace:=Substring(String($geo.data.displayName); 1; 255)
			If (String($geo.data.municipality)#"")
				$site.municipality:=String($geo.data.municipality)
			End if 
			If (String($geo.data.regionName)#"")
				$site.regionName:=String($geo.data.regionName)
			End if 
			If ($wx.success) && ($wx.data.elevationM#Null)
				$site.elevationM:=Num($wx.data.elevationM)
				$site.elevationSource:="Open-Meteo DEM"
			End if 
			$site.lastEnrichedAt:=String($geo.fetchedAt)
			$site.save()
			$updated.geocodeUpdated:=True
			$updated.geocode:=$geo
		Else 
			$updated.geocodeError:=String($geo.error)
		End if 
	End if 
	return $util.ok($updated)
