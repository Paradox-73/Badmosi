extends SceneTree
## Rule tests: Attendance penalties, SDC warnings, SEM UP, specials, the 404
## expression check, the room parser and the piano's note columns.
## godot --headless --path . --script res://tools/run_tests.gd

var _done := false
var fails := 0
var passes := 0
# Loaded at run time: scripts that use the Game autoload fail to compile before it exists.
var T
var Qs
var Mt
var DB


func check(cond: bool, name: String) -> void:
	if cond:
		passes += 1
	else:
		fails += 1
		print("FAIL ", name)


## Mittal's backout, Gathik's slowmo, the music stems and achievements.
func _test_wave2c(G) -> void:
	var Fxn = root.get_node("Fx")
	var Au = root.get_node("Audio")
	check(Roster.ORDER.size() == 22 and Roster.ORDER.has("batra"), "the roster has 22 characters with Batra")
	check(Roster.ORDER.all(func(id): return Roster.get_char(id).get("clubs") is Array), "every character lists their clubs")
	# BACKOUT: a hit that would empty Attendance is dodged once per fight.
	G.new_run()
	G.character = "mittal"
	G.meter = {"good": 80, "helpful": 80, "fun": 80}
	var FightS = load("res://scripts/fight/fight.gd")
	var PlayerS = load("res://scripts/fight/player.gd")
	var f = FightS.new()
	var p = PlayerS.new()
	p.fight = f
	G.attendance = 5.0
	check(not p.take_hit(30.0, Vector2.RIGHT), "backout: the killing hit does not land")
	check(is_equal_approx(G.attendance, 5.0) and G.sdc == 0 and p.state == PlayerS.S.BACKOUT, "backout: no Attendance lost, no SDC, Mittal backs out")
	p.state = PlayerS.S.MOVE
	p.iframe_t = 0.0
	check(p.take_hit(30.0, Vector2.RIGHT) and G.sdc == 1, "backout: the second killing hit in the same fight lands")
	p.iframe_t = 0.0
	G.attendance = 100.0
	var f2 = FightS.new()
	p.fight = f2
	check(p.take_hit(5.0, Vector2.RIGHT) and G.attendance < 100.0 and not f2.backout_used, "backout: an ordinary hit lands and does not use it up")
	p.iframe_t = 0.0
	p.state = PlayerS.S.MOVE
	G.attendance = 2.0
	check(not p.take_hit(30.0, Vector2.RIGHT) and f2.backout_used, "backout: a new fight gives a new backout")
	G.character = "kanav"
	p.iframe_t = 0.0
	p.state = PlayerS.S.MOVE
	var f3 = FightS.new()
	p.fight = f3
	G.attendance = 2.0
	var before: int = G.sdc
	check(p.take_hit(30.0, Vector2.RIGHT) and G.sdc == before + 1, "only Mittal backs out")
	p.free()
	for x in [f, f2, f3]:
		x.free()
	# SLOWMO: enemies run at 30% for the duration, then ease back to full speed.
	G.character = "gathik"
	check(G.unlocked_specials()[0].id == "slowmo", "Gathik starts with SLOWMO")
	check(is_equal_approx(Fxn.foe_dt(1.0), 1.0), "slowmo: enemies at full speed before")
	Fxn.foe_slow(4.0)
	check(is_equal_approx(Fxn.foe_dt(1.0), 0.3), "slowmo: enemies at 30%")
	Fxn.tick_foe(3.9)
	check(is_equal_approx(Fxn.foe_dt(1.0), 0.3) and is_equal_approx(Fxn.foe_amount(), 1.0), "slowmo: still 30% just before it ends")
	Fxn.tick_foe(0.2)
	Fxn.tick_foe(0.5)
	check(Fxn.foe_k > 0.3 and Fxn.foe_k <= 1.0, "slowmo: speed eases back")
	Fxn.tick_foe(1.0)
	check(is_equal_approx(Fxn.foe_dt(1.0), 1.0) and Fxn.foe_amount() == 0.0, "slowmo: full speed after")
	# Music stems by Attendance and SDC warnings.
	check(Au.layer_mix(100.0, 0, false) == [0.0, 0.0, 0.0], "music: calm when safe")
	var mid: Array = Au.layer_mix(45.0, 0, false)
	check(mid[0] > 0.5 and mid[1] < mid[0], "music: drums come in before the bass as Attendance drops")
	check(Au.layer_mix(15.0, 0, false)[0] == 1.0 and Au.layer_mix(15.0, 0, false)[1] == 1.0, "music: full danger at low Attendance")
	var warned: Array = Au.layer_mix(100.0, 2, false)
	check(warned[0] == 1.0 and warned[1] > 0.0, "music: two SDC warnings bring in the drums at full Attendance")
	check(Au.layer_mix(100.0, 0, true)[2] == 1.0 and Au.layer_mix(100.0, 0, false)[2] == 0.0, "music: the boss layer only in boss fights")
	check(Au.layered("fight") and not Au.layered("dance"), "music: rhythm songs carry no stems")
	check(not Au.layered("theme_batra"), "music: theme songs, never heard on campus, carry no stems")
	# The loading screen renders a character's stems ahead, one per frame (the web build has no threads).
	Au._prewarm.clear()
	Au.prewarm_layers("gupta")
	check(Au.prewarm_left() == Au.LAYERED.size(), "music: every layered song's stems are queued")
	for i in 10:
		Au._process(0.016)
	check(Au.prewarm_left() == 0 and Au.LAYERED.all(func(s): return Au._layer_streams.has(s + "|gupta")), "music: queued stems render one per frame")
	# The difficulty picker sits inside the main menu's panel, and its lines fit it.
	var MM = load("res://scripts/ui/main_menu.gd").new()
	root.add_child(MM)
	MM._new_game()
	var dm = MM.diff_menu
	var P = root.get_node("Px")
	var panel := Rect2(P.W / 2.0 - 90, 74, 180, 128)
	check(panel.encloses(Rect2(dm.position.x - dm.width / 2.0, dm.position.y, dm.width, 12 + dm.items.size() * dm.row_h)), "difficulty picker: title and rows inside the menu panel")
	for d in MM.DESC:
		for line in load("res://scripts/ui/ui_chrome.gd").wrap(d, MM.DESC_WRAP):
			check(P.text_w(line) <= panel.size.x - 8, "difficulty picker: '%s' fits the panel" % line)
	MM.queue_free()
	var st: Array = Au._render_layers("fight", "batra")
	var st2: Array = Au._render_layers("fight", "kanav")
	var base: AudioStreamWAV = Au._render_song("fight")
	check(st.size() == 3 and st.all(func(w): return w.data.size() == base.data.size()), "music: every stem is as long as its song")
	check(st[1].data != st2[1].data, "music: each character gets their own bass line")
	# Achievements: unlocks persist through the options file.
	G.achievements = {}
	G.unlock("expelled")
	G.unlock("expelled")
	var saved = JSON.parse_string(FileAccess.get_file_as_string(G.opts_path))
	check(saved.get("achievements", {}).has("expelled"), "achievements: an unlock is saved")
	G.achievements = {}
	G.load_options()
	check(G.achievements.has("expelled") and not G.opts.has("achievements"), "achievements: unlocks load back")
	G.new_run()
	G.tallies["laps"] = 9
	G.tally("laps")
	check(G.achievements.has("laps_10"), "achievements: the 10th lap unlocks TEN KILOMETRES")
	for q in Roster.QUIRKS:
		G.unlock("used_" + q)
	check(G.achievements.has("all_quirks"), "achievements: using every quirk unlocks SIGNATURE MOVES")
	var n_ach: int = load("res://scripts/data/achievements.gd").DATA.size()
	check(n_ach >= 12 and n_ach <= 20, "achievements: 12 to 20 of them")
	check(PlayerS.on_beat(2.02, 0.5) and PlayerS.on_beat(1.98, 0.5) and not PlayerS.on_beat(2.25, 0.5), "groove: on-beat window")
	DirAccess.remove_absolute(G.opts_path)


func _process(_d: float) -> bool:
	if _done:
		return true
	_done = true
	var G = root.get_node("Game")
	G.slot = 0  # autosaves go to a file no player slot uses
	G.opts_path = "user://test_options.json"   # unlocks in the tests never reach the player's achievements
	G.achievements = {}
	# Attendance and difficulty, with a character that has no guard perk.
	G.character = "betala"
	G.difficulty = 1
	G.new_run()
	G.hurt(10.0)
	check(is_equal_approx(G.attendance, 90.0), "SD: 10% mistake costs 10%")
	G.difficulty = 0
	G.attendance = 100.0
	G.hurt(10.0)
	check(is_equal_approx(G.attendance, 95.0), "HD halves penalties")
	G.difficulty = 2
	G.attendance = 100.0
	G.hurt(10.0)
	check(is_equal_approx(G.attendance, 85.0), "8-BIT multiplies penalties by 1.5")
	G.difficulty = 1
	G.assist_invincible = true
	G.attendance = 100.0
	G.hurt(50.0)
	check(is_equal_approx(G.attendance, 100.0), "invincible assist blocks losses")
	G.assist_invincible = false
	# Character perks.
	G.character = "tyagi"
	G.attendance = 100.0
	G.hurt(10.0)
	check(is_equal_approx(G.attendance, 93.0), "Tyagi's guard perk cuts a 10% loss to 7%")
	G.character = "dhulli"
	G.bp = 0
	G.add_bp(100)
	G.add_bp(-30)
	check(G.bp == 100, "Dhulli earns 30% more BP, spending is not scaled")
	G.add_buff("power")
	var hit: float = G.player_dmg_mult()
	G.end_club_buffs()
	check(not G.has_buff("power") and G.player_dmg_mult() < hit, "a food buff lasts one club")
	for cid in Roster.ORDER:
		var lines: Array = Roster.perk_lines(cid)
		var has_bad: bool = lines.any(func(l): return not l[1]) or Roster.get_char(cid).has("quirk")
		check(lines.any(func(l): return l[1]) and has_bad, cid + " has a buff and a nerf or quirk")
	G.character = "sodhi"
	check(G.unlocked_specials()[0].id == "cartwheel", "Sodhi starts with the cartwheel")
	G.character = "nirbhay"
	check(G.unlocked_specials()[0].id == "blackhole", "Nirbhay starts with the black hole")
	G.character = "sachan"
	G.rage_t = 0.0
	G.dhairya = 100.0
	for i in 12:
		G.attendance = 100.0
		G.hurt(10.0)
	check(G.rage_t > 0.0, "enough hits empty Sachan's patience into rage")
	G.rage_t = 0.0
	G.character = "betala"
	# Freed clubs as allies.
	G.new_run()
	G.bp = 100
	check(G.fine(30) == 30, "a fine costs full price before DebSoc is freed")
	G.cards["debsoc"] = "straight"
	check(G.fine(30) == 15 and G.bp == 55, "freed DebSoc halves fines")
	G.cards["vinci"] = "straight"
	G.attendance = 100.0
	G.hurt(10.0)
	check(is_equal_approx(G.attendance, 91.0), "freed Vinci cuts losses by 10%")
	# SDC warnings: 0% Attendance is a warning and a refill to 50%; the 3rd expels.
	G.new_run()
	var warned := []
	var detained := [false]
	G.sdc_warning.connect(func(n): warned.append(n))
	G.detained.connect(func(): detained[0] = true)
	G.attendance = 5.0
	G.hurt(10.0)
	check(is_equal_approx(G.attendance, 50.0) and G.sdc == 1 and warned == [1] and not detained[0], "0% Attendance is SDC warning 1 and refills to 50%")
	G.sdc = 1
	G.beat_club("parvaaz", "straight")
	check(G.sdc == 0, "freeing Parvaaz clears one SDC warning")
	G.sdc = 1
	G.attendance = 5.0
	G.hurt(10.0)
	check(G.sdc == 2 and not detained[0] and not G.is_detained(), "the 2nd SDC warning still plays on")
	G.attendance = 5.0
	G.hurt(10.0)
	check(G.sdc == 3 and detained[0] and G.is_detained() and warned == [1, 2], "the 3rd SDC warning mails the parents")
	detained[0] = false
	G.hurt(10.0)
	check(G.sdc == 3 and not detained[0], "hits before the reset add no 4th warning")
	var mails: Array = load("res://scripts/club_room.gd").PARENT_MAILS
	check(mails.size() >= 10, "at least 10 different charges for the parents' email")
	for m in mails:
		check(String(m[0]).length() <= 37 and m[1].size() == 2 and m[1].all(func(l): return String(l).length() <= 46) and int(m[2]) > 0,
			"the email about %s fits the letter and has a fine" % m[0])
	# Items, skills and the Badmosi meter.
	G.new_run()
	G.character = "betala"
	var base_dmg: float = G.player_dmg_mult()
	G.bp = 100
	check(G.buy("steel_ruler") != "" and G.bp == 100 and not G.owns("steel_ruler"), "a weapon you can't afford is not bought")
	G.bp = Items.get_item("steel_ruler").price
	check(G.buy("steel_ruler") == "" and G.bp == 0 and G.equipped.get("weapon") == "steel_ruler", "buying a weapon pays for it and equips it")
	check(is_equal_approx(G.player_dmg_mult(), base_dmg * 1.1), "the steel ruler adds 10% fight damage")
	check(G.buy("steel_ruler") != "", "a weapon is bought only once")
	G.unequip("weapon")
	check(is_equal_approx(G.player_dmg_mult(), base_dmg), "unequipping removes the bonus")
	G.inventory["fire_extinguisher"] = 1
	G.equip("fire_extinguisher")
	check(G.stat("admin_dmg") >= 1.0 and G.stat("knockback") > 0.0, "the extinguisher hits the Admin harder and shoves further")
	G.bp = 1000
	G.attendance = 50.0
	check(G.buy("chai") == "" and is_equal_approx(G.attendance, 70.0) and not G.owns("chai"), "food from the registry is eaten at once")
	var spd: float = G.speed_mult()
	G.bp = 10000
	check(G.buy_skill("hustle") == "" and G.skill_rank("hustle") == 1, "a skill rank can be bought")
	check(is_equal_approx(G.speed_mult(), spd + 0.05), "Hustle rank 1 adds 5% move speed")
	G.buy_skill("hustle")
	G.buy_skill("hustle")
	check(G.skill_rank("hustle") == 3 and G.next_skill_cost("hustle") == -1 and G.buy_skill("hustle") != "", "a skill stops at max rank")
	check(is_equal_approx(G.speed_mult(), spd + 0.15), "Hustle rank 3 adds 15% move speed")
	G.shift_meter("fun", 500)
	check(G.meter.fun == 100, "a meter part stops at 100")
	G.shift_meter("good", -500)
	check(G.meter.good == 0, "a meter part stops at 0")
	check(G.badmosi() == roundi((0 + 50 + 100) / 3.0), "the Badmosi meter is the average of its parts")
	for sid in Skills.ORDER:
		var sk: Dictionary = Skills.get_skill(sid)
		check(sk.cost.size() == sk.max and Roster.PERK_NAMES.has(sk.effect), sid + " has a cost per rank and a real stat")
	for iid in Items.DATA:
		check(Items.get_item(iid).has_all(["name", "kind", "price", "shop", "desc", "effect", "sprite"]), iid + " has every item field")
	# Chests, the bet and the shop path. Loaded at run time: they use the autoloads.
	var Ch = load("res://scripts/data/chests.gd")
	var St = load("res://scripts/ui/store.gd")
	var PxN = root.get_node("Px")
	# Chests: rarity rolls follow each kind's weights, within 2 points over 20000 seeded rolls.
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for kind in Ch.KINDS:
		var w: Dictionary = Ch.KINDS[kind].weights
		var total := 0
		for r in Ch.RARITIES:
			total += int(w[r])
		var seen := {}
		for i in 20000:
			var r: String = Ch.roll_rarity(w, rng)
			seen[r] = int(seen.get(r, 0)) + 1
		var worst := 0.0
		for r in Ch.RARITIES:
			worst = maxf(worst, absf(100.0 * int(seen.get(r, 0)) / 20000.0 - 100.0 * int(w[r]) / total))
		check(worst < 2.0, "%s chest rarities match their weights (off by %.2f points)" % [kind, worst])
	G.new_run()
	G.bp = 100
	var shut: Dictionary = Ch.open("trunk", rng)
	check(shut.has("error") and G.bp == 100 and int(G.tallies.get("chests", 0)) == 0, "a locked chest never opens without the BP")
	G.bp = 150
	var got: Dictionary = Ch.open("trunk", rng)
	check(not got.has("error") and got.rarity in Ch.RARITIES and got.text != "" and int(G.tallies.get("chests", 0)) == 1, "a paid chest opens and says what it held")
	var low := 999999
	var cursed := 0
	for i in 400:
		var rr: Dictionary = Ch.roll_reward(Ch.roll_rarity(Ch.KINDS.trunk.weights, rng), rng)
		if rr.kind == "bp":
			low = mini(low, int(rr.amount))
		if rr.rarity == "cursed":
			cursed += 1
	check(low < int(Ch.KINDS.trunk.cost) and cursed > 0, "a 150 BP chest can hold less than it cost, or a curse")
	G.new_run()
	G.inventory["chai"] = 2
	G.attendance = 50.0
	check(G.use_item("chai") == "" and is_equal_approx(G.attendance, 70.0) and int(G.inventory.chai) == 1, "chai from a chest is eaten from the bag")
	check(G.use_item("top_hat") != "", "a hat is not food")
	# The double-or-nothing bet: only a straight minigame win pays, double the stake.
	check(Ch.bet_payout(100, "straight") == 200, "a straight win pays double the stake")
	check(Ch.bet_payout(100, "flipped") == 0 and Ch.bet_payout(250, "lost") == 0, "flipping or failing loses the stake")
	G.meter = {"good": 100, "helpful": 100, "fun": 100}
	G.bp = 0
	G.add_bp(200, false)
	check(G.bp == 200, "bet winnings are exactly double: BP perks and the meter do not boost them")
	G.new_run()
	G.character = "kanav"
	G.bp = 5000
	check(G.buy("betala_cut") == "" and G.flags.has("betala_cut"), "buying the Betala cut sets the flag that opens its Codex entry")
	check(Ch.stakes(99).is_empty() and Ch.stakes(100) == [100] and Ch.stakes(5000) == [100, 250], "only stakes you can cover are offered")
	# The shop path: press to buy (equips it), press again to take it off or put it on.
	G.new_run()
	G.bp = 1499
	check(St.press("cricket_bat")[0] == false and not G.owns("cricket_bat") and G.bp == 1499, "the kit stall refuses a bat you can't afford")
	G.bp = 1500
	check(St.press("cricket_bat")[0] and G.bp == 0 and G.equipped.get("weapon") == "cricket_bat", "buying the bat at the stall pays and equips it")
	check(St.press("cricket_bat")[0] and not G.equipped.has("weapon") and G.bp == 0, "pressing it again takes it off for free")
	check(St.press("cricket_bat")[0] and G.equipped.get("weapon") == "cricket_bat" and G.bp == 0, "and again puts it back on")
	G.bp = 3000
	St.press("fire_extinguisher")
	check(G.equipped.get("weapon") == "fire_extinguisher" and G.pix_look().get("prop") == "extinguisher", "the extinguisher replaces the bat and shows in the hand")
	for iid in Items.DATA:
		var spr: String = Items.get_item(iid).sprite
		check(spr == "" or PxN.ICONS.has(spr), iid + " has a drawn icon")
		check(Items.get_item(iid).kind in ["hat", "outfit"] or spr != "", iid + " food or weapon has an icon")
	for shop_id in ["bhaskara", "stationery", "sports", "merch", "coffee_cove", "barber", "phone"]:
		check(not Items.in_shop(shop_id).is_empty(), shop_id + " sells something")
	_talk_tests(G)
	# Analytics stays silent while no Supabase project is set.
	var An = root.get_node("Analytics")
	An.track("lap", {"n": 1})
	check(An.queue.is_empty() and An.flush() == null, "no Supabase URL: nothing is queued or sent")
	check("Prefer: return=minimal" in An._headers() and "Authorization: Bearer " + An.SUPABASE_ANON_KEY in An._headers(), "event POSTs carry the Supabase headers")
	# Economy: the 3000 BP extinguisher takes about 5 to 6 clubs of SD play, with a veg puff (150 BP) bought per club.
	var straight_bp := int((210 + 490 * 0.7) * 1.5)
	var A: Dictionary = load("res://scripts/fight/enemy.gd").ARCH
	var fight_bp: int = A.member.value + A.thrower.value + 3 * A.junior.value + A.senior.value + A.coordinator.value + 280
	var per_club: float = (straight_bp + fight_bp) / 2.0 - Items.get_item("veg_puff").price
	var clubs_needed: float = Items.get_item("fire_extinguisher").price / per_club
	check(clubs_needed >= 5.0 and clubs_needed <= 6.5, "the extinguisher costs 5 to 6.5 clubs of play (%.1f)" % clubs_needed)
	# SEM UP and specials.
	G.new_run()
	check(G.unlocked_specials().size() == 1, "only Downscale at the start")
	for id in ["impulse", "symphony", "quiz"]:
		G.beat_club(id, "straight")
	check(G.sem == 4, "each new club is a SEM UP")
	check(G.unlocked_specials().size() == 2, "3 cards unlock Spin Move")
	G.beat_club("impulse", "flipped")
	check(G.sem == 4, "beating a club again is not a SEM UP")
	check(G.flipped_count() == 1 and G.straight_count() == 2, "the ending counts straight and flipped")
	G.attendance = 100.0
	G.hurt(10.0)
	check(G.attendance > 90.0, "SEM UP cuts Attendance losses")
	# The 404 puzzle.
	var M = load("res://scripts/minigames/maths.gd")
	check(M.check_expr("4*100+3+1", [100, 25, 4, 3, 2, 1]) == "", "4*100+3+1 makes 404")
	check(M.check_expr("4*100+4", [100, 25, 4, 3, 2, 1]) != "", "a number can't be used twice")
	check(M.check_expr("404", [100, 25, 4, 3, 2, 1]) != "", "404 itself is not one of the numbers")
	check(M.check_expr("50*8+4", [50, 8, 4, 2, 6, 10]) == "", "50*8+4 makes 404")
	check(M.check_expr("75*5+7*3+9-1", [75, 5, 9, 7, 3, 1]) == "", "puzzle 3 is solvable")
	check(M.check_expr("25*16+4", [25, 16, 4, 10, 2, 6]) == "", "puzzle 4 is solvable")
	# Room parser.
	var RoomS = load("res://scripts/world/room.gd")
	var good: Array[String] = RoomS.parse(FileAccess.open("res://levels/impulse.txt", FileAccess.READ).get_as_text())
	check(RoomS.validate(good).is_empty(), "impulse room is valid")
	var broken: Array[String] = good.duplicate()
	broken[5] = broken[5].replace("@", "#")
	check(not RoomS.validate(broken).is_empty(), "a room without an entrance is rejected")
	# Piano columns rise with pitch.
	var P = load("res://scripts/minigames/piano.gd")
	check(P.col_for(60) < P.col_for(62) and P.col_for(62) < P.col_for(64) and P.col_for(64) < P.col_for(67), "piano columns follow pitch")
	# Save slots: slot 2 saves and loads on its own. The player's own slot files are put back after.
	var kept := {}
	for n in [1, 2]:
		kept[n] = FileAccess.get_file_as_string(G.slot_path(n)) if FileAccess.file_exists(G.slot_path(n)) else null
	G.delete_slot(2)
	G.new_run()
	G.practice = false
	G.slot = 1
	G.bp = 11
	G.save_run()
	G.slot = 2
	G.bp = 222
	G.sem = 4
	G.save_run()
	G.new_run()
	check(G.load_run(2) and G.bp == 222 and G.sem == 4 and G.slot == 2, "slot 2 loads its own run")
	check(int(G.slot_data(1).get("bp", -1)) == 11, "saving slot 2 leaves slot 1 alone")
	G.delete_slot(2)
	check(not G.slot_used(2) and not G.load_run(2), "a deleted slot is empty")
	FileAccess.open(G.slot_path(2), FileAccess.WRITE).store_string(JSON.stringify({"pixels": 345, "proxies": 2, "sem": 3}))
	G.new_run()
	check(G.load_run(2) and G.bp == 345 and G.sdc == 0, "an old save's pixels load as BP, and old Proxies are not SDC warnings")
	G.delete_slot(2)
	_test_wave2c(G)
	for n in kept:
		if kept[n] == null:
			G.delete_slot(n)
		else:
			FileAccess.open(G.slot_path(n), FileAccess.WRITE).store_string(kept[n])
	G.slot = 0
	print("%d passed, %d failed" % [passes, fails])
	quit(1 if fails > 0 else 0)
	return true


## Picks the option with this tone on node id, as the player would. Returns T.choose's result.
func _say(npc: String, id: String, tone: String) -> Dictionary:
	var opts: Array = T.options(id, npc)
	for i in opts.size():
		if opts[i].tone == tone:
			return T.choose(npc, id, opts, i)
	check(false, "%s has a %s option" % [id, tone])
	return {"next": "", "props": {}}


## Dialogue choices, quests and the Badmosi meter.
func _talk_tests(G) -> void:
	T = load("res://scripts/data/talk.gd")
	Qs = load("res://scripts/data/quests.gd")
	Mt = load("res://scripts/data/meter.gd")
	DB = load("res://scripts/ui/dialogue.gd")
	# The talk graph: every node a talk can reach exists, options are 2 to 4 with a known tone, and text fits the box.
	var Hub = load("res://scripts/world/hub.gd")
	var Px = root.get_node("Px")
	for npc in T.START:
		check(Hub.GANG_SPOTS.has(npc), npc + " stands somewhere on campus")
		for pair in T.START[npc]:
			check(T.NODES.has(pair[0]), "%s start node %s exists" % [npc, pair[0]])
	for npc in Roster.ORDER:
		check(T.START.has(npc), npc + " has a conversation")
	for id in T.NODES:
		var n: Dictionary = T.NODES[id]
		check(not n.has("next") or T.NODES.has(n.next), id + " leads to a real node")
		var text: String = n.text
		if not text.begins_with("@"):
			check(DB.wrap_text(text, 51).size() <= 3, id + " fits in 3 lines")
		var opts: Array = n.get("options", [])
		check(opts.is_empty() or (opts.size() >= 2 and opts.size() <= 4), id + " has 2 to 4 options")
		for o in opts + (T.SHARED if id == "~bald" else []):
			check(T.TONES.has(o.tone), "%s option '%s' has a known tone" % [id, o.text])
			check(Px.text_w("[%s] %s" % [o.tone, o.text]) <= Px.W - 40, "%s option '%s' fits on one row" % [id, o.text])
			check(not o.has("next") or T.NODES.has(o.next), "%s option '%s' leads to a real node" % [id, o.text])
	for key in T.LINES:
		for who in T.LINES[key]:
			check(DB.wrap_text(T.LINES[key][who], 51).size() <= 3, "line %s.%s fits in 3 lines" % [key, who])
	for qid in Qs.DATA:
		var q: Dictionary = Qs.DATA[qid]
		check(T.START.has(q.giver) and q.has_all(["name", "desc", "steps"]), qid + " has a giver who talks, a name and steps")
		for s in q.steps:
			check(Px.text_w("Q> " + s.text + " 9/9  9:99") <= Px.W - 76, "%s step '%s' fits the HUD tracker" % [qid, s.text])
	check(Qs.DATA.size() >= 8 and Qs.DATA.size() <= 12, "8 to 12 side quests")

	# A choice moves the meter, mood and quests, and reports the deltas.
	G.new_run()
	G.character = "betala"
	check(T.start_node("gupta") == "gupta.hi", "Gupta opens on his hello before any quest")
	var r: Dictionary = _say("gupta", "gupta.hi", "HELP")
	check(r.next == "gupta.bet" and G.meter.helpful == 53 and int(G.flags.get("mood.gupta", 0)) == 1, "a HELP choice adds HELPFUL and mood and moves on")
	check(r.props.npc == "gupta" and r.props.node == "gupta.hi" and r.props.helpful == 3 and r.props.good == 0 and r.props.fun == 0, "the choice event carries the meter deltas")
	_say("gupta", "gupta.bet", "HYPE")
	check(Qs.state("gupta_streak") == "active" and T.start_node("gupta") == "gupta.wait", "taking the bet starts the quest and changes what Gupta says")
	check(Qs.pinned() == "gupta_streak", "a new quest is pinned to the HUD")
	G.beat_club("impulse", "straight")
	Qs.update()
	check(Qs.step("gupta_streak") == 0 and Qs.progress("gupta_streak", 0) == [1, 2], "one club of two")
	G.beat_club("quiz", "straight")
	Qs.update()
	check(Qs.step("gupta_streak") == 1 and T.start_node("gupta") == "gupta.report", "two clean clubs: report to Gupta")
	var bp0: int = G.bp
	var good0: int = G.meter.good
	_say("gupta", "gupta.report", "HONEST")
	check(Qs.state("gupta_streak") == "done" and G.bp == bp0 + 450 and G.meter.good == good0 + 13, "reporting finishes the quest and pays the reward once")
	Qs.update()
	check(G.bp == bp0 + 450, "a done quest pays nothing more")
	# Fail counters and timers.
	G.new_run()
	Qs.set_state("gupta_streak", "active")
	G.sdc = 1
	Qs.update()
	check(Qs.state("gupta_streak") == "failed", "an SDC warning fails the proxy-free streak")
	Qs.set_state("sodhi_audience", "active")
	G.run_time += 179.0
	Qs.update()
	check(Qs.state("sodhi_audience") == "active" and Qs.time_left("sodhi_audience") <= 1.0, "the cartwheel audience runs on a 3 minute clock")
	G.run_time += 2.0
	Qs.update()
	check(Qs.state("sodhi_audience") == "failed", "running out of time fails it")
	G.bp = 0
	Qs.set_state("ivan_cover", "active")
	G.run_time += 61.0
	Qs.update()
	check(Qs.state("ivan_cover") == "done" and G.bp == 250, "staying uncaught till Ivan's timer ends finishes it")
	Qs.set_state("antala_posters", "active")
	G.tally("caught")
	Qs.update()
	check(Qs.state("antala_posters") == "failed", "getting caught fails the poster run")
	# Mutually exclusive quests: selling Modi's envelope to Gary fails Modi's delivery.
	G.new_run()
	G.character = "betala"
	check(not Qs.available("gary_leak"), "Gary only asks while you carry the envelope")
	_say("modi", "modi.hi", "HELP")
	check(T.start_node("gary") == "gary.leak", "with the envelope, Gary makes an offer")
	_say("gary", "gary.leak", "BADMOSI")
	check(Qs.state("gary_leak") == "done" and Qs.state("modi_envelope") == "failed" and G.bp == 500, "selling to Gary pays 500 and fails Modi's quest")
	check(T.start_node("modi") == "modi.fail", "Modi knows")
	G.character = "gathik"
	G.quests.clear()
	check(not Qs.available("modi_envelope"), "no envelope quest when you play the one it goes to")
	# Shared options: the whole gang can answer Betala's and Aarpeet's quests.
	G.new_run()
	G.character = "kanav"
	Qs.set_state("betala_bald", "active")
	Qs.set_state("gupta_streak", "active")
	var waits: Array = T.options("gupta.wait", "gupta")
	check(waits.size() == 2 and waits[0].get("next", "") == "~bald" and waits[1].get("next", "") == "", "a shared question on a plain line comes with a way out")
	for who in ["gupta", "modi", "sodhi"]:
		_say(who, T.start_node(who), "BADMOSI")
	check(Qs.step("betala_bald") == 1 and T.start_node("betala") == "betala.report", "three bald heads: report to Betala")
	check(T.options("gupta.hi", "gupta").all(func(o): return o.get("next", "") != "~bald"), "the bald question goes away once answered")
	Qs.set_state("aarpeet_stack", "active")
	check(T.options("pratham.hi", "pratham").any(func(o): return o.get("next", "") == "~valo"), "Pratham plays Valorant")
	check(T.options("suryans.hi", "suryans").all(func(o): return o.get("next", "") != "~valo"), "Suryans doesn't")
	# Once-only gifts and hidden checks.
	G.bp = 0
	_say("kaushal", "kaushal.hi", "SNARKY")
	_say("kaushal", "kaushal.hi", "SNARKY")
	check(G.bp == 50, "Kaushal's 50 BP comes once")
	G.meter.fun = 80
	var hi_fun: Array = T.options("dhulli.table", "dhulli").map(func(o): return o.get("next", ""))
	G.meter.fun = 40
	var lo_fun: Array = T.options("dhulli.table", "dhulli").map(func(o): return o.get("next", ""))
	check("dhulli.win" in hi_fun and not "dhulli.lose" in hi_fun and "dhulli.lose" in lo_fun and not "dhulli.win" in lo_fun, "the all-in hand is won by FUN 60+")
	G.attendance = 50.0
	_say("sachan", "sachan.hi", "CHILL")
	check(is_equal_approx(G.attendance, 70.0), "Sachan's chai is eaten at once")

	# The meter changes the game.
	G.new_run()
	G.character = "betala"
	check(G.price_of("chai") == 75, "OK meter: shop price as listed")
	G.meter = {"good": 100, "helpful": 100, "fun": 100}
	check(G.price_of("chai") == 64 and G.price_of("fire_extinguisher") == 2550, "HIGH meter: 15% off")
	G.bp = 64
	check(G.buy("chai") == "" and G.bp == 0, "the discount is what you pay")
	check(G.fine(100) == 50 and Mt.guard_sight() == 3, "HIGH GOOD: half fines, guards see 3 tiles")
	G.bp = 0
	G.add_bp(100)
	check(G.bp == 115, "HIGH FUN: +15% BP")
	check(Mt.level("helpful") == 1 and Mt.ally_id() != "betala", "HIGH HELPFUL: a gang ally fights, never yourself")
	G.flags["mood.nirbhay"] = 5
	check(Mt.ally_id() == "nirbhay", "the friendliest gang member is the ally")
	G.meter = {"good": 0, "helpful": 0, "fun": 0}
	check(G.price_of("chai") == 90, "LOW meter: 20% markup")
	G.bp = 89
	check(G.buy("chai") != "" and G.bp == 89, "the markup can make you too poor to buy")
	check(G.fine(100) == 150 and Mt.guard_sight() == 7, "LOW GOOD: bigger fines, guards see further")
	G.bp = 0
	G.add_bp(100)
	check(G.bp == 85, "LOW FUN: -15% BP")
	G.new_run()
