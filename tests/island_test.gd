extends SceneTree
## godot --headless --path . -s res://tests/island_test.gd
const Town = preload("res://scripts/island/town.gd")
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
	check(not town.open(Vector2i(11,10)),"Можно выйти в море")
	check(not town.route(origin,Vector2i(0,14)).is_empty(),"Нет пути на пирс")
	game.route = town.route(origin,Vector2i(0,0))
	tap(KEY_B)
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
	tap(KEY_B)
	tap(KEY_ESCAPE)
	key(KEY_W,true)
	game._process(0.06)
	key(KEY_W,false)
	check(mayor.position.z<origin.z,"После стройки не вернулось управление мэром")
	tap(KEY_M)
	tap(KEY_N)
	for j in 120:
		game._process(0.05)
	check(game.overview and game.dusk==1.0,"Не включены карта и вечерний свет")
	print("Проверка 3D-острова. Ошибок — ",failures)
	quit(1 if failures else 0)
