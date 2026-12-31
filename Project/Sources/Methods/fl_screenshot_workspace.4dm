//%attributes = {"invisible":true}
// Runtime screenshot helper specifically for FieldLedger workspace.
// Usage: 4D --project Project/FieldLedger.4DProject --skip-onstartup --startup-method fl_screenshot_workspace --user-param "Page:/PACKAGE/docs/screenshots/out.png[:dark|:light]"
// (Do NOT pass --headless; full 4D GUI is required for DIALOG + CALL FORM + FORM SCREENSHOT.)

var $userParamValue : Text
var $unused : Real
$unused:=Get database parameter(User param value; $userParamValue)

var $params : Collection
$params:=Split string($userParamValue; ":")

If ($params.length<2)
	QUIT 4D
	return 
End if 

var $formPage : Integer
$formPage:=Num($params[0])
If ($formPage<1)
	$formPage:=1
End if 

var $colorScheme : Text
$colorScheme:=""
var $lastToken : Text
$lastToken:=Lowercase(String($params[$params.length-1]))
var $screenshotPath : Text
If ($params.length>=3) && (($lastToken="dark") || ($lastToken="light"))
	$colorScheme:=$lastToken
	$screenshotPath:=$params.slice(1; $params.length-1).join(":")
Else 
	$screenshotPath:=$params.slice(1).join(":")
End if 

If ($colorScheme="dark") || ($colorScheme="light")
	SET APPLICATION COLOR SCHEME($colorScheme)
End if 

var $ctrl : cs.FL_WorkspaceController
$ctrl:=cs.FL_WorkspaceController.new()
$ctrl.__page:=$formPage
$ctrl.__screenshotPath:=$screenshotPath
$ctrl.__colorScheme:=$colorScheme

var $window : Integer
$window:=Open form window("FieldLedger"; Plain form window; Horizontally centered; Vertically centered)
SET WINDOW TITLE("FieldLedger — Clearbrook Environmental"; $window)
DIALOG("FieldLedger"; $ctrl; *)

CALL FORM($window; Formula(goto_page_then_screenshot))
