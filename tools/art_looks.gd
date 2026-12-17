extends SceneTree
## Prints each roster and club look's art-pack key with whose it is, for
## writing the "chars.map" table of art/pack.json.
## godot --headless --path . --script res://tools/art_looks.gd


var _done := false


func _process(_d: float) -> bool:
	if _done:
		return true
	_done = true
	var px = root.get_node("Px")
	var R = load("res://scripts/data/roster.gd")
	var CL = load("res://scripts/data/clubs.gd")
	for id in R.DATA:
		print("%s\troster:%s" % [px.look_key(R.DATA[id].look), id])
	for id in CL.DATA:
		var d: Dictionary = CL.DATA[id]
		if d.has("head_look"):
			print("%s\thead:%s" % [px.look_key(d.head_look), id])
		if d.has("look"):
			print("%s\tmember:%s" % [px.look_key(d.look), id])
	return true
