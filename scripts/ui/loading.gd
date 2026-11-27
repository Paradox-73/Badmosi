extends Node2D
## The loading screen on boot and before big screen changes (Main.LOADS_BEFORE):
## a pixel progress bar, a gang member jogging along it, and a tip from
## data/tips.txt. It stays at least MIN_SEC, longer for a long tip so it can be
## read; any key, button or tap skips that wait. It also renders the music
## ahead (Audio.prewarm), one loop per frame, and stays until that is done:
## the web build has no threads, and a loop rendered later stalls the game.
## Then it loads the next screen's script, which is just as slow to compile.

const MIN_SEC := 1.2
const MAX_SEC := 3.5
const TIPS_PATH := "res://data/tips.txt"
const WRAP := 57          # characters per tip line: 57 x 6 px fits inside the 360 px tip panel
const MAX_LINES := 2

static var _bag: Array = []   # tips not shown yet this session, so none repeats until all have been

var next := "title"
var next_args := {}
var tip_lines: Array = []
var dur := MIN_SEC
var t := 0.0
var runner := "kanav"
var _done := false
var _work := 1   # music items queued when the screen opened
var _next_loaded := false


func setup(args: Dictionary) -> void:
	next = args.get("next", "title")
	next_args = args.get("args", {})


func _ready() -> void:
	var tip := pick_tip()
	tip_lines = UiChrome.wrap(Game.hint(tip), WRAP)
	dur = clampf(MIN_SEC + tip.length() / 50.0, MIN_SEC, MAX_SEC)
	runner = Roster.ORDER[randi() % Roster.ORDER.size()]
	Audio.prewarm()
	if next in ["hub", "club", "opening"]:
		Audio.prewarm_layers(Game.character)
	if Audio.prewarm_left() > 0:
		Audio.stop_music()   # a song playing over the render stalls would stutter
	_work = maxi(1, Audio.prewarm_left())


## Every tip in data/tips.txt: one per line; blank lines and "#" lines are skipped.
static func load_tips() -> Array:
	var out := []
	var f := FileAccess.open(TIPS_PATH, FileAccess.READ)
	if f == null:
		return out
	for line in f.get_as_text().split("\n"):
		var s := line.strip_edges()
		if s != "" and not s.begins_with("#"):
			out.append(s.to_upper())
	return out


static func pick_tip() -> String:
	if _bag.is_empty():
		_bag = load_tips()
		_bag.shuffle()
	return _bag.pop_back() if not _bag.is_empty() else "LOADING THE BADMOSI."


func _process(delta: float) -> void:
	t += delta
	queue_redraw()
	if Audio.prewarm_left() > 0:
		return
	if not _next_loaded and Game.main:
		Game.main.screen_script(next)
		_next_loaded = true
	elif t >= dur:
		_go()


func _unhandled_input(e: InputEvent) -> void:
	if t < 0.15 or not e.is_pressed() or e.is_echo():
		return
	if e is InputEventKey or e is InputEventJoypadButton or e is InputEventMouseButton or e is InputEventAction:
		get_viewport().set_input_as_handled()
		dur = 0.0   # leaves as soon as the music is ready


func _go() -> void:
	if _done or Game.main == null or Game.main._busy:
		return   # a mosaic still running finishes first; _process retries
	_done = true
	Game.main.mosaic_transition(func(): Game.main._swap(next, next_args))


func _draw() -> void:
	draw_rect(Rect2(0, 0, Px.W, Px.H), Px.C.ink)
	for i in 40:
		if (i + int(t * 4.0)) % 9 != 0:
			draw_rect(Rect2((i * 97) % Px.W, (i * 53) % 90, 1, 1), Px.C.slate if i % 3 else Px.C.mist)
	Px.text_c(self, "BADMOSI", Px.W / 2.0, 30, Px.C.gold, 24)
	# The bar fills fast, then eases, like every real loading bar.
	var eased := 1.0 - pow(1.0 - clampf(t / dur, 0.0, 1.0), 2.0) if dur > 0.0 else 1.0
	var frac := minf(eased, 1.0 - Audio.prewarm_left() / float(_work))
	var bar := Rect2(72, 104, 240, 10)
	Px.bar(self, bar, frac, Px.C.gold)
	for x in range(int(bar.position.x) + 2, int(bar.position.x + 2 + (bar.size.x - 4) * frac), 8):
		draw_rect(Rect2(x, bar.position.y + 2, 4, 2), Px.C.orange)
	var tex := Px.char_tex(Roster.get_char(runner).look, "walk1" if int(t * 8.0) % 2 == 0 else "walk2")
	draw_texture(tex, Vector2(roundi(bar.position.x + bar.size.x * frac - tex.get_width() / 2.0), bar.position.y - tex.get_height() - 1))
	Px.text_c(self, "LOADING %d%%" % int(frac * 100.0), Px.W / 2.0, 118, Px.C.steel)
	var panel := Rect2(12, 140, Px.W - 24, 16 + 11 * MAX_LINES)
	UiChrome.panel(self, panel)
	Px.text(self, "TIP", panel.position + Vector2(2, -10), Px.C.cyan)
	for i in mini(tip_lines.size(), MAX_LINES):
		Px.text(self, tip_lines[i], panel.position + Vector2(6, 5 + i * 11), Px.C.white, 8, true, true)
	UiChrome.footer(self, "PRESS ANY KEY TO SKIP")
