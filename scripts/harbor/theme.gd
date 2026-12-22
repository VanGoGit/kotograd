extends RefCounted
## Краски и контуры для окон, карточек и элементов управления на острове.
const Hud = preload("res://scripts/harbor/hud.gd")
const Lettering = preload("res://scripts/harbor/lettering.gd")
const Sunset = preload("res://scripts/harbor/sunset.gd")
const FORMS = preload("res://assets/forms.svg")
const MILK := Color("fffbff")
const INSET := Color("f5deef")
const EDGE := Color("af81a4")
const PUNCH := Color("ff81af")
const MUTED := Color("71516e")


class Masthead extends HBoxContainer:
	var caption: Label

	func _draw() -> void:
		var frame := Rect2(Vector2.ZERO,size)
		Sunset.ribbon(self,frame,Hud.PLUM,Hud.NIGHT,4)
		# В узком окне оставляем место для длинного заголовка.
		var face := caption.get_theme_font("font")
		var height := caption.get_theme_font_size("font_size")
		var width := face.get_string_size(caption.tr(caption.text),HORIZONTAL_ALIGNMENT_LEFT,-1,height).x
		if caption.size.x > width + 76 and caption.get_line_count() == 1:
			var p := Vector2(size.x-86,size.y/2)
			Sunset.sun(self,p,17,Hud.PLUM)
			Sunset.sparkle(self,p+Vector2(-28,-7),6,Hud.ROSE)
			Sunset.sparkle(self,p+Vector2(23,9),4,Hud.FOAM)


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
	box.corner_radius_top_right = mini(4,radius)
	box.corner_radius_bottom_left = mini(4,radius)
	box.anti_aliasing_size = 1.4
	box.content_margin_left = pad
	box.content_margin_right = pad
	box.content_margin_top = floorf(pad*0.8)
	box.content_margin_bottom = ceilf(pad*0.8)
	if lift:
		box.border_width_bottom += 1
		box.shadow_offset = Vector2(0,lift)
		box.shadow_size = 3 if lift >= 4 else 1
		box.shadow_color = Color(Hud.AUBERGINE,0.28)
	return box


static func button(fill: Color, pressed := false, strong := false) -> StyleBoxFlat:
	var paint := frame(fill,Hud.AUBERGINE if strong else EDGE,2 if strong else 1,10,8,0 if pressed else 1)
	if pressed:
		paint.content_margin_top += 1
		paint.content_margin_bottom -= 1
	return paint


static func tint(b: Button, fill: Color, over: Color, strong := true) -> Button:
	b.add_theme_stylebox_override("normal",button(fill,false,strong))
	b.add_theme_stylebox_override("hover",button(over,false,true))
	b.add_theme_stylebox_override("pressed",button(fill.lerp(Hud.ROSE,0.5),true,true))
	return b


static func apply(theme: Theme) -> Theme:
	theme.default_font = Lettering.body()
	theme.set_font("font","Headline",Lettering.sign())
	for ctrl in ["Button","Label","CheckButton","CheckBox","LineEdit","OptionButton","PopupMenu","TooltipLabel"]:
		for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
			theme.set_color(state,ctrl,Hud.AUBERGINE)
		theme.set_color("font_disabled_color",ctrl,MUTED)
	theme.set_constant("separation","VBoxContainer",7)
	theme.set_constant("separation","HBoxContainer",6)
	theme.set_stylebox("panel","PanelContainer",frame(Hud.FOAM,Hud.AUBERGINE,2,16,12,4))
	theme.set_stylebox("panel","TooltipPanel",frame(Hud.FOAM,Hud.AUBERGINE,2,12,10,2))
	for ctrl in ["Button","OptionButton"]:
		theme.set_stylebox("normal",ctrl,button(MILK))
		theme.set_stylebox("hover",ctrl,button(Hud.LILAC,false,true))
		theme.set_stylebox("pressed",ctrl,button(Hud.ROSE,true,true))
		theme.set_stylebox("hover_pressed",ctrl,button(Hud.ROSE,true,true))
		theme.set_stylebox("disabled",ctrl,button(Color("eedfee"),true))
		theme.set_stylebox("focus",ctrl,StyleBoxEmpty.new())
	theme.set_icon("arrow","OptionButton",glyph(24))
	theme.set_stylebox("panel","PopupMenu",frame(Hud.FOAM,Hud.AUBERGINE,2,12,8))
	theme.set_stylebox("hover","PopupMenu",frame(Hud.LILAC,Hud.BERRY,1,7,5))
	theme.set_constant("v_separation","PopupMenu",8)
	theme.set_stylebox("normal","LineEdit",frame(MILK,EDGE,1,11,10))
	theme.set_stylebox("focus","LineEdit",frame(Color.WHITE,Hud.BERRY,2,11,10))
	theme.set_color("font_placeholder_color","LineEdit",MUTED)
	theme.set_color("caret_color","LineEdit",Hud.BERRY)
	theme.set_color("selection_color","LineEdit",Hud.LILAC)
	theme.set_color("font_selected_color","LineEdit",Hud.AUBERGINE)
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
	var full := frame(Hud.BERRY,Hud.AUBERGINE,1,5,4)
	theme.set_stylebox("slider","HSlider",track)
	theme.set_stylebox("grabber_area","HSlider",full)
	theme.set_stylebox("grabber_area_highlight","HSlider",full)
	theme.set_icon("grabber","HSlider",glyph(96))
	theme.set_icon("grabber_highlight","HSlider",glyph(120))
	for ctrl in ["VScrollBar","HScrollBar"]:
		theme.set_stylebox("scroll",ctrl,track)
		theme.set_stylebox("scroll_focus",ctrl,track)
		theme.set_stylebox("grabber",ctrl,full)
		theme.set_stylebox("grabber_highlight",ctrl,frame(Hud.AUBERGINE,Hud.AUBERGINE,1,5,4))
		theme.set_stylebox("grabber_pressed",ctrl,frame(Hud.ROSE,Hud.AUBERGINE,1,5,4))
	return theme
