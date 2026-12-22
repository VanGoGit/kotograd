extends RefCounted
## Стены и вся мебель комнаты объединяются в один меш с цветом вершин.
const Shapes = preload("res://scripts/island/shapes.gd")
const CREAM := Color("fff3d4")
const WOOD := Color("b76239")
const WALNUT := Color("753e32")
const HONEY := Color("ffbe42")
const ROSE := Color("ee5c55")
const TEAL := Color("12847d")
const NAVY := Color("273858")
const PALE := Color("9edae7")
const LEAF := Color("4ca75d")
const INK := Color("392638")
const ACCENTS := {"hall":TEAL,"house":Color("d86544"),"cafe":Color("d03d49"),"shop":Color("7166bf")}

# В едином непрозрачном меше альфа хранит номер отделки для room_finish.gdshader.
enum Finish { PAPER = 1, GRAIN, QUILT, TILE, PANEL, LIGHTHOUSE, MENU, REEF, CAPTAIN, BOAT, PLANK, MAT, SEA }

var m := Shapes.new()
var obstacles: Array[Rect2] = []


func _finish(tint: Color, style: Finish) -> Color:
	return Color(tint,style/255.0)


func _picture(center: Vector3, size: Vector2, style: Finish) -> void:
	var right := Vector3.RIGHT*size.x*0.5
	var down := Vector3.DOWN*size.y*0.5
	var first := m.vertices.size()
	m.face(center-right-down,center+right-down,center+right+down,center-right+down,Color.WHITE,Vector3.BACK)
	# R и G задают углы иллюстрации. Дополнительная UV-развёртка остальной комнаты не нужна.
	for i in range(first,m.vertices.size()):
		var v := m.vertices[i]-center
		m.colors[i] = _finish(Color(float(v.x>0),float(v.y<0),0),style)


func _diptych() -> void:
	for side in [-1,1]:
		var pos := Vector3(side*1.231,2.184,-3.058)
		m.box(pos,Vector3(0.82,0.93,0.117),WALNUT)
		m.box(pos+Vector3.BACK*0.065,Vector3(0.748,0.858,0.039),HONEY)
		_picture(pos+Vector3.BACK*0.09,Vector2(0.706,0.816),Finish.CAPTAIN if side<0 else Finish.BOAT)


func _accent(kind: String) -> Color:
	return ACCENTS[kind]


func _venue(_kind: String) -> void:
	pass


func build(parent: Node3D, kind: String, furniture: Array[int]) -> void:
	var accent := _accent(kind)
	_shell(kind,accent)
	match kind:
		"hall": _hall(furniture)
		"shop": _shop()
		"cafe": _cafe()
		"house": _house()
		_: _venue(kind)
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://scripts/island/room_finish.gdshader")
	finish.set_shader_parameter("prints",preload("res://assets/room_prints.svg"))
	finish.set_shader_parameter("accent",accent)
	m.instance(parent,finish)
	var stage := Shapes.new()
	stage.box(Vector3(0,-0.65,0),Vector3(500,0.2,500),Color("26465e"))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stage.instance(parent,mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fill := OmniLight3D.new()
	fill.position = Vector3(0,3.8,0.65)
	fill.light_color = Color("ffe6be")
	fill.light_energy = 0.24
	fill.omni_attenuation = 0.8
	fill.omni_range = 9
	parent.add_child(fill)


func _block(x: float,z: float,w: float,d: float) -> void:
	obstacles.append(Rect2(x-w/2,z-d/2,w,d))


func _shell(kind: String, accent: Color) -> void:
	m.box(Vector3(0,-0.246,0),Vector3(9.42,0.49,6.7),WALNUT)
	m.box(Vector3(0,-0.106,0),Vector3(9.45,0.075,6.74),HONEY)
	if kind=="cafe":
		for x in 15:
			for z in 11:
				var tint := CREAM if (x+z)%2 else Color("8ed4c1")
				m.box(Vector3((x-7)*0.6,0.01,(z-5)*0.6),Vector3(0.593,0.02,0.593),_finish(tint,Finish.TILE))
	else:
		for i in 15:
			var z := (i-7)*0.44
			var x := -4.5
			while x<4.49:
				var width := minf(4.5-x,(1.33+i%4*0.49) if x==-4.5 else 3.1)
				var tint := Color("d98b52").lightened(0.045*((i+roundi(x)+7)%4))
				m.box(Vector3(x+width/2,0.01,z),Vector3(width-0.014,0.02,0.431),_finish(tint,Finish.PLANK))
				x += width
	m.box(Vector3(0,1.66,-3.22),Vector3(9.35,3.32,0.19),_finish(CREAM,Finish.PAPER))
	m.box(Vector3(0,0.562,-3.093),Vector3(9.13,1.12,0.093),_finish(accent,Finish.PANEL))
	for y in [0.09,1.08,3.27]:
		m.box(Vector3(0,y,-3.125),Vector3(9.41,0.124,0.364),WOOD if y!=1.08 else HONEY)
	for side in [-1,1]:
		var x: float = side*4.55
		m.box(Vector3(x,0.389,0),Vector3(0.2,0.778,6.62),_finish(accent,Finish.PANEL))
		m.box(Vector3(x,0.805,0),Vector3(0.234,0.093,6.63),WOOD)
		for z in [-3.08,0.0,3.17]:
			var h := 3.38 if z<0 else 0.912
			m.box(Vector3(x,h/2,z),Vector3(0.291,h,0.31),WALNUT)
			m.box(Vector3(x,h,z),Vector3(0.33,0.093,0.354),HONEY)
		_window(side*2.83,accent)
	m.box(Vector3(0,0.027,2.733),Vector3(1.7,0.028,0.805),_finish(accent,Finish.MAT))
	for i in [-1,1]:
		m.box(Vector3(i*0.711,0.043,2.733),Vector3(0.063,0.014,0.805),HONEY)


func _window(x: float, accent: Color) -> void:
	m.box(Vector3(x,2.035,-3.02),Vector3(1.872,1.82,0.14),WALNUT)
	m.box(Vector3(x,2.054,-2.939),Vector3(1.675,1.622,0.049),PALE)
	m.box(Vector3(x,1.543,-2.897),Vector3(1.675,0.599,0.04),_finish(Color("45b5bf"),Finish.SEA))
	m.rod(Vector3(x+0.433,2.42,-2.905),Vector3(x+0.433,2.42,-2.879),0.212,HONEY)
	for i in 3:
		m.ball(Vector3(x-0.548+i*0.172,2.48,-2.894),Vector3(0.185,0.127+0.05*(i%2),0.051),Color.WHITE,8,4)
	m.box(Vector3(x,2.05,-2.836),Vector3(0.073,1.674,0.066),CREAM)
	m.box(Vector3(x,2.05,-2.836),Vector3(1.712,0.072,0.066),CREAM)
	m.box(Vector3(x,1.175,-2.939),Vector3(2.146,0.131,0.465),CREAM)
	m.box(Vector3(x,2.985,-2.88),Vector3(2.196,0.091,0.11),WALNUT)
	for side in [-1,1]:
		var edge: float = x+side*0.858
		m.disk(edge,1.296,-2.811,0.205,0.489,accent,0.1)
		m.disk(edge,1.785,-2.811,0.119,1.152,accent,0.252)
		m.disk(edge,1.746,-2.811,0.134,0.101,HONEY)


func _seal(tint: Color) -> void:
	m.rod(Vector3(0,2.139,-3.124),Vector3(0,2.139,-2.962),0.852,HONEY,-1,20)
	m.rod(Vector3(0,2.139,-2.962),Vector3(0,2.139,-2.925),0.749,tint,-1,20)
	m.ball(Vector3(0,1.959,-2.916),Vector3(0.346,0.28,0.064),HONEY)
	for i in 4:
		var a := (i-1.5)*0.731
		m.ball(Vector3(0.478*sin(a),2.013+0.518*cos(a),-2.914),Vector3(0.111,0.149,0.071),HONEY)


func _rug(x: float, z: float, size: float, tint: Color) -> void:
	m.disk(x,0.02,z,size,0.007,tint,-1,32)
	m.disk(x,0.027,z,size*0.924,0.004,HONEY,-1,32)
	m.disk(x,0.031,z,size*0.886,0.004,_finish(tint,Finish.QUILT),-1,32)
	m.disk(x,0.035,z,size*0.624,0.004,tint.darkened(0.055),-1,32)
	m.disk(x,0.039,z+size*0.116,size*0.249,0.003,CREAM)
	for i in 4:
		var a := (i-1.5)*0.756
		m.disk(x+size*sin(a)*0.451,0.039,z+size*(0.066-cos(a)*0.451),size*0.108,0.003,CREAM)


func _plant(x: float, z: float) -> void:
	_block(x,z,0.75,0.75)
	m.disk(x,0.028,z,0.244,0.475,Color("d77045"),0.366)
	m.disk(x,0.448,z,0.391,0.083,CREAM)
	m.disk(x,0.531,z,0.34,0.019,WALNUT)
	for i in 11:
		var start := Vector3(x,0.541,z)
		var a := i*2.4
		var d := Vector3(cos(a),0,sin(a))
		var mid := start+d*0.225+Vector3.UP*(0.389+i%4*0.198)
		m.rod(start,mid,0.02,TEAL)
		var tint := LEAF if i%2 else Color("15805e")
		var point := mid+d*0.202+Vector3.UP*(0.28-i%3*0.13)
		m.rod(mid,point,0.03,tint,0.143,6)
		m.rod(point,point+(point-mid),0.143,tint,0,6)


func _sofa(x: float, z: float, tint: Color) -> void:
	_block(x,z,2.29,1.018)
	m.box(Vector3(x,0.182,z),Vector3(2.079,0.311,0.898),WALNUT)
	m.box(Vector3(x,0.677,z-0.314),Vector3(2.163,0.694,0.326),_finish(tint,Finish.QUILT),Basis(Vector3.RIGHT,-0.109))
	for s in [-1,1]:
		m.box(Vector3(x+s*0.988,0.48,z),Vector3(0.308,0.541,0.982),tint)
		m.box(Vector3(x+s*0.414,0.427,z+0.129),Vector3(0.813,0.196,0.741),tint.lightened(0.16))
		var rot := Basis(Vector3.RIGHT,-0.227)*Basis(Vector3.BACK,s*0.247)
		m.box(Vector3(x+s*0.589,0.753,z+0.001),Vector3(0.421,0.44,0.228),HONEY if s==1 else CREAM,rot)


func _shelves(x: float,z: float) -> void:
	_block(x,z,1.926,0.547)
	m.box(Vector3(x,1.014,z-0.217),Vector3(1.93,2.016,0.094),WALNUT)
	for side in [-1,1]:
		m.box(Vector3(x+side*0.89,1.021,z),Vector3(0.132,2.022,0.59),WOOD)
	for shelf in 4:
		var y := 0.166+0.613*shelf
		m.box(Vector3(x,y,z),Vector3(1.952,0.108,0.607),_finish(WOOD,Finish.GRAIN))
		if shelf==3:
			break
		for j in 10:
			var h := 0.344+0.037*((j*3+shelf)%5)
			var book := Vector3(x-0.727+j*0.162,y+0.056+h/2,z+0.058)
			var tint: Color = [ROSE,TEAL,NAVY,HONEY,CREAM][(j+2*shelf)%5]
			m.box(book,Vector3(0.14,h,0.308),tint)
			m.box(book+Vector3(0,h*0.225,0.157),Vector3(0.117,0.033,0.014),CREAM)


func _globe(x: float,z: float) -> void:
	_block(x,z,0.888,0.888)
	m.disk(x,0.02,z,0.369,0.086,WALNUT,0.306)
	m.disk(x,0.1,z,0.109,0.593,WOOD,0.061)
	var center := Vector3(x,1.118,z)
	var axis := Vector3(0.332,0.943,0)
	m.rod(center-axis*0.581,center+axis*0.581,0.039,HONEY)
	m.ball(center,Vector3.ONE*0.426,Color("409ecd"),14,9)
	for i in 5:
		var a := 2.4*i
		var spot := Vector3(cos(a),0.492*(i%3-1),sin(a)).normalized()
		m.ball(center+spot*0.31,Vector3(0.176,0.216,0.17),LEAF,8,4)
	for i in 16:
		var a := i*PI/16
		var p := center+axis.rotated(Vector3.BACK,a)*0.521
		var q := center+axis.rotated(Vector3.BACK,a+PI/16)*0.521
		m.rod(p,q,0.022,HONEY)


func _mug(x: float, y: float, z: float, tint: Color) -> void:
	m.disk(x,y,z,0.179,0.024,CREAM)
	m.disk(x,y+0.024,z,0.068,0.142,tint,0.118)
	m.disk(x,y+0.166,z,0.099,0.006,WALNUT)
	m.ball(Vector3(x+0.11,y+0.104,z),Vector3(0.048,0.05,0.02),tint,6,4)


func _hall(furniture: Array[int]) -> void:
	_seal(NAVY)
	_diptych()
	_block(0,-1.64,2.934,2.371)
	m.box(Vector3(0,0.421,-1),Vector3(2.718,0.807,0.904),WALNUT)
	m.box(Vector3(0,0.404,-0.537),Vector3(2.51,0.562,0.058),_finish(WOOD,Finish.GRAIN))
	m.box(Vector3(0,0.813,-1),Vector3(2.92,0.107,1.036),HONEY)
	m.box(Vector3(0,0.886,-1),Vector3(2.99,0.071,1.088),_finish(WALNUT,Finish.GRAIN))
	m.box(Vector3(0,0.933,-1),Vector3(1.17,0.015,0.595),TEAL)
	m.box(Vector3(0,0.949,-1),Vector3(0.504,0.014,0.369),CREAM,Basis(Vector3.UP,0.249))
	for i in 3:
		m.box(Vector3(-0.997,0.979+i*0.098,-1),Vector3(0.431,0.092,0.325),[ROSE,NAVY,TEAL][i],Basis(Vector3.UP,i*0.188))
	_mug(0.89,0.921,-1.025,CREAM)
	m.box(Vector3(0,0.73,-2.181),Vector3(0.94,1.444,0.207),WALNUT)
	m.box(Vector3(0,0.996,-2.061),Vector3(0.829,0.868,0.134),_finish(TEAL,Finish.QUILT))
	m.box(Vector3(0,0.547,-1.856),Vector3(0.859,0.187,0.713),TEAL)
	if 0 in furniture:
		_rug(0,0.827,1.484,TEAL)
	if 1 in furniture:
		_sofa(-2.997,1.187,Color("ce444f"))
	if 2 in furniture:
		_shelves(3.282,-2.537)
	if 3 in furniture:
		_plant(-3.221,-1.692)
	if 4 in furniture:
		_globe(3.177,0.486)


func _shop() -> void:
	_seal(ACCENTS.shop)
	_rug(0,0.732,1.416,ACCENTS.shop)
	_plant(3.783,-2.116)
	_block(-2.872,-1.426,2.391,1.084)
	m.box(Vector3(-2.872,0.464,-1.426),Vector3(2.193,0.883,0.936),_finish(ACCENTS.shop,Finish.PANEL))
	m.box(Vector3(-2.872,0.948,-1.426),Vector3(2.362,0.129,1.063),CREAM)
	_register(-3.23,-1.422,1.013)
	_bag(-2.282,-1.416,1.013,ROSE)
	# Вешалки с разноцветными костюмами.
	_block(1.716,-1.717,2.563,0.733)
	for s in [-1,1]:
		var x: float = 1.718+s*1.214
		m.disk(x,0.023,-1.72,0.221,0.067,NAVY)
		m.disk(x,0.089,-1.72,0.034,1.764,HONEY)
	m.rod(Vector3(0.418,1.803,-1.72),Vector3(3.02,1.803,-1.72),0.053,HONEY)
	for i in 4:
		var x := 0.794+i*0.616
		var tint: Color = [NAVY,ROSE,TEAL,HONEY][i]
		m.disk(x,1.566,-1.721,0.022,0.254,WOOD)
		var fabric := _finish(tint,Finish.QUILT) if i%2 else tint
		m.box(Vector3(x,1.232,-1.712),Vector3(0.418,0.708,0.183),fabric)
		m.box(Vector3(x,1.493,-1.601),Vector3(0.173,0.168,0.021),CREAM,Basis(Vector3.BACK,PI/4))
		for s in [-1,1]:
			m.box(Vector3(x+0.244*s,1.412,-1.711),Vector3(0.185,0.288,0.161),tint,Basis(Vector3.BACK,s*0.442))
		m.box(Vector3(x,1.01,-1.603),Vector3(0.407,0.044,0.027),CREAM)
	_block(3.1,0.667,1.193,1.193)
	m.disk(3.1,0.026,0.667,0.593,0.428,ACCENTS.shop)
	m.disk(3.1,0.454,0.667,0.63,0.052,HONEY)
	_bag(2.83,0.698,0.506,TEAL)
	_bag(3.342,0.557,0.506,ROSE)
	_plant(-3.576,1.238)


func _register(x: float, z: float, y: float) -> void:
	m.box(Vector3(x,y+0.068,z),Vector3(0.601,0.137,0.456),NAVY)
	m.box(Vector3(x,y+0.316,z),Vector3(0.466,0.337,0.122),INK,Basis(Vector3.RIGHT,-0.15))
	m.box(Vector3(x,y+0.32,z+0.061),Vector3(0.407,0.289,0.037),PALE,Basis(Vector3.RIGHT,-0.15))


func _bag(x: float, z: float, y: float, tint: Color) -> void:
	m.box(Vector3(x,y+0.209,z),Vector3(0.419,0.418,0.266),tint)
	for s in [-1,1]:
		m.rod(Vector3(x+s*0.099,y+0.417,z),Vector3(x,y+0.622,z),0.02,HONEY)
	m.ball(Vector3(x,y+0.237,z+0.124),Vector3(0.104,0.081,0.046),CREAM,8,4)


func _cafe() -> void:
	# Грифельное меню и полосатый козырёк над барной стойкой.
	m.box(Vector3(0,2.039,-3.009),Vector3(2.618,1.318,0.156),WOOD)
	m.box(Vector3(0,2.039,-2.914),Vector3(2.472,1.177,0.051),Color("205452"))
	_picture(Vector3(0,2.039,-2.881),Vector2(2.472,1.177),Finish.MENU)
	for i in 11:
		var tint := ROSE if i%2==0 else CREAM
		var x := (i-5)*0.312
		m.box(Vector3(x,2.936,-2.775),Vector3(0.312,0.099,0.714),tint,Basis(Vector3.RIGHT,0.356))
		m.ball(Vector3(x,2.788,-2.47),Vector3(0.156,0.111,0.097),tint,8,4)
	_block(0,-1.802,4.817,1.091)
	m.box(Vector3(0,0.438,-1.802),Vector3(4.641,0.83,0.981),TEAL)
	for i in 17:
		m.box(Vector3((i-8)*0.261,0.414,-1.29),Vector3(0.076,0.738,0.06),Color("46ad95"))
	m.box(Vector3(0,0.881,-1.802),Vector3(4.83,0.118,1.086),_finish(WALNUT,Finish.GRAIN))
	_register(1.661,-1.778,0.94)
	# Поднос с тортом, кофемашина и чашки.
	m.disk(0,0.94,-1.813,0.438,0.037,CREAM)
	for i in 4:
		m.disk(0,0.977+i*0.071,-1.813,0.351,0.071,Color("c46252") if i%2==0 else CREAM)
	for i in 6:
		m.ball(Vector3(cos(i*PI/3)*0.21,1.305,-1.813+sin(i*PI/3)*0.21),Vector3.ONE*0.073,ROSE,8,4)
	m.box(Vector3(-1.536,1.289,-1.962),Vector3(0.907,0.676,0.352),ROSE)
	m.box(Vector3(-1.536,1.534,-1.764),Vector3(0.941,0.173,0.521),ROSE)
	for i in [-1,1]:
		var x: float = -1.536+i*0.202
		m.disk(x,1.331,-1.663,0.051,0.137,NAVY)
		_mug(x,0.938,-1.662,CREAM)
	_plant(-3.839,-2.19)
	_plant(3.839,-2.19)
	for s in [-1,1]:
		var x: float = s*2.686
		_block(x,0.641,1.44,2.693)
		m.disk(x,0.015,0.646,0.292,0.094,WALNUT)
		m.disk(x,0.101,0.646,0.069,0.519,WALNUT)
		m.disk(x,0.608,0.646,0.658,0.096,_finish(WOOD,Finish.GRAIN))
		for j in [-1,1]:
			m.disk(x,0.027,0.643+j,0.183,0.335,WALNUT,0.126)
			m.disk(x,0.362,0.643+j,0.301,0.146,_finish(ROSE,Finish.QUILT))
			_mug(x,0.704,0.64+j*0.321,TEAL)


func _house() -> void:
	_diptych()
	# Часы с ушками.
	m.rod(Vector3(0,2.224,-3.117),Vector3(0,2.224,-2.933),0.582,WOOD,-1,16)
	m.rod(Vector3(0,2.224,-2.933),Vector3(0,2.224,-2.878),0.491,CREAM,-1,16)
	for s in [-1,1]:
		m.disk(s*0.388,2.508,-3.026,0.197,0.413,WOOD,0,4)
		m.rod(Vector3(0,2.224,-2.857),Vector3(0.191*s,2.474+0.079*s,-2.857),0.027,NAVY)
	m.ball(Vector3(0,2.224,-2.847),Vector3.ONE*0.061,ROSE)
	_block(-2.911,-1.149,2.149,2.921)
	m.box(Vector3(-2.911,0.234,-1.149),Vector3(2.134,0.423,2.867),WALNUT)
	m.box(Vector3(-2.911,0.683,-2.559),Vector3(2.161,1.321,0.169),WOOD)
	m.box(Vector3(-2.911,0.571,-1.113),Vector3(2.032,0.303,2.637),CREAM)
	m.box(Vector3(-2.911,0.698,-0.698),Vector3(2.087,0.208,1.874),_finish(ROSE,Finish.QUILT))
	for i in [-1,1]:
		m.ball(Vector3(-2.911+i*0.468,0.793,-2.018),Vector3(0.442,0.124,0.297),Color.WHITE)
		m.box(Vector3(-2.911,0.81,-0.091+i*0.075),Vector3(2.088,0.041,0.069),HONEY)
	_block(-1.259,-2.016,0.714,0.689)
	m.box(Vector3(-1.259,0.356,-2.016),Vector3(0.714,0.686,0.689),_finish(WOOD,Finish.GRAIN))
	for y in [0.196,0.504]:
		m.box(Vector3(-1.259,y,-1.66),Vector3(0.624,0.272,0.041),_finish(Color("d5844a"),Finish.GRAIN))
		m.rod(Vector3(-1.259,y,-1.64),Vector3(-1.259,y,-1.58),0.049,HONEY)
	m.disk(-1.259,0.698,-2.016,0.046,0.399,WALNUT)
	m.disk(-1.259,1.092,-2.016,0.299,0.268,HONEY,0.159)
	_rug(0.502,0.846,1.495,ROSE)
	_sofa(1.918,-1.651,TEAL)
	_plant(3.731,-2.189)
	_plant(-3.605,1.702)
	_block(2.387,0.146,1.434,0.862)
	m.box(Vector3(2.387,0.264,0.146),Vector3(1.321,0.478,0.786),WALNUT)
	m.box(Vector3(2.387,0.52,0.146),Vector3(1.434,0.086,0.862),_finish(WOOD,Finish.GRAIN))
	_mug(2.028,0.563,0.111,CREAM)
