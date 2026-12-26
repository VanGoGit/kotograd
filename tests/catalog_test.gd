extends SceneTree
## godot --headless --path . -s res://tests/catalog_test.gd
const Town = preload("res://scripts/island/town.gd")
const Catalog = Town.Catalog
const Defs = Catalog.D
const ISLAND = preload("res://scenes/island_3d.tscn")
const NEIGHBORS := {"need_water":"t_water","need_rail":"rail","need_blvd":"blvd"}
var game
var failures := 0
var path: String


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)


func open_island(source := "") -> void:
	game = ISLAND.instantiate()
	game.storage.slot = 1
	game.storage.path = source
	root.add_child(game)
	# Сохраняем только в контрольных точках, иначе за тест будет несколько сотен записей.
	game.storage.path = ""
	game.set_process(false)
	check(game.town.blank and not game.storage.blocked,"Не открылась чистая карта")


func reload_island() -> void:
	var before: Dictionary = game.storage.snapshot(game)
	var income: int = game.city.income()
	var jobs: int = game.city.jobs
	game.storage.path = path
	check(game.storage.write(game),"Не записался город")
	game.free()
	open_island(path)
	var after: Dictionary = game.storage.snapshot(game)
	for key in ["entries","people","queue","total","cash"]:
		check(before[key]==after[key],"После загрузки изменилось поле "+key)
	check(game.city.income()==income and game.city.jobs==jobs,"После загрузки изменилась экономика")


func check_catalog() -> void:
	var seen := {}
	check(Town.ITEMS.slice(0,10)==["house","palm","bench","flowers","shop","cafe","road","hill","sand","hall"],
		"Изменились старые горячие клавиши")
	check(Town.PRICES.slice(0,10)==[65,9,12,6,95,85,3,5,2,110],"Изменились цены стартового набора")
	game.action("build")
	for i in Defs.TABS.size():
		game.action("cat_"+str(i))
		var tab: Dictionary = Defs.TABS[i]
		check(game.book.options.size()==tab.tools.size(),"Неполный раздел "+tab.name)
		for id in tab.tools:
			var k := Catalog.kind(id)
			var index := Town.ITEMS.find(k)
			check(index>=0 and k in game.book.options and not seen.has(k),"Нет в каталоге или повторяется "+k)
			seen[k] = true
			check(Catalog.source(k)==id and Catalog.category(k)==i,"Перепутана категория "+k)
			check(Town.NAMES[index]==Catalog.title(k) and not Town.NAMES[index].is_empty(),"Название "+k)
			if index>=10:
				check(Town.PRICES[index]==Defs.DEFS[id].cost,"Цена отличается от классики "+k)
			var upgrades := Defs.ups(id)
			for level in 3:
				var price: int = upgrades[level] if level<upgrades.size() else 0
				check(Catalog.next_cost(k,level)==price,"Цена улучшения "+k)
	check(seen.size()==152 and seen.size()==Town.ITEMS.size(),"Не все 152 позиции в каталоге")
	game.book.filter("  КОТОКАФЕ ")
	check(game.book.options==["cafe"],"Поиск по названию из каталога")
	game.book.filter("мэрия")
	check(game.book.options==["hall"],"Поиск по всем разделам")
	game.action("cancel")


func build(k: String, tile: Vector2i, turn := 0) -> Dictionary:
	var index := Town.ITEMS.find(k)
	var count: int = game.town.placed.size()
	var cash: int = game.city.money
	game.mayor.position = game.town.spot(tile+Vector2i(-2,-2))
	game.select(index)
	game.tile = tile
	game.turn = turn
	game.construct()
	if game.town.placed.size()!=count+1:
		check(false,"Не строится %s в %s. %s" % [k,tile,game.reason])
		return {}
	var b: Dictionary = game.town.placed.back()
	check(b.kind==k and b.tile==tile and b.turn==turn,"Построен другой объект вместо "+k)
	check(b.cost==Town.PRICES[index] and game.city.money==cash-b.cost,"Неверное списание за "+k)
	check(Town.bounds(b.node).has_volume(),"Пустая модель "+k)
	return b


func check_homes() -> void:
	# Два разных участка с общей клеткой перед входами.
	var first := build("house",Vector2i(-12,-34))
	var second := build("cottage",Vector2i(-12,-30),2)
	if not first or not second:
		return
	var city = game.city
	check(first.door==second.door and city.orders.size()==6,"Вместимость домов или поворот входа")
	var cash: int = city.money
	city.money = 59
	check(not city.improve(second).is_empty() and city.money==59 and second.level==0,"Улучшение без денег")
	city.money = cash
	for i in 2:
		check(city.improve(second).is_empty(),"Не улучшить коттедж")
	check(second.level==2 and second.cost==260 and city.money==cash-180,"Стоимость улучшенного коттеджа")
	check(not city.improve(second).is_empty() and city.money==cash-180,"Коттедж улучшился выше максимума")
	for i in 3:
		city.arrivals(14.1)
		# Пропускаем время пешего перехода, завершение переезда обрабатывает сама игра.
		game.cats[i].position = game.town.spot(city.residents[i].home)
		city.new_route(i)
		check(not city.residents[i].moving,"Котик не смог войти домой")
	check(city.residents.size()==3 and city.orders.size()==5,"Часть жильцов должна быть в очереди")
	city.pet(0)
	city.talk(0)
	city.quest_action(0)
	# Заказ первого дома идёт после заказов второго и должен сохраниться при отмене.
	check(city.improve(first).is_empty() and city.income()==12,"Доход улучшенных домов")
	reload_island()
	game.city.arrivals(0.5)
	game.action("undo")
	city = game.city
	check(city.money==480-65-25 and city.income()==4,"Отмена не вернула полную цену или оставила бонус")
	check(city.residents.size()==1 and game.cats.size()==1 and game.paths.size()==1 and game.waits.size()==1,
		"Отмена коттеджа удалила соседа или оставила жильцов без дома")
	check(city.orders.size()==1 and city.orders[0].address==first.tile,"Потерян рейс к другому дому")
	check(city.residents.size()==1 and city.residents[0].address==first.tile and city.residents[0].love==2
		and city.residents[0].quest==1,"Потерян профиль жителя соседнего дома")
	check(not is_instance_valid(city.passenger) and not city.ferry.visible,"Отменённый рейс остался в пути")
	reload_island()


func check_surfaces() -> void:
	var town = game.town
	var tile := Vector2i(44,0)
	check(town.open(tile) and town.open(Vector2i(-44,0)) and town.open(Vector2i(0,-38)),"Обрезана новая сетка")
	check(not town.open(Vector2i(60,0)) and not town.open(Vector2i(0,-50)),"Можно ходить по морю")
	check(town.check_site("pier",Vector2i(47,0),null,[]).is_empty(),"Нельзя построить на берегу")
	check(not town.check_site("house",Vector2i(51,0),null,[]).is_empty(),"Дом поместился в море")
	build("t_water",tile)
	check(not town.open(tile) and not town.check_site("house",tile,null,[]).is_empty(),"Пруд доступен как суша")
	for k in Town.BRIDGES:
		build(k,tile)
		check(town.open(tile) and town.spot(tile).y>0.14,"Нет настила моста для "+k)
		game.action("undo")
		check(not town.open(tile) and town.terrain.get(tile)=="t_water","Отмена не вернула воду под "+k)
	build("t_grass",tile)
	check(town.open(tile),"Насыпь не вернула сушу")
	for k in ["road","rail"]:
		var at := tile+Vector2i(0,2 if k=="road" else -2)
		build(k,at)
		build("rail" if k=="road" else "road",at)
		check(town.terrain.get(at)=="crossing" and town.is_road(at),"Переезд поверх "+k)


func populate() -> void:
	var town = game.town
	var index := 0
	# Шаг 5 оставляет проходы и место для соседних рельсов, бульваров и прудов.
	for k in Town.ITEMS:
		var tile := Vector2i(index%15-7,floori(index/15.0)-5)*5
		index += 1
		var d := Catalog.data(k)
		var next := tile+Vector2i.RIGHT*(Town.radius_of(k)+1)
		if d.has("need_high"):
			var base := "hill" if k=="mansion" else "t_mountain"
			check(not town.check_site(k,tile,null,[]).is_empty(),"Разрешена низина для "+k)
			build(base,tile)
			check(not town.check_site(k,tile,null,[]).is_empty(),"Хватило одной высокой клетки для "+k)
			for x in range(-1,2):
				for y in range(-1,2):
					if x or y:
						build(base,tile+Vector2i(x,y))
		for requirement in NEIGHBORS:
			if d.has(requirement):
				check(not town.check_site(k,tile,null,[]).is_empty(),"Нет ограничения "+requirement+" для "+k)
				build(NEIGHBORS[requirement],next)
		var before: int = game.city.bonus
		var b := build(k,tile)
		if not b:
			continue
		if d.has("need_high"):
			var top := 0.46 if k=="mansion" else 0.83
			check(is_equal_approx(b.node.position.y,top) and b.node.position.y==town.spot(tile).y,"Постройка утонула в склоне "+k)
		if d.has("tourism"):
			check(game.city.bonus==before+ceili(d.tourism*3.0),"Неверный доход от туризма для "+k)
		if d.has("wonder") or k=="hall":
			check(not town.check_site(k,Vector2i(-16,30),null,[]).is_empty(),"Можно поставить второй объект "+k)
		if k=="shop":
			var jobs: int = game.city.jobs
			check(game.city.improve(b).is_empty() and game.city.jobs==jobs+1,"Улучшение магазина не дало рабочее место")
		if k=="sign":
			check(not game.city.improve(b).is_empty(),"Достопримечательность улучшилась")
	game.select(-1)
	check(game.city.workers==1 and game.city.bonus>0,"Нет работы или дохода от туризма")
	var cash: int = game.city.money
	var income: int = game.city.income()
	game.city.tax_time = game.city.DAY-0.1
	game.city.tick(0.2)
	check(game.city.money==cash+income,"Налоги не совпадают с доходом")
	reload_island()
	var built := {}
	for b in game.town.placed:
		built[b.kind] = true
		if b.has("door"):
			check(not game.town.route(Town.point(game.city.PIER),b.door).is_empty(),"Нет пути к "+b.kind)
	check(built.size()==152,"После загрузки сохранились не все виды")
	check(game.town.terrain.get(Vector2i(44,2))=="crossing","Потерялся переезд")


func run() -> void:
	seed(125)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	path = "res://build/catalog_%d_%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
	open_island()
	check_catalog()
	check_homes()
	game.city.money = 100000
	check_surfaces()
	populate()
	game.free()
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print("Каталог и сохранение 3D-города. Ошибок — ",failures)
	quit(1 if failures else 0)
