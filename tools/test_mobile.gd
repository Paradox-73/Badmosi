extends SceneTree
## Phone controls, loading tips, the Codex and the circulars: the touch overlay
## presses the right actions for touches and drags (multi-touch included), a
## tap on nothing is a click, portrait blocks input, keys hide the overlay;
## every tip and circular fits the screen in the pixel font; Codex rules unlock.
## godot --headless --path . --script res://tools/test_mobile.gd

const WIN := Vector2(1920, 1080)   # a landscape phone's game area, 5 window pixels per game pixel
const BANNED := ["BEER", "VODKA", "WHISKY", "WHISKEY", "RUM", "DARU", "SHARAB", "ALCOHOL", "DRUNK", "WEED",
	"GANJA", "JOINT", "STONED", "CIGARETTE", "DRUG"]

var step := 0
var wait := 0
var fails := 0
var main: Node
var tc
var TC
var Lore
var UiChrome
var Circulars
var clicks: Array = []


func check(cond: bool, name: String) -> void:
	if not cond:
		fails += 1
		print("FAIL ", name)


func touch(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = down
	Input.parse_input_event(e)


func drag(i: int, p: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = p
	Input.parse_input_event(e)


func pressed(actions: Array) -> bool:
	return actions.all(func(a): return Input.is_action_pressed(a))


func none(actions: Array) -> bool:
	return actions.all(func(a): return not Input.is_action_pressed(a))


class ClickSpy extends Node:
	var log: Array
	func _input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			log.append(e.position)


func _process(_d: float) -> bool:
	if wait > 0:
		wait -= 1
		return false
	var G = root.get_node("Game")
	match step:
		0:
			TC = load("res://scripts/ui/touch_controls.gd")
			Lore = load("res://scripts/data/lore.gd")
			UiChrome = load("res://scripts/ui/ui_chrome.gd")
			Circulars = load("res://scripts/data/circulars.gd")
			main = load("res://scenes/main.tscn").instantiate()
			root.add_child(main)
			var spy := ClickSpy.new()
			spy.log = clicks
			root.add_child(spy)
			wait = 3
		1:
			for c in main.get_children():
				if c.get_script() == TC:
					tc = c
			check(tc != null, "main adds the touch overlay")
			G.touch = false
			tc.layout(WIN, 5.0)
			touch(0, tc.button_pos("a"), true)
			wait = 2
		2:
			check(pressed(["attack", "accept"]), "A holds attack and accept")
			check(G.touch and root.get_node("Analytics").touched, "a touch switches prompts to touch and tags analytics web-touch")
			touch(1, Vector2(300, 700), true)
			drag(1, Vector2(300 + 0.8 * TC.STICK_R * 5.0, 700))
			wait = 2
		3:
			check(pressed(["right", "attack"]) and none(["left", "up", "down"]), "stick right while A is held: both at once")
			drag(1, Vector2(300 - 80, 700 - 80))
			wait = 2
		4:
			check(pressed(["left", "up"]) and none(["right", "down"]), "stick up-left presses left and up and lets go of right")
			touch(1, Vector2(220, 620), false)
			touch(0, tc.button_pos("a"), false)
			wait = 2
		5:
			check(none(["left", "up", "right", "down", "attack", "accept"]), "lifting both thumbs releases everything")
			touch(2, tc.button_pos("flip"), true)
			touch(3, tc.button_pos("b"), true)
			touch(4, tc.button_pos("pause"), true)
			wait = 2
		6:
			check(G.fit_held(), "holding FLIP holds the flip-the-table action")
			check(pressed(["dodge", "cancel", "pause"]), "B and II press dodge, cancel and pause")
			for i in [2, 3, 4]:
				touch(i, Vector2.ZERO, false)
			wait = 2
		7:
			check(not G.fit_held() and none(["dodge", "cancel", "pause"]), "letting go releases FLIP, B and II")
			clicks.clear()
			touch(0, Vector2(1200, 300), true)
			touch(0, Vector2(1200, 300), false)
			wait = 2
		8:
			check(clicks.size() == 1 and clicks[0] == Vector2(1200, 300), "a tap on nothing is one click at the tap")
			clicks.clear()
			tc.layout(Vector2(1080, 1920), 5.0)
			touch(0, tc.button_pos("a"), true)
			wait = 2
		9:
			check(none(["attack", "accept"]) and clicks.is_empty(), "portrait: the rotate notice takes every touch")
			touch(0, tc.button_pos("a"), false)
			tc.layout(WIN, 5.0)
			touch(0, tc.button_pos("c"), true)
			wait = 2
		10:
			check(pressed(["special"]), "C holds special")
			var k := InputEventKey.new()
			k.physical_keycode = KEY_J
			k.pressed = true
			Input.parse_input_event(k)
			wait = 3
		11:
			check(not G.touch and not tc.shown(), "a key press hides the overlay")
			check(not Input.is_action_pressed("special"), "hiding the overlay lets go of its buttons")
			var up := InputEventKey.new()
			up.physical_keycode = KEY_J
			Input.parse_input_event(up)
			touch(0, tc.button_pos("c"), false)
			_static_checks(G)
			print("mobile tests: %d problems" % fails)
			quit(1 if fails > 0 else 0)
			return true
	step += 1
	return false


func _static_checks(G) -> void:
	# Art pack (unless --classic-art): every file it names is there.
	var pk: Dictionary = root.get_node("Px").pack
	if not pk.is_empty():
		var c: Dictionary = pk.get("chars", {})
		for sheet in c.get("map", {}).values() + c.get("pool", []):
			check(ResourceLoader.exists(pk.get("root", "res://art/") + c.dir + sheet + c.file), "art sheet " + sheet)
			check(ResourceLoader.exists(pk.get("root", "res://art/") + c.dir + sheet + c.get("face", c.file)), "art face " + sheet)
		for k in pk.get("tiles", {}):
			for spec in pk.tiles[k]:
				check(ResourceLoader.exists("res://art/" + spec[0]), "art tile " + k)
		for k in pk.get("objects", {}):
			check(ResourceLoader.exists("res://art/" + pk.objects[k].spec[0]), "art object " + k)
		for k in pk.get("music", {}):
			check(ResourceLoader.exists("res://art/" + pk.music[k]), "art music " + k)
	# Button sizes on a 844 x 390 CSS phone at 3 window pixels per CSS pixel.
	var u: float = TC.unit_for(Vector2(2532, 1170), 3.0)
	for id in TC.BUTTONS:
		check(TC.BUTTONS[id].r * 2.0 * u / 3.0 >= 44.0, "button %s is at least 44 CSS px" % id)

	# Prompts in each device's glyphs.
	G.pad = false
	G.touch = false
	check(G.hint("J: NEXT") == "J: NEXT", "keyboard prompts stay as written")
	G.touch = true
	check(G.hint("J: NEXT   K: BACK") == "A: NEXT   B: BACK", "touch prompts name A and B")
	check(G.hint("HOLD F TO SAY F") == "HOLD FLIP TO SAY F", "touch prompts name the FLIP button")
	check(G.hint("PRESS ANY KEY TO SKIP") == "TAP TO SKIP", "touch: tap to skip")
	G.pad = true
	check(G.hint("J: NEXT") == "A: NEXT", "pad prompts still use pad buttons")
	G.pad = false
	G.touch = false

	# Tips: enough of them, each fits two lines of the tip panel in every glyph set.
	var Loading = load("res://scripts/ui/loading.gd")
	var tips: Array = Loading.load_tips()
	check(tips.size() >= 60, "at least 60 tips (%d)" % tips.size())
	for tip in tips:
		_fits(tip, Loading.WRAP, Loading.MAX_LINES, "tip")
		_fits(G.touch_text(tip), Loading.WRAP, Loading.MAX_LINES, "tip on touch")
		_fits(G.pad_text(tip), Loading.WRAP, Loading.MAX_LINES, "tip on a pad")
		_clean(tip, "tip")
	var last := ""
	for i in tips.size() + 5:
		var p: String = Loading.pick_tip()
		check(p != last, "no tip twice in a row")
		last = p

	# Codex.
	var entries: Array = Lore.entries()
	check(entries.size() >= 20, "at least 20 Codex entries")
	var ids := {}
	for e in entries:
		check(e.id != "" and not ids.has(e.id), "Codex entry %s has a unique id" % e.title)
		ids[e.id] = true
		check(e.body.length() > 40, "Codex entry %s has a body" % e.id)
		_clean(e.title + " " + e.body.replace(String.chr(10), " "), "codex " + e.id)
		check(UiChrome.wrap(e.body, 58).size() <= 24, "Codex entry %s fits two screens" % e.id)
		for cond in e.rule.split("|"):
			var kv: PackedStringArray = cond.split(":")
			check(kv[0] in ["start", "club", "cards", "flag", "char", "tally"], "Codex %s: known rule %s" % [e.id, cond])
			if kv[0] == "club":
				check(load("res://scripts/data/clubs.gd").DATA.has(kv[1]), "Codex %s: club %s exists" % [e.id, kv[1]])
			if kv[0] == "char":
				check(Roster.DATA.has(kv[1]), "Codex %s: character %s exists" % [e.id, kv[1]])
	for id in load("res://scripts/data/clubs.gd").ORDER + ["sac", "admin"]:
		check(entries.any(func(e): return e.rule.split("|").has("club:" + id)), "club %s has a Codex entry" % id)
	var saved = G.opts.get("codex", [])
	G.opts["codex"] = []
	G.new_run()
	G.character = "kanav"
	check(Lore.unlocked("gang") and not Lore.unlocked("impulse"), "start entries open, club entries locked")
	check(not Lore.unlocked("backout"), "Kunal ka backout is locked at the start")
	G.cards["impulse"] = "straight"
	check(Lore.unlocked("impulse") and Lore.unlocked("brainwash"), "freeing Impulse opens its entry and the first-card entry")
	check("impulse" in Lore.record(), "record keeps newly opened entries")
	G.cards = {}
	check(Lore.unlocked("impulse"), "a recorded entry stays open in the next run")
	G.flags["met_mittal"] = true
	check(Lore.unlocked("backout"), "meeting Mittal opens Kunal ka backout")
	G.flags = {}
	G.character = "mittal"
	check(Lore.unlocked("backout"), "playing as Mittal opens Kunal ka backout")
	G.character = "kanav"
	G.opts["codex"] = saved
	G.save_options()

	# Circulars: each fits the notice, and reading one sets its flags.
	check(Circulars.DATA.size() >= 5, "at least 5 circulars")
	for id in Circulars.DATA:
		var c: Dictionary = Circulars.DATA[id]
		check(c.lines.size() <= 6, "circular %s fits the notice" % id)
		for l in c.lines + [c.title]:
			check(root.get_node("Px").text_w(l) <= 240, "circular %s line fits: %s" % [id, l])
		check(UiChrome.wrap(c.note, 40).size() <= 2, "circular %s note fits" % id)
		_clean(" ".join(c.lines) + " " + c.note, "circular " + id)
		check(not Circulars.at(c.spot).is_empty(), "circular %s has a spot" % id)
	var hub = load("res://scripts/world/hub.gd")
	var spots: Array = hub.NOTICES.values()
	for id in Circulars.DATA:
		check(Circulars.DATA[id].spot in spots, "circular %s is pinned on campus" % id)
	for c in hub.NOTICES:
		var ch: String = hub.MAP[c.y][c.x]
		check(not ch in [".", "p", "g", "j", "k", "v", "q"] and not ch in hub.BUILDINGS and not ch in hub.SHOPS, "notice at %s hangs on a plain wall" % c)
		var open_side := false
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n: Vector2i = c + d
			if n.y >= 0 and n.y < hub.MAP.size() and hub.MAP[n.y][n.x] in [".", "p", "g", "j"]:
				open_side = true
		check(open_side, "notice at %s can be reached" % c)
	var v = Circulars.open("c404")
	check(v != null and G.flags.has("read_circular") and G.flags.has("read_circular_404"), "reading circular 404 sets its flags")
	check(Lore.unlocked("circulars"), "reading a circular opens the circulars entry")
	if v:
		v.queue_free()
	G.flags = {}


func _fits(s: String, wrap: int, max_lines: int, what: String) -> void:
	var lines: Array = UiChrome.wrap(s, wrap)
	check(lines.size() <= max_lines, "%s fits %d lines: %s" % [what, max_lines, s])
	for l in lines:
		check(root.get_node("Px").text_w(l) <= 342, "%s line fits the panel: %s" % [what, l])


## Every character is in the pixel font, and no banned word appears.
func _clean(s: String, what: String) -> void:
	for ch in s:
		if not root.get_node("Px").font.has_char(ch.unicode_at(0)):
			check(false, "%s: the pixel font has no %s" % [what, ch])
			return
	var words := RegEx.create_from_string("[A-Z]+")
	for m in words.search_all(s.to_upper()):
		check(not m.get_string() in BANNED, "%s: no %s" % [what, m.get_string()])
