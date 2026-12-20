extends Node
## Pixel art library: the palette, sprites drawn from text, generated tiles,
## and small helpers for pixel-font labels. Every texture is built once and cached.

const W := 384
const H := 216
const TOP := 24          # height of the HUD band
const TILE := 16
const COLS := 24
const ROWS := 12

const C := {
	"ink": Color("140f1d"), "night": Color("22182f"), "plum": Color("3b2a4d"),
	"slate": Color("4b5a7a"), "steel": Color("7d8fb3"), "mist": Color("c3d0e6"),
	"white": Color("f4f1e8"), "red": Color("e2384a"), "tele": Color("ffffff"),
	"orange": Color("f27d2e"), "gold": Color("f6c445"), "lime": Color("9bdc4b"),
	"green": Color("3a9e58"), "teal": Color("2b7f86"), "cyan": Color("5fd3e0"),
	"blue": Color("3a5fcf"), "violet": Color("8c4fd6"), "pink": Color("f07ab5"),
	"brown": Color("7a4a33"), "tan": Color("c98e5f"), "dark": Color("0b0910"),
	"skin1": Color("f2c49b"), "skin2": Color("c68a5c"), "skin3": Color("8d5a3b"),
	"grey": Color("8a8580"), "olive": Color("6f7d3a"), "navy": Color("1f2a55"),
	"maroon": Color("7a2236"), "sand": Color("e6cf98"), "jade": Color("1f6e5a"),
}

# The Badmosi flame: the game icon and the logo mark.
const FLAME := [
	".......r........",
	".......rr.......",
	"......rrr.......",
	"......rrrr..r...",
	".....rrorr..rr..",
	"..r..rroorr.rr..",
	"..rr.rrooorrrr..",
	"..rrrroooorrrr..",
	".rrrroooyyoorrr.",
	".rrrooyyyyoorrr.",
	".rrrooyyyyyoorr.",
	".rrooyywwyyoorr.",
	"..rrooywwyyoor..",
	"..rrrooyyyoorr..",
	"...rrroooorrr...",
	".....rrrrrr.....",
]

var font: FontFile
var _cache := {}
## The art pack: pack.json and the images it names, under the pack's "root". The
## college cast in assets/college/ is the team's own art. Run with --classic-art
## to draw every sprite in code as before.
var pack := {}
const PACK := "res://assets/college/pack.json"

# Front-facing chibi body. Keys: k outline, h hair, s skin, e eye, c cloth,
# d cloth shade, a accent, p pants, b shoes.
const BODY := [
	"................",
	".....kkkkkk.....",
	"....khhhhhhk....",
	"...khhhhhhhhk...",
	"...ahssssssha...",
	"...asessssesa...",
	"...kssssssssk...",
	"....ksseessk....",
	".....kkkkkk.....",
	"....kccccccdk...",
	"...kcccaacccdk..",
	"...sccccccccds..",
	"....kpppppppk...",
]
const LEGS := {
	"idle": ["....kppk.kppk...", "....kppk.kppk...", "....kbbk.kbbk..."],
	"walk1": ["....kppk.kppk...", "....kbbk.kppk...", ".........kbbk..."],
	"walk2": ["....kppk.kppk...", "....kppk.kbbk...", "....kbbk........"],
}
# A smaller 12 x 12 body, for Juniors.
const MINI := [
	"............",
	"...kkkkkk...",
	"..khhhhhhk..",
	"..ksesssesk.",
	"..kssssssk..",
	"...kkkkkk...",
	"..kccaaccdk.",
	".scccccccds.",
	"..kppppppk..",
]
const MINI_LEGS := {
	"idle": ["..kpk..kpk..", "..kbk..kbk..", "............"],
	"walk1": ["..kbk..kpk..", ".......kbk..", "............"],
	"walk2": ["..kpk..kbk..", "..kbk.......", "............"],
}
# Hats sit in 4 rows above the 16 x 16 body, for club heads.
const HATS := {
	"none": ["................", "................", "................", "................"],
	"crown": ["................", "....a..a..a.....", "....aaaaaaa.....", "....kkkkkkk....."],
	"cap": ["................", "................", "....kkkkkkk.....", "...kaaaaaaaaa..."],
	"beret": ["................", "......kkk.......", "....kaaaaaak....", "...kaaaaaaaaak.."],
	"tophat": ["....kkkkkkk.....", "....kaaaaak.....", "....kaaaaak.....", "..kkkkkkkkkkk..."],
	"antenna": ["........a.......", "........k.......", ".......kak......", "........k......."],
	"headset": ["................", "....kkkkkkkk....", "...k........k...", "..ak........ka.."],
	"bun": ["................", "......kkkk......", ".....khhhhk.....", "......kkkk......"],
	"horns": ["................", "...a........a...", "...ka......ak...", "....k......k...."],
	"visor": ["................", "................", "................", "..kaaaaaaaaaak.."],
	"chef": ["....kkkkkkkk....", "...kwwwwwwwwk...", "....kwwwwwwk....", "....kkkkkkkk...."],
	"mortar": ["................", "..kkkkkkkkkkkk..", "....kkkkkkkk.Y..", "......kkkk...Y.."],
	"wizard": ["........k.......", ".......kak......", "......kaYak.....", "....kaaaaaaak..."],
	"bandana": ["................", "................", "....kaaaaaak.a..", "...kaaaaaaaaka.."],
	"flower": ["................", "................", "..........RR....", ".........RYRR..."],
}
# Optional look keys that change the silhouette. Each entry maps a BODY row
# to a 16-character overlay; "." keeps the pixel underneath. Order of use:
# style (hair), face, prop, badge.
const STYLES := {
	"long": {4: "..kh........hk..", 5: "..kh........hk..", 6: "..kh........hk..", 7: "...kh......hk...", 8: "....k......k...."},
	"spiky": {0: "....h..hh..h....", 1: "....hhhhhhhh...."},
	"mohawk": {0: ".......hh.......", 1: ".....khhhhk.....", 2: "....kshhhhsk....", 3: "...ksshhhhssk...", 4: "....s......s...."},
	"bald": {2: "....kswssssk....", 3: "...kssssssssk...", 4: "....s......s...."},
	"ponytail": {3: ".............ak.", 4: ".............hhk", 5: "..............hk", 6: "..............hk"},
	"afro": {0: ".....kkkkkk.....", 1: "....khhhhhhk....", 2: "...khhhhhhhhk...", 3: "..khhhhhhhhhhk..", 4: "..kh........hk..", 5: "...k........k..."},
}
const FACES := {
	"glasses": {4: "....kkk..kkk....", 5: "....kwkkkkwk...."},
	"shades": {4: "....kwkkkkwk....", 5: ".....kk..kk....."},
	"monocle": {4: ".........kkk....", 5: ".........kwk....", 6: "..........Y.....", 7: "..........Y....."},
	"beard": {6: "...kh......hk...", 7: "....khheehhk....", 8: ".....khhhhk....."},
	"moustache": {7: "......hhhh......"},
}
const PROPS := {
	"headphones": {1: "....kaaaaaak....", 4: "..kk........kk..", 5: "..aa........aa..", 6: "..kk........kk.."},
	"camera": {9: "......kk........", 10: ".....kGGGGk.....", 11: ".....kGkwGk.....", 12: ".....kkkkkk....."},
	"book": {10: ".....kwwkwwk....", 11: ".....kLwkLwk....", 12: ".....kRRRRRk...."},
	"laptop": {9: ".....kkkkkk.....", 10: ".....kaaaak.....", 11: "....kkkkkkkk...."},
	"mic": {7: ".............GG.", 8: ".............GG.", 9: "..............k.", 10: "..............k.", 11: "..............k."},
	"clipboard": {8: ".............NYN", 9: ".............wLw", 10: ".............www", 11: ".............sLw", 12: ".............NNN"},
	"telescope": {6: "...............Y", 7: "..............LL", 8: ".............LL.", 9: ".............L.."},
	"ladle": {6: ".............GGG", 7: ".............kGk", 8: "..............G.", 9: "..............G.", 10: "..............G."},
	"brush": {5: "..............a.", 6: "..............a.", 7: "..............k.", 8: "..............N.", 9: "..............N.", 10: "..............N."},
	"pencil": {6: "..............k.", 7: "..............T.", 8: "..............Y.", 9: "..............Y.", 10: "..............Y.", 11: "..............R."},
	"clapper": {7: ".............wkw", 8: ".............kkk", 9: ".............kwk"},
	"gavel": {6: ".............NNN", 7: ".............NNN", 8: "..............N.", 9: "..............N.", 10: "..............N."},
	"popcorn": {8: ".............wYw", 9: ".............RwR", 10: ".............RwR"},
	"sapling": {7: ".............J.J", 8: "..............J.", 9: ".............NNN", 10: ".............NNN"},
	"flute": {7: "........NNNNNNN."},
	"quill": {6: "...............w", 7: "..............ww", 8: "..............w.", 9: ".............k.."},
	"coin": {8: ".............YYY", 9: ".............YNY", 10: ".............YYY"},
	"megaphone": {7: "..............kY", 8: ".............kYY", 9: "..............kY", 10: "..............k."},
	"pawn": {6: "..............w.", 7: ".............www", 8: "..............w.", 9: ".............www"},
	"phone": {8: ".............kk.", 9: ".............ak.", 10: ".............kk."},
	"pointer": {5: "...............N", 6: "...............N", 7: "..............N.", 8: "..............N.", 9: "..............N.", 10: "..............N."},
	"bag": {8: ".............k.k", 9: ".............aaa", 10: ".............aaa", 11: ".............saa", 12: ".............aaa"},
	"ruler": {6: ".............YYY", 7: "..............Y.", 8: "..............Y.", 9: "..............Y.", 10: "..............Y."},
	"mug": {9: ".............ww.", 10: ".............wwk", 11: ".............sw."},
	"trophy": {6: ".............YYY", 7: "..............Y.", 8: ".............YYY"},
	"basketball": {8: ".............OOO", 9: ".............kkk", 10: ".............OOO"},
	"volleyball": {8: ".............wwY", 9: ".............wYw", 10: ".............Yww"},
	"racket": {5: ".............kkk", 6: ".............kwk", 7: ".............kwk", 8: ".............kkk", 9: "..............N.", 10: "..............N."},
	"extinguisher": {4: "..............kk", 5: ".............kGk", 6: ".............kRk", 7: ".............RRR", 8: ".............RwR", 9: ".............RRR", 10: ".............RRR", 11: ".............kkk"},
	"bat": {3: "...............N", 4: "..............TN", 5: "..............TN", 6: ".............TN.", 7: ".............TN.", 8: ".............N..", 9: ".............N.."},
}
# 12 x 12 item icons for shops, the bag and chest rewards (Items.DATA sprite).
const ICONS := {
	"mug": ["............", "....w.w.....", ".....w.w....", "............", "..kkkkkkk...", "..kTTTTTkkk.",
		"..kNNNNNk.k.", "..kwwwwwk.k.", "..kwwwwwkkk.", "..kwwwwwk...", "...kkkkk....", "............"],
	"puff": ["............", "............", ".....kk.....", "....kYYk....", "...kYOYYk...", "...kYYYOk...",
		"..kYOYYYYk..", "..kYYYYOYk..", ".kYYOYYYYYk.", ".kkkkkkkkkk.", "............", "............"],
	"dosa": ["............", "............", "..........kk", "........kkYk", "......kkYYOk", "....kkYYOYk.",
		"..kkYYYYYk..", ".kOYYYOkk...", "kkkkkkkk....", "GwwwwwwwwwwG", ".GGGGGGGGGG.", "............"],
	"brownie": ["............", "............", "............", "...kkkkkk...", "..kNNNNNNk..", ".kNDNNDNNNk.",
		".kNNNNNNDNk.", ".kNNDNNNNNk.", ".kkkkkkkkkk.", "............", "............", "............"],
	"scissors": ["............", ".kk......kk.", ".kGk....kGk.", "..kGk..kGk..", "...kGkkGk...", "....kGGk....",
		".....kk.....", "....kRkkRk..", "...kR.kk.Rk.", "..kR..kk..Rk", "..kRRk..kRRk", "...kk....kk."],
	"burger": ["............", "...kkkkkk...", "..kOOOOOOk..", ".kOwOOOwOOk.", ".kOOOOOOOOk.", ".kJJJJJJJJk.",
		".kYYYYYYYYk.", ".kNNNNNNNNk.", ".kOOOOOOOOk.", "..kkkkkkkk..", "............", "............"],
	"juice": ["........k...", ".......k....", "..kkkkkkkk..", "..kwwwwkwk..", "..kOOOOkOk..", "..kOOOOOOk..",
		"...kOOOOk...", "...kOOOOk...", "...kOOOOk...", "...kkkkkk...", "............", "............"],
	"extinguisher": ["....kkk.....", "...kGGGkkk..", "....kGk..k..", "...kRRRk..k.", "..kRRRRRk.k.", "..kRwwwRk.k.",
		"..kRwRwRk...", "..kRwwwRk...", "..kRRRRRk...", "..kRRRRRk...", "..kDDDDDk...", "...kkkkk...."],
	"bat": ["..........kk", ".........kTk", "........kTTk", ".......kTTk.", "......kTTk..", ".....kTTk...",
		"....kTTk....", "...kTTk.....", "..kNk.......", ".kNk........", "kNk.........", "kk.........."],
	"ruler": ["..........kk", ".........kMk", "........kMGk", ".......kMGk.", "......kMkk..", ".....kMGk...",
		"....kMGk....", "...kMkk.....", "..kMGk......", ".kMGk.......", "kMGk........", "kkk........."],
}
const BADGES := {
	"star": {9: ".......Y........", 10: "......YYY.......", 11: "......Y.Y......."},
	"heart": {9: "......R.R.......", 10: "......RRR.......", 11: ".......R........"},
	"bolt": {9: "........Y.......", 10: "......YYY.......", 11: "......Y........."},
	"pi": {9: "......wwww......", 10: ".......w.w......", 11: ".......w.w......"},
	"chip": {9: "......k.k.......", 10: ".....kJJJk......", 11: "......k.k......."},
	"ring": {9: "......YYY.......", 10: "......Y.Y.......", 11: "......YYY......."},
	"cross": {9: ".......R........", 10: "......RRR.......", 11: ".......R........"},
}


func _ready() -> void:
	font = load("res://assets/fonts/pix5x7.fnt")
	if FileAccess.file_exists(PACK) and not "--classic-art" in OS.get_cmdline_user_args():
		var d = JSON.parse_string(FileAccess.get_file_as_string(PACK))
		if d is Dictionary:
			pack = d


## A region of a pack image, cached. spec is [path, x, y, w, h] (w, h default 16).
func pack_tex(spec: Array) -> Texture2D:
	var key := "pack:" + str(spec)
	if _cache.has(key):
		return _cache[key]
	var src: Texture2D = load(pack.get("root", "res://art/") + spec[0])
	var t: Texture2D = src
	if spec.size() >= 3:
		var at := AtlasTexture.new()
		at.atlas = src
		at.region = Rect2(spec[1], spec[2], spec[3] if spec.size() > 3 else 16, spec[4] if spec.size() > 4 else 16)
		t = at
	_cache[key] = t
	return t


## The pack image region for spec as an Image, for baking into a bigger image.
func pack_img(spec: Array) -> Image:
	var t := pack_tex(spec)
	var im: Image = (t.atlas.get_image().get_region(t.region) if t is AtlasTexture else t.get_image())
	im.convert(Image.FORMAT_RGBA8)
	return im


## A look's identity for the pack's character table: its colours and style, not its hat.
func look_key(look: Dictionary) -> String:
	return "%s/%s/%s/%s/%s/%s" % [look.get("hair", ""), look.get("skin", ""), look.get("cloth", ""),
		look.get("accent", ""), look.get("pants", ""), look.get("style", "")]


## The pack's 38 x 38 face portrait for a look, or null without a pack.
func portrait(look: Dictionary) -> Texture2D:
	var c: Dictionary = pack.get("chars", {})
	if not c.has("face"):
		return null
	var sheet := _sheet(look)
	return null if sheet == "" else pack_tex([c.get("dir", "") + sheet + c.face])


func _sheet(look: Dictionary) -> String:
	var c: Dictionary = pack.get("chars", {})
	var k := look_key(look)
	var sheet: String = c.get("map", {}).get(k, "")
	var pool: Array = c.get("pool", [])
	if sheet == "" and not pool.is_empty():
		sheet = pool[absi(k.hash()) % pool.size()]
	return sheet


## The pack's frame for a look: the sheet the table names, or one picked from
## the pool by the look's key so a person always gets the same sheet.
func _pack_char(look: Dictionary, frame: String) -> Texture2D:
	var c: Dictionary = pack.get("chars", {})
	var sheet := _sheet(look)
	if sheet == "":
		return null
	var row: int = c.get("rows", {}).get(frame, 0)
	var size: int = c.get("size", 16)
	var fh: int = c.get("h", size)
	var spec := [c.get("dir", "") + sheet + c.get("file", ""), c.get("col", 0) * size, row * fh, size, fh]
	var hat: String = look.get("hat", "none")
	if hat == "none" or not HATS.has(hat):
		return pack_tex(spec)
	# A hat from the shop or a uniform cap: the code-drawn hat rows set on the top of the sprite's head.
	var key := "packhat:%s:%s:%s" % [str(spec), hat, str(look.hash())]
	if not _cache.has(key):
		var body := pack_img(spec)
		var top := 0   # the first row with 3+ pixels: the hair mass, not a 1 px tip above it
		while top < body.get_height() - 1:
			var n := 0
			for x in body.get_width():
				n += 1 if body.get_pixel(x, top).a > 0.5 else 0
			if n >= 3:
				break
			top += 1
		top += 1   # sit the hat a pixel into the hair
		var cap := img(HATS[hat], char_pal(look))
		var lift := maxi(0, cap.get_height() - 1 - top)   # grow the frame upward when the hat would stick out
		var out := Image.create_empty(size, fh + lift, false, Image.FORMAT_RGBA8)
		out.blit_rect(body, Rect2i(0, 0, size, fh), Vector2i(0, lift))
		out.blend_rect(cap, Rect2i(Vector2i.ZERO, cap.get_size()), Vector2i(0, top + lift - cap.get_height() + 1))
		_cache[key] = ImageTexture.create_from_image(out)
	return _cache[key]


func col(name: String) -> Color:
	return C.get(name, Color.MAGENTA)


## Builds an image from rows of characters. pal maps a character to a Color.
func img(rows: Array, pal: Dictionary) -> Image:
	var h := rows.size()
	var w := 0
	for r in rows:
		w = maxi(w, r.length())
	var im := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var r: String = rows[y]
		for x in r.length():
			var ch := r[x]
			if pal.has(ch):
				im.set_pixel(x, y, pal[ch])
	return im


func tex_from(key: String, rows: Array, pal: Dictionary) -> Texture2D:
	if _cache.has(key):
		return _cache[key]
	var t := ImageTexture.create_from_image(img(rows, pal))
	_cache[key] = t
	return t


## A character palette from a look dictionary (hair, skin, cloth, shade, accent, pants, shoes).
func char_pal(look: Dictionary) -> Dictionary:
	return {
		"k": C.dark, "e": C.dark,
		"h": col(look.get("hair", "brown")), "s": col(look.get("skin", "skin2")),
		"c": col(look.get("cloth", "steel")), "d": col(look.get("shade", "slate")),
		"a": col(look.get("accent", "gold")), "p": col(look.get("pants", "navy")),
		"b": col(look.get("shoes", "white")), "w": C.white,
		# Fixed prop colours, used only by the overlay tables.
		"G": C.steel, "L": C.slate, "M": C.mist, "Y": C.gold, "R": C.red,
		"N": C.brown, "T": C.tan, "J": C.lime, "O": C.orange,
	}


## A 16 x 16 character frame, or 16 x 20 with a hat.
func char_tex(look: Dictionary, frame := "idle") -> Texture2D:
	if pack.has("chars"):
		var pt := _pack_char(look, frame)
		if pt:
			return pt
	var hat: String = look.get("hat", "none")
	var key := "char:%s:%s" % [str(look.hash()), frame]
	if _cache.has(key):
		return _cache[key]
	var rows: Array = []
	if look.get("mini", false):
		rows.append_array(MINI)
		rows.append_array(MINI_LEGS.get(frame, MINI_LEGS.idle))
		return tex_from(key, rows, char_pal(look))
	if hat != "none":
		rows.append_array(HATS[hat])
	var top := rows.size()
	rows.append_array(BODY)
	rows.append_array(LEGS.get(frame, LEGS.idle))
	for table in [[STYLES, "style"], [FACES, "face"], [PROPS, "prop"], [BADGES, "badge"]]:
		var ov: Dictionary = table[0].get(look.get(table[1], ""), {})
		for y in ov:
			var r: String = rows[top + y]
			var o: String = ov[y]
			for x in o.length():
				if o[x] != ".":
					r[x] = o[x]
			rows[top + y] = r
	return tex_from(key, rows, char_pal(look))


## Generated 16 x 16 tiles. kind: floor, wall, hazard, prop, desk, door, carpet.
func tile_tex(kind: String, pal: Dictionary) -> Texture2D:
	var key := "tile:%s:%s" % [kind, str(pal.hash())]
	if _cache.has(key):
		return _cache[key]
	var im := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	var a: Color = pal.get("floor", C.plum)
	var b: Color = pal.get("floor2", a.darkened(0.15))
	var w: Color = pal.get("wall", C.slate)
	var w2: Color = pal.get("wall2", w.darkened(0.35))
	var acc: Color = pal.get("accent", C.gold)
	match kind:
		"floor":
			im.fill(a)
			for i in 16:
				im.set_pixel(i, 15, b)
				im.set_pixel(15, i, b)
			im.set_pixel(4, 5, b); im.set_pixel(11, 9, b); im.set_pixel(7, 12, b)
		"wall":
			im.fill(w)
			for y in 16:
				for x in 16:
					var row := y / 4
					var off := 4 if row % 2 == 1 else 0
					if y % 4 == 3 or (x + off) % 8 == 7:
						im.set_pixel(x, y, w2)
			for x in 16:
				im.set_pixel(x, 0, w.lightened(0.25))
		"hazard":
			im.fill(a)
			var hz: Color = pal.get("hazard", C.teal)
			for y in range(2, 14):
				for x in range(2, 14):
					if (x + y) % 4 < 2:
						im.set_pixel(x, y, hz)
		"prop":
			im.fill(a)
			var pc: Color = C.brown
			for y in range(3, 15):
				for x in range(2, 14):
					im.set_pixel(x, y, pc if (x == 2 or x == 13 or y == 3 or y == 14 or x == y) else C.tan)
		"desk":
			im.fill(a)
			for y in range(4, 13):
				for x in range(0, 16):
					im.set_pixel(x, y, C.dark if (y == 4 or y == 12) else C.brown)
			for x in range(1, 15):
				im.set_pixel(x, 5, C.tan)
		"door":
			im.fill(w2)
			for y in range(2, 16):
				for x in range(3, 13):
					im.set_pixel(x, y, C.brown if (x != 3 and x != 12) else C.dark)
			im.set_pixel(10, 9, C.gold)
		"carpet":
			im.fill(pal.get("carpet", C.maroon))
			for x in 16:
				im.set_pixel(x, 0, acc)
				im.set_pixel(x, 15, acc)
		"grass":
			im.fill(C.green)
			var g2: Color = C.green.darkened(0.2)
			for p in [Vector2i(3, 4), Vector2i(10, 2), Vector2i(6, 11), Vector2i(13, 13), Vector2i(1, 9)]:
				im.set_pixel(p.x, p.y, g2); im.set_pixel(p.x, p.y + 1, g2)
				im.set_pixel(p.x + 1, p.y - 1, C.lime)
		"path":
			im.fill(C.sand)
			for p in [Vector2i(2, 3), Vector2i(9, 7), Vector2i(5, 12), Vector2i(13, 1)]:
				im.set_pixel(p.x, p.y, C.tan)
		_:
			im.fill(Color.MAGENTA)
	var t := ImageTexture.create_from_image(im)
	_cache[key] = t
	return t


## A 12 x 12 item icon from ICONS, or null when the name has none.
func icon(name: String) -> Texture2D:
	if pack.get("icons", {}).has(name):
		return pack_tex(pack.icons[name])
	if not ICONS.has(name):
		return null
	var pal := {"k": C.dark, "w": C.white, "G": C.steel, "M": C.mist, "Y": C.gold, "O": C.orange,
		"R": C.red, "D": C.maroon, "N": C.brown, "T": C.tan, "J": C.lime}
	if name == "brownie":
		pal["D"] = C.brown.darkened(0.45)
	return tex_from("icon:" + name, ICONS[name], pal)


func flame_tex() -> Texture2D:
	return tex_from("flame", FLAME, {"r": C.red, "o": C.orange, "y": C.gold, "w": C.white})


## A small square texture of one colour, used for particles and blocks.
func dot(c: Color, size := 1) -> Texture2D:
	var key := "dot:%s:%d" % [c.to_html(), size]
	if _cache.has(key):
		return _cache[key]
	var im := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	im.fill(c)
	var t := ImageTexture.create_from_image(im)
	_cache[key] = t
	return t


## A pixel-font Label. size 8 is body text, 16 is title text.
func label(text: String, pos := Vector2.ZERO, color: Color = C.white, size := 8, outline := true) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline:
		l.add_theme_color_override("font_shadow_color", C.dark)
		l.add_theme_constant_override("shadow_offset_x", 1)
		l.add_theme_constant_override("shadow_offset_y", 1)
	l.add_theme_constant_override("line_spacing", 1)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Width in pixels of text in the pixel font at a size.
func text_w(text: String, size := 8) -> int:
	return text.length() * 6 * (size / 8)


## Draws a framed panel with a 1 px outline onto a CanvasItem.
func panel(ci: CanvasItem, r: Rect2, fill: Color = C.night, edge: Color = C.mist) -> void:
	ci.draw_rect(r, C.dark)
	ci.draw_rect(r.grow(-1), edge)
	ci.draw_rect(r.grow(-2), fill)


## Draws text with the pixel font onto a CanvasItem. pos is the top-left.
## On a pad, key names become pad buttons unless raw is set.
func text(ci: CanvasItem, s: String, pos: Vector2, color: Color = C.white, size := 8, shadow := true, raw := false) -> void:
	if not raw:
		s = Game.hint(s)
	var base := pos + Vector2(0, 8 * (size / 8))
	if shadow:
		ci.draw_string(font, base + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, C.dark)
	ci.draw_string(font, base, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func text_c(ci: CanvasItem, s: String, cx: float, y: float, color: Color = C.white, size := 8, shadow := true, raw := false) -> void:
	if not raw:
		s = Game.hint(s)
	text(ci, s, Vector2(roundi(cx - text_w(s, size) / 2.0), y), color, size, shadow, true)


## A pixel bar: outline, background and a fill of n whole pixels.
func bar(ci: CanvasItem, r: Rect2, frac: float, fill: Color, back: Color = C.dark) -> void:
	ci.draw_rect(r, C.dark)
	ci.draw_rect(r.grow(-1), back)
	var inner := r.grow(-1)
	var w := floorf(inner.size.x * clampf(frac, 0.0, 1.0))
	ci.draw_rect(Rect2(inner.position, Vector2(w, inner.size.y)), fill)


func _exit_tree() -> void:
	_cache.clear()
