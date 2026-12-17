extends RefCounted
## Отдельное сохранение острова. На Web файлы user:// хранятся в IndexedDB.
const Town = preload("res://scripts/island/town.gd")
const VERSION := 1
var path := "user://kotograd_3d_v1.json" if DisplayServer.get_name()!="headless" else ""
var original := ""
var slot := 0
var blocked := false
var failed := false


func slot_path(id: int) -> String:
	return original if id==0 else original.get_basename()+"_island_%d.json" % id


func slot_name(id: int) -> String:
	return "Котоград" if id==0 else "Остров %d" % id


func slots() -> Array[int]:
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
	if slot not in result:
		result.append(slot)
	result.sort()
	return result


func open_selected() -> void:
	original = path
	if original.is_empty():
		return
	var cfg := ConfigFile.new()
	if cfg.load(original+".cfg")==OK:
		var id := int(cfg.get_value("maps","selected",0))
		if id>=0:
			slot = id
			path = slot_path(slot)


func choose(id: int) -> bool:
	if original.is_empty() or id<0:
		return false
	var cfg := ConfigFile.new()
	cfg.set_value("maps","selected",id)
	return cfg.save(original+".cfg")==OK


func snapshot(game) -> Dictionary:
	var city = game.city
	var rooms = game.rooms
	var entries := []
	for b in game.town.placed:
		entries.append([b.kind,b.tile.x,b.tile.y,b.turn,b.style,b.level])
	var people := {}
	for r in city.residents:
		var profile := {}
		for key in ["love","pet_day","talk_day","quest","wish","quest_at"]:
			profile[key] = r[key]
		if r.has("serial"):
			profile.serial = r.serial
			profile.title = r.title
			profile.home = [r.home.x,r.home.y]
			profile.address = [r.address.x,r.address.y]
			profile.moving = r.moving
			var p: Vector3 = game.cats[people.size()].position
			profile.pos = [p.x,p.z]
		people[r.id] = profile
	var queue := []
	for order in city.orders:
		queue.append([order.serial,order.title,order.home.x,order.home.y,order.address.x,order.address.y])
	var at: Vector3 = rooms.outside_position if rooms.active else game.transport.safe_position()
	return {"version":VERSION,"entries":entries,"cash":city.money,"day":city.day,"hour":city.hour,
		"tax":city.tax_time,"people":people,"queue":queue,"total":city.visitor_total,"locked":city.locked,
		"outfit":rooms.outfit,"owned":city.wardrobe,"furniture":rooms.furniture,
		"mayor":[at.x,at.z,rooms.outside_yaw if rooms.active else game.mayor.rotation.y],"yaw":game.yaw,
		"pitch":game.pitch,"zoom":game.zoom}


func write(game) -> bool:
	if path.is_empty() or blocked:
		return false
	var file := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(snapshot(game),"",false))
	file.flush()
	var ok := file.get_error()==OK
	file.close()
	if not ok:
		return false
	if FileAccess.file_exists(path):
		if DirAccess.rename_absolute(path,path+".bak")!=OK:
			return false
	return DirAccess.rename_absolute(path+".tmp",path)==OK


func read_data(source: String) -> Dictionary:
	if not FileAccess.file_exists(source):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(source))
	if not d is Dictionary or not d.has("version"):
		return {}
	if int(d.version)!=VERSION:
		blocked = true
		return {}
	if not d.get("entries") is Array or not d.get("people") is Dictionary:
		return {}
	for key in ["queue","furniture","owned","mayor"]:
		if not d.get(key) is Array:
			return {}
	if d.mayor.size()!=3:
		return {}
	for row in d.entries:
		if not row is Array or row.size() not in [5,6] or row[0] not in Town.ITEMS:
			return {}
	for row in d.queue:
		if not row is Array or row.size() not in [4,6]:
			return {}
	for r in d.people.values():
		if not r is Dictionary:
			return {}
		if r.has("serial") and (not r.get("home") is Array or r.home.size()!=2 or not r.get("pos") is Array or r.pos.size()!=2):
			return {}
	return d


func home_address(game, door: Vector2i, saved: Array) -> Vector2i:
	if saved.size()==2:
		return Vector2i(saved[0],saved[1])
	# В первой версии в файле записывалась только клетка у двери.
	for b in game.town.placed:
		if b.kind=="house" and b.door==door and not b.has("matched"):
			b.matched = true
			return b.tile
	return door


func restore(game) -> void:
	if path.is_empty():
		return
	var d := read_data(path)
	if not blocked and d.is_empty():
		d = read_data(path+".bak")
		if not d.is_empty():
			if FileAccess.file_exists(path):
				DirAccess.rename_absolute(path,path+".broken")
			game.hud.toast("Город восстановлен из копии")
		elif FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak"):
			blocked = true
	if blocked:
		game.hud.toast("Город не прочитан. Запись отключена")
		return
	if d.is_empty():
		return
	var city = game.city
	var rooms = game.rooms
	for row in d.entries:
		var tile := Vector2i(int(row[1]),int(row[2]))
		if not game.town.check_site(row[0],tile,null,[]).is_empty():
			blocked = true
			game.hud.toast("Карта изменилась. Запись отключена")
			return
		game.town.add_prop(row[0],tile,int(row[3])%4,clampi(int(row[4]),0,3),true,true)
		if row.size()==6:
			var b: Dictionary = game.town.placed.back()
			for i in clampi(int(row[5]),0,2):
				if Town.Catalog.next_cost(b.kind,b.level):
					game.town.upgrade(b)
	city.money = maxi(0,int(d.get("cash",480)))
	city.hour = clampf(float(d.get("hour",10)),0,23.999)
	city.day = maxi(1,int(d.get("day",1)))
	city.tax_time = clampf(float(d.get("tax",0)),0,city.DAY)
	city.locked = clampi(int(d.get("locked",0)),0,d.entries.size())
	city.visitor_total = int(d.get("total",0))
	city.saved_profiles = d.people
	for r in city.residents:
		var profile: Dictionary = d.people.get(r.id,{})
		for k in ["love","pet_day","talk_day","quest","quest_at"]:
			r[k] = int(profile.get(k,0))
	for id in d.people:
		var p: Dictionary = d.people[id]
		if not p.has("serial"):
			continue
		var order := {"serial":int(p.serial),"home":Vector2i(p.home[0],p.home[1]),"title":str(p.title),"id":id}
		order.address = home_address(game,order.home,p.get("address",[]))
		city.spawn_guest(order,p.moving)
		var pos := Vector3(p.pos[0],0,p.pos[1])
		if game.town.can_move(pos):
			pos.y = game.town.ground_height(pos)
			game.cats.back().position = pos
	for row in d.queue:
		var door := Vector2i(row[2],row[3])
		city.orders.append({"serial":int(row[0]),"home":door,"id":"guest"+str(int(row[0])),"title":row[1],
			"address":home_address(game,door,row.slice(4))})
	city.assign_jobs()
	for n in d.owned:
		if int(n) not in city.wardrobe:
			city.wardrobe.append(int(n))
	for n in d.furniture:
		rooms.furnish(int(n))
	rooms.set_outfit(int(d.get("outfit",0)))
	var at := Vector3(d.mayor[0],0,d.mayor[1])
	if game.town.can_move(at):
		at.y = game.town.ground_height(at)
		game.mayor.position = at
		game.mayor.rotation.y = float(d.mayor[2])
	game.yaw = float(d.get("yaw",0))
	game.pitch = float(d.get("pitch",0.274))
	game.zoom = float(d.get("zoom",5.85))
