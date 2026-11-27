class_name Achievements
## Every achievement: id -> name, line, kind (skill, discovery, social, silly).
## Unlocked ids live in Game.achievements, which is saved with the options, so
## they last across runs. Ids that start with "used_" or "played_" are hidden
## progress marks for the cross-run ones (every quirk, five characters).

const DATA := {
	"first_card": {"name": "FIRST CARD", "line": "FREE YOUR FIRST CLUB", "kind": "skill"},
	"combo_20": {"name": "COMBO MACHINE", "line": "LAND A 20-HIT COMBO", "kind": "skill"},
	"untouchable": {"name": "UNTOUCHABLE", "line": "WIN A CLUB FIGHT WITHOUT LOSING ATTENDANCE", "kind": "skill"},
	"campus_free": {"name": "CAMPUS FREED", "line": "FREE ALL 13 MAIN CLUBS", "kind": "skill"},
	"beat_admin": {"name": "CIRCULAR CANCELLED", "line": "BEAT THE ADMIN", "kind": "skill"},
	"fire_safety": {"name": "FIRE SAFETY", "line": "BEAT THE ADMIN WITH THE EXTINGUISHER", "kind": "skill"},
	"cat_dex": {"name": "CAT PERSON", "line": "PET EVERY KIND OF CAMPUS CAT", "kind": "discovery"},
	"laps_10": {"name": "TEN KILOMETRES", "line": "RUN 10 LAPS OF THE JOGGING TRACK IN ONE RUN", "kind": "discovery"},
	"side_club": {"name": "SIDE QUEST", "line": "FREE A SIDE CLUB", "kind": "discovery"},
	"all_quirks": {"name": "SIGNATURE MOVES", "line": "USE EVERY CHARACTER QUIRK", "kind": "discovery"},
	"nap": {"name": "POWER NAP", "line": "NAP IN V121", "kind": "discovery"},
	"pure_badmosi": {"name": "PURE BADMOSI", "line": "GET THE BADMOSI METER TO 80", "kind": "social"},
	"allies_5": {"name": "FRIENDS IN HIGH PLACES", "line": "HAVE 5 CLUBS ON YOUR SIDE", "kind": "social"},
	"squad": {"name": "SQUAD ROTATION", "line": "START RUNS AS 5 DIFFERENT CHARACTERS", "kind": "social"},
	"expelled": {"name": "EMAIL TO PARENTS", "line": "GET YOUR PARENTS EMAILED", "kind": "silly"},
	"backout": {"name": "KUNAL KA BACKOUT", "line": "BACK OUT OF A HIT AS MITTAL", "kind": "silly"},
	"backout_fail": {"name": "BACKED OUT OF THE BACKOUT", "line": "HAVE MITTAL'S BACKOUT FAIL", "kind": "silly"},
	"scroll": {"name": "ONE MORE SCROLL", "line": "GET STUCK ON THE PHONE MID-FIGHT", "kind": "silly"},
	"caught_3": {"name": "LOITERING", "line": "GET CAUGHT BY SECURITY 3 TIMES IN ONE RUN", "kind": "silly"},
}

const KIND_COLORS := {"skill": "gold", "discovery": "cyan", "social": "lime", "silly": "pink"}


## True when the run state already meets an achievement's condition. Ids that
## only an event can earn (a combo, a backout) are unlocked where it happens.
static func met(id: String, g: Node) -> bool:
	var t: Dictionary = g.tallies
	match id:
		"first_card": return g.cards.size() >= 1
		"campus_free": return g.club_card_count() >= Clubs.ORDER.size()
		"beat_admin": return g.cards.has("admin")
		# Loading hub.gd compiles the whole campus script: a 1.5 s stall on the web
		# build. Only pay for it once a cat has been found.
		"cat_dex": return cat_kinds_found(t) > 0 and cat_kinds_found(t) >= load("res://scripts/world/hub.gd").Cat.KINDS.size()
		"laps_10": return int(t.get("laps", 0)) >= 10
		"side_club": return Clubs.SIDE.any(func(i): return g.cards.has(i))
		"all_quirks": return quirks_used(g.achievements) >= quirk_count()
		"nap": return int(t.get("naps", 0)) >= 1
		"pure_badmosi": return g.badmosi() >= 80
		"allies_5": return g.cards.size() >= 5
		"squad": return g.achievements.keys().filter(func(k): return str(k).begins_with("played_")).size() >= 5
		"expelled": return int(t.get("expelled", 0)) >= 1 or g.sdc >= g.SDC_MAX
		"scroll": return int(t.get("phone", 0)) >= 1
		"caught_3": return int(t.get("caught", 0)) >= 3
	return false


static func cat_kinds_found(tallies: Dictionary) -> int:
	return tallies.keys().filter(func(k): return str(k).begins_with("cat_")).size()


static func quirk_count() -> int:
	return Roster.QUIRKS.size()


static func quirks_used(ach: Dictionary) -> int:
	return Roster.QUIRKS.keys().filter(func(q): return ach.has("used_" + q)).size()


## Unlocks every achievement whose condition now holds.
static func check(g: Node) -> void:
	for id in DATA:
		if not g.achievements.has(id) and met(id, g):
			g.unlock(id)
