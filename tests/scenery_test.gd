extends SceneTree
## godot --headless --path . -s res://tests/scenery_test.gd
const Land = preload("res://scripts/island/land.gd")
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func run() -> void:
	var island := Node3D.new()
	root.add_child(island)
	var camera := Camera3D.new()
	island.add_child(camera)
	var land := Land.new()
	land.build(island)
	for material in [land.sea,land.scenery.waterfall,land.scenery.drops]:
		check(not material.shader.get_shader_uniform_list().is_empty(),"Не прочитан шейдер "+material.shader.resource_path)
	for z in range(-25,26):
		for x in range(-30,31):
			check(not (Land.road(x,z) and Land.scenic_blocked(x,z)), "Занята дорога %d, %d" % [x,z])
	for p in [Vector2i(-5,-17),Vector2i(-17,-8),Vector2i(19,-6),Vector2i(9,16)]:
		check(Land.scenic_blocked(p.x,p.y),"Под скалой можно строить "+str(p))
	var focus := Vector3(-5,0,-12)
	camera.position = focus+Vector3(0,2,6)
	land.set_weather(0,0,focus,false)
	land.animate(0)
	var bird := land.scenery.flock[0]
	var start := bird.position
	check(land.scenery.features[0].visible,"С дороги не виден водопад")
	check(not land.scenery.shower.visible,"Дождь при ясной погоде")
	camera.position = focus+Vector3(0,2,-6)
	land.set_weather(1,0.5,focus,false)
	land.animate(0.25)
	check(not land.scenery.features[0].visible,"Скала закрывает мэра")
	check(land.scenery.shower.visible,"Пропал дождь")
	check(bird.position.distance_to(start)>0.1,"Чайки стоят на месте")
	land.set_weather(1,1,focus,true)
	check(land.scenery.features[0].visible,"Водопад не виден на карте")
	check(not land.scenery.shower.visible,"Капли дождя закрывают карту")
	print("Проверка побережья. Ошибок — ",failures)
	quit(1 if failures else 0)
