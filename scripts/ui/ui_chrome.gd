class_name UiChrome
## The look the menu screens share: one title style, one panel style, one
## key-hint footer, and word wrap for long text in the pixel font. Hints are
## written with keyboard keys; Px.text swaps in pad or touch glyphs.

const TITLE_Y := 8
const FOOTER_Y := 204   # 12 px above the bottom of the 216 px screen


## Clears the screen and draws its title, gold at title size, underlined.
static func header(ci: CanvasItem, title: String) -> void:
	ci.draw_rect(Rect2(0, 0, Px.W, Px.H), Px.C.ink)
	Px.text_c(ci, title, Px.W / 2.0, TITLE_Y, Px.C.gold, 16)
	var w := Px.text_w(title, 16) + 16
	ci.draw_rect(Rect2(roundi((Px.W - w) / 2.0), TITLE_Y + 19, w, 1), Px.C.plum)


## The key hints along the bottom, as "J: SELECT   K: BACK".
static func footer(ci: CanvasItem, hints: String) -> void:
	Px.text_c(ci, hints, Px.W / 2.0, FOOTER_Y, Px.C.steel)


static func panel(ci: CanvasItem, r: Rect2) -> void:
	Px.panel(ci, r, Px.C.night, Px.C.mist)


## Splits s into lines of at most n characters, breaking at spaces.
## "\n" in s forces a break; an empty line stays as a gap.
static func wrap(s: String, n: int) -> Array:
	var out := []
	for para in s.split("\n"):
		var line := ""
		for w in para.split(" ", false):
			if line != "" and line.length() + 1 + w.length() > n:
				out.append(line)
				line = ""
			line = w if line == "" else line + " " + w
		out.append(line)
	return out
