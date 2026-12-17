extends Node3D
## Местные жители и мэр. Модель смотрит вдоль +Z.
const Shapes = preload("res://scripts/island/shapes.gd")
const Defs = preload("res://scripts/defs.gd")
const INK := Color("292035")
const MILK := Color("fff4db")
const GOLD := Color("ffbf30")
const NAVY := Color("27477f")
const LAPEL := Color("172e59")
const SIZE := 0.73

var body: Node3D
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
	var m := Shapes.new()
	m.ball(Vector3(0,0.51,0), Vector3(0.3,0.36,0.245), jacket)
	m.disk(0,0.28,0,0.28,0.14,jacket,0.295)
	if mayor:
		blazer(m)
	else:
		m.disk(0,0.68,0,0.31,0.075,MILK)
	body = m.instance(self)

	m = Shapes.new()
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
	if mayor:
		m.ball(Vector3(0,0.343,0.267),Vector3(0.336,0.04,0.244),INK)
		m.disk(0,0.338,0.068,0.368,0.114,NAVY,0.38,16)
		m.disk(0,0.363,0.068,0.375,0.036,GOLD,0.38,16)
		m.disk(0,0.427,0.068,0.38,0.115,Color("315499"),0.426,16)
		m.disk(0,0.542,0.068,0.426,0.063,NAVY,0.31,16)
		m.rod(Vector3(0,0.463,0.445),Vector3(0,0.463,0.495),0.09,GOLD)
	head = m.instance(body)
	head.position.y = 1.106
	for s in [-1,1]:
		m = Shapes.new()
		m.ball(Vector3(0,-0.168,0), Vector3(0.118,0.185,0.113), jacket)
		m.ball(Vector3(0,-0.292,0.016), Vector3(0.108,0.104,0.104), MILK)
		if mayor:
			m.disk(0,-0.251,0,0.11,0.042,GOLD)
			m.disk(0,-0.193,0,0.119,0.015,GOLD)
			m.ball(Vector3(0,-0.05,0),Vector3(0.123,0.052,0.112),GOLD)
		var arm := m.instance(body)
		arm.position = Vector3(s*0.289,0.668,0)
		arm.rotation.z = s*0.13
		arms.append(arm)
		m = Shapes.new()
		m.ball(Vector3(0,-0.143,0), Vector3(0.126,0.18,0.122), fur)
		m.ball(Vector3(0,-0.251,0.053), Vector3(0.137,0.104,0.173), MILK)
		var foot := m.instance(self)
		foot.position = Vector3(s*0.142,0.36,0)
		feet.append(foot)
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


func blazer(m: Shapes) -> void:
	# Двубортный пиджак, отложной воротник, белая манишка и галстук.
	m.disk(0,0.232,0,0.317,0.21,NAVY,0.297,16)
	m.disk(0,0.64,0,0.309,0.094,LAPEL,0.276,16)
	m.disk(0,0.716,0,0.27,0.049,MILK,0.243,16)
	m._triangle(Vector3(-0.178,0.735,0.27),Vector3(0.178,0.735,0.27),
		Vector3(0,0.416,0.301),MILK,Vector3.BACK)
	m.box(Vector3(0,0.578,0.303),Vector3(0.061,0.182,0.024),Color("c32844"))
	m.ball(Vector3(0,0.677,0.312),Vector3(0.059,0.049,0.039),Color("e24247"),8,4)
	for s in [-1,1]:
		m._triangle(Vector3(s*0.17,0.731,0.282),Vector3(s*0.261,0.592,0.191),
			Vector3(0,0.402,0.322),LAPEL,Vector3.BACK)
		m._triangle(Vector3(s*0.158,0.742,0.27),Vector3(s*0.221,0.667,0.247),
			Vector3(s*0.049,0.606,0.312),Color("4267a4"),Vector3.BACK)
		for y in [0.304,0.412]:
			m.ball(Vector3(s*0.085,y,0.292),Vector3.ONE*0.032,GOLD,8,4)
		# Хлястик и шлицы на спинке остаются видны в режиме от третьего лица.
		m.box(Vector3(s*0.086,0.44,-0.29),Vector3(0.18,0.061,0.028),LAPEL)
		m.ball(Vector3(s*0.139,0.44,-0.31),Vector3.ONE*0.028,GOLD,8,4)
		m.rod(Vector3(0,0.405,-0.288),Vector3(0.075*s,0.237,-0.313),0.011,LAPEL)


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
