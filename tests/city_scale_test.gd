extends SceneTree
## Регрессии больших городов без внешнего сохранения и порогов времени.
const World = preload("res://scripts/world.gd")
const D = preload("res://scripts/defs.gd")
const Monitor = preload("res://tests/harbor_life_test.gd").Monitor
const W := D.W
var failures := 0


class FullScan extends KotoWorld:
	func _near_cars(_pos: Vector2, _radius: float) -> Array:
		return cars


class ClockProbe extends KotoWorld:
	var steps := 0
	var elapsed := 0.0

	func _step(dt: float) -> void:
		steps += 1
		elapsed += dt


class Walkers extends KotoWorld.CatsAI:
	var occupied := []

	func _update_cat(c: Dictionary, _dt: float) -> void:
		match c.id:
			1:
				occupied.append(_standing_at(4, 5, c))
				c.state = "idle"
			2:
				c.state = "walk"
			3:
				occupied.append(_standing_at(3, 5, c))
				occupied.append(_standing_at(4, 5, c))


func _initialize() -> void:
	var errors := Monitor.new()
	OS.add_logger(errors)
	_clock()
	_routes()
	_walkers()
	_changed_road()
	_traffic()
	_parking()
	_passengers()
	_jobs()
	OS.remove_logger(errors)
	print("city_scale_test checks_failed=", failures, " errors=", errors.faults)
	quit(1 if failures or errors.faults else 0)


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _clock() -> void:
	var w := ClockProbe.new()
	w.speed = 3
	w._process(0.1)
	_check(w.steps == 6 and is_equal_approx(w.elapsed, 0.3), "No extra tick or time loss on slow frames at 3x")
	w.free()


func _empty(w: KotoWorld) -> void:
	w.terrain.resize(W * D.H)
	w.terrain.fill(D.WATER)
	w.objs.resize(W * D.H)


func _routes() -> void:
	var w := World.new()
	_empty(w)
	var i := 10 * W + 10
	for x in 6:
		w.place_obj(i + x, "road", 0, 0)
	w.place_obj(i + W, "rail", 0, 0)
	var path = w.paths.walk_path(10, 10, {i + W: true, i + 5: true})
	_check(path != null and path.size() == 5 and path.back() == Vector2i(15, 10), "Cheaper entrance beats the nearest rail")
	_check(w.paths.walk_path(10, 10, {i: true}) == [], "Already at destination")
	_check(w.paths.road_route([i], {i + 5: true}).size() == 6, "Road includes both endpoints")
	_check(w.paths.road_route([i], {i + 5: true}, {i + 3: true}) == null, "Detour observes an excluded road")
	w.remove_obj(w.objs[i + 3])
	_check(w.paths.walk_path(10, 10, {i + 5: true}) == null, "No walking across water after demolition")
	_check(w.paths.road_route([i], {i + 5: true}) == null, "Demolition disconnects roads")
	w.place_obj(i + 3, "road", 0, 0)
	_check(w.paths.walk_path(10, 10, {i + 5: true}).size() == 5, "Restored bridge is walkable")
	_check(w.paths.walk_path(9, 10, {i: true}) == [Vector2i(10, 10)], "Can leave a newly blocked origin")
	_check(w.paths.walk_path(10, 10, {i - 1: true}) == null, "Blocked origin stays blocked for other residents")
	w.remove_obj(w.objs[i + W])
	for x in 6:
		w.place_obj(i + 2 * W + x, "road", 0, 0)
		w.place_obj(i + W + x, "road", 0, 0)
	w._cong[i + 2] = 3
	path = w.paths.road_route([i], {i + 5: true})
	_check(not path.has(Vector2i(12, 10)), "Route changes with congestion")
	w._cong.clear()
	_check(w.paths.road_route([i], {i + 5: true}).size() == 6, "Route recovers when congestion clears")
	w.remove_obj(w.objs[i + 2])
	w.place_obj(i + 2, "rail", 0, 0)
	path = w.paths.walk_path(10, 10, {i + 5: true})
	_check(path != null and path.size() == 7 and not path.has(Vector2i(12, 10)), "A longer walk avoids costly rails")
	w.free()


func _walkers() -> void:
	var w := World.new()
	_empty(w)
	w.cats = [
		{"id": 1, "x": 3.0, "y": 5.0, "state": "walk"},
		{"id": 2, "x": 4.0, "y": 5.0, "state": "sleep"},
		{"id": 3, "x": 5.0, "y": 5.0, "state": "walk"},
	]
	var ai := Walkers.new(w)
	ai.update_all(0.05)
	_check(ai.occupied == [true, true, false], "Arrivals and departures affect the next walker on the same step")
	_check(not ai._standing_at(3, 5, w.cats[0]), "A resident does not block itself")
	w.free()


func _flow(w: KotoWorld) -> void:
	_empty(w)
	var across := []
	var along := []
	for x in range(2, 43):
		w.place_obj(22 * W + x, "highway" if x >= 25 and x < 30 else "road", 0, 0)
		if x != 22:
			w.place_obj(x * W + 22, "road", 0, 0)
		across.append(Vector2i(x, 22))
		along.append(Vector2i(22, x))
	w.recalc()
	w.street_parked = [{"car_tile": 22 * W + 16}]
	seed(8127)
	for line in [across, along]:
		for direction in 2:
			var route: Array = line.duplicate()
			if direction:
				route.reverse()
			for j in 17:
				var car := w._make_car("car", "fed678", route, null, -1, -1)
				car.k = j * 2
				car.prog = randf()
				w._car_pos(car)
				w.cars.append(car)


func _changed_road() -> void:
	var w := World.new()
	_empty(w)
	var i := 7 * W + 4
	for x in 3:
		w.place_obj(i + x, "road", 0, 0)
	var path := [Vector2i(4, 7), Vector2i(5, 7), Vector2i(6, 7)]
	var car := w._make_car("car", "fed678", path, null, -1, -1)
	w.cars.append(car)
	w._update_cars(0.05)
	w.remove_obj(w.objs[i + 1])
	w.place_obj(i + 1, "highway", 0, 0)
	w._update_cars(0.05)
	_check(car.hw and car.entering_highway, "A new highway affects the current segment")
	w.remove_obj(w.objs[i + 1])
	w._update_cars(0.05)
	_check(w.cars.is_empty(), "Demolition interrupts the route immediately")
	w.free()


func _traffic() -> void:
	var before := failures
	var grid := World.new()
	var scan := FullScan.new()
	_flow(grid)
	_flow(scan)
	for step in 220:
		for w in [grid, scan]:
			seed(701 + step)
			w._update_cars(0.05)
			w._light_clock += 0.05
		if grid.cars.size() != scan.cars.size():
			_check(false, "Arrivals differ at step " + str(step))
			break
		for i in grid.cars.size():
			var a: Dictionary = grid.cars[i]
			var b: Dictionary = scan.cars[i]
			if a.px != b.px or a.py != b.py or a.stopped != b.stopped or a.passing != b.passing:
				_check(false, "Traffic diverged at step %d, car %d" % [step, i])
				break
		if failures > before:
			break
	_check(grid.cars.size() < 68, "Cars reach their destination")
	grid.free()
	scan.free()


func _parking() -> void:
	var w := World.new()
	_empty(w)
	var lot := 4 * W + 4
	w.place_obj(lot, "parking", 0, 0)
	w.place_obj(lot + W, "road", 0, 0)
	var c := {"id": 1, "car": "fed678", "state": "idle", "car_lot": -1, "car_tile": lot + W,
		"home": -1, "job": -1, "dest": {"kind": "wander"}}
	w.cats.append(c)
	w.rebuild_maps()
	w.start_drive(c, lot)
	_check(w.street_parked.is_empty() and w.lot_count[lot] == 1, "Leaving the street reserves a parking space")
	var car := w._make_car("car", c.car, [Vector2i(4, 5)], c, -1, -1)
	car.mode = "lot"
	car.lot = lot
	w.cars.append(car)
	w._update_cars(0.05)
	_check(w.lot_count[lot] == 1 and w.lot_colors[lot] == [c.car], "Arrival uses the reservation exactly once")
	w.start_drive(c, -1)
	_check(w.lot_count.is_empty() and w.lot_colors.is_empty(), "Departure frees the parking space")
	c.dest = {"kind": "wander"}
	w.start_drive(c, lot)
	w._finish_car(car, true)
	_check(w.lot_count.is_empty() and c.car_lot < 0, "A broken route releases the reservation")
	c.dest = {"kind": "wander"}
	w.start_drive(c, lot)
	w.remove_obj(w.objs[lot])
	w.place_obj(lot, "house", 0, 0)
	w._finish_car(car, false)
	_check(w.lot_count.is_empty() and c.car_lot < 0 and c.car_tile == lot + W, "A rebuilt site cannot receive parked cars")
	w.free()


func _passengers() -> void:
	var w := World.new()
	_empty(w)
	w.transit = World.Transit.new(w)
	var first := {"stops": [1, 2], "passengers": []}
	var second := first.duplicate(true)
	for id in 25:
		w.cats.append({"id": id, "state": "in", "at": 1, "trip": {"to": 2}})
	w.transit._board_waiting(first, 1)
	w.transit._board_waiting(second, 1)
	_check(first.passengers.size() == 24 and second.passengers == [w.cats[24]], "Two trains share the same queue in order")
	_check(w.transit._waiting_at(1).is_empty(), "No double boarding")
	w.cats.append({"id": 25, "state": "in", "at": 2, "trip": {"to": 1}})
	w.transit.update(0.05)
	_check(w.transit._waiting_at(2) == [w.cats[25]], "New arrivals are visible on the next transit step")
	w.free()


func _jobs() -> void:
	var w := World.new()
	_empty(w)
	# Дальнее здание идёт первым в списке рабочих мест.
	var far := 4 * W + 4
	var near := 4 * W + 10
	w.place_obj(far, "pier", 0, 0)
	w.place_obj(near, "pier", 0, 0)
	w.recalc()
	for id in 5:
		w.cats.append({"id": id, "name": "Кот", "x": 10.0, "y": 5.0, "state": "walk",
			"home": -1, "job": -1, "car": ""})
	w.rebuild_maps()
	w._assign_jobs()
	_check(w.workers[near] == w.cats.slice(0, 2) and w.workers[far] == w.cats.slice(2, 4), "Nearest jobs fill first")
	_check(w.cats[4].job == -1, "A full workplace cannot take another resident")
	w._assign_jobs()
	_check(w.workers[near].size() == 2 and w.workers[far].size() == 2, "No duplicate workers on a later step")
	w.free()
