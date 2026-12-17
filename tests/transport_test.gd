extends SceneTree
## godot --headless --path . -s res://tests/transport_test.gd
const Transport = preload("res://scripts/island/transport.gd")
const Cat = preload("res://scripts/island/cat.gd")
const Town = preload("res://scripts/island/town.gd")
const Land = preload("res://scripts/island/land.gd")

class World extends Node3D:
	var town := Town.new()
	var mayor := Cat.new()
	var cats := []

var world := World.new()
var transport := Transport.new()
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)


func travel(direction: Vector3, frames: int) -> void:
	for i in frames:
		transport.drive(direction,0.05)
		transport.tick(0.05)


func place(kind: String,tile: Vector2i,turn := 0) -> void:
	var reason := world.town.check_site(kind,tile,null,[])
	check(reason.is_empty(),kind+" "+str(tile)+" "+reason)
	world.town.add_prop(kind,tile,turn,0,true,true)


func check_lines() -> void:
	var gap := Vector2i(18,19)
	for x in [16,17,19,20,21]:
		place("rail",Vector2i(x,19))
	for z in [20,21]:
		place("rail",Vector2i(21,z))
	place("station",Vector2i(16,17))
	var station: Dictionary = world.town.venues.back()
	place("platform",Vector2i(22,21))
	var platform: Dictionary = world.town.venues.back()
	place("road",gap)
	check(not transport.connected(station,platform),"Путь прерывается улицей")
	check(transport.routes.trains.is_empty(),"Поезд на разорванной линии")
	place("rail",gap)
	check(world.town.terrain[gap]=="crossing","Нет ж/д переезда на улице")
	check(transport.connected(station,platform),"Нет пути через переезд")
	check(transport.routes.trains.size()==1,"Нет поезда")
	var turn: Dictionary = world.town.surfaces[Vector2i(21,19)]
	check(turn.neighbors==9,"Не появился поворот рельсов")
	var arrived := false
	var on_track := true
	for i in 120:
		transport.tick(0.05)
		var tile := Town.cell(transport.routes.trains[0].model.position)
		arrived = arrived or tile==Vector2i(21,21)
		on_track = on_track and world.town.terrain.get(tile) in ["rail","crossing"]
	check(on_track and arrived,"Поезд съехал с рельсов или не доехал до платформы")
	world.town.undo()
	check(not transport.connected(station,platform) and transport.routes.trains.is_empty(),"Отменённый маршрут сохранился")
	place("airport",Vector2i(3,-33))
	transport.tick(0.1)
	var plane := transport.routes.flight.model
	check(plane.position.y<0.2,"Самолёт улетел без второго аэропорта")
	place("airport",Vector2i(12,-34),1)
	transport.tick(0.1)
	plane = transport.routes.flight.model
	var max_height := 0.0
	var landed := false
	for i in 150:
		transport.tick(0.05)
		max_height = maxf(max_height,plane.position.y)
		landed = landed or (plane.position.x>12 and plane.position.y<0.2)
	check(max_height>6.9 and landed,"Нет рейса до второго аэропорта")
	world.town.undo()
	world.town.undo()
	transport.tick(0.1)
	check(not transport.routes.flight,"Лишний рейс после отмены аэропортов")


func run() -> void:
	root.add_child(world)
	world.add_child(world.town)
	world.add_child(world.mayor)
	world.mayor.setup("ginger",Cat.TUXEDO,true)
	world.mayor.position = Town.point(Vector2i(0,5))
	world.add_child(transport)
	transport.setup(world)
	check(not transport.can_exit(),"Мэр появился в транспорте")
	for tile in [Vector2i(46,0),Vector2i(-46,0),Vector2i(0,-38),Vector2i(8,38),Vector2i(0,Land.PIER_END)]:
		check(not world.town.route(world.mayor.position,tile).is_empty(),"Недоступна часть острова "+str(tile))
		check(world.town.can_move(Town.point(tile)),"Мэр не может двигаться "+str(tile))
	for kind in ["car","bike"]:
		world.mayor.position = Town.point(Vector2i(0,5))
		world.mayor.rotation.y = 0
		transport.toggle(kind)
		check(transport.mode==kind,"Не удалось начать поездку "+kind)
		travel(Vector3.BACK,15)
		check(world.mayor.position.z>8,"Нет движения по улице")
		travel(Vector3.ZERO,10)
		var parked: Vector3 = world.mayor.position
		travel(Vector3.ZERO,4)
		check(parked.is_equal_approx(world.mayor.position),"Транспорт катится после остановки")
		transport.toggle(kind)
		check(transport.mode=="" and world.mayor.tail.visible,"Мэр не вышел из "+kind)
		check(world.town.can_move(world.mayor.position),"Небезопасный выход из "+kind)
	# На открытом газоне ставим препятствие перед машиной.
	world.mayor.position = Town.point(Vector2i(-11,6))
	world.town.add_prop("bench",Vector2i(-11,10),0,0,true,true)
	transport.toggle("car")
	travel(Vector3.BACK,34)
	check(world.mayor.position.z<9.44 and world.mayor.position.z>7.5,"Машина проехала сквозь скамейку")
	world.town.undo()
	travel(Vector3.BACK,8)
	check(world.mayor.position.z>9.5,"Снятый объект по-прежнему мешает проезду")
	transport.toggle("bus")
	var stop: Vector3 = world.mayor.position
	var road_ok := true
	var visited := Rect2()
	for i in 2300:
		transport.tick(0.05)
		visited = visited.expand(Vector2(world.mayor.position.x,world.mayor.position.z))
		road_ok = road_ok and world.town.can_move(world.mayor.position) and world.town.is_road(Town.cell(world.mayor.position))
	check(road_ok,"Автобус покидает улицу")
	check(visited.size.x>67 and visited.size.y>51,"Автобус не посещает все новые кварталы")
	check(world.mayor.position.distance_to(stop)>1.0,"Автобус не движется")
	transport.toggle("")
	check(world.town.can_move(world.mayor.position),"Нельзя выйти из автобуса")
	transport.toggle("boat")
	var afloat := true
	for i in 880:
		transport.tick(0.05)
		var p: Vector3 = world.mayor.position
		afloat = afloat and Land.radius(p.x,p.z)>1.07 and world.town.can_move(transport.safe_position())
	check(afloat,"Неверный маршрут катера или позиция высадки")
	transport.toggle("boat")
	check(Town.cell(world.mayor.position)==Vector2i(0,Land.PIER_END-1),"Катер должен высадить мэра на пирсе")
	check_lines()
	print("Транспорт. Ошибок — ",failures)
	quit(1 if failures else 0)
