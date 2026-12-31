@abstract
extends CanvasLayer
## Диалоги, карточки и настройки города. Оформление и навигацию задаёт интерфейс набережной.

const D = preload("res://scripts/defs.gd")
const Goals = preload("res://scripts/goals.gd")
const I18n = preload("res://scripts/i18n.gd")

const INK := Color("3b2a3a")
const PAPER := Color("fff6ea")
const PAPER2 := Color("ffecd8")
const PINK := Color("ffd1dc")
const GOLD := Color("fff1b0")

var world
var sound
var root: Control
var tab := 0
var chk_unlim: CheckButton
var unlimited := false

var info_panel: PanelContainer
var info_img: TextureRect
var info_name: Label
var info_sub: Label
var info_body: Label
var cat_rows: VBoxContainer       # карточка котика: строки со значками
var _cat_row := {}               # ключ строки -> [строка, надпись]
var info_look: Button            # «Гардероб» — открывает выбор наряда котика
var wardrobe: VBoxContainer      # одежда, аксессуар и его цвет — всё видно сразу
var wardrobe_modal: Control
var wardrobe_tab := "cloth"
var fitting_preview: Control
var fitting_walk := true
var _ward_cat = null             # для какого котика собран гардероб
var _swatches := {}
var info_follow: Button
var info_pet: Button
var info_up: Button
var toasts_box: VBoxContainer
var help_modal: Control
var settings_modal: Control
var opt_res: OptionButton
var opt_scale: OptionButton
var chk_full: CheckButton
var ui_font: SystemFont
var goals_modal: Control
var goals_list: VBoxContainer
var celebrate_modal: Control
var _ev_pos := Vector2.ZERO
var ui_scale := 1.0
var res_idx := 1
var fullscreen := false
const RESOLUTIONS := [Vector2i(1280, 720), Vector2i(1280, 800), Vector2i(1440, 900), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const UI_SCALES := [0.75, 1.0, 1.25, 1.5, 1.75, 2.0, 2.5, 3.0]
var build_hidden := false     # панель построек спрятана — любуемся городом
var zen := false             # режим «Дзен»: без целей, подсказок и новостей
var show_locked := false
var tutorial_done := false     # обучение уже показывали (или его пропустили)
var tut_step := -1             # текущий шаг обучения, -1 — не идёт
var tut_panel: PanelContainer
var tut_label: Label
var _tut_t := 0.0
var _tut_pets := 0
var info_more: Button
var _info_full := false
var _info_tile := -1
var chk_zen: CheckButton
var _web := OS.has_feature("web")
var _js_import_cb  # колбэк JavaScript должен жить, пока открыт выбор файла
var _hud_t := 0.0
var _info_t := 0.0


@abstract func _sb(bg: Color, border := INK, bw := 3, radius := 8, pad := 8.0) -> StyleBoxFlat
@abstract func _cross_tex() -> Texture2D
@abstract func _apply_ui_scale() -> void
@abstract func _setting_row(grid: GridContainer, title: String, ctrl: Control) -> void
@abstract func _portrait(coat: String, key: String, scale_factor: int, female := false) -> Texture2D
@abstract func _guest(coat: String, key: String) -> TextureRect
@abstract func _preview_look(c: Dictionary, key: String) -> void
@abstract func _property_icon(o: Dictionary) -> Texture2D
@abstract func _symbol(key: String) -> Texture2D
@abstract func _row_icons() -> Dictionary
@abstract func _icon(tex: Texture2D, target := 24) -> TextureRect
@abstract func _fit_modal(m: Control) -> void
@abstract func close_modals() -> void
@abstract func open_modal(m: Control) -> void
@abstract func _pet_selected() -> void
@abstract func _update_tutorial(delta: float) -> void
@abstract func finish_tutorial() -> void
@abstract func set_zen(on: bool, announce := true) -> void
@abstract func set_tab(k: int) -> void
@abstract func _update_hud() -> void
@abstract func _on_lang(i: int) -> void
@abstract func _on_track(i: int) -> void
@abstract func _import_text(text: String, _fname: String) -> void


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 16
	# мягкий округлый шрифт; в браузере системных шрифтов нет — там встроенный
	ui_font = SystemFont.new()
	ui_font.font_names = PackedStringArray(["Avenir Next", "Nunito", "Segoe UI", "Helvetica Neue"])
	ui_font.font_weight = 600
	ui_font.hinting = TextServer.HINTING_LIGHT
	ui_font.fallbacks = [ThemeDB.fallback_font]
	t.default_font = ui_font
	t.set_stylebox("panel", "PanelContainer", _sb(PAPER))
	t.set_stylebox("normal", "Button", _sb(PAPER, INK, 3, 8, 8.0))
	t.set_stylebox("hover", "Button", _sb(Color.WHITE, INK, 3, 8, 8.0))
	t.set_stylebox("pressed", "Button", _sb(PINK, INK, 3, 8, 8.0))
	t.set_stylebox("disabled", "Button", _sb(PAPER2, Color(INK, 0.4), 3, 8, 8.0))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(INK, 0.5))
	t.set_color("font_color", "Label", INK)
	var tip := _sb(PAPER, INK, 3, 8, 10.0)
	t.set_stylebox("panel", "TooltipPanel", tip)
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_font_size("font_size", "TooltipLabel", 14)
	var bg := _sb(Color.WHITE, INK, 2, 4, 0.0)
	bg.shadow_size = 0
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("ff8fab")
	fill.set_corner_radius_all(2)
	t.set_stylebox("background", "ProgressBar", bg)
	# полоса прокрутки в стиле игры: светлая дорожка, розовый бегунок
	var track := StyleBoxFlat.new()
	track.bg_color = PAPER2
	track.set_corner_radius_all(4)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color("ff8fab")
	grab.set_corner_radius_all(4)
	grab.border_color = Color(INK, 0.6)
	grab.set_border_width_all(1)
	var grab_h := grab.duplicate()
	grab_h.bg_color = Color("ffb3c6")
	for sb_name in ["HScrollBar", "VScrollBar"]:
		t.set_stylebox("scroll", sb_name, track)
		t.set_stylebox("scroll_focus", sb_name, track)
		t.set_stylebox("grabber", sb_name, grab)
		t.set_stylebox("grabber_highlight", sb_name, grab_h)
		t.set_stylebox("grabber_pressed", sb_name, grab_h)
	t.set_stylebox("fill", "ProgressBar", fill)
	return t


func _btn(text: String, cb: Callable, tip := "", silent := false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	if not silent:
		b.pressed.connect(_click)
	b.pressed.connect(cb)
	return b


## Мягкий щелчок интерфейса.
func _click() -> void:
	sound.play("click", randf_range(0.95, 1.05), -12.0)


func _tool_info(t: String) -> Dictionary:
	return D.DEFS.get(t, D.TOOL_INFO.get(t, {}))


func tool_name(t: String) -> String:
	return tr(_tool_info(t).name)


func _tooltip(t: String) -> String:
	var d := _tool_info(t)
	var s: String = tr(d.name)
	if d.has("terra"):
		s += tr("  ·  бесплатно")
	elif d.has("cost"):
		s += tr("  ·  %d мон.") % d.cost
	s += "\n" + tr(d.desc)
	if t in D.STREET_DECOR:
		s += "\n" + tr("Можно поставить прямо на тротуаре или дорожке.")
	var extra := []
	if d.get("wonder", false):
		extra.append(tr("Достопримечательность — можно построить только одну"))
		extra.append(tr("Туристы: +%s мон./с") % str(d.tourism))
	if d.get("size", 1) == 2:
		extra.append(tr("Размер: 2×2"))
	if d.has("cap"):
		extra.append(tr("Жильцов: %d") % d.cap)
	if d.has("jobs"):
		extra.append(tr("Рабочих мест: %d (%s)") % [d.jobs, tr(D.PROFESSIONS[d.job]).to_lower()])
	if d.has("food"):
		extra.append(tr("Даёт еду"))
	if d.has("happy"):
		extra.append(tr("Радость +%d в радиусе %d") % [d.happy, d.radius])
	if d.has("service"):
		extra.append(tr("Уют района +%d (радиус %d)") % [d.service, d.sradius])
	if d.has("shop"):
		extra.append(tr("Приносит монетки"))
	if d.has("vehicle"):
		extra.append(tr("Служебная машина (нужна дорога)"))
	if D.MAKES.has(t):
		var mk: Array = D.MAKES[t]
		if (mk[1] as Array).is_empty():
			extra.append(tr("Производит: %s") % tr(D.GOODS[mk[0]].name).to_lower())
		else:
			extra.append(tr("Перерабатывает: %s → %s") % [_goods_list(mk[1]), tr(D.GOODS[mk[0]].name).to_lower()])
	if D.USES.has(t):
		extra.append(tr("Ждёт товары: %s") % _goods_list(D.USES[t]))
	if d.has("build"):
		extra.append(tr("Стройка: %d с") % int(d.build))
	if not D.ups(t).is_empty():
		extra.append(tr("Можно улучшить до уровня %d") % (D.ups(t).size() + 1))
	if d.get("need_high", false):
		extra.append(tr("Только на холмах и в горах"))
	if d.has("store_coins"):
		extra.append(tr("Хранилище монет +%d") % d.store_coins)
	if d.has("store_food"):
		extra.append(tr("Хранилище еды +%d") % d.store_food)
	if d.has("tourism") and not d.get("wonder", false):
		extra.append(tr("Туристы: +%s мон./с") % str(d.tourism))
	if d.get("unlock", 0) > 0:
		extra.append(tr("Открывается при %d котиках") % d.unlock)
	if extra.size() > 0:
		s += "\n\n" + "\n".join(extra)
	return s


## Постройки вкладки, которые видны в меню (закрытые — только если включена настройка).
func _visible_tools(k: int) -> Array:
	var all: Array = D.TABS[k].tools
	if show_locked or world.unlimited:
		return all
	return all.filter(func(t): return world.max_cats >= int(D.DEFS.get(t, {}).get("unlock", 0)))


func _on_show_locked(on: bool) -> void:
	show_locked = on
	_save_settings()
	set_tab(tab)


## В городе открылись новые постройки — обновляем меню.
func on_unlocked() -> void:
	if not show_locked:
		set_tab(tab)


func _build_info() -> void:
	info_panel = PanelContainer.new()
	info_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	info_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	info_panel.offset_top = 64
	info_panel.offset_right = -10
	info_panel.custom_minimum_size = Vector2(300, 0)
	info_panel.visible = false
	root.add_child(info_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	info_panel.add_child(vb)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	vb.add_child(head)
	info_img = TextureRect.new()
	info_img.custom_minimum_size = Vector2(56, 56)
	info_img.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	head.add_child(info_img)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(names)
	info_name = Label.new()
	info_name.add_theme_font_size_override("font_size", 20)
	names.add_child(info_name)
	info_sub = Label.new()
	info_sub.add_theme_font_size_override("font_size", 13)
	info_sub.add_theme_color_override("font_color", Color(INK, 0.7))
	info_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	names.add_child(info_sub)
	var close := _btn("", func(): world.info_target = null)
	close.icon = _cross_tex()
	close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	head.add_child(close)
	info_body = Label.new()
	info_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_body.custom_minimum_size = Vector2(266, 0)
	info_body.add_theme_font_size_override("font_size", 14)
	vb.add_child(info_body)
	cat_rows = VBoxContainer.new()
	cat_rows.add_theme_constant_override("separation", 2)
	vb.add_child(cat_rows)
	var row_icons := _row_icons()
	for key in row_icons:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var box := CenterContainer.new()
		box.custom_minimum_size = Vector2(24, 20)
		box.add_child(_icon(row_icons[key], 18))
		row.add_child(box)
		var lb := Label.new()
		lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lb.custom_minimum_size = Vector2(330, 0)
		lb.add_theme_font_size_override("font_size", 14)
		row.add_child(lb)
		cat_rows.add_child(row)
		_cat_row[key] = [row, lb]
	info_more = _btn("Подробнее", _toggle_info_more)
	info_more.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	info_more.add_theme_font_size_override("font_size", 13)
	vb.add_child(info_more)
	info_pet = _btn("Погладить", _pet_selected)
	vb.add_child(info_pet)
	info_follow = _btn("Пойти рядом", _toggle_follow)
	vb.add_child(info_follow)
	info_look = _btn("Гардероб", _toggle_wardrobe, "Нарядить котика: одежда, бантик, шляпка, очки…")
	info_look.toggle_mode = true
	vb.add_child(info_look)
	wardrobe = VBoxContainer.new()
	wardrobe.add_theme_constant_override("separation", 4)
	wardrobe.visible = false
	wardrobe_modal = _modal(wardrobe)
	info_up = _btn("Улучшить", _upgrade_selected, "Улучшенное здание вмещает больше котиков, даёт больше монет и радости")
	info_up.add_theme_stylebox_override("normal", _sb(GOLD, INK, 3, 8, 8.0))
	vb.add_child(info_up)


## Короткая карточка здания: 2–4 строки самого главного.
func _short_lines(o: Dictionary, d: Dictionary) -> Array:
	var i: int = o.i
	var out: Array = []
	if o.t == "road":
		return [tr(d.desc), tr("Машины можно оставлять у обочины. Парковка рядом освободит место на улице.")]
	if o.build > 0.0:
		return [tr(d.desc)]
	if d.get("wonder", false):
		out.append(tr("Туристы приносят +%s мон./с") % str(d.tourism))
	var bits: Array = []
	if d.has("cap"):
		bits.append(tr("Жильцы: %d/%d") % [world.residents.get(i, []).size(), world.stat(o, "cap")])
		bits.append(tr("Уют: %d%%") % int(world.stats.house_happy.get(i, 0.0)))
	if d.has("jobs"):
		bits.append(tr("Работники: %d/%d") % [world.workers.get(i, []).size(), world.stat(o, "jobs")])
	if d.has("parking"):
		bits.append(tr("Машин: %d/%d") % [world.lot_count.get(i, 0), int(world.stat(o, "parking"))])
	if not bits.is_empty():
		out.append("  ·  ".join(bits))
	if D.MAKES.has(o.t):
		out.append(tr("Производит: %s — готово %d") % [tr(D.GOODS[D.MAKES[o.t][0]].name).to_lower(), int(o.get("out", 0.0))])
	var uses: Array = D.USES.get(o.t, [])
	if not uses.is_empty():
		var parts: Array = []
		var have := 0
		for g in uses:
			var v: float = world.economy.stock_of(o, g)
			if v > 0.0:
				have += 1
				parts.append("%s %d" % [tr(D.GOODS[g].name), ceili(v)])
			else:
				parts.append(tr("%s нет") % tr(D.GOODS[g].name))
		out.append(tr("Товары: %s") % "  ·  ".join(parts) + (tr("  (+%d%%)") % int(60.0 * have / uses.size()) if have > 0 else ""))
	if d.has("happy") and out.size() < 3:
		out.append(tr("Радость: +%d домам в радиусе %d") % [int(world.stat(o, "happy")), d.radius])
	if d.has("service") and out.size() < 3:
		out.append(tr("Уют района: +%d в радиусе %d") % [int(world.stat(o, "service")), d.sradius])
	# одна главная подсказка, если что-то мешает
	if (d.has("jobs") or d.has("parking") or D.MAKES.has(o.t)) and world.paths.access_roads(i).is_empty() and not d.has("need_water"):
		out.append(tr("Подведите дорогу рядом."))
	elif d.has("jobs") and world.workers.get(i, []).is_empty():
		out.append(tr("Ждём сотрудников — нужны новые жители."))
	if out.is_empty():
		out.append(tr(d.desc))
	return out


func _toggle_info_more() -> void:
	_info_full = not _info_full
	_info_t = 1.0


func _toggle_follow() -> void:
	if world.info_target != null and world.info_target.has("cat"):
		var cat = world.info_target.cat
		world.follow_cat = null if is_same(world.follow_cat, cat) else cat
		_render_info()


func _set_row(key: String, text: String) -> void:
	_cat_row[key][0].visible = text != ""
	_cat_row[key][1].text = text


func _toggle_wardrobe() -> void:
	if wardrobe.visible:
		close_modals()
		return
	if world.info_target == null or not world.info_target.has("cat"):
		return
	open_modal(wardrobe_modal)
	wardrobe_tab = "cloth"
	wardrobe.visible = true
	info_look.set_pressed_no_signal(true)
	_fill_wardrobe(world.info_target.cat)


## Гардероб котика: кружки цвета одежды, портреты с каждым аксессуаром, кружки цвета аксессуара.
## Нажал — котик сразу так выглядит; выбранное подсвечено.
func _fill_wardrobe(c: Dictionary) -> void:
	_ward_cat = c
	for ch in wardrobe.get_children():
		wardrobe.remove_child(ch)
		ch.queue_free()
	var width := clampf(root.size.x - 80, 265, 800)
	wardrobe.custom_minimum_size.x = width
	wardrobe.add_theme_constant_override("separation", 10)
	var heading := HBoxContainer.new()
	wardrobe.add_child(heading)
	var title := _label(tr("Гардероб") + " · " + I18n.cat(c.name), 23, false)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	heading.add_child(_btn(tr("Готово"), close_modals))
	fitting_preview = Control.new()
	fitting_preview.custom_minimum_size.y = 152
	fitting_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fitting_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var key: String = world.cats_ai.own_outfit_key(c)
	_preview_look(c,key)
	wardrobe.add_child(fitting_preview)
	var walk := _btn(tr("Пройтись"), _toggle_fitting_walk)
	walk.toggle_mode = true
	walk.set_pressed_no_signal(fitting_walk)
	wardrobe.add_child(walk)
	var tabs := HBoxContainer.new()
	wardrobe.add_child(tabs)
	var sections := {"cloth": "Одежда", "acc": "Аксессуар"}
	for id in sections:
		var tab := _btn(tr(sections[id]), _show_wardrobe_tab.bind(c, id))
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.toggle_mode = true
		tab.set_pressed_no_signal(wardrobe_tab == id)
		tabs.add_child(tab)
	var grid := GridContainer.new()
	grid.columns = clampi(int(width / 150), 2, 5)
	wardrobe.add_child(grid)
	var ccol: String = c.get("cloth_col", D.CLOTH_COLORS[int(c.casual) % D.CLOTH_COLORS.size()])
	var acol: String = c.get("acc_col", D.ACC_COLORS[0])
	var items: Array = D.CLOTHES.keys().filter(func(style): return D.can_wear(c.sex, style)) if wardrobe_tab == "cloth" else [""] + D.ACCESSORIES.keys()
	for id in items:
		var candidate: String
		var label: String
		var selected: bool
		match wardrobe_tab:
			"cloth":
				candidate = "wear:%s:%s" % [id, ccol] + world.cats_ai._acc_tail(c)
				label = tr(D.CLOTHES[id].name)
				selected = id == c.get("cloth", "")
			"acc":
				candidate = world.cats_ai.own_base_key(c)
				if id != "":
					candidate += "+%s:%s" % [id, acol]
				label = tr("Без аксессуара") if id == "" else tr(D.ACCESSORIES[id].name)
				selected = id == c.get("acc", "")
		var portrait := _portrait(c.color,candidate,4,c.sex == "female")
		var card := _look_btn(portrait, selected, c, wardrobe_tab, id, label)
		card.text = label
		card.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		card.custom_minimum_size = Vector2(floorf((width - (grid.columns - 1) * 6) / grid.columns), 98)
		card.add_theme_font_size_override("font_size", 16)
		grid.add_child(card)
	if wardrobe_tab == "cloth" or (wardrobe_tab == "acc" and c.get("acc", "") != ""):
		wardrobe.add_child(_label(tr("Цвет одежды") if wardrobe_tab == "cloth" else tr("Цвет аксессуара"), 17, false))
		var palette := GridContainer.new()
		palette.columns = maxi(4, int(width / 48))
		wardrobe.add_child(palette)
		for color in (D.CLOTH_COLORS if wardrobe_tab == "cloth" else D.ACC_COLORS):
			var swatch := _look_btn(_swatch(color), color == (ccol if wardrobe_tab == "cloth" else acol), c, "cloth_col" if wardrobe_tab == "cloth" else "color", color, "")
			swatch.custom_minimum_size = Vector2(42, 40)
			palette.add_child(swatch)
	_fit_modal(wardrobe_modal)


func _show_wardrobe_tab(c: Dictionary, id: String) -> void:
	wardrobe_tab = id
	_fill_wardrobe(c)


func _toggle_fitting_walk() -> void:
	fitting_walk = not fitting_walk
	fitting_preview.queue_redraw()


func _look_btn(tex: Texture2D, chosen: bool, c: Dictionary, what: String, value, tip: String) -> Button:
	var b := _btn("", func(): _pick_look(c, what, value), tip)
	b.icon = tex
	b.add_theme_stylebox_override("normal", _sb(PINK, INK, 3, 6, 3.0) if chosen else _sb(PAPER, Color(INK, 0.25), 2, 6, 3.0))
	return b


func _pick_look(c: Dictionary, what: String, value) -> void:
	world.cats_ai.set_look(c, what, value)
	_fill_wardrobe(c)
	_render_info()


## Кружок цвета для гардероба.
func _swatch(hex: String) -> Texture2D:
	if not _swatches.has(hex):
		var img := Image.create_empty(28, 28, false, Image.FORMAT_RGBA8)
		for y in 28:
			for x in 28:
				var d := Vector2(x - 13.5, y - 13.5).length()
				if d <= 13.2:
					img.set_pixel(x, y, INK if d > 10.4 else Color(hex))
		_swatches[hex] = ImageTexture.create_from_image(img)
	return _swatches[hex]


func _upgrade_selected() -> void:
	var it = world.info_target
	if it == null or not it.has("tile"):
		return
	if not world.upgrade(it.tile):
		toast(tr("Не хватает монеток для улучшения"))
	_info_t = 1.0


func _render_info() -> void:
	var it = world.info_target
	if it == null:
		if wardrobe.visible:
			close_modals()
		info_panel.visible = false
		return
	var lines := []
	if it.has("cat"):
		var c: Dictionary = it.cat
		if not world.cats.has(c):
			if wardrobe.visible:
				close_modals()
			world.info_target = null
			info_panel.visible = false
			return
		# в открытом гардеробе — свой наряд котика, иначе то, что он носит сейчас (может быть форма)
		var look: String = world.cats_ai.own_outfit_key(c) if wardrobe.visible else world.cats_ai.outfit_key(c)
		info_img.texture = _portrait(c.color,look,3,c.sex == "female")
		info_name.text = I18n.cat(c.name)
		info_sub.text = tr("%s · Окрас: %s · %s") % [tr("Кошка") if c.sex == "female" else tr("Кот"), tr(D.CAT_COLORS[c.color].name), world.cats_ai.profession(c)]
		_set_row("now", tr("Сейчас: ") + world.cats_ai.activity_text(c))
		var wish: String = world.social.wish_text(c)
		_set_row("wish", tr("Мечтает: ") + wish if wish != "" else "")
		_set_row("traits", tr("Характер: ") + world.social.traits_text(c))
		_set_row("job", tr("Работа: ") + world.bname(c.job) if c.job >= 0 else "")
		_set_row("home", tr("Дом: ") + (world.bname(c.home) if c.home >= 0 else tr("пока нет — ждёт новое жильё")))
		var car_txt := tr("ходит пешком")
		if c.car != "":
			if c.state == "drive":
				car_txt = tr("за рулём")
			elif c.car_lot >= 0:
				car_txt = tr("на парковке «%s»") % world.bname(c.car_lot)
			elif c.car_tile >= 0:
				car_txt = tr("стоит прямо на дороге")
			else:
				car_txt = tr("в гараже дома")
		_set_row("car", tr("Машина: ") + car_txt)
		var best := []
		var others := []
		for f in world.social.friends_of(c):
			(best if world.social.is_best(c, f) else others).append(I18n.cat(f.name))
		_set_row("best", tr("Лучшие друзья: ") + ", ".join(best.slice(0, 4)) if best.size() > 0 else "")
		_set_row("friends", tr("Друзья: ") + ", ".join(others.slice(0, 4)) + ("…" if others.size() > 4 else "") if others.size() > 0 else "")
		var hv: float = world.stats.house_happy.get(c.home, 50.0) - (25.0 if world.economy.hungry else 0.0)
		_set_row("mood", tr("Настроение: ") + _mood(hv))
		_set_row("food", tr("Проголодался. Еду привозят с причала или из пекарни.") if world.economy.hungry else "")
		cat_rows.visible = not wardrobe.visible
		info_pet.visible = not wardrobe.visible
		info_follow.visible = not wardrobe.visible
		info_follow.text = tr("Закончить прогулку") if is_same(world.follow_cat, c) else tr("Пойти рядом")
		info_look.visible = true
		if wardrobe.visible and not is_same(_ward_cat, c):
			_fill_wardrobe(c)
		if wardrobe.visible and c.job >= 0 and world.cats_ai.outfit_key(c) != world.cats_ai.own_outfit_key(c):
			lines.append(tr("Сейчас на работе в форме — наряд наденет после смены."))
		info_up.visible = false
		info_more.visible = false
	else:
		var i: int = it.tile
		var o = world.objs[i]
		if o == null or o.i != i:
			world.info_target = null
			info_panel.visible = false
			return
		var d := _tool_info(o.t)
		if i != _info_tile:
			_info_tile = i
			_info_full = false
		info_img.texture = _property_icon(o)
		info_name.text = tr(d.name)
		var lvl := int(o.get("lvl", 1))
		var maxl: int = D.ups(o.t).size() + 1
		info_sub.text = tr("Строится… %d%%") % int((1.0 - o.build / d.build) * 100.0) if o.build > 0.0 else (tr("Достопримечательность") if d.get("wonder", false) else (tr("Уровень %d из %d") % [lvl, maxl] if maxl > 1 else ""))
		if d.get("wonder", false) and o.build <= 0.0:
			lines.append(tr("Туристы приносят +%s мон./с") % str(d.tourism))
		lines.append(tr(d.desc))
		if d.has("cap") and o.build <= 0.0:
			var res: Array = world.residents.get(i, [])
			lines.append("")
			lines.append(tr("Жильцы: %d/%d") % [res.size(), world.stat(o, "cap")])
			for c in res:
				lines.append("  • %s — %s" % [I18n.cat(c.name), world.cats_ai.profession(c).to_lower()])
			if res.is_empty():
				lines.append(tr("  Скоро сюда кто-нибудь переедет…"))
			var hh: float = world.stats.house_happy.get(i, 0.0)
			lines.append(tr("Уют: %d%%") % int(hh))
			if not world.paths.home_roads(i).is_empty():
				lines.append(tr("Дорога рядом — жители ездят на машинах."))
			elif not world.paths.access_roads(i).is_empty():
				lines.append(tr("До дороги пара шагов — жители доходят до машины пешком."))
			else:
				lines.append(tr("Дорога далеко — жители ходят пешком."))
			if hh < 60.0:
				lines.append(tr("Совет: дорога, клумбы и городские службы рядом делают дом уютнее."))
		if d.has("jobs") and o.build <= 0.0:
			var ws: Array = world.workers.get(i, [])
			lines.append("")
			lines.append(tr("Работники: %d/%d (%s)") % [ws.size(), world.stat(o, "jobs"), tr(D.PROFESSIONS[d.job]).to_lower()])
			for c in ws:
				lines.append("  • %s%s" % [I18n.cat(c.name), tr(" — на месте") if c.state == "in" and c.at == i else ""])
			if ws.is_empty():
				lines.append(tr("  Ждём сотрудников — нужны новые жители."))
			if d.has("vehicle") and world.paths.roads_around(i).is_empty():
				lines.append(tr("Подведите дорогу, чтобы выезжала служебная машина."))
		if o.build <= 0.0:
			lines.append_array(_chain_lines(o))
		if d.has("parking") and o.build <= 0.0:
			lines.append("")
			lines.append(tr("Машин: %d/%d") % [world.lot_count.get(i, 0), int(world.stat(o, "parking"))])
			if world.paths.roads_around(i).is_empty():
				lines.append(tr("Подведите дорогу — иначе сюда не заехать."))
		if d.has("happy"):
			lines.append(tr("Радость: +%d домам в радиусе %d") % [int(world.stat(o, "happy")), d.radius])
		if d.has("service"):
			lines.append(tr("Уют района: +%d в радиусе %d") % [int(world.stat(o, "service")), d.sradius])
		if d.has("store_coins"):
			lines.append(tr("Хранилище монет: +%d") % int(world.stat(o, "store_coins")))
		if d.has("store_food"):
			lines.append(tr("Хранилище еды: +%d") % int(world.stat(o, "store_food")))
		info_pet.visible = false
		info_follow.visible = false
		info_look.visible = false
		cat_rows.visible = false
		if wardrobe.visible:
			close_modals()
		info_look.set_pressed_no_signal(false)
		# коротко по умолчанию, всё остальное — по кнопке «Подробнее»
		var short := _short_lines(o, d)
		info_more.visible = o.build <= 0.0
		info_more.text = tr("Свернуть") if _info_full else tr("Подробнее")
		if not _info_full:
			lines = short
		if world.patios.has(i):
			lines.append(tr("Терраса с домино · +2 к уюту рядом") if o.t == "domino" else tr("Читальный уголок · +2 к уюту рядом"))
		var uc: int = world.upgrade_cost(i) if o.build <= 0.0 else -1
		info_up.visible = uc >= 0
		if uc >= 0:
			info_up.text = (tr("Улучшить до уровня %d") % (int(o.get("lvl", 1)) + 1)) if world.unlimited else tr("Улучшить до уровня %d — %s") % [int(o.get("lvl", 1)) + 1, tr("%d мон.") % uc]
			info_up.disabled = world.coins < uc and not world.unlimited
	info_body.text = "\n".join(lines)
	info_body.visible = not lines.is_empty()
	info_panel.custom_minimum_size.x = 380.0 if it.has("cat") else 300.0
	info_panel.visible = true


func _goods_list(gs: Array) -> String:
	var names: Array = []
	for g in gs:
		names.append(tr(D.GOODS[g].name).to_lower())
	return ", ".join(names)


## Кто производит товар (для подсказок «откуда привезти»).
func _maker_of(g: String) -> String:
	for t in D.MAKES:
		if D.MAKES[t][0] == g:
			return tr(D.DEFS[t].name)
	return "—"


## Строки о производстве, сырье и поставках в карточке здания.
func _chain_lines(o: Dictionary) -> Array:
	var out: Array = []
	var d := D.def(o.t)
	if D.MAKES.has(o.t):
		var mk: Array = D.MAKES[o.t]
		out.append("")
		out.append(tr("Производит: %s — готово к отправке %d из %d") % [tr(D.GOODS[mk[0]].name).to_lower(), int(o.get("out", 0.0)), int(world.economy.OUT_CAP)])
		var waiting: Array = []
		for g in mk[1]:
			var v: float = world.economy.stock_of(o, g)
			out.append(tr("  Сырьё: %s — %d") % [tr(D.GOODS[g].name).to_lower(), int(v)])
			if v < 0.5:
				waiting.append(g)
		if not waiting.is_empty():
			for g in waiting:
				out.append(tr("  Ждёт сырьё: %s привезут грузовики от «%s»") % [tr(D.GOODS[g].name).to_lower(), _maker_of(g)])
		elif not (mk[1] as Array).is_empty() and o.get("busy", false):
			out.append(tr("  Работает на полную: доход +50%"))
		if world.workers.get(o.i, []).is_empty():
			out.append(tr("  Без работников производство стоит."))
		elif world.paths.access_roads(o.i).is_empty():
			out.append(tr("  Подведите дорогу — грузовикам не выехать."))
	var uses: Array = D.USES.get(o.t, [])
	if not uses.is_empty():
		out.append("")
		var parts: Array = []
		var have := 0
		var missing: Array = []
		for g in uses:
			var v: float = world.economy.stock_of(o, g)
			if v > 0.0:
				have += 1
				parts.append("%s %d" % [tr(D.GOODS[g].name), ceili(v)])
			else:
				parts.append(tr("%s нет") % tr(D.GOODS[g].name))
				missing.append(g)
		out.append(tr("Товары: %s") % "  ·  ".join(parts))
		if have > 0:
			out.append(tr("  С товарами доход выше: +%d%%") % int(60.0 * have / uses.size()))
		for g in missing:
			out.append(tr("  Нужно: %s — от «%s»") % [tr(D.GOODS[g].name).to_lower(), _maker_of(g)])
	if d.get("depot", false):
		out.append("")
		var parts: Array = []
		for g in o.get("stock", {}):
			if o.stock[g] >= 1.0:
				parts.append("%s %d" % [tr(D.GOODS[g].name), int(o.stock[g])])
		out.append(tr("На складе: %s") % (", ".join(parts) if not parts.is_empty() else tr("пусто")))
	if d.get("export", false):
		out.append("")
		out.append(tr("Продано на экспорт: %d") % world.exported)
	return out


func _mood(v: float) -> String:
	if v >= 85.0:
		return tr("на седьмом небе")
	if v >= 65.0:
		return tr("счастливое")
	if v >= 45.0:
		return tr("спокойное")
	if v >= 25.0:
		return tr("скучает")
	return tr("грустное")


func _build_tutorial() -> void:
	tut_panel = PanelContainer.new()
	tut_panel.add_theme_stylebox_override("panel", _sb(PINK, INK, 3, 10, 12.0))
	tut_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	tut_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tut_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tut_panel.visible = false
	root.add_child(tut_panel)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	tut_panel.add_child(hb)
	hb.add_child(_icon(_symbol("paw"), 20))
	tut_label = Label.new()
	tut_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tut_label.custom_minimum_size = Vector2(300, 0)
	tut_label.add_theme_font_size_override("font_size", 15)
	tut_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(tut_label)
	var skip := _btn("", finish_tutorial, "Пропустить подсказки")
	skip.icon = _cross_tex()
	skip.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	hb.add_child(skip)


## Новый город: если подсказки ещё не показывали — начинаем.
func start_tutorial() -> void:
	if tutorial_done:
		return
	tut_step = 0
	_tut_t = 0.0


func _tut_next() -> void:
	tut_step += 1
	_tut_t = 0.0
	sound.play("chime", 1.2, -10.0)


func _build_toasts() -> void:
	toasts_box = VBoxContainer.new()
	toasts_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toasts_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toasts_box.offset_top = 64
	toasts_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	toasts_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toasts_box)


## news — городские новости и цели: в режиме «Дзен» их не показываем.
func toast(msg: String, gold := false, news := false) -> void:
	if toasts_box == null or (news and zen):
		return
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if gold:
		p.add_theme_stylebox_override("panel", _sb(GOLD))
	var l := Label.new()
	l.text = msg
	p.add_child(l)
	toasts_box.add_child(p)
	while toasts_box.get_child_count() > 4:
		var old := toasts_box.get_child(0)
		toasts_box.remove_child(old)
		old.queue_free()
	var tw := p.create_tween()
	tw.tween_interval(3.6)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)


# ---------- окна ----------

func _modal(content: Control) -> Control:
	var m := ColorRect.new()
	m.color = Color(0.157, 0.098, 0.196, 0.45)
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_STOP
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_child(cc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _sb(PAPER, INK, 3, 10, 20.0))
	cc.add_child(p)
	# прокрутка — если окно выше экрана (большой масштаб интерфейса)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sc)
	sc.add_child(content)
	m.set_meta("scroll", sc)
	m.set_meta("content", content)
	m.visible = false
	root.add_child(m)
	return m


func _label(text: String, size := 16, wrap := true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(560, 0)
	return l


func _build_help() -> void:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	vb.add_child(_label("Добро пожаловать в Котоград!", 26, false))
	var cats := HBoxContainer.new()
	cats.alignment = BoxContainer.ALIGNMENT_CENTER
	cats.add_theme_constant_override("separation", 18)
	for pair in [["ginger", "builder"], ["gray", "developer"], ["white", "doctor"], ["calico", "blogger"], ["black", "police"], ["cream", "actor"], ["tabby", "surfer"], ["siamese", "lifeguard"]]:
		cats.add_child(_guest(pair[0], pair[1]))
	vb.add_child(cats)
	vb.add_child(_label("На солнечном калифорнийском побережье всегда хорошая погода. Постройте настоящий город, где котики живут, работают и отдыхают!"))
	# каждая строка — отдельная подпись: так она сама переводится при смене языка
	var bl := VBoxContainer.new()
	bl.add_theme_constant_override("separation", 2)
	for line in [
		"• Рельеф — начинаем на небольшом островке. Насыпайте землю и песок, а инструментом «Вода» убирайте сушу. Это бесплатно!",
		"• Жильё — домики, коттеджи, виллы и многоэтажки. Сколько мест в домах — столько котиков в городе.",
		"• Работа и бизнес — котики сами устраиваются на работу и надевают форму: блогеры, разработчики в худи, актёры, серферы, строители в касках…",
		"• Город — мэрия, школа, больница, полиция, почта. Делают районы уютнее, а их машины разъезжают по улицам.",
		"• Проведите улицу вдоль домов. Тротуары появятся вместе с ней. Для прогулки через парк можно проложить отдельную дорожку.",
		"• Магистраль — по 2 полосы в каждую сторону: быстро и с обгонами. Здания к ней не подключаются: подведите обычную дорогу вплотную — на стыке появится съезд с зелёным указателем.",
		"• Перекрёстки — где сходятся 3–4 дороги, сами появляются светофоры и пешеходные зебры: машины ждут зелёного, а котики переходят по зебре.",
		"• Поезда — проложите рельсы и поставьте вплотную к ним вокзал или платформу (минимум две). Поезд будет ходить сам, а котики — ездить в другие районы. Рельсы через дорогу — переезд со шлагбаумом.",
		"• Аэропорты — если их хотя бы два, котики летают между ними. Удобно для дальних островов.",
		"• Холмы и горы — дома с видом уютнее, а особняки строятся только наверху.",
		"• Улучшения — нажмите на здание: многие можно улучшить до 3 уровня — здание станет выше и наряднее.",
		"• Лимиты — монеты и еда копятся до предела хранилищ: банки, склады и супермаркеты поднимают его.",
		"• Котики оставляют машины на парковке или у обочины. Парковка рядом оставляет больше места для движения.",
		"• Еда — рыбные причалы и пекарни. Отдых и природа — пляжи, пальмы, зонтики, фонтаны и знак KOTOWOOD.",
		"• Достопримечательности Лос-Анджелеса: обсерватория, пирс с колесом обозрения, стадион… Каждая строится один раз и привлекает туристов.",
		"• Если снести дом, котики не пропадут: погуляют и переедут, как только появится новое жильё.",
		"• Цели — слева сверху текущее задание, за каждое дают монетки. Все задания и достижения — кнопка «Цели».",
		"• События — иногда в городе праздник: фестиваль на пляже, ярмарка, премьера, салют. Гости приходят сами, а котики становятся счастливее.",
	]:
		bl.add_child(_label(line, 15))
	vb.add_child(bl)
	var start := _btn("Мяу, начинаем!", func(): close_modals())
	start.add_theme_font_size_override("font_size", 20)
	start.add_theme_stylebox_override("normal", _sb(PINK, INK, 3, 8, 14.0))
	start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(start)
	help_modal = _modal(vb)


func _build_settings() -> void:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	vb.add_child(_label("Настройки", 24, false))
	var grid := GridContainer.new()
	var opt_lang := OptionButton.new()
	opt_lang.focus_mode = Control.FOCUS_NONE
	opt_lang.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for lg in I18n.LANGS:
		opt_lang.add_item(lg[1])
		if lg[0] == I18n.lang():
			opt_lang.selected = opt_lang.item_count - 1
	opt_lang.item_selected.connect(_on_lang)
	_setting_row(grid, "Язык · Language", opt_lang)
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 10)
	vb.add_child(grid)
	opt_res = OptionButton.new()
	opt_res.focus_mode = Control.FOCUS_NONE
	for r in RESOLUTIONS:
		opt_res.add_item("%d × %d" % [r.x, r.y])
	opt_res.selected = res_idx
	opt_res.item_selected.connect(_on_res)
	if not _web:  # в браузере игра занимает всю вкладку
		_setting_row(grid, "Разрешение окна", opt_res)
	chk_full = CheckButton.new()
	chk_full.focus_mode = Control.FOCUS_NONE
	chk_full.text = "Во весь экран"
	chk_full.button_pressed = fullscreen
	chk_full.toggled.connect(_on_full)
	_setting_row(grid, "Экран", chk_full)
	opt_scale = OptionButton.new()
	opt_scale.focus_mode = Control.FOCUS_NONE
	for k in UI_SCALES:
		opt_scale.add_item("%d%%" % int(k * 100))
	opt_scale.selected = maxi(0, UI_SCALES.find(ui_scale))
	opt_scale.item_selected.connect(_on_scale)
	_setting_row(grid, "Масштаб интерфейса", opt_scale)
	_setting_row(grid, "Музыка", _volume_slider("music", sound.music_vol))
	var opt_track := OptionButton.new()
	opt_track.focus_mode = Control.FOCUS_NONE
	for tk in sound.TRACKS:
		opt_track.add_item(tk.name)
		if tk.id == sound.track:
			opt_track.selected = opt_track.item_count - 1
	opt_track.item_selected.connect(_on_track)
	_setting_row(grid, "Трек", opt_track)
	_setting_row(grid, "Звуки", _volume_slider("sfx", sound.sfx_vol))
	_setting_row(grid, "Окружение", _volume_slider("amb", sound.amb_vol))
	chk_unlim = CheckButton.new()
	chk_unlim.focus_mode = Control.FOCUS_NONE
	chk_unlim.text = "Неограниченные ресурсы"
	chk_unlim.tooltip_text = "Строить и улучшать всё бесплатно, без ожидания котиков. Котики всё равно переезжают постепенно."
	chk_unlim.button_pressed = unlimited
	chk_unlim.toggled.connect(_on_unlim)
	_setting_row(grid, "Режим игры", chk_unlim)
	chk_zen = CheckButton.new()
	chk_zen.focus_mode = Control.FOCUS_NONE
	chk_zen.text = "Режим «Дзен»"
	chk_zen.tooltip_text = "Только город, музыка и стройка: без целей, подсказок, новостей, гудков и надписей над котиками и машинами. Цели всё равно засчитываются тихо."
	chk_zen.button_pressed = zen
	chk_zen.toggled.connect(set_zen)
	_setting_row(grid, "", chk_zen)
	var chk_locked := CheckButton.new()
	chk_locked.focus_mode = Control.FOCUS_NONE
	chk_locked.text = "Показывать закрытые постройки"
	chk_locked.tooltip_text = "Выключено: в меню только то, что уже можно построить, а новое появляется по мере роста города. Включено: видно всё, закрытое — бледным."
	chk_locked.button_pressed = show_locked
	chk_locked.toggled.connect(_on_show_locked)
	_setting_row(grid, "", chk_locked)
	var hint_lbl := _label("Масштаб карты — колёсико мыши, клавиши − и + или два пальца на телефоне.", 13, false)
	hint_lbl.add_theme_color_override("font_color", Color(INK, 0.7))
	vb.add_child(hint_lbl)
	vb.add_child(_label("Сохранения", 18, false))
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 10)
	srow.add_child(_btn("Экспорт в файл…", _on_export, "Сохранить город в файл .json — например, чтобы перенести на другой компьютер"))
	srow.add_child(_btn("Импорт из файла…", _on_import, "Загрузить город из файла .json. Текущий город будет заменён."))
	vb.add_child(srow)
	var done := _btn("Готово", func(): close_modals())
	done.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(done)
	settings_modal = _modal(vb)


func _file_dialog(mode: int) -> FileDialog:
	var fd := FileDialog.new()
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.file_mode = mode
	fd.filters = PackedStringArray([tr("*.json ; Сохранение Котограда")])
	fd.use_native_dialog = true
	fd.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	add_child(fd)
	fd.canceled.connect(fd.queue_free)
	return fd


func _on_export() -> void:
	if _web:
		world.saves.save_game()
		var name := "kotograd_den%d_%s.json" % [world.day, Time.get_date_string_from_system()]
		JavaScriptBridge.download_buffer(world.saves.serialize().to_utf8_buffer(), name, "application/json")
		toast(tr("Город скачан: ") + name, true)
		return
	var fd := _file_dialog(FileDialog.FILE_MODE_SAVE_FILE)
	var date := Time.get_date_string_from_system()
	fd.current_file = "kotograd_den%d_%s.json" % [world.day, date]
	fd.file_selected.connect(_export_to)
	fd.popup_centered(Vector2i(900, 600))


func _export_to(path: String) -> void:
	world.saves.save_game()
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		toast(tr("Не получилось сохранить файл"))
		return
	f.store_string(world.saves.serialize())
	f.close()
	toast(tr("Город сохранён: ") + path.get_file(), true)


func _on_import() -> void:
	if _web:
		_web_import()
		return
	var fd := _file_dialog(FileDialog.FILE_MODE_OPEN_FILE)
	fd.file_selected.connect(_import_from)
	fd.popup_centered(Vector2i(900, 600))


func _import_from(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	_import_text("" if f == null else f.get_as_text(), path.get_file())


## В браузере нет системного окна выбора файла — открываем выбор файла средствами страницы.
func _web_import() -> void:
	_js_import_cb = JavaScriptBridge.create_callback(_on_web_file)
	JavaScriptBridge.get_interface("window").kotoImport = _js_import_cb
	JavaScriptBridge.eval("""
		(function () {
			var inp = document.createElement('input');
			inp.type = 'file';
			inp.accept = '.json,application/json';
			inp.onchange = function () {
				var f = inp.files[0];
				if (f) f.text().then(function (t) { window.kotoImport(t, f.name); });
			};
			inp.click();
		})();
	""", true)


func _on_web_file(args: Array) -> void:
	_import_text(str(args[0]), str(args[1]))


func _on_res(i: int) -> void:
	res_idx = i
	_apply_display()
	_save_settings()


func _on_full(on: bool) -> void:
	fullscreen = on
	_apply_display()
	_save_settings()


func _on_scale(i: int) -> void:
	ui_scale = UI_SCALES[i]
	_apply_ui_scale()
	_save_settings()


func _on_unlim(on: bool) -> void:
	unlimited = on
	world.unlimited = on
	_save_settings()
	set_tab(tab)
	toast(tr("Неограниченные ресурсы: ") + (tr("включены") if on else tr("выключены")), true)


func _volume_slider(kind: String, v: float) -> HSlider:
	var sl := HSlider.new()
	sl.min_value = 0
	sl.max_value = 100
	sl.step = 5
	sl.value = v * 100.0
	sl.focus_mode = Control.FOCUS_NONE
	sl.custom_minimum_size = Vector2(240, 24)
	sl.value_changed.connect(func(x: float): sound.set_volume(kind, x / 100.0))
	return sl


func _apply_display() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if _web:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		return
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var sz: Vector2i = RESOLUTIONS[res_idx]
	var scr := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(scr)
	sz = Vector2i(mini(sz.x, usable.size.x), mini(sz.y, usable.size.y))
	DisplayServer.window_set_size(sz)
	DisplayServer.window_set_position(usable.position + (usable.size - sz) / 2)


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	# первый запуск: масштаб интерфейса по плотности экрана (телефоны, Retina)
	ui_scale = _auto_scale()
	if cfg.load("user://settings.cfg") == OK and cfg.has_section_key("display", "ui_scale"):
		res_idx = clampi(int(cfg.get_value("display", "resolution", 1)), 0, RESOLUTIONS.size() - 1)
		fullscreen = bool(cfg.get_value("display", "fullscreen", false))
		ui_scale = float(cfg.get_value("display", "ui_scale", ui_scale))
		unlimited = bool(cfg.get_value("game", "unlimited", false))
		zen = bool(cfg.get_value("game", "zen", false))
		show_locked = bool(cfg.get_value("game", "show_locked", false))
		tutorial_done = bool(cfg.get_value("game", "tutorial_done", false))
		if not UI_SCALES.has(ui_scale):
			ui_scale = 1.0


func _auto_scale() -> float:
	if DisplayServer.get_name() == "headless":
		return 1.0
	var sc := DisplayServer.screen_get_scale()
	var best := 1.0
	for k in UI_SCALES:
		if absf(k - sc) < absf(best - sc):
			best = k
	return best


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load("user://settings.cfg")
	cfg.set_value("display", "resolution", res_idx)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.set_value("display", "ui_scale", ui_scale)
	cfg.set_value("game", "unlimited", unlimited)
	cfg.set_value("game", "zen", zen)
	cfg.set_value("game", "show_locked", show_locked)
	cfg.set_value("game", "tutorial_done", tutorial_done)
	cfg.save("user://settings.cfg")


func _process(delta: float) -> void:
	if is_instance_valid(fitting_preview) and fitting_preview.is_visible_in_tree() and fitting_walk:
		fitting_preview.queue_redraw()
	_hud_t += delta
	if _hud_t > 0.2:
		_hud_t = 0.0
		_update_hud()
	_info_t += delta
	if _info_t > 0.3:
		_info_t = 0.0
		_render_info()
	_update_tutorial(delta)


func _fmt(n: float) -> String:
	return "%.1fk" % (n / 1000.0) if n >= 10000.0 else str(int(n))


func _hint_text() -> String:
	var st: Dictionary = world.stats
	if st.houses.is_empty() and st.constructing.is_empty():
		return tr("Начнём! Во вкладке «Жильё» постройте Домик, а во вкладке «Рельеф» можно бесплатно расширять остров.")
	if world.cats.is_empty():
		return tr("Котик уже собирает чемодан и скоро приедет…")
	var homeless: int = world.economy.homeless_count()
	if homeless > 0:
		return tr("Ищут уютный дом: %d. В новом домике их уже будут ждать.") % homeless
	if st.workplaces.is_empty():
		return tr("У воды можно устроить рыбный причал. Туда котики будут ходить на работу.")
	if world.economy.hungry:
		return tr("Запасы еды закончились. Причал или пекарня помогут их пополнить.")
	var roads := 0
	for o in world.objs:
		if o != null and o.t == "road":
			roads += 1
			if roads >= 3:
				break
	if roads < 3:
		return tr("По улице между домом и работой котики могут ездить на машинах.")
	if world.cats.size() >= st.cap:
		return tr("Все дома обжиты. В новом домике поселятся новые соседи.")
	var employed: int = world.economy.employed_count()
	if employed < world.cats.size() and st.jobs <= employed:
		return tr("В магазине или пекарне найдётся работа для соседей.")
	if world.coins >= st.coin_cap - 0.5 and not world.unlimited:
		return tr("Копилка полна. В банке поместится больше монеток.")
	if world.food >= st.food_cap - 0.5 and world.stats.food_prod > world.economy.eat_rate:
		return tr("Склады полны. У города есть запас еды.")
	if world.happy < 45.0:
		return tr("Котики любят цветы и деревья под окнами.")
	return ""


func goals_done(list: Array) -> void:
	if list.size() <= 2:
		for g in list:
			goal_done(g)
		return
	var reward := 0
	for g in list:
		if g.id == "legend":
			goal_done(g)
		else:
			reward += int(g.get("r", 0))
	if reward > 0 and not world.unlimited:
		world.coins += reward
	if zen:
		return
	sound.play("fanfare", 1.0, -6.0)
	toast(tr("Выполнено целей и достижений: %d!%s") % [list.size(), (tr("  +%d мон.") % reward) if reward > 0 and not world.unlimited else ""], true, true)
	_confetti(40)


func goal_done(g: Dictionary) -> void:
	var reward := int(g.get("r", 0))
	var is_quest := g.has("r")
	if reward > 0 and not world.unlimited:
		world.coins += reward
	if zen and g.id != "legend":
		return
	sound.play("fanfare", 1.0, -6.0)
	if is_quest:
		toast(tr("Цель выполнена: «%s»%s") % [tr(g.name), (tr("  +%d мон.") % reward) if reward > 0 and not world.unlimited else ""], true, true)
	else:
		toast(tr("Достижение: «%s» — %s") % [tr(g.name), tr(g.desc)], true, true)
	_confetti(40 if is_quest else 24)
	if g.id == "legend":
		open_modal(celebrate_modal)
		world.events.force("fireworks")


## Конфетти над экраном.
func _confetti(n: int) -> void:
	var vs: Vector2 = world.view_size()
	var tl: Vector2 = world.map_focus - vs / 2.0
	for k in n:
		world.add_p({"type": "confetti", "x": tl.x + randf() * vs.x, "y": tl.y - randf() * 10.0, "vx": randf_range(-8, 8), "vy": randf_range(10, 30), "g": 25.0, "life": randf_range(2.5, 4.0), "col": ["ff6b8b", "ffd75e", "7fc4e8", "c8a8ff", "9ed8c8"].pick_random(), "ph": randf() * 6.0})


func _build_goals() -> void:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	vb.add_child(_label("Цели и достижения", 24, false))
	goals_list = VBoxContainer.new()
	goals_list.add_theme_constant_override("separation", 4)
	vb.add_child(goals_list)
	var done_b := _btn("Закрыть", func(): close_modals())
	done_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(done_b)
	goals_modal = _modal(vb)


func _goal_row(g: Dictionary, m: Dictionary, current: bool) -> Control:
	var done: bool = world.goals.done.has(g.id)
	var p := PanelContainer.new()
	var bg := GOLD if done else (PINK if current else PAPER2)
	p.add_theme_stylebox_override("panel", _sb(bg, Color(0, 0, 0, 0), 0, 6, 8.0))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	p.add_child(hb)
	# значок слева: звёздочка — готово, лапка — текущая цель, бледное сердечко — впереди
	var mark := _icon(_symbol("star" if done else ("paw" if current else "heart")), 15)
	mark.custom_minimum_size = Vector2(20, 0)
	if not done and not current:
		mark.modulate = Color(1, 1, 1, 0.35)
	hb.add_child(mark)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 0)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(tv)
	var n := Label.new()
	n.text = tr(g.name)
	n.add_theme_font_size_override("font_size", 15)
	tv.add_child(n)
	var d := Label.new()
	d.text = tr(g.desc)
	d.add_theme_font_size_override("font_size", 13)
	d.add_theme_color_override("font_color", Color(INK, 0.75))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(380, 0)
	tv.add_child(d)
	var r := Label.new()
	r.add_theme_font_size_override("font_size", 13)
	if done:
		r.text = tr("готово")
	else:
		r.text = "%d/%d" % [world.goals.progress(g, m), g.n]
	if g.has("r"):
		r.text += tr("\n+%d мон.") % g.r
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.custom_minimum_size = Vector2(80, 0)
	hb.add_child(r)
	return p


func _open_goals() -> void:
	for c in goals_list.get_children():
		c.queue_free()
	var m: Dictionary = world.goals.metrics()
	var cur: Dictionary = world.goals.quest()
	var nq := 0
	for q in Goals.QUESTS:
		if world.goals.done.has(q.id):
			nq += 1
	goals_list.add_child(_label(tr("Задания: %d из %d") % [nq, Goals.QUESTS.size()], 18, false))
	for q in Goals.QUESTS:
		goals_list.add_child(_goal_row(q, m, not cur.is_empty() and q.id == cur.id))
	var na := 0
	for a in Goals.ACHIEVEMENTS:
		if world.goals.done.has(a.id):
			na += 1
	goals_list.add_child(_label(tr("Достижения: %d из %d") % [na, Goals.ACHIEVEMENTS.size()], 18, false))
	for a in Goals.ACHIEVEMENTS:
		goals_list.add_child(_goal_row(a, m, false))
	open_modal(goals_modal)


func _build_celebrate() -> void:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	var t := _label("Город-легенда!", 30, false)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var cats := HBoxContainer.new()
	cats.alignment = BoxContainer.ALIGNMENT_CENTER
	cats.add_theme_constant_override("separation", 14)
	for pair in [["ginger", "builder"], ["white", "doctor"], ["calico", "blogger"], ["cream", "actor"], ["siamese", "lifeguard"]]:
		cats.add_child(_guest(pair[0], pair[1]))
	vb.add_child(cats)
	var txt := _label("Все достопримечательности построены, и о вашем городе знает всё побережье. Котики устраивают в вашу честь большой салют!\n\nВсе задания выполнены, но город можно строить и дальше: ищите новые достижения и праздники.")
	txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(txt)
	var ok := _btn("Ура!", func(): close_modals())
	ok.add_theme_font_size_override("font_size", 20)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(ok)
	celebrate_modal = _modal(vb)


# ---------- события ----------

func event_started(ev: Dictionary, desc: String) -> void:
	_ev_pos = ev.pos
	toast("%s! %s" % [tr(ev.name), tr(desc)], true, true)


func event_finished(ev: Dictionary) -> void:
	toast(tr("%s закончился — котики довольны!") % tr(ev.name) if ev.kind == "game" or ev.kind == "fireworks" else tr("Праздник «%s» закончился — котики довольны!") % tr(ev.name), false, true)
