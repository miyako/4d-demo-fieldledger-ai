If (FORM Event.code=On Selection Change) || (FORM Event.code=On Clicked)
	If (Form.selectedSavedSearch#Null)
		Form.searchQuery:=String(Form.selectedSavedSearch.queryText)
		Form.runSearch()
	End if 
End if 
