extends SceneTree
## godot --headless --path . -s res://tests/legacy_test.gd
## Создаём архив настоящей старой сценой. Слоты обеих версий изолированы.
const Current = preload("res://scripts/harbor/simulation.gd")
const Archive = preload("res://scripts/harbor/archive.gd")
const Legacy = preload("res://scripts/harbor/legacy.gd")
const Requests = preload("res://scripts/harbor/requests.gd")
const OldGame = preload("res://scenes/island_3d.tscn")
const D = Legacy.D
const CENTER := (D.H / 2) * D.W + D.W / 2
var failures := 0
var folder := ""
var errors := Errors.new()


class Errors extends Logger:
	var count := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _why: String, _editor: bool, _type: int, _traces: Array[ScriptBacktrace]) -> void:
		count += 1

	func _log_message(_message: String, _error: bool) -> void:
		pass


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		print("FAIL ", what)
		failures += 1


func _world() -> Current:
	var w := Current.new()
	root.add_child(w)
	w.set_process(false)
	w.spr = preload("res://scripts/sprites.gd").new()
	w.cam = Camera2D.new()
	w.cam.enabled = false
	w.add_child(w.cam)
	w.events = Current.Events.new(w)
	w.transit = Current.Transit.new(w)
	w.boats = Current.Boats.new(w)
	w.goals = Current.Goals.new(w)
	w.saves = Archive.new(w)
	w.saves.configure(folder)
	w.terrain.resize(D.W * D.H)
	w.objs.resize(D.W * D.H)
	return w


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _run() -> void:
	OS.add_logger(errors)
	seed(43)
	folder = ProjectSettings.globalize_path("res://build/legacy_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		quit(1)
		return
	var path := folder.path_join("save.json")
	var legacy := Legacy.new(path)
	_check(legacy.slots().is_empty(), "absent slots")
	var old = OldGame.instantiate()
	old.storage.path = path
	root.add_child(old)
	await process_frame
	old.set_process(false)
	old.action("maps")
	_check(old.actions.rows().any(func(row): return row[0] == "open_harbor"), "return button available")
	old.action("cancel")
	old.city.residents[0].love = 4
	old.city.residents[0].wish = 0
	old.city.residents[0].quest = 1
	old.town.add_prop("flowers", Vector2i(20, 5), 0, 0, true, true)
	old.city.built(old.town.placed.back())
	old.town.add_prop("house", Vector2i(4, 6), 2, 1, true, true)
	old.city.built(old.town.placed.back())
	old.city.arrivals(8.1)
	old.town.upgrade(old.town.placed.back())
	old.city.invite(old.town.placed.back(), 1)
	old.city.wardrobe = [0, 2]
	old.rooms.set_outfit(2)
	old.rooms.furnish(0)
	old.city.day = 8
	old.city.hour = 3.75
	old.city.money = 3589
	old.save_city()
	_check(not old.storage.failed, "old game writes")
	var before := FileAccess.get_file_as_string(path)
	var map: Dictionary = JSON.parse_string(before)
	var house_guest: String = map.people.guest1.title
	var waiting: String = map.queue[0][1]
	# Второй слот был чистым. Здесь рисовали воду, проложили через неё мост,
	# добавили переезд, квартал, платформу и квартал у левого края.
	map.entries = [
		["t_water", 0, 0, 0, 0], ["road", 0, 0, 0, 1],
		["road", 0, 1, 0, 2], ["rail", 0, 1, 0, 3], ["rail", 1, 1, 0, 1],
		["platform", 1, 2, 1, 2], ["hall", 0, -3, 3, 1, 2],
		["airport", -48, 0, 2, 0], ["hill", 2, 4, 0, 0],
		["sand", 3, 4, 0, 0], ["shop", 5, 6, 2, 1], ["house", 5, 6, 1, 1]
	]
	map.queue = []
	map.people = {}
	map.cash = 271
	_write(old.storage.slot_path(1), "{broken")
	_write(old.storage.slot_path(1) + ".bak", JSON.stringify(map))
	map.version = 2
	_write(old.storage.slot_path(2), JSON.stringify(map))
	map.version = 1
	map.entries[0][1] = "bad"
	_write(old.storage.slot_path(3), JSON.stringify(map))
	old.storage.path = ""
	old.queue_free()
	await process_frame

	var active := _world()
	active.coins = 717
	active.place_obj(CENTER, "cafe", 2, 0)
	active.profile["coat"] = "ginger"
	var original: String = active.saves.serialize()
	var stage := {"world": active}
	_check(legacy.slots() == {0: "Котоград", 1: "Остров 1"}, "only valid slots, including backup")
	_check(legacy.convert(2, stage).is_empty() and legacy.convert(3, stage).is_empty(), "reject future and malformed")
	var text := legacy.convert(0, stage)
	_check(active.saves.serialize() == original, "conversion leaves current game alone")
	_check(FileAccess.get_file_as_string(path) == before, "source unchanged")
	_check(active.saves.add_copy(text), "import new copy")
	var copy := _world()
	_check(copy.saves.slot == 1 and copy.saves.load_game(), "read migrated slot")
	if not copy.cats.is_empty():
		copy.rebuild_maps()
		_check(copy.coins == 3589 and copy.day == 8 and is_equal_approx(copy.hour(), 3.75), "balance and time")
		_check(copy.cats.size() == 14 and copy.next_id == 15, "locals, guest and ferry")
		_check(copy.cats[0].name == "Луна" and copy.cats[0].color == "white", "local identity")
		var home := CENTER + 6 * D.W + 4
		_check(copy.objs[home].lvl == 2 and copy.objs[home].turn == 2, "upgraded house")
		_check(copy.cats[12].home == home and copy.cats[12].name == house_guest, "arrival and address")
		_check(copy.cats[13].home == home and copy.cats[13].name == waiting, "ferry passengers")
		_check(copy.profile.wardrobe == map.owned and copy.profile.outfit == map.outfit and copy.profile.furniture == map.furniture, "mayor equipment")
		var requests := Requests.new()
		requests.setup({"world": copy, "ui": null, "planner": {"history": []}})
		var request: Dictionary = requests.records["1"]
		_check(request.love == 3 and request.quest == Requests.READY, "unclaimed request preserved")
		requests.free()
		_check(copy.stats.houses.size() >= 10 and not copy.junctions.is_empty(), "original starter town")
	else:
		_check(false, "residents missing")
	var second := legacy.convert(1, stage)
	_check(copy.saves.add_copy(second), "second import")
	var blank := _world()
	_check(blank.saves.slot == 2 and blank.saves.load_game(), "backup imported to another slot")
	if blank.objs[CENTER] != null:
		_check(blank.coins == 271 and blank.cats.is_empty(), "blank slot does not inherit starter city")
		_check(blank.terrain[CENTER] == D.WATER and blank.objs[CENTER].t == "road", "bridge")
		_check(blank.objs[CENTER + D.W].t == "crossing", "railway crossing")
		_check(blank.objs[CENTER - D.W * 3].t == "townhall" and blank.objs[CENTER - D.W * 3].lvl == 3, "hall alias")
		_check(blank.terrain[CENTER + D.W * 4 + 2] == D.HILL and blank.terrain[CENTER + D.W * 4 + 3] == D.SAND, "land aliases")
		_check(blank.objs[CENTER - 48].t == "airport" and blank.objs[CENTER - 48].w == 3, "airport bounds")
		_check(blank.stats.houses.size() == 1 and blank.objs[CENTER + 6 * D.W + 5].t == "shop", "overlap resolved")
	else:
		_check(false, "second map empty")
	_check(active.saves.serialize() == original, "all imports leave running city alone")
	_check(FileAccess.get_file_as_string(path) == before, "all imports leave source alone")
	_check(FileAccess.get_file_as_string(folder.path_join("save_island_1.json")) == "{broken", "backup read only")
	_catalog(legacy, map, stage)
	_check(active.saves.select(1), "select converted slot")
	for city in [active, copy, blank]:
		city.queue_free()
	await process_frame
	await _return_to_harbor(path)
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	OS.remove_logger(errors)
	print("Legacy: ", failures, " failures, ", errors.count, " engine errors")
	quit(1 if failures + errors.count else 0)


func _catalog(legacy: Legacy, map: Dictionary, stage: Dictionary) -> void:
	# Полный каталог на отдельном острове проверяет и различия размеров.
	map.entries.clear()
	var expected := []
	for k in Legacy.Town.ITEMS.size():
		var kind: String = Legacy.Town.ITEMS[k]
		map.entries.append([kind, (k % 19) * 4 - 36, (k / 19) * 4 - 14, k % 4, 0, 0])
		if kind not in Legacy.Catalog.TERRAIN:
			expected.append(Legacy.Catalog.source(kind))
	_write(folder.path_join("save_island_4.json"), JSON.stringify(map))
	var data: Dictionary = JSON.parse_string(legacy.convert(4, stage))
	_check(stage.world.saves._check_save(data), "all catalog entries produce a valid archive")
	for row in data.objs:
		expected.erase(row[1])
	_check(expected.is_empty(), "items missing from migration: " + str(expected))


func _bind_storage(node: Node) -> void:
	if node.scene_file_path == "res://scenes/harbor.tscn":
		node.storage = folder


func _return_to_harbor(path: String) -> void:
	node_added.connect(_bind_storage)
	var old = OldGame.instantiate()
	old.storage.path = path
	root.add_child(old)
	current_scene = old
	await process_frame
	_check(not old.storage.blocked, "original reopens in prior version")
	old.city.money = 771
	old.action("maps")
	old.action("open_harbor")
	await scene_changed
	await process_frame
	node_added.disconnect(_bind_storage)
	var game = current_scene
	var written: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_check(written.cash == 771, "return button saves previous game")
	_check(game.scene_file_path == "res://scenes/harbor.tscn" and game.started, "new stage ready")
	_check(root.get_node_or_null("IslandMusic") == null, "previous music retired")
	_check(game.world.saves.slot == 1 and game.rooms.outfit == 2, "opens imported copy with outfit")
	_check(game.wardrobe.has(2) and game.rooms.furniture.has(0), "inventory loaded")
	_check(game.requests.records["1"].quest == Requests.READY, "unclaimed request in stage")
	game.queue_free()
	await process_frame
