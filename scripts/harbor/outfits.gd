extends RefCounted
## Палитры, фасоны и аксессуары жителей.
const D = preload("res://scripts/defs.gd")

## Профессии: s — пиджак/куртка, t — галстук/вставка, w — рубашка, l — брюки.
const OUTFITS := {
	"fisher": {"s": "ffd23f", "t": "e6b800", "w": "ffd23f", "l": "4a6a8a", "hat": "sou", "hc": "ffd23f"},
	"seller": {"s": "ff8fab", "t": "ff8fab", "w": "ffffff", "l": "5b7bb0"},
	"baker": {"s": "ffffff", "t": "f2e2c8", "w": "ffffff", "l": "8a6a4a", "hat": "chef", "hc": "ffffff"},
	"barista": {"s": "6a4a3a", "t": "fff4e0", "w": "fff4e0", "l": "3b3b4a", "hat": "beret", "hc": "e07a8a"},
	"clerk": {"s": "7d8898", "t": "5b8de4", "w": "ffffff", "l": "5d6573"},
	"official": {"s": "2f3a5a", "t": "d9483b", "w": "ffffff", "l": "2f3a5a"},
	"worker": {"s": "4a7fc4", "t": "4a7fc4", "w": "e8e8e8", "l": "3e6aa8", "hat": "cap", "hc": "4a7fc4"},
	"builder": {"s": "ff9f43", "t": "fff066", "w": "ff9f43", "l": "5b6b8a", "hat": "hard", "hc": "ffd23f"},
	"teacher": {"s": "7aa86a", "t": "f2c14e", "w": "ffffff", "l": "6b5a4a", "glasses": true},
	"doctor": {"s": "f4f7fb", "t": "9fd3e6", "w": "9fd3e6", "l": "9fd3e6", "steth": true},
	"police": {"s": "3d5a98", "t": "26365e", "w": "b8d0f0", "l": "2c3e66", "hat": "cap", "hc": "2c3e66", "badge": true},
	"fire": {"s": "d9483b", "t": "ffe066", "w": "d9483b", "l": "3b3b4a", "hat": "hard", "hc": "e0483a", "badge": true},
	"mail": {"s": "5b8de4", "t": "ffd75e", "w": "5b8de4", "l": "3d5a98", "hat": "cap", "hc": "ffd75e"},
	"librarian": {"s": "9b7ad1", "t": "ffffff", "w": "ffffff", "l": "5a4a6a", "glasses": true},
	"developer": {"s": "4a4e69", "t": "4a4e69", "w": "6c7090", "l": "3e5a8a", "glasses": true, "phones": true},
	"blogger": {"s": "ff6fae", "t": "ffffff", "w": "ffffff", "l": "3b3b4a", "shades": true, "hat": "beanie", "hc": "c8a8ff"},
	"actor": {"s": "2b2b3a", "t": "ffffff", "w": "ffffff", "l": "2b2b3a", "shades": true},
	"surfer": {"s": "2e3440", "t": "5fd3c8", "w": "2e3440", "l": "2e3440"},
	"trainer": {"s": "5fd38f", "t": "5fd38f", "w": "5fd38f", "l": "3b3b4a", "hat": "band", "hc": "e45b6b"},
	"icecream": {"s": "ffffff", "t": "ff9fc0", "w": "ff9fc0", "l": "8fb3f2", "hat": "cap", "hc": "ff9fc0"},
	"usher": {"s": "b02e3a", "t": "ffd75e", "w": "ffffff", "l": "2b2b3a", "hat": "cap", "hc": "b02e3a"},
	"sushi": {"s": "ffffff", "t": "2b2b3a", "w": "ffffff", "l": "2b2b3a", "hat": "band", "hc": "e45b6b"},
	"pizza": {"s": "ffffff", "t": "5fae73", "w": "e45b6b", "l": "3b3b4a", "hat": "chef", "hc": "ffffff"},
	"groomer": {"s": "ff9fc0", "t": "ffffff", "w": "ffffff", "l": "8fb3f2", "hat": "beanie", "hc": "ffffff"},
	"farmer": {"s": "5b8de4", "t": "5b8de4", "w": "e45b6b", "l": "4a6fb8", "hat": "straw", "hc": "e8c870"},
	"trader": {"s": "2f3a5a", "t": "ffd23f", "w": "cfe0ff", "l": "2f3a5a", "glasses": true},
	"lifeguard": {"s": "e0483a", "t": "ffffff", "w": "e0483a", "l": "e0483a", "shades": true, "hat": "cap", "hc": "ffd75e"},
}
const CASUAL_SHIRTS := ["ff8fab", "7fc4e8", "ffd75e", "9ed8c8", "c8a8ff", "ffb07a"]


static func outfit(key: String) -> Dictionary:
	# «wear:фасон:цвет» — одежда из гардероба котика
	if key.begins_with("wear:") and not "+" in key:
		return _wear(key.get_slice(":", 1), key.get_slice(":", 2))
	# «наряд+аксессуар:цвет» — из гардероба котика
	if "+" in key:
		var o: Dictionary = outfit(key.get_slice("+", 0)).duplicate()
		var acc_key := key.get_slice("+", 1)
		var a: Dictionary = D.ACCESSORIES.get(acc_key.get_slice(":", 0), {})
		var col := acc_key.get_slice(":", 1)
		if a.has("hat") and not o.has("hat"):
			o["hat"] = a.hat
			o["hc"] = col
		for f in ["glasses", "shades"]:
			if a.get(f, false):
				o[f] = true
		if a.get("satchel", false):
			o.satchel = col
		if a.get("pack", false):
			o.pack = col
		if a.get("scarf", false):
			o["scarf"] = col
		return o
	if OUTFITS.has(key):
		return OUTFITS[key]
	if D.JOB_OUTFITS.has(key):
		return D.JOB_OUTFITS[key]
	var i := int(key.trim_prefix("casual")) % CASUAL_SHIRTS.size()
	var s: String = CASUAL_SHIRTS[i]
	return {"s": s, "t": s, "w": s, "l": "5b7bb0"}


## Фасон одежды: s — верх, t — середина (молния, галстук), w — воротник, l — низ.
static func _wear(style: String, col: String) -> Dictionary:
	var dark := Color(col).darkened(0.25).to_html(false)
	match style:
		"sundress":
			return {"s": col, "t": col, "w": "fff0d2", "l": col, "dress": true, "cut": style}
		"aloha", "guayabera", "surfshirt", "apron", "stripes", "vest", "poncho", "pajamas":
			return {"s": col, "t": dark, "w": "fff1d2", "l": dark, "cut": style}
		"hoodie":
			return {"s": col, "t": dark, "w": col, "l": "6a6478"}
		"overalls":
			return {"s": "5b7bb0", "t": "5b7bb0", "w": col, "l": "4a6fb8"}
		"suit":
			return {"s": col, "t": "3b2a3a", "w": "ffffff", "l": dark}
		"dress":
			return {"s": col, "t": col, "w": "ffffff", "l": col, "dress": true}
		"dots":
			return {"s": col, "t": col, "w": "ffffff", "l": col, "dress": true, "dots": true}
		"skirt":
			return {"s": "ffffff", "t": "ffffff", "w": "ffffff", "l": col, "dress": true}
	return {"s": col, "t": col, "w": col, "l": "5b7bb0"}
