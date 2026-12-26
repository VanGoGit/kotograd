extends RefCounted
## Модели снимаются один раз утилитой art/bake_icons.gd.
## В игровом каталоге нужны только прямоугольники на общей текстуре.
const Layout = preload("res://scripts/harbor/baked_icons.gd")
const SHEET = preload("res://assets/harbor_icons.webp")
const QUICK = preload("res://assets/quick_tools.svg")
const EFFECTS = preload("res://assets/harbor_effects.svg")
const FURNITURE := ["rug","sofa","shelves","plant","globe"]
const ACTIONS := {
	"sit":"chair", "sleep":"bed", "globe":"globe", "work":"computer", "city":"report",
	"radio":"speaker", "outfits":"garment", "light":"nightstand", "stretch":"mat", "dance":"disco",
}
const SYMBOLS := [
	"heart", "z", "sparkle", "coin", "claws",
	"tutorial", "note", "flash", "spark", "dust",
	"petal", "drop", "smoke", "firefly", "confetti",
	"rocket", "star", "bubble", "halo", "track",
]
static var items := {}
static var marks := {}


func has_pair(key: String) -> bool:
	return not preload("res://scripts/sprites.gd").pair_look(key).is_empty()


static func tool(key: String) -> AtlasTexture:
	if items.has(key):
		return items[key]
	var texture := AtlasTexture.new()
	if key == "bulldoze":
		var side := QUICK.get_height()
		texture.atlas = QUICK
		texture.region = Rect2(6*side,0,side,side)
	else:
		var i := Layout.KEYS.find(key)
		if i == -1:
			return null
		texture.atlas = SHEET
		var cell := Vector2i(i%Layout.COLUMNS,i/Layout.COLUMNS)
		texture.region = Rect2(cell*Layout.SIDE,Vector2i.ONE*Layout.SIDE)
	texture.filter_clip = true
	items[key] = texture
	return texture


static func activity(spot: Dictionary) -> AtlasTexture:
	if spot.has("model"):
		return tool("room_"+spot.model)
	if ACTIONS.has(spot.action):
		return tool("room_"+ACTIONS[spot.action])
	return tool("prop_"+spot.action)


static func effects() -> Dictionary:
	if marks.is_empty():
		# Отдельные mip-уровни исключают просачивание соседей в мелкие
		# частицы и позволяют использовать ореол на материале тени.
		var sheet := EFFECTS.get_image()
		var side := sheet.get_width()/5
		for i in SYMBOLS.size():
			var rect := Rect2i(Vector2i(i%5,i/5)*side,Vector2i.ONE*side)
			var image := sheet.get_region(rect)
			image.generate_mipmaps()
			marks[SYMBOLS[i]] = ImageTexture.create_from_image(image)
		marks.nap = marks.z
	return marks
