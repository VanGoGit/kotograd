extends RefCounted
## Контекстные действия и меню. Вся навигация доступна с экрана.
const Town = preload("res://scripts/island/town.gd")
const Civic = preload("res://scripts/island/civic.gd")
const Interiors = preload("res://scripts/island/interiors.gd")
const RIDES := {"car":"Машина","bike":"Велосипед","bus":"Автобус","boat":"Катер"}
const TASKS_PER_PAGE := 5
var task_page := 0
var game
var panel := ""
var nearby := -1
var building := {}
var person := -1
var notice := ""


func show(key: String) -> void:
	panel = key
	task_page = 0
	notice = ""
	game.joystick = Vector2.ZERO
	game.stick_id = -1
	game.hud.queue_redraw()


func proximity() -> void:
	var who := -1
	var venue := {}
	var best := 2.25
	if game.item==-1 and not game.overview and not game.rooms.active and not game.transport.mode:
		for i in game.cats.size():
			var d: float = game.mayor.position.distance_to(game.cats[i].position)
			if d<best:
				best = d
				who = i
		best = 2.0
		for v in game.town.venues:
			var d: float = game.mayor.position.distance_to(Town.point(v.door))
			if d<best:
				best = d
				venue = v
	if who!=nearby or venue!=building:
		nearby = who
		building = venue
		game.hud.queue_redraw()


func meet(i: int) -> void:
	if i<0 or i>=game.cats.size():
		return
	person = i
	game.stop_walking()
	game.overview = false
	game.city.talk(i)
	game.waits[i] = 3.0
	game.paths[i].clear()
	game.cats[i].rotation.y = atan2(game.mayor.position.x-game.cats[i].position.x,game.mayor.position.z-game.cats[i].position.z)
	show("chat")
	game.save_city()


func approach(i: int) -> void:
	show("")
	game.stop_walking()
	if game.mayor.position.distance_to(game.cats[i].position)<=2.25:
		meet(i)
	else:
		game.follow_cat = i
		game.hud.toast("Идём к жителю · "+game.city.residents[i].title)


func enter(kind: String) -> void:
	game.stop_walking()
	game.overview = false
	game.leap = 0.0
	game.vertical_speed = 0.0
	game.rooms.enter(kind)
	show("")


func go(target: Vector2i, kind := "") -> void:
	var path: Array[Vector2i] = game.town.route(game.mayor.position,target)
	if path.is_empty():
		game.hud.toast("Сюда не пройти")
		return
	show("")
	game.stop_walking()
	game.destination = kind
	game.route = path
	game.marker.position = game.town.spot(target)


func visit(kind: String) -> void:
	var best := INF
	var choice := {}
	for v in game.town.venues:
		if v.kind==kind:
			var d: float = game.mayor.position.distance_to(Town.point(v.door))
			if d<best:
				choice = v
				best = d
	if not choice.is_empty():
		go(choice.door,kind)
		game.hud.toast("Идём в здание · "+Town.TITLES[kind])


func request_owner() -> int:
	var first := -1
	for i in game.city.residents.size():
		var r = game.city.residents[i]
		if r.quest==2:
			return i
		if r.quest==1 and first<0:
			first = i
	return first


func shop(index: int, decor: bool) -> void:
	var city = game.city
	var rooms = game.rooms
	var owned: Array = rooms.furniture if decor else city.wardrobe
	var price: int = Civic.FURNITURE_PRICES[index] if decor else Civic.CLOTH_PRICES[index]
	if index not in owned:
		if city.money<price:
			notice = "Не хватает %d монет" % (price-city.money)
			game.hud.queue_redraw()
			return
		city.money -= price
		if decor:
			rooms.furnish(index)
		else:
			owned.append(index)
	if not decor:
		rooms.set_outfit(index)
	show("")
	game.save_city()


func handle(key: String) -> void:
	match key:
		"close","dismiss","cancel": show("")
		"open_classic":
			if game.has_classic:
				game.save_city()
				JavaScriptBridge.get_interface("window").location.assign("2d.html")
		"city","rides","guide","wardrobe","decor","tasks","weather": show(key)
		"next_tasks": task_page += 1
		"meet": meet(nearby)
		"enter":
			if not building.is_empty():
				enter(building.kind)
		"exit":
			game.rooms.leave()
			game.position_camera()
			show("")
			game.save_city()
		"pet":
			game.city.pet(person)
			show("")
			game.save_city()
		"quest":
			game.city.quest_action(person)
			show("")
			game.save_city()
		"find":
			var owner := request_owner()
			if owner>=0:
				approach(owner)
			else:
				var closest := INF
				var next := -1
				for i in game.cats.size():
					var dist: float = game.cats[i].position.distance_to(game.mayor.position)
					if dist<closest and game.city.residents[i].quest==0:
						next = i
						closest = dist
				if next>=0:
					approach(next)
				else:
					notice = "У всех жителей всё хорошо"
		"pier":
			game.yaw = PI-0.22
			game.pitch = 0.41
			game.overview = false
			go(Civic.PIER+Vector2i.UP*2)
		"falls":
			game.yaw = 0.0
			game.pitch = 0.31
			game.overview = false
			go(Vector2i(-5,-12))
		"hall","cafe","shop","house": visit(key)
		"car","bike","boat","bus","walk":
			game.stop_walking()
			game.leap = 0
			game.vertical_speed = 0
			game.overview = false
			var result: String = game.transport.toggle("" if key=="walk" else key)
			show("")
			game.hud.toast(result)
			game.position_camera()
		"sun","rain","auto":
			game.weather_override = ["auto","sun","rain"].find(key)-1
			show("")
			game.save_city()
		_:
			if key.begins_with("buy"):
				shop(int(key.substr(3)),panel=="decor")
			elif key.begins_with("friend"):
				approach(int(key.substr(6)))
	game.hud.queue_redraw()


func rows() -> Array:
	var city = game.city
	var menu := []
	match panel:
		"classic":
			menu = [["open_classic","Открыть 2D","Классический город"],["cancel","Остаться на острове","3D"]]
		"rides":
			for k in RIDES:
				menu.append([k,RIDES[k], "За руль" if k in ["car","bike"] else ("Кольцевой маршрут" if k=="bus" else "Вокруг острова")])
		"guide":
			menu = [["hall","Мэрия","Обустроить кабинет"],["shop","Магазин","Наряды мэра"],["cafe","Кафе","Зайти внутрь"],
				["house","Домик","В гости"],["pier","Причал","Встретить новосёла"],["falls","Водопад","Прогуляться"]]
		"weather":
			for i in 3:
				menu.append([["auto","sun","rain"][i],["По времени суток","Ясно","Дождь"][i],"Выбрано" if game.weather_override==i-1 else ""])
		"wardrobe","decor":
			var decor := panel=="decor"
			var labels := Interiors.FURNITURE if decor else Interiors.OUTFITS
			for i in labels.size():
				var price: int = Civic.FURNITURE_PRICES[i] if decor else Civic.CLOTH_PRICES[i]
				var note := "%d монет" % price
				if decor and i in game.rooms.furniture:
					note = "Установлено"
				elif not decor and i in city.wardrobe:
					note = "Надето" if game.rooms.outfit==i else "Надеть"
				menu.append(["buy"+str(i),labels[i],note])
		"chat":
			var r = city.residents[person]
			menu.append(["pet","Погладить","Дружба  %d/3" % mini(3,r.love)])
			if r.quest==0:
				menu.append(["quest","Помочь жителю","+25 монет"])
			elif r.quest==2:
				menu.append(["quest","Сдать задание","+25 монет"])
			elif r.quest==1:
				menu.append(["close","Выполняю просьбу",""])
		"tasks":
			for i in city.residents.size():
				var r = city.residents[i]
				if r.quest in [1,2]:
					var object: String = Town.NAMES[Town.ITEMS.find(Civic.REQUESTS[r.wish])]
					menu.append(["friend"+str(i),r.title,object if r.quest==1 else "К награде"])
			if menu.size()>TASKS_PER_PAGE:
				var pages := ceili(float(menu.size())/TASKS_PER_PAGE)
				task_page %= pages
				var start := task_page*TASKS_PER_PAGE
				menu = menu.slice(start,start+TASKS_PER_PAGE)
				menu.append(["next_tasks","Дальше" if task_page+1<pages else "В начало","Стр. %d из %d" % [task_page+1,pages]])
			if menu.is_empty():
				menu.append(["find","Найти жителя","Познакомиться"])
		"city":
			if not game.rooms.active and not game.transport.mode and game.item<0:
				menu.append_array([["guide","Куда пойти","Маршруты"],["find","Навестить жителя","Поговорить"],["tasks","Просьбы жителей","Журнал"]])
			menu.append(["weather","Погода",["Авто","Ясно","Дождь"][game.weather_override+1]])
	return menu
