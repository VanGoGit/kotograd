extends RefCounted
## Островные достопримечательности. В каждом участке статичные детали собраны в один меш.
const Shapes = preload("res://scripts/island/shapes.gd")
const Props = preload("res://scripts/island/props.gd")
const FALLS := Rect2i(-7,-20,5,8)
const HILLS := [
	Rect2i(-19,-9,4,4), Rect2i(17,-7,5,3), Rect2i(8,15,4,3),
	Rect2i(-31,-22,5,4), Rect2i(23,-36,6,5), Rect2i(39,-19,5,6),
	Rect2i(42,9,6,4), Rect2i(-46,2,7,5), Rect2i(-18,31,5,6),
	Rect2i(17,30,6,5), Rect2i(-10,-39,6,5)
]
const FOAM := Color("e1fdff")
const CREAM := Color("fff3db")
const WOOD := Color("9d5a39")
const INK := Color("353248")
const ROCKS := [Color("717688"),Color("856b70"),Color("9b8583")]
const GREENS := [Color("367d54"),Color("62af4a"),Color("8ac949")]
var waterfall := ShaderMaterial.new()
var flock: Array[Node3D] = []
var flight_radius: Vector2
var features: Array[Node3D] = []
var bounds: Array[AABB] = []


static func blocked(cell: Vector2i) -> bool:
	if FALLS.has_point(cell):
		return true
	for hill in HILLS:
		if hill.has_point(cell):
			return true
	return false


func build(parent: Node3D, radii: Vector2, blank := false) -> void:
	flight_radius = radii*0.924
	create_gulls(parent)
	if blank:
		return
	build_falls(parent)
	for i in HILLS.size():
		build_hill(parent,HILLS[i],i)
	# Полосатые зонтики вдоль песчаной полосы. У причала оставлен проход катерам.
	var angles := [0.09,0.3,0.87,1.22,1.38,1.76,1.92,2.36,2.71,3.19,3.38,3.92,4.38,4.81,5.43,5.69]
	for i in angles.size():
		var a: float = angles[i]
		var p := Vector3(radii.x*cos(a),0,radii.y*sin(a))*0.958
		beach(parent,p,-PI/2-a+(-0.49 if i%2 else 0.49),i)
	palm_groves(parent,radii)


func palm_groves(parent: Node3D, radii: Vector2) -> void:
	# Небольшие группы вдоль песка. Копии используют один меш, стволы вне зоны стройки.
	var props := Props.new()
	props.palm(3.84)
	for j in 8:
		var a := j*2.4
		var p := Vector3(cos(a)*0.45,0.12,sin(a)*0.45)
		props.m.ball(p,Vector3(0.35,0.47-0.18*(j%2),0.29),GREENS[j%3],7,4)
		props.m.ball(p+Vector3.UP*0.369,Vector3.ONE*0.106,CREAM if j%2 else Color("fa6348"),6,3)
	var sample := props.m.instance(parent)
	for i in 18:
		var angle := (i+0.12*sin(2.4*i))*TAU/18
		for j in 2+(i%3):
			var a := angle+0.047*j
			if sin(a)>0.99:
				continue
			var p := Vector3(radii.x*cos(a),0,radii.y*sin(a))*(0.913+0.043*(j%2))
			var tree := sample.duplicate() as MeshInstance3D
			parent.add_child(tree)
			tree.position = p+Vector3.DOWN*0.22
			tree.rotation.y = a+2.38*j
			var height := 0.76+0.16*((j+i)%4)
			tree.scale = Vector3(1,height,1)
			features.append(tree)
			bounds.append(AABB(p-Vector3(1.02,0,1.02),Vector3(2.04,4.84*height,2.04)))
	sample.queue_free()


func feature(parent: Node3D, area: Rect2i, height: float) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(area.position.x+0.5*(area.size.x-1),0,area.position.y+0.5*(area.size.y-1))
	parent.add_child(root)
	features.append(root)
	var size := Vector3(area.size.x,height,area.size.y)
	bounds.append(AABB(root.position-Vector3(size.x,0,size.z)*0.5,size))
	return root


func set_daylight(dusk: float, focus: Vector3, overview: bool, camera: Camera3D) -> void:
	if waterfall.shader:
		waterfall.set_shader_parameter("evening",dusk)
	# Вблизи выступов камера иногда проходит сквозь скалу за спиной мэра.
	for i in features.size():
		features[i].visible = overview or camera==null or bounds[i].intersects_segment(
			focus+Vector3.UP*0.68,camera.global_position)==null


func build_hill(parent: Node3D, area: Rect2i, index: int) -> void:
	var h := 2.6-(index%3)*0.45+maxi(0,area.size.y-4)*0.85
	var root := feature(parent,area,h+0.6)
	var m := Shapes.new()
	var x := area.size.x*0.49
	var z := area.size.y*0.49
	m.ball(Vector3(0,-0.08,0),Vector3(x,h*0.73,z),GREENS[1],11,6)
	m.ball(Vector3(x*0.23,0,-0.19*z),Vector3(x*0.73,h,z*0.67),GREENS[2],9,6)
	for i in 7:
		var a := i*0.77+index
		var p := Vector3(x*cos(a)*0.72,0.04,z*sin(a)*0.72)
		m.ball(p,Vector3(0.44,0.66+(i%3)*0.26,0.38),ROCKS[i%3],7,4)
		m.ball(p+Vector3(0.19,0.17,0.12),Vector3(0.31,0.41,0.32),GREENS[i%3],7,4)
	if index>=3:
		# Каменные гребни и цветущая агава на новых склонах.
		for i in 4:
			var p := Vector3(x*(i-1.5)*0.33,h*0.59,-z*0.25)
			var peak := h*(0.41+0.13*sin(i*1.83+index))
			m.disk(p.x,p.y,p.z,x*0.265,peak,ROCKS[i%3],x*0.152,6)
			p.y += peak
			for j in 8:
				var tip := p+Vector3(0.37*cos(j*2.4),0.28+0.21*(j%3),0.37*sin(j*2.4))
				m.rod(p,tip,0.134,GREENS[(j+1)%3],0.005,4)
			m.ball(p+Vector3.UP*0.59,Vector3(0.123,0.213,0.123),Color("ff914e"),6,4)
	m.instance(root)


func build_falls(parent: Node3D) -> void:
	var root := feature(parent,FALLS,6.6)
	var m := Shapes.new()
	# Вертикальные базальтовые уступы с шапками мха.
	for i in 5:
		var x := (i-2)*0.85
		var h := 6.14-0.44*absf(x)-0.58*(i%2)
		m.disk(x,-0.16,-2.61,0.852,h,ROCKS[i%3],0.68,7)
		m.disk(x,h-0.17,-2.61,0.71,0.26,GREENS[i%3],0.60,7)
		m.ball(Vector3(x,h+0.095,-2.63),Vector3(0.58,0.34,0.61),GREENS[(i+1)%3],7,4)
	m.box(Vector3(0,2.086,-0.63),Vector3(2.84,4.23,2.28),ROCKS[0])
	m.box(Vector3(0,4.226,-0.66),Vector3(2.21,0.081,2.392),Color("33ced3"))
	for side in [-1,1]:
		for i in 5:
			var x: float = side*(1.71+0.08*cos(4.7*i))
			var z := -1.61+0.81*i
			var h: float = 4.93-0.18*i*i+0.22*sin(3.2*i+side)
			m.disk(x,-0.17,z,0.76,h,ROCKS[i%3],0.572,7)
			m.disk(x,h-0.175,z,0.60,0.165,GREENS[i%3],0.529,7)
			for j in 3:
				var p := Vector3(x+0.17*cos(j*2.1),h,z+0.17*sin(j*2.1))
				m.ball(p,Vector3(0.265,0.211,0.264),GREENS[(j+i)%3],6,4)
				m.ball(p+Vector3.UP*0.19,Vector3.ONE*0.078,Color("ff9763") if i%2 else CREAM,6,4)
	# Водосборный пруд, кувшинки, галька и брызги на кромке.
	m.ball(Vector3(0,0.04,2.33),Vector3(2.16,0.114,1.544),Color("48c9c4"),20,6)
	m.ball(Vector3(0,0.077,2.12),Vector3(1.717,0.086,1.196),Color("20a9c2"),18,6)
	for i in 17:
		var a := PI*i/16
		var p := Vector3(2.085*cos(a),0.018,2.33+1.462*sin(a))
		m.ball(p,Vector3(0.29,0.239+0.108*(i%2),0.225),ROCKS[(i+1)%3],7,4)
	for i in 6:
		var a := i*0.464+0.38
		var p := Vector3(1.67*cos(a),0.158,2.31+sin(a))
		m.disk(p.x,p.y,p.z,0.143+0.068*(i%2),0.028,GREENS[(i+1)%3],-1,8)
		if i%2:
			for j in 5:
				m.ball(p+Vector3(0.067*cos(j*1.25),0.064,0.067*sin(j*1.25)),
					Vector3(0.066,0.087,0.066),Color("ffb9cf"),5,4)
	m.instance(root)
	# У кромки поток летит горизонтально, затем набирает скорость под действием тяжести.
	var water := Shapes.new()
	var tint := Color("58dcea")
	var prev := Vector3.ZERO
	var width := Vector3.ZERO
	for j in 19:
		var t := j/18.0
		var center := Vector3(0,4.28-4.19*t*t,0.47+1.27*t)
		var edge := Vector3.RIGHT*(0.934-0.086*sin(t*PI))
		if j>0:
			water.face(prev-width,prev+width,center+edge,center-edge,tint,Vector3(0,1,1))
		prev = center
		width = edge
	for i in 23:
		var p := Vector3(sin(i*2.4)*1.02,0.21,1.83+0.383*cos(i*2.4))
		water.ball(p,Vector3(0.243,0.19,0.224),FOAM,7,5)
	waterfall.shader = preload("res://scripts/island/scenery_water.gdshader")
	water.instance(root,waterfall).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func beach(parent: Node3D, location: Vector3, yaw: float, index: int) -> void:
	var m := Shapes.new()
	var tint: Color = [Color("ef574b"),Color("1597a8"),Color("ffb328"),Color("d8548a")][index%4]
	var top := Vector3(0.65,1.985,-0.23)
	m.rod(top-Vector3.UP*2.35,top,0.042,WOOD)
	m.ball(top+Vector3.UP*0.037,Vector3.ONE*0.074,CREAM,7,4)
	for i in 12:
		var color := CREAM if i%2 else tint
		var d0 := Vector3(cos(i*PI/6),0,sin(i*PI/6))
		var d1 := d0.rotated(Vector3.UP,-PI/6)
		var a := top+d0*0.664-Vector3.UP*0.13
		var b := top+d1*0.664-Vector3.UP*0.13
		var c := top+d1*1.145-Vector3.UP*0.42
		var d := top+d0*1.145-Vector3.UP*0.42
		for normal in [Vector3.UP,Vector3.DOWN]:
			m._triangle(top,a,b,color,normal)
			m.face(a,b,c,d,color,normal)
		var tip := 0.5*(c+d)-Vector3.UP*0.136
		m._triangle(c,d,tip,color,d0+d1)
		m._triangle(c,d,tip,color,-d0-d1)
	# Шезлонг над слегка наклонным песком.
	m.frame.origin = Vector3(-0.31,0,0)
	var slope := Basis(Vector3.RIGHT,1.083)
	for i in 7:
		var x := (i-3)*0.111
		m.box(Vector3(x,0.126,0.265),Vector3(0.113,0.067,1.175),tint if i%2 else CREAM)
		m.box(Vector3(x,0.522,-0.524),Vector3(0.113,0.067,0.922),tint if i%2 else CREAM,slope)
	for s in [-1,1]:
		m.rod(Vector3(s*0.396,-0.296,-0.571),Vector3(s*0.396,0.148,0.629),0.041,WOOD)
		m.rod(Vector3(s*0.396,-0.296,0.67),Vector3(s*0.396,0.89,-0.748),0.041,WOOD)
		m.rod(Vector3(s*0.396,0.138,-0.315),Vector3(s*0.396,0.138,0.845),0.038,WOOD)
	# Кот в солнцезащитных очках.
	var fur: Color = [Color("ee9b51"),Color("a7a5b8"),CREAM][index%3]
	m.ball(Vector3(0,0.369,0.032),Vector3(0.227,0.283,0.232),tint)
	for s in [-1,1]:
		m.rod(Vector3(s*0.196,0.502,-0.113),Vector3(s*0.259,0.349,0.281),0.075,fur)
		m.ball(Vector3(s*0.259,0.349,0.281),Vector3.ONE*0.084,CREAM,6,4)
		m.rod(Vector3(s*0.137,0.284,0.17),Vector3(s*0.138,0.242,0.461),0.099,fur)
		m.ball(Vector3(s*0.138,0.256,0.483),Vector3(0.107,0.14,0.106),CREAM,8,4)
	m.frame = Transform3D(Basis(Vector3.RIGHT,-0.41),Vector3(-0.31,0.746,-0.169))
	m.ball(Vector3.ZERO,Vector3(0.381,0.329,0.349),fur,12,8)
	for s in [-1,1]:
		m.rod(Vector3(s*0.193,0.211,0),Vector3(s*0.316,0.449,0),0.164,fur,0.005,5)
		m.ball(Vector3(s*0.07,-0.098,0.322),Vector3(0.109,0.078,0.041),CREAM)
		m.ball(Vector3(s*0.151,0.025,0.312),Vector3(0.138,0.112,0.045),INK)
		m.rod(Vector3(s*0.14,0.08,0.357),Vector3(s*0.185,0.04,0.358),0.01,FOAM,-1,5)
	m.box(Vector3(0,0.051,0.337),Vector3(0.115,0.03,0.026),INK)
	m.ball(Vector3(0,-0.052,0.356),Vector3(0.045,0.027,0.025),Color("7d4043"),7,4)
	# Кокос с трубочкой и полосатый пляжный мяч.
	m.frame = Transform3D.IDENTITY
	m.ball(Vector3(0.661,-0.071,0.517),Vector3(0.191,0.206,0.19),WOOD,8,5)
	m.disk(0.661,0.089,0.517,0.133,0.038,CREAM)
	m.rod(Vector3(0.653,0.117,0.526),Vector3(0.767,0.339,0.532),0.016,tint)
	m.ball(Vector3(-1.111,0.103,0.251),Vector3.ONE*0.272,CREAM)
	m.ball(Vector3(-1.111,0.103,0.251),Vector3(0.227,0.284,0.284),tint)
	m.ball(Vector3(-1.111,0.103,0.251),Vector3(0.126,0.293,0.292),CREAM)
	var cabana := m.instance(parent)
	cabana.position = location
	cabana.rotation.y = yaw


func create_gulls(parent: Node3D) -> void:
	var gull := Node3D.new()
	parent.add_child(gull)
	var body := Shapes.new()
	body.ball(Vector3.ZERO,Vector3(0.114,0.106,0.301),CREAM,7,4)
	body.ball(Vector3(0,0.058,0.226),Vector3.ONE*0.103,Color.WHITE,7,4)
	body.rod(Vector3(0,0.059,0.294),Vector3(0,0.052,0.458),0.052,Color("ffab27"),0.009,5)
	body.instance(gull).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for s in [-1,1]:
		var wing := Shapes.new()
		var base := Vector3(s*0.071,0,-0.14)
		var elbow := Vector3(s*0.446,0.166,-0.125)
		var end := Vector3(s*0.761,0.041,-0.224)
		for n in [Vector3.UP,Vector3.DOWN]:
			wing.face(base,base+Vector3.BACK*0.278,elbow+Vector3.BACK*0.198,elbow,Color.WHITE,n)
			wing._triangle(elbow,elbow+Vector3.BACK*0.198,end,INK,n)
		wing.instance(gull).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flock.append(gull)
	for i in 5:
		var copy := gull.duplicate() as Node3D
		parent.add_child(copy)
		flock.append(copy)


func animate(time: float) -> void:
	for i in flock.size():
		var gull := flock[i]
		var phase := time*(0.146 if i<3 else 0.092)+i*0.089+(PI if i>=3 else 0.0)
		var glide := sin(phase*3.0+0.193*i)
		var drift := 1.0+0.028*(i%3)+0.124*glide
		var orbit := flight_radius*drift*(0.5 if i<3 else 1.0)
		gull.position = Vector3(orbit.x*sin(phase),6.9+glide*2.04+0.37*(i%3),orbit.y*cos(phase))
		gull.rotation = Vector3(-0.139*cos(phase*3.0),phase+PI/2,-0.148)
		var wing := 0.47*sin(time*6.8+i*0.74)*maxf(0,glide)+0.071
		gull.get_child(1).rotation.z = -wing
		gull.get_child(2).rotation.z = wing
