extends Node3D
## Местные жители и мэр. Модель смотрит вдоль +Z.
const Shapes = preload("res://scripts/island/shapes.gd")
const Defs = preload("res://scripts/defs.gd")
const INK := Color("292035")
const MILK := Color("fff4db")
const TUXEDO := Color("242432")
const SATIN := Color("444456")
const BOW := Color("11111b")
const SIZE := 0.73
const OUTFITS := ["Смокинг", "Моряк", "Дождевик", "Гавайка", "Джентльмен"]
const JACKETS := [TUXEDO, Color("2c6097"), Color("ffbe18"), Color("0d9986"), MILK]

var body: Node3D
var shirt: MeshInstance3D
var head: Node3D
var tail: Node3D
var feet: Array[Node3D] = []
var arms: Array[Node3D] = []
var stride := 0.0
var clock := 0.0
var fur: Color
var stripe: Color


func setup(coat: String, jacket: Color, mayor := false) -> void:
	scale = Vector3.ONE*SIZE
	fur = Color(Defs.CAT_COLORS[coat].a)
	stripe = Color(Defs.CAT_COLORS[coat].b).darkened(0.13)
	body = Node3D.new()
	add_child(body)
	_dress(jacket,0 if mayor else -1)

	var m := Shapes.new()
	m.ball(Vector3.ZERO, Vector3(0.53,0.445,0.454), fur, 16, 10)
	for side in [-1, 1]:
		var inner := Vector3(0.105*side,0.30,0.12)
		var outer := Vector3(0.47*side,0.13,0.10)
		var tip := Vector3(0.424*side,0.62,0.015)
		var back := Vector3(0.32*side,0.2,-0.24)
		m._triangle(outer,inner,tip,fur,Vector3.BACK)
		m._triangle(inner,back,tip,stripe,Vector3(-side,0,-1))
		m._triangle(outer,back,tip,fur,Vector3(side,0,-1))
		m._triangle(outer,inner,back,fur,Vector3.DOWN)
		m._triangle(Vector3(0.235*side,0.29,0.19), Vector3(0.42*side,0.215,0.14),
			Vector3(0.402*side,0.51,0.077), Color("fa8c82"),Vector3.BACK)
		# Щёчки, глаза с бликами, усы.
		m.ball(Vector3(side*0.103,-0.122,0.398),Vector3(0.147,0.116,0.071),MILK)
		m.ball(Vector3(side*0.207,0.015,0.407),Vector3(0.054,0.075,0.037),INK)
		m.ball(Vector3(side*0.207+0.009,0.042,0.44),Vector3.ONE*0.017,Color.WHITE,6,4)
		m.ball(Vector3(side*0.302,-0.082,0.36), Vector3(0.06,0.031,0.015),Color("ff9489"))
		for j in [-1,1]:
			m.rod(Vector3(0.295*side,-0.135+j*0.03,0.36),Vector3(0.56*side,-0.16+j*0.067,0.32),0.009,INK,0.004,4)
		for j in 2:
			m.ball(Vector3(side*0.47,0.09-j*0.128,-0.08),Vector3(0.062,0.046,0.25),stripe)
	for x in [-0.14,0.0,0.14]:
		m.ball(Vector3(x,0.335,0.235),Vector3(0.047,0.096,0.116),stripe)
		m.ball(Vector3(x,0.17,-0.37),Vector3(0.052,0.12,0.061),stripe)
	m.ball(Vector3(0,-0.068,0.478),Vector3(0.05,0.037,0.026),Color("693944"),8,4)
	m.rod(Vector3(0,-0.08,0.468),Vector3(0,-0.134,0.468),0.009,INK)
	for side in [-1,1]:
		m.rod(Vector3(0,-0.134,0.468),Vector3(0.052*side,-0.154,0.469),0.01,INK)
	head = m.instance(body)
	head.position.y = 1.106
	m = Shapes.new()
	var prev := Vector3.ZERO
	for j in 7:
		var t := (j+1)/7.0
		var point := Vector3(0.105*sin(PI*t),0.34*t*t,-0.49*sin(t*1.76))
		var col := MILK if j >= 5 else (stripe if j%2 == 0 else fur)
		m.rod(prev,point,0.071,col)
		m.ball(point, Vector3.ONE*0.073, col,8,4)
		prev = point
	tail = m.instance(body)
	tail.position = Vector3(0,0.34,-0.18)


func set_outfit(index: int) -> void:
	if index<0 or index>=JACKETS.size():
		return
	# Не пересоздаём кота, поэтому его поза и положение камеры сохраняются.
	shirt.free()
	for limb in arms+feet:
		limb.free()
	arms.clear()
	feet.clear()
	_dress(JACKETS[index],index)


func _dress(jacket: Color, style: int) -> void:
	var m := Shapes.new()
	m.ball(Vector3(0,0.51,0), Vector3(0.3,0.36,0.245), jacket)
	m.disk(0,0.28,0,0.28,0.14,jacket,0.295)
	var pants := TUXEDO
	match style:
		0,4:
			tuxedo(m,jacket,Color("a91f42") if style==4 else BOW)
		1:
			for j in 4:
				m.disk(0,0.305+j*0.093,0,0.305,0.044,Color.WHITE,0.305,16)
			m.disk(0,0.659,0,0.309,0.083,Color("f13b42"),0.274,16)
			for side in [-1,1]:
				m._triangle(Vector3(0,0.68,0.33),Vector3(side*0.122,0.472,0.314),
					Vector3(side*0.017,0.509,0.322),Color("f13b42"),Vector3.BACK)
		2:
			m.disk(0,0.22,0,0.33,0.4,jacket,0.289,16)
			m.disk(0,0.253,0,0.33,0.042,MILK,0.329,16)
			m.box(Vector3(0,0.45,0.311),Vector3(0.027,0.32,0.015),SATIN,Basis(Vector3.RIGHT,-0.1))
			m.ball(Vector3(0,0.595,-0.233),Vector3(0.288,0.17,0.151),jacket,12,6)
			m.disk(0,0.613,0,0.345,0.112,Color("ee8d10"),0.305,16)
			pants = Color("316c83")
		3:
			m.disk(0,0.265,0,0.319,0.43,jacket,0.299,16)
			for i in 8:
				var a := i*TAU/8
				var center := Vector3(0,0.416+(i%2)*0.16,0.31).rotated(Vector3.UP,a)
				for j in 5:
					var offset := Vector3(0.057,0,0).rotated(Vector3.BACK,j*TAU/5).rotated(Vector3.UP,a)
					m.ball(center+offset,Vector3.ONE*0.039,Color("ff7e77") if i%2 else MILK,6,4)
				m.ball(center,Vector3.ONE*0.034,Color("ffc635"),6,4)
			pants = Color("ce894e")
		_:
			m.disk(0,0.68,0,0.31,0.075,MILK)
			pants = fur
	shirt = m.instance(body)
	for s in [-1,1]:
		m = Shapes.new()
		m.ball(Vector3(0,-0.168,0), Vector3(0.118,0.185,0.113), jacket)
		m.ball(Vector3(0,-0.292,0.016), Vector3(0.108,0.104,0.104), MILK)
		if style>=0:
			m.disk(0,-0.259,0,0.115,0.05,Color.WHITE)
			m.ball(Vector3(s*0.109,-0.235,0.031),Vector3.ONE*0.019,SATIN,6,4)
		var arm := m.instance(body)
		arm.position = Vector3(s*0.289,0.668,0)
		arm.rotation.z = s*0.13
		arms.append(arm)
		m = Shapes.new()
		m.ball(Vector3(0,-0.143,0), Vector3(0.126,0.18,0.122), pants)
		m.ball(Vector3(0,-0.251,0.053), Vector3(0.137,0.104,0.173), MILK)
		var foot := m.instance(self)
		foot.position = Vector3(s*0.142,0.36,0)
		feet.append(foot)


func tuxedo(m: Shapes, jacket: Color, bow_color: Color) -> void:
	m.disk(0,0.235,0,0.313,0.191,jacket,0.294,16)
	m.disk(0,0.626,0,0.307,0.082,SATIN,0.286,16)
	m.disk(0,0.708,0,0.282,0.051,Color.WHITE,0.251,16)
	m._triangle(Vector3(-0.195,0.724,0.267),Vector3(0.195,0.724,0.267),
		Vector3(0,0.344,0.309),Color.WHITE,Vector3.BACK)
	for s in [-1,1]:
		# Атласные лацканы и два крыла бабочки над белой манишкой.
		m.face(Vector3(s*0.16,0.73,0.277),Vector3(s*0.264,0.619,0.174),
			Vector3(s*0.18,0.478,0.251),Vector3(0,0.333,0.319),SATIN,Vector3.BACK)
		m.rod(Vector3(0,0.608,0.331),Vector3(s*0.128,0.61,0.335),0.028,bow_color,0.082,6)
		m.rod(Vector3(0,0.397,-0.293),Vector3(0.06*s,0.241,-0.312),0.01,SATIN)
	m.ball(Vector3(0,0.608,0.354),Vector3(0.048,0.052,0.04),TUXEDO,8,4)
	for y in [0.437,0.506]:
		m.ball(Vector3(0,y,0.309),Vector3.ONE*0.017,BOW,6,4)
	m.ball(Vector3(0,0.32,0.309),Vector3.ONE*0.032,SATIN,8,4)
	m.ball(Vector3(0.194,0.532,0.251),Vector3.ONE*0.047,Color("ed3543"),8,5)


func animate(delta: float, speed: float) -> void:
	clock += delta
	stride += delta * speed * 4.2
	var moving := clampf(speed,0,1)
	var step := sin(stride) * moving
	body.position.y = absf(step)*0.065 + sin(clock*3)*0.01
	body.rotation.z = step*0.046
	head.rotation.y = sin(clock*1.45)*(0.16-0.12*moving)
	head.rotation.x = -0.07 + 0.037*sin(clock*2)
	tail.rotation.y = -0.55 + 0.52*sin(clock*3.2)
	for i in 2:
		var swing := step if i == 0 else -step
		feet[i].rotation.x = 0.76*swing
		arms[i].rotation.x = -0.68*swing
