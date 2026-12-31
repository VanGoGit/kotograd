extends SceneTree
## godot --headless --path . -s res://tests/mobility_test.gd
## Настоящие сети, рейсы, пассажиры и уровни земли без чтения сохранения.
const D = preload("res://scripts/defs.gd")
const Simulation = preload("res://scripts/harbor/simulation.gd")
const Mobility = preload("res://scripts/harbor/mobility.gd")
const Cat = preload("res://scripts/harbor/people_actor.gd")
const Land = preload("res://scripts/harbor/terrain_land.gd")
const W := D.W
const CROSS := 17 * W + 15
const JUNCTION := 23 * W + 15
const AIR := 6 * W + 5
const RAIL := 16 * W + 8
var stage := Scene.new()
var world := Simulation.new()
var mobility := Mobility.new()
var failures := 0
var logger := Errors.new()


class Errors extends Logger:
	var count := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _why: String, _editor: bool, _type: int, _traces: Array[ScriptBacktrace]) -> void:
		count += 1

	func _log_message(_message: String, _error: bool) -> void:
		pass


class Scene extends Node3D:
	var mayor := Cat.new()
	var camera := Camera3D.new()
	var land := Land.new()
	var world: Simulation
	var focus := Vector3.ZERO
	var overview := true

	func at(wp: Vector2) -> Vector3:
		return Vector3(wp.x * 0.2, land.height_at(wp, world.objs), wp.y * 0.2)

	func pixel(p: Vector3) -> Vector2:
		return Vector2(p.x, p.z) * 5

	func cell(i: int) -> Vector3:
		return at(Vector2(i % W, i / W) * D.T + Vector2(8, 8))

	func walkable(p: Vector3) -> bool:
		var t := Vector2i((pixel(p) / D.T).floor())
		return world.in_map(t.x, t.y) and world.walkable_idx(t.y * W + t.x)

	func play(_kind, _speed := 1.0, _volume := 0.0) -> void:
		pass

	func toast(_text, _important := false, _soft := false) -> void:
		pass

	func refresh_tools() -> void:
		pass

	func on_unlocked() -> void:
		pass


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, msg: String) -> void:
	if not condition:
		print("FAIL ", msg)
		failures += 1


func _run() -> void:
	OS.add_logger(logger)
	seed(781)
	root.add_child(stage)
	stage.world = world
	for node in [world, stage.camera, stage.mayor, mobility]:
		stage.add_child(node)
	world.set_process(false)
	stage.mayor.setup("ginger", Cat.TUXEDO, true)
	stage.camera.current = true
	world.sound = stage
	world.terrain.resize(D.W * D.H)
	world.objs.resize(D.W * D.H)
	world.transit = Simulation.Transit.new(world)
	world.boats = Simulation.Boats.new(world)
	world.time = 0.226
	mobility.setup(world, stage)
	_build()
	_test_traffic()
	_test_transit()
	_test_mayor()
	_test_bend()
	_test_mayor_train()
	_test_ferry()
	_test_demolition()
	stage.queue_free()
	await process_frame
	await process_frame
	await _test_station_card()
	OS.remove_logger(logger)
	print("Mobility: ", failures, " failures, ", logger.count, " engine errors")
	quit(1 if failures + logger.count > 0 else 0)


func _build() -> void:
	for i in range(32 * W, D.H * W):
		world.terrain[i] = D.WATER
	for x in range(3, 42):
		world.place_obj(23 * W + x, "highway" if x >= 36 else "road", 0, 0)
	for y in range(13, 27):
		world.place_obj(y * W + 15, "crossing" if y == 17 else "road", 0, 0)
	for x in range(6, 30):
		if x != 15:
			world.place_obj(17 * W + x, "rail", 0, 0)
	for site in [RAIL, RAIL + 19]:
		world.place_obj(site, "platform", 0, 0)
	world.place_obj(AIR, "airport", 0, 0).turn = 1
	world.place_obj(AIR + 55, "airport", 0, 0)
	world.place_obj(AIR + 16, "helipad", 0, 0)
	world.place_obj(22 * W + 5, "house", 0, 0)
	world.place_obj(22 * W + 7, "parking", 0, 0)
	world.place_obj(21 * W + 10, "garage", 0, 0)
	world.place_obj(31 * W + 6, "boatdock", 0, 0)
	world.place_obj(30 * W + 11, "marina", 0, 0)
	world.recalc()
	stage.land.update_soil(world.terrain)
	for i in world.objs.size():
		stage.land.refresh_foundation(i, world.objs[i])
	stage.focus = stage.cell(JUNCTION)
	stage.mayor.position = stage.cell(25 * W + 8)


func _passenger(start: int, end: int) -> Dictionary:
	return {"at": start, "home": -1, "job": -1, "state": "in", "car": "", "trip": {"to": end, "goal": null}}


func _count(prefix: String) -> int:
	var result := 0
	for group in mobility.get_children():
		if not group is MultiMeshInstance3D:
			continue
		var key := String(group.name)
		if key == prefix or (key.begins_with(prefix) and key.length() == prefix.length() + 6):
			result += group.multimesh.visible_instance_count
	return result


func _test_driver() -> void:
	var parts := {"light":"out_beacon","light_pair":"out_headlights","foam":"out_wake"}
	for key in parts:
		_check(Mobility.Models.make(key,Color.WHITE) == Cat.Studio.mesh(parts[key]),"Shared model "+key)
	# В белом кабриолете должна быть та же трёхцветная кошка, что и на улице.
	var look := Cat.portrait("calico", true)
	var shell := Mobility.Models.make("convertible", Color.WHITE)
	var head := Transform3D.IDENTITY
	var eyes := Transform3D.IDENTITY
	var car := Transform3D.IDENTITY
	for group in mobility._batch._groups.values():
		if group.mesh.visible_instance_count != 1:
			continue
		if group.mesh.mesh == look.head:
			head = group.poses[0]
		if group.mesh.mesh == look.eyes:
			eyes = group.poses[0]
		if group.mesh.mesh == shell:
			car = group.poses[0]
	_check(head != Transform3D.IDENTITY and eyes != Transform3D.IDENTITY, "driver has pedestrian coat and eyes")
	_check(eyes.is_equal_approx(head.translated_local(Vector3.UP * 0.015)), "driver eyes follow head")
	var local := car.orthonormalized().affine_inverse() * head
	var bounds: AABB = local * look.head.get_aabb()
	_check(head.basis.get_scale().is_equal_approx(Vector3.ONE * Cat.SIZE), "driver keeps pedestrian size")
	_check(bounds.size.x < shell.get_aabb().size.x * car.basis.x.length() and absf(local.origin.z) < 0.19
			and local.origin.y > 0.8 and local.origin.y < 1.0, "driver fits cockpit above windscreen")
	for kind in ["car", "taxi", "police", "sport", "convertible", "bus", "truck", "van", "mail",
			"ambulance", "cargo", "empty", "fire", "boat", "yacht"]:
		var seated := Mobility.driver_pose(kind)
		_check(seated.basis.is_equal_approx(local.basis), "same driver proportions / " + kind)
		if kind in ["boat", "yacht"]:
			continue
		var body := Mobility.Models.make(kind, Color.WHITE).get_aabb()
		_check(body.size.x * Mobility.CITY_BODY.x < 1.2, "oncoming vehicles clear each other / " + kind)
		_check(body.size.x * Mobility.EXPRESS_BODY.x < 0.6, "express lanes clear each other / " + kind)
		if kind != "convertible":
			_check((seated * look.head.get_aabb()).end.y < body.end.y, "ears inside cabin / " + kind)


func _test_traffic() -> void:
	var route: Array = world.paths.road_route([23 * W + 3], {23 * W + 41: true})
	for kind in D.SERVICE_COLORS.keys() + ["car", "convertible", "sport", "cargo"]:
		var vehicle := world._make_car(kind, D.SERVICE_COLORS.get(kind, "ed4444"), route, null, -1, -1)
		vehicle.k = 3 * world.cars.size()
		world._car_pos(vehicle)
		world.cars.append(vehicle)
	var driver := {"id": 10, "color": "calico", "state": "drive", "sex": "female"}
	var car: Dictionary = world.cars.filter(func(c): return c.kind == "convertible").front()
	car.cat = driver
	car.color = "ffffff"
	world.dark = 0.4
	world.street_parked = [{"id": 2, "car_tile": 23 * W + 40, "car_dir": "l", "car": "ee8822"}]
	world.lot_colors = {22 * W + 7: D.CAR_COLORS.slice(0, 4), 21 * W + 10: D.CAR_COLORS}
	var center: Vector3 = mobility.vehicle_pos(driver)
	stage.focus = center
	stage.overview = false
	stage.camera.position = center + Vector3(1, 4, 7)
	stage.camera.look_at(center)
	mobility.sync(0.1)
	_test_driver()
	_check(is_same(mobility.pick(stage.camera.unproject_position(center + Vector3.UP * 0.44)), car), "screen picks original car")
	_check(mobility.pick(Vector2(-1000, -1000)) == null, "empty screen")
	_check(_count("traffic") == 4 and _count("gate") == 2 and _count("boom") == 2, "road controls")
	_check(_count("ramp") == 1 and _count("entrance") == 3 and _count("driveway") == 1, "driveways")
	_check(_count("car") == 13 and _count("sport") == 2, "parked cars")
	_check(_count("light_pair") == world.cars.size() * 2 and _count("cargo") == 1, "lamps and freight")
	var nodes := mobility.get_child_count()
	mobility.sync(0.1)
	_check(mobility.get_child_count() == nodes, "mesh reuse")
	stage.mayor.set_winter(true)
	mobility.sync(0)
	_check(_count("driver_hat_") == 1, "winter hat only in open cockpit")
	stage.mayor.set_winter(false)
	mobility.sync(0)
	_check(_count("driver_hat_") == 0, "clear winter hat batch")
	var closed := _count("glass_car")
	car.hw = true
	mobility.sync(0)
	_check(_count("glass_car") == closed + 1 and _count("driver_head_calico") == 0, "express windshield")
	car.hw = false
	mobility.sync(0)
	_check(_count("glass_car") == closed and _count("driver_head_calico") == 1, "driver back on city street")
	_test_driver()
	world.cars[-1].dropped = true
	mobility.sync(0)
	_check(_count("cargo") == 0 and _count("empty") == 1, "unloaded truck")
	world.cars.clear()
	world.rebuild_maps()
	var before := world.light_state(JUNCTION, true)
	var approach := world._make_car("car", "ee5566", route, null, -1, -1)
	approach.k = 11
	approach.prog = 0.45
	world._car_pos(approach)
	for step in 19:
		var phase := world.light_state(JUNCTION, true)
		_check(world._must_stop(approach) == (phase != 2), "traffic reacts to phase")
		world._light_clock += 0.25
		mobility.sync(0.25)
	_check(before != world.light_state(JUNCTION, true), "traffic lamps cycle")
	stage.overview = true


func _test_transit() -> void:
	var rail := _passenger(RAIL, RAIL + 19)
	var air := _passenger(AIR, AIR + 55)
	world.cats = [rail, air]
	world.rebuild_maps()
	world.transit.update(0.01)
	world.boats.rebuild()
	for boat in world.boats.boats:
		world.boats._set_sail(boat)
		boat.cat = true
	world.transit._heli_depart(world.transit.helis[0])
	mobility.sync(0.01)
	_check(_count("train") == 1 and _count("coach") == 3, "whole train")
	_check(_count("boat") == 1 and _count("yacht") == 3 and _count("foam") == 4, "marina wakes")
	_check(_count("plane") == 1 and _count("heli") == 3 and _count("rotor") == 6, "airport")
	_check(rail.state == "ride" and air.state == "ride", "boarding")
	var crossed := false
	var tallest := 0.0
	for i in 190:
		world.anim_time += 0.1
		world.transit.update(0.1)
		world.boats.update(0.1)
		mobility.sync(0.1)
		if world.transit.closed.has(CROSS) and mobility._signals._gates[0][2] == 0.0:
			crossed = true
		var point = mobility.vehicle_pos(air)
		if point != null:
			tallest = maxf(tallest, point.y)
	_check(crossed and mobility._signals._gates[0][2] > 1, "crossing closes and opens")
	_check(tallest > 19 and _count("plane") == 0, "flight ends at runway")
	_check(rail.at == RAIL + 19 and air.at == AIR + 55 and world.transit.rides == 2, "passengers arrive")


func _wheels(count: int) -> void:
	var ride = mobility._driver
	_check(ride.wheels.size() == count, ride.kind + " axle count")
	for wheel in ride.wheels:
		_check(wheel.is_visible_in_tree() and wheel.mesh != null, ride.kind + " visible wheel mesh")
		if wheel.mesh:
			var radius: float = wheel.mesh.get_aabb().size.y*wheel.scale.y*0.5
			_check(is_equal_approx(radius,ride.wheel_radius) and is_equal_approx(radius,wheel.position.y),
					ride.kind + " tyre meets road")
			_check(is_equal_approx(wheel.basis.y.normalized().z,sin(ride.phase)), ride.kind + " wheel rotation")


func _test_mayor() -> void:
	for kind in ["car", "bike"]:
		var start := stage.mayor.position
		mobility.toggle(kind)
		_wheels(2 if kind == "bike" else 4)
		for i in 26:
			mobility.drive(Vector3.RIGHT, 0.032)
		_wheels(2 if kind == "bike" else 4)
		_check(mobility.mode == kind and stage.mayor.position.x > start.x + 1.5, kind + " moves")
		mobility.toggle(kind)
		_check(mobility.mode.is_empty() and stage.mayor.tail.visible, kind + " leaves")
	stage.mayor.set_winter(true)
	mobility.toggle("bus")
	_check(mobility.mode == "bus" and world.cars.size() == 1, "bus joins simulation")
	_check(mobility._driver.rider.winter, "bus passenger wears winter clothes")
	stage.mayor.set_winter(false)
	var at := stage.mayor.position
	for i in 19:
		world._light_clock += 0.05
		world._update_cars(0.05)
		mobility.sync(0.05)
	_check(stage.mayor.position.distance_to(at) > 1.2, "mayor follows service route")
	_check(not mobility._driver.rider.winter, "bus passenger changes clothes with mayor")
	_wheels(4)
	mobility.toggle("")
	_check(world.cars.is_empty(), "excursion removed")
	var dry := stage.mayor.position
	mobility.toggle("boat")
	at = stage.mayor.position
	mobility.sync(0.5)
	_check(mobility.mode == "boat" and stage.mayor.position.distance_to(at) > 1.2, "coastal cruise")
	_check(stage.walkable(mobility.safe_position()), "save on dry land")
	mobility.toggle("boat")
	_check(stage.mayor.position.is_equal_approx(dry), "boat returns to origin")


func _test_bend() -> void:
	var route := [Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 3), Vector2i(2, 4)]
	var service := {"k": 0, "prog": 0.0, "route": route}
	var center := Vector2(32, 32)
	for j in world.transit.TRAIN_LEN:
		var before := Transform2D.IDENTITY
		for i in 41:
			var progress: float = 0.5 + i / 40.0 + j * world.transit.GAP / D.T
			service.k = floori(progress)
			service.prog = progress - service.k
			var pose: Transform2D = mobility._rail.segment(service, j)
			_check(absf(pose.origin.distance_to(center) - 8) < 0.001, "wheels stay on curved track")
			if i > 0:
				_check(absf(before.x.angle_to(pose.x)) < 0.051, "continuous coach heading")
			before = pose


func _test_mayor_train() -> void:
	_check(mobility.stations(RAIL) == [RAIL + 19], "connected platforms")
	_check(mobility.stations(AIR).is_empty() and mobility.stations(-1).is_empty(), "rail stations only")
	mobility.board(AIR, RAIL)
	_check(mobility.mode.is_empty(), "invalid trip refused")
	var count: int = world.transit.rides
	var residents: int = world.cats.size()
	mobility.board(RAIL, RAIL + 19)
	_check(mobility.mode == "train" and mobility._rail.train == null, "call empty train to departure")
	var rode := false
	for tick in 330:
		world.transit.update(0.1)
		mobility.sync(0.1)
		var service = mobility._rail.train
		if service != null and service.mode == "move":
			rode = true
			var real := stage.at(Vector2(service.hx, service.hy))
			_check(stage.mayor.position.distance_to(real) < 0.81, "rider follows real train")
			_check(stage.walkable(mobility.safe_position()), "save beside railway")
		if mobility.mode.is_empty():
			break
	_check(rode and mobility.mode.is_empty(), "rail ride finished")
	_check(stage.mayor.position.distance_to(stage.cell(RAIL + 19)) < 4.8, "arrival at selected station")
	_check(world.transit.rides == count + 1 and world.cats.size() == residents, "one ride, no phantom residents")
	mobility.board(RAIL + 19, RAIL)
	mobility.sync(0.1)
	var service = mobility._rail.train
	_check(service != null and service.passengers.size() == 1, "board waiting train")
	mobility.toggle("train")
	_check(service.passengers.is_empty() and stage.mayor.tail.visible and mobility.mode.is_empty(), "exit before departure")
	mobility.board(RAIL + 19, RAIL)
	world.remove_obj(world.objs[CROSS])
	world.recalc()
	mobility.sync(0.1)
	_check(mobility.stations(RAIL).is_empty(), "railway cut")
	_check(mobility.mode.is_empty() and stage.walkable(stage.mayor.position), "network lost safely")
	world.place_obj(CROSS, "crossing", 0, 0)
	world.recalc()


func _test_ferry() -> void:
	var pier := 31 * W + 21
	world.cats.clear()
	world.ui = stage
	world.place_obj(pier, "pier", 0, 0)
	world.recalc()
	world.rebuild_maps()
	_check(mobility.ferry_pier() == pier and mobility.ferry_pos() == null, "find pier before arrival")
	world.cats_ai.spawn_cat()
	var before := JSON.stringify(world.cats)
	stage.mayor.set_winter(true)
	mobility.sync(0.016)
	_check(mobility._passenger.winter, "newcomer dressed for winter")
	stage.mayor.set_winter(false)
	var at: Vector3 = mobility.ferry_pos()
	_check(not mobility.ferry_name().is_empty(), "named newcomer")
	var dist := stage.cell(pier).distance_to(at)
	for tick in 37:
		mobility.sync(0.1)
	_check(stage.cell(pier).distance_to(mobility.ferry_pos()) < dist - 5, "ferry approaches pier")
	for tick in 44:
		mobility.sync(0.1)
	_check(mobility.ferry_pos() == null and mobility.ferry_name().is_empty(), "ferry leaves")
	_check(before == JSON.stringify(world.cats), "no side effects on residents")
	world.cats_ai.spawn_cat()
	mobility.sync(0.1)
	world.remove_obj(world.objs[pier])
	world.recalc()
	mobility.sync(0.1)
	_check(mobility.ferry_pos() == null and mobility.ferry_pier() != pier, "removed pier clears arrival")


func _test_demolition() -> void:
	mobility.toggle("bus")
	for obj in world.objs:
		if obj != null and obj.t in ["road", "crossing", "highway", "rail", "marina", "boatdock"]:
			world.remove_obj(obj)
	world.recalc()
	world._update_cars(0.1)
	world.boats.rebuild()
	mobility.sync(0.1)
	_check(mobility.mode.is_empty() and stage.walkable(stage.mayor.position), "bus route removed safely")
	_check(_count("train") + _count("coach") + _count("boat") + _count("yacht") == 0, "fleet leaves")
	_check(_count("traffic") + _count("gate") + _count("boom") + _count("ramp") == 0, "signals removed")
	mobility.toggle("bus")
	_check(mobility.mode.is_empty(), "no bus on empty roads")


func _test_station_card() -> void:
	OS.set_environment("KOTO_TEST", "1")
	var game = load("res://scenes/harbor.tscn").instantiate()
	game.music.ready.connect(func(): game.music._sfx.clear())
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var w = game.world
	_check(not w.saves.enabled, "isolated UI test")
	var origin := 4 * W + 4
	var dest := origin + 8
	for y in range(2, 8):
		for x in range(2, 15):
			var i := y * W + x
			if w.objs[i] != null:
				w.remove_obj(w.objs[i])
			w.terrain[i] = D.GRASS
	for x in range(4, 13):
		w.place_obj(6 * W + x, "rail", 0, 0)
	w.place_obj(origin, "station", 0, 0)
	w.place_obj(dest, "station", 0, 0)
	w.place_obj(origin + 4, "house", 0, 0)
	w.recalc()
	w.rebuild_maps()
	game.terrain.rebuild()
	game.ui.inspect(origin + 1)
	_check(game.ui.rail.visible, "station card offers train")
	game.ui.rail.pressed.emit()
	var clicked := false
	for button in game.ui.transient.find_children("*", "Button", true, false):
		if button.text.contains(game.ui.address(dest)):
			button.pressed.emit()
			clicked = true
			break
	_check(clicked and game.mobility.mode == "train", "destination button boards train")
	game.mobility.sync(0.05)
	_test_cab_camera(game)
	game.ui.ride("train")
	_check(game.mobility.mode.is_empty(), "UI exits train")
	w.cats_ai.spawn_cat()
	game.mobility.sync(0.05)
	var ferry = game.mobility.ferry_pos()
	_check(ferry != null, "resident welcome in main scene")
	if ferry != null:
		game.ui.pier()
		_check(game.overview and game.pixel(game.focus).is_equal_approx(game.pixel(ferry)), "find ferry from UI")
	game.queue_free()
	await process_frame
	# Flush any in-flight sound from the trip before closing AudioServer.
	await create_timer(0.18).timeout


func _test_cab_camera(game) -> void:
	var rail = game.mobility._rail
	_check(rail.train != null, "mayor starts on board")
	if rail.train == null:
		return
	game.world.speed = 1
	rail.train.dwell = 0.05
	game.position_camera(0)
	var frames := 0
	var cab_drift := 0.0
	var coach_drift := 0.0
	var camera_drift := 0.0
	for tick in 160:
		var dt: float = [1.0 / 60, 1.0 / 120, 1.0 / 30, 1.0 / 65][tick % 4]
		game._process(dt)
		if rail.train == null or rail.train.k >= 6:
			break
		var head: float = rail.train.hx * 0.2
		cab_drift = maxf(cab_drift, absf(rail._cab.position.x - head))
		var coaches = game.mobility._batch._groups.get("coach")
		if coaches != null:
			for j in coaches.mesh.visible_instance_count:
				_check(coaches.poses[j].origin.x < head - 1.2, "leaving the terminus never sends a coach through the cab")
		if rail.train.k < 3:
			continue
		for j in 3:
			var expected: float = head - (j + 1) * game.world.transit.GAP * 0.2
			coach_drift = maxf(coach_drift, absf(coaches.poses[j].origin.x - expected))
		camera_drift = maxf(camera_drift, absf(game.focus.x - game.mayor.position.x))
		frames += 1
		if frames == 22:
			var seat: Vector3 = game.mayor.position
			game.world.speed = 0
			game._process(0.1)
			_check(game.mayor.position == seat, "no drifting while train is paused")
			game.world.speed = 3
	_check(frames > 20, "travelled at varying frame rates")
	_check(cab_drift < 0.001 and coach_drift < 0.001, "no pixel steps in cab or coaches")
	_check(camera_drift < 0.001, "camera and passenger share the same frame")
