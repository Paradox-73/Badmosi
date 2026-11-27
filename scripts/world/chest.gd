class_name CampusChest
extends Node2D
## A chest on the campus lawns (see Chests). Walk into it to open it.

const LOOKS := {
	"box": {"body": "tan", "band": "brown", "lock": "brown"},
	"trunk": {"body": "brown", "band": "steel", "lock": "gold"},
	"locker": {"body": "gold", "band": "orange", "lock": "white"},
	"drop": {"body": "violet", "band": "gold", "lock": "gold"},
}

var kind := "box"
var cell := Vector2i.ZERO
var opened := false
var cd := 0.0            # seconds before walking into it asks again
var tt := 0.0


func _process(delta: float) -> void:
	tt += delta
	cd = maxf(0.0, cd - delta)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-7, -1, 14, 2), Color(Px.C.dark, 0.4))
	paint(self, Vector2(0, -1), kind, opened, 1, tt)
	var cost := int(Chests.KINDS[kind].cost)
	if not opened and cost > 0:
		Px.text_c(self, "%d BP" % cost, 0, -22, Px.C.gold)


## Draws a chest standing on pos (bottom centre), s game pixels per chest pixel.
## A shut chest sparkles; an open one shows its lid up and the dark inside.
static func paint(ci: CanvasItem, pos: Vector2, kind: String, open: bool, s: int, t: float) -> void:
	var l: Dictionary = LOOKS[kind]
	var body := Px.col(l.body)
	var band := Px.col(l.band)
	var o := pos + Vector2(-6 * s, -10 * s)
	var r := func(x: int, y: int, w: int, h: int, c: Color): ci.draw_rect(Rect2(o + Vector2(x, y) * s, Vector2(w, h) * s), c)
	r.call(0, 4, 12, 6, Px.C.dark)
	r.call(1, 5, 10, 4, body)
	r.call(1, 7, 10, 1, band)
	if open:
		r.call(1, 4, 10, 1, Px.C.ink)
		r.call(0, 0, 12, 4, Px.C.dark)
		r.call(1, 1, 10, 2, body.darkened(0.2))
	else:
		r.call(0, 1, 12, 4, Px.C.dark)
		r.call(1, 2, 10, 2, body.lightened(0.1))
		r.call(5, 4, 2, 3, Px.col(l.lock))
		if int(t * 2.0) % 3 == 0:
			r.call(10, 0, 1, 1, Px.C.white)
