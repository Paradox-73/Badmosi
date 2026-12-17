extends Node
## Run state (Attendance, SDC warnings, Badmosi Points, SEM, club cards), options,
## the input map, and screen changes.

signal detained              # the 3rd SDC warning: the SDC emails your parents
signal sdc_warning(count: int)
signal stats_changed

const SDC_MAX := 3

const SAVE_PATH := "user://save.json"  # the old single save, moved into slot 1
const SLOTS := 3
const OPTS_PATH := "user://options.json"
var opts_path := OPTS_PATH   # the tests point this at a scratch file
const DIFFS := ["HD", "SD", "8-BIT"]
const SPECIALS := [
	{"id": "downscale", "name": "DOWNSCALE", "cards": 0, "cost": 5},
	{"id": "spin", "name": "SPIN MOVE", "cards": 3, "cost": 4},
	{"id": "bass", "name": "BASS DROP", "cards": 6, "cost": 5},
	{"id": "redpen", "name": "RED PEN", "cards": 9, "cost": 8},
	{"id": "pi", "name": "PI SHIELD", "cards": 12, "cost": 6},
]

## Short-lived boosts from campus food. Each lasts until the next club is over.
const BUFFS := {
	"speed": {"name": "COLD COFFEE", "desc": "+25% MOVE SPEED"},
	"power": {"name": "TRUFFLES ORDER", "desc": "+25% FIGHT DAMAGE"},
	"guard": {"name": "CAPPUCCINO", "desc": "-25% ATTENDANCE LOSS"},
	"upset": {"name": "PET KHARAB", "desc": "-25% MOVE SPEED, WASHROOM BREAKS"},
}

var main: Node = null

# Run state
var attendance := 100.0
var sdc := 0             # SDC warnings taken this run, 0..SDC_MAX
var bp := 0             # Badmosi Points, the money
var credits := 0
var sem := 1
var hype := 0
var special_idx := 0
var cards := {}          # club id -> "straight" or "flipped"
var character := "kanav" # Roster id of the player's character
var buffs := {}          # buff id -> clubs left (see BUFFS)
var tallies := {}        # run counters for the end-of-sem summary
var dhairya := 100.0     # Sachan's patience meter
var rage_t := 0.0        # seconds of Sachan's rage left
var run_time := 0.0      # seconds played this run, for the speedrun timer
var speedrun := false    # shows the timer and keeps a best time
var practice := false    # true when a club was opened from club select
var autoplay := false    # --autoplay: scenes advance themselves, for frame captures
var truffles_t := -1.0   # seconds until a Truffles order leaves the gate, -1 when none
var order_item := ""     # what the rider is bringing: TRUFFLES or JUICY
var slot := 1            # save slot this run writes to, 1..SLOTS
var inventory := {}      # item id -> count (see Items)
var equipped := {}       # "weapon", "hat", "outfit" -> item id
var skills := {}         # skill id -> rank (see Skills)
var meter := {"good": 50, "helpful": 50, "fun": 50}   # the Badmosi meter, each part 0..100
var flags := {}          # string -> any value, for dialogue consequences and quest steps
var quests := {}         # quest id -> "active", "done" or "failed"
var achievements := {}   # id -> true; kept across runs in the options file, not the run save

# Settings
var difficulty := 1
var assist_invincible := false
var assist_double := false
var opts := {
	"music": 0.7, "sfx": 0.8, "clean_text": false, "shake": true,
	"reduce_flash": false, "fullscreen": false, "rhythm_offset": 0, "crt": true,
	"crt_curve": 3, "stats": true, "player_id": "",
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	autoplay = "--autoplay" in OS.get_cmdline_user_args()
	touch_forced = "--touch" in OS.get_cmdline_user_args()
	touch = touch_forced or (OS.has_feature("web") and DisplayServer.is_touchscreen_available())
	load_options()


# ---------------------------------------------------------------- input map

func _setup_input() -> void:
	var map := {
		"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
		"up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN],
		"attack": [KEY_J, KEY_Z, KEY_ENTER, KEY_SPACE], "dodge": [KEY_K, KEY_X],
		"special": [KEY_L, KEY_C], "switch": [KEY_I, KEY_V],
		"fit": [KEY_F], "pause": [KEY_ESCAPE, KEY_P],
		"fullscreen": [KEY_F11], "quests": [KEY_Q, KEY_TAB],
		# Menus read accept/cancel, fights read attack/dodge/dash. On a keyboard
		# they share keys; on a pad A confirms and dashes, B backs out and dodges.
		"accept": [KEY_J, KEY_Z, KEY_ENTER, KEY_SPACE], "cancel": [KEY_K, KEY_X],
		"dash": [],
	}
	var pads := {
		"left": [JOY_BUTTON_DPAD_LEFT], "right": [JOY_BUTTON_DPAD_RIGHT],
		"up": [JOY_BUTTON_DPAD_UP], "down": [JOY_BUTTON_DPAD_DOWN],
		"attack": [JOY_BUTTON_X], "dodge": [JOY_BUTTON_B], "dash": [JOY_BUTTON_A],
		"special": [JOY_BUTTON_Y], "switch": [JOY_BUTTON_RIGHT_SHOULDER], "pause": [JOY_BUTTON_START],
		"accept": [JOY_BUTTON_A], "cancel": [JOY_BUTTON_B], "quests": [JOY_BUTTON_BACK],
	}
	for action in map:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.3)
		for k in map[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
		for b in pads.get(action, []):
			var jb := InputEventJoypadButton.new()
			jb.button_index = b
			jb.device = -1    # any controller, not only the first one
			InputMap.action_add_event(action, jb)
	var axes := {"left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0],
		"up": [JOY_AXIS_LEFT_Y, -1.0], "down": [JOY_AXIS_LEFT_Y, 1.0]}
	for action in axes:
		var jm := InputEventJoypadMotion.new()
		jm.axis = axes[action][0]
		jm.axis_value = axes[action][1]
		jm.device = -1
		InputMap.action_add_event(action, jm)


## Movement snapped to 8 directions. A stick pushed "up" is never exactly up,
## and the leftover sideways part made players drift while walking straight.
func move_vec() -> Vector2:
	var v := Input.get_vector("left", "right", "up", "down")
	if v.length() < 0.1:
		return Vector2.ZERO
	var d := Vector2.from_angle(snappedf(v.angle(), PI / 4.0))
	return Vector2(snappedf(d.x, 0.001), snappedf(d.y, 0.001)) * minf(v.length(), 1.0)


## True after the last input came from a gamepad: on-screen prompts then
## name pad buttons (Xbox layout) instead of keys.
var pad := false
## True after the last input was a touch: prompts then name the on-screen
## buttons of TouchControls, which press the same actions as J, K, L, I and F.
var touch := false
var touch_forced := false   # --touch: the on-screen controls stay up, for frame captures
var _pad_cache := {}
var _touch_cache := {}
const PAD_NAMES := {"J": "X", "K": "B", "L": "Y", "I": "RB", "F": "LT+RT"}
const TOUCH_NAMES := {"J": "A", "K": "B", "L": "C", "I": "D", "F": "FLIP"}
# Menu prompts first: there J means confirm, which is A on a pad.
const PAD_PAIRS := [["J/ENTER", "A"], ["K/ESC", "B"], ["J: PLAY AS", "A: PLAY AS"], ["J NEXT", "A NEXT"], ["J: NEXT", "A: NEXT"],
		["J >", "A >"], ["J>", "A>"], ["PRESS J.", "PRESS A."], ["ARROWS/WASD", "STICK"], ["WASD OR ARROWS", "STICK"],
		["ENTER OR J", "X"], ["BACKSPACE OR K", "B"], ["J OR CLICK", "X"], ["MOVE THE CURSOR AND PRESS J", "MOVE THE CURSOR AND PRESS X"],
		["K: DODGE", "A/B: DASH"], ["ARROWS:", "STICK:"], ["ESC:", "START:"], ["ESC ", "START "], ["HOLD F", "HOLD LT+RT"], ["PRESS I ", "PRESS RB "], ["PRESS L ", "PRESS Y "]]
# On touch every button presses what its key does, so J is A everywhere.
const TOUCH_PAIRS := [["PRESS ANY KEY", "TAP"], ["J/ENTER", "A"], ["K/ESC", "B"], ["ESC OR P", "II"], ["ARROWS/WASD", "STICK"],
		["WASD OR ARROWS", "STICK"], ["WASD / ARROWS", "STICK"], ["ENTER OR J", "A"], ["BACKSPACE OR K", "B"], ["J OR CLICK", "A OR TAP"],
		["K: DODGE", "B: DASH"], ["ARROWS:", "STICK:"], ["ESC:", "II:"], ["ESC ", "II "], ["HOLD F", "HOLD FLIP"]]


## Flip the table: F on a keyboard, or both triggers held on a pad.
func fit_held() -> bool:
	if Input.is_action_pressed("fit"):
		return true
	for dev in Input.get_connected_joypads():
		if Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_LEFT) > 0.5 and Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_RIGHT) > 0.5:
			return true
	return false


func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.5):
		pad = true
		touch = touch_forced
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	elif e is InputEventKey or e is InputEventMouseButton:
		pad = false
		if e is InputEventKey:
			touch = touch_forced
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	if e is InputEventMouseMotion and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## A prompt written with keyboard keys, in the glyphs of the device in use.
func hint(s: String) -> String:
	if pad:
		return pad_text(s)
	return touch_text(s) if touch else s


## Rewrites keyboard prompts in s for a gamepad: "J:" becomes "X:", ESC becomes START.
func pad_text(s: String) -> String:
	return _glyphs(s, PAD_PAIRS, PAD_NAMES, _pad_cache)


## Rewrites keyboard prompts in s for the on-screen buttons: "J:" becomes "A:", ESC becomes II.
func touch_text(s: String) -> String:
	return _glyphs(s, TOUCH_PAIRS, TOUCH_NAMES, _touch_cache)


func _glyphs(s: String, pairs: Array, names: Dictionary, cache: Dictionary) -> String:
	if cache.has(s):
		return cache[s]
	var out := s
	for pair in pairs:
		out = out.replace(pair[0], pair[1])
	var re := RegEx.create_from_string("(^|[ (])([JKLI])(?=:|[.]|$| >| [(])")  # F only via "HOLD F": it also starts the censored word
	var m := re.search(out)
	while m:
		var key := m.get_string(2)
		if key == "I" and m.get_end(2) < out.length() and out[m.get_end(2)] != ":":
			m = re.search(out, m.get_end(2))
			continue
		out = out.substr(0, m.get_start(2)) + names[key] + out.substr(m.get_end(2))
		m = re.search(out, m.get_start(2) + names[key].length())
	for k in ["J", "K", "L"]:
		out = out.replace("PRESS " + k + " ", "PRESS " + names[k] + " ").replace("PRESS " + k + ".", "PRESS " + names[k] + ".")
		if out.ends_with("PRESS " + k):
			out = out.trim_suffix(k) + names[k]
	cache[s] = out
	return out


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("fullscreen"):
		opts.fullscreen = not opts.fullscreen
		apply_options()
		save_options()


# ---------------------------------------------------------------- screens

func goto(screen: String, args := {}) -> void:
	if main:
		main.change(screen, args)


## Where the player is, for analytics: the screen name, plus the club id in a club room.
func where() -> String:
	if main == null:
		return ""
	if main.screen_name == "club" and main.screen:
		return "club:" + str(main.screen.get("id"))
	return main.screen_name


# ---------------------------------------------------------------- difficulty

func diff_name() -> String:
	return DIFFS[difficulty]


## Multiplier on Attendance losses and enemy damage.
func dmg_mult() -> float:
	return [0.5, 1.0, 1.5][difficulty]


## Multiplier on timing windows.
func window_mult() -> float:
	return [1.5, 1.0, 0.7][difficulty] * (1.0 + stat("window"))


## Multiplier on minigame timers.
func time_mult() -> float:
	return [1.5, 1.0, 0.75][difficulty] * (1.0 + stat("time"))


func max_attackers() -> int:
	return 3 if difficulty == 2 else 2


# ---------------------------------------------------------------- run state

func new_run() -> void:
	attendance = 100.0
	sdc = 0
	bp = 0
	credits = 0
	sem = 1
	hype = 0
	special_idx = 0
	cards = {}
	buffs = {}
	tallies = {}
	dhairya = 100.0
	rage_t = 0.0
	run_time = 0.0
	truffles_t = -1.0
	order_item = ""
	practice = false
	inventory = {}
	equipped = {}
	skills = {}
	meter = {"good": 50, "helpful": 50, "fun": 50}
	flags = {}
	quests = {}
	stats_changed.emit()


## Loses Attendance. pct is a percentage before modifiers.
func hurt(pct: float) -> void:
	if assist_invincible or pct <= 0.0:
		return
	var loss := loss_for(pct)
	if quirk() == "dhairya" and rage_t <= 0.0:
		dhairya = maxf(0.0, dhairya - loss * 2.5)
		if dhairya <= 0.0:
			rage_t = 6.0
	attendance = maxf(0.0, attendance - loss)
	tallies["att_lost"] = float(tallies.get("att_lost", 0.0)) + loss
	stats_changed.emit()
	if attendance <= 0.0 and sdc < SDC_MAX:
		# 0% Attendance is an SDC warning and a refill to 50%; the 3rd one mails your parents.
		sdc += 1
		tally("sdc")
		if sdc < SDC_MAX:
			attendance = 50.0
			stats_changed.emit()
			Analytics.track("sdc_warning", {"count": sdc, "where": where(), "run_seconds": int(run_time)})
			sdc_warning.emit(sdc)
		else:
			Analytics.track("expelled", {"where": where(), "run_seconds": int(run_time), "cards": card_count(), "character": character})
			detained.emit()


## The Attendance a hurt(pct) would take, after difficulty, SEM and guard.
func loss_for(pct: float) -> float:
	var loss := pct * dmg_mult() * pow(0.95, sem - 1) * (1.0 - stat("guard"))
	if has_buff("guard"):
		loss *= 0.75
	return loss


func heal(pct: float) -> void:
	attendance = minf(100.0, attendance + pct)
	stats_changed.emit()


## boost false pays n exactly (the bet); true applies BP perks and the meter.
func add_bp(n: int, boost := true) -> void:
	if n > 0 and boost:
		n = roundi(n * (1.0 + stat("bp")) * Meter.bp_mult())
	bp = maxi(0, bp + n)
	stats_changed.emit()


func add_hype(n: int) -> void:
	hype = clampi(hype + n, 0, 10)
	stats_changed.emit()


func player_dmg_mult() -> float:
	var m := (1.0 + 0.1 * (sem - 1)) * (2.0 if assist_double else 1.0) * (1.0 + stat("dmg"))
	if has_buff("power"):
		m *= 1.25
	if rage_t > 0.0:
		m *= 2.0
	return m


func speed_mult() -> float:
	var m := 1.0 + stat("speed")
	if has_buff("speed"):
		m += 0.25
	if has_buff("upset"):
		m -= 0.25
	if rage_t > 0.0:
		m += 0.3
	return m


# ---------------------------------------------------------------- character

func char_data() -> Dictionary:
	return Roster.get_char(character)


func char_name() -> String:
	return char_data().name


## The perk value for a key (see Roster): the character's own, plus every
## freed club's, every equipped item's (see Items) and every skill rank's (see Skills).
## Items add two keys of their own: admin_dmg (Boss) and knockback (Enemy, Boss).
func stat(key: String) -> float:
	var v := float(char_data().perks.get(key, 0.0))
	for id in cards:
		v += float(Clubs.ALLIES.get(id, {}).get("perks", {}).get(key, 0.0))
	for s in equipped:
		v += float(Items.get_item(equipped[s]).get("effect", {}).get(key, 0.0))
	for id in skills:
		var sk := Skills.get_skill(id)
		if sk.get("effect", "") == key:
			v += float(sk.per) * int(skills[id])
	return v


# ---------------------------------------------------------------- items and skills

const ORDER_WAIT := 20.0   # seconds of campus time before a phone order's rider leaves the gate


## Buys an item. Returns "" when bought, or the reason it wasn't. Food is used
## at once; a weapon, hat or outfit goes in the inventory and is equipped.
func buy(id: String) -> String:
	var it := Items.get_item(id)
	if it.is_empty():
		return "NOT SOLD HERE."
	if Items.equippable(id) and owns(id):
		return "YOU HAVE ONE ALREADY."
	if it.effect.get("order", false) and truffles_t >= 0.0:
		return "ONE ORDER AT A TIME. %s IS ON ITS WAY." % order_item
	var price := price_of(id)
	if bp < price:
		return "NOT ENOUGH BADMOSI POINTS, FRESHER."
	add_bp(-price)
	Analytics.track("purchase", {"item": id, "price": price, "shop": it.shop, "bp_after": bp})
	if Items.equippable(id):
		inventory[id] = 1
		equip(id)
	else:
		_eat(it)
	save_run()
	return ""


## An item's shop price today: the Badmosi meter gives a discount or a markup (see Meter).
func price_of(id: String) -> int:
	return roundi(int(Items.get_item(id).get("price", 0)) * Meter.price_mult())


## An item given free by the gang: food is eaten, anything else is kept and worn.
func gift(id: String) -> void:
	var it := Items.get_item(id)
	if it.is_empty():
		return
	if Items.equippable(id):
		inventory[id] = 1
		equip(id)
	else:
		_eat(it)


func _eat(it: Dictionary) -> void:
	var e: Dictionary = it.effect
	if e.has("heal"):
		heal(float(e.heal))
	if e.has("hype"):
		add_hype(int(e.hype))
	if e.has("buff"):
		# Betala already went bald at the barber once: for him the cut lasts the whole run.
		var clubs := 99 if it.name == "BETALA CUT" and character == "betala" else int(e.get("clubs", 1))
		if it.name == "BETALA CUT":
			flags["betala_cut"] = true
		add_buff(e.buff, clubs)
	if e.get("order", false):
		truffles_t = ORDER_WAIT
		order_item = it.name


func owns(id: String) -> bool:
	return int(inventory.get(id, 0)) > 0


## Eats one food from the bag (food found in chests). Returns "" or the reason.
func use_item(id: String) -> String:
	if Items.equippable(id) or not owns(id):
		return "NOTHING LIKE THAT IN YOUR BAG."
	inventory[id] = int(inventory[id]) - 1
	if int(inventory[id]) <= 0:
		inventory.erase(id)
	_eat(Items.get_item(id))
	save_run()
	return ""


func equip(id: String) -> void:
	if not owns(id) or not Items.equippable(id):
		return
	equipped[Items.get_item(id).kind] = id
	Analytics.track("equip", {"slot": Items.get_item(id).kind, "item": id})
	stats_changed.emit()


func unequip(slot_name: String) -> void:
	equipped.erase(slot_name)
	stats_changed.emit()


func skill_rank(id: String) -> int:
	return int(skills.get(id, 0))


## BP for the next rank of a skill, or -1 when it is at max rank (or unknown).
func next_skill_cost(id: String) -> int:
	var sk := Skills.get_skill(id)
	var r := skill_rank(id)
	if sk.is_empty() or r >= int(sk.max):
		return -1
	return int(sk.cost[r])


## Buys the next rank of a skill. Returns "" when bought, or the reason it wasn't.
func buy_skill(id: String) -> String:
	var cost := next_skill_cost(id)
	if cost < 0:
		return "MAXED OUT."
	if bp < cost:
		return "NOT ENOUGH BADMOSI POINTS, FRESHER."
	add_bp(-cost)
	skills[id] = skill_rank(id) + 1
	Analytics.track("skill_upgrade", {"skill": id, "rank": skills[id], "cost": cost})
	stats_changed.emit()
	save_run()
	return ""


# ---------------------------------------------------------------- the Badmosi meter, quests, achievements

## The whole Badmosi meter, 0..100: the average of its GOOD, HELPFUL and FUN parts.
func badmosi() -> int:
	return roundi((int(meter.good) + int(meter.helpful) + int(meter.fun)) / 3.0)


## Moves one part of the meter ("good", "helpful" or "fun") by n, kept in
## 0..100, and pops the change over the screen. why is a short reason.
func shift_meter(part: String, n: int, why := "") -> void:
	if not meter.has(part):
		push_error("unknown meter part: " + part)
		return
	meter[part] = clampi(int(meter[part]) + n, 0, 100)
	stats_changed.emit()
	if n != 0:
		var s := "%+d %s" % [n, part.to_upper()] + (": " + why if why != "" else "")
		screen_word(s, 40, Px.C.lime if n > 0 else Px.C.red)


var _word_frame := -1
var _word_n := 0


## A floating word at screen height y, centred on screen wherever the camera is.
## Words in the same frame stack downwards so they don't overlap.
func screen_word(text: String, y: float, color: Color) -> void:
	if main == null:
		return
	var f := Engine.get_process_frames()
	_word_n = _word_n + 1 if f == _word_frame else 0
	_word_frame = f
	var at: Vector2 = main.world.get_viewport().canvas_transform.affine_inverse() * Vector2(Px.W / 2.0, y + 10 * _word_n)
	Fx.word(text, at, color)


func set_quest(id: String, state: String) -> void:
	quests[id] = state
	Analytics.track("quest", {"quest": id, "state": state})
	save_run()


func unlock(id: String) -> void:
	if achievements.has(id):
		return
	achievements[id] = true
	save_options()
	if Achievements.DATA.has(id):
		Analytics.track("achievement", {"id": id})
		Fx.toast("ACHIEVEMENT: " + Achievements.DATA[id].name, Achievements.DATA[id].line)
		Audio.play("card", 0.0)
	else:
		Achievements.check(self)   # a progress mark can complete a cross-run achievement


func ally(id: String) -> bool:
	return cards.has(id)


## True when any freed club gives this ally effect (see Clubs.ALLIES).
func ally_effect(effect: String) -> bool:
	for id in cards:
		if Clubs.ALLIES.get(id, {}).get("effect", "") == effect:
			return true
	return false


## Takes a fine in Badmosi Points. DebSoc, once freed, argues it down by half.
func fine(amount: int) -> int:
	amount = roundi(amount * Meter.fine_mult())
	if ally_effect("fine_half"):
		amount /= 2
	add_bp(-amount)
	tally("fines", amount)
	return amount


func quirk() -> String:
	return char_data().get("quirk", "")


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	if main and main.screen_name in ["hub", "club", "opening"] and not practice:
		run_time += delta
	if rage_t > 0.0:
		rage_t -= delta
		if rage_t <= 0.0:
			dhairya = 100.0
	elif quirk() == "dhairya" and dhairya < 100.0:
		dhairya = minf(100.0, dhairya + delta)


# ---------------------------------------------------------------- buffs and counters

func add_buff(id: String, clubs := 1) -> void:
	buffs[id] = maxi(int(buffs.get(id, 0)), clubs)
	stats_changed.emit()


func has_buff(id: String) -> bool:
	return int(buffs.get(id, 0)) > 0


## Called when a club visit ends, won or lost: every buff loses one club.
func end_club_buffs() -> void:
	for k in buffs.keys():
		buffs[k] = int(buffs[k]) - 1
		if buffs[k] <= 0:
			buffs.erase(k)
	stats_changed.emit()


## A run time as M:SS.cc.
static func clock(sec: float) -> String:
	return "%d:%05.2f" % [int(sec) / 60, fmod(sec, 60.0)]


## Adds n to a run counter: fines, caught, flips, detained and so on.
func tally(key: String, n := 1) -> void:
	tallies[key] = int(tallies.get(key, 0)) + n
	Achievements.check(self)


func is_detained() -> bool:
	return sdc >= SDC_MAX


func card_count() -> int:
	return cards.size()


## Cards from the thirteen main clubs only: no side clubs, SAC or Admin.
func club_card_count() -> int:
	var n := 0
	for k in cards:
		if k in Clubs.ORDER:
			n += 1
	return n


## Signature specials replace Downscale for the characters that have one.
const SIGNATURES := {
	"cartwheel": {"id": "cartwheel", "name": "CARTWHEEL", "cards": 0, "cost": 4},
	"blackhole": {"id": "blackhole", "name": "BLACK HOLE", "cards": 0, "cost": 6},
	"slowmo": {"id": "slowmo", "name": "SLOWMO", "cards": 0, "cost": 5},
}


func unlocked_specials() -> Array:
	var out := []
	for s in SPECIALS:
		if card_count() >= s.cards:
			out.append(s)
	if SIGNATURES.has(quirk()):
		out[0] = SIGNATURES[quirk()]
	return out


func current_special() -> Dictionary:
	var u := unlocked_specials()
	return u[special_idx % u.size()]


func cycle_special() -> void:
	special_idx = (special_idx + 1) % unlocked_specials().size()
	stats_changed.emit()


## Records a beaten club. how is "straight" or "flipped". Returns true on SEM UP.
func beat_club(id: String, how: String) -> bool:
	var first := not cards.has(id)
	cards[id] = how
	if first:
		if ally_effect("heal_on_free"):
			heal(15)
		if Clubs.ALLIES.get(id, {}).get("effect", "") == "sdc_clear":
			sdc = maxi(0, sdc - 1)
	credits += 100
	Achievements.check(self)
	var up := false
	if first and sem < 8:
		sem += 1
		up = true
	stats_changed.emit()
	save_run()
	return up


func straight_count() -> int:
	var n := 0
	for k in cards:
		if cards[k] == "straight":
			n += 1
	return n


func flipped_count() -> int:
	return cards.size() - straight_count()


## Words for the F-it switch, censored or clean.
func fit_words() -> String:
	return "FORGET IT!" if opts.clean_text else "F*** IT!"


## The player character's look, with the equipped hat, outfit and weapon on.
func pix_look() -> Dictionary:
	var look: Dictionary = char_data().look.duplicate()
	for s in equipped:
		look.merge(Items.get_item(equipped[s]).get("look", {}), true)
	return look


# ---------------------------------------------------------------- saving

func save_run() -> void:
	if practice:
		return
	var d := {"attendance": attendance, "sdc": sdc, "bp": bp,
		"credits": credits, "sem": sem, "cards": cards, "difficulty": difficulty,
		"character": character, "buffs": buffs, "tallies": tallies,
		"run_time": run_time, "speedrun": speedrun, "order": [truffles_t, order_item],
		"inventory": inventory, "equipped": equipped, "skills": skills, "meter": meter,
		"flags": flags, "quests": quests}
	var f := FileAccess.open(slot_path(slot), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
	Lore.record()


func slot_path(n: int) -> String:
	return "user://save_%d.json" % n


## True when slot n holds a run. The old single save.json becomes slot 1.
func slot_used(n: int) -> bool:
	if n == 1 and FileAccess.file_exists(SAVE_PATH) and not FileAccess.file_exists(slot_path(1)):
		DirAccess.rename_absolute(SAVE_PATH, slot_path(1))
	return FileAccess.file_exists(slot_path(n))


## True when any slot holds a run.
func has_save() -> bool:
	for n in range(1, SLOTS + 1):
		if slot_used(n):
			return true
	return false


## The saved run in slot n, or {} when the slot is empty or unreadable.
func slot_data(n: int) -> Dictionary:
	if not slot_used(n):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(slot_path(n)))
	return d if typeof(d) == TYPE_DICTIONARY else {}


func delete_slot(n: int) -> void:
	if slot_used(n):
		DirAccess.remove_absolute(slot_path(n))


## Loads slot n and makes it the slot that save_run writes to.
func load_run(n := slot) -> bool:
	var d := slot_data(n)
	if d.is_empty():
		return false
	slot = n
	attendance = maxf(30.0, float(d.get("attendance", 100)))
	sdc = int(d.get("sdc", 0))
	bp = int(d.get("bp", d.get("pixels", 0)))  # saves before BP stored "pixels"
	credits = int(d.get("credits", 0))
	sem = int(d.get("sem", 1))
	cards = d.get("cards", {})
	difficulty = int(d.get("difficulty", 1))
	character = str(d.get("character", "kanav"))
	buffs = d.get("buffs", {})
	tallies = d.get("tallies", {})
	run_time = float(d.get("run_time", 0.0))
	speedrun = bool(d.get("speedrun", false))
	# A paid phone order belongs to its run: it comes back with the save, and a
	# different slot never receives it.
	var order: Array = d.get("order", [-1.0, ""])
	truffles_t = float(order[0])
	order_item = str(order[1])
	inventory = d.get("inventory", {})
	equipped = d.get("equipped", {})
	skills = d.get("skills", {})
	meter = {"good": 50, "helpful": 50, "fun": 50}
	meter.merge(d.get("meter", {}), true)
	flags = d.get("flags", {})
	quests = d.get("quests", {})
	practice = false
	stats_changed.emit()
	return true


func save_options() -> void:
	var f := FileAccess.open(opts_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(opts.merged({"achievements": achievements})))


func load_options() -> void:
	if FileAccess.file_exists(opts_path):
		var f := FileAccess.open(opts_path, FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text())
		if typeof(d) == TYPE_DICTIONARY:
			for k in d:
				opts[k] = d[k]
			achievements = opts.get("achievements", {})
			opts.erase("achievements")
	apply_options.call_deferred()


func apply_options() -> void:
	if not DisplayServer.get_name() == "headless":
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if opts.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode:
			DisplayServer.window_set_mode(mode)
	if has_node("/root/Audio"):
		get_node("/root/Audio").apply_volumes()
	if main:
		main.apply_crt()
