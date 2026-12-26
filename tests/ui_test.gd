extends SceneTree
## Дымовой тест интерфейса без окна:
##   godot --headless --path . -s res://tests/ui_test.gd
## Проверяет каталог, карточки зданий, гардероб и меню на обоих языках.

const City = preload("res://tests/city.gd")
const I18n = preload("res://scripts/i18n.gd")
const SimTest = preload("res://tests/sim_test.gd")
const SETTINGS := "user://settings.cfg"

var fails := 0
var errors


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	OS.set_environment("KOTO_TEST", "1")
	# настройки игрока: интерфейс их сохраняет, после теста вернём как было
	var had_settings := FileAccess.file_exists(SETTINGS)
	var settings := FileAccess.get_file_as_string(SETTINGS) if had_settings else ""
	errors = SimTest.ErrorCatcher.new()
	OS.add_logger(errors)

	var main := preload("res://scenes/harbor.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	var w = main.world
	var ui = main.ui
	_check(main.started and not w.is_processing(), "один игровой цикл")
	_check(not w.cats.is_empty(), "в городе есть жители")
	ui.finish_tutorial()
	var resident: Dictionary = w.cats[0]
	w.info_target = {"cat": resident}
	ui._render_info()
	ui.info_follow.pressed.emit()
	_check(is_same(w.follow_cat, resident), "камера следует за выбранным котиком")
	ui.info_follow.pressed.emit()
	_check(w.follow_cat == null, "прогулка заканчивается из карточки")

	w.info_target = null
	seed(7)
	w.inhabited = false
	w.new_game()
	w.unlimited = true
	City.build(w)
	w._update_construction(w.DAY_LEN)
	w.cats_ai.spawn_cat()
	w.rebuild_maps()
	_check(not w.cats.is_empty(), "в тестовом квартале есть кому примерить наряды")
	for lang in ["ru", "en"]:
		I18n.set_lang(lang)
		for k in w.D.TABS.size():
			ui.set_tab(k)
			for t in ui._visible_tools(k):
				w.select_tool(t)
				ui._tooltip(t)
		w.select_tool("hand")
		var shown := 0
		for i in w.W * w.H:
			var o = w.objs[i]
			if o != null and o.i == i and o.t != "road" and o.t != "path":
				w.info_target = {"tile": i}
				ui._render_info()
				ui._toggle_info_more()
				ui._render_info()
				ui._toggle_info_more()
				shown += 1
		for c in w.cats.slice(0, 1):
			w.info_target = {"cat": c}
			ui._render_info()
			ui._toggle_wardrobe()
			for id in w.D.CLOTHES:
				var previous: String = c.get("cloth", "")
				ui._pick_look(c, "cloth", id)
				if not w.D.can_wear(c.sex, id):
					_check(c.get("cloth", "") == previous, "недоступный фасон пропущен")
					continue
				var preview: Texture2D = ui._portrait(c.color, w.cats_ai.own_outfit_key(c), 4, c.sex == "female")
				_check(preview is AtlasTexture and preview.get_width() > 0, "наряд в галерее портретов " + id)
			ui._toggle_fitting_walk()
			ui._toggle_fitting_walk()
			for tab in ["cloth", "acc"]:
				ui._show_wardrobe_tab(c, tab)
				_check(ui.wardrobe_tab == tab and ui.wardrobe_modal.visible, "раздел гардероба " + tab)
			for acc in [""] + w.D.ACCESSORIES.keys():
				ui._pick_look(c, "acc", acc)
				ui._pick_look(c, "color", w.D.ACC_COLORS.pick_random())
			ui.close_modals()
		w.info_target = null
		ui._render_info()
		_check(shown > 50, "карточки построек (%s): %d" % [lang, shown])
		ui._update_hud()
		ui._hint_text()
		ui.refresh_speed()
		for open in [ui.handbook, ui.menu, ui.maps, ui.found.bind(false), ui._open_goals, ui.open_modal.bind(ui.settings_modal)]:
			open.call()
			_check(ui.busy(), "диалог открыт")
			await _frames(2)
			ui.close_modals()
		ui.set_zen(true, false)
		ui.set_zen(false, false)
		ui.set_build_hidden(true)
		ui.set_build_hidden(false)
	I18n.set_lang("ru")
	_check(errors.count == 0, "ошибок скриптов нет" + ("" if errors.count == 0 else " (%d, первая: %s)" % [errors.count, errors.first]))

	main.free()
	if had_settings:
		var f := FileAccess.open(SETTINGS, FileAccess.WRITE)
		f.store_string(settings)
		f.close()
	else:
		DirAccess.remove_absolute(SETTINGS)
	print("ИТОГ: %s" % ("всё в порядке" if fails == 0 else "ошибок: %d" % fails))
	quit(1 if fails > 0 else 0)


func _frames(n: int) -> void:
	for k in n:
		await process_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		fails += 1
