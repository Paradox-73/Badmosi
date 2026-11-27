extends Node2D
## One scene for every club: builds the room from its text file, runs the
## club head's challenge, the minigame, the F-it switch, and the fight.

var pausable := true
var id := "impulse"
var data := {}
var room: Room
var player: Player
var head: Actor
var hud: Hud
var game: Minigame = null
var fight: Fight = null
var phase := "intro"
var fit_hold := 0.0
var start_fight := false
var _t0 := 0          # ticks when the club opened, for analytics
var _lost0 := 0.0     # Attendance lost before this club
var _ended := false   # club_end already sent


func setup(args: Dictionary) -> void:
	id = args.get("id", "impulse")
	start_fight = args.get("fight", false)
	data = Clubs.get_club(id)


func _ready() -> void:
	room = Room.new()
	room.load_club(id)
	add_child(room)
	player = Player.new()
	player.room = room
	player.position = room.cell_center(room.entrance) + Vector2(12, 6)
	player.input_enabled = false
	add_child(player)
	head = Actor.new()
	head.room = room
	if id == "admin":
		var b := Boss.new()
		b.fight = null
		b.setup_boss("admin")
		head = b
	else:
		head.set_look(data.head_look)
	head.position = room.cell_center(room.boss_cell) + Vector2(0, 6)
	head.facing = Vector2.LEFT
	head.sprite.flip_h = true
	add_child(head)
	hud = Hud.new()
	hud.mode = "minigame"
	hud.goal = data.name + " - " + data.full
	Game.main.ui.add_child(hud)
	if not Game.detained.is_connected(_on_detained):
		Game.detained.connect(_on_detained)
	Game.sdc_warning.connect(_on_sdc)
	Audio.play_music("hub")
	_t0 = Time.get_ticks_msec()
	_bp0 = Game.bp
	_lost0 = float(Game.tallies.get("att_lost", 0.0))
	Analytics.track("club_start", {"club": id, "first": "fight" if start_fight else "minigame"})
	if Game.attendance <= 0.0:
		Game.attendance = 100.0
	if start_fight:
		_flip_table()
	else:
		_intro()


func _exit_tree() -> void:
	_track_end("quit", "fight" if fight else "minigame")
	Game.end_club_buffs()
	if Game.detained.is_connected(_on_detained):
		Game.detained.disconnect(_on_detained)
	if Game.sdc_warning.is_connected(_on_sdc):
		Game.sdc_warning.disconnect(_on_sdc)


func _intro() -> void:
	phase = "intro"
	var pages := [{"who": data.head, "text": data.challenge, "look": data.head_look}]
	if id == "admin":
		pages = [
			{"who": "THE ADMIN", "text": "AS PER CIRCULAR 404, FUN IS PENDING APPROVAL.", "tex": head.sprite.texture},
			{"who": "THE ADMIN", "text": data.challenge, "tex": head.sprite.texture},
		]
	var dlg := DialogueBox.new()
	dlg.pages = pages
	Game.main.ui.add_child(dlg)
	await dlg.finished
	await _offer_bet()
	_start_minigame()


# ------------------------------------------------------------ the bet and the rewards

var bet := 0          # BP staked on this club, 0 when none or already settled
var bet_line := ""    # how the bet ended, for the rewards card
var _bp0 := 0         # BP when the club opened


## Double or nothing before the minigame: stake BP, and a straight win pays
## it back twice. Failing or flipping the table loses it. NO BET is first, so J skips.
func _offer_bet() -> void:
	var opts := Chests.stakes(Game.bp)
	if Game.practice or opts.is_empty():
		return
	var cp := CardPages.new()
	cp.pages = [func(ci: Node2D, _t: float):
		Px.panel(ci, Rect2(60, 34, 264, 104), Px.C.night, Px.C.gold)
		Px.text_c(ci, "DOUBLE OR NOTHING?", Px.W / 2.0, 42, Px.C.gold, 16)
		for i in 4:
			Px.text_c(ci, ["STAKE BP ON THIS CLUB.", "WIN THE GAME STRAIGHT: GET DOUBLE BACK.",
				"FAIL IT OR FLIP THE TABLE: IT'S GONE.", "YOUR BP: %d" % Game.bp][i], Px.W / 2.0, 72 + i * 12, Px.C.white if i < 3 else Px.C.gold)]
	cp.choices = ["NO BET"] + opts.map(func(s): return "BET %d BP" % s)
	Game.main.ui.add_child(cp)
	var c: int = await cp.chosen
	if c > 0:
		bet = opts[c - 1]
		Game.add_bp(-bet)
		Audio.play("coin", 0.0)


## Settles the bet once: how is "straight" for a straight win, anything else loses.
func _settle_bet(how: String) -> void:
	if bet <= 0:
		return
	var pay := Chests.bet_payout(bet, how)
	if pay > 0:
		var before := Game.bp
		Game.add_bp(pay)
		bet_line = "BET WON: +%d BP" % (Game.bp - before)
	else:
		bet_line = "BET LOST: -%d BP" % bet
	bet = 0


## The rewards card after a win: BP, the bet, a chest drop, and an upgrade to buy.
func _rewards_lines(how: String) -> Array:
	var lines := ["BP THIS CLUB: %+d   TOTAL: %d" % [Game.bp - _bp0, Game.bp]]
	if bet_line != "":
		lines.append(bet_line)
	if not Game.practice and id != "admin" and randf() < (0.35 if how == "straight" else 0.2):
		Game.flags["chest_drop"] = true
		Game.save_run()
		lines.append("CHEST DROP! IT WAITS OUTSIDE THE DOOR")
	var up := Store.next_upgrade()
	if up.is_empty():
		lines.append_array(["NOTHING TO BUY YET.", "SAVE BP FOR SKILLS AND THE SHOPS"])
	else:
		lines.append_array(["UPGRADE: " + up[0], "AT " + up[1]])
	return lines


func _start_minigame() -> void:
	if not is_inside_tree():
		return
	phase = "minigame"
	var path := "res://scripts/minigames/%s.gd" % data.game
	if not ResourceLoader.exists(path):
		_flip_table()
		return
	game = load(path).new()
	game.setup(id, hud)
	game.finished.connect(_on_game_finished)
	room.dim = 0.0
	add_child(game)
	if data.music != "":
		Audio.play_music(data.music)
	elif Audio.music_name != "":
		Audio.stop_music()


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	if phase == "minigame" and game and game.can_flip():
		if "--autofit" in OS.get_cmdline_user_args() and game.t > 1.5:
			fit_hold = 1.0
		if Game.fit_held() or fit_hold >= 1.0:
			fit_hold += delta
			hud.hold_f = fit_hold
			if fit_hold >= 1.0:
				fit_hold = 0.0
				hud.hold_f = 0.0
				_flip_table()
		else:
			fit_hold = 0.0
			hud.hold_f = 0.0


## The F-it switch: the censored words, the minigame shatters, the fight starts.
func _flip_table() -> void:
	_settle_bet("flipped")
	phase = "flipping"
	Audio.stop_music()
	var ov := FitOverlay.new()
	if game:
		ov.capture = get_viewport().get_texture().get_image()
		game.queue_free()
		game = null
	Game.main.ui.add_child(ov)
	Audio.play("bleep", 0.0)
	await get_tree().create_timer(0.35).timeout
	Audio.play("crash", 0.0)
	Fx.shake(3, 0.4)
	await ov.finished
	_start_fight()


func _start_fight() -> void:
	phase = "fight"
	hud.mode = "fight"
	room.dim = 0.0
	if head and is_instance_valid(head):
		Fx.burst(head.center(), [Px.C.white], 12)
		head.queue_free()
		head = null
	fight = Fight.new()
	add_child(fight)
	fight.setup(id, room, player)
	player.input_enabled = true
	fight.won.connect(_on_fight_won)
	fight.lost.connect(_on_detained)
	Audio.play_music("fight")
	Game.main.set_palette(Clubs.palette4(id), 0.3)
	fight.start()
	_watch_boss()


func _watch_boss() -> void:
	while is_inside_tree() and fight and fight.boss == null:
		await get_tree().process_frame
	if fight:
		hud.boss = fight.boss


func _on_game_finished(won: bool, acc: float) -> void:
	_settle_bet("straight" if won else "lost")
	if won:
		var earned := int((210 + 490 * acc) * 1.5)
		Game.add_bp(earned)
		_victory("straight", ["CLUB BEATEN: PLAYED IT STRAIGHT", "ACCURACY %d%%" % roundi(acc * 100), "RESPECT BONUS +50%%", "+%d BP" % earned])
	else:
		phase = "failed"
		Audio.play("wrong", 0.0)
		var cp := CardPages.new()
		cp.pages = [CardPages.results_page("NOT QUITE", ["THE CLUB WAS NOT IMPRESSED.", "ACCURACY %d%%" % roundi(acc * 100)] + ([bet_line] if bet_line != "" else []), false)]
		cp.choices = ["TRY AGAIN", "FLIP THE TABLE (FIGHT)", "BACK TO HUB"]
		Game.main.ui.add_child(cp)
		var c: int = await cp.chosen
		if game:
			game.queue_free()
			game = null
		match c:
			0: _start_minigame()
			1: _flip_table()
			2: _leave()


func _on_fight_won() -> void:
	_victory("flipped", ["CLUB BEATEN: FLIPPED THE TABLE", "BADMOSI POINTS COLLECTED IN THE FIGHT"])


## club_end for analytics, sent once per visit. via: minigame, fight or flipped.
func _track_end(result: String, via: String) -> void:
	if _ended:
		return
	_ended = true
	Analytics.track("club_end", {"club": id, "result": result, "via": via,
		"seconds": (Time.get_ticks_msec() - _t0) / 1000,
		"attendance_lost": roundi(float(Game.tallies.get("att_lost", 0.0)) - _lost0)})


func _victory(how: String, lines: Array) -> void:
	_track_end("won", "minigame" if how == "straight" else ("fight" if start_fight else "flipped"))
	phase = "won"
	Game.main.set_palette([], 0.0)
	Audio.play_music("ending")
	Audio.play("card", 0.0)
	if game:
		game.queue_free()
		game = null
	player.input_enabled = false
	# The head's parting line.
	var line: String = data.lose_straight if how == "straight" else data.lose_flip
	var pages := [{"who": data.head, "text": line, "look": data.head_look}]
	if data.hint != "":
		pages.append({"who": data.head, "text": data.hint, "look": data.head_look})
	if id == "admin":
		pages = [{"who": "THE ADMIN", "text": line, "tex": Px._cache.get("admin")}]
	if Clubs.ALLIES.has(id):
		pages.append({"who": data.head, "text": "...WAIT. WHERE AM I? THE CIRCULAR... WE WERE BRAINWASHED! THANKS, %s. %s HAS YOUR BACK NOW." % [Game.char_name(), data.name], "look": data.head_look})
	var dlg := DialogueBox.new()
	dlg.pages = pages
	Game.main.ui.add_child(dlg)
	await dlg.finished
	var sem_up := false
	if not Game.practice:
		sem_up = Game.beat_club(id, how)
	var cp := CardPages.new()
	cp.pages.append(CardPages.results_page("CLUB BEATEN!", lines, true))
	cp.pages.append(CardPages.results_page("REWARDS", _rewards_lines(how), true))
	if id != "admin":
		cp.pages.append(CardPages.card_page(id))
	if Clubs.ALLIES.has(id):
		cp.pages.append(CardPages.results_page("%s IS FREE!" % data.name, ["NOW YOUR ALLY FOR THE REST OF THE RUN:", Clubs.ALLIES[id].desc], true))
	var headline: String = data.head_straight if how == "straight" else data.head_flip % Game.fit_words().trim_suffix("!")
	headline = headline.replace("FRESHER", Game.char_name())
	cp.pages.append(CardPages.headline_page(headline))
	if sem_up:
		cp.pages.append(CardPages.results_page("SEM UP!", ["NOW IN SEM %d" % Game.sem, "+10% FIGHT DAMAGE", "-5% ATTENDANCE LOSSES"], true))
	var specials := Game.unlocked_specials()
	if not Game.practice and Game.card_count() in [3, 6, 9, 12]:
		cp.pages.append(CardPages.results_page("NEW SPECIAL!", [specials[-1].name, "PRESS I TO SWITCH SPECIALS", "PRESS L IN A FIGHT TO USE IT"], true))
	Game.main.ui.add_child(cp)
	await cp.finished
	if id == "admin":
		Game.goto("ending")
	else:
		_leave()


func _leave() -> void:
	if Game.practice:
		Game.goto("club_select")
	else:
		Game.goto("hub", {"from": id})


func _on_sdc(count: int) -> void:
	Audio.play("stamp", 0.0)
	Fx.word("SDC WARNING %d/%d! ATTENDANCE BACK TO 50%%" % [count, Game.SDC_MAX], Vector2(Px.W / 2.0, 60), Px.C.red)


## The 3rd SDC warning. The SDC emails your parents (a different charge each
## time), fines you, and the warnings start again from 0. The run goes on.
const PARENT_MAILS := [
	["3RD SDC WARNING", ["YOUR WARD HAS BEEN HAVING FUN WITHOUT", "APPROVAL 3 TIMES (CIRCULAR 404)."], 300],
	["CURFEW BREAK, 2:47 AM", ["YOUR WARD WAS SEEN AT BHASKARA AFTER", "CURFEW, EATING MAGGI WITH INTENT."], 250],
	["LIBRARY FINE OVERDUE", ["A BOOK ISSUED IN SEM 1 IS NOW A", "FAMILY HEIRLOOM. KINDLY PAY THE FINE."], 200],
	["UNAUTHORISED CARTWHEEL", ["YOUR WARD CARTWHEELED IN A NO-CARTWHEEL", "ZONE. ALL ZONES ARE NO-CARTWHEEL ZONES."], 250],
	["ATTENDANCE 0%", ["YOUR WARD'S ATTENDANCE IS 0%. WE CHECKED.", "THE PROXY WAS ALSO ABSENT."], 300],
	["HAIRCUT NOT APPROVED", ["A BALD STUDENT REFLECTED SUNLIGHT INTO", "THE ADMIN'S OFFICE. TWO CLERKS BLINDED."], 200],
	["WIFI MISUSE", ["YOUR WARD USED 40 GB ON 'RESEARCH'.", "THE RESEARCH WAS A VALORANT MATCH."], 350],
	["PLANT HARASSMENT", ["YOUR WARD TALKED TO THE BIG TREE FOR", "3 HOURS. THE TREE HAS FILED A REPORT."], 200],
	["MESS FOOD REVIEW", ["YOUR WARD RATED THE MESS DAL 'WATER'.", "THIS IS DEFAMATION. ALSO ACCURATE."], 250],
	["NOISE COMPLAINT", ["SINGING IN V121 REACHED 110 DB.", "THE WARDEN HEARS ONLY BEEPING NOW."], 300],
	["SAFETY EQUIPMENT MISUSE", ["A FIRE EXTINGUISHER WAS EMPTIED ON A", "STAFF MEMBER. IT WAS THE ADMIN."], 400],
	["LATE SUBMISSION", ["ASSIGNMENT SUBMITTED AT 11:59:59 PM WAS", "1 SECOND LATE IN OUR HEARTS."], 250],
	["DRESS CODE VIOLATION", ["YOUR WARD WORE SLIPPERS TO A VIVA.", "THE SLIPPERS ANSWERED BETTER."], 200],
	["UNAUTHORISED GATHERING", ["4 STUDENTS WERE FOUND LAUGHING IN A", "GROUP OF 4. THE LIMIT IS 3."], 300],
]
const PHONE_LINES := ["MUMMY (14 MISSED CALLS)", "PAPA: 'CALL ME. NOW.'", "FAMILY GROUP: 47 NEW MESSAGES",
	"CHACHA HAS HEARD. EVERYONE HAS HEARD.", "NANI IS TYPING..."]
var _mail: Array = []
var _mail_fine := 0
var _mail_phone := ""


func _on_detained() -> void:
	if phase == "detained":
		return
	phase = "detained"
	if game:
		game.over = true
	if fight:
		fight.over = true
	Audio.stop_music()
	Audio.play("detained", 0.0)
	Game.tally("expelled")
	_track_end("lost", "fight" if fight else "minigame")
	var last := int(Game.flags.get("last_mail", -1))
	var pick := randi() % PARENT_MAILS.size()
	if pick == last:
		pick = (pick + 1) % PARENT_MAILS.size()   # never the same charge twice in a row
	Game.flags["last_mail"] = pick
	_mail = PARENT_MAILS[pick]
	_mail_fine = mini(Game.bp, int(_mail[2]))
	_mail_phone = PHONE_LINES.pick_random()
	Game.add_bp(-_mail_fine)
	Game.sdc = 0
	Game.attendance = 50.0 if not Game.practice else 100.0
	Game.stats_changed.emit()
	if not Game.practice:
		Game.save_run()
	var cp := CardPages.new()
	cp.pages = [_detained_page]
	cp.choices = ["RE-EXAM", "BACK TO CLUB SELECT"] if Game.practice else ["TRY AGAIN", "BACK TO CAMPUS"]
	Game.main.ui.add_child(cp)
	var c: int = await cp.chosen
	if Game.practice:
		Game.goto("club" if c == 0 else "club_select", {"id": id})
	elif c == 0:
		Game.goto("club", {"id": id})
	else:
		Game.goto("hub", {"from": id})


## The SDC's email to your parents. It types itself out.
func _detained_page(ci: Node2D, t: float) -> void:
	Px.text_c(ci, "PARENTS INFORMED", Px.W / 2.0, 8, Px.C.red, 16)
	var r := Rect2(40, 28, Px.W - 80, 100)
	ci.draw_rect(r, Px.C.white)
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 12)), Px.C.blue)
	Px.text(ci, "NEW MAIL", r.position + Vector2(4, 2), Px.C.white, 8, false)
	var lines := ["FROM: sdc.office@campus", "TO: PARENTS OF %s" % Game.char_name(), "SUBJECT: " + String(_mail[0]), ""]
	lines.append_array(_mail[1])
	lines.append("FINE: %d BP. SDC WARNINGS RESET TO 0." % _mail_fine)
	var shown := int(t * 60.0)
	var y := r.position.y + 15
	for l in lines:
		var s: String = l.substr(0, maxi(0, shown))
		shown -= l.length() + 4
		Px.text(ci, s, Vector2(r.position.x + 6, y), Px.C.ink, 8, false)
		y += 10
	if t > 2.5:
		Px.text_c(ci, "YOUR PHONE IS RINGING: " + _mail_phone, Px.W / 2.0, 134, Px.C.gold)


## Pause menu assist.
func skip_club() -> void:
	if phase in ["won", "detained"]:
		return
	if game:
		game.over = true
	if fight:
		fight.over = true
	Game.bp += bet   # assists cost nothing: the stake comes back as it was
	bet = 0
	_victory("straight", ["CLUB SKIPPED (ASSIST)"])


# ------------------------------------------------------------ F-it overlay

class FitOverlay extends Node2D:
	signal finished
	var capture: Image
	var blocks := []
	var t := 0.0

	func _ready() -> void:
		z_index = 70
		if capture:
			var b := 6
			for y in range(Px.TOP, Px.H, b):
				for x in range(0, Px.W, b):
					var c := capture.get_pixel(mini(x + 2, capture.get_width() - 1), mini(y + 2, capture.get_height() - 1))
					var v := Vector2(randf_range(-60, 60), randf_range(-140, -20))
					blocks.append([Vector2(x, y), v, c, randf_range(0, 0.3)])

	func _process(delta: float) -> void:
		t += delta
		if t > 0.35:
			for bl in blocks:
				if t - 0.35 > bl[3]:
					bl[1].y += 420.0 * delta
					bl[0] += bl[1] * delta
		if t > 1.4:
			finished.emit()
			queue_free()
		queue_redraw()

	func _draw() -> void:
		for bl in blocks:
			draw_rect(Rect2(bl[0].round(), Vector2(6, 6)), bl[2])
		var words := Game.fit_words()
		var s := 32 if t > 0.1 else 16
		var band := clampf(t / 0.1, 0.0, 1.0)
		draw_rect(Rect2(0, 100 - 30 * band, Px.W, 60 * band), Color(Px.C.ink, 0.9))
		draw_rect(Rect2(0, 100 - 30 * band, Px.W, 1), Px.C.red)
		draw_rect(Rect2(0, 100 + 30 * band - 1, Px.W, 1), Px.C.red)
		var w := Px.text_w(words, s)
		var x := Px.W / 2.0 - w / 2.0
		var y := 76.0 + (2 if int(t * 30) % 2 == 0 and t < 0.6 else 0)
		Px.text(self, words, Vector2(x, y), Px.C.white, s)
		if not Game.opts.clean_text:
			CardPages.censor(self, Vector2(x + Px.text_w("F", s), y + 2), 3, t, s)
		Px.text_c(self, Game.char_name() + " FLIPS THE TABLE!", Px.W / 2.0, 114, Px.C.gold)
