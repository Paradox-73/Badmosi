class_name Lore
## The Codex: lore entries read from data/lore.md, and the rules that unlock them.
## Each "## Title" in that file is an entry; the hidden line under it names
## the entry and its rule:  <!-- id: v121; unlock: cards:1|flag:read_circular -->
##
## A rule is one or more conditions joined by "|"; any one unlocks the entry.
##   start       always open
##   club:<id>   that club is freed this run (a card in Game.cards)
##   cards:<n>   at least n club cards this run
##   flag:<key>  Game.flags has the key (dialogue and the hub set "met_<npc>",
##               "read_circular", "betala_cut" and so on)
##   char:<id>   playing as that gang member
##   tally:<key> a run counter above zero (Game.tallies), such as "sdc"
## An unlocked entry stays unlocked: record() saves it in the options file.

const PATH := "res://data/lore.md"

static var _entries: Array = []


## Every entry: {id, title, rule, body}. Titles and bodies are upper case,
## because the pixel font has no lower case. Paragraphs are split by "\n\n".
static func entries() -> Array:
	if _entries.is_empty():
		_entries = parse(FileAccess.get_file_as_string(PATH))
	return _entries


static func parse(md: String) -> Array:
	var out := []
	var cur := {}
	var re := RegEx.create_from_string("<!--\\s*id:\\s*([a-z0-9_]+);\\s*unlock:\\s*([^ ]+)\\s*-->")
	for raw in md.split("\n"):
		var line := raw.strip_edges()
		if line.begins_with("## "):
			cur = {"id": "", "title": line.substr(3).to_upper(), "rule": "start", "body": ""}
			out.append(cur)
		elif cur.is_empty():
			continue
		elif re.search(line):
			var m := re.search(line)
			cur.id = m.get_string(1)
			cur.rule = m.get_string(2)
		elif line == "":
			if cur.body != "" and not cur.body.ends_with("\n\n"):
				cur.body += "\n\n"
		else:
			var sep := "" if cur.body == "" or cur.body.ends_with("\n\n") else " "
			cur.body += sep + line.to_upper()
	for e in out:
		e.body = e.body.strip_edges()
	return out


static func get_entry(id: String) -> Dictionary:
	for e in entries():
		if e.id == id:
			return e
	return {}


## True when the rule holds for the run in Game right now.
static func rule_holds(rule: String) -> bool:
	for cond in rule.split("|"):
		var kv := cond.split(":")
		var key := kv[0]
		var arg := kv[1] if kv.size() > 1 else ""
		match key:
			"start":
				return true
			"club":
				if Game.cards.has(arg):
					return true
			"cards":
				if Game.club_card_count() >= int(arg):
					return true
			"flag":
				if Game.flags.has(arg):
					return true
			"char":
				if Game.character == arg:
					return true
			"tally":
				if int(Game.tallies.get(arg, 0)) > 0:
					return true
	return false


static func unlocked(id: String) -> bool:
	if id in Game.opts.get("codex", []):
		return true
	var e := get_entry(id)
	return not e.is_empty() and rule_holds(e.rule)


## Saves every entry the current run has unlocked, so it stays open in later
## runs. Returns the ids that were new.
static func record() -> Array:
	var seen: Array = Game.opts.get("codex", [])
	var fresh := []
	for e in entries():
		if not e.id in seen and rule_holds(e.rule):
			fresh.append(e.id)
	if not fresh.is_empty():
		Game.opts["codex"] = seen + fresh
		Game.save_options()
	return fresh
