extends Node3D
## Местные оси: нос вдоль +Z, нулевая высота на дороге или на ватерлинии.
const Shapes = preload("res://scripts/island/shapes.gd")
const Cat = preload("res://scripts/island/cat.gd")
const CREAM := Color("fff3d4")
const TYRE := Color("26233b")
const STEEL := Color("7d92ac")
const CHERRY := Color("e53437")
const HONEY := Color("ffbe37")
const MINT := Color("43cbba")

var kind: String
var wheels: Array[Node3D] = []
var wheel_radius := 0.177
var rider: Node3D
var seat := Vector3.ZERO
var crank: Node3D
var phase := 0.0


func build(type: String, paint: Color, coat := "") -> void:
	kind = type
	var shell := Shapes.new()
	match kind:
		"car":
			seat = Vector3(0,0.158,-0.076)
			car(shell,paint)
		"bike":
			seat = Vector3(0,0.236,-0.073)
			bicycle(shell,paint)
		"bus":
			seat = Vector3(0,0.117,-0.48)
			bus(shell,paint)
			passenger("gray",Vector3(0,0.113,0.61))
		"boat":
			seat = Vector3(0,0.238,-0.17)
			launch(shell,paint)
		"train":
			tram(shell,paint)
		"plane":
			plane(shell,paint)
	shell.instance(self)
	if not coat.is_empty():
		passenger(coat,seat)


func passenger(coat: String, at: Vector3) -> void:
	var cat := Cat.new()
	add_child(cat)
	cat.setup(coat,HONEY)
	cat.position = at
	rider = cat
	pose(cat)


func pose(cat: Node3D) -> void:
	cat.tail.visible = kind=="bike"
	for i in 2:
		cat.arms[i].rotation.x = -1.27 if kind!="bus" else -0.5
		cat.feet[i].rotation.x = 0.0
		if kind=="bike":
			cat.feet[i].rotation.x = -0.46+cos(phase)*(0.71 if i else -0.71)


func roll(distance: float) -> void:
	phase = fposmod(phase+distance/wheel_radius,TAU)
	for w in wheels:
		w.rotation.x = phase
	if crank:
		crank.rotation.x = phase
	if rider and kind=="bike":
		pose(rider)


func wheel(x: float, z: float, bicycle_wheel := false) -> void:
	var shape := Shapes.new()
	var r := wheel_radius
	var axis := Vector3.RIGHT
	if bicycle_wheel:
		# Спицы и обод с просветами.
		for i in 16:
			var a := Vector3.UP.rotated(axis,i*TAU/16)*(r-0.027)
			var b := a.rotated(axis,TAU/16)
			shape.rod(a,b,0.028,TYRE,-1,6)
			if i%2==0:
				shape.rod(Vector3.ZERO,a,0.009,STEEL,-1,4)
		shape.rod(-axis*0.068,axis*0.068,0.042,TYRE)
	else:
		var outer := axis*signf(x)
		shape.rod(-outer*0.088,outer*0.088,r,TYRE,-1,14)
		shape.rod(outer*0.087,outer*0.098,r*0.686,CREAM,-1,14)
		shape.rod(outer*0.098,outer*0.114,r*0.376,STEEL)
		for i in 3:
			var p := Vector3.UP.rotated(axis,i*TAU/3)*(r*0.505)
			shape.rod(p+outer*0.097,p+outer*0.102,0.015,TYRE)
	var part := shape.instance(self)
	part.position = Vector3(x,r,z)
	wheels.append(part)


func car(m: Shapes, paint: Color) -> void:
	# Кабриолет с контрастным капотом, открытым салоном и круглыми фарами.
	m.box(Vector3(0,0.241,0),Vector3(0.898,0.185,1.56),paint.darkened(0.18))
	m.box(Vector3(0,0.38,0.516),Vector3(0.942,0.216,0.48),paint)
	m.box(Vector3(0,0.38,-0.606),Vector3(0.942,0.203,0.314),paint)
	m.box(Vector3(0,0.452,-0.367),Vector3(0.674,0.284,0.11),TYRE)
	m.box(Vector3(0,0.318,0.771),Vector3(0.388,0.136,0.03),TYRE)
	m.rod(Vector3(0,0.372,0.241),Vector3(0,0.537,0.168),0.025,STEEL)
	m.rod(Vector3(0,0.539,0.168),Vector3(0,0.557,0.175),0.149,TYRE,-1,10)
	for s in [-1,1]:
		m.box(Vector3(0.414*s,0.394,-0.066),Vector3(0.113,0.196,0.79),paint)
		m.box(Vector3(0.47*s,0.364,0),Vector3(0.021,0.048,1.473),CREAM)
		m.box(Vector3(0.477*s,0.453,-0.214),Vector3(0.027,0.038,0.125),STEEL)
		m.box(Vector3(0,0.217,0.787*s),Vector3(0.933,0.084,0.085),CREAM)
		m.box(Vector3(0.105*s,0.492,0.52),Vector3(0.069,0.012,0.445),CREAM)
		m.box(Vector3(0.105*s,0.484,-0.619),Vector3(0.069,0.012,0.288),CREAM)
		m.rod(Vector3(s*0.334,0.395,0.744),Vector3(s*0.334,0.395,0.788),0.106,STEEL)
		m.rod(Vector3(s*0.334,0.395,0.788),Vector3(s*0.334,0.395,0.798),0.079,Color("fff9a7"))
		m.box(Vector3(0.336*s,0.405,-0.769),Vector3(0.166,0.081,0.043),CHERRY)
		m.rod(Vector3(s*0.413,0.497,0.333),Vector3(s*0.491,0.58,0.309),0.018,STEEL)
		m.ball(Vector3(s*0.492,0.58,0.309),Vector3(0.077,0.045,0.036),paint,8,4)
		for z in [-0.516,0.516]:
			wheel(0.425*s,z)


func bicycle(m: Shapes, paint: Color) -> void:
	wheel_radius = 0.224
	for z in [-0.41,0.41]:
		wheel(0,z,true)
	var back := Vector3(0,0.224,-0.41)
	var axle := Vector3(0,0.224,0.41)
	var saddle := Vector3(0,0.489,-0.11)
	var hub := Vector3(0,0.298,0.012)
	var stem := Vector3(0,0.493,0.302)
	m.rod(hub,saddle,0.028,paint)
	m.rod(hub,stem,0.027,paint)
	m.rod(saddle,stem,0.021,paint)
	m.rod(stem,Vector3(0,0.63,0.242),0.021,STEEL)
	m.rod(Vector3(-0.253,0.625,0.242),Vector3(0.253,0.625,0.242),0.025,TYRE)
	m.ball(saddle,Vector3(0.145,0.042,0.168),TYRE)
	var pedals := Shapes.new()
	for s in [-1,1]:
		var offset := Vector3(0.051*s,0,0)
		m.rod(back+offset,saddle+offset,0.015,paint)
		m.rod(back+offset,hub+offset,0.015,paint)
		m.rod(axle+offset,stem+offset,0.017,paint)
		var pin := Vector3(0.061*s,0.08*s,0)
		pedals.rod(Vector3.ZERO,pin,0.016,STEEL)
		pedals.rod(pin,pin+offset*2,0.023,TYRE)
	crank = pedals.instance(self)
	crank.position = hub
	m.rod(stem,stem+Vector3.BACK*0.064,0.054,CREAM)


func bus(m: Shapes, paint: Color) -> void:
	wheel_radius = 0.205
	m.box(Vector3(0,0.366,0),Vector3(1.02,0.403,2.27),paint)
	m.box(Vector3(0,0.564,0),Vector3(1.05,0.068,2.291),CREAM)
	m.box(Vector3(0,1.399,0),Vector3(1.064,0.137,2.354),CREAM)
	m.box(Vector3(0,1.485,-0.28),Vector3(0.664,0.058,0.806),paint)
	for s in [-1,1]:
		for z in [-1.08,0.0,1.08]:
			m.box(Vector3(0.464*s,0.964,z),Vector3(0.083,0.79,0.091),CREAM)
		for z in [-0.738,0.738]:
			wheel(0.455*s,z)
		m.box(Vector3(0,0.219,1.147*s),Vector3(1.026,0.1,0.097),TYRE)
		m.rod(Vector3(0.346*s,0.393,1.134),Vector3(0.346*s,0.393,1.162),0.08,CREAM)
		m.box(Vector3(0.339*s,0.374,-1.147),Vector3(0.122,0.119,0.056),CHERRY)
		m.box(Vector3(0,1.31,s*1.155),Vector3(0.46,0.21,0.061),TYRE)
		m.box(Vector3(0,1.314,s*1.189),Vector3(0.049,0.135,0.019),HONEY)
		m.box(Vector3(-0.046,1.362,s*1.189),Vector3(0.058,0.039,0.019),HONEY)
		# Сиденья в салоне.
		m.box(Vector3(0,0.564,s*0.548-0.39),Vector3(0.622,0.358,0.128),paint.darkened(0.28))


func launch(m: Shapes, paint: Color) -> void:
	# Киль и нос с поднимающимся бортом.
	var stations := [Vector3(0.48,0.418,-1.09),Vector3(0.55,0.378,0.323),
		Vector3(0.382,0.475,0.827),Vector3(0.061,0.572,1.214)]
	for s in [-1,1]:
		for i in range(1,stations.size()):
			var a: Vector3 = stations[i-1]*Vector3(s,1,1)
			var b: Vector3 = stations[i]*Vector3(s,1,1)
			m.face(a,b,b*Vector3(0.633,-0.52,1),a*Vector3(0.633,-0.52,1),paint,Vector3.RIGHT*s)
			m.face(a,b,Vector3(0,b.y,b.z),Vector3(0,a.y,a.z),CREAM,Vector3.UP)
			m.rod(a,b,0.043,TYRE)
		m.box(Vector3(0.508*s,0.31,-0.43),Vector3(0.074,0.164,0.46),CREAM)
		for z in [-0.58,-0.28]:
			m.box(Vector3(0.512*s,0.31,z),Vector3(0.084,0.167,0.071),CHERRY)
	for index in [0,3]:
		var a: Vector3 = stations[index]
		m.face(a,a*Vector3(-1,1,1),a*Vector3(-0.633,-0.52,1),a*Vector3(0.633,-0.52,1),paint,Vector3.BACK*a.z)
	m.box(Vector3(0,0.49,0.235),Vector3(0.617,0.251,0.148),paint)
	m.box(Vector3(0,0.59,0.252),Vector3(0.658,0.111,0.172),MINT)
	m.box(Vector3(0,0.18,-1.2),Vector3(0.373,0.49,0.248),TYRE)
	m.rod(Vector3(0.37,0.402,-0.865),Vector3(0.37,1.257,-0.865),0.021,STEEL)
	m.box(Vector3(0.37,1.138,-1.05),Vector3(0.037,0.207,0.39),CHERRY)
	for i in 7:
		var z := -1.262-i*0.226
		var d := 0.242-i*0.025
		for s in [-1,1]:
			m.ball(Vector3(s*(0.14+i*0.079),0.023,z),Vector3(d,0.051,d),Color("c4ffff"),7,4)


func tram(m: Shapes, paint: Color) -> void:
	# Обе кабины одинаковые, в конце линии трамвай едет обратно без разворота.
	m.box(Vector3(0,0.122,0),Vector3(0.512,0.114,1.15),TYRE)
	m.box(Vector3(0,0.369,0),Vector3(0.695,0.412,1.27),paint)
	m.box(Vector3(0,0.624,0),Vector3(0.645,0.341,1.224),Color("2e4763"))
	m.box(Vector3(0,0.821,0),Vector3(0.732,0.095,1.31),CREAM)
	m.box(Vector3(0,0.892,0),Vector3(0.4,0.074,0.435),paint)
	for s in [-1,1]:
		m.box(Vector3(0,0.433,0.638*s),Vector3(0.702,0.086,0.028),CREAM)
		m.box(Vector3(0,0.735,0.617*s),Vector3(0.277,0.063,0.023),HONEY)
		m.box(Vector3(0.352*s,0.433,0),Vector3(0.024,0.083,1.27),CREAM)
		for i in 5:
			m.box(Vector3(0.321*s,0.625,(i-2)*0.299),Vector3(0.033,0.313,0.04),CREAM)
		for end in [-1,1]:
			var p := Vector3(0.273*s,0.098,0.374*end)
			m.rod(p-Vector3.RIGHT*0.052,p+Vector3.RIGHT*0.052,0.098,TYRE,-1,10)
			m.box(Vector3(s*0.236,0.301,0.643*end),Vector3(0.085,0.073,0.021),Color("fff69a"))
			m.box(Vector3(0.35*s,0.326,0.304*end),Vector3(0.035,0.298,0.29),paint.darkened(0.16))
		var elbow := Vector3(0,1.044,0.186*s)
		m.rod(elbow,Vector3(0,0.942,0),0.017,TYRE,-1,4)
		m.rod(elbow,Vector3(0,1.184,0),0.017,TYRE,-1,4)
	m.box(Vector3(0,1.184,0),Vector3(0.329,0.044,0.07),STEEL)


func plane(m: Shapes, paint: Color) -> void:
	m.ball(Vector3(0,0.229,0),Vector3(0.162,0.166,0.708),CREAM,12,8)
	m.ball(Vector3(0,0.266,0.426),Vector3(0.14,0.121,0.174),Color("28659a"),10,6)
	m.box(Vector3(0,0.402,-0.46),Vector3(0.067,0.286,0.195),paint,Basis(Vector3.RIGHT,-0.42))
	m.box(Vector3(0,0.284,-0.509),Vector3(0.59,0.04,0.185),paint)
	for s in [-1,1]:
		var wing := Basis(Vector3.UP,0.29*s)
		m.box(Vector3(0.342*s,0.203,-0.04),Vector3(0.607,0.049,0.239),CREAM,wing)
		m.box(Vector3(0.619*s,0.221,-0.122),Vector3(0.064,0.075,0.24),paint,wing)
		m.rod(Vector3(0.347*s,0.129,-0.18),Vector3(0.347*s,0.129,0.123),0.082,paint,-1,8)
		m.rod(Vector3(0.347*s,0.129,0.124),Vector3(0.347*s,0.129,0.134),0.059,TYRE,-1,8)
		m.rod(Vector3(0.073*s,0.063,-0.186),Vector3(0.142*s,0.063,-0.186),0.064,TYRE,-1,8)
		for i in 4:
			m.ball(Vector3(0.143*s,0.277,0.227-0.123*i),Vector3(0.023,0.043,0.041),TYRE,6,3)
	m.rod(Vector3(0,0.073,0.36),Vector3(0,0.16,0.36),0.023,STEEL,-1,5)
	m.rod(Vector3(-0.032,0.053,0.36),Vector3(0.032,0.053,0.36),0.053,TYRE,-1,8)
