extends Node3D
## Казна, распорядок дня, новосёлы и отношения с жителями.
const Town = preload("res://scripts/island/town.gd")
const Cat = preload("res://scripts/island/cat.gd")
const Land = preload("res://scripts/island/land.gd")
const DAY := 150.0
const NAMES := ["Луна","Барсик","Ириска","Маркиз","Соня","Пончик","Рыжик","Снежок","Тучка","Мурка","Уголёк","Пушок"]
const REQUESTS := ["flowers","bench","palm","road","cafe","shop","house","sand","hill"]
const WISHES := ["Хочу цветы возле дома. Разобьёте клумбу?","Негде присесть. Поставите скамейку?",
	"Посадите пальму, чтобы было больше тени.","Мне бы новую дорожку для прогулок.",
	"Откроете ещё одно кафе? Обожаю молоко!","Городу нужен новый магазин.",
	"У меня друзья на материке. Постройте домик!","Сделайте песочницу для котят.","Насыпьте холм. Хочу смотреть на море!"]
const JOBS := {"hall":["Секретарь"],"shop":["Продавец","Кладовщик","Кассир"],"cafe":["Повар","Бариста"]}
const CLOTH_PRICES := [0,30,40,45,65]
const FURNITURE_PRICES := [20,55,35,15,40]
const PIER := Vector2i(0,Land.PIER_END)
var game
var money := 480
var day := 1
var hour := 10.0
var tax_time := 0.0
var workers := 0
var jobs := 0
var residents: Array[Dictionary] = []
var orders: Array[Dictionary] = []
var wardrobe := [0]
var ferry: Node3D
var passenger: Node3D
var voyage := 0.0
var hearts: Node3D
var heart_time := 0.0
var locked := 0
var saved_profiles := {}
var visitor_total := 0
var last_hour := -1


func setup(main) -> void:
	game = main
	var homes := []
	for venue in game.town.venues:
		if venue.kind=="house":
			homes.append(venue.door)
	for i in game.cats.size():
		register("local"+str(i), NAMES[i], homes[i%homes.size()])
	ferry = make_ferry()
	ferry.hide()
	var shape := Town.Props.Shapes.new()
	for s in [-1,1]:
		shape.ball(Vector3(s*0.075,0.07,0),Vector3.ONE*0.095,Color("ff446c"),8,5)
	shape.rod(Vector3(0,0.061,0),Vector3(0,-0.151,0),0.158,Color("ff446c"),0.009,7)
	hearts = shape.instance(self)
	hearts.hide()
	assign_jobs()


func income() -> int:
	return 2*residents.size()+4*workers


func spending_error(cost: int, housing := false) -> String:
	if money<cost:
		return "Не хватает %d монет" % (cost-money)
	if not housing and residents.is_empty() and orders.is_empty() and money-cost<Town.PRICES[0]:
		return "Оставьте %d монет на первый дом" % Town.PRICES[0]
	return ""


func register(id: String, title: String, home: Vector2i) -> void:
	var r := {"id":id,"title":title,"home":home,"job":"Пока без работы","work":null,
		"love":0,"pet_day":0,"talk_day":0,"quest":0,"wish":residents.size()%REQUESTS.size(),
		"moving":false,"bag":null,"schedule":-1,"quest_at":0}
	var profile: Dictionary = saved_profiles.get(id,{})
	for k in ["love","pet_day","talk_day","quest","wish","quest_at"]:
		if profile.has(k):
			r[k] = int(profile[k])
	r.wish = posmod(r.wish,REQUESTS.size())
	r.quest = clampi(r.quest,0,3)
	residents.append(r)


func assign_jobs() -> void:
	jobs = 0
	workers = 0
	for r in residents:
		r.work = null
		r.job = "Пока без работы"
		r.schedule = -1
	for v in game.town.venues:
		for title in JOBS.get(v.kind,[]):
			jobs += 1
			if workers<residents.size():
				var r := residents[workers]
				r.job = title+" · "+Town.TITLES[v.kind]
				r.work = v.door
				workers += 1


func tick(delta: float) -> void:
	hour = fmod(hour+delta*24.0/DAY,24.0)
	tax_time += delta
	if tax_time>=DAY:
		tax_time -= DAY
		money += income()
		day += 1
		game.hud.toast("День %d   ·   Налоги +%d" % [day,income()])
		game.save_city()
	if last_hour!=int(hour*6):
		last_hour = int(hour*6)
		game.hud.queue_redraw()
	arrivals(delta)
	if heart_time>0:
		heart_time -= delta
		hearts.position.y += delta*0.72
		hearts.rotation.y = game.yaw
		hearts.visible = heart_time>0


func new_route(i: int) -> Array[Vector2i]:
	var r := residents[i]
	var p: Vector3 = game.cats[i].position
	var shift := 1 if hour>=8 and hour<16 and r.work!=null else (2 if hour>=21 or hour<6 else 0)
	if r.moving:
		if Town.cell(p)==r.home:
			r.moving = false
			if is_instance_valid(r.bag):
				r.bag.queue_free()
			game.hud.toast(r.title+" дома!")
			game.save_city()
		else:
			return game.town.route(p,r.home)
	if shift!=r.schedule:
		r.schedule = shift
		if shift>0:
			return game.town.route(p,r.work if shift==1 else r.home)
	if shift==2:
		game.waits[i] = 2.5
		return []
	if shift==1 and randf()<0.5:
		return game.town.route(p,r.work)
	var dest := Vector2i(randi_range(-19,19),randi_range(-15,18))
	if i<4:
		dest = Vector2i(randi_range(-9,9),randi_range(-5,7))
	if i%3==0:
		dest.y = randi_range(0,2)
	return game.town.route(p,dest)


func built(entry: Dictionary) -> void:
	if entry.kind=="house":
		visitor_total += 1
		var title: String = Cat.Defs.CAT_NAMES[(visitor_total*17+10)%Cat.Defs.CAT_NAMES.size()]
		orders.append({"id":"guest"+str(visitor_total),"title":title,"home":entry.door,"serial":visitor_total})
	elif entry.kind in JOBS:
		assign_jobs()
	for r in residents:
		if r.quest==1 and REQUESTS[r.wish]==entry.kind:
			r.quest = 2
			r.quest_at = game.town.placed.size()


func undo(entry: Dictionary) -> void:
	if entry.kind=="house":
		# У домов напротив может быть общий выход. Отменяется последний рейс к нему.
		var pending := false
		for j in range(orders.size()-1,-1,-1):
			var order := orders[j]
			if order.home==entry.door:
				if j==0:
					voyage = 0
					ferry.hide()
					if is_instance_valid(passenger):
						passenger.queue_free()
						passenger = null
				orders.remove_at(j)
				pending = true
				break
		if not pending:
			for i in range(residents.size()-1,-1,-1):
				if residents[i].has("serial") and residents[i].home==entry.door:
					game.cats[i].queue_free()
					game.cats.remove_at(i)
					game.paths.remove_at(i)
					game.waits.remove_at(i)
					residents.remove_at(i)
					break
	assign_jobs()
	for r in residents:
		if r.quest==2 and r.quest_at==game.town.placed.size():
			r.quest = 1
			r.quest_at = 0


func pet(i: int) -> void:
	var r := residents[i]
	if r.pet_day!=day:
		r.pet_day = day
		r.love += 1
	heart_time = 1.55
	hearts.position = game.cats[i].position+Vector3.UP*1.52
	hearts.show()
	game.hud.toast("%s мурчит   ·   Дружба %d/3" % [r.title,mini(r.love,3)])


func talk(i: int) -> void:
	var r := residents[i]
	if r.talk_day!=day:
		r.talk_day = day
		r.love += 1


func quest_action(i: int) -> void:
	var r := residents[i]
	if r.quest==0:
		r.quest = 1
		game.hud.toast("Просьба принята")
	elif r.quest==2:
		r.quest = 3
		r.love += 2
		money += 25
		# Нельзя получить награду и вернуть цену уже оплаченной работы.
		locked = game.town.placed.size()
		game.hud.toast("Спасибо от "+r.title+"!   +25 монет")


func make_ferry() -> Node3D:
	var m := Town.Props.Shapes.new()
	m.box(Vector3(0,0.09,0),Vector3(2.35,0.53,1.4),Color("d8423a"))
	m.box(Vector3(0,0.406,0),Vector3(2.43,0.14,1.506),Color("fff1d2"))
	m.box(Vector3(-0.49,0.883,0),Vector3(1.02,0.881,1.11),Color("ffca4c"))
	for side in [-1,1]:
		m.box(Vector3(-0.49,1.006,side*0.567),Vector3(0.841,0.409,0.04),Color("318ea3"))
		m.box(Vector3(side*0.513-0.49,1.006,0),Vector3(0.065,0.409,0.884),Color("318ea3"))
	m.box(Vector3(-0.49,1.39,0),Vector3(1.235,0.132,1.34),Color("fff1d2"))
	m.disk(-0.65,1.43,0,0.163,0.416,Color("183a59"))
	m.disk(-0.65,1.812,0,0.183,0.143,Color("ef493a"))
	return m.instance(self)


func make_guest(order: Dictionary) -> Node3D:
	var cat := Cat.new()
	var coats := ["white","calico","gray","black","ginger","tabby"]
	cat.setup(coats[order.serial%coats.size()],Color.from_hsv(fmod(order.serial*0.373,1.0),0.65,0.91))
	return cat


func spawn_guest(order: Dictionary, moving: bool) -> void:
	var cat := passenger if is_instance_valid(passenger) else make_guest(order)
	if cat.get_parent()==ferry:
		ferry.remove_child(cat)
		passenger = null
	game.add_child(cat)
	cat.rotation.y = PI
	cat.position = game.town.spot(PIER if moving else order.home)
	game.cats.append(cat)
	game.paths.append([])
	game.waits.append(0.0)
	register(order.id,order.title,order.home)
	var r := residents.back() as Dictionary
	r.serial = order.serial
	r.moving = moving
	if moving:
		var bag := Town.Props.Shapes.new()
		bag.box(Vector3(0.547,0.267,0),Vector3(0.376,0.366,0.249),Color("b3542f"))
		bag.box(Vector3(0.541,0.455,0),Vector3(0.163,0.082,0.074),Color("533223"))
		for s in [-1,1]:
			bag.box(Vector3(0.544+s*0.112,0.263,0),Vector3(0.043,0.393,0.274),Color("ffbb3c"))
		r.bag = bag.instance(cat)
	assign_jobs()


func arrivals(delta: float) -> void:
	if orders.is_empty() and voyage==0:
		return
	var before := voyage
	voyage += delta
	if voyage<8:
		if not is_instance_valid(passenger):
			passenger = make_guest(orders[0])
			ferry.add_child(passenger)
			passenger.position = Vector3(0.61,0.48,0.0)
			passenger.rotation.y = PI
		passenger.animate(delta,0)
		ferry.show()
		ferry.position = Vector3(-0.61,-0.46+0.044*sin(voyage*2.7),lerpf(46,30.23,smoothstep(0,8,voyage)))
	elif before<8:
		var order: Dictionary = orders.pop_front()
		spawn_guest(order,true)
		game.hud.toast(order.title+" на причале с чемоданом!")
		game.save_city()
	elif voyage<14:
		ferry.position.z = lerpf(30.23,46,smoothstep(8,14,voyage))
	else:
		ferry.hide()
		voyage = 0
