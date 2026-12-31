extends RefCounted
## Модели снимаются один раз утилитой art/bake_icons.gd.
## В игровом каталоге нужны только прямоугольники на общей текстуре.
const Layout = preload("res://scripts/harbor/baked_icons.gd")
const Decor = preload("res://scripts/harbor/winter_decor.gd")
const SHEET = preload("res://assets/harbor_icons.webp")
const Interface = preload("res://scripts/harbor/baked_ui.gd")
const UI_SHEET = preload("res://assets/harbor_ui.png")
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
static var badges := {}
static var plates := {}


static func badge(key: String) -> AtlasTexture:
	if not badges.has(key):
		var index := Interface.KEYS.find(key)
		assert(index >= 0,"Unknown interface icon: "+key)
		var cell := Vector2i(index%Interface.COLUMNS,index/Interface.COLUMNS)
		var texture := AtlasTexture.new()
		texture.atlas = UI_SHEET
		texture.region = Rect2(cell*Interface.SIDE,Vector2i.ONE*Interface.SIDE)
		texture.filter_clip = true
		badges[key] = texture
	return badges[key]


static func frame(key: String, pad := 0.0) -> StyleBoxTexture:
	var skin := StyleBoxTexture.new()
	skin.texture = UI_SHEET
	# Центральные 100 × 56 пикселей ячейки. Углы отлиты в Blender в масштабе 1:1.
	skin.region_rect = badge(key).region.grow_individual(-14,-36,-14,-36)
	skin.set_texture_margin_all(12)
	skin.content_margin_left = pad
	skin.content_margin_right = pad
	skin.content_margin_top = floorf(pad*0.8)
	skin.content_margin_bottom = ceilf(pad*0.8)
	return skin


static func plate(key: String) -> StyleBoxTexture:
	if not plates.has(key):
		plates[key] = frame(key)
	return plates[key]


static func tool(key: String, winter := false) -> AtlasTexture:
	if winter:
		key = Decor.PLANTERS.get(key,key)
	if key == "bulldoze":
		return badge(key)
	if items.has(key):
		return items[key]
	var i := Layout.KEYS.find(key)
	if i == -1:
		return null
	var texture := AtlasTexture.new()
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
