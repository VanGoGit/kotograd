extends SceneTree
## godot --headless --path . -s res://tests/interiors_test.gd
const Cat = preload("res://scripts/island/cat.gd")
const Interiors = preload("res://scripts/island/interiors.gd")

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


func run() -> void:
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
