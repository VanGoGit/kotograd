extends "res://scripts/ui.gd"
## Shared wardrobe, goal book, settings, celebrations and property cards.
## The city view and controls are specific to the mayor and aerial camera.
const Hud = preload("res://scripts/harbor/hud.gd")
const Icons = preload("res://scripts/harbor/icons.gd")
const Portraits = preload("res://scripts/harbor/portraits.gd")
const Coast = preload("res://scripts/harbor/theme.gd")
const Catalog = preload("res://scripts/harbor/building_types.gd")
const Archive = preload("res://scripts/harbor/archive.gd")
const Legacy = preload("res://scripts/harbor/legacy.gd")
var stage
var hud := Hud.new()
var portraits := Portraits.new()
var book = preload("res://scripts/harbor/catalog.gd").new()
var active_modal: Control
var transient: Control
var window: ScrollContainer
var ask: Button
var request_text: Label
var enter: Button
var visit: Button
var use_spot: Button
var invite: Button
var raze: Button
var rail: Button
var screen_width := 0.0
var settings_grid: GridContainer
var chk_winter := CheckButton.new()
var chk_time := CheckButton.new()
var time_controls := VBoxContainer.new()
var time_slider := HSlider.new()
var time_value: Label
var _dragging_time := false
var setting_labels: Array[Label] = []
var island := "bay"


func l(ru: String, en: String) -> String:
	return en if I18n.lang() == "en" else ru


func build(w, snd) -> void:
	world = w
	sound = snd
	layer = 3
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	root.theme = _make_theme()
	add_child(root)
	_load_settings()
	unlimited = world.unlimited
	get_viewport().size_changed.connect(_fit_root)
	_apply_display()
	_apply_ui_scale()
	root.add_child(hud)
	add_child(portraits)
	hud.setup(self)
	_build_info()
	_build_tutorial()
	_build_goals()
	_build_celebrate()
	_build_settings()
	_build_city_settings()
	_style_dialog(settings_modal,"settings")
	_style_dialog(goals_modal,"goal")
	# opt_res is desktop only, so the web build has no parent for it.
	if _web:
		opt_res.free()
	_build_toasts()
	toasts_box.offset_top = 116
	tab = 2
	book.setup(self)
	_fit_root()


func _sb(bg: Color, border := INK, bw := 3, radius := 8, pad := 8.0) -> StyleBoxFlat:
	# Сопоставляем цвета общих диалогов с палитрой набережной.
	var fill: Color = {PAPER:Hud.FOAM, PAPER2:Coast.INSET, PINK:Coast.PUNCH, GOLD:Hud.ROSE}.get(bg,bg)
	return Coast.frame(fill,Color(Hud.AUBERGINE,border.a),mini(bw,2),radius+4,pad,2 if bw else 0)


func _make_theme() -> Theme:
	return Coast.apply(super())


func _cross_tex() -> Texture2D:
	return Coast.glyph("close")


func accent(button: Button) -> Button:
	return Coast.tint(button)


func _label(text: String, size := 16, wrap := true) -> Label:
	var lb := super(text,size,wrap)
	if size >= 18:
		lb.add_theme_font_override("font",root.theme.get_font("font","Headline"))
		lb.add_theme_color_override("font_color",Hud.BERRY)
	if wrap:
		lb.custom_minimum_size.x = 0
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return lb


func _btn(text: String, cb: Callable, tip := "", silent := false) -> Button:
	if text.begins_with("Импорт"):
		tip = l("Открыть файл в новой ячейке","Import into a new slot")
	var b := super(text,cb,tip,silent)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b


func _apply_ui_scale() -> void:
	_fit_root()


func _build_city_settings() -> void:
	chk_winter.focus_mode = Control.FOCUS_NONE
	chk_winter.text = l("Новогодний режим","New Year mode")
	chk_winter.tooltip_text = l("Снег, гирлянды и тёплые наряды на всех островах. Гардероб сохранится.",
		"Snow, festive lights and warm clothes on every island. Your wardrobe stays the same.")
	chk_winter.toggled.connect(_on_winter)
	_setting_row(settings_grid,"",chk_winter)
	var box := VBoxContainer.new()
	_setting_row(settings_grid,"",box)
	chk_time.text = l("Зафиксировать время суток","Lock time of day")
	chk_time.focus_mode = Control.FOCUS_NONE
	chk_time.add_theme_font_size_override("font_size",14)
	chk_time.tooltip_text = l("Освещение останется выбранным. Городские часы и дела котиков идут своим чередом.",
		"Keep this lighting while the city clock and the cats’ routines continue.")
	chk_time.toggled.connect(func(on: bool): _set_time(world.hour() if on else -1.0))
	box.add_child(chk_time)
	box.add_child(time_controls)
	var line := HBoxContainer.new()
	time_controls.add_child(line)
	time_slider.max_value = 1439
	time_slider.step = 1
	time_slider.custom_minimum_size.y = 30
	time_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	time_slider.drag_started.connect(func(): _dragging_time = true)
	time_slider.value_changed.connect(func(minutes: float): _set_time(minutes / 60.0))
	time_slider.drag_ended.connect(func(changed: bool):
		_dragging_time = false
		if changed:
			_save_city_setting("fixed_hour",world.fixed_hour))
	line.add_child(time_slider)
	time_value = _label("",15,false)
	time_value.custom_minimum_size.x = 53
	time_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time_value.add_theme_color_override("font_color",Hud.BERRY)
	line.add_child(time_value)
	var tip := _label(l("Котики продолжают жить по городским часам.",
		"The cats still follow the city clock."),13)
	tip.add_theme_color_override("font_color",Coast.MUTED)
	time_controls.add_child(tip)
	_show_time()


func _show_time() -> void:
	var locked: bool = world.fixed_hour >= 0.0
	chk_time.set_pressed_no_signal(locked)
	time_controls.visible = locked
	if locked:
		var minutes := mini(1439,roundi(world.fixed_hour * 60))
		time_slider.set_value_no_signal(minutes)
		time_value.text = "%02d:%02d" % [minutes / 60,minutes % 60]


func _setting_row(grid: GridContainer, title: String, ctrl: Control) -> void:
	settings_grid = grid
	var caption := _label(title,15,false)
	setting_labels.append(caption)
	grid.add_child(caption)
	ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if ctrl is OptionButton:
		ctrl.fit_to_longest_item = false
		ctrl.clip_text = true
	if ctrl is CheckButton:
		ctrl.add_theme_font_size_override("font_size",14)
	if ctrl is HSlider:
		ctrl.custom_minimum_size = Vector2(220,28)
	grid.add_child(ctrl)


func fit_settings() -> void:
	var slim := root.size.x < 625
	var compact := slim or root.size.y < 800
	settings_grid.columns = 1 if slim else 2
	var page: Control = settings_modal.get_meta("content")
	page.add_theme_constant_override("separation",8 if compact else 14)
	page.custom_minimum_size.x = minf(530,root.size.x-76)
	settings_grid.add_theme_constant_override("v_separation",5 if compact else 11)
	for lb in setting_labels:
		lb.visible = not slim or lb.text != ""
		if lb.text != "":
			lb.add_theme_color_override("font_color",Hud.BERRY)
	var help_line := page.get_child(2) as Label
	help_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help_line.add_theme_color_override("font_color",Coast.MUTED)
	for b in page.get_child(-2).get_children():
		b.add_theme_font_size_override("font_size",14)


func _goal_row(g: Dictionary, m: Dictionary, current: bool) -> Control:
	var row := super(g,m,current)
	var body := row.get_child(0).get_child(1)
	body.get_child(0).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.get_child(1).custom_minimum_size.x = 0
	body.get_child(1).add_theme_color_override("font_color",Hud.AUBERGINE)
	return row


func _portrait(coat: String, key: String, scale_factor: int, female := false) -> Texture2D:
	# В примерочной показываем сами вещи. В карточке и справочнике
	# житель одет так же, как на улице.
	var fitting := scale_factor == 4
	return portraits.portrait(coat,key,female,-1,fitting and wardrobe_tab == "acc",stage.winter and not fitting)


func _guest(coat: String, key: String) -> TextureRect:
	return _icon(_portrait(coat,key,2),58)


func _preview_look(c: Dictionary, key: String) -> void:
	var fitting := Portraits.Fitting.new()
	fitting_preview.add_child(fitting)
	fitting.setup(self,c,key,portraits.paint)
	fitting_preview.tree_exited.connect(portraits.refresh)


func _tool_info(t: String) -> Dictionary:
	var data := super(t)
	if stage.winter and t in ["fountain","flowers"]:
		# В сохранении и в просьбах жителей остаётся обычный тип постройки.
		data = data.duplicate()
		if t == "fountain":
			data.name = l("Новогодняя ёлка","New Year tree")
			data.desc = l("Ёлка с подарками и мерцающей звездой. Летом здесь забьёт фонтан.",
				"A tree with presents and a twinkling star. The fountain returns in summer.")
		else:
			data.name = l("Кот-снеговик","Snow cat")
			data.desc = l("Зимой на клумбе сидит снежный кот в шарфе. Летом снова распустятся цветы.",
				"A snow cat in a scarf sits in the flower bed until summer.")
	return data


func _property_icon(o: Dictionary) -> Texture2D:
	return Icons.tool("out_scaffold" if o.build > 0 else o.t,stage.winter)


func _symbol(key: String) -> Texture2D:
	return Icons.effects().star if key == "star" else Hud.icon(key)


func _row_icons() -> Dictionary:
	return {
		"now": Hud.icon("paw"), "wish": Hud.icon("goal"), "traits": _symbol("star"),
		"job": Hud.icon("job"), "home": Icons.tool("house"), "car": Icons.tool("vehicle_car"),
		"best": Hud.icon("heart"), "friends": Hud.icon("cat"), "mood": Hud.icon("heart"),
		"food": Hud.icon("fish"),
	}


func _icon(tex: Texture2D, target := 24) -> TextureRect:
	var image := TextureRect.new()
	image.texture = tex
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	image.custom_minimum_size = Vector2.ONE*target
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return image


func _button_icon(button: Button, texture: Texture2D, pixels: int) -> void:
	button.icon = texture
	button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	button.add_theme_constant_override("icon_max_width",pixels)


func _resident_icon(button: Button, c: Dictionary) -> void:
	var photo := _portrait(c.color,world.cats_ai.outfit_key(c),2,c.sex == "female")
	_button_icon(button,photo,34)


func _fill_wardrobe(c: Dictionary) -> void:
	super(c)
	var heading := wardrobe.get_child(0).get_child(0)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for b in wardrobe.get_child(4).get_children():
		_button_icon(b,b.icon,64)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size",14)
	_fit_modal(wardrobe_modal)


func toast(msg: String, gold := false, news := false) -> void:
	if not toasts_box or (news and zen):
		return
	# A single new resident can unlock an entire row of the catalogue.
	var prefix := tr("Открыто: %s!").get_slice("%s",0)
	if news and gold and msg.begins_with(prefix) and msg.length() > 56:
		var names := msg.trim_prefix(prefix).trim_suffix("!").split(", ")
		if names.size() > 2:
			msg = prefix+names[0]+l(" и ещё "," and ")+str(names.size()-1)+l(" в каталоге"," more in the catalogue")
	super(msg,gold,news)
	var line: Label = toasts_box.get_child(-1).get_child(0)
	var available := minf(500,root.size.x-50)
	if line.get_combined_minimum_size().x > available:
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.x = available
	line.add_theme_font_size_override("font_size",14)


func _fit_root() -> void:
	var vs := get_viewport().get_visible_rect().size
	var k := minf(ui_scale,minf(vs.x/416.0,vs.y/322.0))
	scale = Vector2.ONE*k
	root.size = vs/k
	root.position = Vector2.ZERO
	if settings_modal:
		fit_settings()
		var page: Control = goals_modal.get_meta("content")
		page.custom_minimum_size.x = minf(548,root.size.x-76)
		if wardrobe.visible and _ward_cat != null and screen_width != root.size.x:
			_fill_wardrobe(_ward_cat)
		if screen_width != root.size.x and busy() and active_modal == transient and is_instance_valid(book.page) and book.page.is_visible_in_tree():
			catalog.call_deferred(tab)
		screen_width = root.size.x
	if window != null:
		fit_card()
	if busy():
		_fit_modal(active_modal)


func _modal(content: Control) -> Control:
	var m := super(content)
	m.color = Color("210f3c88")
	var sc: ScrollContainer = m.get_meta("scroll")
	sc.get_parent().add_theme_stylebox_override("panel",Icons.frame("sheet",18))
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	# Высота многострочных подписей известна после разметки контейнера.
	content.minimum_size_changed.connect(_fit_modal.bind(m),CONNECT_DEFERRED)
	m.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not sc.get_parent().get_global_rect().has_point(e.position):
			close_modals())
	return m


func _fit_modal(m: Control) -> void:
	if not is_instance_valid(m) or not m.visible:
		return
	var sc: ScrollContainer = m.get_meta("scroll")
	var content: Control = m.get_meta("content")
	if content.has_meta("sheet_width"):
		content.custom_minimum_size.x = minf(content.get_meta("sheet_width"),root.size.x-76)
	var size := content.get_combined_minimum_size()
	var height := minf(size.y+5,root.size.y-62)
	var gutter := 14 if size.y>height else 0
	sc.custom_minimum_size = Vector2(minf(size.x+gutter,root.size.x-56),height)


func busy() -> bool:
	return is_instance_valid(active_modal) and active_modal.visible


func close_modals() -> void:
	if is_instance_valid(active_modal):
		active_modal.hide()
	active_modal = null
	if is_instance_valid(transient):
		transient.queue_free()
	transient = null
	if wardrobe.visible:
		wardrobe.hide()
		for child in wardrobe.get_children():
			child.queue_free()
	info_look.set_pressed_no_signal(false)
	window.visible = info_panel.visible and world.info_target != null and not stage.rooms.active


func open_modal(m: Control) -> void:
	close_modals()
	window.hide()
	active_modal = m
	root.move_child(m,-1)
	m.show()
	_fit_modal(m)


func _style_dialog(modal: Control, emblem: String) -> void:
	var page: VBoxContainer = modal.get_meta("content")
	var heading := page.get_child(0) as Label
	page.remove_child(heading)
	var bar := _heading(heading,emblem)
	page.add_child(bar)
	page.move_child(bar,0)
	accent(page.get_child(-1))


func _heading(title_text: Label, emblem: String) -> HBoxContainer:
	var title_row := Coast.Masthead.new()
	title_row.custom_minimum_size.y = 52
	title_row.add_theme_constant_override("separation",9)
	title_row.add_spacer(true).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	title_row.add_child(Coast.badge(emblem,36))
	title_text.add_theme_font_override("font",root.theme.get_font("font","Headline"))
	title_text.add_theme_color_override("font_color",Hud.ROSE)
	title_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_row.caption = title_text
	title_row.add_child(title_text)
	var close := Coast.tint(_btn("",close_modals,tr("Закрыть")))
	close.icon = _cross_tex()
	close.alignment = HORIZONTAL_ALIGNMENT_CENTER
	close.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(close)
	title_row.add_spacer(false).size_flags_horizontal = Control.SIZE_SHRINK_END
	return title_row


func sheet(heading: String, width: float = 380.0, emblem := "mayor") -> VBoxContainer:
	var box := VBoxContainer.new()
	box.set_meta("sheet_width",width)
	box.custom_minimum_size.x = minf(width,root.size.x-76)
	box.add_theme_constant_override("separation",7)
	box.add_child(_heading(_label(heading,23),emblem))
	var m := _modal(box)
	open_modal(m)
	transient = m
	_fit_modal.call_deferred(m)
	return box


func _build_info() -> void:
	super()
	window = ScrollContainer.new()
	window.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	window.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(window)
	window.hide()
	info_panel.reparent(window,false)
	info_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	info_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_panel.add_theme_stylebox_override("panel",Icons.frame("sheet",14))
	info_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_name.add_theme_font_override("font",root.theme.get_font("font","Headline"))
	info_name.add_theme_color_override("font_color",Hud.BERRY)
	info_sub.add_theme_color_override("font_color",Hud.BERRY)
	info_img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	info_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	info_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	for key in _cat_row:
		var record: Array = _cat_row[key]
		record[1].custom_minimum_size.x = 0
		record[1].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	accent(info_pet)
	var box := info_panel.get_child(0)
	Coast.tint(box.get_child(0).get_child(-1))
	request_text = _label("",14)
	request_text.add_theme_stylebox_override("normal",Coast.frame(Coast.INSET,Hud.BERRY,0,9,8))
	box.add_child(request_text)
	ask = Coast.tint(_btn("",accept_request),"lilac","rose")
	box.add_child(ask)
	visit = _btn(l("Подойти","Walk there"),go_to_selected.bind(false))
	use_spot = accent(_btn("",use_selected))
	invite = _btn(l("Позвать котика","Invite a cat"),invite_selected)
	enter = accent(_btn(l("Войти","Enter"),go_to_selected.bind(true)))
	raze = Coast.tint(_btn(l("Снести…","Demolish…"),remove_selected),"paper","rose")
	rail = accent(_btn(l("Сесть в поезд","Take a train"),train_routes))
	for b in [use_spot,invite,visit,enter,rail,raze]:
		box.add_child(b)
	_fit_root()


func fit_card() -> void:
	var width := minf(370,root.size.x-24)
	info_panel.custom_minimum_size.x = width-15
	window.size = Vector2(width,minf(root.size.y-140,info_panel.get_combined_minimum_size().y+4))
	window.position = Vector2(root.size.x-width-12,70)


func _render_info() -> void:
	super()
	window.visible = info_panel.visible and not stage.rooms.active and not busy()
	if not window.visible:
		return
	var item: Dictionary = world.info_target
	var cat := item.has("cat")
	request_text.visible = cat
	ask.visible = cat
	visit.visible = not cat
	raze.visible = not cat
	# Hiding a pressed button cancels its release on a periodic card refresh.
	if cat:
		enter.visible = false
		rail.visible = false
		use_spot.visible = false
		invite.visible = false
		request_text.text = stage.requests.details(item.cat)
		ask.text = stage.requests.caption(item.cat)
		ask.disabled = stage.requests._record(item.cat).quest == stage.requests.DONE
	else:
		var obj = world.objs[item.tile]
		var kind: String = world.cats_ai.spot_kind(item.tile)
		use_spot.visible = kind != ""
		invite.visible = use_spot.visible
		if kind != "":
			use_spot.text = spot_caption(item.tile)
			var free_spot: bool = world.cats_ai.available(item.tile)
			use_spot.disabled = stage.mobility.mode != "" or not free_spot
			invite.disabled = not world.cats_ai.can_invite(item.tile)
			if not free_spot:
				use_spot.text = l("Занято","Occupied")
			if obj.has("decor"):
				info_name.text = tr(D.def(kind).name)
				info_img.texture = Icons.tool(kind)
		rail.visible = world.is_ready(item.tile) and obj.t in ["station","platform"]
		enter.visible = world.is_ready(item.tile) and not stage.rooms.layout(Catalog.kind(obj.t)).is_empty()
		visit.disabled = stage.mobility.mode != ""
		enter.disabled = visit.disabled
	fit_card()


func _pet_selected() -> void:
	if world.info_target != null and world.info_target.has("cat"):
		pet(world.info_target.cat)


func pet(c: Dictionary) -> void:
	world.cats_ai.pet_cat(c)
	sound.play("purr",1.0,-1.0)
	stage.requests.meet(c)
	see_cat(c)


func see_cat(c: Dictionary) -> void:
	close_modals()
	stage.requests.talk(c)
	world.info_target = {"cat":c}
	window.scroll_vertical = 0
	_render_info()


func accept_request() -> void:
	if world.info_target != null and world.info_target.has("cat"):
		stage.requests.accept(world.info_target.cat)
		_render_info()


func go_to_selected(inside: bool) -> void:
	if world.info_target != null and world.info_target.has("tile"):
		stage.travel(world.info_target.tile,inside)


func spot_caption(i: int) -> String:
	var here: bool = world.cats_ai.mayor_spot == i
	if here and stage.mayor.resting == "":
		return l("Остановиться","Stop walking")
	match world.cats_ai.spot_kind(i):
		"bench": return l("Встать","Stand up") if here else l("Сесть на лавочку","Sit on the bench")
		"cattree": return l("Закончить","Finish") if here else l("Поточить когти","Sharpen claws")
		"cushion": return l("Проснуться","Wake up") if here else l("Вздремнуть","Take a nap")
	return ""


func use_selected(i := -1) -> void:
	if i < 0 and world.info_target != null:
		i = world.info_target.get("tile",-1)
	close_modals()
	world.info_target = null
	_render_info()
	stage.activity.toggle(i)


func invite_selected(i := -1) -> void:
	if i < 0 and world.info_target != null:
		i = world.info_target.get("tile",-1)
	if world.cats_ai.spot_kind(i) == "":
		return
	var box := sheet(l("Кого позвать?","Invite a resident"),385,"cat")
	box.tree_exited.connect(portraits.refresh)
	if world.cats.is_empty():
		box.add_child(_label(l("Сначала поселите в городе котиков.","Move in a resident first.")))
		return
	var near: Array = world.cats.duplicate()
	var point: Vector3 = stage.terrain.position_of(i)
	var distance := func(c): return point.distance_squared_to(stage.at(world.cats_ai.cat_pos(c)))
	near.sort_custom(func(a,b): return distance.call(a) < distance.call(b))
	for c in near:
		var status := "%d %s"%[roundi(sqrt(distance.call(c))),l("м","m")]
		var busy_cat: bool = c.state in ["ride","drive"] or not world.cats_ai.available(i,c) or world.cats_ai.spot(c) == i
		if busy_cat:
			status = l("Уже здесь","Already here") if world.cats_ai.spot(c) == i else l("Занято","Busy")
		var b := _btn(I18n.cat(c.name)+"   ·   "+status,invite_cat.bind(c,i))
		_resident_icon(b,c)
		b.disabled = busy_cat
		box.add_child(b)


func invite_cat(c: Dictionary, i: int) -> void:
	close_modals()
	world.info_target = null
	_render_info()
	if not world.cats.has(c) or not world.cats_ai.use_spot(c,i):
		toast(l("Сюда сейчас не добраться или место занято","Can't get there or the spot is taken"))
		return
	stage.overview = false
	world.follow_cat = c
	if world.speed == 0:
		toast(l("Снимите игру с паузы, чтобы котик подошёл","Resume the game to let the cat walk over"))


func remove_selected() -> void:
	if world.info_target != null and world.info_target.has("tile"):
		var i: int = world.info_target.tile
		choose("bulldoze")
		stage.planner.point(i)
		stage.planner.confirmed = true


func inspect(i: int) -> void:
	close_modals()
	if i < 0 or world.objs[i] == null:
		return
	var o = world.objs[i]
	if o.t in ["highway","rail","crossing","blvd","path"]:
		var box := sheet(tr(D.def(o.t).name))
		box.add_child(_label(tr(D.def(o.t).get("desc",""))))
		if o.has("decor"):
			box.add_child(_label(tool_name(o.decor)))
		if world.is_ready(i) and not stage.rooms.layout(Catalog.kind(o.t)).is_empty():
			var inside := accent(_btn(l("Войти","Enter"),func():
				close_modals()
				stage.travel(i,true)))
			inside.disabled = stage.mobility.mode != ""
			box.add_child(inside)
		if world.cats_ai.spot_kind(i) != "":
			var b := accent(_btn(spot_caption(i),use_selected.bind(i)))
			b.disabled = stage.mobility.mode != "" or not world.cats_ai.available(i)
			box.add_child(b)
			var call_cat := _btn(l("Позвать котика","Invite a cat"),invite_selected.bind(i))
			call_cat.disabled = not world.cats_ai.can_invite(i)
			box.add_child(call_cat)
		box.add_child(_btn(l("Снести…","Demolish…"),demolish.bind(i)))
		return
	world.info_target = {"tile":o.i}
	window.scroll_vertical = 0
	_render_info()


func demolish(i: int) -> void:
	world.info_target = {"tile":i}
	remove_selected()


func _toggle_follow() -> void:
	stage.overview = false
	super()


func _update_tutorial(delta: float) -> void:
	if tut_step < 0:
		return
	_tut_t += delta
	tut_panel.visible = not busy() and not zen and not stage.rooms.active and world.info_target == null and root.size.y > 485
	match tut_step:
		0:
			if stage.overview and not world.mobile:
				tut_label.text = l("Выберите домик и щёлкните по свободной клетке. Карту можно двигать клавишами WASD.","Pick a house and click a free tile. Pan with WASD.")
			else:
				tut_label.text = l("Откройте «Строить» и выберите домик. Дважды нажмите на свободную клетку.","Open Build, pick a house and tap a free tile twice.")
			if not world.stats.houses.is_empty() or world.objs.any(func(o): return o != null and D.def(o.t).has("cap")):
				_tut_next()
		1:
			tut_label.text = l("Проведите три клетки улицы у дома. Дороги находятся в разделе транспорта.","Draw three road tiles next to the house. Look under Transport.")
			if world.objs.filter(func(o): return o != null and o.t=="road").size() >= 3:
				_tut_next()
		2:
			tut_label.text = tr("Готово! Скоро в домик переедет первый котик…")
			if not world.cats.is_empty():
				world.tut_cat = world.cats[0]
				_tut_pets = world.pets_total
				_tut_next()
		3:
			tut_label.text = tr("Котик приехал! Нажмите на него, чтобы погладить.")
			if world.pets_total > _tut_pets or _tut_t > 35:
				finish_tutorial()
	tut_panel.offset_bottom = -156 if stage.planner.active() else -84
	if stage.overview and stage.planner.active() and root.size.x >= 900 and root.size.y >= 570:
		tut_panel.offset_bottom = -204


func finish_tutorial() -> void:
	world.tut_cat = null
	tut_step = -1
	tutorial_done = true
	tut_panel.hide()
	_save_settings()


func set_zen(on: bool, announce := true) -> void:
	zen = on
	if chk_zen:
		chk_zen.set_pressed_no_signal(on)
	if announce:
		_save_settings()
		toast(l("Дзен включён","Zen on") if on else l("Дзен выключен","Zen off"))


func set_build_hidden(on: bool) -> void:
	build_hidden = on
	if on and stage.planner.active():
		stage.planner.select("hand")
	hud.queue_redraw()


func refresh_tools() -> void:
	if hud:
		hud.queue_redraw()


func refresh_speed() -> void:
	refresh_tools()


func set_tab(k: int) -> void:
	tab = k


func _update_hud() -> void:
	toasts_box.visible = not busy() and not window.visible and not build_hidden and not stage.rooms.active
	if busy():
		_fit_modal(active_modal)
	if window.visible:
		fit_card()


func _on_lang(i: int) -> void:
	if world.saves.enabled:
		if not before_exit():
			return
		var cfg := ConfigFile.new()
		cfg.load("user://settings.cfg")
		cfg.set_value("game","lang",I18n.LANGS[i][0])
		cfg.save("user://settings.cfg")
		stage.restart()
	else:
		I18n.set_lang(I18n.LANGS[i][0])


func _on_track(i: int) -> void:
	sound.choose(sound.TRACKS[i].id)


func _on_winter(on: bool) -> void:
	stage.set_winter(on)
	_save_city_setting("new_year",on)


func _set_time(hour: float) -> void:
	world.fixed_hour = hour
	_show_time()
	if not _dragging_time:
		_save_city_setting("fixed_hour",hour)


func _save_city_setting(key: String, value: Variant) -> void:
	var cfg := ConfigFile.new()
	cfg.load("user://settings.cfg")
	cfg.set_value("game",key,value)
	cfg.save("user://settings.cfg")


func back() -> void:
	if busy():
		close_modals()
	elif world.info_target != null:
		world.info_target = null
		_render_info()
	elif stage.rooms.active:
		if stage.rooms.editor.dragging:
			stage.rooms.editor.abort_drag()
			stage.controls.release()
		elif stage.rooms.editor.active:
			stage.rooms.editor.finish(false)
		elif stage.rooms.selected >= 0:
			stage.rooms.cancel()
		else:
			stage.rooms.leave()
	elif stage.planner.active():
		stage.planner.select("hand")
	elif world.follow_cat != null:
		world.follow_cat = null
	elif stage.overview:
		stage.toggle_map()
	elif stage.activity.kind != "":
		stage.activity.stop()
	elif stage.mobility.mode != "":
		ride(stage.mobility.mode)
	else:
		menu()


func action(id: String) -> void:
	if id.begins_with("room/") and stage.rooms.active:
		_room_action(id.trim_prefix("room/"))
		return
	match id:
		"show": set_build_hidden(false)
		"menu": menu()
		"build": catalog()
		"map": stage.toggle_map()
		"zoom_in": stage.controls.scale_camera(1.0/1.5)
		"zoom_out": stage.controls.scale_camera(1.5)
		"maps": maps()
		"speed": world.cycle_speed()
		"stats": stats()
		"help": help()
		"goals": _open_goals()
		"event": world.center_cam(_ev_pos.x,_ev_pos.y)
		"guide": directory(false)
		"activity": stage.activity.toggle()
		"invite": invite_selected(world.cats_ai.mayor_spot)
		"music": music_panel()
		"rides": rides()
		"off": ride(stage.mobility.mode)
		"stop":
			world.follow_cat = null
			stage.overview = false
		"leave": stage.rooms.leave()
		"room_use": stage.rooms.interact()
		"room_menu": room_menu()
		"outfit": outfits(false)
		"furnish": outfits(true)
		"confirm": stage.planner.commit()
		"fit": stage.planner.fit_site()
		"undo": stage.planner.undo()
		"rotate": stage.planner.rotate_site()
		"back": stage.planner.select("hand")
		_:
			if id.begins_with("tool/"):
				choose(id.trim_prefix("tool/"))


func _room_action(id: String) -> void:
	var edit = stage.rooms.editor
	if not edit.active:
		if id == "edit":
			edit.start()
		elif id.is_valid_int():
			stage.rooms.change_room(int(id))
		return
	match id:
		"done": edit.finish(true)
		"cancel": edit.finish(false)
		"items": room_items()
		"add": _room_catalog()
		"wall","floor": edit.focus(id)
		"turn": edit.adjust(Vector2.ZERO,true)
		"undo": edit.undo()
		"reset": edit.reset()
		_:
			if id.begins_with("paint/"):
				edit.paint(id.trim_prefix("paint/").to_int())
			elif id.begins_with("step/"):
				edit.adjust(hud.indoor.DIRECTIONS[id.trim_prefix("step/").to_int()])


func room_items() -> void:
	var edit = stage.rooms.editor
	if not edit.active:
		return
	var box := sheet(l("Мебель","Furniture")+"  ·  "+stage.rooms.room_title(stage.rooms.room_index),390,"furnish")
	box.add_child(_label(l("Выберите предмет, затем нажмите на пол. Мебель также можно перетаскивать.",
		"Choose an item and tap the floor, or drag furniture directly."),15))
	var more := accent(_btn(l("Добавить мебель","Add furniture"),_room_catalog))
	_button_icon(more,Hud.icon("catalog"),30)
	box.add_child(more)
	for piece in edit.plan().pieces.values():
		var b := _btn(edit.title(piece.id),_select_piece.bind(piece.id))
		_button_icon(b,hud.indoor.furniture_icon(piece.kind),32)
		if piece.id == edit.selected:
			accent(b)
		if piece.extra():
			var row := HBoxContainer.new()
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(b)
			row.add_child(_btn(l("Убрать","Remove"),_remove_piece.bind(piece.id)))
			box.add_child(row)
		else:
			box.add_child(b)


func _room_catalog() -> void:
	var edit = stage.rooms.editor
	var box := sheet(l("Добавить мебель","Add furniture"),365,"furnish")
	box.add_child(_label(l("Новый предмет появится на свободном месте. Убрать его можно через «Предметы».",
		"New furniture goes in a free spot. Remove it from the furniture list."),15))
	for kind in edit.Plan.EXTRAS:
		if not edit.available(kind):
			continue
		var title: Array = edit.Plan.NAMES[kind]
		var b := _btn(l(title[0],title[1]),_add_piece.bind(kind))
		_button_icon(b,hud.indoor.furniture_icon(kind),32)
		box.add_child(b)
	box.add_child(_btn(l("К предметам в комнате","Back to room furniture"),room_items))


func _add_piece(kind: String) -> void:
	close_modals()
	stage.rooms.editor.add(kind)


func _remove_piece(id: String) -> void:
	close_modals()
	stage.rooms.editor.remove(id)


func _select_piece(id: String) -> void:
	close_modals()
	stage.rooms.editor.select(id)


func room_menu() -> void:
	var rooms = stage.rooms
	if not rooms.active or rooms.editor.active:
		return
	var heading := tr(D.def(Catalog.source(rooms.kind)).name)
	if rooms.room_index:
		heading += "  ·  "+rooms.room_title(rooms.room_index)
	var box := sheet(heading,390,"room_menu")
	box.add_child(_label(l("Выберите занятие или нажмите на предмет в комнате.","Pick an activity or tap an object in the room."),15))
	var near: Array = []
	for i in rooms.decor.spots.size():
		near.append(i)
	var here := Vector2(stage.mayor.position.x-rooms.ORIGIN.x,stage.mayor.position.z-rooms.ORIGIN.z)
	var distance := func(i): return here.distance_squared_to(rooms.decor.spots[i].front)
	near.sort_custom(func(a,b): return distance.call(a)<distance.call(b))
	var seen := {}
	for i in near:
		var title: String = rooms.caption(i)
		if seen.has(title):
			continue
		seen[title] = true
		var spot: Dictionary = rooms.decor.spots[i]
		var b := _btn(title,_room_choice.bind(i))
		var item := Icons.activity(spot)
		_button_icon(b,item if item else Hud.icon("paw"),31)
		if i == rooms.selected:
			b.text = rooms.prompt()
			accent(b)
		box.add_child(b)


func _room_choice(i: int) -> void:
	close_modals()
	stage.rooms.choose(i)


func catalog(k := -1) -> void:
	if stage.rooms.active:
		return
	book.open(k if k >= 0 else tab)


func choose(kind: String) -> void:
	if not world.unlimited and world.max_cats < int(D.def(kind).get("unlock",0)):
		world.select_tool(kind)
		return
	close_modals()
	set_build_hidden(false)
	if stage.mobility.mode != "":
		stage.mobility.toggle("")
	stage.planner.select(kind)
	stage.controls.cursor = Vector2(-1,-1)
	_render_info()


func _menu_row(box: VBoxContainer, title: String, cb: Callable, symbol: String, key := "") -> Button:
	var row := _btn(title,cb)
	row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.expand_icon = true
	row.icon = Icons.badge(symbol)
	row.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	row.add_theme_constant_override("icon_max_width",24)
	row.add_theme_constant_override("h_separation",12)
	box.add_child(row)
	if key != "" and not world.mobile:
		var cap := _label(key,13,false)
		cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cap.add_theme_stylebox_override("normal",Coast.frame(Coast.INSET,Coast.EDGE,1,6,0))
		row.add_child(cap)
		cap.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		cap.offset_left = -43
		cap.offset_right = -9
		cap.offset_top = -11
		cap.offset_bottom = 11
	return row


func menu() -> void:
	var box := sheet(tr(world.city_name))
	accent(_menu_row(box,l("Вернуться на остров","Return to the island"),close_modals,"back","Esc"))
	if not stage.rooms.active:
		_menu_row(box,l("Карты и новый город","Islands and new city"),maps,"maps","K")
		_menu_row(box,l("Мэр и гардероб","Mayor and wardrobe"),outfits.bind(false),"outfit")
		_menu_row(box,l("Жители","Residents"),directory.bind(true),"cat")
		_menu_row(box,l("Куда пойти","Town guide"),directory.bind(false),"guide","G")
		_menu_row(box,l("Просьбы жителей","Resident requests"),stage.requests.open,"heart")
		_menu_row(box,tr("Цели и достижения"),_open_goals,"goal","J")
		_menu_row(box,l("Сводка города","City report"),stats,"job")
		_menu_row(box,l("Скрыть интерфейс","Hide controls"),func():
			close_modals()
			set_build_hidden(true),"hide","V")
		_menu_row(box,l("Время суток","Time of day"),night_view,"clock","N")
	_menu_row(box,l("Радио Котограда","Kotograd radio"),music_panel,"music","P")
	_menu_row(box,tr("Настройки"),open_modal.bind(settings_modal),"settings")
	_menu_row(box,l("Как играть","How to play"),help,"help","H")
	if not _web:
		_menu_row(box,l("Сохранить и выйти","Save and quit"),_quit_game,"leave")


func before_exit() -> bool:
	if world.saves.save_blocked or world.saves.save_game():
		return true
	close_modals()
	world.info_target = null
	toast(l("Не удалось записать город. Сохраните его в файл через «Карты».","Unable to save. Export a file from Islands."))
	return false


func _quit_game() -> void:
	if before_exit():
		get_tree().quit()


func _import_text(text: String, _fname: String) -> void:
	if not before_exit():
		return
	if world.saves.add_copy(text):
		stage.restart()
	else:
		close_modals()
		toast(l("Файл не прочитан. Ваш город сохранён.","Could not read the file. Your city is safe."))


func copy_legacy(id: int) -> void:
	_import_text(Legacy.new().convert(id),"")


func maps() -> void:
	var box := sheet(l("Мои острова","My islands"),418,"maps")
	box.add_child(accent(_btn(l("Чистая карта","Empty island"),found.bind(false))))
	box.add_child(_btn(l("Новый город с набережной","New waterfront town"),found.bind(true)))
	box.add_child(_label(l("Мои города","My towns"),18))
	for id in world.saves.slots():
		if id == world.saves.slot:
			box.add_child(_label("%02d   "%(id+1)+tr(world.city_name)+"   ·   "+l("вы здесь","you are here"),15))
		else:
			var file: String = world.saves.path_for(id)
			var json := JSON.new()
			var title_text := l("Остров ","Island ")+str(id+1)
			if FileAccess.file_exists(file) and json.parse(FileAccess.get_file_as_string(file)) == OK and json.data is Dictionary:
				title_text = str(json.data.get("name",title_text))+"    ·    "+l("день ","day ")+str(int(json.data.get("day",1)))
			var b := _btn("%02d   "%(id+1)+title_text,stage.switch_map.bind(id))
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			box.add_child(b)
	box.add_child(_label(l("Перенос города","Transfer a city"),18))
	box.add_child(_label(l("Импорт создаёт отдельную карту. Исходный город сохраняется.","Import creates a separate island and keeps the original city."),14))
	if FileAccess.file_exists(Archive.LEGACY_CITY):
		box.add_child(_btn(l("Скопировать прежний город","Copy my previous city"),func(): _import_text(FileAccess.get_file_as_string(Archive.LEGACY_CITY),"")))
	var old := Legacy.new().slots()
	for id in old:
		box.add_child(_btn(l("Перенести остров","Import island")+"   ·   "+old[id],copy_legacy.bind(id)))
	var row := HBoxContainer.new()
	box.add_child(row)
	for button in [_btn("Импорт из файла…",_on_import),_btn("Экспорт в файл…",_on_export)]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(button)


func found(town: bool) -> void:
	var box := sheet(l("Новая набережная","New waterfront") if town else l("Чистая карта","Empty island"),468,"map")
	var field := LineEdit.new()
	field.max_length = 26
	field.text = tr(D.CITY_NAMES.pick_random())
	field.select_all_on_focus = true
	box.add_child(field)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var group := ButtonGroup.new()
	box.add_child(row)
	var caption := _label("",16)
	for spec in world.ISLANDS:
		var b := _btn("",func():
			island = spec[0]
			caption.text = tr(spec[1])+"\n"+tr(spec[2]))
		var img := Hud.make_map(world.mapgen.gen_terrain(spec[0],1103))
		b.icon = img
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size = Vector2(90,102)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_stylebox_override("pressed",_sb(Hud.ROSE))
		row.add_child(b)
		if island == spec[0]:
			b.set_pressed_no_signal(true)
			caption.text = tr(spec[1])+"\n"+tr(spec[2])
	box.add_child(caption)
	var free := CheckButton.new()
	free.text = tr("Неограниченные ресурсы")
	free.button_pressed = world.unlimited
	box.add_child(free)
	box.add_child(_label(l("Текущий остров останется в списке карт.","Your current island stays in My islands."),14))
	box.add_child(accent(_btn(l("Основать город","Found city"),func():
		var city := field.text.strip_edges()
		stage.switch_map(world.saves.slots().back()+1,{"island":island,"town":town,
			"name":"Котоград" if city.is_empty() else city,"sandbox":free.button_pressed}))))


func stats() -> void:
	var box := sheet(l("Сводка города","City report"),380,"guide")
	var st: Dictionary = world.stats
	var net: float = st.food_prod-world.economy.eat_rate
	for line in [
		[tr("Монетки"),"%s / %s    +%.1f%s"%[_fmt(world.coins),_fmt(st.coin_cap),world.economy.income,l("/с","/s")]],
		[l("Еда","Food"),"%s / %s    %+.1f%s"%[_fmt(world.food),_fmt(st.food_cap),net,l("/с","/s")]],
		[l("Жильё","Housing"),"%d / %d"%[world.cats.size(),st.cap]],
		[l("Занятые места","Jobs filled"),"%d / %d"%[world.economy.employed_count(),st.jobs]],
		[l("Счастье","Happiness"),str(int(world.happy))+"%"],
		[l("Доставки","Deliveries"),world.deliveries],
		[l("Экспорт","Exports"),world.exported],
		[l("Поездки","Rides"),world.transit.rides],
		[l("Друзья","Friendships"),world.friendships],
		[l("Исполнено желаний","Wishes fulfilled"),world.wishes_done],
		[l("Праздники","Events"),world.events_seen]]:
		var row := HBoxContainer.new()
		box.add_child(row)
		row.add_child(_label(line[0]))
		row.add_child(_label(str(line[1]),16,false))
	if world.unlimited:
		box.add_child(_label(tr("Неограниченные ресурсы")))
	if not zen:
		box.add_child(_label(_hint_text(),14))
	box.add_child(accent(_btn(l("Жители","Residents"),directory.bind(true))))
	box.add_child(_btn(l("Здания","Buildings"),directory.bind(false)))


func directory(cats: bool) -> void:
	var box := sheet(l("Жители","Residents") if cats else l("Куда пойти","Town guide"),420,"cat" if cats else "guide")
	if cats:
		box.tree_exited.connect(portraits.refresh)
	box.add_child(_btn(l("Здания","Buildings") if cats else l("Жители","Residents"),directory.bind(not cats)))
	box.add_child(accent(_btn(l("Просьбы жителей","Resident requests"),stage.requests.open)))
	if cats:
		for c in world.cats:
			var b := _btn(I18n.cat(c.name)+"   ·   "+(world.bname(c.job) if c.job>=0 else l("Ищет работу","Looking for work")),see_cat.bind(c))
			_resident_icon(b,c)
			box.add_child(b)
	else:
		var targets := []
		for i in world.objs.size():
			var o = world.objs[i]
			if o != null and o.i == i and (not world.walkable_idx(i) or world.cats_ai.spot_kind(i) != "") and not D.def(o.t).get("natural",false):
				targets.append(i)
		targets.sort_custom(func(a,b): return stage.mayor.position.distance_squared_to(stage.cell(a)) < stage.mayor.position.distance_squared_to(stage.cell(b)))
		for i in targets:
			var kind: String = world.objs[i].get("decor",world.objs[i].t)
			var b := _btn("%s   ·   %d %s"%[tool_name(kind),roundi(stage.mayor.position.distance_to(stage.cell(i))),l("м","m")],locate.bind(i))
			_button_icon(b,Icons.tool(kind,stage.winter),36)
			box.add_child(b)


func locate(i: int) -> void:
	stage.show_at(stage.pixel(stage.cell(i)))
	inspect(i)


func rides() -> void:
	if stage.rooms.active:
		return
	var box := sheet(l("Транспорт","Transport"),380,"rides")
	for row in [["bike",l("Велосипед","Bicycle")],["car",l("Машина","Car")],["bus",l("Автобус","Bus")],["boat",l("Катер","Boat")]]:
		box.add_child(_btn(row[1] + (l("   ·   сойти","   ·   get off") if stage.mobility.mode == row[0] else ""),ride.bind(row[0])))
	if stage.mobility.ferry_pier() >= 0:
		box.add_child(_btn(l("Встретить на причале","Visit the pier"),pier))
	for i in world.objs.size():
		var o = world.objs[i]
		if o != null and o.i == i and o.t in ["station","platform"] and world.is_ready(i):
			box.add_child(_btn(l("Поезд от станции","Train from")+"   "+world.bname(i)+"   ·   "+address(i),train_routes.bind(i)))
	box.add_child(_label(l("Машиной и велосипедом управляете вы. Катер и автобус следуют по маршруту.","Drive the car or cycle yourself. The boat and bus follow a route."),14))


func ride(kind: String) -> void:
	close_modals()
	stage.activity.stop()
	stage.mayor.stand()
	stage.planner.select("hand")
	stage.route.clear()
	stage.destination = -1
	stage.overview = false
	world.follow_cat = null
	toast(stage.mobility.toggle(kind))
	if stage.mobility.mode == kind:
		if kind == "bike":
			sound.play("ring",1.0,-2.0)
		elif kind in ["car","bus"]:
			sound.play("pass",1.0,-2.0)


func address(i: int) -> String:
	return "%d / %d" % [i%D.W+1,i/D.W+1]


func pier() -> void:
	close_modals()
	var p = stage.mobility.ferry_pos()
	if p != null:
		stage.show_at(stage.pixel(p))
		toast(stage.mobility.ferry_name())
	else:
		locate(stage.mobility.ferry_pier())


func train_routes(i := -1) -> void:
	if i < 0:
		i = world.info_target.tile
	var box := sheet(l("Куда едем?","Destination"),380,"rides")
	var destinations: Array = stage.mobility.stations(i)
	if destinations.is_empty():
		box.add_child(_label(l("Проложите рельсы от этой станции до другой платформы или вокзала.","Connect this station to another station or platform with rails.")))
	for target in destinations:
		box.add_child(_btn(world.bname(target)+"   ·   "+address(target),board.bind(i,target)))


func board(i: int, target: int) -> void:
	close_modals()
	stage.activity.stop()
	stage.mayor.stand()
	stage.planner.select("hand")
	stage.route.clear()
	stage.destination = -1
	world.follow_cat = null
	stage.overview = false
	toast(stage.mobility.board(i,target))


func vehicle(car: Dictionary) -> void:
	sound.play("beep",1.0,-5.0)
	var box := sheet(l("В пути","In transit"),380,"rides")
	var c = car.get("cat")
	if c != null:
		box.add_child(_btn(I18n.cat(c.name),see_cat.bind(c)))
	if car.get("target",-1) >= 0 and world.objs[car.target] != null:
		box.add_child(_btn(world.bname(car.target),locate.bind(car.target)))
	if D.GOODS.has(car.get("cargo")) and not car.get("dropped",false):
		box.add_child(_label("%s   × %d" % [tr(D.GOODS[car.cargo].name),car.get("n",1)]))
	box.add_child(_btn(l("Транспорт мэра","Mayor's transport"),rides))


func outfits(decor: bool, message := "") -> void:
	var box := sheet(l("Обстановка мэрии","City hall furniture") if decor else l("Гардероб мэра","Mayor's outfits"),380,"furnish" if decor else "outfit")
	if stage.rooms.active and not world.unlimited:
		box.add_child(_label(tr("Монетки")+"   ·   "+_fmt(world.coins),16))
	if message != "":
		var warning := _label(message,15)
		warning.add_theme_color_override("font_color",Hud.BERRY)
		box.add_child(warning)
	var looks: Array[Button] = []
	if not decor:
		box.tree_exited.connect(portraits.refresh)
		var fur := OptionButton.new()
		var colors := D.CAT_COLORS.keys()
		for key in colors:
			fur.add_item(tr(D.CAT_COLORS[key].name))
		fur.selected = colors.find(stage.coat)
		fur.item_selected.connect(func(n):
			stage.coat = colors[n]
			stage.mayor.set_coat(stage.coat)
			for j in looks.size():
				looks[j].icon = portraits.portrait(stage.coat,"",false,j))
		box.add_child(fur)
	var names: Array = stage.rooms.FURNITURE if decor else stage.rooms.OUTFITS
	for i in names.size():
		var owned: Array = stage.rooms.furniture if decor else stage.wardrobe
		var price: int = stage.rooms.FURNITURE_PRICES[i] if decor else stage.rooms.CLOTH_PRICES[i]
		var note := l("Купить","Buy")+"   "+str(0 if world.unlimited else price)
		if i in owned:
			note = l("В мэрии","Owned") if decor else l("Надеть","Wear")
		var b := _btn(tr(names[i])+"   ·   "+note,stage.shop.bind(i,decor))
		if decor:
			_button_icon(b,Icons.tool("room_"+Icons.FURNITURE[i]),38)
		else:
			_button_icon(b,portraits.portrait(stage.coat,"",false,i),44)
			looks.append(b)
		if i in owned and decor:
			b.disabled = true
		if not decor and stage.rooms.outfit == i:
			accent(b)
		box.add_child(b)


func music_panel() -> void:
	var box := sheet(l("Радио Котограда","Kotograd radio"),380,"music")
	box.add_child(_btn(l("Выключить музыку","Mute") if sound.audible() else l("Включить музыку","Play"),toggle_radio))
	box.add_child(_volume_slider("music",sound.music_vol))
	for track in sound.TRACKS:
		var b := _btn(tr(track.name),play_track.bind(track.id))
		if sound.track == track.id:
			accent(b)
		box.add_child(b)


func play_track(id: String) -> void:
	sound.choose(id)
	music_panel()


func toggle_radio() -> void:
	if sound.audible():
		sound.set_music(false)
	else:
		sound.enable()
	music_panel()


func night_view() -> void:
	var box := sheet(l("Время суток","Time of day"),380,"clock")
	box.add_child(_label(l("Меняется только освещение. Котики продолжают свои дела.",
		"Only the light changes. The cats carry on with their day."),15))
	for spec in [[-1.0,l("По городским часам","City clock")],[null,l("Зафиксировать сейчас","Lock current time")],
			[6.25,l("Рассвет","Dawn")],[12.0,l("Полдень","Noon")],[18.5,l("Закат","Sunset")],[0.0,l("Ночь","Night")]]:
		box.add_child(_btn(spec[1],func():
			_set_time(world.hour() if spec[0] == null else spec[0])
			close_modals()))


func help() -> void:
	var box := sheet(l("Как играть","How to play"),520,"catalog")
	for pair in [
		["Нажмите на землю, чтобы пройти туда. WASD или стрелки ведут мэра, Shift ускоряет шаг, пробел — прыжок. На телефоне тяните слева внизу.","Tap a tile to walk. Use WASD or arrows, Shift to run and Space to jump. On touch, drag at bottom left."],
		["Нажмите на скамейку, когтеточку или лежанку. Выберите действие для мэра или «Позвать котика». Рядом с предметом нажмите E. Чтобы закончить, нажмите E ещё раз или идите дальше.","Tap a bench, scratching post or cushion. Choose a mayor action or Invite a cat. Press E nearby to use, then press E again or walk away to finish."],
		["Внутри здания нажмите на мебель или выберите «Занятия» (G). E выполняет действие рядом с предметом. Встать можно движением или повторным E. Для выхода нажмите «На улицу».","Inside a building, tap furniture or open Activities (G). Press E near an object to use it. Move or press E again to stop. Tap Outside to leave."],
		["Выбирайте комнату вверху или клавишами 1–4. В «Интерьере» (I) перетащите предмет или выберите его в списке и нажмите на пол. Стрелки двигают мебель, R поворачивает, Z отменяет последний шаг.","Pick a room at the top or press 1–4. In Decorate (I), drag furniture or pick from the list and tap the floor. Arrow keys move, R rotates and Z undoes the last step."],
		["Палитра меняет цвет предмета, стен или пола. «Готово» сохраняет обстановку этой комнаты, Esc отменяет изменения.","Use the swatches to change furniture, walls or flooring. Done saves this room, Esc discards your changes."],
		["Отдаляйте камеру колесом, щипком или кнопкой «−». С высоты можно управлять всем островом. M быстро поднимает камеру или возвращает к мэру.","Zoom out with the wheel, a pinch or the minus button to manage the island from above. M lifts the camera or returns to the mayor."],
		["С высоты двигайте карту клавишами WASD, правой или средней кнопкой мыши, на телефоне — двумя пальцами. Чтобы найти другой квартал, нажмите на мини-карту.","From above, pan with WASD, right or middle drag, or two fingers. Pick a district on the minimap."],
		["B открывает каталог. В стратегии достаточно щёлкнуть по свободной клетке. На телефоне и рядом с мэром выберите место, затем нажмите «Поставить», E или ту же клетку ещё раз.","B opens the catalogue. In strategy view click a free tile to build. On touch or near the mayor select a site, then press Place, E or tap the same tile again."],
		["Улицы, рельсы и рельеф рисуйте протяжкой. Стрелки двигают проект, R поворачивает его. Z отменяет штрих, X выбирает снос, Esc завершает стройку.","Drag roads, rails and land. Arrows move your project, R rotates it. Z undoes a stroke, X removes and Esc puts tools away."],
		["Щёлкните котика, чтобы погладить, нарядить или пойти за ним. У зданий есть карточки с улучшениями и цепочками поставок.","Tap a cat to pet, dress or follow. Inspect buildings for upgrades and supply chains."],
		["G открывает адреса, T — транспорт, K — карты, J — цели, P — музыку. Кнопка скорости переключает паузу и три скорости.","G for the directory, T for rides, K for islands, J for goals, P for music. The speed button cycles through pause and three speeds."]]:
		box.add_child(_label(l(pair[0],pair[1]),15))
	box.add_child(_btn(l("Справочник по городу","City handbook"),handbook))
	box.add_child(_btn(l("Пройти обучение","Start tutorial"),func():
		close_modals()
		tutorial_done = false
		start_tutorial()))


func handbook() -> void:
	if not is_instance_valid(help_modal):
		_build_help()
		var content: Control = help_modal.get_meta("content")
		content.get_child(1).visible = root.size.x > 660
		content.custom_minimum_size.x = minf(610,root.size.x-76)
	open_modal(help_modal)
