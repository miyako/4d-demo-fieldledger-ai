var $data : Object
$data:=fl_get_print_payload()
var $k : Text
For each ($k; $data)
	Form[$k]:=$data[$k]
End for each 
