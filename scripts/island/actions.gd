extends RefCounted
## Контекстные действия и меню. Вся навигация доступна с экрана.
const Town = preload("res://scripts/island/town.gd")
const C = Town.Catalog
const Civic = preload("res://scripts/island/civic.gd")
const Interiors = preload("res://scripts/island/interiors.gd")
const RIDES := {"car":"Машина","bike":"Велосипед","bus":"Автобус","boat":"Катер"}
const TASKS_PER_PAGE := 5
var task_page := 0
var map_page := 0
var maps: Array[int] = []
var game
var panel := ""
var nearby := -1
var building := {}
var target_building := {}
var inspected := {}
var venue_page := 0
var stop_page := 0
var stops: Array = []
var person := -1
var notice := ""


func show(key: String) -> void:
	panel = key
	if key=="maps":
		map_page = 0
		maps = game.storage.slots()
		maps.reverse()
	if key=="places":
		venue_page = 0
	if key=="stops":
		stop_page = 0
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
		var parking: Dictionary = game.town.surfaces.get(Town.cell(game.mayor.position),{})
		if parking.get("kind")=="parking":
			venue = parking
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


func arrive(kind: String) -> void:
	if target_building.get("built",false):
		inspect(target_building)
	else:
		enter(kind)


func inspect(entry: Dictionary) -> void:
	inspected = entry
	stops = []
	var kind: String = entry.kind
	if kind in ["metro","airport","helipad","platform","station","marina","boatdock"]:
		for v in game.town.venues:
			if v==entry:
				continue
			if kind in ["platform","station"]:
				if v.kind in ["platform","station"] and game.transport.connected(entry,v):
					stops.append(v)
			elif v.kind==kind or (kind in ["marina","boatdock"] and v.kind in ["marina","boatdock"]):
				stops.append(v)
	show("venue")


func go(target: Vector2i, kind := "", venue := {}) -> void:
	var path: Array[Vector2i] = game.town.route(game.mayor.position,target)
	if path.is_empty():
		game.hud.toast("Сюда не пройти")
		return
	show("")
	game.stop_walking()
	target_building = venue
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
		go(choice.door,kind,choice)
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
		var error: String = city.spending_error(price)
		if error:
			notice = error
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


func _open_harbor() -> void:
	if not is_instance_valid(game) or not game.is_inside_tree():
		return
	game.save_city()
	if game.storage.failed:
		notice = "Не удалось записать карту. Вы остались здесь."
	elif game.get_tree().change_scene_to_file("res://scenes/harbor.tscn") != OK:
		notice = "Не удалось открыть новый Котоград"
	else:
		# Между старыми островами проигрыватель живёт в корне дерева.
		# Новая сцена запускает собственную музыку.
		if is_instance_valid(game.music):
			game.music.queue_free()
		return
	game.hud.queue_redraw()


func handle(key: String) -> void:
	match key:
		"close","dismiss","cancel": show("")
		"open_harbor": _open_harbor.call_deferred()
		"open_classic":
			if game.has_classic:
				game.save_city()
				JavaScriptBridge.get_interface("window").location.assign("2d.html")
		"city","rides","guide","wardrobe","decor","tasks","maps": show(key)
		"music","tracks":
			if game.music:
				show(key)
		"toggle_music":
			if game.music.audible():
				game.music.set_music(false)
			else:
				game.music.enable()
		"softer","louder": game.music.adjust(-10 if key=="softer" else 10)
		"new_map":
			var slots: Array = game.storage.slots()
			game.switch_map.call_deferred(slots.back()+1)
		"next_maps": map_page += 1
		"first_house":
			show("")
			game.select(0)
		"next_tasks": task_page += 1
		"places","stops": show(key)
		"next_places": venue_page += 1
		"next_stops": stop_page += 1
		"inside": enter(inspected.kind)
		"improve":
			notice = game.city.improve(inspected)
			if notice.is_empty():
				notice = "Улучшено! Уровень %d" % (inspected.level+1)
		"inspect":
			if building.get("built",false):
				inspect(building)
		"meet": meet(nearby)
		"enter":
			if building.get("built",false):
				inspect(building)
			elif not building.is_empty():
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
					notice = "Постройте дом для первого жителя" if game.cats.is_empty() else "У всех жителей всё хорошо"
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
		_:
			if key.begins_with("place_"):
				var v: Dictionary = game.town.venues[int(key.trim_prefix("place_"))]
				go(v.door,v.kind,v)
			elif key.begins_with("ride_"):
				var v: Dictionary = stops[int(key.trim_prefix("ride_"))]
				game.stop_walking()
				game.mayor.position = game.town.spot(v.door)
				game.position_camera()
				show("")
				game.hud.toast("Приехали! "+C.title(v.kind))
				game.save_city()
			elif key.begins_with("track_"):
				game.music.choose(key.trim_prefix("track_"))
				show("music")
			elif key.begins_with("slot_"):
				game.switch_map.call_deferred(int(key.trim_prefix("slot_")))
			elif key.begins_with("buy"):
				shop(int(key.substr(3)),panel=="decor")
			elif key.begins_with("friend"):
				approach(int(key.substr(6)))
	game.hud.queue_redraw()


func rows() -> Array:
	var city = game.city
	var menu := []
	match panel:
		"maps":
			menu.append(["new_map","Чистая карта","Создать остров"])
			menu.append(["open_harbor","Новая версия 3D","Вернуться"])
			var pages := ceili(float(maps.size())/4)
			map_page %= pages
			for id in maps.slice(map_page*4,map_page*4+4):
				var current: bool = id==game.storage.slot
				menu.append(["slot_"+str(id),game.storage.slot_name(id),"Вы здесь" if current else "Продолжить"])
			if pages>1:
				menu.append(["next_maps","Дальше" if map_page+1<pages else "В начало","Стр. %d из %d" % [map_page+1,pages]])
		"classic":
			menu = [["open_classic","Открыть 2D","Классический город"],["cancel","Остаться на острове","3D"]]
		"rides":
			for k in RIDES:
				if game.town.blank and k=="bus":
					continue
				menu.append([k,RIDES[k], "За руль" if k in ["car","bike"] else ("Кольцевой маршрут" if k=="bus" else "Вокруг острова")])
		"guide":
			menu = [["hall","Мэрия","Обустроить кабинет"],["shop","Магазин","Наряды мэра"],["cafe","Кафе","Зайти внутрь"],
				["house","Домик","В гости"],["pier","Причал","Встретить новосёла"],["falls","Водопад","Прогуляться"]]
			if game.town.blank:
				menu = menu.filter(func(row): return row[0]=="pier" or game.town.has_venue(row[0]))
			if not game.town.venues.is_empty():
				menu.push_front(["places","Все адреса","%d мест" % game.town.venues.size()])
		"places","stops":
			var ride := panel=="stops"
			var sites: Array = stops if ride else game.town.venues
			var pages := maxi(1,ceili(float(sites.size())/5))
			var page := (stop_page if ride else venue_page)%pages
			for j in range(page*5,mini(sites.size(),page*5+5)):
				var index := j if ride else sites.size()-1-j
				var entry: Dictionary = sites[index]
				menu.append([("ride_" if ride else "place_")+str(index),C.title(entry.kind),"%d, %d" % [entry.tile.x,entry.tile.y]])
			if pages>1:
				menu.append(["next_"+panel,"Дальше" if page+1<pages else "В начало","Стр. %d из %d" % [page+1,pages]])
		"venue":
			if C.room(inspected.kind):
				menu.append(["inside","Войти",""])
			if stops:
				menu.append(["stops","Поехать","%d направлений" % stops.size()])
			var cost := C.next_cost(inspected.kind,inspected.level)
			if cost:
				menu.append(["improve","Улучшить до ур. %d" % (inspected.level+2),"%d монет" % cost])
			menu.append(["cancel","Вернуться на улицу",""])
		"music":
			menu = [["toggle_music","Выключить музыку" if game.music.audible() else "Включить музыку",""],
				["tracks","Выбрать трек",""],["softer","Тише","−10%"],["louder","Громче","+10%"]]
		"tracks":
			for track in game.music.TRACKS:
				var title: String = "По времени суток" if track.id=="auto" else track.name
				menu.append(["track_"+track.id,title,"Выбран" if game.music.track==track.id else ""])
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
			if city.residents.is_empty():
				menu.append(["first_house","Построить дом","65 монет"] if city.orders.is_empty() else ["pier","Встретить на причале","Паром в пути"])
			elif menu.is_empty():
				menu.append(["find","Найти жителя","Познакомиться"])
		"city":
			if not game.rooms.active and not game.transport.mode and game.item<0:
				menu.append_array([["guide","Куда пойти","Маршруты"],["find","Навестить жителя","Поговорить"],["tasks","Просьбы жителей","Журнал"]])
			if game.music:
				menu.append(["music","Музыка","Включена" if game.music.audible() else "Выключена"])
	return menu
