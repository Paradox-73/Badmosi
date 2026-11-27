class_name Journal
extends Node2D
## The quest log and the Badmosi meter, on two tabs. Opened with Q (BACK on a
## pad) on campus, or from the pause menu. Left/right switch tabs, up/down pick
## a quest, J pins it to the HUD tracker, K closes. Mouse and taps work too.

signal closed

const TABS := ["QUESTS", "METER"]

var tab := 0
var sel := 0
var _t := 0.0


func _ready() -> void:
	z_index = 60
	process_mode = Node.PROCESS_MODE_ALWAYS


## Quests to list: active first, then done, then failed. Ones not started stay hidden.
func _list() -> Array:
	var out := []
	for st in ["active", "done", "failed"]:
		for id in Quests.DATA:
			if Quests.state(id) == st:
				out.append(id)
	return out


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _t < 0.15:
		return
	var n := _list().size()
	if Input.is_action_just_pressed("left") or Input.is_action_just_pressed("right"):
		tab = 1 - tab
		Audio.play("move", 0.0)
	elif tab == 0 and n > 0 and Input.is_action_just_pressed("up"):
		sel = (sel + n - 1) % n
		Audio.play("move", 0.0)
	elif tab == 0 and n > 0 and Input.is_action_just_pressed("down"):
		sel = (sel + 1) % n
		Audio.play("move", 0.0)
	elif tab == 0 and n > 0 and Input.is_action_just_pressed("accept"):
		_pin()
	elif Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("quests") or Input.is_action_just_pressed("pause"):
		Audio.play("back", 0.0)
		_close()


func _pin() -> void:
	var id: String = _list()[sel]
	if Quests.state(id) == "active":
		Game.flags["pinned"] = id
		Audio.play("select", 0.0)
	else:
		Audio.play("wrong", 0.0)


func _close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(e: InputEvent) -> void:
	var press: bool = (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed)
	if not press:
		return
	var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position
	get_viewport().set_input_as_handled()
	for i in TABS.size():
		if Rect2(110 + i * 100, 4, 80, 12).has_point(p):
			tab = i
			return
	if Rect2(Px.W - 60, Px.H - 14, 56, 12).has_point(p):
		_close()
		return
	if tab == 0:
		var i2 := int((p.y - 24) / 11)
		if p.x < 150 and p.y >= 24 and i2 < _list().size():
			if sel == i2:
				_pin()
			sel = i2


func _draw() -> void:
	draw_rect(Rect2(0, 0, Px.W, Px.H), Color(Px.C.ink, 0.92))
	for i in TABS.size():
		var on := i == tab
		var r := Rect2(110 + i * 100, 4, 80, 12)
		draw_rect(r, Px.C.plum if on else Px.C.night)
		Px.text_c(self, TABS[i], r.get_center().x, 6, Px.C.gold if on else Px.C.steel)
	Px.text(self, "< >", Vector2(296, 6), Px.C.slate)
	if tab == 0:
		_draw_quests()
	else:
		_draw_meter()
	Px.text(self, "K: CLOSE", Vector2(Px.W - 54, Px.H - 12), Px.C.steel)


func _draw_quests() -> void:
	var list := _list()
	var pin := Quests.pinned()
	if list.is_empty():
		Px.text_c(self, "NO QUESTS YET. TALK TO THE GANG ON CAMPUS.", Px.W / 2.0, 80, Px.C.mist)
		Px.text_c(self, "A GOLD ! OVER SOMEONE MEANS THEY HAVE A JOB FOR YOU.", Px.W / 2.0, 94, Px.C.steel)
		return
	sel = clampi(sel, 0, list.size() - 1)
	Px.panel(self, Rect2(4, 20, 148, Px.H - 38), Px.C.night, Px.C.slate)
	for i in list.size():
		var id: String = list[i]
		var st := Quests.state(id)
		var y := 24 + i * 11
		if i == sel:
			draw_rect(Rect2(6, y - 1, 144, 10), Px.C.plum)
		var col: Color = {"active": Px.C.white, "done": Px.C.lime, "failed": Px.C.red}[st]
		var mark: String = "*" if id == pin else {"active": " ", "done": "+", "failed": "x"}[st]
		Px.text(self, mark + " " + _cut(Quests.DATA[id].name, 22), Vector2(8, y), col)
	var id2: String = list[sel]
	var q: Dictionary = Quests.DATA[id2]
	var x := 160.0
	var y2 := 22.0
	Px.text(self, q.name, Vector2(x, y2), Px.C.gold)
	y2 += 10
	var st2 := Quests.state(id2)
	var line := "FROM %s   %s" % [Roster.get_char(q.giver).name, st2.to_upper()]
	var tl := Quests.time_left(id2)
	if tl >= 0.0:
		line += "   %d:%02d LEFT" % [int(tl) / 60, int(tl) % 60]
	Px.text(self, line, Vector2(x, y2), {"active": Px.C.cyan, "done": Px.C.lime, "failed": Px.C.red}[st2])
	y2 += 12
	for l in DialogueBox.wrap_text(q.desc, 36):
		Px.text(self, l, Vector2(x, y2), Px.C.mist)
		y2 += 9
	y2 += 4
	var cur := Quests.step(id2)
	for i in q.steps.size():
		var s: Dictionary = q.steps[i]
		var done: bool = st2 == "done" or i < cur
		var pr := Quests.progress(id2, i)
		var txt: String = ("[X] " if done else "[ ] ") + s.text
		if pr[1] > 1 and not done:
			txt += " %d/%d" % pr
		Px.text(self, _cut(txt, 36), Vector2(x, y2), Px.C.lime if done else (Px.C.white if i == cur and st2 == "active" else Px.C.slate))
		y2 += 10
	y2 += 2
	Px.text(self, _cut("REWARD: " + _reward(q.get("reward", {})), 36), Vector2(x, y2), Px.C.gold)
	if st2 == "active":
		Px.text(self, "J: PIN TO HUD" if id2 != pin else "PINNED TO HUD", Vector2(x, Px.H - 12), Px.C.steel)


func _reward(r: Dictionary) -> String:
	var parts := []
	if r.has("bp"):
		parts.append("%d BP" % r.bp)
	for k in ["good", "helpful", "fun"]:
		if r.has(k):
			parts.append("%+d %s" % [r[k], k.to_upper()])
	if r.has("hype"):
		parts.append("+%d HYPE" % r.hype)
	return ", ".join(parts) if not parts.is_empty() else "THEIR RESPECT"


func _cut(s: String, n: int) -> String:
	return s if s.length() <= n else s.substr(0, n - 2) + ".."


func _draw_meter() -> void:
	var y := 22.0
	Px.text(self, "TALKS AND QUESTS MOVE IT. LOW BELOW 30, HIGH AT 70+.", Vector2(10, y), Px.C.steel)
	y += 14
	for part in Meter.PARTS:
		var v := Meter.value(part)
		var lvl := Meter.level(part)
		var col: Color = [Px.C.red, Px.C.gold, Px.C.lime][lvl + 1]
		Px.text(self, Meter.NAMES[part], Vector2(10, y), Px.C.white)
		Px.bar(self, Rect2(66, y + 1, 102, 7), v / 100.0, col)
		Px.text(self, "%d %s" % [v, Meter.level_name(part)], Vector2(174, y), col)
		y += 10
		Px.text(self, "HIGH: " + Meter.EFFECTS[part].high, Vector2(18, y), Px.C.lime if lvl == 1 else Px.C.slate)
		y += 9
		Px.text(self, "LOW:  " + Meter.EFFECTS[part].low, Vector2(18, y), Px.C.red if lvl == -1 else Px.C.slate)
		y += 13
