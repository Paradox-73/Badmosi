class_name Player
extends Actor
## Pix in a fight: move, 3-hit combo, dodge with i-frames, specials.

const SPEED := 80.0            # 5 tiles per second

enum S { MOVE, ATTACK, DODGE, HURT, SPIN, LOCKED, CART, STUCK, BACKOUT }

var state := S.MOVE
var state_t := 0.0
var combo := 0
var combo_window := 0.0
var buffer := ""
var buffer_t := 0.0
var iframe_t := 0.0
var dodge_cd := 0.0
var dodge_dir := Vector2.ZERO
var swing_hit := {}
var shield_t := 0.0
var input_enabled := true
var moved_this_frame := false
var bot := "--autofight" in OS.get_cmdline_user_args()
var _bot_t := 0.0
var cart_dir := Vector2.RIGHT
var bh_pos := Vector2.ZERO     # Nirbhay's black hole, in the parent's space
var bh_t := 0.0
var phone_t := randf_range(15.0, 30.0)
var phone_warn := 0.0
var loo_t := randf_range(12.0, 20.0)
var _raging := false
var _dust_t := 0.0
var backout_dir := Vector2.RIGHT


func _ready() -> void:
	set_look(Game.pix_look())


func _process(delta: float) -> void:
	queue_redraw()
	if Fx.frozen():
		return
	delta = Fx.dt(delta)
	tick_effects(delta)
	state_t += delta
	iframe_t = maxf(0.0, iframe_t - delta)
	dodge_cd = maxf(0.0, dodge_cd - delta)
	combo_window = maxf(0.0, combo_window - delta)
	shield_t = maxf(0.0, shield_t - delta)
	buffer_t = maxf(0.0, buffer_t - delta)
	if buffer_t <= 0.0:
		buffer = ""
	if input_enabled and not bot:
		_read_input()
	_quirks(delta)
	moved_this_frame = false
	var mv := Game.move_vec() if input_enabled else Vector2.ZERO
	if bot and input_enabled:
		mv = _bot(delta)
	match state:
		S.MOVE:
			if mv.length() > 0.1:
				facing = _snap8(mv)
				var spd := SPEED * Game.speed_mult() * (0.5 if slow_t > 0.0 else 1.0)
				move_by(mv.normalized() * spd * delta)
				moved_this_frame = true
				_dust_t -= delta
				if _dust_t <= 0.0:
					_dust_t = 0.18
					Fx.dust(position + Vector2(-facing.x * 4.0, 0), 2)
			step_anim(delta, mv.length() > 0.1)
			if buffer == "attack":
				_start_attack()
			elif buffer == "dodge" and dodge_cd <= 0.0:
				_start_dodge(mv)
			elif buffer == "special":
				_try_special()
		S.ATTACK:
			var dur := 0.35 if combo == 3 else 0.25
			if state_t > 0.05 and state_t < 0.16:
				_apply_swing()
			if buffer == "dodge" and dodge_cd <= 0.0 and state_t > 0.1:
				_start_dodge(mv)
			elif state_t >= dur:
				state = S.MOVE
				combo_window = 0.3
				if buffer == "attack" and combo < 3:
					_start_attack()
		S.DODGE:
			move_by(dodge_dir * 240.0 * delta)
			moved_this_frame = true
			if state_t >= 0.2:
				state = S.MOVE
				squash(Vector2(1.25, 0.8))
				Fx.dust(position, 5)
		S.HURT:
			if state_t >= 0.25:
				state = S.MOVE
		S.SPIN:
			if mv.length() > 0.1:
				move_by(mv.normalized() * SPEED * delta)
			sprite.flip_h = int(state_t * 16.0) % 2 == 0
			if int(state_t * 10.0) != int((state_t - delta) * 10.0):
				swing_hit.clear()
			_spin_hits()
			if state_t >= 1.0:
				state = S.MOVE
		S.LOCKED:
			step_anim(delta, false)
		S.CART:
			move_by(cart_dir * 260.0 * delta)
			sprite.rotation = state_t * TAU * 2.5 * (1.0 if cart_dir.x >= 0.0 else -1.0)
			_spin_hits(12.0)
			if state_t >= 0.45:
				state = S.MOVE
				sprite.rotation = 0.0
				squash(Vector2(1.3, 0.75))
				Fx.dust(position, 6)
		S.BACKOUT:
			# Runs for the edge, hides off-screen, then sneaks back in.
			if state_t < 0.35:
				move_by(backout_dir * 300.0 * delta)
				if int(state_t * 20.0) != int((state_t - delta) * 20.0):
					Fx.dust(position, 2)
			if state_t >= 1.5:
				state = S.MOVE
				squash(Vector2(0.8, 1.25))
				Fx.burst(center(), [Px.C.sand, Px.C.white], 10)
		S.STUCK:
			step_anim(delta, false)
			if state_t >= 1.5:
				state = S.MOVE
	if bh_t > 0.0:
		_black_hole(delta)
	if room and room.is_hazard(position) and iframe_t <= 0.0 and state != S.DODGE:
		take_hit(4.0, Vector2.ZERO, "hazard")


## Test bot for frame captures: walks to the nearest enemy and attacks.
func _bot(delta: float) -> Vector2:
	_bot_t -= delta
	if fight == null or fight.enemies.is_empty():
		return Vector2.ZERO
	var best = null
	var bd := 9999.0
	for e in fight.enemies:
		if is_instance_valid(e) and not e.dead:
			var d: float = e.position.distance_to(position)
			if d < bd:
				bd = d
				best = e
	if best == null:
		return Vector2.ZERO
	var to: Vector2 = best.position - position
	if bd < 20.0:
		facing = _snap8(to)
		if _bot_t <= 0.0:
			_bot_t = 0.12
			buffer = "attack" if Game.hype < int(Game.current_special().cost) or randf() < 0.8 else "special"
			buffer_t = 0.15
		return Vector2.ZERO
	return to.normalized()


func _read_input() -> void:
	for a in ["attack", "dodge", "special"]:
		# On campus the special button opens the phone instead.
		if Input.is_action_just_pressed(a) and not (a == "special" and fight == null):
			buffer = a
			buffer_t = 0.15
	if Input.is_action_just_pressed("dash"):
		buffer = "dodge"
		buffer_t = 0.15
	if Input.is_action_just_pressed("switch"):
		Game.cycle_special()
		Audio.play("move", 0.0)


static func _snap8(v: Vector2) -> Vector2:
	return Vector2.from_angle(snappedf(v.angle(), PI / 4.0))


func _start_attack() -> void:
	buffer = ""
	combo = combo + 1 if combo_window > 0.0 and combo < 3 else 1
	state = S.ATTACK
	state_t = 0.0
	swing_hit.clear()
	_frame("idle")
	Audio.play("burst" if Game.equipped.get("weapon", "") == "fire_extinguisher" else ["swing", "swing2", "swing3"][combo - 1])
	move_by(facing * 3.0)


func _start_dodge(mv: Vector2) -> void:
	buffer = ""
	state = S.DODGE
	state_t = 0.0
	dodge_dir = mv.normalized() if mv.length() > 0.1 else facing
	iframe_t = maxf(iframe_t, 0.25)
	dodge_cd = 0.4 * (1.0 - Game.stat("dodge"))
	combo = 0
	Audio.play("dodge")
	squash(Vector2(1.3, 0.75) if absf(dodge_dir.x) > absf(dodge_dir.y) else Vector2(0.75, 1.3))
	Fx.dust(position, 4)
	if Game.quirk() == "shine" and fight:
		_shine()


## Betala's bald head catches the light: enemies close by are stunned for a moment.
func _shine() -> void:
	Game.unlock("used_shine")
	Fx.burst(center() + Vector2(0, -8), [Px.C.white, Px.C.gold], 8, null, 0, 50.0)
	var n := 0
	for e in fight.enemies:
		if not e.dead and e.position.distance_to(position) < 30.0 and e.has_method("stun"):
			e.stun()
			n += 1
	if n > 0:
		Fx.word("SHINE!", center() + Vector2(0, -22), Px.C.white)


func swing_box() -> Rect2:
	var c := center() + facing * 12.0
	return Rect2(c - Vector2(10, 8), Vector2(20, 16))


func _apply_swing() -> void:
	if fight == null:
		return
	var box := swing_box()
	var dmg := (12.0 if combo == 3 else 6.0) * Game.player_dmg_mult()
	var grooved := false
	for e in fight.enemies:
		if e.dead or swing_hit.has(e):
			continue
		if box.intersects(e.hurtbox()):
			swing_hit[e] = true
			if combo == 3 and Game.quirk() == "groove" and not grooved and on_beat(Audio.song_time(), Audio.beat_len()):
				grooved = true
				dmg *= 1.5
				Game.unlock("used_groove")
				Fx.word("ON THE BEAT!", center() + Vector2(0, -24), Px.C.pink)
			var landed: bool = e.take_hit(dmg, facing, combo == 3)
			if landed:
				fight.add_combo()
				Game.add_hype(2 if combo == 3 and Game.ally_effect("finisher_hype") else 1)
				if Game.equipped.get("weapon", "") == "fire_extinguisher":
					Fx.burst(e.center(), [Px.C.white, Px.C.mist], 8, null, 0, 60.0)
	if room and room.hit_prop(center() + facing * 12.0):
		Fx.burst(center() + facing * 14.0, [Px.C.gold], 6, self, 5)


func _spin_hits(dmg := 5.0) -> void:
	if fight == null:
		return
	var box := Rect2(center() - Vector2(20, 18), Vector2(40, 32))
	for e in fight.enemies:
		if not e.dead and not swing_hit.has(e) and box.intersects(e.hurtbox()):
			swing_hit[e] = true
			if e.take_hit(dmg * Game.player_dmg_mult(), (e.position - position).normalized(), dmg > 5.0):
				fight.add_combo()


## True when song time t sits within 0.15 of a beat from the nearest beat.
static func on_beat(t: float, beat: float) -> bool:
	var ph := fposmod(t, beat) / beat
	return ph < 0.15 or ph > 0.85


## Character quirks: Bhavya's phone, Sachan's rage, and Juicy's revenge.
func _quirks(delta: float) -> void:
	if not input_enabled or state in [S.STUCK, S.CART, S.LOCKED]:
		return
	if Game.quirk() == "phone":
		if phone_warn > 0.0:
			phone_warn -= delta
			if Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("dash"):
				phone_warn = 0.0
				Fx.word("IGNORED!", center() + Vector2(0, -20), Px.C.lime)
			elif phone_warn <= 0.0:
				_get_stuck("SCROLLING...")
				Game.tally("phone")
		else:
			phone_t -= delta
			if phone_t <= 0.0:
				phone_t = randf_range(18.0, 35.0)
				phone_warn = 0.8
				Audio.play("tick", 0.0)
				Game.unlock("used_phone")
	if Game.has_buff("upset"):
		loo_t -= delta
		if loo_t <= 0.0:
			loo_t = randf_range(14.0, 22.0)
			_get_stuck("WASHROOM BREAK!")
	if Game.rage_t > 0.0 and not _raging:
		Fx.word("DHAIRYA TOOT GAYA!", center() + Vector2(0, -22), Px.C.red)
		Fx.shake(3, 0.3)
		Audio.play("special", 0.0)
		Game.unlock("used_dhairya")
	_raging = Game.rage_t > 0.0


func _get_stuck(word: String) -> void:
	state = S.STUCK
	state_t = 0.0
	combo = 0
	Fx.word(word, center() + Vector2(0, -20), Px.C.gold)


## Pulls every enemy toward the black hole and chips at them, then collapses.
func _black_hole(delta: float) -> void:
	var before := bh_t
	bh_t -= delta
	if fight == null:
		bh_t = 0.0
		return
	var tick := int(before * 4.0) != int(bh_t * 4.0)
	for e in fight.enemies:
		if e.dead:
			continue
		var d: Vector2 = bh_pos - e.position
		if d.length() < 110.0:
			e.move_by(d.normalized() * minf(70.0 * delta, d.length()))
			if tick and d.length() < 28.0:
				e.take_hit(3.0 * Game.player_dmg_mult(), -d.normalized(), false)
	if bh_t <= 0.0:
		fight.ring_fx(bh_pos, Px.C.violet)
		Fx.burst(bh_pos, [Px.C.violet, Px.C.white, Px.C.ink], 30)
		for e in fight.enemies:
			if not e.dead and e.position.distance_to(bh_pos) < 40.0:
				e.take_hit(10.0 * Game.player_dmg_mult(), (e.position - bh_pos).normalized(), true)


func _try_special() -> void:
	buffer = ""
	var sp: Dictionary = Game.current_special()
	if fight and fight.wifi_t > 0.0:
		Fx.word("NO WIFI", center() + Vector2(0, -16), Px.C.steel)
		Audio.play("back", 0.0)
		return
	if Game.hype < int(sp.cost):
		Fx.word("NEED HYPE", center() + Vector2(0, -16), Px.C.steel)
		Audio.play("back", 0.0)
		return
	Game.add_hype(-int(sp.cost))
	Audio.play("special", 0.0)
	Fx.word(sp.name + "!", center() + Vector2(0, -18), Px.C.cyan)
	match sp.id:
		"downscale":
			Fx.flash(Color(Px.C.cyan, 0.4), 0.15)
			for e in fight.enemies:
				if not e.dead and e.position.distance_to(position) <= 48.0:
					e.downscale(2.0)
		"spin":
			state = S.SPIN
			state_t = 0.0
			swing_hit.clear()
			iframe_t = maxf(iframe_t, 1.0)
		"bass":
			Fx.shake(3, 0.3)
			fight.ring_fx(center(), Px.C.violet)
			for e in fight.enemies:
				if not e.dead:
					var d: Vector2 = e.position - position
					if d.length() < 120.0:
						e.knock = d.normalized() * 300.0
						e.take_hit(4.0, d.normalized(), false)
		"redpen":
			Fx.flash(Color(Px.C.red, 0.3), 0.2)
			fight.clear_hazards()
		"pi":
			shield_t = 3.14
			iframe_t = maxf(iframe_t, 3.14)
		"cartwheel":
			state = S.CART
			state_t = 0.0
			cart_dir = facing
			swing_hit.clear()
			iframe_t = maxf(iframe_t, 0.5)
			squash(Vector2(0.75, 1.3))
		"blackhole":
			bh_pos = position + facing * 40.0
			bh_t = 2.5
			Fx.flash(Color(Px.C.violet, 0.3), 0.15)
		"slowmo":
			Fx.foe_slow(4.0)
			Fx.flash(Color(Px.C.cyan, 0.3), 0.2)
			fight.ring_fx(center(), Px.C.cyan)
	if sp.id in ["cartwheel", "blackhole", "slowmo"]:
		Game.unlock("used_" + sp.id)


## Takes a hit. Returns true if it landed.
func take_hit(pct: float, dir: Vector2, _kind := "") -> bool:
	if iframe_t > 0.0 or state in [S.DODGE, S.BACKOUT] or dead:
		return false
	if try_backout(pct):
		return false
	var loss := Game.loss_for(pct)
	Game.hurt(pct)
	Audio.play("hurt")
	flash_t = 0.07
	iframe_t = 0.8
	knock = dir * 220.0
	state = S.HURT
	state_t = 0.0
	combo = 0
	squash(Vector2(1.25, 0.8))
	if fight:
		fight.break_combo()
	Fx.shake(1 if loss < 5.0 else (2 if loss < 10.0 else 3), 0.1 + loss * 0.01)
	Fx.hitstop(clampf(0.04 + loss * 0.006, 0.04, 0.14))
	if loss >= 0.5:
		Fx.word("-%d%%" % roundi(loss), center() + Vector2(randf_range(-4, 4), -18), Px.C.red)
	return true


## Mittal's BACKOUT ("Kunal ka backout"): once per fight, a hit that would empty
## Attendance (an SDC warning) makes him back out of the fight instead. With a
## low Badmosi meter it fails half the time. Returns true if he backed out.
func try_backout(pct: float) -> bool:
	if Game.quirk() != "backout" or fight == null or fight.backout_used or Game.assist_invincible:
		return false
	if Game.loss_for(pct) < Game.attendance:
		return false
	fight.backout_used = true
	if Game.badmosi() < 35 and randf() < 0.5:
		Fx.word("BACKOUT FAILED!", center() + Vector2(0, -24), Px.C.red)
		Game.unlock("backout_fail")
		return false
	Game.unlock("used_backout")
	Game.unlock("backout")
	state = S.BACKOUT
	state_t = 0.0
	combo = 0
	iframe_t = 2.0
	backout_dir = Vector2(-1.0 if position.x < Px.W / 2.0 else 1.0, 0.0)
	Fx.word("KUNAL KA BACKOUT!", center() + Vector2(0, -24), Px.C.gold)
	Audio.play("dodge", 0.0)
	squash(Vector2(1.3, 0.75))
	return true


func _draw() -> void:
	super._draw()
	if state == S.BACKOUT:
		sprite.visible = state_t < 0.35 or state_t > 1.3
	elif iframe_t > 0.0 and state != S.DODGE and int(iframe_t * 20.0) % 2 == 0:
		sprite.visible = false
	else:
		sprite.visible = true
	if shield_t > 0.0:
		var r := 14
		for i in 16:
			var a := i * TAU / 16.0 + shield_t * 3.0
			draw_rect(Rect2(Vector2(cos(a), sin(a) * 0.8) * r + Vector2(0, -8), Vector2.ONE * 2).abs(), Px.C.cyan)
	var weapon: String = Game.equipped.get("weapon", "")
	if state == S.ATTACK and weapon == "fire_extinguisher" and state_t < 0.25:
		# A cone of foam from the nozzle instead of a swing.
		var c0 := Vector2(5 * signf(facing.x) if absf(facing.x) > 0.1 else 0.0, -9)
		var reach := clampf(state_t / 0.12, 0.0, 1.0) * (26.0 if combo == 3 else 20.0)
		for i in 18:
			var k := fmod(i * 0.618, 1.0)
			var a := facing.angle() + (k - 0.5) * 0.9 * (0.4 + reach / 26.0)
			var d := reach * (0.3 + 0.7 * fmod(i * 0.37 + state_t * 6.0, 1.0))
			var sz := 3.0 if i % 4 == 0 else 2.0
			draw_rect(Rect2((c0 + Vector2.from_angle(a) * d).round(), Vector2(sz, sz)), Px.C.white if i % 2 == 0 else Px.C.mist)
	elif state == S.ATTACK and state_t < 0.18:
		# Swing arc made of pixel blocks.
		var c := Vector2(0, -7)
		var base := facing.angle()
		var span := 2.2
		var n := 7
		var col := Px.C.white if combo < 3 else Px.C.gold
		for i in n:
			var k := float(i) / (n - 1)
			var a := base - span / 2.0 + span * k
			var rad := 13.0 + (2.0 if combo == 3 else 0.0)
			var p := (c + Vector2(cos(a), sin(a)) * rad).round()
			draw_rect(Rect2(p, Vector2(2, 2)), col)
		# The weapon in the swing: the wooden club, or the bat or ruler you bought.
		var tip: Vector2 = (c + facing * {"cricket_bat": 17.0, "steel_ruler": 15.0}.get(weapon, 14.0)).round()
		draw_line(c.round(), tip, {"cricket_bat": Px.C.tan, "steel_ruler": Px.C.mist}.get(weapon, Px.C.brown), 2.0)
	if bh_t > 0.0:
		var c2 := bh_pos - position + Vector2(0, -6)
		draw_circle(c2.round(), 7.0, Px.C.dark)
		for i in 14:
			var a3 := i * TAU / 14.0 - bh_t * 9.0
			var r3 := 10.0 + 3.0 * sin(bh_t * 6.0 + i)
			draw_rect(Rect2((c2 + Vector2(cos(a3), sin(a3) * 0.7) * r3).round(), Vector2(2, 2)), Px.C.violet if i % 2 == 0 else Px.C.white)
	if phone_warn > 0.0:
		draw_rect(Rect2(-3, -30, 6, 9), Px.C.dark)
		draw_rect(Rect2(-2, -29, 4, 6), Px.C.cyan if int(phone_warn * 12.0) % 2 == 0 else Px.C.white)
	if Game.rage_t > 0.0 and int(Game.rage_t * 10.0) % 2 == 0:
		draw_rect(Rect2(-7, -17, 14, 1), Px.C.red)
	if state == S.SPIN:
		for i in 12:
			var a2 := i * TAU / 12.0 + state_t * 20.0
			draw_rect(Rect2((Vector2(cos(a2), sin(a2)) * 16 + Vector2(0, -7)).round(), Vector2(2, 2)), Px.C.gold)
