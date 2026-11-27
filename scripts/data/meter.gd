class_name Meter
## What the Badmosi meter does to the game. Each part (GOOD, HELPFUL, FUN,
## each 0..100 in Game.meter) and the whole meter (Game.badmosi()) sits at one
## of three levels: LOW below 30, HIGH at 70 or more, OK in between.

const LOW := 30
const HIGH := 70
const PARTS := ["good", "helpful", "fun", "badmosi"]
const NAMES := {"good": "GOOD", "helpful": "HELPFUL", "fun": "FUN", "badmosi": "BADMOSI"}
## What each level does, shown on the pause screen's METER page.
const EFFECTS := {
	"good": {"high": "GUARDS SEE 3 TILES, NOT 5, AND FINES ARE HALF.",
		"low": "GUARDS SEE 7 TILES, RUN FASTER, FINE 50% MORE."},
	"helpful": {"high": "YOUR CLOSEST GANG FRIEND JOINS EVERY FIGHT.",
		"low": "THE GANG HECKLES YOU: -2 HYPE AT FIGHT START."},
	"fun": {"high": "+15% BADMOSI POINTS. SILLY THINGS HAPPEN.",
		"low": "-15% BADMOSI POINTS. CAMPUS FEELS LIKE A SEMINAR."},
	"badmosi": {"high": "SHOPS LIKE YOU: 15% OFF EVERYTHING.",
		"low": "SHOPS DON'T TRUST YOU: 20% MARKUP."},
}


## The value of a part, or of the whole meter for "badmosi".
static func value(part: String) -> int:
	return Game.badmosi() if part == "badmosi" else int(Game.meter.get(part, 50))


## -1 for LOW, 0 for OK, 1 for HIGH.
static func level(part: String) -> int:
	var v := value(part)
	return -1 if v < LOW else (1 if v >= HIGH else 0)


static func level_name(part: String) -> String:
	return ["LOW", "OK", "HIGH"][level(part) + 1]


## Multiplier on shop prices, from the whole meter.
static func price_mult() -> float:
	return [1.2, 1.0, 0.85][level("badmosi") + 1]


## Multiplier on Badmosi Points earned, from FUN.
static func bp_mult() -> float:
	return [0.85, 1.0, 1.15][level("fun") + 1]


## Multiplier on campus fines, from GOOD.
static func fine_mult() -> float:
	return [1.5, 1.0, 0.5][level("good") + 1]


## How many tiles along a path a guard sees, from GOOD.
static func guard_sight() -> int:
	return [7, 5, 3][level("good") + 1]


## A guard's chase speed as a share of the player's walking speed, from GOOD.
static func guard_chase() -> float:
	return [0.95, 0.85, 0.75][level("good") + 1]


## The gang member who fights beside you: the one you get on best with
## (highest mood from talks), never the character you play.
static func ally_id() -> String:
	var best := ""
	var best_mood := -999
	for id in Roster.ORDER:
		if id == Game.character:
			continue
		var m := int(Game.flags.get("mood." + id, 0))
		if m > best_mood:
			best = id
			best_mood = m
	return best


## Called when a fight starts: HIGH HELPFUL sends an ally in, LOW HELPFUL costs hype.
static func fight_start(fight: Node) -> void:
	var lvl := level("helpful")
	if lvl == 1:
		var a := GangAlly.new()
		a.id = ally_id()
		a.fight = fight
		a.position = fight.player.position + Vector2(-14, 0)
		fight.actors.add_child(a)
		Fx.word(Roster.get_char(a.id).name + " JUMPS IN!", a.position + Vector2(0, -24), Px.C.lime)
	elif lvl == -1:
		Game.add_hype(-2)
		Fx.word("THE GANG HECKLES YOU: -2 HYPE", fight.player.position + Vector2(0, -24), Px.C.red)
