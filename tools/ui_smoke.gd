extends SceneTree
## Drives the hub's directory board, food stops, guards and pause menu, and fails on any
## script error. godot --headless --path . --script res://tools/ui_smoke.gd

var step := 0
var wait := 0
var fails := 0
var tries := 0
var main: Node


func check(cond: bool, name: String) -> void:
	if not cond:
		fails += 1
		print("FAIL ", name)


func tap(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	var r := InputEventAction.new()
	r.action = action
	r.pressed = false
	Input.parse_input_event(r)


## Presses or releases an action, for code that polls Input rather than reading events.
func hold(action: String, on: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = on
	Input.parse_input_event(e)


func is_script(n: Node, file: String) -> bool:
	return n.get_script() != null and n.get_script().resource_path.ends_with(file)


func talk_box() -> Node:
	for c in main.ui.get_children():
		if is_script(c, "dialogue.gd") and not c.is_queued_for_deletion():
			return c
	return null


func close_dialogues() -> void:
	for c in main.ui.get_children():
		if c.has_method("_end"):
			c._end()


func _process(_d: float) -> bool:
	if wait > 0:
		wait -= 1
		return false
	var G = root.get_node("Game")
	match step:
		0:
			G.opts_path = "user://test_options.json"   # keep the player's options and achievements untouched
			main = load("res://scenes/main.tscn").instantiate()
			root.add_child(main)
			wait = 5
		1:
			G.slot = 0  # autosaves go to a file no player slot uses
			G.new_run()
			G.bp = 1000
			main.change("hub", {})
			wait = 30
		2:
			check(main.screen_name == "hub", "hub opens")
			main.screen._open_board("1")
			wait = 5
		3:
			check(main.screen.busy, "board makes the hub busy")
			tap("down")
			tap("cancel")
			wait = 5
		4:
			check(not main.screen.busy, "K closes the board")
			main.screen._open_shop("$")
			wait = 5
		5:
			G.attendance = 50.0
			tap("accept")
			wait = 5
		6:
			check(is_equal_approx(G.attendance, 70.0) and G.bp == 925, "chai heals 20% for 75 BP")
			tap("cancel")
			wait = 5
		7:
			main.screen.set("pausable", true)
			tap("pause")
			wait = 5
		8:
			check(paused, "Esc pauses")
			for i in 4:   # BAG, SKILLS, CONTROLS, ASSISTS
				tap("down")
			tap("accept")
			wait = 5
		9:
			tap("accept")
			wait = 5
		10:
			check(G.assist_invincible, "assists page toggles Invincible")
			G.assist_invincible = false
			tap("cancel")
			wait = 3
		11:
			tap("cancel")
			wait = 5
		12:
			check(not paused, "back out of pause resumes")
			main.screen._open_shop("c")
			wait = 5
		13:
			tap("accept")
			wait = 5
		14:
			check(G.has_buff("speed") and G.bp == 775, "cold coffee gives the speed buff for 150 BP")
			tap("cancel")
			wait = 5
		15:
			main.screen._open_shop("P")
			wait = 5
		16:
			tap("accept")
			wait = 5
		17:
			check(G.truffles_t > 0.0 and G.bp == 400, "a Truffles order on the phone costs 375 BP and starts the timer")
			tap("cancel")
			G.truffles_t = 0.0
			G.attendance = 40.0
			main.screen.player.position = main.screen._stand(Vector2i(25, 16))  # away from the gate the rider starts at
			wait = 5
		18:
			check(main.screen.rider != null, "the rider sets off when the timer runs out")
			main.screen.rider.position = main.screen.player.position
			wait = 5
		19:
			check(is_equal_approx(G.attendance, 100.0) and G.has_buff("power") and G.tallies.get("truffles", 0) == 1 and G.truffles_t < 0.0, "the rider delivers a full heal and the power buff")
			G.end_club_buffs()
			close_dialogues()
			wait = 5
		20:
			var hub = main.screen
			check(hub.guards.size() == 3, "3 guards on SD")
			check(hub.guards.all(func(g): return hub.room.at(g.cell) in "jp"), "guards stay on the paths")
			G.bp = 100
			hub.safe_t = 0.0
			hub.guards[0].stop_t = 0.0
			hub.guards[0].position = hub.player.position
			wait = 5
		21:
			var gd = main.screen.guards[0]
			check(G.bp == 25 and G.tallies.get("fines", 0) == 75 and G.tallies.get("caught", 0) == 1 and gd.stop_t > 2.9, "a guard fines 75 BP and stands still")
			close_dialogues()
			check(main.screen.player.position == main.screen._gate_pos(), "a caught player goes back to the gate")
			wait = 5
		22:
			var hub2 = main.screen
			G.tallies.erase("laps")
			for pc in hub2.POSTS + [hub2.POSTS[0]]:
				hub2.player.position = hub2._stand(pc)
				hub2._walk(0.0)
			check(int(G.tallies.get("laps", 0)) == 1, "all 16 track posts and back to post 1 make a lap")
			var cat = hub2.cats[0]
			cat.pet_cd = 0.0
			cat.rest_t = 5.0
			cat.position = hub2.player.position
			wait = 3
		23:
			check(int(G.tallies.get("cats", 0)) == 1, "walking into a cat pets it")
			close_dialogues()
			G.bp = 1000
			main.screen._open_shop("E")
			wait = 5
		24:
			tap("accept")
			wait = 5
		25:
			check(G.equipped.get("hat", "") == "top_hat" and G.bp == 700, "the merch counter sells and equips the top hat")
			tap("accept")
			wait = 5
		26:
			check(not G.equipped.has("hat") and G.owns("top_hat") and G.bp == 700, "pressing an owned hat takes it off for free")
			G.bp = 100
			tap("down")
			tap("accept")
			wait = 5
		27:
			check(not G.owns("wizard_hat") and G.bp == 100 and main.screen.overlay.bad_t > 0.0, "a hat you cannot afford is refused with feedback")
			tap("cancel")
			wait = 5
		28:
			check(not main.screen.busy, "K closes the shop")
			G.bp = 1000
			tap("pause")
			wait = 5
		29:
			tap("down")
			tap("down")   # SKILLS
			tap("accept")
			wait = 5
		30:
			tap("accept")   # HUSTLE, 200 BP
			wait = 5
		31:
			check(G.skill_rank("hustle") == 1 and G.bp == 800, "the pause menu skill screen buys a rank")
			tap("cancel")
			wait = 3
		32:
			check(paused, "back from skills returns to the pause menu")
			tap("cancel")
			wait = 5
		33:
			check(not paused, "and back again resumes")
			var ch = main.screen.chests[0]
			ch.kind = "box"
			ch.cd = 0.0
			ch.position = main.screen.player.position
			wait = 3
		34:
			check(main.screen.overlay != null and main.screen.overlay.has_signal("done"), "walking into a chest asks to open it")
			tap("accept")
			wait = 5
		35:
			var ov = main.screen.overlay
			if ov != null and ov.phase != "result" and tries < 2000:   # the animation runs on real time
				tries += 1
				return false
			check(main.screen.overlay != null and main.screen.overlay.phase == "result" and int(G.tallies.get("chests", 0)) == 1, "a free chest shakes, bursts and shows its reward")
			if ov != null:
				ov.t = 1.0   # past the short guard that stops a held key skipping the card
			tap("accept")
			wait = 5
		36:
			check(main.screen.chests[0].opened and not main.screen.busy, "an opened chest stays open")
			close_dialogues()
			main.screen._talk("gupta")
			wait = 3
		37:
			check(talk_box() != null and main.screen.busy, "walking into Gupta opens a talk")
			hold("accept", true)
			wait = 1
		38:
			hold("accept", false)
			wait = 2
		39:
			check(talk_box()._choosing() and talk_box().opts.size() == 3, "J shows the whole line, then 3 choices")
			hold("down", true)
			wait = 1
		40:
			hold("down", false)
			hold("accept", true)
			wait = 1
		41:
			hold("accept", false)
			wait = 2
		42:
			check(G.meter.helpful == 53 and talk_box().node_id == "gupta.bet", "down and J pick the HELP choice: +3 HELPFUL, next line")
			close_dialogues()
			wait = 3
		43:
			check(not main.screen.busy, "the talk ends and the hub is free")
			hold("quests", true)
			wait = 2
		44:
			hold("quests", false)
			check(main.ui.get_children().any(func(c): return is_script(c, "journal.gd")), "Q opens the quest log")
			for c in main.ui.get_children():
				if is_script(c, "journal.gd"):
					c._t = 1.0   # past the guard that ignores the key which opened it
			hold("cancel", true)
			wait = 2
		45:
			hold("cancel", false)
			wait = 2
		46:
			check(not main.screen.busy and not main.ui.get_children().any(func(c): return is_script(c, "journal.gd") and not c.is_queued_for_deletion()), "K closes the quest log")
			main.screen._open_board("3")
			wait = 5
		47:
			tap("accept")
			wait = 40
		48:
			check(main.screen_name == "club", "board opens a club")
			print("ui smoke: %d problems" % fails)
			quit(1 if fails > 0 else 0)
			return true
	step += 1
	return false
