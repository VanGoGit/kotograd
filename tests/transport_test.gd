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


func run() -> void:
	root.add_child(world)
	world.add_child(world.town)
	world.add_child(world.mayor)
	world.mayor.setup("ginger",Cat.TUXEDO,true)
	world.mayor.position = Town.point(Vector2i(0,5))
	world.add_child(transport)
	transport.setup(world)
	check(not transport.can_exit(),"Мэр появился в транспорте")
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
	for i in 900:
		transport.tick(0.05)
		road_ok = road_ok and world.town.can_move(world.mayor.position) and world.town.is_road(Town.cell(world.mayor.position))
	check(road_ok,"Автобус покидает улицу")
	check(world.mayor.position.distance_to(stop)>1.0,"Автобус не движется")
	transport.toggle("")
	check(world.town.can_move(world.mayor.position),"Нельзя выйти из автобуса")
	transport.toggle("boat")
	var afloat := true
	for i in 560:
		transport.tick(0.05)
		var p: Vector3 = world.mayor.position
		afloat = afloat and Land.radius(p.x,p.z)>1.07 and world.town.can_move(transport.safe_position())
	check(afloat,"Неверный маршрут катера или позиция высадки")
	transport.toggle("boat")
	check(Town.cell(world.mayor.position)==Vector2i(0,Land.PIER_END-1),"Катер должен высадить мэра на пирсе")
	print("Транспорт. Ошибок — ",failures)
	quit(1 if failures else 0)
