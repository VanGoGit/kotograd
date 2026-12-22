extends RefCounted
## Локальные гарнитуры. Встроенный шрифт подхватывает редкие знаки, например ∞.
const TEXT = preload("res://assets/fonts/onest/Onest.ttf")
const DISPLAY = preload("res://assets/fonts/russoone/RussoOne-Regular.ttf")


static func body() -> FontVariation:
	var face := FontVariation.new()
	face.base_font = TEXT
	face.variation_opentype = {0x77676874: 625.0} # wght
	face.fallbacks = [ThemeDB.fallback_font]
	return face


static func sign() -> FontVariation:
	var face := FontVariation.new()
	face.base_font = DISPLAY
	face.variation_transform = Transform2D(Vector2(1,0.18),Vector2.DOWN,Vector2.ZERO)
	face.fallbacks = [TEXT,ThemeDB.fallback_font]
	return face
