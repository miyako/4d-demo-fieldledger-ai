Class constructor

Function nowIso() : Text
	return This.formatIso(Current date; Current time)

Function formatIso($d : Date; $t : Time) : Text
	var $y : Text
	var $m : Text
	var $day : Text
	var $sec : Integer
	var $h : Text
	var $min : Text
	var $s : Text
	$y:=String(Year of($d); "0000")
	$m:=String(Month of($d); "00")
	$day:=String(Day of($d); "00")
	$sec:=Num($t)
	$h:=String($sec\3600; "00")
	$min:=String(($sec%3600)\60; "00")
	$s:=String($sec%60; "00")
	return $y+"-"+$m+"-"+$day+"T"+$h+":"+$min+":"+$s+"Z"

Function dateToDays($y : Integer; $m : Integer; $d : Integer) : Integer
	// Howard Hinnant civil-from-days inverse (exact proleptic Gregorian day count since 1970-01-01)
	var $yr : Integer
	var $era : Integer
	var $yoe : Integer
	var $mp : Integer
	var $doy : Integer
	var $doe : Integer
	$yr:=$y-(($m<=2) ? 1 : 0)
	$era:=($yr>=0) ? ($yr\400) : (($yr-399)\400)
	$yoe:=$yr-($era*400)
	$mp:=$m+(($m>2) ? -3 : 9)
	$doy:=(((153*$mp)+2)\5)+$d-1
	$doe:=($yoe*365)+($yoe\4)-($yoe\100)+$doy
	return ($era*146097)+$doe-719468

Function isoToEpochSeconds($iso : Text) : Real
	// Parses YYYY-MM-DD or YYYY-MM-DDTHH:MM:SS[Z]
	var $clean : Text
	var $datePart : Text
	var $timePart : Text
	var $dParts : Collection
	var $tParts : Collection
	var $days : Integer
	var $hh : Integer
	var $mm : Integer
	var $ss : Integer
	$clean:=Replace string($iso; "Z"; "")
	$clean:=Replace string($clean; " "; "T")
	If (Length($clean)<10)
		return 0
	End if 
	$datePart:=Substring($clean; 1; 10)
	$dParts:=Split string($datePart; "-")
	If ($dParts.length<3)
		return 0
	End if 
	$days:=This.dateToDays(Num($dParts[0]); Num($dParts[1]); Num($dParts[2]))
	$hh:=0
	$mm:=0
	$ss:=0
	If (Position("T"; $clean)>0)
		$timePart:=Substring($clean; Position("T"; $clean)+1)
		$tParts:=Split string($timePart; ":")
		If ($tParts.length>=1)
			$hh:=Num($tParts[0])
		End if 
		If ($tParts.length>=2)
			$mm:=Num($tParts[1])
		End if 
		If ($tParts.length>=3)
			$ss:=Num(Substring($tParts[2]; 1; 2))
		End if 
	End if 
	return ($days*86400.0)+($hh*3600.0)+($mm*60.0)+$ss

Function hoursBetween($startIso : Text; $endIso : Text) : Real
	var $s : Real
	var $e : Real
	$s:=This.isoToEpochSeconds($startIso)
	$e:=This.isoToEpochSeconds($endIso)
	return ($e-$s)/3600.0

Function addHoursIso($startIso : Text; $hours : Real) : Text
	var $epoch : Real
	var $totalDays : Integer
	var $remSec : Integer
	var $baseDate : Date
	var $targetDate : Date
	var $targetTime : Time
	$epoch:=This.isoToEpochSeconds($startIso)+($hours*3600.0)
	$totalDays:=Int($epoch/86400.0)
	$remSec:=Int($epoch-($totalDays*86400.0))
	If ($remSec<0)
		$totalDays:=$totalDays-1
		$remSec:=$remSec+86400
	End if 
	$baseDate:=!1970-01-01!
	$targetDate:=Add to date($baseDate; 0; 0; $totalDays)
	$targetTime:=Time($remSec)
	return This.formatIso($targetDate; $targetTime)

Function sha256($text : Text) : Text
	var $digest : Text
	$digest:=Generate digest($text; SHA256 digest)
	return $digest

Function safeText($val : Variant) : Text
	If ($val=Null)
		return ""
	End if 
	return String($val)

Function ok($data : Object) : Object
	var $res : Object
	$res:={success: True}
	If ($data#Null)
		var $k : Text
		For each ($k; $data)
			$res[$k]:=$data[$k]
		End for each 
	End if 
	return $res

Function fail($message : Text; $code : Text) : Object
	return {success: False; error: $message; code: ($code#"") ? $code : "ERR_VALIDATION"}
