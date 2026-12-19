extends SceneTree
## Два дня в действующей сцене 3D. В кадре остаются настоящие сцена,
## камера, интерфейс и проекция KotoWorld. Не трогаем файлы игрока.
## godot --headless --path . -s res://tests/harbor_life_test.gd
const Game = preload("res://scenes/harbor.tscn")
const D = preload("res://scripts/defs.gd")
const DAYS := 2
const ORIGIN := Vector2i(D.W/2-12,D.H/2-9)

class Monitor extends Logger:
	var faults := 0

	func _log_error(_fn: String, _file: String, _line: int, _code: String, _reason: String, _show: bool, _type: int, _trace: Array[ScriptBacktrace]) -> void:
		faults += 1

	func _log_message(_message: String, _error: bool) -> void:
		pass


var errors := Monitor.new()
var checks := 0
var stage
var world
var seen := {}


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		push_error(message)


func _index(x: int, y: int) -> int:
	return (ORIGIN.y+y)*D.W+ORIGIN.x+x


func _place(kind: String, x: int, y: int, delay := 0.0) -> void:
	var i := _index(x,y)
	var width := D.size_of(kind)
	for dz in width:
		for dx in width:
			if world.objs[i+dz*D.W+dx] != null:
				push_error("Occupied plot at "+str(Vector2i(x+dx,y+dz)))
				return
	world.place_obj(i,kind,x*17+y,delay)


func _district() -> void:
	# Фиксированный квартал вместо сотен вызовов терраформирования city.gd.
	# У причала открытая вода, над прямой линией рельсов три переезда.
	for y in range(-4,30):
		for x in range(-4,29):
			var i := _index(x,y)
			world.objs[i] = null
			world.terrain[i] = D.WATER if y >= 19 else D.GRASS
	for x in 25:
		for y in range(0,17,4):
			_place("road",x,y)
	for x in range(0,25,6):
		for y in 18:
			if y%4 != 0 and not (y == 2 and x in [6,12,18]):
				_place("road",x,y)
	for x in range(1,24):
		_place("crossing" if x%6 == 0 else "rail",x,2)
	for x in [1,23]:
		_place("platform",x,1)
	for x in [2,3,4,5,7,8,9,10,11,13,14,15,16,17,19,20]:
		_place("house",x,1)
	for x in [2,8,14,20]:
		_place("parking",x,3)
	for x in [1,21]:
		_place("airport",x,5)
	for b in [
		["farm",4,5],["cottonfield",7,5],["wheat",10,5],["warehouse",13,5],
		["bakery",16,5],["shop",17,5],["cinema",19,5],["post",20,5],
		["bank",1,9],["icecream",4,9],["cafe",7,9],["domino",8,9],
		["bench",10,9],["flowers",11,9],["fountain",14,9],["palm",15,9],
		["sign",19,9],["hospital",22,9],["market",4,13],
		["cargoport",1,17],["pier",6,18],["boatdock",12,18],["marina",16,17]
	]:
		_place(b[0],b[1],b[2])
	_place("house",16,9,4.0)
	# На складе ещё лежит прошлый урожай хлопка. Для следующего сбора
	# нужен порт, а зерно и овощи должны поехать к городским покупателям.
	world.objs[_index(13,5)].stock = {"cotton":world.economy.DEPOT_CAP}
	world.ground.compute_shore()
	world.recalc()
	world.rebuild_maps()
	for n in 44:
		world.cats_ai.spawn_cat()
	world._assign_jobs()
	# Два реальных пассажира уже подошли ко входам. Без ожидающих
	# отправлений не бывает, а горожане могут весь день выбирать авто.
	for trip in [[0,1,1,23],[1,1,5,21]]:
		var c: Dictionary = world.cats[trip[0]]
		c.dest = {"kind":"trip","b":_index(trip[1],trip[2]),"to":_index(trip[3],trip[2]),"goal":null}
		world.cats_ai._walk_done(c)
	world.rebuild_maps()
	world.parts.clear()
	stage.terrain.rebuild()
	stage.mayor.position = stage.cell(_index(12,8))
	stage.focus = stage.mayor.position
	stage.overview = true
	stage.altitude = 56
	stage.position_camera(0)
	stage.after_edit()


func _town_ok() -> bool:
	if not is_finite(world.coins) or not is_finite(world.food) or not is_finite(world.happy):
		return false
	if world.food < 0 or world.happy < 0 or world.happy > 100:
		return false
	var ids := {}
	for c in world.cats:
		if ids.has(c.id) or not Vector2(c.x,c.y).is_finite() or not world.cats_ai.cat_pos(c).is_finite():
			return false
		ids[c.id] = true
		if c.home < 0 or not world.is_ready(c.home) or c.traits.size() != 2:
			return false
		if c.job >= 0 and not world.is_ready(c.job):
			return false
		var model = stage.people.actor(c)
		if model != null and (not model.transform.is_finite() or model.outfit != world.cats_ai.outfit_key(c)):
			return false
	for car in world.cars:
		if not Vector2(car.px,car.py).is_finite():
			return false
	return stage.camera.transform.is_finite()


func _sample() -> void:
	if world.is_night() and world.dark > 0.2:
		seen.night = true
	if not world.is_night() and world.dark < 0.05:
		seen.daylight = true
	if not world.events.visitors.is_empty() and stage.people.visitors.any(func(v): return v.visible):
		seen.guests = true
	if not world.transit.planes.is_empty():
		seen.flight = true
	if world.transit.trains.any(func(t): return t.k > 1):
		seen.train = true
	if world.boats.boats.any(func(b): return b.state == "out"):
		seen.boat = true
	for car in world.cars:
		if car.has("cargo"):
			seen.cargo = true
		if car.get("cat") != null:
			seen.driving = true
	for c in world.cats:
		if c.state == "in" and c.at == c.job and c.job >= 0:
			seen.shift = true
		if c.state == "ride" and stage.people.actor(c) == null and stage.mobility.vehicle_pos(c) != null:
			seen.boarded = true
		if c.state == "walk" and stage.people.actor(c) != null:
			seen.walk = true
		if c.has("prop"):
			seen.visit = true
		if c.wish != null and c.wish.k == "pet" and not seen.has("pet"):
			var before: int = world.wishes_done
			stage.ui.pet(c)
			seen.pet = world.wishes_done == before+1 and c.pet > 0
			world.info_target = null


func _run() -> void:
	var start := Time.get_ticks_msec()
	OS.set_environment("KOTO_TEST","1")
	OS.add_logger(errors)
	stage = Game.instantiate()
	root.add_child(stage)
	world = stage.world
	_check(stage.started and not world.saves.enabled,"Test scene started with saves disabled")
	stage.music._sfx.clear()
	seed(62451)
	stage.ui.set_zen(false,false)
	world.inhabited = false
	world.new_game()
	world.unlimited = false
	world.time = 0.16
	world.profile = {}
	stage.requests.setup(stage)
	_district()
	_check(world.cats.size() == 44 and world.economy.employed_count() > 0,"Jobs and homes")
	_check(world.patios.has(_index(8,9)),"Cafe and domino terrace")
	_check(world.transit.connected(_index(1,1),_index(23,1)),"Rail line crosses roads")
	_check(world.transit.connected(_index(1,5),_index(21,5)),"Air route")
	_check(world.paths.road_route([_index(0,0)],{_index(24,16):true}) != null,"Contiguous streets")
	_check(world.events.force("market"),"Farmers' market")
	var first_day: int = world.day
	var first_food: float = world.food
	var first_cash: float = world.coins
	var first_clock: float = world.time
	world.speed = 0
	stage._process(0.1)
	_check(world.time == first_clock and world.day == first_day,"Pause freezes time")
	# Рендер обновляем каждую игровую секунду. Обычный внутренний шаг
	# симуляции 0.05 с сохраняется даже при тестовом ускорении.
	world.speed = 10
	for frame in int(D.DAY_LEN*DAYS):
		stage._process(0.1)
		_sample()
		if frame%60 == 0 and (errors.faults > 0 or not _town_ok()):
			_check(false,"Invalid live state at frame "+str(frame))
			break
	world.speed = 1
	_check(world.day-first_day == DAYS and seen.has("night") and seen.has("daylight"),"Day and night")
	_check(world.cats.size() >= 44 and world.stats.constructing.is_empty(),"Residents kept, construction complete")
	_check(seen.has("walk") and seen.has("shift") and seen.has("visit"),"Walking, working, visiting")
	_check(seen.has("guests") and world.events_seen > 0,"Event guests in 3D")
	_check(world.economy.income > 0 and world.coins > first_cash and world.food > first_food,"Economy and food")
	_check(seen.has("cargo") and world.deliveries > 0,"Freight dispatched and delivered")
	_check(seen.has("driving") and seen.has("train") and seen.has("boat") and seen.has("flight"),"Road, rail, water and air traffic")
	_check(seen.has("boarded") and world.transit.rides >= 2,"Public transport passengers")
	_check(world.exported > 0,"Surplus exported")
	_check(world.wishes_done > 0 and world.friendships > 0,"Social simulation")
	_check(world.goals.done.size() > 0 and _town_ok(),"Goals and finite agent coordinates")
	var house := _index(16,9)
	var cost: int = world.upgrade_cost(house)
	var coins: float = world.coins
	var beds: int = world.stats.cap
	_check(cost > 0 and world.upgrade(house) and world.coins == coins-cost and world.stats.cap > beds,"Paid upgrade raises housing capacity")
	stage.after_edit()
	var c: Dictionary = world.cats[0]
	world.cats_ai.set_look(c,"cloth","aloha")
	world.cats_ai.set_look(c,"acc","glasses")
	stage.requests.talk(c)
	var doc: Dictionary = JSON.parse_string(world.saves.serialize())
	_check(world.saves._check_save(doc),"Archive passes validation")
	_check(doc.cats.size() == world.cats.size() and doc.day == world.day,"Population and clock saved")
	_check(doc.mayor.requests.has(str(c.id)) and doc.cats[0].cloth == "aloha","Mayor and wardrobe saved")
	print("harbor_life_test days=",world.day-first_day," residents=",world.cats.size()," employed=",world.economy.employed_count()," deliveries=",world.deliveries," exports=",world.exported," rides=",world.transit.rides," wishes=",world.wishes_done," friendships=",world.friendships," events=",world.events_seen," seen=",seen)
	var counters := [world.cats.size(),world.deliveries,world.exported,world.transit.rides,world.friendships,world.wishes_done,world.day]
	world.saves._apply_save(doc)
	world.recalc()
	world.rebuild_maps()
	stage.requests.setup(stage)
	_check(counters == [world.cats.size(),world.deliveries,world.exported,world.transit.rides,world.friendships,world.wishes_done,world.day],"Simulation counters restored")
	_check(world.cats[0].cloth == "aloha" and world.cats[0].acc == "glasses","Restored wardrobe")
	_check(world.objs[house].lvl == 2 and world.stats.cap > beds,"Restored building level")
	for frame in 30:
		stage._process(0.1)
	_check(_town_ok(),"Loaded city keeps running in 3D")
	stage.free()
	OS.remove_logger(errors)
	print("harbor_life_test checks=",checks," errors=",errors.faults," time=",(Time.get_ticks_msec()-start)/1000.0)
	quit(1 if errors.faults else 0)
