extends "res://scripts/saves.gd"
## Store the optional third-person data next to the v5 city. The 2D game
## can open these JSON files without ever writing into a 3D slot.
const CLASSIC := "user://kotograd_save.json"
const Suites = preload("res://scripts/harbor/room_suites.gd")
var slot := 0
var enabled := true
var capture := Callable()
var prefix := "user://harbor_"
var request := {}


func configure(folder: String = "") -> void:
	if folder != "":
		prefix = folder.path_join("harbor_")
	elif DisplayServer.get_name() == "headless" or OS.has_environment("KOTO_TEST"):
		enabled = false
	var cfg := ConfigFile.new()
	if enabled and cfg.load(prefix+"slots.cfg") == OK:
		slot = maxi(0, int(cfg.get_value("islands","last",0)))
		request = cfg.get_value("islands","start",{})
	SAVE_PATH = path_for(slot)
	world.inhabited = request.get("town", true)
	world.mapgen.island = request.get("island","bay")
	world.city_name = request.get("name","Котоград")


func path_for(id: int) -> String:
	return prefix + str(id) + ".json"


func slots() -> Array[int]:
	var list: Array[int] = [slot]
	if enabled:
		for file in DirAccess.get_files_at(prefix.get_base_dir()):
			var n := file.trim_prefix("harbor_").trim_suffix(".bak").trim_suffix(".json")
			if file.begins_with("harbor_") and n.is_valid_int() and not list.has(int(n)):
				list.append(int(n))
	list.sort()
	return list


func select(id: int, details := {}) -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("islands","last",id)
	cfg.set_value("islands","start",details)
	return enabled and cfg.save(prefix+"slots.cfg") == OK


func load_game() -> bool:
	return enabled and super()


func save_game() -> bool:
	return enabled and super()


func serialize() -> String:
	if capture.is_valid():
		capture.call()
	var doc: Dictionary = JSON.parse_string(super())
	var turns := {}
	var street_decor := {}
	var interiors := {}
	for m in doc.objs:
		var obj = world.objs[int(m[0])]
		if obj.has("interior") and not obj.interior.is_empty():
			interiors[str(obj.i)] = obj.interior
		if obj.has("turn"):
			turns[str(int(m[0]))] = obj.turn
		if obj.has("decor") and (obj.has("decor_turn") or obj.has("decor_v")):
			street_decor[str(int(m[0]))] = [obj.get("decor_turn",0), obj.get("decor_v",obj.v)]
	doc["turns"] = turns
	doc["street_decor"] = street_decor
	if not interiors.is_empty():
		doc["interiors"] = interiors
	doc["mayor"] = world.get("profile")
	doc["sandbox"] = world.unlimited
	return JSON.stringify(doc)


func _check_save(d: Dictionary) -> bool:
	if not super(d):
		return false
	if not d.get("turns",{}) is Dictionary or not d.get("mayor",{}) is Dictionary:
		return false
	if not d.get("street_decor",{}) is Dictionary:
		return false
	for placement in d.get("street_decor",{}).values():
		if not placement is Array or placement.size() != 2 or not _is_num(placement[0]) or not _is_num(placement[1]):
			return false
	if d.speed < 0 or d.speed > 3:
		return false
	var occupied := {}
	for m in d.objs:
		var kind := str(m[1])
		if not D.DEFS.has(kind):
			continue
		var i := int(m[0])
		var w := D.size_of(kind)
		for y in w:
			for x in w:
				var p := i + y*W + x
				if occupied.has(p):
					return false
				occupied[p] = true
		if m.size() > 6 and m[6] is Dictionary and not m[6].get("s",{}) is Dictionary:
			return false
		if m.size() > 4 and (m[4] < 1 or m[4] > 3):
			return false
	for c in d.cats:
		if not D.CAT_COLORS.has(c.color):
			return false
		for field in ["id","timer","wake","work_at","off","bed","anim","pet","casual"]:
			if not _is_num(c.get(field)):
				return false
	return true


func _apply_save(d: Dictionary) -> void:
	super(d)
	world.set("profile", d.get("mayor", {}))
	world.unlimited = bool(d.get("sandbox", false))
	if d.get("interiors") is Dictionary:
		for m in d.objs:
			var obj = world.objs[int(m[0])]
			var saved = d.interiors.get(str(int(m[0])))
			if obj == null or not saved is Dictionary:
				continue
			var custom := {}
			for key in Suites.suite(Suites.layout(Suites.Catalog.kind(obj.t))):
				if saved.has(key):
					var room := Suites.Plan.clean(saved[key])
					if not room.is_empty():
						custom[key] = room
			if not custom.is_empty():
				obj.interior = custom
	var turns: Dictionary = d.get("turns",{})
	for s in turns:
		var i := str(s).to_int()
		if i >= 0 and i < W * H and world.objs[i] != null and _is_num(turns[s]):
			world.objs[i].turn = posmod(int(turns[s]),4)
	var decor: Dictionary = d.get("street_decor",{})
	for s in decor:
		var i := str(s).to_int()
		if i >= 0 and i < W * H and world.objs[i] != null and world.objs[i].has("decor"):
			world.objs[i].decor_turn = posmod(int(decor[s][0]),4)
			world.objs[i].decor_v = posmod(int(decor[s][1]),1000)


## Import into a new island. Validate before allocating the slot or touching
## the currently running city. The stage opens the new file on scene reload.
func add_copy(text: String) -> bool:
	var json := JSON.new()
	if not enabled or json.parse(text) != OK or not json.data is Dictionary:
		return false
	var data: Dictionary = json.data
	if data.get("v") != SAVE_V or not _check_save(data):
		return false
	var id: int = slots().back()+1
	var f := FileAccess.open(path_for(id),FileAccess.WRITE)
	if f == null:
		return false
	var written := f.store_string(text)
	f.close()
	return written and select(id)
