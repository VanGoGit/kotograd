extends "res://scripts/island/room_model.gd"
## Координаты действий храним рядом с геометрией. Все они локальны для комнаты.
const SNACKS := {
	"bakery":["loaf","Попробовать багет","Taste a baguette"],
	"cafe":["cup","Выпить кофе","Have coffee"],
	"sushi":["roll","Попробовать ролл","Try a sushi roll"],
	"pizzeria":["slice","Съесть кусочек пиццы","Have a slice of pizza"],
	"icecream":["cone","Съесть мороженое","Have ice cream"],
	"burger":["burger","Съесть бургер","Have a burger"],
	"tacotruck":["taco","Попробовать тако","Try a taco"],
	"donut":["donut","Съесть пончик","Have a donut"],
	"boba":["tea","Выпить бабл-ти","Try bubble tea"],
	"juicebar":["juice","Выпить сок","Drink some juice"],
	"restaurant":["roll","Попробовать блюдо дня","Taste today's special"],
	"market":["apple","Попробовать яблоко","Try an apple"]
}
const GOODS := {
	"techstore":["camera","Сделать снимок","Take a picture"],
	"bookstore":["book","Полистать книгу","Browse a book"],
	"toystore":["plush","Обнять игрушку","Hug a plushie"],
	"petshop":["balloon","Взять шарик","Hold a balloon"],
	"florist":["flower","Понюхать цветок","Smell a flower"],
	"pharmacy":["water","Выпить воды","Drink some water"],
	"supermarket":["apple","Попробовать яблоко","Try an apple"]
}

var building := ""
var spots: Array[Dictionary] = []
var lamp: OmniLight3D
var globe: MeshInstance3D
var _root: Node3D


func build(parent: Node3D, kind: String, furniture: Array[int]) -> void:
	_root = parent
	super(parent,kind,furniture)


func _accent(kind: String) -> Color:
	match kind:
		"reading","workshop","office","laundry": return TEAL
		"terminal","screen","observatory","aquarium": return NAVY
		"studio","games","club": return Color("6654a6")
		"fitness","gallery","salon": return Color("d56350")
	return ACCENTS.get(kind,Color("3a91a5"))


func _activity(action: String, ru: String, en: String, center: Vector3, size: Vector3, front: Vector2, yaw := PI) -> void:
	spots.append({"action":action,"ru":ru,"en":en,"box":AABB(center-size/2,size),
			"front":front,"yaw":yaw})


func _seat(pos: Vector3, angle: float, front: Vector2, ru: String, en: String, action := "sit", width := 0.88) -> void:
	_activity(action,ru,en,pos,Vector3(width,0.87,0.86),front,angle)
	spots.back().seat = pos


func _chair(x: float, z: float, tint: Color, action := "sit", ru := "Сесть на стул", en := "Sit on a chair") -> void:
	_block(x,z,0.88,0.9)
	for side in [-1,1]:
		for end in [-1,1]:
			m.disk(x+side*0.302,0.02,z+end*0.27,0.05,0.435,WALNUT,0.068)
		m.disk(x+side*0.302,0.44,z-0.31,0.05,0.536,WOOD)
	m.box(Vector3(x,0.406,z),Vector3(0.85,0.106,0.757),_finish(WOOD,Finish.GRAIN))
	m.box(Vector3(x,0.493,z),Vector3(0.792,0.097,0.708),_finish(tint,Finish.QUILT))
	m.box(Vector3(x,0.908,z-0.31),Vector3(0.866,0.324,0.137),tint)
	m.rod(Vector3(x,0.92,z-0.246),Vector3(x,0.92,z-0.221),0.075,HONEY)
	_seat(Vector3(x,0.54,z+0.07),0,Vector2(x,z+0.97),ru,en,action)


func _plant(x: float, z: float) -> void:
	super(x,z)
	var side := -1.0 if x>0 else 1.0
	var offset := Vector2(side*0.83,0.39)
	if x>3.7 and z < -2:
		offset = Vector2(-0.31,0.89)
	_activity("water_plant","Полить цветок","Water the plant",Vector3(x,0.76,z),
			Vector3(0.92,1.56,0.92),Vector2(x,z)+offset,atan2(-offset.x,-offset.y))


func _sofa(x: float, z: float, tint: Color) -> void:
	super(x,z,tint)
	_seat(Vector3(x,0.526,z+0.206),0,Vector2(x,z+1.01),"Сесть на диван","Sit on the sofa","sit",2.24)


func _shelves(x: float, z: float) -> void:
	super(x,z)
	_activity("book","Почитать книгу","Read a book",Vector3(x,1.03,z),Vector3(1.95,2.07,0.6),Vector2(x,z+0.93),-0.21)


func _globe(x: float, z: float) -> void:
	var room_mesh := m
	m = Shapes.new()
	m.frame.origin = Vector3(-x,0,-z)
	super(x,z)
	globe = m.instance(_root)
	globe.position = Vector3(x,0,z)
	m = room_mesh
	_activity("globe","Покрутить глобус","Spin the globe",Vector3(x,0.83,z),
			Vector3(1.04,1.68,1.04),Vector2(x-0.83,z+0.53),2.08)


func _hall(furniture: Array[int]) -> void:
	super(furniture)
	# За столом можно пройти сбоку к рабочему креслу.
	obstacles[0] = Rect2(-1.5,-1.55,3,1.1)
	_block(0,-1.91,0.96,0.77)
	_seat(Vector3(0,0.644,-1.81),0,Vector2(1,-2.14),"Сесть в кресло мэра","Take the mayor's seat","work",1.01)
	_activity("city","Посмотреть отчёт","View city report",Vector3(0,0.52,-0.98),
			Vector3(3,1.07,1.08),Vector2(0,0.08))
	_activity("cup","Выпить кофе","Have coffee",Vector3(0.89,1.13,-1),Vector3(0.54,0.4,0.52),Vector2(1,0.12),-0.39)


func _house() -> void:
	super()
	_activity("sleep","Вздремнуть на кровати","Nap in bed",Vector3(-2.911,0.6,-1.149),
			Vector3(2.16,1.24,2.94),Vector2(-1.32,-0.52),0.33)
	spots.back().seat = Vector3(-2.62,0.808,-0.95)
	_activity("tea","Выпить чаю","Have some tea",Vector3(2.387,0.39,0.146),
			Vector3(1.44,0.85,0.87),Vector2(1.17,0.55),0.33)
	_activity("light","Включить лампу","Switch on the lamp",Vector3(-1.259,0.71,-2.016),
			Vector3(0.75,1.43,0.79),Vector2(-1,-1.08),-2.83)
	lamp = OmniLight3D.new()
	lamp.light_color = Color("ffae46")
	lamp.position = Vector3(-1.26,1.46,-1.94)
	lamp.light_energy = 2.8
	lamp.omni_range = 4.7
	lamp.hide()
	_root.add_child(lamp)


func _shop() -> void:
	super()
	_chair(-2.04,0.91,ACCENTS.shop)
	_activity("outfits","Примерить наряд","Try on an outfit",Vector3(1.716,0.97,-1.717),
			Vector3(2.62,1.91,0.74),Vector2(1.7,-0.72),0)
	var goods: Array = GOODS.get(building,["mirror","Посмотреться в зеркало","Look in the mirror"])
	_activity(goods[0],goods[1],goods[2],Vector3(3.1,0.57,0.667),Vector3(1.25,1.22,1.25),Vector2(2,0.83),0.3)
	_activity("bag","Взять пакет","Pick up a bag",Vector3(-2.872,0.775,-1.426),
			Vector3(2.38,1.6,1.08),Vector2(-2.8,-0.36),0.32)


func _cafe() -> void:
	super()
	var food: Array = SNACKS.get(building,SNACKS.cafe)
	for side in [-1,1]:
		var x: float = side*2.686
		for end in [-1,1]:
			var z: float = 0.643+end
			_seat(Vector3(x,0.508,z),0.34*end*side+(PI if end>0 else 0.0),
					Vector2(x-side*1.14,z),"Сесть на табурет","Sit on the stool","sit",0.76)
		# Щелчок по столу ведёт на дальний табурет, мордочкой к камере.
		_activity(food[0],food[1],food[2],Vector3(x,0.538,0.65),Vector3(1.31,0.88,1.19),
				Vector2(x-side*1.14,-0.36),-0.15*side)
		spots.back().seat = Vector3(x,0.508,-0.357)
	_activity("cup","Выпить кофе у стойки","Have coffee at the counter",Vector3(-1.53,1.24,-1.84),
			Vector3(1.14,0.97,1.1),Vector2(-1.46,-0.73),0.39)
	_activity("donut","Попробовать десерт","Try dessert",Vector3(0,1.05,-1.8),
			Vector3(1.21,0.92,1.08),Vector2(0,-0.68),-0.31)
	_activity(food[0],food[1],food[2],Vector3(1.69,1.04,-1.8),Vector3(1.25,1.02,1.11),Vector2(1.58,-0.72),-0.38)
