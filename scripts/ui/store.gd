class_name Store
extends Node2D
## The shop, bag and skill screens. One layout: a list on the left, the picked
## row's details on the right, Badmosi Points along the bottom.
##   Store.new("shop", hub SHOPS entry)  that shop's items: buy them, or equip what you own
##   Store.new("bag")                    weapon, hat and outfit slots, and food found in chests
##   Store.new("skills")                 the skills: buy the next rank

signal closed

const DETAIL := Rect2(206, 66, 158, 116)

var mode := "shop"
var shop := {}
var note := ""
var bad_t := 0.0      # > 0 after a refusal: the note is red and the details shake
var t := 0.0
var menu: MenuList


func _init(m := "shop", s := {}) -> void:
	mode = m
	shop = s


func _ready() -> void:
	z_index = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	menu = MenuList.new([], 184)
	menu.center = false
	menu.position = Vector2(110, 66)
	menu.back.connect(close)
	add_child(menu)
	_build()
	match mode:
		"shop":
			note = "%s IS ON ITS WAY." % Game.order_item if shop.shop == "phone" and Game.truffles_t >= 0.0 else shop.lines.pick_random()
		"bag":
			note = "LEFT/RIGHT: CHANGE WHAT YOU WEAR. J: EAT FOOD FROM CHESTS."
		"skills":
			note = "EVERY RANK LASTS THE WHOLE RUN."


func close() -> void:
	# Whatever is on screen now wears the new hat, outfit and weapon.
	var p = Game.main.screen.get("player") if Game.main and Game.main.screen else null
	if p is Actor:
		p.set_look(Game.pix_look())
	closed.emit()
	queue_free()


## What pressing an item in a shop does: buys it, or equips or takes off one
## you own. Returns [done, note]; note is "" for a plain purchase.
static func press(id: String) -> Array:
	var it := Items.get_item(id)
	if Items.equippable(id) and Game.owns(id):
		if Game.equipped.get(it.kind, "") == id:
			Game.unequip(it.kind)
			return [true, "TOOK OFF THE %s." % it.name]
		Game.equip(id)
		return [true, "%s EQUIPPED." % it.name]
	var why := Game.buy(id)
	if why != "":
		return [false, why]
	if it.effect.get("order", false):
		return [true, "ORDER PLACED. THE RIDER LEAVES THE GATE IN %d S." % int(Game.ORDER_WAIT)]
	return [true, "BOUGHT AND EQUIPPED: %s." % it.name if Items.equippable(id) else ""]


const WHERE := {"bhaskara": "BHASKARA CANTEEN", "stationery": "BHASKARA TUCK SHOP", "sports": "KIT STALL BY THE GROUND"}


## The priciest skill rank or weapon the player can afford right now, for the
## after-club card: [what and its price, where to get it], or [] when nothing fits.
static func next_upgrade() -> Array:
	var best := []
	var top := 0
	for sid in Skills.ORDER:
		var c := Game.next_skill_cost(sid)
		if c > top and c <= Game.bp:
			top = c
			best = ["%s %s, %d BP" % [Skills.get_skill(sid).name, _roman(Game.skill_rank(sid) + 1), c], "ESC > SKILLS"]
	for id in Items.DATA:
		var it := Items.get_item(id)
		if it.kind == "weapon" and not Game.owns(id) and int(it.price) > top and int(it.price) <= Game.bp:
			top = int(it.price)
			best = ["%s, %d BP" % [it.name, it.price], WHERE.get(it.shop, "THE SHOPS")]
	return best


func _build() -> void:
	var rows := []
	match mode:
		"shop":
			for id in Items.in_shop(shop.shop):
				rows.append({"text": _item_row(id), "id": id, "on": func(): _press(id)})
		"bag":
			for s in Items.SLOTS:
				rows.append({"text": s.to_upper(), "slot": s, "value": func(): return _slot_item(s).get("name", "NONE"),
					"change": func(d): _cycle(s, d)})
			for id in Items.DATA:
				if Game.owns(id) and not Items.equippable(id):
					rows.append({"text": "EAT %s  X%d" % [Items.get_item(id).name, int(Game.inventory[id])], "id": id, "on": func(): _eat(id)})
		"skills":
			for sid in Skills.ORDER:
				rows.append({"text": "%-19s %s" % [Skills.get_skill(sid).name, _pips(sid)], "skill": sid, "on": func(): _learn(sid)})
	rows.append({"text": "LEAVE" if mode == "shop" else "BACK", "on": close})
	var keep := menu.sel
	menu.items = rows
	menu.sel = mini(keep, rows.size() - 1)


func _item_row(id: String) -> String:
	var it := Items.get_item(id)
	var state := "%d BP" % Game.price_of(id)
	if Game.equipped.get(it.kind, "") == id:
		state = "ON"
	elif Items.equippable(id) and Game.owns(id):
		state = "OWNED"
	return "%-13s %7s" % [it.name, state]


func _pips(sid: String) -> String:
	var r := Game.skill_rank(sid)
	return "[%s%s]" % ["#".repeat(r), "-".repeat(int(Skills.get_skill(sid).max) - r)]


static func _roman(n: int) -> String:
	return ["", "I", "II", "III", "IV", "V"][clampi(n, 0, 5)]


func _slot_item(slot: String) -> Dictionary:
	return Items.get_item(Game.equipped.get(slot, ""))


## Steps a bag slot through NONE and every owned item for it.
func _cycle(slot: String, d: int) -> void:
	var opts := [""] + Items.DATA.keys().filter(func(i): return Items.get_item(i).kind == slot and Game.owns(i))
	var i := opts.find(Game.equipped.get(slot, ""))
	var next: String = opts[(i + d + opts.size()) % opts.size()]
	if next == "":
		Game.unequip(slot)
	else:
		Game.equip(next)
	Game.save_run()


func _press(id: String) -> void:
	var r := press(id)
	if not r[0]:
		_refuse(r[1])
		return
	Audio.play("buy", 0.0)
	note = r[1] if r[1] != "" else shop.lines.pick_random()
	_build()


func _eat(id: String) -> void:
	var why := Game.use_item(id)
	if why != "":
		_refuse(why)
		return
	Audio.play("buy", 0.0)
	note = "ATE THE %s." % Items.get_item(id).name
	_build()


func _learn(sid: String) -> void:
	var why := Game.buy_skill(sid)
	if why != "":
		_refuse(why)
		return
	Audio.play("semup", 0.0)
	note = "%s IS NOW RANK %s." % [Skills.get_skill(sid).name, _roman(Game.skill_rank(sid))]
	_build()


func _refuse(why: String) -> void:
	note = why
	bad_t = 0.4
	Audio.play("wrong", 0.0)


func _process(delta: float) -> void:
	t += delta
	bad_t = maxf(0.0, bad_t - delta)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, Px.W, Px.H), Color(Px.C.ink, 0.8))
	var title: String = "BAG - WHAT YOU WEAR AND CARRY" if mode == "bag" else ("SKILLS - SPEND BP ON RANKS" if mode == "skills" else shop.title)
	# Who is talking, and what they say.
	var sx := 12.0
	if mode == "shop":
		var tex := Px.char_tex(shop.look, "idle")
		draw_texture_rect(tex, Rect2(Vector2(14, 50 - tex.get_height() * 2), tex.get_size() * 2), false)
		sx = 52.0
	Px.panel(self, Rect2(sx, 20, Px.W - 12 - sx, 28), Px.C.ink, Px.C.red if bad_t > 0.0 else Px.C.mist)
	var said: String = (shop.who + ": " if mode == "shop" else "") + note
	var lines := DialogueBox.wrap_text(said, int((Px.W - 24 - sx) / 6))
	for i in mini(2, lines.size()):
		Px.text(self, lines[i], Vector2(sx + 6, 24 + i * 10), Px.C.red if bad_t > 0.0 else Px.C.white)
	Px.panel(self, Rect2(12, 50, Px.W - 24, 152), Px.C.night, Px.C.gold)
	Px.text_c(self, title, Px.W / 2.0, 54, Px.C.gold)
	var shake := Vector2(roundf(sin(t * 60.0) * 2.0) if bad_t > 0.0 else 0.0, 0)
	Px.panel(self, Rect2(DETAIL.position + shake, DETAIL.size), Px.C.ink, Px.C.plum)
	var row: Dictionary = menu.items[menu.sel] if not menu.items.is_empty() else {}
	var o := DETAIL.position + shake + Vector2(8, 6)
	if row.has("skill"):
		_draw_skill(row.skill, o)
	elif row.has("slot"):
		_draw_slot(row.slot, o)
	elif row.has("id"):
		_draw_item(row.id, o)
	else:
		Px.text(self, "SEE YOU AGAIN." if mode == "shop" else "BACK TO THE GAME.", o + Vector2(0, 4), Px.C.steel)
	Px.text(self, "BP %d   ATTENDANCE %d%%   HYPE %d" % [Game.bp, roundi(Game.attendance), Game.hype], Vector2(20, 188), Px.C.gold)
	var hint := "K: LEAVE" if mode == "shop" else "K: BACK"
	Px.text(self, hint, Vector2(Px.W - 20 - Px.text_w(hint), 188), Px.C.steel)


## A 36 x 36 picture of an item: its icon, or the player trying it on.
func _draw_pic(id: String, o: Vector2) -> void:
	var it := Items.get_item(id)
	var ic := Px.icon(it.get("sprite", ""))
	if ic:
		draw_texture_rect(ic, Rect2(o, Vector2(36, 36)), false)
	else:
		var tex := Px.char_tex(Game.pix_look().merged(it.get("look", {}), true), "idle")
		draw_texture_rect(tex, Rect2(o + Vector2(2, 36 - tex.get_height() * 2), tex.get_size() * 2), false)


func _draw_item(id: String, o: Vector2) -> void:
	var it := Items.get_item(id)
	_draw_pic(id, o)
	Px.text(self, it.name, o + Vector2(42, 2), Px.C.gold)
	Px.text(self, {"food": "FOOD", "weapon": "WEAPON", "hat": "HAT", "outfit": "OUTFIT"}[it.kind], o + Vector2(42, 13), Px.C.steel)
	var mine := Game.owns(id)
	var can := Game.bp >= Game.price_of(id)
	if mode == "bag":
		Px.text(self, "X%d IN THE BAG" % int(Game.inventory.get(id, 0)), o + Vector2(42, 24), Px.C.white)
	else:
		Px.text(self, "%d BP" % Game.price_of(id), o + Vector2(42, 24), Px.C.white if can or mine else Px.C.red)
	var y := 46.0
	for l in DialogueBox.wrap_text(it.desc, 24):
		Px.text(self, l, o + Vector2(0, y), Px.C.mist)
		y += 10
	var state := "J: BUY"
	var col: Color = Px.C.lime
	if mode == "bag":
		state = "J: EAT ONE"
	elif Items.equippable(id) and mine:
		state = "ON. J: TAKE IT OFF" if Game.equipped.get(it.kind, "") == id else "OWNED. J: EQUIP"
	elif not can:
		state = "NEED %d MORE BP" % (Game.price_of(id) - Game.bp)
		col = Px.C.red
	Px.text(self, state, o + Vector2(0, 94), col)


func _draw_slot(slot: String, o: Vector2) -> void:
	var tex := Px.char_tex(Game.pix_look(), "walk1" if int(t * 3.0) % 2 == 0 else "idle")
	draw_texture_rect(tex, Rect2(o + Vector2(0, 60 - tex.get_height() * 3), tex.get_size() * 3), false)
	var it := _slot_item(slot)
	Px.text(self, slot.to_upper(), o + Vector2(54, 2), Px.C.steel)
	Px.text(self, it.get("name", "NONE"), o + Vector2(54, 13), Px.C.gold)
	Px.text(self, "< > CHANGE", o + Vector2(54, 26), Px.C.steel)
	var desc: String = it.get("desc", "NOTHING ON. THE SHOPS ON CAMPUS SELL ONE.")
	var y := 66.0
	for l in DialogueBox.wrap_text(desc, 24):
		Px.text(self, l, o + Vector2(0, y), Px.C.mist)
		y += 10


## A skill's rank, what it does now, what the next rank gives and its cost.
func _draw_skill(sid: String, o: Vector2) -> void:
	var sk := Skills.get_skill(sid)
	var r := Game.skill_rank(sid)
	var cost := Game.next_skill_cost(sid)
	Px.text(self, sk.name, o, Px.C.gold)
	for i in int(sk.max):
		draw_rect(Rect2(o + Vector2(i * 14, 13), Vector2(12, 6)), Px.C.lime if i < r else Px.C.plum)
	Px.text(self, "RANK %d/%d" % [r, sk.max], o + Vector2(int(sk.max) * 14 + 4, 12), Px.C.white)
	Px.text(self, "NOW", o + Vector2(0, 28), Px.C.steel)
	Px.text(self, _scaled(sk.desc, r) if r > 0 else "NOT LEARNED", o + Vector2(0, 38), Px.C.white)
	Px.text(self, "NEXT RANK", o + Vector2(0, 52), Px.C.steel)
	if cost < 0:
		Px.text(self, "MAXED OUT", o + Vector2(0, 62), Px.C.lime)
		return
	Px.text(self, _scaled(sk.desc, r + 1), o + Vector2(0, 62), Px.C.white)
	var can := Game.bp >= cost
	Px.text(self, "COST %d BP" % cost, o + Vector2(0, 78), Px.C.white if can else Px.C.red)
	Px.text(self, "J: LEARN" if can else "NEED %d MORE BP" % (cost - Game.bp), o + Vector2(0, 94), Px.C.lime if can else Px.C.red)


## A per-rank line such as "+5% MOVE SPEED" for n ranks: "+15% MOVE SPEED".
static func _scaled(desc: String, n: int) -> String:
	var m := RegEx.create_from_string("\\d+").search(desc)
	if m == null:
		return desc
	return desc.substr(0, m.get_start()) + str(int(m.get_string()) * n) + desc.substr(m.get_end())
