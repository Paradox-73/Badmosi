extends Node
## Anonymous play stats, sent in batches to the events table of a Supabase
## project. Off when SUPABASE_URL is empty or the player turns
## ANONYMOUS PLAY STATS off in Options; then nothing is queued or sent.
##
## Call from anywhere:  Analytics.track("event_name", {"prop": value})
## Event names and props: see the "Analytics event contract" in the overhaul notes.
## Already fired: session_start, session_end, character_pick, club_start, club_end,
## sdc_warning, expelled, purchase, skill_upgrade, equip, quest, achievement, lap,
## option_changed. Still to fire where those features land: chest_open, dialogue_choice.
##
## Each row: session_id, player_id (random, kept in the options file), build,
## platform, event, props. The database sets ts.

const SUPABASE_URL := ""        # https://<project>.supabase.co
const SUPABASE_ANON_KEY := ""   # the project's public anon key; RLS lets it INSERT only
const BUILD := "rpg-1"
const FLUSH_SEC := 15.0

var session_id := ""
var queue: Array = []
var _session_t0 := 0
var _flush_t := 0.0
var _js_cb = null   # keeps the JavaScript visibility callback alive
var touched := false   # set by TouchControls on the first touch: the platform becomes "web-touch"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	session_id = _random_id()
	_session_t0 = Time.get_ticks_msec()
	if not OS.has_feature("web"):
		get_tree().auto_accept_quit = false   # quit() runs after the last batch is sent
	if OS.has_feature("web"):
		_js_cb = JavaScriptBridge.create_callback(_on_visibility)
		JavaScriptBridge.get_interface("document").addEventListener("visibilitychange", _js_cb)


func enabled() -> bool:
	return SUPABASE_URL != "" and SUPABASE_ANON_KEY != "" and bool(Game.opts.get("stats", true))


func track(event: String, props := {}) -> void:
	if not enabled():
		return
	queue.append({"session_id": session_id, "player_id": player_id(), "build": BUILD,
		"platform": platform(), "event": event, "props": props})


## Seconds since the game started.
func session_seconds() -> int:
	return (Time.get_ticks_msec() - _session_t0) / 1000


func player_id() -> String:
	if str(Game.opts.get("player_id", "")) == "":
		Game.opts["player_id"] = _random_id()
		Game.save_options()
	return Game.opts.player_id


func platform() -> String:
	if OS.has_feature("web"):
		return "web-touch" if touched else "web"
	return OS.get_name().to_lower()


func _process(delta: float) -> void:
	_flush_t += delta
	if _flush_t >= FLUSH_SEC:
		flush()


## Sends every queued row in one POST. Called every 15 s, on screen changes,
## on tab hide and on quit.
# shortcut: a failed POST drops its rows; keep them for a retry if the loss shows in the data.
func flush() -> HTTPRequest:
	_flush_t = 0.0
	if queue.is_empty() or not enabled():
		queue.clear()
		return null
	var body := JSON.stringify(queue)
	queue = []
	var req := HTTPRequest.new()
	add_child(req)
	req.timeout = 3.0
	req.request_completed.connect(func(_r, _c, _h, _b): req.queue_free())
	req.request(SUPABASE_URL + "/rest/v1/events", _headers(), HTTPClient.METHOD_POST, body)
	return req


func _headers() -> PackedStringArray:
	return PackedStringArray(["Content-Type: application/json", "apikey: " + SUPABASE_ANON_KEY,
		"Authorization: Bearer " + SUPABASE_ANON_KEY, "Prefer: return=minimal"])


## Ends the session and quits: the menu's QUIT and the window's close button.
func quit() -> void:
	track("session_end", end_props())
	var req := flush()
	if req:
		await req.request_completed
	get_tree().quit()


## A hidden tab may never run another frame, so this batch goes through the
## browser's fetch with keepalive instead of an HTTPRequest.
func _on_visibility(_args) -> void:
	if str(JavaScriptBridge.eval("document.visibilityState")) != "hidden":
		return
	track("session_end", end_props())
	if queue.is_empty():
		return
	var js := "fetch(%s, {method: 'POST', keepalive: true, headers: %s, body: %s})" % [
		JSON.stringify(SUPABASE_URL + "/rest/v1/events"),
		JSON.stringify({"Content-Type": "application/json", "apikey": SUPABASE_ANON_KEY,
			"Authorization": "Bearer " + SUPABASE_ANON_KEY, "Prefer": "return=minimal"}),
		JSON.stringify(JSON.stringify(queue))]
	queue = []
	JavaScriptBridge.eval(js)


func end_props() -> Dictionary:
	return {"seconds": session_seconds(), "cards": Game.card_count(), "bp": Game.bp}


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not OS.has_feature("web"):
		quit()


static func _random_id() -> String:
	var b := PackedByteArray()
	for i in 16:
		b.append(randi() % 256)
	return b.hex_encode()
