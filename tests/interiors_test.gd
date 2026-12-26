extends SceneTree
## godot --headless --path . -s res://tests/interiors_test.gd
const Cat = preload("res://scripts/harbor/people_actor.gd")
const Interiors = preload("res://scripts/harbor/interiors.gd")
const Venues = preload("res://scripts/harbor/venues.gd")

var mayor := Cat.new()
var camera := Camera3D.new()
var rooms := Interiors.new()
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


# По обе стороны от центра сиденья, чтобы учитывать шов между подушками.
func supported(triangles: PackedVector3Array, seat: Vector3) -> bool:
	var rise := Vector3.UP*0.02
	for side in [-1,1]:
		var p: Vector3 = seat+Vector3.RIGHT*side*0.08
		var hit := false
		for i in range(0,triangles.size(),3):
			if Geometry3D.segment_intersects_triangle(p+rise,p-rise,
					triangles[i],triangles[i+1],triangles[i+2]) != null:
				hit = true
				break
		if not hit:
			return false
	return true


func furnishings() -> void:
	var furniture: Array[int] = [0,1,2,3,4]
	for kind in ["hall","house","shop","cafe","screen"]:
		var holder := Node3D.new()
		var decor := Venues.new()
		decor.build(holder,kind,furniture)
		var mesh: Mesh = holder.get_node("Interior").mesh
		check(mesh.get_surface_count()==1,"Разделилась мебель в "+kind)
		var triangles := mesh.get_faces()
		for spot in decor.spots:
			if spot.has("seat"):
				check(supported(triangles,spot.seat),"Высота сиденья в "+kind+" / "+spot.ru)
		if kind=="hall":
			# Проверяем вместе перекраску спинки дивана и метку текстиля после импорта GLB.
			var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
			var back := Color("ce444f")
			back.a8 = Venues.Finish.QUILT
			check(colors.has(back),"Потерян цвет или узор дивана в мэрии")
			check(decor.globe.mesh==Venues.Studio.mesh("room_globe"),"Глобус должен вращаться отдельно")
		holder.free()


func run() -> void:
	furnishings()
	root.add_child(mayor)
	root.add_child(camera)
	root.add_child(rooms)
	mayor.setup("ginger",Cat.TUXEDO,true)
	mayor.position = Vector3(3.2,0.07,-1.7)
	mayor.rotation.y = 1.53
	var original := mayor.transform
	rooms.setup(self)
	rooms.furnish(0)
	rooms.set_outfit(2)
	rooms.set_outfit(-1)
	rooms.furnish(45)
	check(rooms.outfit==2 and rooms.furniture==[0],"Не восстановлен гардероб или обстановка")
	var original_head = mayor.head
	for j in 2:
		for i in Interiors.OUTFITS.size():
			rooms.set_outfit(i)
			mayor.animate(0.1,2.1)
			check(mayor.head==original_head and mayor.arms.size()==2 and mayor.feet.size()==2,
				"При смене наряда изменилась модель героя")
			check(mayor.body.get_child_count()==5,"Лишние детали модели при смене наряда")
	for building in ["hall","house","shop","cafe"]:
		rooms.enter(building)
		await process_frame
		check(rooms.active and rooms.kind==building,"Вход не сработал")
		check(rooms.outside_position==original.origin,"Утеряна точка возврата на остров")
		var entrance := mayor.position
		rooms.enter("house")
		check(rooms.kind==building,"Вложенный вход изменил комнату")
		if building=="hall":
			mayor.position = Interiors.ORIGIN+Vector3(-2.797,0.043,0.535)
			for i in Interiors.FURNITURE.size():
				rooms.furnish(i)
			rooms.furnish(1)
			check(rooms.furniture.size()==Interiors.FURNITURE.size(),"Мебель продублирована")
			check(mayor.position==entrance,"Покупка мебели заблокировала мэра")
		var target := entrance+Vector3(1.0,0.0,0.57)
		rooms.target_at(camera.unproject_position(target))
		for j in 30:
			rooms.move(Vector3.ZERO,0.033)
		check(mayor.position.distance_to(target)<0.2,"Переход по щелчку в "+building+" не сработал")
		for j in 100:
			rooms.move(Vector3.FORWARD,0.033)
		check(mayor.position.z>-2.8 and rooms._walkable(mayor.position),"Выход за стену в "+building)
		if building=="hall":
			check(mayor.position.z>-0.34,"Мэр прошёл сквозь стол")
		rooms.leave()
		check(mayor.transform.is_equal_approx(original) and not rooms.active,"Выход в город изменил положение")
		await process_frame
		check(rooms.get_child_count()==0,"Интерьер остался в сцене после выхода")
	print("Проверка интерьеров и нарядов. Ошибок — ",failures)
	quit(1 if failures>0 else 0)
