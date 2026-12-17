extends SceneTree
## godot --headless --path . -s res://tests/island_test.gd
const Town = preload("res://scripts/island/town.gd")
const Land = preload("res://scripts/island/land.gd")
var game
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)


func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func tap(code: Key) -> void:
	key(code,true)
	game._process(0.016)
	key(code,false)
	game._process(0.016)


func run() -> void:
	seed(345)
	game = load("res://scenes/island_3d.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var town = game.town
	var mayor = game.mayor
	var origin: Vector3 = mayor.position
	for cat in game.cats:
		check(cat.scale==mayor.scale,"Разный рост жителей и мэра")
		check(town.can_move(cat.position),"Житель застрял при появлении")
	check(town.can_move(origin),"Стартовый участок недоступен")
	check(not town.open(Vector2i(0,-3)),"Можно пройти сквозь фонтан")
	check(not town.open(Vector2i(44,40)),"Можно выйти в море")
	check(not town.open(Vector2i(0,Land.PIER_END+1)),"Можно сойти за край пирса")
	check(not town.route(origin,Vector2i(0,Land.PIER_END)).is_empty(),"Нет пути на пирс")
	for lot in [Vector2i(19,5),Vector2i(-19,5),Vector2i(5,-16),Vector2i(-10,15)]:
		check(not town.route(origin,lot).is_empty(),"Нет пути в новый квартал "+str(lot))
		mayor.position = Town.point(lot+Vector2i(0,3))
		check(town.check_site("house",lot,mayor,game.cats).is_empty(),"Не поставить дом "+str(lot))
	mayor.position = origin
	game.route = town.route(origin,Vector2i(0,0))
	tap(KEY_B)
	check(game.actions.panel=="catalog" and game.book.selected=="house","Не открылся каталог")
	tap(KEY_E)
	check(game.item==0 and game.reason.is_empty(),"Не подобран свободный участок")
	check(game.route.is_empty(),"Не отменена прогулка при переходе к стройке")
	var first: Vector2i = game.tile
	tap(KEY_LEFT)
	check(game.tile==first+Vector2i.LEFT,"Стрелка должна передвинуть проект на одну клетку")
	tap(KEY_D)
	check(game.tile==first,"WASD не возвращает проект в начальную точку")
	key(KEY_W,true)
	for j in 20:
		game._process(0.03)
	key(KEY_W,false)
	check(game.tile.y<first.y-1 and mayor.position==origin,"При удержании W должен двигаться только проект")
	game.target_at(game.camera.unproject_position(Town.point(Vector2i(0,1))))
	tap(KEY_E)
	check(game.item==0 and town.placed.is_empty(),"Разрешена стройка на дороге")
	game.target_at(game.camera.unproject_position(Town.point(first)))
	check(game.tile==first,"Не выбрано место по координатам экрана")
	tap(KEY_R)
	tap(KEY_E)
	check(game.item==-1 and town.placed.size()==1,"Не построен дом")
	check(not town.open(first+Vector2i(1,1)),"Нет коллизии на краю дома")
	check(is_equal_approx(town.placed[0].node.rotation.y,PI/2),"Не сработал поворот постройки")
	tap(KEY_Z)
	check(town.open(first) and town.placed.is_empty(),"Отмена не освободила участок")
	for code in [KEY_2,KEY_3,KEY_4]:
		tap(code)
		var spot: Vector2i = game.tile
		tap(KEY_E)
		check(not town.open(spot) and game.item==-1,"Не построен объект с клавишей "+str(code))
		tap(KEY_Z)
	for code in [KEY_7,KEY_8,KEY_9]:
		tap(code)
		var tile: Vector2i = game.tile
		var balance: int = game.city.money
		var kind: String = Town.ITEMS[game.item]
		tap(KEY_E)
		check(town.terrain.get(tile)==kind and town.can_move(town.spot(tile)),"Нельзя пройти по участку "+kind)
		check(game.item>=0 and game.tile!=tile,"Не продолжена укладка покрытия")
		check(town.is_road(tile)==(kind=="road"),"Неверный тип покрытия")
		tap(KEY_Z)
		check(game.city.money==balance and not town.terrain.has(tile),"Не отменено покрытие "+kind)
		tap(KEY_ESCAPE)
	tap(KEY_SPACE)
	check(mayor.position.y>origin.y,"Мэр не прыгнул")
	for i in 20:
		game._process(0.05)
	check(mayor.position.is_equal_approx(origin),"Мэр не приземлился")
	tap(KEY_J)
	tap(KEY_B)
	check(game.item==-1 and game.actions.panel=="tasks","Стройка открылась поверх журнала")
	tap(KEY_ESCAPE)
	tap(KEY_B)
	tap(KEY_E)
	tap(KEY_ESCAPE)
	key(KEY_W,true)
	game._process(0.06)
	key(KEY_W,false)
	check(mayor.position.z<origin.z,"После стройки не вернулось управление мэром")
	tap(KEY_M)
	for direction in 4:
		game.yaw = direction*PI/2
		game.position_camera()
		for p in [Vector2i(-60,0),Vector2i(60,0),Vector2i(0,-50),Vector2i(0,Land.PIER_END)]:
			check(game.camera.is_position_in_frustum(Town.point(p)),"Обзор обрезает берег "+str(p))
	tap(KEY_N)
	for j in 120:
		game._process(0.05)
	check(game.overview and game.dusk==1.0,"Не включены карта и вечерний свет")
	tap(KEY_B)
	game.book.filter("колесо обозрения")
	game.action("place")
	check(game.item==Town.ITEMS.find("pier_wheel") and not game.reason.is_empty(),"Пирс в центре города")
	game.action("coast")
	for i in 300:
		game._process(0.06)
		if game.item>=0:
			break
	check(game.item==Town.ITEMS.find("pier_wheel") and game.reason.is_empty(),"Мэр не нашёл свободный берег")
	game.action("ok")
	check(town.has_venue("pier_wheel") and not town.wheels.is_empty(),"Не появился пирс с колесом")
	if town.has_venue("pier_wheel"):
		game.action("guide")
		game.action("places")
		game.action(game.actions.rows()[0][0])
		for i in 100:
			game._process(0.05)
			if game.actions.panel=="venue":
				break
		check(game.actions.panel=="venue" and game.actions.inspected.kind=="pier_wheel","Не работает переход к пирсу")
	print("Проверка 3D-острова. Ошибок — ",failures)
	quit(1 if failures else 0)
