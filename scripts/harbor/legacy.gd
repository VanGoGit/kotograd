extends RefCounted
## Читаем сохранения первого острова только для импорта в новый слот.
## Ни текущий город, ни файлы старой версии при конвертации не меняются.
const Plan = preload("res://scripts/harbor/legacy_plan.gd")
const Catalog = preload("res://scripts/harbor/building_types.gd")
const Simulation = preload("res://scripts/harbor/simulation.gd")
const Archive = preload("res://scripts/harbor/archive.gd")
const D = Catalog.D
const CENTER := Vector2i(D.W / 2, D.H / 2)
const LOCALS := ["white", "gray", "calico", "black", "siamese", "tabby",
	"ginger", "white", "gray", "calico", "black", "white"]
const GUESTS := ["white", "calico", "gray", "black", "ginger", "tabby"]

var original: String


func _init(path := "user://kotograd_3d_v1.json") -> void:
	original = path


func slot_path(id: int) -> String:
	return original if id==0 else original.get_basename()+"_island_%d.json" % id


func _slot_name(id: int) -> String:
	return "Котоград" if id==0 else "Остров %d" % id


func _slot_ids() -> Array[int]:
	var result: Array[int] = [0]
	if original.is_empty():
		return result
	var prefix := original.get_file().get_basename()+"_island_"
	for file in DirAccess.get_files_at(original.get_base_dir()):
		var name := file.trim_suffix(".bak")
		if name.begins_with(prefix) and name.ends_with(".json"):
			var id := name.trim_prefix(prefix).trim_suffix(".json").to_int()
			if id>0 and name==slot_path(id).get_file() and id not in result:
				result.append(id)
	result.sort()
	return result


func slots() -> Dictionary:
	var result := {}
	for id in _slot_ids():
		if not _read(id).is_empty():
			result[id] = _slot_name(id)
	return result


func _num(n) -> bool:
	return Archive._is_num(n) and is_finite(n)


func _valid(d: Dictionary) -> bool:
	for k in ["cash", "day", "hour", "yaw", "outfit"]:
		if d.has(k) and not _num(d[k]):
			return false
	for k in ["entries", "mayor", "queue", "owned", "furniture"]:
		if not d.get(k) is Array:
			return false
	if d.mayor.size() != 3 or not d.mayor.all(_num) or not d.get("people") is Dictionary:
		return false
	for row in d.entries:
		if not row is Array or row.size() not in [5, 6] or row[0] not in Plan.ITEMS or not row.slice(1).all(_num):
			return false
		if absf(row[1]) > Plan.RADII.x or absf(row[2]) > Plan.RADII.y:
			return false
	for row in d.queue:
		if not row is Array or row.size() not in [4, 6] or not _num(row[0]) or not row[1] is String or not row.slice(2).all(_num):
			return false
	for p in d.people.values():
		if not p is Dictionary:
			return false
		for k in ["serial", "love", "talk_day", "pet_day", "wish", "quest", "quest_at"]:
			if p.has(k) and not _num(p[k]):
				return false
		if p.has("serial") and (not p.get("title") is String or not p.get("home") is Array):
			return false
		for k in ["home", "address", "pos"]:
			if p.has(k) and (not p[k] is Array or p[k].size() != 2 or not p[k].all(_num)):
				return false
	return true


func _read(id: int) -> Dictionary:
	if id < 0:
		return {}
	var path := slot_path(id)
	for file in [path, path + ".bak"]:
		if not FileAccess.file_exists(file):
			continue
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(file)) != OK or not json.data is Dictionary:
			continue
		if json.data.has("version") and json.data.version != Plan.VERSION:
			return {}
		if json.data.has("version") and _valid(json.data):
			return json.data
	return {}


func convert(id: int) -> String:
	var data := _read(id)
	if data.is_empty():
		return ""
	var world := Simulation.new()
	world.goals = Simulation.Goals.new(world)
	world.transit = Simulation.Transit.new(world)
	world.saves = Archive.new(world)
	world.map_seed = 97 + id
	world.mapgen.island = "bay"
	world.city_name = _slot_name(id)
	world.coins = maxf(0, data.get("cash", 480))
	world.day = maxi(1, int(data.get("day", 1)))
	world.time = fposmod(clampf(data.get("hour", 10), 0, 23.999) - 6, 24) / 24
	world.terrain.resize(D.W * D.H)
	world.objs.resize(D.W * D.H)
	_land(world, id == 0)
	var jobs := Plan.starter() if id == 0 else []
	var sites := _layout(world, jobs, data.entries)
	if sites.is_empty():
		world.free()
		return ""
	_profile(world, data)
	_residents(world, data, sites)
	world.recalc()
	world.rebuild_maps()
	world._assign_jobs()
	world.goals.sync_silently()
	var text: String = world.saves.serialize()
	world.free()
	return text


func _land(world: Simulation, developed: bool) -> void:
	# Все доступные для застройки клетки v1 (радиус 0.84) помещаются
	# целиком. Внешнюю песчаную полосу сжимаем к кромке карты.
	for i in D.W * D.H:
		var p := Vector2i(i % D.W, i / D.W) - CENTER
		var r := Plan.radius(p.x, p.y)
		world.terrain[i] = D.WATER if r > Plan.WALK_EDGE else (D.SAND if r > 0.787 else D.GRASS)
		if not developed:
			continue
		if Plan.blocked(p):
			world.terrain[i] = D.HILL
			if Plan.FALLS.has_point(p):
				world.terrain[i] = D.WATER if p.y > -16 else D.MOUNTAIN
		elif Plan.road(p.x, p.y):
			# В широком проспекте боковые ряды плитки служат тротуарами.
			var avenue: bool = p.x == 0 or p.y == 1 or p.y == -5 or absi(p.y) in [12, 26] or absi(p.x) in [7, 15, 34]
			world.place_obj(i, "road" if avenue else "path", 0, 0)
	if developed:
		world.place_obj((CENTER.y + Plan.PIER_START) * D.W + CENTER.x, "pier", 0, 0)


func _layout(world: Simulation, starter: Array, entries: Array) -> Dictionary:
	var sites := {"homes": {}, "doors": {}, "locals": [], "built": {}}
	var buildings := []
	var rows := starter + entries
	for k in rows.size():
		var row: Array = rows[k]
		var step := k - starter.size() + 1
		var kind: String = row[0]
		var source := Vector2i(int(row[1]), int(row[2]))
		var tile := CENTER + source
		if not world.in_map(tile.x, tile.y):
			return {}
		var i := tile.y * D.W + tile.x
		var key := Catalog.source(kind)
		if key == "lamp":
			key = "lantern"
		elif key == "lighthouse":
			key = "lifeguard"
		if not D.DEFS.has(key):
			return {}
		if kind in Plan.TERRAIN:
			world.terrain[i] = D.DEFS[key].terra
		elif kind in Plan.SURFACES:
			var old = world.objs[i]
			if old != null:
				if (key == "rail" and old.t in ["road", "path", "blvd", "highway"]) or (key == "road" and old.t == "rail"):
					key = "crossing"
				else:
					return {}
			_build(world, i, key, row)
		else:
			buildings.append([row, key, step, source])
			continue
		sites.built[step] = i
	for task in buildings:
		var row: Array = task[0]
		var key: String = task[1]
		var step: int = task[2]
		var source: Vector2i = task[3]
		if step <= 0 and key == "fountain":
			# В старой версии фонтан стоял поверх плитки городской площади.
			var under = world.obj_at(CENTER.x + source.x, CENTER.y + source.y)
			if under != null and under.t in ["road", "path"]:
				world.remove_obj(under)
		var i := _site(world, CENTER + source, key)
		if i < 0:
			return {}
		_build(world, i, key, row)
		sites.built[step] = i
		if D.DEFS[key].has("cap"):
			sites.homes[source] = i
			sites.doors[Plan.door_at(source, posmod(int(row[3]), 4), row[0])] = i
			if step <= 0:
				sites.locals.append(i)
	return sites


func _build(world: Simulation, i: int, key: String, row: Array) -> void:
	var o := world.place_obj(i, key, clampi(int(row[4]), 0, 3), 0)
	o.turn = posmod(int(row[3]), 4)
	if row.size() > 5:
		o.lvl = 1 + clampi(int(row[5]), 0, 2)


func _site(world: Simulation, center: Vector2i, key: String) -> int:
	# Старый адрес указывал на центр 3×3. В новой сетке адресом является
	# верхний левый угол, а вокзал и причал должны касаться пути и воды.
	var w := D.size_of(key)
	var anchor := center - Vector2i.ONE * (w / 2)
	var def := D.def(key)
	var fallback := -1
	for r in range(maxi(D.W, D.H)):
		if r > 6 and fallback >= 0:
			break
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if maxi(absi(x), absi(y)) != r:
					continue
				var t := anchor + Vector2i(x, y)
				if not world.in_map(t.x, t.y) or not world.in_map(t.x + w - 1, t.y + w - 1):
					continue
				var i := t.y * D.W + t.x
				if not _free(world, i, w):
					continue
				if fallback < 0:
					fallback = i
				if def.has("need_high") and not world.is_high(i):
					continue
				if def.has("need_water") or def.has("need_rail") or def.has("need_blvd"):
					if not _has_access(world, t, w, def):
						continue
				return i
	return fallback


func _free(world: Simulation, i: int, w: int) -> bool:
	for y in w:
		for x in w:
			var n := i + y * D.W + x
			if world.objs[n] != null or world.terrain[n] == D.WATER:
				return false
	return true


func _has_access(world: Simulation, t: Vector2i, width: int, def: Dictionary) -> bool:
	for k in width:
		for off in [Vector2i(k, -1), Vector2i(k, width), Vector2i(-1, k), Vector2i(width, k)]:
			var p: Vector2i = t + off
			if not world.in_map(p.x, p.y):
				continue
			var i := p.y * D.W + p.x
			if def.has("need_water") and world.terrain[i] == D.WATER:
				return true
			if def.has("need_rail") and world.is_rail(p.x, p.y):
				return true
			if def.has("need_blvd") and world.objs[i] != null and world.objs[i].t == "blvd":
				return true
	return false


func _owned(values: Array) -> Array:
	var result := []
	for n in values:
		if _num(n) and int(n) >= 0 and int(n) < 5 and not result.has(int(n)):
			result.append(int(n))
	return result


func _position(world: Simulation, old: Array) -> Vector2:
	var point := Vector2(old[0], old[1]) + Vector2(CENTER)
	point = point.clamp(Vector2.ZERO, Vector2(D.W - 1, D.H - 1))
	var tile := Vector2i(point.round())
	if world.walkable_idx(tile.y * D.W + tile.x):
		return point
	var best := INF
	var spot := Vector2(CENTER)
	for i in D.W * D.H:
		var candidate := Vector2(i % D.W, i / D.W)
		var d := point.distance_squared_to(candidate)
		if d < best and world.walkable_idx(i):
			best = d
			spot = candidate
	return spot


func _profile(world: Simulation, data: Dictionary) -> void:
	var loc := (_position(world, data.mayor) + Vector2(0.5, 0.5)) * D.T
	world.map_focus = loc
	var owned := _owned([0] + data.owned)
	var outfit := int(data.get("outfit", 0))
	world.profile = {
		"loc": [loc.x, loc.y, float(data.get("yaw", 0))], "coat": "ginger",
		"furniture": _owned(data.furniture), "wardrobe": owned,
		"outfit": outfit if owned.has(outfit) else 0, "requests": {}
	}


func _residents(world: Simulation, data: Dictionary, sites: Dictionary) -> void:
	if not sites.locals.is_empty():
		for i in Plan.NAMES.size():
			var p: Dictionary = data.people.get("local" + str(i), {})
			_resident(world, p, Plan.NAMES[i], LOCALS[i], sites.locals[i % sites.locals.size()])
	for p in data.people.values():
		if p.has("serial"):
			_guest(world, sites, p)
	# Заказанные переезды завершаем в копии. В оригинале паром остаётся в пути.
	for order in data.queue:
		var p := {"serial": order[0], "title": order[1], "home": order.slice(2, 4)}
		if order.size() == 6:
			p.address = order.slice(4, 6)
		_guest(world, sites, p)
	world.max_cats = world.cats.size()
	world.food = maxf(10.0, world.cats.size() * 2.0)
	for id in world.profile.requests:
		var record: Dictionary = world.profile.requests[id]
		record.site = sites.built.get(record.site, -1) if record.site > 0 else -1


func _guest(world: Simulation, sites: Dictionary, p: Dictionary) -> void:
	var door := Vector2i(int(p.home[0]), int(p.home[1]))
	var home: int = sites.doors.get(door, -1)
	if p.has("address"):
		home = sites.homes.get(Vector2i(int(p.address[0]), int(p.address[1])), home)
	var coat: String = GUESTS[posmod(int(p.serial), GUESTS.size())]
	_resident(world, p, p.title, coat, home)


func _resident(world: Simulation, p: Dictionary, title: String, coat: String, home: int) -> void:
	var id := world.next_id
	var outside := p.has("pos") or home < 0
	var location := _position(world, p.get("pos", [0, 5])) if outside else world.center_of(home)
	var wake := 6.25 + 0.17 * (id % 8)
	var cat := {
		"id": id, "name": title, "color": coat, "casual": id % 6, "sex": D.sex_for_name(title),
		"home": home, "job": -1, "car": D.CAR_COLORS[id % D.CAR_COLORS.size()] if id % 4 else "",
		"state": "idle" if outside else "in", "at": -1 if outside else home,
		"x": location.x, "y": location.y, "path": [], "pi": 0, "dest": null,
		"timer": 0.58 + 0.15 * (id % 7), "dir": 1, "anim": float(id % 9), "pet": 0.0, "plan": null,
		"wake": wake, "work_at": wake + 0.74, "off": 16.7 + 0.14 * (id % 10), "bed": 20.7 + 0.23 * (id % 7),
		"lx": -1, "ly": -1, "car_lot": -1, "car_tile": -1, "car_dir": "r", "near_car": false,
		"wish": null, "wish_next": world.abs_hour() + 1.0 + float(id % 5), "friends": {}
	}
	world.cats.append(cat)
	world.next_id += 1
	world.used_names.append(title)
	world.profile.requests[str(id)] = {
		"love": clampi(int(p.get("love", 0)), 0, 3),
		"pet_day": clampi(int(p.get("pet_day", 0)), 0, world.day),
		"talk_day": clampi(int(p.get("talk_day", 0)), 0, world.day),
		"quest": clampi(int(p.get("quest", 0)), 0, 3),
		"wish": posmod(int(p.get("wish", id - 1)), Plan.REQUESTS.size()),
		"site": int(p.get("quest_at", 0))
	}
