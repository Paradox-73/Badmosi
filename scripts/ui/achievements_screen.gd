extends Node2D
## Every achievement in two columns, unlocked ones in their kind's colour.
## The highlighted one shows how to earn it at the bottom.

const ROWS := 10
const COL_W := 184
const TOP := 38

var ids: Array = Achievements.DATA.keys()
var sel := 0
var t := 0.0


func _ready() -> void:
	Audio.play_music("title")


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _unhandled_input(e: InputEvent) -> void:
	var old := sel
	if e.is_action_pressed("up"):
		sel = (sel - 1 + ids.size()) % ids.size()
	elif e.is_action_pressed("down"):
		sel = (sel + 1) % ids.size()
	elif e.is_action_pressed("left") or e.is_action_pressed("right"):
		var other := sel + ROWS if sel < ROWS else sel - ROWS
		sel = clampi(other, 0, ids.size() - 1)
	elif e.is_action_pressed("cancel") or e.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		Audio.play("back", 0.0)
		Game.goto("menu")
	elif e is InputEventMouseMotion:
		var c := Vector2i(((e.position - Vector2(8, TOP)) / Vector2(COL_W, 12)).floor())
		var i := c.x * ROWS + c.y
		if c.x >= 0 and c.x < 2 and c.y >= 0 and c.y < ROWS and i < ids.size():
			sel = i
	if sel != old:
		Audio.play("move", 0.0)


func _draw() -> void:
	draw_rect(Rect2(0, 0, Px.W, Px.H), Px.C.ink)
	var got := ids.filter(func(i): return Game.achievements.has(i)).size()
	Px.text_c(self, "ACHIEVEMENTS", Px.W / 2.0, 8, Px.C.gold, 16)
	Px.text_c(self, "%d OF %d UNLOCKED" % [got, ids.size()], Px.W / 2.0, 26, Px.C.steel)
	for i in ids.size():
		var a: Dictionary = Achievements.DATA[ids[i]]
		var on: bool = Game.achievements.has(ids[i])
		var pos := Vector2(8 + (i / ROWS) * COL_W, TOP + (i % ROWS) * 12)
		if i == sel:
			draw_rect(Rect2(pos - Vector2(2, 2), Vector2(COL_W - 4, 11)), Px.C.plum)
		# A filled pip for unlocked, a hollow one for locked.
		var kc: Color = Px.col(Achievements.KIND_COLORS[a.kind])
		if on:
			draw_rect(Rect2(pos + Vector2(0, 1), Vector2(5, 5)), kc)
		else:
			draw_rect(Rect2(pos + Vector2(0, 1), Vector2(5, 5)), Px.C.slate, false, 1.0)
		Px.text(self, a.name, pos + Vector2(9, 0), kc if on else Px.C.steel)
	var cur: Dictionary = Achievements.DATA[ids[sel]]
	var r := Rect2(8, Px.H - 42, Px.W - 16, 24)
	Px.panel(self, r, Px.C.night, Px.col(Achievements.KIND_COLORS[cur.kind]))
	Px.text(self, cur.kind.to_upper() + (": UNLOCKED" if Game.achievements.has(ids[sel]) else ": LOCKED"), r.position + Vector2(6, 3), Px.col(Achievements.KIND_COLORS[cur.kind]))
	Px.text(self, cur.line, r.position + Vector2(6, 12), Px.C.white)
	Px.text_c(self, "ARROWS: BROWSE   K: BACK", Px.W / 2.0, Px.H - 11, Px.C.slate)
