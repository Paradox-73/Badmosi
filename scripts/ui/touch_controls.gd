class_name TouchControls
extends CanvasLayer
## On-screen controls for phones, drawn over the whole window (black bars
## included). A stick appears where the left thumb lands; the buttons press
## the same input actions as the keyboard keys J, K, L, I, F and Esc, so every
## screen, menu and minigame works unchanged. A tap that misses every control
## becomes a mouse click, so menu rows and minigame targets can be tapped.
## Shown from the first touch, hidden again on a key or pad press.

const STICK_R := 26.0    # stick travel, in overlay pixels
const DEAD := 0.4        # fraction of STICK_R before a direction is pressed
const TAP_SEC := 0.35
const TAP_MOVE := 6.0    # overlay pixels a tap may drift and still be a tap
const MIN_CSS := 44.0    # the smallest button is at least this many CSS pixels
const SMALLEST := 28.0   # the smallest button's size, in overlay pixels
const DIRS := {"left": Vector2.LEFT, "right": Vector2.RIGHT, "up": Vector2.UP, "down": Vector2.DOWN}

## id -> label, the actions it holds, its corner of the window (0..1), its
## offset from that corner in overlay pixels, its radius, and its captions
## (screen name -> caption, "" for every other screen).
const BUTTONS := {
	"a": {"label": "A", "actions": ["attack", "accept"], "corner": Vector2(1, 1), "off": Vector2(-36, -36), "r": 18.0, "cap": {"": "HIT/OK"}},
	"b": {"label": "B", "actions": ["dodge", "cancel"], "corner": Vector2(1, 1), "off": Vector2(-78, -20), "r": 14.0, "cap": {"": "DASH"}},
	"c": {"label": "C", "actions": ["special"], "corner": Vector2(1, 1), "off": Vector2(-20, -82), "r": 14.0, "cap": {"": "SPECIAL", "hub": "PHONE"}},
	"d": {"label": "D", "actions": ["switch"], "corner": Vector2(1, 1), "off": Vector2(-64, -66), "r": 14.0, "cap": {"": "SWITCH", "hub": "MAP"}},
	"flip": {"label": "FLIP", "actions": ["fit"], "corner": Vector2(1, 1), "off": Vector2(-116, -20), "r": 15.0, "cap": {"": "HOLD"}},
	"pause": {"label": "II", "actions": ["pause"], "corner": Vector2(1, 0), "off": Vector2(-18, 18), "r": 14.0, "cap": {}},
}

var unit := 1.0                 # window pixels per overlay pixel
var win := Vector2(384, 216)    # window size in window pixels
var fingers := {}               # touch index -> {kind: "button"|"stick"|"tap"|"block", id, start, pos, t0}
var held := {}                  # button id -> touch index holding it
var dirs := {}                  # direction action -> true while the stick holds it
var stick_finger := -1
var _draw_node := Node2D.new()
var _screen := ""
var _shown := false
var _portrait := false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_draw_node.draw.connect(_draw_overlay)
	add_child(_draw_node)
	get_tree().root.size_changed.connect(_relayout)
	_relayout()


func _relayout() -> void:
	var size := Vector2(get_tree().root.size)
	layout(size, unit_for(size, DisplayServer.screen_get_scale() if OS.has_feature("web") else 0.0))


## Window pixels per overlay pixel: the game's own pixel scale, raised when
## needed so the smallest button is MIN_CSS CSS pixels on a screen with this
## many window pixels per CSS pixel (dpr; 0 skips the check, off the web).
static func unit_for(size: Vector2, dpr: float) -> float:
	var k := maxf(1.0, minf(floorf(size.x / 384.0), floorf(size.y / 216.0)))
	return maxf(k, ceilf(MIN_CSS * dpr / SMALLEST))


## Sets the window size and scale. Tests call it with a phone's numbers.
func layout(size: Vector2, k: float) -> void:
	win = size
	unit = k
	_draw_node.scale = Vector2(k, k)
	_draw_node.queue_redraw()


## Centre of a button, in window pixels.
func button_pos(id: String) -> Vector2:
	var b: Dictionary = BUTTONS[id]
	return b.corner * win + b.off * unit


func _button_at(p: Vector2) -> String:
	for id in BUTTONS:
		if p.distance_to(button_pos(id)) <= (BUTTONS[id].r + 4.0) * unit:
			return id
	return ""


func shown() -> bool:
	return Game.touch or Game.touch_forced


func _process(_d: float) -> void:
	var s: String = Game.main.screen_name if Game.main else ""
	var portrait := win.y > win.x
	if s != _screen or shown() != _shown or portrait != _portrait:
		_screen = s
		_shown = shown()
		_portrait = portrait
		if not _shown:
			_release_all()
		_draw_node.queue_redraw()


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
		handle(e)


## Turns one touch event into action presses, stick moves or a tap.
func handle(e: InputEvent) -> void:
	if not Game.touch:
		Game.touch = true
		Analytics.touched = true
	if e is InputEventScreenDrag:
		var f: Dictionary = fingers.get(e.index, {})
		if f.is_empty():
			return
		f.pos = e.position
		if f.kind == "tap" and f.pos.distance_to(f.start) > TAP_MOVE * unit and stick_finger < 0 and f.start.x < win.x * 0.5:
			f.kind = "stick"
			stick_finger = e.index
		if f.kind == "stick":
			_stick(f)
		_draw_node.queue_redraw()
		return
	if e.pressed:
		var f2 := {"kind": "tap", "id": "", "start": e.position, "pos": e.position, "t0": Time.get_ticks_msec()}
		if win.y > win.x:
			f2.kind = "block"   # portrait: the rotate notice covers everything
		else:
			var id := _button_at(e.position)
			if id != "" and not held.has(id):
				f2.kind = "button"
				f2.id = id
				held[id] = e.index
				for a in BUTTONS[id].actions:
					_send(a, true)
		fingers[e.index] = f2
	else:
		var f3: Dictionary = fingers.get(e.index, {})
		fingers.erase(e.index)
		if f3.is_empty():
			return
		match f3.kind:
			"button":
				held.erase(f3.id)
				for a in BUTTONS[f3.id].actions:
					_send(a, false)
			"stick":
				stick_finger = -1
				for a in dirs.keys():
					_send(a, false)
				dirs.clear()
			"tap":
				if Time.get_ticks_msec() - int(f3.t0) <= TAP_SEC * 1000.0:
					_click(f3.start)
	_draw_node.queue_redraw()


func _stick(f: Dictionary) -> void:
	var v: Vector2 = (f.pos - f.start) / (STICK_R * unit)
	for a in DIRS:
		var on: bool = v.dot(DIRS[a]) > DEAD
		if on != dirs.has(a):
			_send(a, on)
			if on:
				dirs[a] = true
			else:
				dirs.erase(a)


## Presses or releases an action the way a key does, so both polling
## (is_action_pressed) and event code (_unhandled_input) see it.
func _send(action: String, pressed: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	ev.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(ev)


## A tap on nothing is a left click there: menus and minigames take mouse clicks.
func _click(p: Vector2) -> void:
	var mv := InputEventMouseMotion.new()
	mv.position = p
	mv.global_position = p
	Input.parse_input_event(mv)
	for down in [true, false]:
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.pressed = down
		mb.position = p
		mb.global_position = p
		Input.parse_input_event(mb)


func _release_all() -> void:
	for id in held:
		for a in BUTTONS[id].actions:
			_send(a, false)
	for a in dirs:
		_send(a, false)
	held.clear()
	dirs.clear()
	fingers.clear()
	stick_finger = -1


# ---------------------------------------------------------------- drawing (overlay pixels)

func _draw_overlay() -> void:
	if not _shown:
		return
	var size := win / unit
	if win.y > win.x:
		_draw_rotate(size)
		return
	for id in BUTTONS:
		var b: Dictionary = BUTTONS[id]
		var c: Vector2 = (b.corner * win / unit + b.off).round()
		var on := held.has(id)
		if id == "flip":
			var r := Rect2(c - Vector2(20, 14), Vector2(40, 28))
			_draw_node.draw_rect(r, Color(Px.C.dark, 0.7))
			_draw_node.draw_rect(r.grow(-1), Color(Px.C.red if on else Px.C.maroon, 0.75))
			_draw_node.draw_rect(r.grow(-3), Color(Px.C.night, 0.0 if on else 0.35))
		else:
			_disc(c, b.r, Color(Px.C.dark, 0.7))
			_disc(c, b.r - 1, Color(Px.C.mist if on else Px.C.slate, 0.6))
			_disc(c, b.r - 3, Color(Px.C.plum if on else Px.C.night, 0.6))
		Px.text_c(_draw_node, b.label, c.x, c.y - 4, Px.C.gold if not on else Px.C.white, 8, true, true)
		var cap: String = b.cap.get(_screen, b.cap.get("", ""))
		if cap != "":
			Px.text_c(_draw_node, cap, c.x, c.y + b.r + 1, Color(Px.C.white, 0.8), 8, true, true)
	if stick_finger >= 0 and fingers.has(stick_finger):
		var f: Dictionary = fingers[stick_finger]
		var base: Vector2 = (f.start / unit).round()
		var knob: Vector2 = base + ((f.pos - f.start) / unit).limit_length(STICK_R)
		_disc(base, STICK_R + 4, Color(Px.C.dark, 0.35))
		_disc(base, STICK_R + 2, Color(Px.C.slate, 0.3))
		_disc(knob.round(), 10, Color(Px.C.dark, 0.8))
		_disc(knob.round(), 9, Color(Px.C.gold, 0.8))
	else:
		Px.text(_draw_node, "STICK", Vector2(10, size.y - 14), Color(Px.C.steel, 0.6), 8, true, true)


## A filled pixel circle: one rect per row, so its edge is stepped like a sprite.
func _disc(c: Vector2, r: float, col: Color) -> void:
	var ri := int(r)
	for y in range(-ri, ri + 1):
		var hw := floorf(sqrt(float(ri * ri - y * y)))
		_draw_node.draw_rect(Rect2(c.x - hw, c.y + y, hw * 2 + 1, 1), col)


func _draw_rotate(size: Vector2) -> void:
	_draw_node.draw_rect(Rect2(Vector2.ZERO, size), Px.C.ink)
	var c := (size / 2.0).round()
	# A phone on its side, and the turn arrow.
	_draw_node.draw_rect(Rect2(c + Vector2(-12, -46), Vector2(24, 40)), Px.C.steel)
	_draw_node.draw_rect(Rect2(c + Vector2(-10, -43), Vector2(20, 32)), Px.C.blue)
	_draw_node.draw_rect(Rect2(c + Vector2(20, -32), Vector2(40, 24)), Px.C.gold)
	_draw_node.draw_rect(Rect2(c + Vector2(23, -30), Vector2(32, 20)), Px.C.night)
	_draw_node.draw_rect(Rect2(c + Vector2(4, -54), Vector2(30, 2)), Px.C.lime)
	_draw_node.draw_rect(Rect2(c + Vector2(32, -56), Vector2(2, 8)), Px.C.lime)
	Px.text_c(_draw_node, "ROTATE YOUR PHONE", c.x, c.y + 6, Px.C.gold, 8, true, true)
	Px.text_c(_draw_node, "BADMOSI PLAYS SIDEWAYS", c.x, c.y + 18, Px.C.steel, 8, true, true)
