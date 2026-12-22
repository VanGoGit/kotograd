extends "res://scripts/harbor/room_decor.gd"
## Общественные интерьеры. Каждый предмет и точку подхода к нему задаём вместе.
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


# Только подвижные детали отделяем от общего меша комнаты.
func _part(pivot: Vector3, draw: Callable) -> MeshInstance3D:
	var room_mesh := m
	m = Shapes.new()
	m.frame.origin = -pivot
	draw.call()
	var piece := m.instance(_root)
	piece.position = pivot
	m = room_mesh
	return piece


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
		bubble.scale = Vector3.ONE*sin(PI*progress)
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
	m.box(Vector3(0,2.1,-3.02),Vector3(3.12,1.58,0.17),rim)
	m.box(Vector3(0,2.1,-2.92),Vector3(2.94,1.4,0.06),tint)


func _mural(style: Finish) -> void:
	_panel(WALNUT,HONEY)
	_picture(Vector3(0,2.1,-2.88),Vector2(2.89,1.35),style)


func _dot(p: Vector3, r: float, color: Color) -> void:
	m.rod(p,p+Vector3.BACK*0.035,r,color,-1,16)


func _counter(x: float, z: float, width: float, color: Color) -> void:
	_block(x,z,width,0.92)
	m.box(Vector3(x,0.4,z),Vector3(width-0.18,0.78,0.74),_finish(color,Finish.PANEL))
	m.box(Vector3(x,0.7,z),Vector3(width-0.1,0.08,0.8),HONEY)
	m.box(Vector3(x,0.84,z),Vector3(width,0.12,0.92),_finish(WALNUT,Finish.GRAIN))


func _cooler(x: float, z: float) -> void:
	_block(x,z,0.65,0.65)
	m.box(Vector3(x,0.55,z),Vector3(0.61,1.04,0.61),CREAM)
	m.box(Vector3(x,0.7,z+0.31),Vector3(0.44,0.46,0.05),NAVY)
	for s in [-1,1]:
		m.disk(x+s*0.11,0.79,z+0.366,0.045,0.12,ROSE if s==1 else PALE)
	m.disk(x,1.07,z,0.16,0.13,TEAL,0.28)
	m.disk(x,1.2,z,0.28,0.44,PALE)
	m.disk(x,1.64,z,0.28,0.05,MINT,0.22)
	_activity("water","Попить воды","Drink water",Vector3(x,0.87,z),Vector3(0.72,1.72,0.72),Vector2(x,z+0.88),0.32)


func _speaker(x: float, z: float) -> void:
	_block(x,z,0.82,0.7)
	m.box(Vector3(x,0.76,z),Vector3(0.78,1.48,0.66),NAVY)
	for y in [0.47,1.13]:
		var radius := 0.3 if y<1.0 else 0.214
		_dot(Vector3(x,y,z+0.33),radius,HONEY)
		_dot(Vector3(x,y,z+0.36),radius*0.8,INK)
		_dot(Vector3(x,y,z+0.39),radius*0.4,PLUM)
	_activity("radio","Включить радио","Tune the radio",Vector3(x,0.76,z),Vector3(0.84,1.5,0.84),Vector2(x,z+0.96))


func _terminal() -> void:
	# Схема двух линий с пересадкой, ряды кресел и багаж перед окном.
	_panel(NAVY,HONEY)
	for side in [-1,1]:
		var color := MINT if side==1 else CORAL
		var last := Vector3.ZERO
		for i in range(-3,4):
			var p := Vector3(i*0.4,2.1+clampi(i,-1,1)*side*0.36,-2.83)
			if i != -3:
				m.rod(last,p,0.045,color)
			_dot(p+Vector3.BACK*0.04,0.079,CREAM)
			last = p
	_activity("city","Сводка по городу","City overview",Vector3(0,2.1,-2.96),Vector3(3.1,1.6,0.3),Vector2(0,-1.7))
	_chair(-1.44,-1.24,TEAL,"book","Почитать в ожидании","Read while waiting")
	_chair(-2.51,-1.24,TEAL)
	_chair(-3.58,-1.24,TEAL)
	_cooler(3.62,-2.13)
	for j in 2:
		var x := 1.53+j*0.92
		var y := 0.75+j*0.21
		_block(x,-1.4,0.75,0.51)
		m.box(Vector3(x,y/2,-1.4),Vector3(0.73,y,0.5),CORAL if j else HONEY)
		for s in [-1,1]:
			m.box(Vector3(x+s*0.2,y/2,-1.4),Vector3(0.054,y+0.02,0.54),WALNUT)
			m.disk(x+s*0.15,y,-1.4,0.026,0.32,INK)
		m.box(Vector3(x,y+0.32,-1.4),Vector3(0.37,0.054,0.08),NAVY)
	_plant(3.74,0.64)


func _office() -> void:
	_panel(TEAL)
	for i in 9:
		var h := 0.23+0.07*i+0.094*((i*5)%4)
		m.box(Vector3(0.296*(i-4),1.57+h/2,-2.85),Vector3(0.179,h,0.05),HONEY if i%2 else MINT)
	_activity("city","Посмотреть отчёт","View city report",Vector3(0,2.1,-2.93),Vector3(3.05,1.6,0.26),Vector2(0,-1.85))
	_counter(-2.61,-1.42,2.92,TEAL)
	m.box(Vector3(-2.61,1.17,-1.61),Vector3(0.18,0.54,0.15),NAVY)
	m.box(Vector3(-2.61,1.52,-1.61),Vector3(1.34,0.85,0.13),INK)
	m.box(Vector3(-2.61,1.52,-1.54),Vector3(1.21,0.72,0.036),PALE)
	for i in 4:
		m.box(Vector3(-2.9+0.11*(i%3),1.72-i*0.137,-1.5),Vector3(0.45+0.22*(i%3),0.046,0.026),CREAM)
	_cursor = _part(Vector3(-3.08,1.25,-1.5),func():
		m.box(Vector3(-3.08,1.25,-1.5),Vector3(0.052,0.036,0.026),NAVY))
	m.box(Vector3(-2.61,0.926,-1.14),Vector3(0.81,0.044,0.25),NAVY)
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
		m.disk(x,1.76,-2.8,0.058,0.59,WOOD)
		m.box(Vector3(x,2.37,-2.8),Vector3(0.382,0.195,0.18),PALE if i%2 else HONEY)
		m.box(Vector3(x,1.01,-1.97),Vector3(0.426,0.22,0.468),CORAL if i%2 else CREAM)
	_activity("hammer","Постучать молотком","Use the hammer",Vector3(0,1.29,-2.15),Vector3(3.6,2.56,1.38),Vector2(0,-1.0))
	for row in 2:
		for i in (2-row):
			var center := Vector3(-3.4+i*0.87+row*0.26,0.412+row*0.78,-1.98)
			m.box(center,Vector3(0.81,0.778,0.78),WOOD)
			m.box(center,Vector3(0.098,0.79,0.8),HONEY)
			m.box(center+Vector3(-0.2,0.13,0.393),Vector3(0.219,0.16,0.018),CREAM)
	_block(-2.96,-1.98,1.68,0.81)
	if building == "farm":
		for i in 3:
			var p := Vector3(-3.37+i*0.25,1.72,-1.93)
			m.ball(p,Vector3.ONE*0.148,LEAF if i==1 else ROSE)
			m.rod(p,p+Vector3(0.05,0.22,0),0.021,WALNUT)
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
	_dot(Vector3(0,2.11,-2.87),0.67,HONEY)
	_dot(Vector3(0,2.11,-2.83),0.61,PALE)
	for side in [-1,1]:
		for i in 4:
			_dot(Vector3(side*1.14,1.61+i*0.33,-2.87),0.105,CREAM)
	_counter(0,-2.23,3.12,PLUM)
	for i in 4:
		var x := -1.2+i*0.26
		var h := 0.234+0.09*(i%2)
		m.disk(x,0.9,-2.23,0.099,h,MINT if i%2 else CORAL)
		m.disk(x,0.9+h,-2.23,0.056,0.086,HONEY)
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
	m.box(Vector3(0,2.1,-2.86),Vector3(1.09,0.35,0.09),CREAM)
	m.box(Vector3(0,2.1,-2.86),Vector3(0.35,1.09,0.1),CREAM)
	_counter(-2.62,-1.87,2.73,CREAM)
	for i in 4:
		var x := -3.58+i*0.31
		m.disk(x,0.9,-1.87,0.114,0.34,PALE,0.072)
		m.disk(x,1.22,-1.87,0.088,0.08,TEAL)
	m.box(Vector3(-1.81,0.99,-1.87),Vector3(0.58,0.18,0.48),TEAL)
	m.box(Vector3(-1.81,1,-1.85),Vector3(0.595,0.103,0.47),CREAM)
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
		m.box(Vector3(x,0.03,-0.79),Vector3(1.04,0.026,2.27),color)
		m.rod(Vector3(x-0.52,0.126,-1.95),Vector3(x+0.52,0.126,-1.95),0.106,color)
		for side in [-1,1]:
			m.box(Vector3(x+side*0.396,0.045,-0.79),Vector3(0.029,0.005,2.24),CREAM)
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
		_block(x,-1.95,1.31,1.09)
		m.box(Vector3(x,0.7,-1.95),Vector3(1.29,1.33,1.06),CREAM)
		_dot(Vector3(x,0.613,-1.41),0.489,NAVY)
		_dot(Vector3(x,0.613,-1.378),0.38,PALE)
		_dot(Vector3(x+0.26,1.211,-1.41),0.075,ROSE)
		m.box(Vector3(x-0.24,1.21,-1.41),Vector3(0.42,0.118,0.048),MINT)
	_activity("outfits","Сменить наряд","Change outfit",Vector3(0,0.71,-1.95),Vector3(4,1.42,1.14),Vector2(0,-0.94),0.0)
	_speaker(3.66,-2.04)
	_sofa(-2.76,0.36,TEAL)
	_chair(2.87,0.32,CORAL,"book","Почитать, пока идёт стирка","Read while waiting")


func _studio() -> void:
	_panel(INK,PLUM)
	for i in 17:
		var h := 0.21+0.094*((i*7)%10)
		m.box(Vector3((i-8)*0.156,2.1,-2.86),Vector3(0.084,h,0.044),MINT if i<9 else CORAL)
	_counter(0,-1.92,3.54,PLUM)
	# Пульт с ползунками и микрофон на стойке.
	for i in 8:
		var x := i*0.154-0.69
		m.box(Vector3(x,0.915,-1.89),Vector3(0.033,0.03,0.61),PALE)
		var cap := Vector3(x,0.954,-1.92)
		_faders.append(_part(cap,func():
			m.box(cap,Vector3(0.104,0.07,0.09),ROSE if i%3==0 else CREAM)))
	m.disk(1.31,0.9,-1.92,0.171,0.054,INK)
	m.disk(1.31,0.94,-1.92,0.034,0.43,HONEY)
	m.ball(Vector3(1.31,1.49,-1.92),Vector3(0.15,0.23,0.15),NAVY)
	_activity("radio","Выбрать музыку","Choose music",Vector3(0,0.62,-1.92),Vector3(3.54,1.27,0.96),Vector2(0,-0.98))
	_block(-3.01,-1.66,1.1,1.1)
	var lens := Vector3(-3.01,1.41,-1.66)
	_tripod(lens)
	m.box(lens,Vector3(0.81,0.54,0.49),NAVY)
	_dot(lens+Vector3.BACK*0.24,0.222,INK)
	_dot(lens+Vector3.BACK*0.27,0.14,PALE)
	_activity("camera","Сделать снимок","Take a picture",lens,Vector3(1,1.82,1.04),Vector2(-3, -0.61),0.38)
	_chair(3.01,-1.14,CORAL)
	_rug(0,0.57,1.37,PLUM)
	_activity("dance","Станцевать в студии","Dance in the studio",Vector3(0,0.05,0.57),Vector3(2.54,0.1,2.46),Vector2(0,0.56),0.0)


func _fish(p: Vector3, tint: Color, size: float) -> void:
	_origins.append(p)
	_school.append(_part(p,_draw_fish.bind(p,tint,size)))


func _draw_fish(p: Vector3, tint: Color, size: float) -> void:
	m.ball(p,Vector3(0.46,0.266,0.179)*size,tint)
	m.rod(p+Vector3.LEFT*0.29*size,p+Vector3.LEFT*0.75*size,0.053*size,tint,0.248*size,4)
	_dot(p+Vector3(0.23,0.049,0.146)*size,0.059*size,INK)


func _screen() -> void:
	_mural(Finish.REEF)
	_fish(Vector3(0,2.1,-2.71),HONEY,1.34)
	for s in [-1,1]:
		for i in 4:
			m.disk(s*(1.59+i*0.136),1.19,-2.74,0.104,1.83,ROSE if i%2 else CORAL)
	for i in 3:
		_cinema_seat((i-1)*1.31)
	_speaker(3.56,-2.09)
	_counter(-3.27,-1.74,1.36,ROSE)
	# Ведёрко попкорна в красно-белую полоску.
	m.disk(-3.27,0.9,-1.74,0.231,0.51,ROSE,0.32)
	for i in 12:
		var d := Vector3(sin(i*PI/6),0,cos(i*PI/6))
		m.rod(Vector3(-3.27,0.9,-1.74)+d*0.228,Vector3(-3.27,1.41,-1.74)+d*0.317,0.039,CREAM)
		m.ball(Vector3(-3.27,1.41,-1.74)+d*0.212,Vector3.ONE*0.103,CREAM,6,4)
	m.ball(Vector3(-3.27,1.43,-1.74),Vector3.ONE*0.198,HONEY)
	_activity("popcorn","Взять попкорн","Have popcorn",Vector3(-3.27,0.83,-1.74),Vector3(1.38,1.69,1),Vector2(-3.25,-0.84),0.43)


func _cinema_seat(x: float) -> void:
	# Низкая мягкая спинка со стороны прохода, посадка лицом к экрану.
	_block(x,0.21,1.12,0.94)
	m.disk(x,0.02,0.21,0.32,0.35,NAVY,0.23)
	m.box(Vector3(x,0.437,0.137),Vector3(0.87,0.207,0.788),CORAL)
	m.box(Vector3(x,0.74,0.525),Vector3(0.908,0.758,0.202),_finish(ROSE,Finish.QUILT),Basis(Vector3.RIGHT,0.11))
	_dot(Vector3(x,0.868,0.64),0.087,HONEY)
	for side in [-1,1]:
		m.box(Vector3(x+side*0.469,0.493,0.203),Vector3(0.151,0.339,0.79),ROSE)
		m.box(Vector3(x+side*0.469,0.676,0.203),Vector3(0.175,0.072,0.81),WALNUT)
	var play := building == "theater"
	_seat(Vector3(x,0.541,0.123),PI,Vector2(x,-0.82),
			"Смотреть спектакль" if play else "Смотреть фильм","Watch the play" if play else "Watch the film","sit",1.14)


func _club() -> void:
	_speaker(-2.51,-1.91)
	_speaker(2.51,-1.91)
	_counter(0,-1.92,3.14,PLUM)
	for side in [-1,1]:
		var x: float = side*0.74
		_records.append(_part(Vector3(x,0.9,-1.92),func():
			m.disk(x,0.9,-1.92,0.398,0.045,INK,-1,22)
			m.disk(x,0.946,-1.92,0.144,0.012,MINT if side==1 else CORAL)
			m.disk(x+0.078,0.959,-1.92,0.042,0.01,CREAM)
			m.box(Vector3(x-0.254,0.948,-1.92),Vector3(0.156,0.009,0.059),PLUM)))
		m.rod(Vector3(x+0.39,0.965,-2.29),Vector3(x+0.23,0.97,-1.88),0.024,HONEY)
	m.disk(0,2.36,-2.35,0.029,0.94,HONEY)
	m.ball(Vector3(0,2.04,-2.35),Vector3.ONE*0.49,PALE,12,8)
	_activity("music","Поймать ритм","Feel the beat",Vector3(0,0.56,-1.92),Vector3(3.17,1.12,1),Vector2(0,-0.99),0.0)
	for i in 7:
		for j in 4:
			var tint: Color = [MINT,PLUM,CORAL,HONEY,NAVY][(i+j*2)%5]
			m.box(Vector3((i-3)*0.58,0.03,-0.38+j*0.58),Vector3(0.57,0.025,0.57),tint)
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
		_block(x,-1.88,1.32,1.23)
		m.box(Vector3(x,0.44,-1.86),Vector3(1.24,0.82,1.04),color)
		m.box(Vector3(x,0.91,-1.76),Vector3(1.29,0.16,1.07),HONEY)
		m.box(Vector3(x,1.54,-2.09),Vector3(1.27,1.16,0.63),color)
		m.box(Vector3(x,1.54,-1.76),Vector3(1.06,0.92,0.06),INK)
		_fish(Vector3(x+0.08,1.55,-1.63),HONEY,0.63)
		_sticks.append(_part(Vector3(x-0.34,0.99,-1.47),func():
			m.disk(x-0.34,0.99,-1.47,0.039,0.23,NAVY)
			m.ball(Vector3(x-0.34,1.2,-1.47),Vector3.ONE*0.117,ROSE)))
		m.disk(x+0.314,0.99,-1.47,0.104,0.069,TEAL)
		_activity("work","Поиграть на автомате","Play the arcade machine",Vector3(x,1.09,-1.88),Vector3(1.32,2.18,1.29),Vector2(x,-0.91))
	_chair(0,-1.54,ROSE,"water","Присесть и попить воды","Sit and drink water")
	_sofa(-2.82,0.81,PLUM)
	_speaker(3.67,0.91)


func _bowling_lane(x: float) -> void:
	m.box(Vector3(x,0.031,-1.17),Vector3(1.89,0.022,3.18),HONEY)
	for s in [-1,1]:
		m.box(Vector3(x+s*0.891,0.037,-1.17),Vector3(0.087,0.026,3.18),WALNUT)
	_block(x,-2.16,1.57,1.14)
	for row in 3:
		for i in (3-row):
			var pin := x+0.421*(i-1+row*0.5)
			var z := -2.54+row*0.374
			m.disk(pin,0.045,z,0.139,0.4,CREAM,0.067)
			m.disk(pin,0.445,z,0.072,0.059,ROSE)
			m.ball(Vector3(pin,0.561,z),Vector3(0.099,0.132,0.099),CREAM)
	_activity("stretch","Размяться перед броском","Warm up before bowling",Vector3(x,0.34,-1.39),Vector3(1.92,0.68,2.77),Vector2(x,-0.43),-0.18)


func _gallery() -> void:
	_mural(Finish.REEF)
	_fish(Vector3(-0.2,2.04,-2.69),CREAM,1.37)
	_activity("camera","Сфотографировать картину","Photograph the painting",Vector3(0,2.08,-2.81),Vector3(3.14,1.6,0.46),Vector2(0,-1.46))
	for side in [-1,1]:
		var x: float = side*2.88
		_block(x,-1.47,1.14,1.14)
		m.box(Vector3(x,0.51,-1.47),Vector3(0.87,0.97,0.87),CREAM)
		m.box(Vector3(x,1.03,-1.47),Vector3(1.12,0.104,1.12),WALNUT)
		var center := Vector3(x,1.59,-1.47)
		m.ball(center,Vector3.ONE*0.521,PLUM if side<0 else CORAL)
		for i in 6:
			m.box(center,Vector3(1.122,0.127,0.128),HONEY,Basis(Vector3(0.32,0.73,0.61).normalized(),i*0.51))
		_activity("binoculars","Рассмотреть скульптуру","Study the sculpture",center,Vector3(1.16,1.39,1.16),Vector2(x,0.03))
	_chair(2.84,1.41,TEAL)
	_chair(-2.84,1.41,TEAL)


func _tripod(top: Vector3) -> void:
	for i in 3:
		var base := Vector3(top.x+0.49*sin(i*TAU/3),0.038,top.z+0.49*cos(i*TAU/3))
		m.rod(base,top,0.037,NAVY,0.058)


func _observatory() -> void:
	_panel(NAVY)
	var previous := Vector3.ZERO
	for i in 8:
		var p := Vector3(i*0.32-1.11,2.1+0.39*sin(i*1.84),-2.85)
		if i>0:
			m.rod(previous,p,0.019,PALE)
		_dot(p,0.047+0.018*(i%3),HONEY)
		previous = p
	_globe(2.88,-1.66)
	_chair(2.93,0.64,NAVY)
	_plant(-3.66,0.73)
	_block(-2.44,-1.53,1.37,1.16)
	var top := Vector3(-2.44,1.48,-1.53)
	var axis := Vector3(-0.79,0.52,-0.33).normalized()
	_tripod(top)
	m.rod(top-0.66*axis,top+0.94*axis,0.13,CREAM,0.24)
	m.rod(top+0.84*axis,top+1.05*axis,0.29,NAVY)
	m.rod(top-0.8*axis,top-0.58*axis,0.15,HONEY)
	_activity("binoculars","Посмотреть вдаль","Look into the distance",top,Vector3(2.04,1.68,1.18),Vector2(-1.32,-1.16),-1.95)


func _aquarium() -> void:
	_block(0,-2.08,4.62,1.27)
	m.box(Vector3(0,0.32,-2.08),Vector3(4.62,0.59,1.27),NAVY)
	m.box(Vector3(0,1.54,-2.63),Vector3(4.62,2,0.134),TEAL)
	_picture(Vector3(0,1.54,-2.553),Vector2(4.6,2),Finish.REEF)
	m.box(Vector3(0,2.56,-2.08),Vector3(4.62,0.134,1.27),NAVY)
	for s in [-1,1]:
		m.box(Vector3(s*2.24,1.58,-2.08),Vector3(0.138,2,1.27),NAVY)
		for i in 4:
			var base := Vector3(s*(1.07+i*0.28),0.6,-1.71-i*0.126)
			m.rod(base,base+Vector3(0.09,0.35+i*0.192,0),0.128,MINT,0.028)
	_fish(Vector3(1.14,1.84,-2.06),HONEY,1.14)
	_fish(Vector3(-0.21,1.12,-1.85),CREAM,0.79)
	_fish(Vector3(-0.91,1.81,-2.2),CORAL,0.94)
	for i in 5:
		var bubble := Vector3(0.26,1.33+i*0.22,-1.74)
		_bubbles.append(_part(bubble,func(): m.ball(bubble,Vector3.ONE*(0.046+0.009*i),PALE,8,4)))
	_activity("camera","Сфотографировать рыбок","Photograph the fish",Vector3(0,1.31,-2.08),Vector3(4.65,2.62,1.28),Vector2(0,-0.59))
	_plant(-3.73,-1.91)
	_plant(3.73,-1.91)
	_chair(-2.72,0.55,NAVY)
	_chair(2.72,0.55,NAVY)
