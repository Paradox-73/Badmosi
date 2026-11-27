class_name ChestOpen
extends Node2D
## Opening a campus chest: pay or leave it, then the chest shakes and glows in
## its rarity's colour, bursts into pixels, and a card shows what was inside.

signal done(opened: bool)

const SHAKE := 1.4
const BURST := 0.5

var kind := "box"
var phase := "ask"     # ask, shake, burst, result
var t := 0.0
var reward := {}
var note := ""
var menu: MenuList
var bits := []         # burst pixels: [position, velocity, colour]
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	z_index = 60
	rng.randomize()
	var cost := int(Chests.KINDS[kind].cost)
	menu = MenuList.new([
		{"text": "OPEN IT" if cost == 0 else "PAY %d BP AND OPEN IT" % cost, "on": _open},
		{"text": "LEAVE IT", "on": func(): _finish(false)},
	], 180)
	menu.position = Vector2(Px.W / 2.0, 160)
	menu.back.connect(func(): _finish(false))
	add_child(menu)
	Audio.play("door", 0.0)


func _open() -> void:
	var r := Chests.open(kind, rng)
	if r.has("error"):
		note = r.error
		Audio.play("wrong", 0.0)
		return
	reward = r
	menu.queue_free()
	menu = null
	phase = "shake"
	t = 0.0


func _finish(opened: bool) -> void:
	done.emit(opened)
	queue_free()


func _col() -> Color:
	return Px.col(Chests.RARITY_COL.get(reward.get("rarity", "common"), "steel"))


func _process(delta: float) -> void:
	var before := t
	t += delta
	queue_redraw()
	for b in bits:
		b[1].y += 240.0 * delta
		b[0] += b[1] * delta
	match phase:
		"ask":
			if Game.autoplay and t > 0.8 and note == "":
				_open()
		"shake":
			# Ticks speed up as the lid strains.
			var rate := 4.0 + t * 8.0
			if int(before * rate) != int(t * rate):
				Audio.play("tick", 0.1)
			if t >= SHAKE:
				phase = "burst"
				t = 0.0
				var c := _col()
				for i in 40:
					var a := rng.randf_range(PI * 1.1, PI * 1.9)
					bits.append([Vector2(Px.W / 2.0, 84), Vector2.from_angle(a) * rng.randf_range(60, 170), [c, Px.C.white, c.lightened(0.3)][i % 3]])
				Audio.play("wrong" if reward.rarity == "cursed" else ("card" if reward.rarity == "epic" else "burst"), 0.0)
				Fx.shake(2 if reward.rarity == "common" else 3, 0.25)
		"burst":
			if t >= BURST:
				phase = "result"
				t = 0.0
				Audio.play("coin" if reward.kind == "bp" else "select", 0.0)
		"result":
			if (t > 0.4 and (Input.is_action_just_pressed("accept") or Input.is_action_just_pressed("cancel"))) or (Game.autoplay and t > 2.0):
				_finish(true)


func _unhandled_input(e: InputEvent) -> void:
	if phase == "result" and t > 0.4 and e is InputEventMouseButton and e.pressed:
		get_viewport().set_input_as_handled()
		_finish(true)


func _draw() -> void:
	draw_rect(Rect2(0, 0, Px.W, Px.H), Color(Px.C.ink, 0.82))
	var k: Dictionary = Chests.KINDS[kind]
	var base := Vector2(Px.W / 2.0, 100)
	match phase:
		"ask":
			Px.text_c(self, k.name, Px.W / 2.0, 30, Px.C.gold, 16)
			CampusChest.paint(self, base, kind, false, 4, t)
			var odds := ""
			var total := 0
			for r in Chests.RARITIES:
				total += int(k.weights[r])
			for r in Chests.RARITIES:
				odds += "%s %d%%  " % [r.to_upper(), roundi(100.0 * k.weights[r] / total)]
			Px.text_c(self, odds.strip_edges(), Px.W / 2.0, 112, Px.C.mist)
			var line := "FREE. MOSTLY SNACKS AND SMALL CHANGE." if int(k.cost) == 0 else "COSTS %d BP. IT CAN HOLD LESS THAN THAT." % k.cost
			Px.text_c(self, line, Px.W / 2.0, 124, Px.C.white)
			Px.text_c(self, note if note != "" else "YOUR BP: %d" % Game.bp, Px.W / 2.0, 140, Px.C.red if note != "" else Px.C.gold)
		"shake":
			var k2 := t / SHAKE
			# The glow starts white and turns the rarity's colour halfway: the tell.
			var glow: Color = Px.C.white.lerp(_col(), clampf(k2 * 2.0 - 0.6, 0.0, 1.0))
			for i in 3:
				var rad := 22.0 + i * 8.0 + 6.0 * k2 + 2.0 * sin(t * 20.0 + i)
				var g := Color(glow, (0.35 - i * 0.1) * k2)
				draw_rect(Rect2(base + Vector2(-rad, -rad - 20), Vector2(rad, rad) * 2.0), g)
			var amp := 1.0 + k2 * 3.0
			var off := Vector2(roundf(sin(t * 55.0) * amp), roundf(cos(t * 41.0) * amp * 0.5))
			CampusChest.paint(self, base + off, kind, false, 4, t)
			Px.text_c(self, "...", Px.W / 2.0, 120, Px.C.white)
		"burst", "result":
			if phase == "burst":
				draw_rect(Rect2(0, 0, Px.W, Px.H), Color(_col(), 0.5 * (1.0 - t / BURST)))
			CampusChest.paint(self, base + Vector2(0, -18 if phase == "result" else 0), kind, true, 4 if phase == "burst" else 3, t)
			if phase == "result":
				_draw_card()
	for b in bits:
		draw_rect(Rect2(b[0].round(), Vector2(2, 2)), b[2])


## The result card: rarity, a picture of the reward and what it does.
func _draw_card() -> void:
	var r := Rect2(62, 106, 260, 76)
	Px.panel(self, r, Px.C.night, _col())
	Px.text_c(self, str(reward.rarity).to_upper() + "!", Px.W / 2.0, r.position.y + 6, _col(), 16)
	var tx := r.position.x + 10
	if reward.id != "" and Items.DATA.has(reward.id):
		var it := Items.get_item(reward.id)
		var ic := Px.icon(it.sprite)
		if ic:
			draw_texture_rect(ic, Rect2(r.position + Vector2(10, 32), Vector2(24, 24)), false)
		else:
			var tex := Px.char_tex(Game.pix_look().merged(it.get("look", {}), true), "idle")
			draw_texture(tex, r.position + Vector2(14, 56 - tex.get_height()))
		tx += 32
	var lines := DialogueBox.wrap_text(reward.text, int((r.end.x - 10 - tx) / 6))
	for i in mini(2, lines.size()):
		Px.text(self, lines[i], Vector2(tx, r.position.y + 34 + i * 11), Px.C.white)
	if t > 0.4 and int(t * 3.0) % 2 == 0:
		Px.text(self, "J >", Vector2(r.end.x - 24, r.end.y - 12), Px.C.gold)
