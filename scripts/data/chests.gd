class_name Chests
## Campus chests (a gamble) and the double-or-nothing club bet.
##
## KINDS: chest kind -> {name, cost (BP to open, 0 = free), weights: rarity -> weight}.
## A chest's rarity is rolled when it opens, so a paid chest can still be COMMON
## (less BP than it cost) or CURSED.
## Reward: {rarity, kind ("bp", "food", "item", "buff", "upset", "fine", "hype"),
##   id (item or buff id, or ""), amount (BP gained or lost, 0 if none), text}.
##
## Chests.open(kind, rng) -> reward, or {"error": reason} when you can't pay.
## Chests.bet_payout(stake, how) -> BP paid back after a club ("straight" doubles it).

const KINDS := {
	"box": {"name": "CARDBOARD BOX", "cost": 0, "weights": {"common": 70, "rare": 20, "epic": 2, "cursed": 8}},
	"trunk": {"name": "LOCKED TRUNK", "cost": 150, "weights": {"common": 40, "rare": 38, "epic": 10, "cursed": 12}},
	"locker": {"name": "GOLD LOCKER", "cost": 400, "weights": {"common": 15, "rare": 45, "epic": 25, "cursed": 15}},
	"drop": {"name": "CLUB CHEST", "cost": 0, "weights": {"common": 40, "rare": 38, "epic": 14, "cursed": 8}},
}
const RARITIES := ["common", "rare", "epic", "cursed"]
const RARITY_COL := {"common": "steel", "rare": "cyan", "epic": "violet", "cursed": "red"}

const COMMON_FOOD := ["chai", "brownie", "veg_puff"]
const RARE_FOOD := ["masala_dosa", "filter_coffee", "cold_coffee", "cappuccino"]
const BUFFS := ["speed", "guard", "power"]

const BET_STAKES := [100, 250]


static func roll_rarity(weights: Dictionary, rng: RandomNumberGenerator) -> String:
	var total := 0
	for r in RARITIES:
		total += int(weights.get(r, 0))
	var n := rng.randi_range(0, total - 1)
	for r in RARITIES:
		n -= int(weights.get(r, 0))
		if n < 0:
			return r
	return "common"


## What a chest of this rarity holds. Pure: reads Game only to skip owned cosmetics.
static func roll_reward(rarity: String, rng: RandomNumberGenerator) -> Dictionary:
	var r := {"rarity": rarity, "kind": "bp", "id": "", "amount": 0}
	var p := rng.randf()
	match rarity:
		"common":
			if p < 0.6:
				r.amount = rng.randi_range(30, 120)
			else:
				r.kind = "food"
				r.id = COMMON_FOOD[rng.randi() % COMMON_FOOD.size()]
		"rare":
			if p < 0.5:
				r.amount = rng.randi_range(120, 360)
			elif p < 0.75:
				r.kind = "food"
				r.id = RARE_FOOD[rng.randi() % RARE_FOOD.size()]
			else:
				r.kind = "buff"
				r.id = BUFFS[rng.randi() % BUFFS.size()]
		"epic":
			var looks: Array = Items.DATA.keys().filter(func(i): return Items.get_item(i).kind in ["hat", "outfit"] and not Game.owns(i))
			if p < 0.5 and not looks.is_empty():
				r.kind = "item"
				r.id = looks[rng.randi() % looks.size()]
			else:
				r.amount = rng.randi_range(400, 900)
		"cursed":
			if p < 0.4:
				r.kind = "upset"
			elif p < 0.75:
				r.kind = "fine"
				r.amount = rng.randi_range(50, 150)
			else:
				r.kind = "hype"
	return r


## Pays for and opens a chest, applies what is inside, and sends chest_open.
static func open(kind: String, rng: RandomNumberGenerator) -> Dictionary:
	var k: Dictionary = KINDS[kind]
	var cost := int(k.cost)
	if Game.bp < cost:
		return {"error": "NOT ENOUGH BP. THE LOCK STAYS SHUT."}
	Game.add_bp(-cost)
	var r := roll_reward(roll_rarity(k.weights, rng), rng)
	_apply(r)
	Analytics.track("chest_open", {"chest": kind, "cost": cost, "reward": "%s:%s" % [r.kind, r.id if r.id != "" else str(r.amount)], "rarity": r.rarity})
	Game.tally("chests")
	Game.save_run()
	return r


static func _apply(r: Dictionary) -> void:
	match r.kind:
		"bp":
			var before := Game.bp
			Game.add_bp(int(r.amount))
			r.amount = Game.bp - before
			r.text = "+%d BP" % r.amount
		"food":
			Game.inventory[r.id] = int(Game.inventory.get(r.id, 0)) + 1
			r.text = Items.get_item(r.id).name + ": IN YOUR BAG"
		"item":
			Game.inventory[r.id] = 1
			r.text = Items.get_item(r.id).name + "! WEAR IT FROM THE BAG"
		"buff":
			Game.add_buff(r.id)
			r.text = "%s TILL THE NEXT CLUB" % Game.BUFFS[r.id].desc
		"upset":
			Game.add_buff("upset")
			r.text = "PET KHARAB! -25% SPEED TILL THE NEXT CLUB"
		"fine":
			r.amount = Game.fine(int(r.amount))
			r.text = "A FAKE CHEST. SECURITY FINES YOU %d BP" % r.amount
		"hype":
			Game.add_hype(-Game.hype)
			r.text = "THE ADMIN CONFISCATED ALL YOUR HYPE"


## The stakes a player with bp Badmosi Points can bet.
static func stakes(bp: int) -> Array:
	return BET_STAKES.filter(func(s): return s <= bp)


## BP paid back on a bet. Only a straight minigame win pays: double the stake.
static func bet_payout(stake: int, how: String) -> int:
	return stake * 2 if how == "straight" else 0
