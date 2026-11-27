class_name Circulars
## The Admin's circulars, pinned up around campus (see data/lore.md, "The
## circulars before 404"). The hub places a notice at each "spot" and calls
## Circulars.open(id) when the player walks up and presses J. Reading one sets
## Game.flags "read_circular" and "read_circular_<no>", which unlock Codex entries.

## Where each notice hangs: a place name the hub maps to a tile.
const DATA := {
	"c101": {"no": 101, "spot": "bhaskara_fridge", "title": "LATE NIGHT BEVERAGES",
		"lines": ["CHAI AFTER 10 PM IS HEREBY BANNED,", "FOR BETTER SLEEP HYGIENE.", "", "THE CANTEEN WILL COMPLY."],
		"note": "SOMEONE HAS DRAWN A CHAI CUP ON IT. THE CANTEEN DID NOT COMPLY."},
	"c202": {"no": 202, "spot": "mph_notice", "title": "CLUB ROOM BOOKINGS",
		"lines": ["CLUB ROOMS MUST BE BOOKED", "404 DAYS IN ADVANCE.", "", "BOOKINGS OPEN ON THE 31ST OF FEBRUARY."],
		"note": "THREE CLUBS HAVE ALREADY BOOKED THE 31ST OF FEBRUARY."},
	"c303": {"no": 303, "spot": "ramanujan_lobby", "title": "LOGGING OF FUN",
		"lines": ["ALL FUN MUST BE LOGGED IN TRIPLICATE,", "SIGNED BY A STUDENT WHO WAS", "NOT HAVING FUN.", "", "UNLOGGED FUN COUNTS AS LOITERING."],
		"note": "THE SIGNATURE BOX SAYS: KUNAL. HE BACKED OUT OF SIGNING."},
	"c403": {"no": 403, "spot": "v121_door", "title": "GATHERINGS",
		"lines": ["GATHERINGS OF MORE THAN THREE", "STUDENTS ARE FORBIDDEN,", "INCLUDING IN YOUR OWN ROOM.", "", "POKER NIGHTS COUNT AS GATHERINGS."],
		"note": "PINNED TO THE V121 DOOR. TWENTY-TWO NAMES ARE SCRIBBLED UNDER IT."},
	"c404": {"no": 404, "spot": "aryabhatta_reception", "title": "STUDENT ACTIVITIES",
		"lines": ["FUN IS PENDING APPROVAL.", "", "EVERY CLUB NOW ANSWERS TO THE ADMIN.", "SIGN THE ACKNOWLEDGEMENT BELOW."],
		"note": "THE ACKNOWLEDGEMENT HAS EVERY CLUB HEAD'S SIGNATURE. NOT ONE FROM V121."},
	"c405": {"no": 405, "spot": "main_gate", "title": "LOCKDOWN",
		"lines": ["THE CAMPUS IS LOCKED DOWN", "FOR YOUR SAFETY.", "", "LIFTS, LIGHTS, CEILINGS AND WIFI", "MAY FAIL. THIS IS ALSO FOR YOUR SAFETY."],
		"note": "THE STAMP SAYS APPROVED. THE ADMIN APPROVED ITSELF AGAIN."},
}


static func get_circular(id: String) -> Dictionary:
	return DATA.get(id, {})


## Ids of the circulars that hang at a spot.
static func at(spot: String) -> Array:
	return DATA.keys().filter(func(id): return DATA[id].spot == spot)


## Opens the reader over the current screen. Returns it: connect to its
## "closed" signal to give the player control back.
static func open(id: String) -> Node:
	var c := get_circular(id)
	if c.is_empty() or Game.main == null:
		return null
	Game.flags["read_circular"] = true
	Game.flags["read_circular_%d" % c.no] = true
	var v := CircularView.new()
	v.circ = c
	Game.main.ui.add_child(v)
	return v


## A circular on a notice board: the Admin's letterhead, the text, the stamp,
## and what someone has scribbled on it. J, K or a tap puts it back.
class CircularView extends Node2D:
	signal closed
	var circ := {}
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _unhandled_input(e: InputEvent) -> void:
		if t < 0.3:
			return
		if e.is_action_pressed("accept") or e.is_action_pressed("cancel") or (e is InputEventMouseButton and e.pressed):
			get_viewport().set_input_as_handled()
			Audio.play("back", 0.0)
			closed.emit()
			queue_free()

	func _draw() -> void:
		draw_rect(Rect2(0, 0, Px.W, Px.H), Color(Px.C.dark, 0.7))
		var paper := Rect2(62, 14, 260, 172)
		draw_rect(paper.grow(1), Px.C.dark)
		draw_rect(paper, Color("efe3c2"))
		draw_rect(Rect2(paper.position.x + paper.size.x / 2.0 - 2, paper.position.y - 3, 4, 4), Px.C.red)   # the pin
		var x := paper.position.x + 10
		Px.text(self, "OFFICE OF THE ADMIN", Vector2(x, paper.position.y + 8), Px.C.navy, 8, false, true)
		Px.text(self, "CIRCULAR NO. %d" % circ.no, Vector2(x, paper.position.y + 20), Px.C.ink, 8, false, true)
		Px.text(self, "RE: " + circ.title, Vector2(x, paper.position.y + 31), Px.C.ink, 8, false, true)
		draw_rect(Rect2(x, paper.position.y + 42, paper.size.x - 20, 1), Px.C.slate)
		var y := paper.position.y + 48
		for l in circ.lines:
			Px.text(self, l, Vector2(x, y), Px.C.ink, 8, false, true)
			y += 10
		var stamp := Vector2(paper.end.x - 84, paper.position.y + 8)
		draw_rect(Rect2(stamp, Vector2(74, 14)), Px.C.red)
		draw_rect(Rect2(stamp + Vector2(1, 1), Vector2(72, 12)), Color("efe3c2"))
		Px.text(self, "APPROVED", stamp + Vector2(13, 3), Px.C.red, 8, false, true)
		var ny := paper.end.y - 26
		for l in UiChrome.wrap(circ.note, 40):
			Px.text(self, l, Vector2(x, ny), Px.C.blue, 8, false, true)
			ny += 10
		Px.text_c(self, "J: PUT IT BACK", Px.W / 2.0, Px.H - 22, Px.C.steel)
