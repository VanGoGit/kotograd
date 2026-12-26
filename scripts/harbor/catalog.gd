extends RefCounted
## Каталог в одном листе. Поиск работает по всему городу, а при возврате
## в раздел остаются выбранная постройка и прокрутка списка.
const D = preload("res://scripts/defs.gd")
const Models = preload("res://scripts/harbor/terrain_models.gd")
const Coast = preload("res://scripts/harbor/theme.gd")
const Hud = preload("res://scripts/harbor/hud.gd")
const Icons = preload("res://scripts/harbor/icons.gd")
const Sunset = preload("res://scripts/harbor/sunset.gd")
const AUBERGINE := Hud.AUBERGINE
const BERRY := Hud.BERRY
const FOAM := Hud.FOAM
const ROSE := Hud.ROSE
const RED := Color("b01e58")
const MUTED := Coast.MUTED
const PAPER := Coast.MILK
const LILAC := Hud.LILAC
var ui
var page: VBoxContainer
var query: LineEdit
var tabs: Array[Button] = []
var filter: OptionButton
var results: GridContainer
var scroller: ScrollContainer
var details: VBoxContainer
var headline: Label
var count: Label
var locked: CheckBox
var buttons := {}
var saved := {}
var selected := ""
var narrow := false
var wide := false
var row_height := 0.0
var result_height := 0.0
var generation := 0


class Backdrop extends Control:
	func _draw() -> void:
		var bounds := Rect2(Vector2.ZERO,size)
		var sky := Color("ff92a7")
		var horizon := size.y*0.66
		Sunset.ribbon(self,Rect2(0,0,size.x,horizon+1),Color("b076cd"),Color("ffb28d"),0,2)
		Sunset.sun(self,size*Vector2(0.76,0.37),size.y*0.23,sky)
		Sunset.sparkle(self,size*Vector2(0.17,0.31),7,FOAM)
		Sunset.sparkle(self,size*Vector2(0.23,0.23),4,FOAM)
		Sunset.sparkle(self,size*Vector2(0.9,0.21),5,FOAM)
		Sunset.ribbon(self,Rect2(0,horizon,size.x,size.y-horizon),Color("ca69a4"),Color("5d5398"),0,2)
		for j in 6:
			var start := size*Vector2(0.65+0.07*(j%2),0.69+0.043*j)
			draw_line(start,start+Vector2(size.x*(0.2-0.02*j),0),Color("ffc1ba"),2,true)
		var outline := Coast.frame(Color.TRANSPARENT,AUBERGINE,2,4,0)
		draw_style_box(outline,bounds)


## Отдельный маленький мир без часов и скриптов симуляции. Новый кадр
## нужен только при повороте, смене экспоната или изменении размеров.
class Exhibit extends SubViewportContainer:
	var view := SubViewport.new()
	var camera := Camera3D.new()
	var pivot := Node3D.new()
	var angle := -0.46
	var dragging := false
	var box := AABB()

	func setup(building: Node3D) -> void:
		stretch = true
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_filter = Control.MOUSE_FILTER_STOP
		view.own_world_3d = true
		view.transparent_bg = true
		view.disable_3d = false
		view.gui_disable_input = true
		view.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
		add_child(view)
		view.add_child(camera)
		view.add_child(pivot)
		pivot.add_child(building)
		box = Models.extent(building)
		building.position = -box.get_center()
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.current = true
		var environment := Environment.new()
		environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		environment.ambient_light_color = Color("fbf6f0")
		environment.ambient_light_energy = 0.68
		camera.environment = environment
		var key := DirectionalLight3D.new()
		view.add_child(key)
		key.rotation_degrees = Vector3(-48, -32, 0)
		key.light_energy = 0.72
		key.light_color = Color("ffefd1")
		resized.connect(reframe)
		reframe.call_deferred()

	func reframe() -> void:
		if not is_inside_tree() or size.y <= 1:
			return
		var span := Vector2(box.size.x,box.size.z).length()
		var height := box.size.y*0.88 + span*0.5
		camera.size = 1.09 * maxf(height, span*size.y/size.x)
		camera.position = Vector3(0, 12, 21)
		camera.look_at(Vector3.ZERO)
		rotate_to(angle)
		queue_redraw()

	func rotate_to(value: float) -> void:
		angle = value
		pivot.rotation.y = angle
		view.render_target_update_mode = SubViewport.UPDATE_ONCE

	func turn(side: int) -> void:
		rotate_to(angle + side * PI * 0.5)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			dragging = event.pressed
			accept_event()
		elif event is InputEventMouseMotion and dragging:
			rotate_to(angle + event.relative.x * 0.018)
			accept_event()
		elif event is InputEventScreenDrag:
			rotate_to(angle + event.relative.x * 0.018)
			accept_event()


func setup(host) -> void:
	ui = host


func _label(text: String, size: int, color := AUBERGINE, wrap := false) -> Label:
	var item: Label = ui._label(text, size, wrap)
	item.custom_minimum_size = Vector2.ZERO
	item.add_theme_color_override("font_color", color)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return item


func _paint(b: Button, color: Color) -> void:
	var chosen := color in [ROSE,LILAC]
	var ink := AUBERGINE if chosen else Color("d2b2cb")
	var skin := Coast.frame(color,ink,2 if chosen else 1,11,6)
	if color == FOAM:
		skin = Coast.frame(FOAM,AUBERGINE,0,11,6)
	b.add_theme_stylebox_override("normal",skin)
	b.add_theme_stylebox_override("hover",Coast.frame(color.lerp(ROSE,0.36),BERRY,2,11,6))
	b.add_theme_stylebox_override("pressed",Coast.frame(ROSE,AUBERGINE,2,11,6))


func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


func _scroll(height: float) -> ScrollContainer:
	var panel := ScrollContainer.new()
	panel.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size.y = height
	panel.follow_focus = true
	return panel


func _icon(kind: String, width: float) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = Icons.tool(kind)
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.custom_minimum_size = Vector2.ONE * width
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


func open(k: int) -> void:
	ui.tab = posmod(k, D.TABS.size())
	wide = ui.root.size.x >= 870
	narrow = ui.root.size.x < 625
	var width := minf(970, ui.root.size.x - 26)
	result_height = clampf(ui.root.size.y - 227, 306, 522)
	if narrow:
		result_height = clampf((ui.root.size.y-244)*0.39, 133, 232)
	row_height = 66 if narrow else 74
	tabs.clear()
	buttons.clear()
	selected = ""
	filter = null
	locked = null
	page = ui.sheet(ui.l("Строительство","Construction"),width,"build")
	page.add_theme_constant_override("separation", 9)
	var controls := HBoxContainer.new()
	page.add_child(controls)
	query = LineEdit.new()
	query.placeholder_text = ui.l("Поиск","Search") if ui.root.size.x < 750 else ui.l("Поиск по всем разделам","Search all categories")
	query.clear_button_enabled = true
	query.right_icon = Coast.glyph(96,24)
	query.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	query.custom_minimum_size = Vector2(106, 36)
	query.expand_to_text_length = false
	query.add_theme_font_size_override("font_size", 13 if narrow else 15)
	query.text_changed.connect(_search)
	query.text_submitted.connect(_submit)
	controls.add_child(query)
	var remove: Button = ui._btn("" if narrow else ui.l("Снести","Remove"), ui.choose.bind("bulldoze"), ui._tooltip("bulldoze"))
	remove.icon = Icons.tool("bulldoze")
	remove.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	remove.expand_icon = true
	remove.add_theme_constant_override("icon_max_width", 22)
	remove.add_theme_font_size_override("font_size", 13)
	remove.custom_minimum_size.x = 36 if narrow else 86
	_paint(remove,Color("ffc1d6"))
	controls.add_child(remove)
	var undo: Button = ui._btn("" if narrow else ui.l("Отменить","Undo"), _undo, ui.l("Отменить последнее действие","Undo the last construction action"))
	undo.icon = Hud.icon("undo")
	undo.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if narrow else HORIZONTAL_ALIGNMENT_LEFT
	undo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	undo.expand_icon = true
	undo.add_theme_constant_override("icon_max_width",22)
	undo.custom_minimum_size.x = 35
	undo.disabled = ui.stage.planner.history.is_empty()
	undo.add_theme_font_size_override("font_size", 18 if narrow else 13)
	_paint(undo, PAPER)
	controls.add_child(undo)
	if not ui.world.unlimited:
		locked = CheckBox.new()
		locked.text = ui.l("Закрытые","Locked") if narrow else ui.l("Показать закрытые","Show locked")
		locked.tooltip_text = ui.l("Показать постройки, для которых нужно больше жителей", "Include buildings that require more residents")
		locked.add_theme_font_size_override("font_size", 13)
		for state in ["font_color","font_pressed_color","font_hover_color","font_hover_pressed_color"]:
			locked.add_theme_color_override(state, BERRY)
		locked.button_pressed = ui.show_locked
		locked.toggled.connect(_toggle)
		controls.add_child(locked)
	var body: BoxContainer = VBoxContainer.new() if narrow else HBoxContainer.new()
	page.add_child(body)
	body.add_theme_constant_override("separation", 12)
	if wide:
		_navigation(body)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(column)
	var title := HBoxContainer.new()
	column.add_child(title)
	if wide:
		headline = _label("",17,BERRY)
		headline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.add_child(headline)
	else:
		filter = OptionButton.new()
		filter.fit_to_longest_item = false
		filter.custom_minimum_size = Vector2(128, 34)
		filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		filter.add_theme_font_size_override("font_size", 14)
		for tab in D.TABS:
			filter.add_item(tr(tab.name))
		filter.item_selected.connect(_section)
		title.add_child(filter)
	count = _label("", 13, MUTED)
	title.add_child(count)
	scroller = _scroll(result_height)
	column.add_child(scroller)
	results = GridContainer.new()
	results.columns = 2 if narrow or ui.root.size.x >= 765 else 1
	results.add_theme_constant_override("h_separation", 7)
	results.add_theme_constant_override("v_separation", 7)
	results.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroller.add_child(results)
	details = VBoxContainer.new()
	details.custom_minimum_size.x = 0 if narrow else (270 if wide else 236)
	details.add_theme_constant_override("separation", 6)
	body.add_child(details)
	_section(ui.tab)


func _undo() -> void:
	ui.close_modals()
	ui.stage.planner.undo()


func _navigation(body: BoxContainer) -> void:
	var nav := ScrollContainer.new()
	nav.custom_minimum_size = Vector2(186, result_height + 25)
	nav.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(column)
	body.add_child(nav)
	for i in D.TABS.size():
		var tab: Dictionary = D.TABS[i]
		var title: String = ui.l("Символы города","Landmarks") if tab.icon == "observatory" else tr(tab.name)
		var b: Button = ui._btn(title, _section.bind(i))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 34)
		b.add_theme_font_size_override("font_size", 14)
		b.icon = Icons.tool(tab.icon)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 22)
		b.clip_text = true
		b.tooltip_text = tr(tab.name)
		tabs.append(b)
		column.add_child(b)
	nav.ensure_control_visible.call_deferred(tabs[ui.tab])


func _section(k: int) -> void:
	if not selected.is_empty() and query.text.strip_edges().is_empty():
		saved[ui.tab] = [selected, scroller.scroll_vertical]
	ui.tab = k
	query.clear()
	if filter:
		filter.select(k)
	_render()
	if saved.has(k):
		_restore_scroll(generation, saved[k][1])


func _restore_scroll(token: int, y: int) -> void:
	# Wait until the parent container has incorporated the new row count.
	# Earlier assignments are clamped to the previous tab's scroll limit.
	await scroller.get_tree().process_frame
	if is_instance_valid(scroller) and scroller.is_inside_tree() and token == generation:
		scroller.scroll_vertical = y


func _toggle(on: bool) -> void:
	ui._on_show_locked(on)
	_render()


func _search(_value: String) -> void:
	_render()


func _submit(_value: String) -> void:
	if not selected.is_empty() and not _unavailable(selected):
		ui.choose(selected)


func _unavailable(kind: String) -> bool:
	var d: Dictionary = D.DEFS[kind]
	return (not ui.world.unlimited and ui.world.max_cats < d.get("unlock",0)) or (d.get("wonder",false) and ui.world.wonder_built(kind))


func _cost(kind: String) -> String:
	var d: Dictionary = D.DEFS[kind]
	if d.get("wonder",false) and ui.world.wonder_built(kind):
		return ui.l("Построено","Built")
	if not ui.world.unlimited and ui.world.max_cats < d.get("unlock",0):
		return ui.l("От %d котов","%d cats") % d.unlock
	if ui.world.unlimited or d.get("cost",0) == 0:
		return ui.l("Бесплатно","Free")
	return ui.l("%d мон.","%d coins") % d.cost


func _matching(text: String) -> Array:
	if text == "":
		return ui._visible_tools(ui.tab)
	var matches := []
	var words := Array(text.to_lower().replace("ё","е").split(" ", false))
	for j in D.TABS.size():
		for kind in ui._visible_tools(j):
			var d: Dictionary = D.DEFS[kind]
			var title: String = (tr(d.name) + " " + d.name + " " + kind).to_lower().replace("ё","е")
			if words.all(func(word): return word in title):
				matches.append(kind)
	return matches


func _render() -> void:
	generation += 1
	_clear(results)
	buttons.clear()
	var text := query.text.strip_edges()
	var items := _matching(text)
	count.text = ui.l("Найдено %d","Found %d") % items.size() if text != "" else str(items.size())
	if wide:
		headline.text = tr(D.TABS[ui.tab].name) if text == "" else ui.l("Все разделы","All categories")
		for i in tabs.size():
			_paint(tabs[i], ROSE if i == ui.tab and text == "" else FOAM)
	for kind in items:
		_row(kind)
	scroller.scroll_vertical = 0
	if items.is_empty():
		_clear(details)
		selected = ""
		details.add_child(_label(ui.l("Здесь пока пусто","No matches yet"), 18))
		if locked and not locked.button_pressed:
			details.add_child(_label(ui.l("Включите закрытые постройки, чтобы увидеть условия открытия.", "Show locked buildings to see how to unlock them."), 14, BERRY, true))
		else:
			details.add_child(_label(ui.l("Попробуйте другое название.","Try another name."), 14, BERRY, true))
		return
	var preferred: String = saved.get(ui.tab, [ui.world.tool, 0])[0] if text == "" else selected
	_select(preferred if preferred in items else items[0])


func _row(kind: String) -> void:
	var b: Button = ui._btn("", _select.bind(kind), ui._tooltip(kind))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, row_height)
	_paint(b,PAPER)
	results.add_child(b)
	buttons[kind] = b
	var content := HBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,6)
	content.add_child(_icon(kind, 31 if narrow else 39))
	var caption := VBoxContainer.new()
	caption.add_theme_constant_override("separation", 1)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.alignment = BoxContainer.ALIGNMENT_CENTER
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(caption)
	var title := _label(tr(D.DEFS[kind].name), 12 if narrow else 14)
	title.max_lines_visible = 2
	title.custom_minimum_size.y = 18
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	caption.add_child(title)
	var poor: bool = not ui.world.unlimited and D.DEFS[kind].get("cost",0) > ui.world.coins
	var tint := MUTED if _unavailable(kind) else RED if poor else BERRY
	caption.add_child(_label(_cost(kind), 12, tint))


func _select(kind: String) -> void:
	if buttons.has(selected):
		_paint(buttons[selected], PAPER)
	selected = kind
	_paint(buttons[kind], LILAC)
	_clear(details)
	var data: Dictionary = D.DEFS[kind]
	var title := _label(tr(data.name), 19, AUBERGINE, true)
	details.add_child(title)
	var info := HBoxContainer.new() if narrow else null
	var left: VBoxContainer = VBoxContainer.new() if narrow else details
	if narrow:
		details.add_child(info)
		left.custom_minimum_size.x = 128
		info.add_child(left)
	var backdrop := Backdrop.new()
	backdrop.custom_minimum_size.y = 94 if narrow else clampf(result_height * 0.38, 126, 181)
	left.add_child(backdrop)
	var art := Exhibit.new()
	art.tooltip_text = ui.l("Потяните, чтобы повернуть","Drag to turn")
	backdrop.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.setup(ui.stage.terrain.model(kind, 0))
	var turns := HBoxContainer.new()
	left.add_child(turns)
	var previous: Button = ui._btn("‹",art.turn.bind(-1),ui.l("Повернуть влево","Rotate left"))
	var next: Button = ui._btn("›",art.turn.bind(1),ui.l("Повернуть вправо","Rotate right"))
	for b in [previous,next]:
		_paint(b, PAPER)
		b.custom_minimum_size = Vector2(31,27)
		b.add_theme_font_size_override("font_size",16)
	turns.add_child(previous)
	var size := D.size_of(kind)
	var dimensions := _label("%d × %d" % [size,size],13,BERRY)
	dimensions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dimensions.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	turns.add_child(dimensions)
	turns.add_child(next)
	var locked_now: bool = not ui.world.unlimited and ui.world.max_cats < data.get("unlock",0)
	var facts: PackedStringArray = ui._tooltip(kind).split("\n")
	facts.remove_at(0)
	if locked_now:
		facts.insert(0, ui.l("Жителей %d из %d", "Residents %d of %d") % [ui.world.max_cats, data.unlock])
	var notes := _scroll(127 if narrow else maxf(76, result_height - backdrop.custom_minimum_size.y - 119))
	var description := _label("\n".join(facts), 14, AUBERGINE, true)
	description.add_theme_constant_override("line_spacing",3)
	description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notes.add_child(description)
	if narrow:
		info.add_child(notes)
	else:
		details.add_child(notes)
	var price := _cost(kind)
	if locked_now:
		price += ui.l(" · %d мон."," · %d coins") % data.get("cost",0)
	var action: Button = ui._btn(price if _unavailable(kind) else ui.l("Выбрать  ·  ","Select  ·  ") + price, ui.choose.bind(kind))
	action.disabled = _unavailable(kind)
	if not action.disabled:
		ui.accent(action)
	action.custom_minimum_size.y = 42
	details.add_child(action)
