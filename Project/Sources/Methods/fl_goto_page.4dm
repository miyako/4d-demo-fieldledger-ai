//%attributes = {"invisible":true}
#DECLARE($page : Integer)
var $title : Text:="FieldLedger — Clearbrook Environmental"
ARRAY LONGINT($windows; 0)
WINDOW LIST($windows)
var $i : Integer
var $win : Integer
For ($i; 1; Size of array($windows))
	$win:=$windows{$i}
	If (Get window title($win)=$title)
		CALL FORM($win; Formula(Form.navigate($page)))
		return 
	End if 
End for 
fl_start
