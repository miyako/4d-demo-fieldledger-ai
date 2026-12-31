//%attributes = {}
var $prefsSvc : cs.FL_PrefsService:=cs.FL_PrefsService.new()
var $p : Object:=$prefsSvc.load()
$p.appearanceDropdown:={values: New collection("system"; "light"; "dark"); index: 0; currentValue: String($p.appearance)}
If (String($p.appearance)="light")
	$p.appearanceDropdown.index:=1
End if 
If (String($p.appearance)="dark")
	$p.appearanceDropdown.index:=2
End if 
$p.themeDropdown:={values: New collection("Clearbrook Mineral"; "Limestone Field"; "Slate Pine"); index: 0; currentValue: String($p.themeName)}
If (String($p.themeName)="Limestone Field")
	$p.themeDropdown.index:=1
End if 
If (String($p.themeName)="Slate Pine")
	$p.themeDropdown.index:=2
End if 
$p.densityDropdown:={values: New collection("comfortable"; "compact"); index: (String($p.density)="compact") ? 1 : 0; currentValue: String($p.density)}
var $win : Integer:=Open form window("Preferences"; Movable form dialog box; Horizontally centered; Vertically centered)
SET WINDOW TITLE("FieldLedger Preferences"; $win)
DIALOG("Preferences"; $p)
CLOSE WINDOW($win)
If (OK=1)
	$p.appearance:=String($p.appearanceDropdown.currentValue)
	$p.themeName:=String($p.themeDropdown.currentValue)
	$p.density:=String($p.densityDropdown.currentValue)
	$prefsSvc.save($p)
End if 
