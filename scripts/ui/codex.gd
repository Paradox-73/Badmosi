extends Node2D
## The Codex: every lore entry from data/lore.md (see Lore). Locked entries
## show as ???. Up and down pick an entry, J reads it; while reading, up and
## down scroll, left and right turn to the next open entry, K goes back.

const ROWS := 13        # list rows on screen
const ROW_H := 11
const LIST_Y := 40
const WRAP := 58        # body characters per line: 58 x 6 px inside the 360 px panel
const BODY_ROWS := 12

var entries: Array = []
var sel := 0
var top := 0             # first list row on screen
var reading := false
var lines: Array = []    # the open entry's body, wrapped
var scroll := 0
var t := 0.0


func _ready() -> void:
	Lore.record()
	entries = Lore.entries()


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func open_count() -> int:
	return entries.filter(func(e): return Lore.unlocked(e.id)).size()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_tap(get_global_transform_with_canvas().affine_inverse() * e.position)
	elif reading:
		if e.is_action_pressed("up"):
			scroll = maxi(0, scroll - 1)
		elif e.is_action_pressed("down"):
			scroll = clampi(scroll + 1, 0, maxi(0, lines.size() - BODY_ROWS))
		elif e.is_action_pressed("left"):
			_turn(-1)
		elif e.is_action_pressed("right"):
			_turn(1)
		elif e.is_action_pressed("accept") or e.is_action_pressed("cancel") or e.is_action_pressed("pause"):
			reading = false
			Audio.play("back", 0.0)
		else:
			return
	else:
		if e.is_action_pressed("up"):
			_pick(sel - 1)
		elif e.is_action_pressed("down"):
			_pick(sel + 1)
		elif e.is_action_pressed("accept"):
			_open()
		elif e.is_action_pressed("cancel") or e.is_action_pressed("pause"):
			Audio.play("back", 0.0)
			Game.goto("menu")
		else:
			return
	get_viewport().set_input_as_handled()


func _tap(p: Vector2) -> void:
	if reading:
		reading = false
		return
	var row := int(floorf((p.y - LIST_Y) / ROW_H))
	if row >= 0 and row < ROWS and top + row < entries.size():
		_pick(top + row)
		_open()


func _pick(i: int) -> void:
	sel = wrapi(i, 0, entries.size())
	top = clampi(top, sel - ROWS + 1, sel)
	Audio.play("move", 0.0)


func _open() -> void:
	if not Lore.unlocked(entries[sel].id):
		Audio.play("wrong", 0.0)
		return
	Audio.play("select", 0.0)
	reading = true
	scroll = 0
	lines = UiChrome.wrap(entries[sel].body, WRAP)


## Turns to the next open entry in direction d.
func _turn(d: int) -> void:
	for n in entries.size():
		var i := wrapi(sel + d * (n + 1), 0, entries.size())
		if Lore.unlocked(entries[i].id):
			sel = i
			top = clampi(top, sel - ROWS + 1, sel)
			_open()
			return


func _draw() -> void:
	UiChrome.header(self, "CODEX")
	var found := "FOUND %d/%d" % [open_count(), entries.size()]
	Px.text(self, found, Vector2(Px.W - 12 - Px.text_w(found), 12), Px.C.steel)
	if reading:
		_draw_entry()
	else:
		_draw_list()


func _draw_list() -> void:
	UiChrome.panel(self, Rect2(12, LIST_Y - 4, Px.W - 24, ROWS * ROW_H + 6))
	for r in mini(ROWS, entries.size() - top):
		var i := top + r
		var y := LIST_Y + r * ROW_H
		var open: bool = Lore.unlocked(entries[i].id)
		if i == sel:
			draw_rect(Rect2(16, y - 1, Px.W - 32, ROW_H - 1), Px.C.plum)
			if int(t * 3.0) % 2 == 0:
				Px.text(self, ">", Vector2(18, y + 1), Px.C.gold)
		Px.text(self, entries[i].title if open else "???", Vector2(28, y + 1), Px.C.white if open else Px.C.slate, 8, true, true)
	if top > 0:
		Px.text(self, "^", Vector2(Px.W - 22, LIST_Y), Px.C.gold)
	if top + ROWS < entries.size():
		Px.text(self, "V", Vector2(Px.W - 22, LIST_Y + (ROWS - 1) * ROW_H), Px.C.gold)
	UiChrome.footer(self, "J: READ   K: BACK   ARROWS: MOVE")


func _draw_entry() -> void:
	UiChrome.panel(self, Rect2(12, 32, Px.W - 24, 164))
	Px.text(self, entries[sel].title, Vector2(18, 37), Px.C.gold, 8, true, true)
	draw_rect(Rect2(18, 47, Px.W - 36, 1), Px.C.slate)
	for r in mini(BODY_ROWS, lines.size() - scroll):
		Px.text(self, lines[scroll + r], Vector2(18, 52 + r * 11), Px.C.white, 8, true, true)
	if scroll + BODY_ROWS < lines.size():
		Px.text(self, "V", Vector2(Px.W - 22, 52 + (BODY_ROWS - 1) * 11), Px.C.gold)
	UiChrome.footer(self, "ARROWS: SCROLL/TURN   K: BACK")
