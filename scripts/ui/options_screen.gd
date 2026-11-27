extends Node2D
## Options: volumes, difficulty, rhythm offset, clean text, shake, flashing, fullscreen, controls.

var menu: MenuList


func _ready() -> void:
	var items: Array = OptionsItems.build(true)
	items.append({"text": "BACK", "on": _back})
	menu = MenuList.new(items, 240)
	menu.row_h = 11
	menu.position = Vector2(Px.W / 2.0, 30)
	menu.back.connect(_back)
	add_child(menu)


func _back() -> void:
	Game.save_options()
	Game.goto("menu")


func _process(_d: float) -> void:
	queue_redraw()


func _draw() -> void:
	UiChrome.header(self, "OPTIONS")
	# Only the controls of the device in use.
	var controls := [
		"KEYS: J ATTACK/CONFIRM  K DASH/BACK  L SPECIAL  I SWITCH",
		"HOLD F: FLIP THE TABLE   ESC OR P: PAUSE   F11: FULLSCREEN",
	]
	if Game.pad:
		controls = ["PAD: A CONFIRM/DASH  B BACK/DODGE  X ATTACK  Y SPECIAL",
			"RB SWITCH   HOLD LT+RT: FLIP THE TABLE   START: PAUSE"]
	elif Game.touch:
		controls = ["TOUCH: A ATTACK/CONFIRM  B DASH/BACK  C SPECIAL  D SWITCH",
			"HOLD FLIP: FLIP THE TABLE   II: PAUSE   TAP A ROW TO PICK IT"]
	for i in controls.size():
		Px.text_c(self, controls[i], Px.W / 2.0, 180 + i * 10, Px.C.steel, 8, true, true)
