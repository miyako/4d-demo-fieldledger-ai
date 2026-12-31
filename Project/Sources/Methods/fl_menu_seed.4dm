//%attributes = {}
var $res : Object:=cs.FL_SeedService.new().seedAll()
ALERT(Bool($res.skipped) ? "Demo dataset is already seeded." : "Deterministic demo dataset seeded successfully.")
