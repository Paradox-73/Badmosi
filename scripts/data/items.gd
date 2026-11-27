class_name Items
## Everything the player can buy: food, weapons and cosmetics.
##
## DATA: item id -> {
##   name, kind ("food", "weapon", "hat", "outfit"), price (BP),
##   shop ("bhaskara", "coffee_cove", "barber", "phone", "stationery" (Bhaskara tuck shop),
##     "sports" (kit stall by the ground), "merch" (MPH merch counter)), desc,
##   effect: food -> what eating it does: heal (Attendance %), hype, buff (Game.BUFFS id),
##             clubs (how many clubs the buff lasts), order (true: a rider brings it);
##           weapon/hat/outfit -> Roster perk keys added to Game.stat() while equipped,
##             plus admin_dmg (extra damage on the Admin) and knockback (longer shoves),
##   look: overrides on the player's look while equipped (hat, cloth, shade, prop),
##   sprite: Px.ICONS name drawn for the item in shops, or "" (hats and outfits show the player wearing them) }
##
## Game API:
##   Game.buy(id) -> String           "" when bought, else the reason (shown to the player)
##   Game.equip(id) / Game.unequip(slot)
##   Game.owns(id) -> bool            Game.inventory: id -> count, Game.equipped: slot -> id
##   Items.in_shop(shop) -> Array     ids sold there, in DATA order
## A weapon, hat or outfit is bought once and equipped at once; food is used at once.

const SLOTS := ["weapon", "hat", "outfit"]

const DATA := {
	# Bhaskara canteen
	"chai": {"name": "CHAI", "kind": "food", "price": 75, "shop": "bhaskara", "desc": "+20% ATTENDANCE",
		"effect": {"heal": 20}, "sprite": "mug"},
	"veg_puff": {"name": "VEG PUFF", "kind": "food", "price": 150, "shop": "bhaskara", "desc": "+40% ATTENDANCE",
		"effect": {"heal": 40}, "sprite": "puff"},
	"masala_dosa": {"name": "MASALA DOSA", "kind": "food", "price": 300, "shop": "bhaskara", "desc": "FULL ATTENDANCE",
		"effect": {"heal": 100}, "sprite": "dosa"},
	"filter_coffee": {"name": "FILTER COFFEE", "kind": "food", "price": 200, "shop": "bhaskara", "desc": "FULL HYPE",
		"effect": {"hype": 10}, "sprite": "mug"},
	"fire_extinguisher": {"name": "EXTINGUISHER", "kind": "weapon", "price": 3000, "shop": "bhaskara",
		"desc": "+15% DMG, 2X ON THE ADMIN, FOAM",
		"effect": {"dmg": 0.15, "admin_dmg": 1.0, "knockback": 0.6}, "look": {"prop": "extinguisher"}, "sprite": "extinguisher"},
	# Coffee Cove
	"cold_coffee": {"name": "COLD COFFEE", "kind": "food", "price": 150, "shop": "coffee_cove", "desc": "+25% SPEED, NEXT CLUB",
		"effect": {"buff": "speed"}, "sprite": "mug"},
	"cappuccino": {"name": "CAPPUCCINO", "kind": "food", "price": 175, "shop": "coffee_cove", "desc": "-25% ATT. LOSS, NEXT CLUB",
		"effect": {"buff": "guard"}, "sprite": "mug"},
	"brownie": {"name": "BROWNIE", "kind": "food", "price": 100, "shop": "coffee_cove", "desc": "+30% ATTENDANCE",
		"effect": {"heal": 30}, "sprite": "brownie"},
	# Barber
	"betala_cut": {"name": "BETALA CUT", "kind": "food", "price": 125, "shop": "barber", "desc": "BALD: +25% SPEED, +3 HYPE, 2 CLUBS",
		"effect": {"buff": "speed", "clubs": 2, "hype": 3}, "sprite": "scissors"},
	# Phone delivery
	"truffles": {"name": "TRUFFLES", "kind": "food", "price": 375, "shop": "phone", "desc": "BURGER: FULL ATT., +25% DMG",
		"effect": {"order": true}, "sprite": "burger"},
	"juicy": {"name": "JUICY", "kind": "food", "price": 100, "shop": "phone", "desc": "JUICE: +30% ATT. (RISKY)",
		"effect": {"order": true}, "sprite": "juice"},
	# Bhaskara tuck shop (stationery) and the sports kit stall by the ground
	"steel_ruler": {"name": "STEEL RULER", "kind": "weapon", "price": 600, "shop": "stationery", "desc": "+10% FIGHT DAMAGE",
		"effect": {"dmg": 0.1}, "look": {"prop": "ruler"}, "sprite": "ruler"},
	"cricket_bat": {"name": "CRICKET BAT", "kind": "weapon", "price": 1500, "shop": "sports", "desc": "+20% DMG, LONGER SHOVES",
		"effect": {"dmg": 0.2, "knockback": 0.3}, "look": {"prop": "bat"}, "sprite": "bat"},
	# Cosmetics
	"top_hat": {"name": "TOP HAT", "kind": "hat", "price": 300, "shop": "merch", "desc": "VERY DISTINGUISHED",
		"effect": {}, "look": {"hat": "tophat"}, "sprite": ""},
	"wizard_hat": {"name": "WIZARD HAT", "kind": "hat", "price": 450, "shop": "merch", "desc": "FOR SERIOUS BADMOSI",
		"effect": {}, "look": {"hat": "wizard"}, "sprite": ""},
	"bandana": {"name": "BANDANA", "kind": "hat", "price": 250, "shop": "merch", "desc": "FEST NIGHT LOOK",
		"effect": {}, "look": {"hat": "bandana"}, "sprite": ""},
	"crown": {"name": "PAPER CROWN", "kind": "hat", "price": 800, "shop": "merch", "desc": "KING OF CAMPUS",
		"effect": {}, "look": {"hat": "crown"}, "sprite": ""},
	"fest_tee": {"name": "FEST TEE", "kind": "outfit", "price": 350, "shop": "merch", "desc": "VIOLET, SLIGHTLY SWEATY",
		"effect": {}, "look": {"cloth": "violet", "shade": "plum"}, "sprite": ""},
	"hoodie": {"name": "CLUB HOODIE", "kind": "outfit", "price": 500, "shop": "merch", "desc": "TEAL. 2 AM APPROVED",
		"effect": {}, "look": {"cloth": "teal", "shade": "navy"}, "sprite": ""},
}


static func get_item(id: String) -> Dictionary:
	return DATA.get(id, {})


static func in_shop(shop: String) -> Array:
	return DATA.keys().filter(func(id): return DATA[id].shop == shop)


static func equippable(id: String) -> bool:
	return get_item(id).get("kind", "") in SLOTS
