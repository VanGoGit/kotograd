extends "res://scripts/harbor/venues.gd"
## Neighbouring rooms are smaller dioramas. Only the current room is loaded.
const EXTRA := {
	"house":["kitchen","bath"], "hall":["study","kitchen"], "cafe":["kitchen","lounge"],
	"shop":["stock","kitchen"], "terminal":["lounge","stock"], "office":["study","kitchen"],
	"workshop":["stock","dressing"], "salon":["bath","dressing"], "clinic":["bath","lounge"],
	"fitness":["dressing","bath"], "reading":["study","kitchen"], "laundry":["dressing","lounge"],
	"studio":["dressing","lounge"], "screen":["booth","lounge"], "club":["dressing","kitchen"],
	"games":["lounge","kitchen"], "gallery":["study","stock"], "observatory":["study","lounge"],
	"aquarium":["study","stock"],
}
const TITLES := {
	"house":["Гостиная","Living room"], "hall":["Кабинет","Mayor's office"], "cafe":["Зал","Dining room"],
	"shop":["Магазин","Shop"], "terminal":["Вестибюль","Lobby"], "office":["Офис","Office"],
	"workshop":["Мастерская","Workshop"], "salon":["Салон","Salon"], "clinic":["Приёмная","Reception"],
	"fitness":["Спортзал","Gym"], "reading":["Читальня","Reading room"], "laundry":["Прачечная","Laundry"],
	"studio":["Студия","Studio"], "screen":["Зал","Auditorium"], "club":["Танцпол","Dance floor"],
	"games":["Игровая","Games"], "gallery":["Галерея","Gallery"], "observatory":["Обзорная","Lookout"],
	"aquarium":["Аквариум","Aquarium"], "kitchen":["Кухня","Kitchen"], "bath":["Ванная","Bathroom"],
	"wc":["Туалет","Restroom"], "study":["Архив","Archive"], "stock":["Кладовая","Storage"],
	"dressing":["Гардероб","Changing room"], "lounge":["Отдых","Lounge"], "booth":["Аппаратная","Booth"],
}
const SIZES := {"kitchen":Vector2(0.78,0.82), "bath":Vector2(0.71,0.78), "wc":Vector2(0.56,0.68)}
const TONES := {"kitchen":Color("d76546"),"bath":Color("398fc4"),"wc":Color("ad638e"),
	"study":Color("38746d"),"stock":Color("bd7142"),"dressing":Color("8066ba"),"lounge":Color("db5866"),"booth":NAVY}
var room_id := ""
var _duck: MeshInstance3D


static func suite(layout_id: String) -> Array:
	if not EXTRA.has(layout_id):
		return []
	return [layout_id]+EXTRA[layout_id]+["wc"]


static func title(id: String, main: String) -> Array:
	if id == "stock" and main == "terminal": return ["Багажная","Luggage"]
	if id == "dressing" and main in ["studio","club"]: return ["Гримёрка","Backstage"]
	if id == "study" and main in ["aquarium","observatory"]: return ["Лаборатория","Lab"]
	if id == "study" and main == "reading": return ["Класс","Classroom"]
	if id == "kitchen" and main in ["office","reading","hall","shop"]: return ["Буфет","Pantry"]
	return TITLES[id]


func build(parent: Node3D, kind: String, furniture: Array[int]) -> void:
	if not room_id.is_empty() and room_id != kind:
		kind = room_id
		plan.scale = SIZES.get(kind,Vector2(0.74,0.8))
	super(parent,kind,furniture)


func _assemble() -> void:
	# Added furnishings use the same models, collisions and actions as the
	# built-in ones. Their stable IDs survive removing another copy.
	for id in plan.extras():
		plan.extra_id = id
		match id.substr(1).rstrip("0123456789"):
			"sofa": _sofa(0,0,TEAL)
			"chair": _chair(0,0,CORAL)
			"coffee_table": _tea_table(0,0)
			"plant": _plant(0,0)
			"shelves": _shelves(0,0)
			"stool": _stool(0,0)
			"speaker": _speaker(0,0)
	plan.extra_id = ""
	super()


func _accent(kind: String) -> Color:
	return TONES.get(kind,super(kind))


func _venue(kind: String) -> void:
	match kind:
		"kitchen": _kitchen()
		"bath": _bath()
		"wc": _restroom()
		"lounge": _lounge()
		"study","booth": _study(kind == "booth")
		"dressing": _dressing()
		"stock": _stock()
		_: super(kind)


func animate_room(time: float, action: String) -> void:
	super(time,action)
	if _duck:
		_duck.position.y = 0.62+0.013*sin(time*2.7)
		_duck.rotation.z = 0.076*sin(time*2.4)
		_duck.rotation.y = -0.48+0.18*sin(time*1.67)


func _back() -> float:
	return -3.125*plan.scale.y


func _hue() -> Color:
	return Plan.PAINT[plan.wall] if plan.wall else TONES[room_id]


func _color(default: Color) -> Color:
	return Plan.PAINT[plan.current.color] if plan.current and plan.current.color else default


func _part(key: String, pos: Vector3, size: Vector3, palette: Dictionary, rot := Vector3.ZERO) -> void:
	_furniture.append([Studio.recolor("room_"+key,palette),Transform3D(Basis.from_euler(rot)*Basis.from_scale(size),pos)])
	_track()


func _board(at: Vector3, size: Vector3, tint: Color, tilt := 0.0) -> void:
	_part("board",at,size,{"009086":tint},Vector3(0,0,tilt))


func _round(at: Vector3, width: float, height: float, tint: Color) -> void:
	_part("round",at,Vector3(width,height,width),{"009086":tint})


func _small_window(x: float, width := 0.84) -> void:
	_place("window",Vector3(x,0.13,_back()+0.17),_hue(),Vector3(width,0.91,1))


func _print(x: float, style: Finish) -> void:
	var at := Vector3(x,2.14,_back()+0.08)
	_place("picture_frame",at)
	_picture(at+Vector3.BACK*0.09,Vector2(0.706,0.816),style)


func _shelf(x: float, y: float, width: float) -> void:
	_board(Vector3(x,y,_back()+0.2),Vector3(width,0.08,0.4),WOOD)
	for s in [-1,1]:
		_board(Vector3(x+s*(width*0.5-0.18),y-0.113,_back()+0.132),Vector3(0.076,0.18,0.23),WALNUT)


func _linen(at: Vector3, tint: Color) -> void:
	for i in 3:
		var p := at+Vector3(0,0.068+i*0.136,0)
		_board(p,Vector3(0.76,0.135,0.52),[tint,CREAM,tint.lightened(0.26)][i])
		_board(p+Vector3(0.174,0,0.259),Vector3(0.063,0.121,0.008),HONEY)


func _basin(at: Vector3, size: Vector3, enamel: Color, water: Color) -> void:
	_part("basin",at,size,{"009086":enamel,"52bca5":enamel.lightened(0.19),
		"57b3bf":water.darkened(0.18),"85dfeb":water})


func _sink(x: float, z: float, width: float, kitchen := false) -> void:
	_piece("sink",x,z)
	_counter(x,z,width,TEAL if kitchen else PLUM)
	_basin(Vector3(x,0.891,z+0.05),Vector3(0.48,0.34,0.455),CREAM,PALE)
	_place("tap",Vector3(x,0.891,z-0.311),Color.TRANSPARENT,Vector3.ONE*0.89)
	_place("perfume",Vector3(x+width/2-0.19,0.901,z),ROSE if kitchen else MINT)
	for side in [-1,1]:
		_board(Vector3(x+side*0.131,0.619,z+0.393),Vector3(0.14,0.054,0.077),HONEY)
	if kitchen:
		_activity("water","Налить воды","Pour a glass of water",Vector3(x,0.69,z),
			Vector3(width,1.38,0.96),Vector2(x,z+0.97),0.38)


func _breakfast(x: float, z: float) -> void:
	_piece("dining",x,z)
	_block(x,z,1.33,1.33)
	_place("cafe_table",Vector3(x,0,z))
	_mug(x+0.23,0.704,z+0.127,TEAL)
	_round(Vector3(x-0.226,0.705,z-0.049),0.477,0.035,CREAM)
	_place("apple",Vector3(x-0.226,0.873,z-0.049),ROSE)
	var snack: Array = SNACKS.get(building,["tea","Выпить чаю","Have some tea"])
	_activity(snack[0],snack[1],snack[2],Vector3(x,0.52,z),Vector3(1.33,1.04,1.33),Vector2(x+1.04,z),0.38)


func _stool(x: float, z: float) -> void:
	_piece("stool",x,z)
	_block(x,z,0.62,0.62)
	_place("stool",Vector3(x,0,z))
	_seat(Vector3(x,0.508,z),0.32,Vector2(x,z+0.79),"Сесть на табурет","Sit on the stool","sit",0.73)
	spots.back().model = "stool"


func _kitchen() -> void:
	_small_window(0.64)
	_shelf(-1.07,2.11,1.34)
	for i in 3:
		var at := Vector3(-1.45+i*0.38,2.15,_back()+0.212)
		_round(at,0.26,0.32,CREAM)
		_round(at+Vector3.UP*0.32,0.28,0.062,[TEAL,ROSE,HONEY][i])
	_place("clock",Vector3(2.42,2.24,_back()),Color.TRANSPARENT,Vector3.ONE*0.83)
	var z := -1.74
	_piece("fridge",-2.58,z)
	_block(-2.58,z,1.16,1.02)
	_place("fridge",Vector3(-2.58,0,z),TEAL)
	_activity("apple","Взять яблоко","Get an apple",Vector3(-2.58,0.96,z),Vector3(1.16,1.92,1.03),Vector2(-2.58,z+0.99),0.39)
	_piece("stove",-1.02,z)
	_block(-1.02,z,1.24,0.97)
	_place("stove",Vector3(-1.02,0,z),CORAL)
	var pot := Vector3(-1.322,0.938,z)
	_round(pot,0.429,0.251,MINT)
	_round(pot+Vector3.UP*0.25,0.454,0.047,CREAM)
	_round(pot+Vector3.UP*0.297,0.112,0.055,WALNUT)
	for s in [-1,1]:
		_board(pot+Vector3(0.239*s,0.178,0),Vector3(0.142,0.049,0.094),WALNUT)
	_sink(0.597,z,1.952,true)
	_piece("counter",2.378,z)
	_counter(2.378,z,1.56,TEAL)
	if building in ["bakery","donut","icecream"]:
		_place("cake",Vector3(2.378,0.9,z))
	else:
		_place("espresso",Vector3(2.378,0.9,z-0.127))
		_mug(2.187,0.9,z+0.225,CREAM)
	_breakfast(-1.72,0.56)
	_stool(-2.712,0.76)
	_plant(2.67,0.92)


func _bath() -> void:
	_small_window(-1.44)
	_place("mirror",Vector3(1.428,2.144,_back()+0.08),Color.TRANSPARENT,Vector3.ONE*0.876)
	_activity("mirror","Посмотреться в зеркало","Check the mirror",Vector3(1.428,2.13,_back()+0.17),
		Vector3(2.16,1.32,0.33),Vector2(1.43,-0.46),-0.29)
	_piece("bath",-1.428,-1.15)
	_block(-1.428,-1.15,2.56,1.66)
	_basin(Vector3(-1.428,0.114,-1.15),Vector3(1.28,1.35,1.18),_color(Color("4eaace")),Color("67dfe6"))
	for s in [-1,1]:
		for end in [-1,1]:
			_round(Vector3(-1.428+0.83*s,0.015,-1.15+0.45*end),0.222,0.185,HONEY)
	_place("tap",Vector3(-2.104,0.883,-1.864))
	_duck = _moving("duck",Vector3(-1.252,0.62,-1.031))
	_duck.scale = Vector3.ONE*1.33
	for i in 19:
		var at := Vector3(-2.17+0.15*(i%4),0.62+0.074*sin(i*1.82),-1.153+0.34*cos(i*2.4))
		if i >= 13:
			at.x += 1.116
		_part("bubble",at,Vector3.ONE*(1.93+0.77*sin(i*1.51)),{"9edae7":Color("fffefa")})
	_sink(1.44,-1.546,2.38)
	_basket(2.236,0.627)
	_rug(-0.783,0.842,0.937,MINT)
	_plant(-2.46,0.994)


func _basket(x: float, z: float) -> void:
	_piece("basket",x,z)
	_block(x,z,0.96,0.747)
	_board(Vector3(x,0.32,z),Vector3(0.96,0.58,0.747),_color(WOOD))
	for line in 4:
		_board(Vector3(x,0.133+0.141*line,z),Vector3(0.982,0.052,0.759),_color(WOOD).lightened(0.26))
	_linen(Vector3(x,0.614,z),_color(CORAL))
	_activity("outfits","Сменить наряд","Change outfit",Vector3(x,0.53,z),Vector3(1.01,1.06,0.78),Vector2(x-0.963,z),0.33)


func _restroom() -> void:
	# A private corner, deliberately without a use spot or a selectable toy.
	_print(-1.44,Finish.CAPTAIN)
	_shelf(-0.246,1.847,1.214)
	_linen(Vector3(-0.258,1.896,_back()+0.215),_hue())
	_small_window(1.42,0.72)
	var tray := Vector3(-0.906,0.029,-0.546)
	var scale3 := Vector3(1.12,0.93,1.033)
	_block(tray.x,tray.z,2.24,1.45)
	_basin(tray,scale3,_hue(),Color("edc278"))
	_place("kitten",tray,_hue(),scale3)
	# A paw impression in the litter and a few scattered grains.
	_round(tray+Vector3(-0.254,0.332,0.076),0.278,0.009,Color("c7844b"))
	for i in 4:
		var a := (i-1.5)*0.756
		_round(tray+Vector3(-0.254+0.245*sin(a),0.333,0.068-0.245*cos(a)),0.107,0.009,Color("c7844b"))
	for i in 23:
		_round(tray+Vector3(0.482+0.308*sin(i*3.48),0.332,0.35*cos(i*1.9)),0.046,0.012,CREAM if i%2 else WOOD)
	# A slotted scoop propped up in a cup next to the sand bag.
	_block(0.78,-1.134,0.798,0.62)
	_bag(0.957,-1.203,0.025,TEAL)
	_round(Vector3(0.532,0.026,-0.94),0.274,0.33,HONEY)
	_board(Vector3(0.498,0.476,-0.94),Vector3(0.073,0.688,0.069),MINT,0.21)
	_board(Vector3(0.397,0.934,-0.94),Vector3(0.323,0.319,0.066),MINT,0.21)
	for i in 3:
		_board(Vector3(0.327+0.068*i,0.922+0.014*i,-0.904),Vector3(0.026,0.184,0.011),TEAL,0.21)
	_rug(-1.085,0.794,0.736,_hue())
	_plant(1.928,-0.126)


func _tea_table(x: float, z: float) -> void:
	_piece("coffee_table",x,z)
	_block(x,z,1.434,0.862)
	_place("coffee_table",Vector3(x,0,z))
	_mug(x-0.279,0.563,z+0.005,CREAM)
	_activity("tea","Выпить чаю","Have some tea",Vector3(x,0.406,z),
		Vector3(1.434,0.87,0.864),Vector2(x+1.078,z),0.38)


func _lounge() -> void:
	_small_window(0)
	_print(-2.01,Finish.CAPTAIN)
	_print(2.01,Finish.BOAT)
	_sofa(-1.503,-1.288,_hue())
	_rug(-1.212,0.62,1.128,TEAL)
	_tea_table(-1.258,0.611)
	_speaker(1.342,-1.533)
	_cooler(2.533,-1.533)
	_chair(1.693,0.384,TEAL,"book","Почитать на перерыве","Read on a break")
	_plant(2.784,1.116)


func _study(booth: bool) -> void:
	_small_window(-1.881)
	_place("panel",Vector3(1.203,2.295,_back()+0.091),HONEY,Vector3(0.82,0.82,1),NAVY)
	var decor_at := Vector3(1.203,2.295,_back()+0.21)
	if booth or building in ["zoo","aquarium"]:
		_picture(decor_at+Vector3.BACK*0.02,Vector2(2.405,1.143),Finish.REEF)
		_fish(decor_at+Vector3(0.227,-0.023,0.18),HONEY,0.831)
	elif layout(building) == "observatory":
		_place("stars",decor_at,Color.TRANSPARENT,Vector3.ONE*0.8)
	else:
		_place("report",decor_at+Vector3.DOWN*0.428,Color.TRANSPARENT,Vector3.ONE*0.8)
	_piece("workstation",-1.372,-1.44)
	_counter(-1.372,-1.44,2.781,_hue())
	_place("computer",Vector3(-1.337,0.901,-1.64))
	_mug(-2.383,0.901,-1.327,ROSE)
	_activity("work","Поработать за компьютером","Use the computer",Vector3(-1.372,1.019,-1.44),
		Vector3(2.78,2.038,1.03),Vector2(-1.4,-0.46))
	if booth:
		_piece("camera",1.523,-1.063)
		_block(1.523,-1.063,1.1,1.1)
		_place("camera",Vector3(1.523,0,-1.063))
		_activity("camera","Сделать снимок","Take a picture",Vector3(1.523,1.22,-1.063),
			Vector3(1.06,1.93,1.04),Vector2(1.54,-0.11),0.38)
		_speaker(2.651,0.555)
	else:
		_shelves(1.312,-1.701,0.66)
		_globe(2.231,0.394)
	_chair(-1.106,0.682,TEAL,"book","Изучить записи","Read the notes")
	_plant(-2.757,0.328)


func _dressing() -> void:
	_small_window(-1.703)
	_place("mirror",Vector3(1.521,2.108,_back()+0.134),Color.TRANSPARENT,Vector3.ONE*0.931)
	_counter(1.521,-1.657,2.592,_hue())
	for i in 3:
		_place("perfume",Vector3(0.813+i*0.296,0.901,-1.654),[PLUM,HONEY,MINT][i])
	_linen(Vector3(2.203,0.9,-1.654),ROSE)
	_activity("mirror","Полюбоваться в зеркало","Check the mirror",Vector3(1.521,1.475,-1.772),
		Vector3(2.584,2.949,1.25),Vector2(1.5,-0.693),-0.31)
	_piece("rack",-1.629,-1.636)
	_block(-1.629,-1.636,2.564,0.736)
	_place("rack",Vector3(-1.629,0,-1.636))
	for i in 4:
		_place("garment",Vector3(-2.554+i*0.616,0,-1.636),[PLUM,HONEY,ROSE,TEAL][i])
	_activity("outfits","Примерить наряд","Change outfit",Vector3(-1.629,0.945,-1.636),
		Vector3(2.56,1.89,0.74),Vector2(-1.604,-0.657),0.0)
	_sofa(-1.877,0.486,TEAL)
	_rug(0.163,0.736,0.772,_hue())
	_plant(2.561,0.651)


func _stock() -> void:
	_small_window(0)
	_print(-2.017,Finish.BOAT)
	_print(2.017,Finish.CAPTAIN)
	_piece("crates",-1.961,-1.443)
	_block(-1.961,-1.443,1.746,0.826)
	for s in [-1,1]:
		_place("crate",Vector3(-1.961+s*0.443,0.413,-1.443))
	var luggage := layout(building) == "terminal"
	_place("suitcase" if luggage else "crate",Vector3(-1.884,0.8 if luggage else 1.204,-1.444),CORAL)
	_activity("box","Взять посылку","Hold a parcel",Vector3(-1.961,0.884,-1.443),
		Vector3(1.75,1.768,0.827),Vector2(-1.96,-0.53),0.304)
	if luggage:
		for i in 3:
			var x := 0.771+i*0.942
			_piece("suitcase",x,-1.384)
			_block(x,-1.384,0.755,0.52)
			_place("suitcase",Vector3(x,0,-1.384),[TEAL,PLUM,HONEY][i],Vector3(1,1+i*0.174,1))
	else:
		_piece("counter",1.521,-1.553)
		_counter(1.521,-1.553,2.706,TEAL)
		for i in 4:
			_bag(0.654+i*0.578,-1.577,0.916,[CORAL,PLUM,HONEY,TEAL][i])
		_activity("bag","Взять пакет","Pick up a bag",Vector3(1.521,0.771,-1.553),
			Vector3(2.71,1.542,0.94),Vector2(1.53,-0.59),0.33)
	_chair(-1.914,0.752,TEAL)
	_cooler(2.603,0.512)
