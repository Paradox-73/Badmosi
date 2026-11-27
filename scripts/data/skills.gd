class_name Skills
## Skills bought with Badmosi Points. Each has ranks 1..max.
##
## DATA: skill id -> {
##   name, desc (per rank), max (ranks), cost (BP for rank 1, 2, 3 ...),
##   effect (a Roster perk key: speed, dmg, guard, dodge, bp, time, window, hype),
##   per (added to Game.stat(effect) per rank) }
##
## Game API:
##   Game.skills: id -> rank (missing = 0)
##   Game.skill_rank(id) -> int
##   Game.next_skill_cost(id) -> int   BP for the next rank, -1 at max rank
##   Game.buy_skill(id) -> String      "" when bought, else the reason

const ORDER := ["hustle", "jugaad", "thick_skin", "footwork", "cramming", "rhythm", "side_hustle", "hype_man"]

const DATA := {
	"hustle": {"name": "HUSTLE", "desc": "+5% MOVE SPEED", "max": 3, "cost": [200, 400, 700], "effect": "speed", "per": 0.05},
	"jugaad": {"name": "JUGAAD PUNCH", "desc": "+6% FIGHT DAMAGE", "max": 3, "cost": [250, 500, 900], "effect": "dmg", "per": 0.06},
	"thick_skin": {"name": "THICK SKIN", "desc": "-5% ATTENDANCE LOSS", "max": 3, "cost": [250, 500, 900], "effect": "guard", "per": 0.05},
	"footwork": {"name": "FOOTWORK", "desc": "-10% DODGE COOLDOWN", "max": 3, "cost": [150, 300, 600], "effect": "dodge", "per": 0.1},
	"cramming": {"name": "LAST-NIGHT CRAMMING", "desc": "+7% MINIGAME TIME", "max": 3, "cost": [200, 400, 700], "effect": "time", "per": 0.07},
	"rhythm": {"name": "SENSE OF RHYTHM", "desc": "+6% TIMING WINDOWS", "max": 3, "cost": [200, 400, 700], "effect": "window", "per": 0.06},
	"side_hustle": {"name": "SIDE HUSTLE", "desc": "+8% BP EARNED", "max": 3, "cost": [300, 600, 1000], "effect": "bp", "per": 0.08},
	"hype_man": {"name": "HYPE MAN", "desc": "+1 HYPE AT FIGHT START", "max": 3, "cost": [200, 400, 700], "effect": "hype", "per": 1.0},
}


static func get_skill(id: String) -> Dictionary:
	return DATA.get(id, {})
