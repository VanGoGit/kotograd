extends SceneTree
## Проверка создания карт с настоящей перезагрузкой сцены и отдельной папкой для теста.
const ISLAND := "res://scenes/island_3d.tscn"
const Town = preload("res://scripts/island/town.gd")
var folder: String
var failures := 0
var game


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)


func bind_save(node: Node) -> void:
	if node.scene_file_path==ISLAND:
		node.storage.path = folder.path_join("save.json")


func after_load() -> void:
	await scene_changed
	await process_frame
	game = current_scene
	check(not game.storage.blocked and not game.storage.failed,"Ошибка загрузки карты")


func change(key: String) -> void:
	game.action("maps")
	check(game.actions.rows().any(func(row): return row[0]==key),"В меню нет "+key)
	game.action(key)
	await after_load()


func place(kind: String, tile: Vector2i) -> void:
	game.select(Town.ITEMS.find(kind))
	game.tile = tile
	game.construct()


func run() -> void:
	seed(79)
	folder = ProjectSettings.globalize_path("res://build/maps_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:
		quit(1)
		return
	node_added.connect(bind_save)
	change_scene_to_file(ISLAND)
	await after_load()
	check(not game.town.blank and game.cats.size()==12,"Нет исходного города")
	var player = game.music
	check(is_instance_valid(player),"Нет проигрывателя острова")
	place("house",Vector2i(4,6))
	check(game.city.money==415 and game.city.orders.size()==1,"Не создан заказ в исходном городе")
	await change("new_map")
	check(is_instance_valid(player) and game.music==player,"При смене карты проигрыватель перезапущен")
	check(game.storage.slot==1 and game.town.blank,"Не открылся пустой остров")
	check(game.cats.is_empty() and game.city.residents.is_empty() and game.city.jobs==0,"В новом городе есть жители или работа")
	check(game.town.placed.is_empty() and game.town.venues.is_empty() and game.town.tall.is_empty(),"На карте остались здания")
	check(game.town.open(Vector2i(-5,-16)) and game.town.open(Vector2i(0,-3)),"Невидимые скалы или фонтан")
	check(not game.town.is_road(Vector2i.ZERO) and game.transport._traffic.is_empty(),"На карте есть дороги или движение")
	check(game.city.money==480 and game.city.income()==0,"Стартовый баланс")
	check(not game.town.route(game.mayor.position,game.city.PIER).is_empty(),"Нет пути к причалу")
	game.action("guide")
	check(game.actions.rows().size()==1 and game.actions.rows()[0][0]=="pier","Есть маршрут в отсутствующее здание")
	game.action("cancel")
	game.action("rides")
	check(game.actions.rows().size()==3,"На пустом острове есть автобус")
	game.action("cancel")
	game.city.money = 66
	place("road",Vector2i(0,4))
	check(game.town.placed.is_empty() and game.city.money==66,"Можно потратить резерв первого дома")
	game.city.money = 480
	place("house",Vector2i(0,1))
	check(game.city.orders.size()==1,"Не отправлен паром на пустой остров")
	game.city.tick(8.1)
	check(game.cats.size()==1 and game.city.income()==2,"Не приехал первый житель")
	game.action("undo")
	check(game.cats.is_empty() and game.city.income()==0 and game.city.money==480,"После отмены остался житель без дома")
	place("house",Vector2i(0,1))
	game.city.tick(14.1)
	game.city.tick(8.1)
	place("hall",Vector2i(4,5))
	check(game.town.has_venue("hall") and game.city.jobs==1 and game.town.item_count()==9,"Не построена мэрия")
	check(game.city.income()==6,"Житель не устроился на работу")
	var money: int = game.city.money
	await change("slot_0")
	check(not game.town.blank and game.city.money==415 and game.town.placed.size()==1,"Заменено исходное сохранение")
	check(game.city.orders.size()==1 and game.cats.size()==12,"В исходный город попал житель с чистой карты")
	await change("slot_1")
	check(game.storage.slot==1 and game.town.placed.size()==2 and game.city.money==money,"Потеряны постройки или деньги")
	check(game.cats.size()==1 and game.city.income()==6,"Потеряны житель и работа")
	await change("new_map")
	check(game.storage.slot==2 and game.cats.is_empty() and game.town.placed.is_empty(),"Вторая чистая карта не пуста")
	check(game.storage.slots()==[0,1,2],"Не все карты доступны")
	reload_current_scene()
	await after_load()
	check(game.storage.slot==2,"После обновления не открылась последняя карта")
	game.storage.path = ""
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	print("Проверка карт. Ошибок — ",failures)
	quit(1 if failures else 0)
