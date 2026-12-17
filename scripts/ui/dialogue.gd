class_name DialogueBox
extends Node2D
## Portrait, name and at most 3 lines per box. Attack advances; holding it skips.
## Talks with the gang (see Talk) walk a node graph instead of fixed pages: a node
## with options shows 2 to 4 choices above the box, picked with up/down and J, a
## pad, the mouse or a tap.

signal finished

var pages: Array = []   # each: {who, text, look (optional), tex (optional)}
var idx := 0
var shown := 0.0
var hold := 0.0
var _t := 0.0
var npc := ""           # set by talk(): the gang member, and the node graph is used
var node_id := ""
var opts: Array = []    # options on the current node
var osel := 0


static func wrap_text(text: String, max_chars := 46) -> Array:
	var lines := []
	var cur := ""
	for w in text.split(" "):
		if cur.length() + w.length() + 1 > max_chars and cur != "":
			lines.append(cur)
			cur = w
		else:
			cur = w if cur == "" else cur + " " + w
	if cur != "":
		lines.append(cur)
	return lines


## A talk with a gang member, from the node Talk picks for the current run state.
static func talk(who: String) -> DialogueBox:
	var d := DialogueBox.new()
	d.npc = who
	d._open(Talk.enter(who, Talk.start_node(who)))
	return d


func _open(id: String) -> void:
	node_id = id
	pages = [Talk.page(id, npc)]
	idx = 0
	shown = 0.0
	opts = Talk.options(id, npc)
	osel = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _choosing() -> bool:
	return idx < pages.size() and not opts.is_empty() and shown >= pages[idx].text.length()


func _process(delta: float) -> void:
	if Game.main and Game.main.pause_open():
		return
	_t += delta
	if pages.is_empty():
		_end()
		return
	var full: String = pages[idx].text
	shown = minf(shown + delta * 60.0, full.length())
	if Game.autoplay and _t > 0.6 and npc == "":
		_end()
		return
	queue_redraw()
	if _choosing():
		if Input.is_action_just_pressed("up"):
			osel = (osel + opts.size() - 1) % opts.size()
			Audio.play("move", 0.0)
		elif Input.is_action_just_pressed("down"):
			osel = (osel + 1) % opts.size()
			Audio.play("move", 0.0)
		elif Input.is_action_just_pressed("accept"):
			_pick(osel)
		return
	if Input.is_action_pressed("accept") and npc == "":
		hold += delta
		if hold > 0.8:
			_end()
			return
	else:
		hold = 0.0
	if Input.is_action_just_pressed("accept") or (Input.is_action_just_pressed("cancel")):
		_advance()
		return
	if int(shown) % 3 == 1:
		Audio.play("type", 0.2, -10.0)


func _advance() -> void:
	if shown < pages[idx].text.length():
		shown = pages[idx].text.length()
		return
	Audio.play("move", 0.0)
	if npc != "":
		var nxt: String = Talk.NODES.get(node_id, {}).get("next", "")
		if nxt == "":
			_end()
		else:
			_open(Talk.enter(npc, nxt))
		return
	idx += 1
	shown = 0.0
	if idx >= pages.size():
		_end()


func _pick(i: int) -> void:
	Audio.play("select", 0.0)
	var r := Talk.choose(npc, node_id, opts, i)
	if r.next == "":
		_end()
	else:
		_open(r.next)


## Screen rect of option row i.
func _opt_rect(i: int) -> Rect2:
	var h := opts.size() * 11 + 6
	return Rect2(8, Px.H - 54 - h + 3 + i * 11, Px.W - 16, 11)


func _unhandled_input(e: InputEvent) -> void:
	if idx >= pages.size():
		return
	var press: bool = (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed)
	if _choosing() and (press or e is InputEventMouseMotion):
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position
		for i in opts.size():
			if _opt_rect(i).has_point(p):
				osel = i
				if press:
					_pick(i)
				get_viewport().set_input_as_handled()
				return
		return
	if press and not _choosing():
		_advance()
		get_viewport().set_input_as_handled()


func _end() -> void:
	if is_queued_for_deletion():
		return
	finished.emit()
	queue_free()


func _draw() -> void:
	if idx >= pages.size():
		return
	var pg: Dictionary = pages[idx]
	var r := Rect2(8, Px.H - 52, Px.W - 16, 46)
	Px.panel(self, r, Px.C.ink, Px.C.mist)
	var tx := 16.0
	var tex: Texture2D = pg.get("tex")
	var face: Texture2D = Px.portrait(pg.look) if tex == null and pg.has("look") else null
	if tex == null and pg.has("look"):
		tex = Px.char_tex(pg.look, "idle")
	if face:   # art pack portrait, trimmed to the 34 px frame
		draw_texture_rect_region(face, Rect2(14, Px.H - 46, 34, 34), Rect2(2, 2, 34, 34))
		tx = 54.0
	elif tex:
		var pr := Rect2(14, Px.H - 46, 34, 34)
		draw_rect(pr, Px.C.night)
		var s := 2 if tex.get_height() <= 20 else 1
		draw_texture_rect(tex, Rect2(pr.position + Vector2((34 - tex.get_width() * s) / 2.0, 34 - tex.get_height() * s), tex.get_size() * s), false)
		tx = 54.0
	Px.text(self, pg.get("who", ""), Vector2(tx, Px.H - 47), Px.C.gold)
	var lines := wrap_text(pg.text.substr(0, int(shown)), int((Px.W - tx - 20) / 6))
	for i in mini(lines.size(), 3):
		Px.text(self, lines[i], Vector2(tx, Px.H - 35 + i * 10), Px.C.white)
	if _choosing():
		_draw_options()
	elif shown >= pg.text.length() and int(_t * 3.0) % 2 == 0:
		Px.text(self, "J>", Vector2(Px.W - 26, Px.H - 16), Px.C.gold)


func _draw_options() -> void:
	var h := opts.size() * 11 + 6
	Px.panel(self, Rect2(8, Px.H - 54 - h, Px.W - 16, h), Px.C.night, Px.C.gold)
	for i in opts.size():
		var o: Dictionary = opts[i]
		var row := _opt_rect(i)
		if i == osel:
			draw_rect(Rect2(row.position + Vector2(2, 0), row.size - Vector2(4, 1)), Px.C.plum)
			if int(_t * 3.0) % 2 == 0:
				Px.text(self, ">", row.position + Vector2(4, 1), Px.C.gold)
		var tag := "[%s]" % o.tone
		Px.text(self, tag, row.position + Vector2(12, 1), Px.col(Talk.TONES.get(o.tone, "white")))
		Px.text(self, o.text, row.position + Vector2(12 + Px.text_w(tag) + 6, 1), Px.C.white if i == osel else Px.C.mist)
