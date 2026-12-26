extends "res://scripts/harbor/room_decor.gd"
## Общественные интерьеры. Каждый предмет и точку подхода к нему задаём вместе.
const Catalog = preload("res://scripts/harbor/building_types.gd")
const CORAL := Color("fb775d")
const MINT := Color("73dbbf")
const PLUM := Color("6b5199")

var _school: Array[MeshInstance3D] = []
var _origins: Array[Vector3] = []
var _bubbles: Array[MeshInstance3D] = []
var _records: Array[MeshInstance3D] = []
var _faders: Array[MeshInstance3D] = []
var _sticks: Array[MeshInstance3D] = []
var _cursor: MeshInstance3D


static func layout(id: String) -> String:
	var room_kind := Catalog.room(id)
	if room_kind != "":
		return room_kind
	match id:
		"hotel","motel": return "house"
		"station","metro","airport","busstation","taxidepot","garage","cargoport": return "terminal"
		"barber","groomer","tattoo","spa": return "salon"
		"gym","yoga","surf","stadium": return "fitness"
		"vet","hospital","dentist","lab": return "clinic"
		"laundry": return "laundry"
		"itoffice","office","exchange","bank","insurance","lawfirm","adagency","design",\
				"architect","gamestudio","datacenter","coworking","newspaper","post",\
				"police","fire","courthouse","cardealer": return "office"
		"factory","clothing","warehouse","powerplant","waterplant","solar","recycling",\
				"construction","autorepair","carwash","gasstation","farm": return "workshop"
		"school","university","kindergarten","library": return "reading"
		"studio","blogstudio","radio","recording","tvcenter","capitol": return "studio"
		"cinema","theater","chinese": return "screen"
		"nightclub","concert": return "club"
		"arcade","bowling": return "games"
		"gallery","museum","getty": return "gallery"
		"observatory","marina","lifeguard","tower": return "observatory"
		"aquarium","zoo": return "aquarium"
	return ""


func _venue(kind: String) -> void:
	match kind:
		"terminal": _terminal()
		"office": _office()
		"workshop": _workshop()
		"salon": _salon()
		"clinic": _clinic()
		"fitness": _fitness()
		"reading": _reading()
		"laundry": _laundry()
		"studio": _studio()
		"screen": _screen()
		"club": _club()
		"games": _games()
		"gallery": _gallery()
		"observatory": _observatory()
		"aquarium": _aquarium()


func animate_room(time: float, action: String) -> void:
	var working := action == "work"
	for i in _school.size():
		var phase := time*(1.31 if working else 0.84)+i*2.39
		var fish := _school[i]
		# В автомате рыбка меньше, чем на киноэкране и в аквариуме.
		var range_x := 0.094 if not _sticks.is_empty() else 0.43 if _school.size()==1 else 0.29
		fish.position = _origins[i]+Vector3(range_x*sin(phase),range_x*0.49*cos(1.63*phase),0)
		fish.rotation.z = 0.118*sin(2.31*phase)
		fish.rotation.y = 0.081*sin(5.77*phase)
	for i in _bubbles.size():
		var progress := fposmod(time*0.31+i*0.2,1.0)
		var bubble := _bubbles[i]
		bubble.position.x = 0.29+0.12*sin(8.7*progress+i*1.41)
		bubble.position.y = 0.63+progress*1.89
		bubble.scale = Vector3.ONE*(0.92+i*0.18)*sin(PI*progress)
	for i in _records.size():
		_records[i].rotation.y = -time*(3.46+i*0.48)
	for i in _faders.size():
		_faders[i].position.z = -1.92+0.187*sin(time*(1.62+i*0.06)+i*4.77)
	for i in _sticks.size():
		_sticks[i].rotation.z = 0.38*sin(time*6.5+i*2.1) if working else 0.0
	if _cursor:
		_cursor.visible = working or sin(time*4.88)>0
		_cursor.position.x = -3.08+0.058*floorf(fposmod(time*7,16)) if working else -3.08


func _panel(tint: Color, rim := WALNUT) -> void:
	_place("panel",Vector3(0,2.1,-3.02),rim,Vector3.ONE,tint)


func _mural(style: Finish) -> void:
	_panel(WALNUT,HONEY)
	_picture(Vector3(0,2.1,-2.88),Vector2(2.89,1.35),style)


func _counter(x: float, z: float, width: float, color: Color) -> void:
	_block(x,z,width,0.92)
	_place("counter",Vector3(x,0,z),color,Vector3(width/3.0,1,1))


func _cooler(x: float, z: float) -> void:
	_piece("cooler",x,z)
	_block(x,z,0.65,0.65)
	_place("cooler",Vector3(x,0,z))
	_activity("water","Попить воды","Drink water",Vector3(x,0.87,z),Vector3(0.72,1.72,0.72),Vector2(x,z+0.88),0.32)


func _speaker(x: float, z: float) -> void:
	_piece("speaker",x,z)
	_block(x,z,0.82,0.7)
	_place("speaker",Vector3(x,0,z))
	_activity("radio","Включить радио","Tune the radio",Vector3(x,0.76,z),Vector3(0.84,1.5,0.84),Vector2(x,z+0.96))


func _terminal() -> void:
	# Схема двух линий с пересадкой, ряды кресел и багаж перед окном.
	_panel(NAVY,HONEY)
	_place("metro",Vector3(0,2.1,-2.83))
	_activity("city","Сводка по городу","City overview",Vector3(0,2.1,-2.96),Vector3(3.1,1.6,0.3),Vector2(0,-1.7))
	_chair(-1.44,-1.24,TEAL,"book","Почитать в ожидании","Read while waiting")
	_chair(-2.51,-1.24,TEAL)
	_chair(-3.58,-1.24,TEAL)
	_cooler(3.62,-2.13)
	for j in 2:
		var x := 1.53+j*0.92
		var y := 0.75+j*0.21
		_piece("suitcase",x,-1.4)
		_block(x,-1.4,0.75,0.51)
		_place("suitcase",Vector3(x,0,-1.4),CORAL if j else HONEY,Vector3(1,y/0.75,1))
	_plant(3.74,0.64)


func _office() -> void:
	_panel(TEAL)
	_place("report",Vector3(0,1.57,-2.85))
	_activity("city","Посмотреть отчёт","View city report",Vector3(0,2.1,-2.93),Vector3(3.05,1.6,0.26),Vector2(0,-1.85))
	_piece("workstation",-2.61,-1.42)
	_counter(-2.61,-1.42,2.92,TEAL)
	_place("computer",Vector3(-2.61,0.9,-1.61))
	_cursor = _moving("cursor",Vector3(-3.08,1.25,-1.5))
	_activity("work","Поработать","Type at the desk",Vector3(-2.25,0.99,-1.42),Vector3(2.16,1.98,0.94),Vector2(-2.6,-0.6))
	_mug(-3.65,0.9,-1.34,CORAL)
	_activity("cup","Выпить кофе","Have coffee",Vector3(-3.68,0.89,-1.42),Vector3(0.66,0.65,0.94),Vector2(-3.6,-0.6),0.47)
	_sofa(2.61,-1.61,PLUM)
	_plant(-3.52,0.94)
	_cooler(3.52,0.74)


func _workshop() -> void:
	_panel(NAVY,HONEY)
	_counter(0,-1.94,3.54,TEAL)
	for i in 5:
		var x := (i-2)*0.54
		_place("hammer",Vector3(x,1.76,-2.8),PALE if i%2 else HONEY)
		_place("crate",Vector3(x,1.01,-1.97),Color.TRANSPARENT,Vector3(0.52,0.28,0.6))
	_activity("hammer","Постучать молотком","Use the hammer",Vector3(0,1.29,-2.15),Vector3(3.6,2.56,1.38),Vector2(0,-1.0))
	_piece("crates",-2.96,-1.98)
	for row in 2:
		for i in (2-row):
			var center := Vector3(-3.4+i*0.87+row*0.26,0.412+row*0.78,-1.98)
			_place("crate",center)
	_block(-2.96,-1.98,1.68,0.81)
	if building == "farm":
		for i in 3:
			var p := Vector3(-3.37+i*0.25,1.72,-1.93)
			_place("apple",p,LEAF if i==1 else ROSE)
		_activity("apple","Попробовать яблоко","Taste an apple",Vector3(-2.96,0.98,-1.98),Vector3(1.7,1.97,0.85),Vector2(-2.96,-1),0.32)
	elif building == "clothing":
		_activity("outfits","Примерить обновку","Try on new clothes",Vector3(-2.96,0.81,-1.98),Vector3(1.7,1.64,0.85),Vector2(-2.96,-1),0.0)
	else:
		_activity("box","Взять посылку","Hold a parcel",Vector3(-2.96,0.81,-1.98),Vector3(1.7,1.64,0.85),Vector2(-2.96,-1),0.32)
	_cooler(3.54,-2.17)
	_chair(-2.9,0.34,TEAL)
	_chair(2.9,0.34,CORAL,"cup","Перерыв на кофе","Coffee break")


func _salon() -> void:
	_panel(PLUM,HONEY)
	_place("mirror",Vector3(0,2.11,-2.87))
	_counter(0,-2.23,3.12,PLUM)
	for i in 4:
		var x := -1.2+i*0.26
		_place("perfume",Vector3(x,0.9,-2.23),MINT if i%2 else CORAL,Vector3(1,1.28 if i%2 else 1.0,1))
	_activity("mirror","Полюбоваться в зеркало","Check the mirror",Vector3(-0.41,1.48,-2.43),Vector3(2.24,2.92,1.31),Vector2(-0.4,-1.24),-0.32)
	_bag(1.08,-2.19,0.9,ROSE)
	_activity("outfits","Подобрать наряд","Choose an outfit",Vector3(1.12,0.82,-2.21),Vector3(0.84,1.67,1),Vector2(1.12,-1.24),0.0)
	_plant(-3.52,-2.26)
	_sofa(2.96,-0.48,CORAL)
	if building == "spa":
		_chair(-2.83,0.14,PLUM,"flower","Вдохнуть аромат цветов","Smell a flower")
	else:
		_chair(-2.83,0.14,PLUM)
	_rug(0,0.42,1.17,PLUM)


func _clinic() -> void:
	_panel(MINT)
	_place("cross",Vector3(0,2.1,-2.86))
	_piece("counter",-2.62,-1.87)
	_counter(-2.62,-1.87,2.73,CREAM)
	for i in 4:
		_place("medicine",Vector3(-3.58+i*0.31,0.9,-1.87))
	_place("handbook",Vector3(-1.81,0.9,-1.87))
	_activity("book","Почитать справочник","Read the handbook",Vector3(-1.9,0.62,-1.87),Vector3(1.23,1.24,0.94),Vector2(-1.9,-0.8),0.35)
	_cooler(3.64,-2.04)
	_chair(1.44,-1.5,TEAL)
	_chair(2.52,-1.5,TEAL)
	_plant(-3.72,0.55)


func _fitness() -> void:
	_seal(TEAL)
	_speaker(-3.67,-2.13)
	_cooler(3.67,-2.13)
	_chair(-3.32,0.34,TEAL)
	_plant(3.59,0.54)
	for i in 3:
		var x := 1.55*(i-1)
		var color: Color = [MINT,CORAL,PLUM][i]
		_piece("mat",x,-0.79)
		_place("mat",Vector3(x,0,-0.79),color)
		_activity("stretch","Потянуться на коврике","Stretch on the mat",Vector3(x,0.06,-0.79),Vector3(1.06,0.09,2.33),Vector2(x,-0.79),0.0)


func _reading() -> void:
	_mural(Finish.LIGHTHOUSE)
	_rug(0,0.28,1.63,TEAL)
	_shelves(-2.8,-2.34)
	_shelves(2.8,-2.34)
	_globe(0,-2.03)
	_sofa(-2.85,0.13,TEAL)
	_chair(2.27,0.13,CORAL,"book","Устроиться с книжкой","Sit and read")
	_plant(3.82,1.19)


func _laundry() -> void:
	_seal(TEAL)
	for i in 3:
		var x := 1.36*(i-1)
		_piece("washer",x,-1.95)
		_block(x,-1.95,1.31,1.09)
		_place("washer",Vector3(x,0,-1.95))
		_activity("outfits","Сменить наряд","Change outfit",Vector3(x,0.71,-1.95),Vector3(1.31,1.42,1.14),Vector2(x,-0.94),0.0)
	_speaker(3.66,-2.04)
	_sofa(-2.76,0.36,TEAL)
	_chair(2.87,0.32,CORAL,"book","Почитать, пока идёт стирка","Read while waiting")


func _studio() -> void:
	_panel(INK,PLUM)
	_place("equalizer",Vector3(0,2.1,-2.86))
	_piece("workstation",0,-1.92)
	_counter(0,-1.92,3.54,PLUM)
	_place("mixer",Vector3(-0.162,0.9,-1.92))
	for i in 8:
		var cap := Vector3(i*0.154-0.69,0.954,-1.92)
		_faders.append(_moving("fader",cap,ROSE if i%3==0 else CREAM))
	_place("microphone",Vector3(1.31,0.9,-1.92))
	_activity("radio","Выбрать музыку","Choose music",Vector3(0,0.62,-1.92),Vector3(3.54,1.27,0.96),Vector2(0,-0.98))
	_piece("camera",-3.01,-1.66)
	_block(-3.01,-1.66,1.1,1.1)
	var lens := Vector3(-3.01,1.41,-1.66)
	_place("camera",Vector3(-3.01,0,-1.66))
	_activity("camera","Сделать снимок","Take a picture",lens,Vector3(1,1.82,1.04),Vector2(-3, -0.61),0.38)
	_chair(3.01,-1.14,CORAL)
	_rug(0,0.57,1.37,PLUM)
	_activity("dance","Станцевать в студии","Dance in the studio",Vector3(0,0.05,0.57),Vector3(2.54,0.1,2.46),Vector2(0,0.56),0.0)


func _fish(p: Vector3, tint: Color, size: float) -> void:
	_origins.append(p)
	var fish := _moving("fish",p,tint)
	fish.scale = Vector3.ONE*size
	_school.append(fish)


func _screen() -> void:
	_mural(Finish.REEF)
	_fish(Vector3(0,2.1,-2.71),HONEY,1.34)
	for s in [-1,1]:
		for i in 4:
			_place("curtain",Vector3(s*(1.59+i*0.136),0,-2.74),ROSE if i%2 else CORAL)
	for i in 3:
		_cinema_seat((i-1)*1.31)
	_speaker(3.56,-2.09)
	_piece("counter",-3.27,-1.74)
	_counter(-3.27,-1.74,1.36,ROSE)
	_place("popcorn",Vector3(-3.27,0.9,-1.74))
	_activity("popcorn","Взять попкорн","Have popcorn",Vector3(-3.27,0.83,-1.74),Vector3(1.38,1.69,1),Vector2(-3.25,-0.84),0.43)


func _cinema_seat(x: float) -> void:
	# Низкая мягкая спинка со стороны прохода, посадка лицом к экрану.
	_piece("cinema_seat",x,0.21)
	_block(x,0.21,1.12,0.94)
	_place("cinema_seat",Vector3(x,0,0.21))
	var play := building == "theater"
	_seat(Vector3(x,0.541,0.123),PI,Vector2(x,-0.82),
			"Смотреть спектакль" if play else "Смотреть фильм","Watch the play" if play else "Watch the film","sit",1.14)
	spots.back().model = "cinema_seat"


func _club() -> void:
	_speaker(-2.51,-1.91)
	_speaker(2.51,-1.91)
	_piece()
	_counter(0,-1.92,3.14,PLUM)
	for side in [-1,1]:
		var x: float = side*0.74
		_place("turntable",Vector3(x,0.9,-1.92))
		_records.append(_moving("record",Vector3(x,0.928,-1.92),MINT if side==1 else CORAL))
	_place("disco",Vector3(0,2.04,-2.35))
	_activity("music","Поймать ритм","Feel the beat",Vector3(0,0.56,-1.92),Vector3(3.17,1.12,1),Vector2(0,-0.99),0.0)
	_place("dancefloor",Vector3.ZERO)
	plan.clear_floor.append(Rect2(-2.03,-0.67,4.06,2.32))
	_activity("dance","Потанцевать","Dance",Vector3(0,0.055,0.49),Vector3(4.06,0.078,2.32),Vector2(0,0.4),0.0)
	_chair(-3.42,0.66,PLUM)
	_chair(3.42,0.66,PLUM)


func _games() -> void:
	_seal(PLUM)
	for s in [-1,1]:
		var x: float = s*2.83
		if building == "bowling" and s==1:
			_bowling_lane(x)
			continue
		var color := PLUM if s==-1 else TEAL
		_piece("game",x,-1.88)
		_block(x,-1.88,1.32,1.23)
		_place("game",Vector3(x,0,-1.86),color)
		_fish(Vector3(x+0.08,1.55,-1.63),HONEY,0.63)
		_sticks.append(_moving("stick",Vector3(x-0.34,0.99,-1.47)))
		_activity("work","Поиграть на автомате","Play the arcade machine",Vector3(x,1.09,-1.88),Vector3(1.32,2.18,1.29),Vector2(x,-0.91))
		spots.back().model = "game"
	_chair(0,-1.54,ROSE,"water","Присесть и попить воды","Sit and drink water")
	_sofa(-2.82,0.81,PLUM)
	_speaker(3.67,0.91)


func _bowling_lane(x: float) -> void:
	_piece()
	_place("lane",Vector3(x,0,-1.17))
	plan.clear_floor.append(Rect2(x-0.96,-2.775,1.92,2.77))
	_block(x,-2.16,1.57,1.14)
	for row in 3:
		for i in (3-row):
			var pin := x+0.421*(i-1+row*0.5)
			var z := -2.54+row*0.374
			_place("pin",Vector3(pin,0,z))
	_activity("stretch","Размяться перед броском","Warm up before bowling",Vector3(x,0.34,-1.39),Vector3(1.92,0.68,2.77),Vector2(x,-0.43),-0.18)


func _gallery() -> void:
	_mural(Finish.REEF)
	_fish(Vector3(-0.2,2.04,-2.69),CREAM,1.37)
	_activity("camera","Сфотографировать картину","Photograph the painting",Vector3(0,2.08,-2.81),Vector3(3.14,1.6,0.46),Vector2(0,-1.46))
	for side in [-1,1]:
		var x: float = side*2.88
		_piece("sculpture",x,-1.47)
		_block(x,-1.47,1.14,1.14)
		var center := Vector3(x,1.59,-1.47)
		_place("sculpture",Vector3(x,0,-1.47),PLUM if side<0 else CORAL)
		_activity("binoculars","Рассмотреть скульптуру","Study the sculpture",center,Vector3(1.16,1.39,1.16),Vector2(x,0.03))
	_chair(2.84,1.41,TEAL)
	_chair(-2.84,1.41,TEAL)


func _observatory() -> void:
	_panel(NAVY)
	_place("stars",Vector3(0,2.1,-2.85))
	_globe(2.88,-1.66)
	_chair(2.93,0.64,NAVY)
	_plant(-3.66,0.73)
	_piece("telescope",-2.44,-1.53)
	_block(-2.44,-1.53,1.37,1.16)
	var top := Vector3(-2.44,1.48,-1.53)
	_place("telescope",Vector3(-2.44,0,-1.53))
	_activity("binoculars","Посмотреть вдаль","Look into the distance",top,Vector3(2.04,1.68,1.18),Vector2(-1.32,-1.16),-1.95)


func _aquarium() -> void:
	_block(0,-2.08,4.62,1.27)
	_place("aquarium",Vector3(0,0,-2.08))
	_picture(Vector3(0,1.54,-2.553),Vector2(4.6,2),Finish.REEF)
	_fish(Vector3(1.14,1.84,-2.06),HONEY,1.14)
	_fish(Vector3(-0.21,1.12,-1.85),CREAM,0.79)
	_fish(Vector3(-0.91,1.81,-2.2),CORAL,0.94)
	for i in 5:
		var bubble := Vector3(0.26,1.33+i*0.22,-1.74)
		_bubbles.append(_moving("bubble",bubble))
	_activity("camera","Сфотографировать рыбок","Photograph the fish",Vector3(0,1.31,-2.08),Vector3(4.65,2.62,1.28),Vector2(0,-0.59))
	_plant(-3.73,-1.91)
	_plant(3.73,-1.91)
	_chair(-2.72,0.55,NAVY)
	_chair(2.72,0.55,NAVY)
