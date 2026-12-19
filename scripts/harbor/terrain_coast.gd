extends RefCounted
## Мелкие детали принадлежат земле, не симуляции. Стройка в клетке
## убирает их вместе с газоном, освобождение участка возвращает обратно.
const Props = preload("res://scripts/island/props.gd")
const Shapes = Props.Shapes
const D = preload("res://scripts/defs.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const ROCK := Color("bd765e")
const STONE := Color("d6996c")
const TOP := Color("edc285")
const FROND := Color("649e4e")
const JADE := Color("408479")
const SHELL := Color("fff3cf")
const PEACH := Color("f68858")
const CRAB := Color("e44938")
const DUSK := Color("463449")


## Лавовые столбы, скала с аркой и свет маяка отмечают стороны света.
## Все они за пределами карты, поэтому на них не ведут маршруты кораблей.
static func horizon(parent: Node3D, glow: Material) -> void:
	var span := Vector2(D.W, D.H) * 3.2
	var p := Props.new()
	var m := p.m
	var lighthouse := Vector3(span.x * 0.63, 0, span.y + 32)
	_stack(m, lighthouse, 14, 4.85, 7)
	m.frame = Transform3D(Basis.from_scale(Vector3.ONE * 2.8), lighthouse + Y * 4.85)
	p.lamps.frame = m.frame
	p.lighthouse()
	m.frame = Transform3D.IDENTITY
	for j in 5:
		var q := lighthouse + Vector3(3.43 * j - 14, 0, 7.5 + 2.18 * cos(j))
		_stack(m, q, 4.5 - j * 0.31, 1.79 + 1.35 * cos(j), j+3)
	var arch := Vector3(span.x + 39, 0, span.y * 0.55)
	_stack(m, arch - Z * 13, 12.0, 21, 0)
	_stack(m, arch + Z * 13, 13.0, 19, 2)
	_stack(m, arch - Z * 27, 8.0, 12.4, 3)
	_stack(m, arch + Z * 30 + X * 7, 7.0, 6.7, 5)
	m.ball(arch + Y * 16.5, Vector3(6,4.2,15), ROCK, 8, 4)
	m.ball(arch + Y * 19.5, Vector3(5,2.1,13), TOP, 9, 4)
	for j in 11:
		var pos := Vector3(span.x * 0.47 + j * 7.72, 0, -55 - absf(cos(j))*15.0)
		var rise := 12.7 + sin(j * 2.2)*5.6 + sin(j * 0.51)*7.4
		_stack(m, pos, 8.0 + rise * 0.31, rise, j)
	for j in 6:
		var pos := Vector3(-35-j*3.0, 0, span.y * 0.31 + j * 9.0)
		_stack(m, pos, 9.0 + 1.6*j, 18 - 2.31*j, j+4)
	p.finish(parent, glow)


static func _stack(m: Shapes, p: Vector3, r: float, h: float, seed_value: int) -> void:
	var heights := [-1.5, h*0.46, h*0.86, h]
	var colors := [ROCK.darkened(0.13), ROCK, STONE]
	var top := p + Y*h
	var segments := 6 + seed_value % 3
	var silhouette := PackedVector3Array()
	for j in segments:
		var angle := TAU*j/segments + seed_value
		var distance := r * (0.87 + 0.14*cos(3.53*j + seed_value))
		silhouette.append(Vector3(cos(angle),0,sin(angle)) * distance)
	for j in segments:
		var a := silhouette[j]
		var b := silhouette[(j+1) % segments]
		for k in 3:
			var r0 := 1.0 - 0.14*k
			var r1 := r0 - 0.14
			m.face(p+Y*heights[k]+a*r0, p+Y*heights[k]+b*r0,
				p+Y*heights[k+1]+b*r1, p+Y*heights[k+1]+a*r1, colors[k], a+b)
		m._triangle(top, top+a*0.58, top+b*0.58, FROND if seed_value % 2 else TOP, Y)
		var foam := p - 0.41*Y
		m.face(foam+a, foam+b, foam+b*1.04, foam+a*1.08, Color("b9e6d9"), Y)


static func shore(m: Shapes, i: int, center: Vector3, inward: Vector3) -> void:
	var depth := 0.73 + 0.30 * cos(i * 3.77)
	var side := inward.cross(Y)
	var spot := center + side * sin(i * 4.43) * 0.56 + inward * depth
	var choice := (i * 331) % 97
	if choice < 12:
		# Морская звезда из пяти приподнятых лучей и песчаные ракушки.
		var middle := spot + Y * 0.018
		for j in 5:
			var a := X.rotated(Y, j * TAU / 5 + i)
			var b := a.cross(Y)
			var tip := middle + a * 0.16
			m._triangle(tip,middle + b*0.062,middle + Y*0.063,PEACH,Y)
			m._triangle(tip,middle - b*0.062,middle + Y*0.063,CRAB,Y)
		for j in 3:
			var p := spot + side * (0.35 + j*0.21) + inward * (0.25 * sin(i+j))
			m.ball(p,Vector3(0.095,0.058,0.076),SHELL if j!=2 else PEACH,5,3)
	elif choice < 19:
		_crab(m, spot, i)
	elif choice < 30:
		# Выброшенная на берег ветка.
		var a := spot - side * 0.52 + Y * 0.034
		var b := spot + side * 0.39 + Y * 0.084
		m.rod(a,b,0.089,Color("be8555"),0.064,6)
		m.rod(spot,b+inward*0.27,0.06,Color("d9a573"),0.039,6)
		m.ball(spot+inward*0.21, Vector3(0.15,0.11,0.13),TOP,5,3)
	elif choice < 62:
		_tussock(m, spot + inward*0.58, i, Color("91ad4c"))
	elif choice < 83:
		for j in 4:
			var radius := 0.34 - 0.067*j
			var p := spot + side * (j*0.32 - 0.36) + inward * (0.28 * sin(i+j) - 0.40)
			m.ball(p, Vector3(1,0.57,0.86)*radius, STONE if j%2 else ROCK, 6, 3)


static func _crab(m: Shapes, p: Vector3, i: int) -> void:
	var first := m.colors.size()
	m.ball(p + Y * 0.112, Vector3(0.168,0.114,0.137),CRAB,7,4)
	for side in [-1,1]:
		var across: Vector3 = side * X
		for j in 3:
			var toe := p + across * (0.225 + 0.036 * sin(j*2.7)) - Z*0.085*j
			m.rod(p+Y*0.092, toe, 0.036, PEACH, 0.011, 4)
		var hand := p + Y*0.171 + across*0.224 + Z*0.123
		m.rod(p+Y*0.119, hand, 0.024, CRAB, 0.039, 5)
		m.ball(hand,Vector3(0.072,0.081,0.062),PEACH,5,3)
		var eye := p + Y*0.218 + across*0.069 + Z*0.073
		m.ball(eye,Vector3.ONE*0.04,SHELL,5,3)
		m.ball(eye + Z*0.028,Vector3.ONE*0.025,DUSK,5,3)
	for j in range(first, m.colors.size()):
		# Одинаковая фаза у всех лапок. Движение не требует узла на краба.
		m.colors[j].a = 0.62 + 0.28 * (i % 71) / 71.0


static func _tussock(m: Shapes, p: Vector3, i: int, color: Color) -> void:
	for j in 9:
		var dir := X.rotated(Y, i + TAU*j*0.382)
		var side := dir.cross(Y) * 0.064
		var a := p + dir * 0.061 - Y*0.04
		var bend := p + Y*0.21 + dir*0.18
		var tip := p + Y * (0.33 + 0.14*sin(j*4.06)) + dir * (0.27 + 0.09*cos(j))
		var tint := color.lightened(0.04 * (j%5))
		for sign_y in [-1, 1]:
			m.face(a+side,a-side,bend-side*0.66,bend+side*0.66,tint,Y*sign_y)
			var start := m.colors.size()
			m._triangle(bend+side*0.66,bend-side*0.66,tip,tint.lightened(0.12),Y*sign_y)
			for k in range(start, m.colors.size()):
				if m.vertices[k].is_equal_approx(tip):
					m.colors[k].a = 0.14


static func wildflowers(m: Shapes, p: Vector3, i: int, kind: int) -> void:
	if kind == D.DRY:
		_tussock(m, p, i, JADE)
		return
	var petal := Color("f0897e") if i%2 else Color("feebac")
	var n := 4 + i%3
	for j in n:
		var a := X.rotated(Y, i + 2.4*j)
		var q := p + a * (0.11+j*0.045)
		var r := 0.089 + 0.049 * sin(j*5.2)
		var top := q + Y * (0.17 + 0.095*cos(i+j)) + a * 0.083
		var side := a.cross(Y)
		m._triangle(q - side*0.082,q + side*0.082,top,FROND,Y)
		m._triangle(q - side*0.082,q + side*0.082,top,FROND,-Y)
		m.face(top-a*r,top+side*r,top+a*r,top-side*r,petal,Y)
		m._triangle(top-X*r*0.47,top+Y*0.061,top+X*r*0.47+Z*r*0.3,TOP,Y)
