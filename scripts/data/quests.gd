class_name Quests
## Side quests from the gang. Writers add a quest here and its lines in Talk;
## no code needed.
##
## Each quest:
##   name, giver (Roster id), desc
##   steps: in order, each {text, and one of:
##     flag: name         done when Game.flags[name] is true (set by a talk or by "at")
##     at: [x, y]         with flag: a hub tile; walking next to it sets the flag
##     auto: {counter: n} done when the counter grew by n since the quest started
##     count: [prefix, n] done when n flags starting with prefix are true}
##     A step with none of these never finishes; the quest then ends by its timer.
##   reward: effects (see Talk.apply) given when the quest is done
##   time: seconds of play to finish (optional); on_time: state when it runs out ("failed" default)
##   fail: {counter: n}  fails when a counter grew by n since the start
##   excl: quest ids that fail when this one is done
##   needs: Roster ids that must be on campus (not the character you play)
##   while: a quest that must be active for this one to be offered
## Counters: cards (club cards), sdc (warnings), laps, caught (by guards).

const DATA := {
	"gupta_streak": {"name": "PROXY-FREE STREAK", "giver": "gupta",
		"desc": "GUPTA BETS YOU CAN'T BEAT 2 CLUBS WITHOUT ONE SDC WARNING. NO PROXY, NO EXCUSES.",
		"steps": [{"text": "BEAT 2 CLUBS, NO NEW SDC WARNING", "auto": {"cards": 2}},
			{"text": "SHOW GUPTA THE PORTAL (RAMANUJAN)", "flag": "gupta.shown"}],
		"fail": {"sdc": 1}, "reward": {"bp": 450, "good": 10, "mood": 2}},
	"betala_bald": {"name": "THE BETALA MOVEMENT", "giver": "betala",
		"desc": "BETALA WANTS THE BALD CUT ALL OVER CAMPUS. TALK THREE OF THE GANG INTO IT.",
		"steps": [{"text": "TALK 3 OF THE GANG INTO THE CUT", "count": ["bald.", 3]},
			{"text": "REPORT TO BETALA (MPH)", "flag": "betala.told"}],
		"reward": {"bp": 300, "fun": 10, "mood": 2}},
	"mittal_backout": {"name": "KUNAL KA BACKOUT", "giver": "mittal",
		"desc": "MITTAL SWEARS HE'LL PAY FOR POKER NIGHT SNACKS. HE ALWAYS BACKS OUT. PIN HIM DOWN.",
		"steps": [{"text": "GET MITTAL TO PROMISE", "flag": "mittal.promised"},
			{"text": "BEAT A CLUB WHILE HE 'ARRANGES' IT", "auto": {"cards": 1}},
			{"text": "COLLECT FROM MITTAL (BHASKARA)", "flag": "mittal.paid"}],
		"reward": {"mood": 1}},
	"sodhi_audience": {"name": "CARTWHEEL AUDIENCE", "giver": "sodhi",
		"desc": "SODHI HAS A NEW CARTWHEEL AND NEEDS THREE PEOPLE WATCHING. HIS HAMSTRINGS GO COLD IN 3 MINUTES.",
		"steps": [{"text": "INVITE 3 OF THE GANG TO WATCH", "count": ["aud.", 3]},
			{"text": "BACK TO SODHI AT BHASKARA", "flag": "sodhi.shown"}],
		"time": 180, "reward": {"bp": 200, "fun": 15, "hype": 3, "mood": 2}},
	"antala_posters": {"name": "POSTER RUN", "giver": "antala",
		"desc": "BRANDCOMM FEST POSTERS. STICK THREE ON CAMPUS IN 2 MINUTES. GET CAUGHT BY SECURITY AND THEY TAKE THEM ALL.",
		"steps": [{"text": "POSTER 1: FOUNTAIN LAWN", "flag": "antala.p1", "at": [16, 6]},
			{"text": "POSTER 2: THE BIG TREE", "flag": "antala.p2", "at": [17, 19]},
			{"text": "POSTER 3: THE COURTYARD", "flag": "antala.p3", "at": [31, 35]}],
		"time": 120, "fail": {"caught": 1}, "reward": {"bp": 350, "fun": 8, "mood": 2}},
	"modi_envelope": {"name": "THE SEALED ENVELOPE", "giver": "modi", "needs": ["gathik"], "excl": ["gary_leak"],
		"desc": "MODI KNOWS A GUY. THE GUY NEEDS THIS ENVELOPE. TAKE IT TO GATHIK AT RAMANUJAN. DO NOT OPEN IT.",
		"steps": [{"text": "GIVE THE ENVELOPE TO GATHIK", "flag": "gathik.envelope"}],
		"reward": {"bp": 300, "good": 5, "helpful": 5, "mood": 2}},
	"gary_leak": {"name": "PLACEMENT LEAK", "giver": "gary", "needs": ["modi"], "while": "modi_envelope", "excl": ["modi_envelope"],
		"desc": "GARY THINKS MODI'S ENVELOPE IS THE PLACEMENT TEST. HE PAYS 500 BP FOR IT. MODI WILL NOT BE HAPPY.",
		"steps": [{"text": "SELL GARY THE ENVELOPE", "flag": "gary.got"}],
		"reward": {"bp": 500, "good": -15, "fun": 8}},
	"ivan_cover": {"name": "SMOKE BREAK COVER", "giver": "ivan", "on_time": "done",
		"desc": "IVAN IS ON A SMOKE BREAK BEHIND THE BASKETBALL COURT. KEEP SECURITY BUSY: DON'T GET CAUGHT FOR 60 S.",
		"steps": [{"text": "DON'T GET CAUGHT TILL THE TIMER ENDS"}],
		"time": 60, "fail": {"caught": 1}, "reward": {"bp": 250, "helpful": 8, "mood": 3}},
	"tyagi_shoot": {"name": "TRACKING SHOT", "giver": "tyagi",
		"desc": "FILMDIV NEEDS A TRACKING SHOT: ONE FULL LAP OF THE JOGGING TRACK WHILE TYAGI FILMS ON A PHONE AT 4%.",
		"steps": [{"text": "RUN ONE LAP OF THE JOGGING TRACK", "auto": {"laps": 1}},
			{"text": "WRAP WITH TYAGI (AUDITORIUM)", "flag": "tyagi.wrapped"}],
		"reward": {"bp": 300, "fun": 10, "mood": 2}},
	"dhulli_poker": {"name": "POKER NIGHT AT BHASKARA", "giver": "dhulli",
		"desc": "DHULLI'S TABLE: 200 BP BUY-IN, MESS COUPONS AS CHIPS. WIN A CLUB TO WARM UP, THEN PLAY THE BIG HAND.",
		"steps": [{"text": "WIN A CLUB TO WARM UP", "auto": {"cards": 1}},
			{"text": "PLAY THE HAND (BHASKARA)", "flag": "dhulli.played"}],
		"reward": {"fun": 5, "mood": 1}},
	"aarpeet_stack": {"name": "VALORANT 5-STACK", "giver": "aarpeet",
		"desc": "AARPEET NEEDS FOUR MORE FOR A 5-STACK TONIGHT. FIND THE VALORANT PLAYERS ON CAMPUS. QUICK QUICK.",
		"steps": [{"text": "FIND 4 VALORANT PLAYERS", "count": ["valo.", 4]},
			{"text": "REPORT TO AARPEET (HOSTEL)", "flag": "aarpeet.queued"}],
		"reward": {"bp": 200, "fun": 10, "hype": 5, "mood": 2}},
}


static func state(id: String) -> String:
	return str(Game.quests.get(id, ""))


## True when a quest can be started: not started yet, and its giver and every
## needed gang member are on campus (the character you play is not).
static func available(id: String) -> bool:
	var q: Dictionary = DATA.get(id, {})
	if q.is_empty() or state(id) != "":
		return false
	if q.has("while") and state(q["while"]) != "active":
		return false
	for who in [q.giver] + q.get("needs", []):
		if who == Game.character:
			return false
	return true


static func counters() -> Dictionary:
	return {"cards": Game.card_count(), "sdc": Game.sdc,
		"laps": int(Game.tallies.get("laps", 0)), "caught": int(Game.tallies.get("caught", 0))}


static func _base(id: String) -> Dictionary:
	return Game.flags.get("qb." + id, {})


## How far a counter has grown since the quest started.
static func _grew(id: String, counter: String) -> int:
	return int(counters().get(counter, 0)) - int(_base(id).get(counter, 0))


static func count_flags(prefix: String) -> int:
	var n := 0
	for k in Game.flags:
		if str(k).begins_with(prefix) and Game.flags[k] == true:
			n += 1
	return n


## [done so far, needed] for a step, for the log and the HUD tracker.
static func progress(id: String, i: int) -> Array:
	var s: Dictionary = DATA[id].steps[i]
	if s.has("count"):
		return [mini(count_flags(s.count[0]), s.count[1]), s.count[1]]
	if s.has("auto"):
		var k: String = s.auto.keys()[0]
		return [clampi(_grew(id, k), 0, s.auto[k]), s.auto[k]]
	return [1 if s.has("flag") and Game.flags.get(s.flag, false) == true else 0, 1]


static func step_done(id: String, i: int) -> bool:
	var s: Dictionary = DATA[id].steps[i]
	if not (s.has("flag") or s.has("auto") or s.has("count")):
		return false
	var p := progress(id, i)
	return p[0] >= p[1]


## Index of the first unfinished step; steps.size() when all are done.
static func step(id: String) -> int:
	var steps: Array = DATA[id].steps
	for i in steps.size():
		if not step_done(id, i):
			return i
	return steps.size()


## Seconds left on a timed active quest, or -1 when it has no timer.
static func time_left(id: String) -> float:
	var q: Dictionary = DATA[id]
	if not q.has("time") or state(id) != "active":
		return -1.0
	return maxf(0.0, float(q.time) - (Game.run_time - float(_base(id).get("t", Game.run_time))))


## Starts, finishes or fails a quest. Done pays the reward and fails its rivals.
static func set_state(id: String, s: String) -> void:
	var q: Dictionary = DATA.get(id, {})
	if q.is_empty() or state(id) == s:
		return
	if s == "active":
		Game.flags["qb." + id] = counters().merged({"t": Game.run_time})
		Game.flags["pinned"] = id
	Game.set_quest(id, s)
	if s == "active":
		Game.screen_word("NEW QUEST: " + q.name, 70, Px.C.gold)
	elif s == "done":
		Game.screen_word("QUEST DONE: " + q.name, 70, Px.C.lime)
		Audio.play("semup", 0.0)
		Talk.apply(q.get("reward", {}), q.giver)
		for other in q.get("excl", []):
			if state(other) in ["", "active"]:
				Game.set_quest(other, "failed")
	elif s == "failed":
		Game.screen_word("QUEST FAILED: " + q.name, 70, Px.C.red)


## Checks every active quest: its timer, its fail counters and its steps.
static func update() -> void:
	for id in DATA:
		if state(id) != "active":
			continue
		var q: Dictionary = DATA[id]
		var failed := false
		for k in q.get("fail", {}):
			if _grew(id, k) >= int(q.fail[k]):
				failed = true
		if failed:
			set_state(id, "failed")
		elif step(id) >= q.steps.size():
			set_state(id, "done")
		elif time_left(id) == 0.0:
			set_state(id, q.get("on_time", "failed"))


## The quest the HUD tracks: the pinned one if still active, else the first active one.
static func pinned() -> String:
	var p := str(Game.flags.get("pinned", ""))
	if state(p) == "active":
		return p
	for id in DATA:
		if state(id) == "active":
			return id
	return ""


## True when a gang member has something new to say: a quest to give, or a
## quest step that names them.
static func has_news(npc: String) -> bool:
	for id in DATA:
		var q: Dictionary = DATA[id]
		if q.giver == npc and available(id):
			return true
		if state(id) == "active":
			var i := step(id)
			if i < q.steps.size() and str(q.steps[i].get("flag", "")).begins_with(npc + "."):
				return true
	return false
