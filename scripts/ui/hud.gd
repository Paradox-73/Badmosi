class_name Hud
extends Node2D
## The 24 px band at the top: Attendance, SDC warnings, SEM, Badmosi Points, the special
## and Hype in fights, or the minigame's goal. Also the club head's health bar.

var mode := "fight"     # fight, minigame or hub
var goal := ""
var hold_f := 0.0        # 0..1 progress of the F-it hold
var boss: Node = null
var _t := 0.0
var show_fit_hint := true


var _bp_seen := -1
var _bp_pop := 0.0      # seconds left of the BP counter's pop after a pickup lands
var _beat := 0.0        # seconds to the next heartbeat at low Attendance


func _process(delta: float) -> void:
	_t += delta
	if _bp_seen >= 0 and Game.bp > _bp_seen:
		_bp_pop = 0.25
	_bp_seen = Game.bp
	_bp_pop = maxf(0.0, _bp_pop - delta)
	if Game.attendance < 30.0 and not Audio.tempo_lock:   # no heartbeat over a rhythm game
		_beat -= delta
		if _beat <= 0.0:
			# Faster as Attendance falls: 1.0 s at 30%, 0.55 s near 0%.
			_beat = lerpf(0.55, 1.0, Game.attendance / 30.0)
			Audio.play("heart", 0.0, -2.0)
	else:
		_beat = 0.0
	queue_redraw()


## A red vignette that pulses with the heartbeat below 30% Attendance. With
## reduce flash on, it stays still and faint.
func _vignette() -> void:
	if Game.attendance >= 30.0:
		return
	var k := 1.0 - Game.attendance / 30.0
	var pulse := 0.6
	if not Game.opts.reduce_flash:
		var ph := 1.0 - clampf(_beat / maxf(lerpf(0.55, 1.0, Game.attendance / 30.0), 0.01), 0.0, 1.0)
		pulse = 0.35 + 0.65 * exp(-ph * 6.0)
	var a := (0.18 + 0.3 * k) * pulse * (0.5 if Game.opts.reduce_flash else 1.0)
	for i in 6:
		var c := Color(Px.C.red, a * (1.0 - i / 6.0))
		draw_rect(Rect2(i * 3, Px.TOP, 3, Px.H - Px.TOP), c)
		draw_rect(Rect2(Px.W - 3 - i * 3, Px.TOP, 3, Px.H - Px.TOP), c)
		draw_rect(Rect2(0, Px.TOP + i * 3, Px.W, 3), c)
		draw_rect(Rect2(0, Px.H - 3 - i * 3, Px.W, 3), c)


func _draw() -> void:
	_vignette()
	draw_rect(Rect2(0, 0, Px.W, Px.TOP), Px.C.ink)
	draw_rect(Rect2(0, Px.TOP - 1, Px.W, 1), Px.C.plum)
	var att := Game.attendance
	var low := att < 30.0
	var col: Color = Px.C.lime if att >= 60 else (Px.C.gold if att >= 30 else Px.C.red)
	Px.text(self, "ATTENDANCE", Vector2(3, 3), Px.C.steel if not low or int(_t * 4) % 2 == 0 else Px.C.red)
	# Bar built from 2 px blocks.
	var bx := 66
	for i in 25:
		var filled := att >= (i + 1) * 4 - 2
		draw_rect(Rect2(bx + i * 3, 3, 2, 7), col if filled else Px.C.plum)
	Px.text(self, "%d%%" % roundi(att), Vector2(bx + 78, 3), col)
	var right := "SEM %d  %d BP" % [Game.sem, Game.bp]
	var rx := Px.W - Px.text_w(right) - 3
	Px.text(self, right, Vector2(rx, 3 - (1 if _bp_pop > 0.12 else 0)), Px.C.gold if _bp_pop > 0.0 else Px.C.white)
	# SDC warnings as pips: red for each one taken.
	var sx := rx - 8 - Game.SDC_MAX * 5
	Px.text(self, "SDC", Vector2(sx - Px.text_w("SDC") - 3, 3), Px.C.red if Game.sdc > 0 else Px.C.steel)
	for i in Game.SDC_MAX:
		draw_rect(Rect2(sx + i * 5, 4, 4, 5), Px.C.red if i < Game.sdc else Px.C.plum)
	if low and int(_t * 4) % 2 == 0:
		Px.text(self, "LOW!", Vector2(bx + 104, 3), Px.C.red)
	if mode == "fight":
		var sp: Dictionary = Game.current_special()
		Px.text(self, "L:" + sp.name, Vector2(3, 13), Px.C.cyan)
		Px.text(self, "HYPE", Vector2(100, 13), Px.C.steel)
		for i in 10:
			var on := Game.hype > i
			var cost_mark := i < int(sp.cost)
			draw_rect(Rect2(128 + i * 5, 14, 4, 6), (Px.C.gold if on else (Px.C.plum if cost_mark else Px.C.night)))
		if Game.quirk() == "dhairya":
			var rage := Game.rage_t > 0.0
			Px.text(self, "RAGE!" if rage else "DHAIRYA", Vector2(184, 13), Px.C.red if rage else Px.C.steel)
			Px.bar(self, Rect2(230, 14, 40, 6), 1.0 if rage else Game.dhairya / 100.0, Px.C.red if rage or Game.dhairya < 30.0 else Px.C.orange)
		var cards := "CARDS %d/%d" % [Game.club_card_count(), Clubs.ORDER.size()]
		Px.text(self, cards, Vector2(Px.W - Px.text_w(cards) - 3, 13), Px.C.mist)
	elif mode == "minigame":
		var room := Px.W - 6
		if show_fit_hint:
			room -= _w("HOLD F: " + Game.fit_words()) + 8
		Px.text(self, _fit(goal, room), Vector2(3, 13), Px.C.gold)
		if show_fit_hint:
			var hint := "HOLD F: " + Game.fit_words()
			if Game.opts.clean_text:
				Px.text(self, hint, Vector2(Px.W - _w(hint) - 3, 13), Px.C.steel)
			else:
				Px.text(self, "HOLD F: F", Vector2(Px.W - _w(hint) - 3, 13), Px.C.steel)
				_censor(Vector2(Px.W - _w(hint) - 3 + _w("HOLD F: F"), 13), 3)
				Px.text(self, " IT!", Vector2(Px.W - Px.text_w(" IT!") - 3, 13), Px.C.steel)
		if hold_f > 0.0:
			Px.bar(self, Rect2(Px.W - 120, 21, 117, 3), hold_f, Px.C.red)
	elif mode == "hub":
		var cards2 := "CLUB CARDS %d/%d" % [Game.club_card_count(), Clubs.ORDER.size()]
		Px.text(self, cards2, Vector2(3, 13), Px.C.gold)
		var food := ", ".join(Game.buffs.keys().map(func(k): return Game.BUFFS[k].name))
		if food != "":
			Px.text(self, food, Vector2(110, 13), Px.C.red if Game.has_buff("upset") else Px.C.lime)
		var spn := "SIDE CLUBS %d/%d" % [Clubs.SIDE.filter(func(i): return Game.cards.has(i)).size(), Clubs.SIDE.size()]
		Px.text(self, spn, Vector2(Px.W - Px.text_w(spn) - 3, 13), Px.C.cyan)
		# Bottom strip: the jogging-track score and the phone.
		var walk := "WALKED %.2f KM   LAPS %d   L: PHONE   I: MAP" % [float(Game.tallies.get("walk_m", 0.0)) / 1000.0, int(Game.tallies.get("laps", 0))]
		if Game.truffles_t >= 0.0:
			walk += "   %s: %s" % [Game.order_item, "ON ITS WAY" if Game.truffles_t == 0.0 else "%dS" % ceili(Game.truffles_t)]
		draw_rect(Rect2(0, Px.H - 11, Px.text_w(walk) + 6, 11), Color(Px.C.ink, 0.8))
		Px.text(self, walk, Vector2(3, Px.H - 9), Px.C.lime)
		_draw_meter_and_quest(Px.text_w(walk) + 6)
	if Game.speedrun:
		var clk := Game.clock(Game.run_time)
		var w2 := Px.text_w(clk) + 6
		draw_rect(Rect2(Px.W - w2 - 2, Px.TOP + 1, w2, 10), Color(Px.C.ink, 0.8))
		Px.text(self, clk, Vector2(Px.W - w2 + 1, Px.TOP + 2), Px.C.lime)
	if boss and is_instance_valid(boss) and boss.active:
		var d: Dictionary = Clubs.get_club(boss.club)
		var w := 200
		var r := Rect2(Px.W / 2.0 - w / 2.0, Px.H - 10, w, 6)
		Px.text_c(self, d.head, Px.W / 2.0, Px.H - 20, Px.C.white)
		Px.bar(self, r, boss.hp / boss.max_hp, Px.C.red)


## On campus: the Badmosi meter as three small bars in the bottom-right corner,
## and the pinned quest's current step on one line under the band.
func _draw_meter_and_quest(walk_w: int) -> void:
	var w := 86
	var y := Px.H - 11
	if walk_w > Px.W - w - 2:
		y -= 11
	draw_rect(Rect2(Px.W - w, y, w, 11), Color(Px.C.ink, 0.8))
	var x := Px.W - w + 3
	for part in ["good", "helpful", "fun"]:
		var col: Color = [Px.C.red, Px.C.gold, Px.C.lime][Meter.level(part) + 1]
		Px.text(self, part.substr(0, 1).to_upper(), Vector2(x, y + 2), col)
		Px.bar(self, Rect2(x + 7, y + 3, 18, 5), Meter.value(part) / 100.0, col)
		x += 28
	var q := Quests.pinned()
	if q == "":
		return
	var i := Quests.step(q)
	var steps: Array = Quests.DATA[q].steps
	var s: String = "Q> " + (steps[mini(i, steps.size() - 1)].text)
	var p := Quests.progress(q, mini(i, steps.size() - 1))
	if p[1] > 1:
		s += " %d/%d" % p
	var tl := Quests.time_left(q)
	if tl >= 0.0:
		s += "  %d:%02d" % [int(tl) / 60, int(tl) % 60]
	s = _fit(s, Px.W - 76)
	draw_rect(Rect2(0, Px.TOP, Px.text_w(s) + 6, 11), Color(Px.C.ink, 0.8))
	Px.text(self, s, Vector2(3, Px.TOP + 2), Px.C.red if tl >= 0.0 and tl < 15.0 and int(_t * 4) % 2 == 0 else Px.C.gold)


## Width of s as drawn: on a pad, prompts read "HOLD LT+RT" instead of "HOLD F".
func _w(s: String) -> int:
	return Px.text_w(Game.hint(s))


## Cuts s to w pixels with ".." at the end. The minigame goal shares its row with the
## hold-F hint, and long goals ran underneath it. The full goal is on the key card.
func _fit(s: String, w: int) -> String:
	if Px.text_w(s) <= w:
		return s
	while s.length() > 1 and Px.text_w(s + "..") > w:
		s = s.substr(0, s.length() - 1)
	return s.strip_edges() + ".."


## A pixel-mosaic censor block over n characters.
func _censor(pos: Vector2, n: int) -> void:
	var cols := [Px.C.pink, Px.C.violet, Px.C.gold, Px.C.cyan, Px.C.red]
	for i in n * 2:
		for j in 3:
			var c: Color = cols[(i * 3 + j + int(_t * 6)) % cols.size()]
			draw_rect(Rect2(pos + Vector2(i * 3, j * 3), Vector2(3, 3)), c)
