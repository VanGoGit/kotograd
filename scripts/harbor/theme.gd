extends RefCounted
## Краски и контуры для окон, карточек и элементов управления на острове.
const Hud = preload("res://scripts/harbor/hud.gd")
const FONT = preload("res://assets/fonts/Nunito-Bold.ttf")
const FORMS = preload("res://assets/forms.svg")
const MILK := Color("fffdf5")
const INSET := Color("e6f4ea")
const EDGE := Color("72928b")
const PUNCH := Color("ff9c79")
const MUTED := Color("526f71")


static func glyph(x: int, y := 0, width := 24) -> AtlasTexture:
	var icon := AtlasTexture.new()
	icon.atlas = FORMS
	icon.region = Rect2(x,y,width,24)
	return icon


static func badge(id: String, extent: float) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = symbol(id)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.custom_minimum_size = Vector2.ONE*extent
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return picture


static func symbol(id: String) -> AtlasTexture:
	match id:
		"settings": return glyph(0,48)
		"hide": return glyph(24,48)
		"help": return glyph(48,48)
		_: return Hud.icon(id)


static func frame(fill: Color, edge: Color, line: int, radius: int, pad: float, lift := 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(line)
	box.set_corner_radius_all(radius)
	box.anti_aliasing_size = 1.4
	box.content_margin_left = pad
	box.content_margin_right = pad
	box.content_margin_top = floorf(pad*0.8)
	box.content_margin_bottom = ceilf(pad*0.8)
	if lift:
		box.border_width_bottom += 1
		box.shadow_offset = Vector2(0,lift)
		box.shadow_size = 3 if lift >= 4 else 1
		box.shadow_color = Color(Hud.SEA,0.28)
	return box


static func button(fill: Color, pressed := false, strong := false) -> StyleBoxFlat:
	var paint := frame(fill,Hud.SEA if strong else EDGE,2 if strong else 1,11,8,0 if pressed else 2)
	if pressed:
		paint.content_margin_top += 1
		paint.content_margin_bottom -= 1
	return paint


static func tint(b: Button, fill: Color, over: Color, strong := true) -> Button:
	b.add_theme_stylebox_override("normal",button(fill,false,strong))
	b.add_theme_stylebox_override("hover",button(over,false,true))
	b.add_theme_stylebox_override("pressed",button(fill.lerp(Hud.SUN,0.5),true,true))
	return b


static func apply(theme: Theme) -> Theme:
	# Один локальный шрифт на всех платформах. Для отдельных символов
	# (например, бесконечности) оставляем встроенный шрифт Godot.
	var local := FontVariation.new()
	local.base_font = FONT
	local.fallbacks = [ThemeDB.fallback_font]
	theme.default_font = local
	for ctrl in ["Button","Label","CheckButton","CheckBox","LineEdit","OptionButton","PopupMenu","TooltipLabel"]:
		for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
			theme.set_color(state,ctrl,Hud.SEA)
		theme.set_color("font_disabled_color",ctrl,MUTED)
	theme.set_constant("separation","VBoxContainer",7)
	theme.set_constant("separation","HBoxContainer",6)
	theme.set_stylebox("panel","PanelContainer",frame(Hud.FOAM,Hud.SEA,2,16,12,4))
	theme.set_stylebox("panel","TooltipPanel",frame(Hud.FOAM,Hud.SEA,2,12,10,2))
	for ctrl in ["Button","OptionButton"]:
		theme.set_stylebox("normal",ctrl,button(MILK))
		theme.set_stylebox("hover",ctrl,button(Hud.MINT,false,true))
		theme.set_stylebox("pressed",ctrl,button(Hud.SUN,true,true))
		theme.set_stylebox("hover_pressed",ctrl,button(Hud.SUN,true,true))
		theme.set_stylebox("disabled",ctrl,button(Color("e5e5d4"),true))
		theme.set_stylebox("focus",ctrl,StyleBoxEmpty.new())
	theme.set_icon("arrow","OptionButton",glyph(24))
	theme.set_stylebox("panel","PopupMenu",frame(Hud.FOAM,Hud.SEA,2,12,8))
	theme.set_stylebox("hover","PopupMenu",frame(Hud.MINT,Hud.TEAL,1,7,5))
	theme.set_constant("v_separation","PopupMenu",8)
	theme.set_stylebox("normal","LineEdit",frame(MILK,EDGE,1,11,10))
	theme.set_stylebox("focus","LineEdit",frame(Color.WHITE,Hud.TEAL,2,11,10))
	theme.set_color("font_placeholder_color","LineEdit",MUTED)
	theme.set_color("caret_color","LineEdit",Hud.TEAL)
	theme.set_color("selection_color","LineEdit",Hud.MINT)
	theme.set_color("font_selected_color","LineEdit",Hud.SEA)
	theme.set_icon("clear","LineEdit",glyph(120,24))
	theme.set_icon("checked","CheckButton",glyph(48,24,48))
	theme.set_icon("unchecked","CheckButton",glyph(0,24,48))
	theme.set_icon("checked","CheckBox",glyph(72))
	theme.set_icon("unchecked","CheckBox",glyph(48))
	for ctrl in ["CheckButton","CheckBox"]:
		for state in ["normal","hover","pressed","hover_pressed","focus"]:
			theme.set_stylebox(state,ctrl,StyleBoxEmpty.new())
		theme.set_constant("h_separation",ctrl,6)
	var track := frame(INSET,EDGE,1,5,4)
	var full := frame(Hud.TEAL,Hud.SEA,1,5,4)
	theme.set_stylebox("slider","HSlider",track)
	theme.set_stylebox("grabber_area","HSlider",full)
	theme.set_stylebox("grabber_area_highlight","HSlider",full)
	theme.set_icon("grabber","HSlider",glyph(96))
	theme.set_icon("grabber_highlight","HSlider",glyph(120))
	for ctrl in ["VScrollBar","HScrollBar"]:
		theme.set_stylebox("scroll",ctrl,track)
		theme.set_stylebox("scroll_focus",ctrl,track)
		theme.set_stylebox("grabber",ctrl,full)
		theme.set_stylebox("grabber_highlight",ctrl,frame(Hud.SEA,Hud.SEA,1,5,4))
		theme.set_stylebox("grabber_pressed",ctrl,frame(Hud.SUN,Hud.SEA,1,5,4))
	return theme
