Class constructor

Function prefsFile() : 4D.File
	// Persist user preferences OUTSIDE business tables (and outside git-tracked Project/Sources).
	var $f : 4D.File
	$f:=File("/DATA/fieldledger_prefs.json")
	If ($f.parent=Null) || Not($f.parent.exists)
		$f:=File("/PACKAGE/userPreferences.fieldledger.json")
	End if 
	return $f

Function defaults() : Object
	return {appearance: "system"; themeName: "Clearbrook Mineral"; accentColor: "#0E6E6B"; density: "comfortable"; defaultPage: 1; showWalkthroughOnStart: False; recentRecords: New collection; lastUpdated: cs.FL_Util.new().nowIso()}

Function load() : Object
	var $f : 4D.File
	var $parsed : Object
	$f:=This.prefsFile()
	If ($f.exists)
		Try
			$parsed:=JSON Parse($f.getText())
			If (Value type($parsed)=Is object)
				var $def : Object
				var $k : Text
				$def:=This.defaults()
				For each ($k; $def)
					If ($parsed[$k]=Null)
						$parsed[$k]:=$def[$k]
					End if 
				End for each 
				return $parsed
			End if 
		Catch
			// Corrupt prefs file falls back cleanly to defaults
		End try
	End if 
	return This.defaults()

Function save($prefs : Object) : Object
	var $util : cs.FL_Util
	var $f : 4D.File
	$util:=cs.FL_Util.new()
	$f:=This.prefsFile()
	$prefs.lastUpdated:=$util.nowIso()
	Try
		If ($f.parent#Null)
			$f.parent.create()
		End if 
		$f.setText(JSON Stringify($prefs; *))
		return $util.ok({path: $f.path; appearance: String($prefs.appearance); themeName: String($prefs.themeName)})
	Catch
		return $util.fail("Failed to persist user preferences."; "ERR_PREFS_SAVE")
	End try

Function addRecent($entityType : Text; $code : Text; $targetPage : Integer) : Object
	var $prefs : Object
	var $list : Collection
	var $filtered : Collection
	var $item : Object
	$prefs:=This.load()
	$list:=($prefs.recentRecords#Null) ? $prefs.recentRecords : New collection
	$filtered:=New collection
	$filtered.push({entityType: $entityType; code: $code; targetPage: $targetPage; visitedAt: cs.FL_Util.new().nowIso()})
	For each ($item; $list)
		If (String($item.code)#$code) && ($filtered.length<12)
			$filtered.push($item)
		End if 
	End for each 
	$prefs.recentRecords:=$filtered
	return This.save($prefs)
