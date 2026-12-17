extends SceneTree
## godot --headless --path . -s res://tests/city3d_test.gd
## Этот тест никогда не открывает файл игрока.
const Town = preload("res://scripts/island/town.gd")
const Civic = preload("res://scripts/island/civic.gd")
const HOUSE := Vector2i(4,6)
const SHOP := Vector2i(-4,6)
var game
var failures := 0
var save_path: String


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)


func launch() -> void:
	if is_instance_valid(game):
		game.storage.path = ""
		game.free()
	game = load("res://scenes/island_3d.tscn").instantiate()
	game.storage.path = save_path
	root.add_child(game)
	check(not game.storage.blocked and not game.storage.failed,"Ошибка чтения или записи тестового города")


func place(kind: String, tile: Vector2i) -> void:
	game.select(Town.ITEMS.find(kind))
	game.tile = tile
	game.construct()


func price(kind: String) -> int:
	return Town.PRICES[Town.ITEMS.find(kind)]


func finish() -> void:
	if is_instance_valid(game):
		game.storage.path = ""
		game.free()
	for suffix in ["",".bak",".tmp",".broken"]:
		if FileAccess.file_exists(save_path+suffix):
			DirAccess.remove_absolute(save_path+suffix)
	print("Экономика и сохранения 3D. Ошибок — ",failures)
	quit(1 if failures else 0)


func run() -> void:
	seed(781)
	var folder := ProjectSettings.globalize_path("res://build")
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:
		push_error("Не удалось подготовить build для теста")
		quit(1)
		return
	save_path = folder.path_join("city3d_%d_%d.json" % [OS.get_process_id(),Time.get_ticks_usec()])
	launch()
	var cash: int = game.city.money
	var initial: int = game.city.residents.size()
	var jobs: int = game.city.jobs
	game.city.money = price("house")-1
	place("house",HOUSE)
	check(game.town.placed.is_empty() and game.city.orders.is_empty(),"Дом появился без денег")
	check(game.city.money==price("house")-1,"Неудачная стройка изменила баланс")
	game.select(-1)
	game.city.money = cash

	place("house",HOUSE)
	check(game.city.money==cash-price("house") and game.city.orders.size()==1,"Нет заказа или списания за дом")
	game.city.tick(1.0)
	check(game.city.ferry.visible,"Не вышел паром")
	game.action("undo")
	check(game.city.money==cash and game.city.orders.is_empty() and not game.city.ferry.visible,"Отмена дома не вернула средства или не отменила рейс")
	check(game.town.open(HOUSE),"Отменённая постройка занимает участок")
	place("house",HOUSE)
	place("shop",SHOP)
	cash -= price("house")+price("shop")
	check(game.city.money==cash,"Неверная стоимость дома с магазином")
	check(game.city.jobs==jobs+Civic.JOBS.shop.size(),"Магазин не добавил рабочие места")
	check(FileAccess.file_exists(save_path),"Стройка не вызвала автосохранение")
	var legacy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	for row in legacy.entries:
		row.resize(5)
	for row in legacy.queue:
		row.resize(4)
	legacy.rain = 1
	legacy.hour = 15.0
	var file := FileAccess.open(save_path,FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	launch()
	game.update_daylight(1.0)
	check(is_equal_approx(game.sun.light_energy,0.542) and game.dusk==0.0,"В старом городе после обеда темно")
	check(not game.storage.snapshot(game).has("rain"),"В новом сохранении остался дождь")
	check(game.city.orders.size()==1 and game.city.residents.size()==initial,"При загрузке до парома потерян заказ или появился лишний житель")
	check(game.city.orders[0].address==HOUSE,"Потерян адрес дома в старом городе")
	check(game.town.placed.size()==2 and game.city.money==cash,"При загрузке списали средства повторно или забыли постройку")
	for i in 9:
		game.city.tick(1.0)
	check(game.city.orders.is_empty() and game.city.residents.size()==initial+1,"Новосёл не сошёл с парома")
	if game.city.residents.size()!=initial+1:
		finish()
		return
	var guest: Dictionary = game.city.residents.back()
	var title: String = guest.title
	check(guest.home==HOUSE+Vector2i.DOWN*2 and guest.moving and is_instance_valid(guest.bag),"Нет адреса или чемодана")
	check(Town.cell(game.cats.back().position)==Civic.PIER,"Новосёл не на пирсе")
	check(guest.work==SHOP+Vector2i.DOWN*2,"Новосёлу не назначена работа в магазине")
	for i in 600:
		game._process(0.05)
		if not guest.moving:
			break
	check(not guest.moving and Town.cell(game.cats.back().position)==guest.home,"Новосёл не дошёл до дома")

	game.city.talk(0)
	game.city.pet(0)
	game.city.pet(0)
	game.city.talk(0)
	check(game.city.residents[0].love==2,"Повторное общение за день повторно начислило дружбу")
	game.city.quest_action(0)
	check(game.city.residents[0].quest==1,"Просьба не принята")
	game.select(Town.ITEMS.find("flowers"))
	game.construct()
	check(game.city.residents[0].quest==2,"Посадка цветов не закрыла просьбу")
	game.select(Town.ITEMS.find("flowers"))
	game.construct()
	game.action("undo")
	check(game.city.residents[0].quest==2,"Отмена второй клумбы отменила первую просьбу")
	game.action("undo")
	check(game.city.residents[0].quest==1,"Задание осталось готовым после отмены клумбы")
	game.select(Town.ITEMS.find("flowers"))
	game.construct()
	game.city.quest_action(0)
	cash += 25-price("flowers")
	check(game.city.money==cash and game.city.residents[0].love>=3,"Нет награды за дружбу")
	game.action("undo")
	check(game.city.money==cash and game.town.placed.size()==3,"Возврат стоимости после награды")
	var tax: int = game.city.income()
	check(tax==2*(initial+1)+4*game.city.workers,"Неверная налоговая база")
	game.city.tick(Civic.DAY-game.city.tax_time+0.001)
	cash += tax
	check(game.city.money==cash and game.city.day==2,"Пропущено или задвоено ежедневное начисление")
	game.actions.enter("shop")
	game.actions.shop(1,false)
	game.actions.shop(1,false)
	game.actions.handle("exit")
	game.actions.enter("hall")
	game.actions.shop(0,true)
	cash -= Civic.CLOTH_PRICES[1]+Civic.FURNITURE_PRICES[0]
	check(game.city.money==cash,"Неверная стоимость наряда или мебели")
	var outside: Vector3 = game.rooms.outside_position
	# Загружаем данные без выхода из мэрии, чтобы проверить координаты на острове.
	launch()
	check(game.mayor.position.is_equal_approx(outside),"Мэр не вернулся из интерьера на остров")
	check(game.city.money==cash and game.city.day==2 and game.city.income()==tax,"Не восстановлены экономика или работа")
	check(game.city.residents.size()==initial+1 and game.city.residents.back().title==title,"Изменилось имя или число жителей после загрузки")
	check(game.city.orders.is_empty() and not game.city.residents.back().moving,"Повторный приезд после загрузки")
	check(game.city.residents[0].love>=3 and game.city.residents[0].quest==3,"Потеряны дружба или выполненная просьба")
	check(game.rooms.outfit==1 and 1 in game.city.wardrobe and 0 in game.rooms.furniture,"Утеряны наряд или мебель мэрии")
	game.action("undo")
	check(game.town.placed.size()==3 and game.city.money==cash,"Ограничение отмены пропало после загрузки")
	for i in range(1,8):
		game.city.quest_action(i)
	game.actions.show("tasks")
	check(game.actions.rows().back()[0]=="next_tasks","Нет следующей страницы просьб")
	game.actions.handle("next_tasks")
	check(game.actions.rows()[0][0]=="friend6","Пропущена шестая просьба")
	game.actions.handle("next_tasks")
	check(game.actions.rows()[0][0]=="friend1","Нет возврата на первую страницу просьб")
	finish()
