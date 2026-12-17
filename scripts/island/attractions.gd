extends RefCounted
## Каждый объект собран в один меш с отдельным слоем для вечерней подсветки.
## Фасады смотрят вдоль +Z. Продольная ось дороги или рельсов совпадает с Z.
const Props = preload("res://scripts/island/props.gd")
const Shapes = Props.Shapes
const IVORY := Props.CREAM
const BRICK := Props.CORAL
const TEAL := Props.JADE
const AMBER := Props.SUN
const INK := Props.INK
const OAK := Props.WOOD
const BARK := Props.BARK
const LEAF := Props.LEAF
const AQUA := Color("40cdcb")
const PINK := Color("ff6999")
const IRIS := Color("9274d5")
const SKY := Color("7edcf8")
const BLUE := Color("3268ae")
const LIME := Color("a4cf4c")
const DENIM := Color("415581")
const SAND := Color("ffdb91")
const HONEY := Color("d98b4a")
const STEEL := Color("8ba3bc")
const PEARL := Color("e6e9fb")
const WHEEL := Vector3(0,1.88,-0.43)


static func draw(s: Props, kind: String, style: int) -> void:
	var model := Model.new(s)
	match kind:
		"highway","path","blvd","pawtile","flamingotile","parking","rail","crossing":
			model.paving(kind)
		"garage": model.garage()
		"platform": model.platform()
		"station": model.station()
		"airport": model.airport()
		"umbrella","domino": model.beach(kind=="domino",style)
		"cushion": model.cushion(style)
		"cattree": model.cat_tree()
		"playground": model.playground()
		"surf": model.surf()
		"boatdock","marina": model.port(kind=="marina")
		"skatepark": model.ramps()
		"tennis","volleyball": model.court(kind=="tennis")
		"arcade","bowling","nightclub": model.nightlife(kind)
		"aquarium": model.aquarium()
		"zoo": model.zoo()
		"museum": model.museum()
		"gallery": model.gallery()
		"jacaranda": model.jacaranda(style)
		"statue": model.statue()
		"billboard": model.billboard()
		"watertower": model.water_tower()
		"sign": model.kotowood()
		"urban_light": model.lights()
		"pier_wheel": model.pier()
		"bowl": model.bowl()
		"observatory": model.observatory()
		"chinese": model.palace()
		"concert": model.concert()
		"capitol": model.capitol()
		"stadium": model.stadium()
		"getty": model.getty()
		"tower": model.tower()


static func track(s: Props, mask: int, crossing := false) -> void:
	# Биты 1, 2, 4, 8 соответствуют соседям +Z, +X, -Z, -X.
	if mask in [0,1,2,4,5,8,10]:
		var saved := s.m.frame
		if mask in [2,8,10]:
			s.m.frame *= Transform3D(Basis(Vector3.UP,PI/2),Vector3.ZERO)
		draw(s,"crossing" if crossing else "rail",0)
		s.m.frame = saved
		return
	var frame := s.m.frame
	s.m.box(Vector3(0,0.025,0),Vector3(1,0.05,1),HONEY if crossing else STEEL)
	for i in 4:
		if (mask & (1<<i))==0:
			continue
		s.m.frame = frame * Transform3D(Basis(Vector3.UP,PI*i/2),Vector3.ZERO)
		s.m.box(Vector3(0,0.067,0.439),Vector3(0.843,0.032,0.116),BARK)
		if i<2 and (mask & (1<<(i+2)))!=0:
			for side in [-1,1]:
				s.m.box(Vector3(side*0.273,0.102+i*0.001,0),Vector3(0.065,0.041,1),PEARL)
		if mask==15 or (mask & (1<<((i+1)%4)))==0:
			continue
		# Внутренняя и наружная дуги изгибаются вокруг одного угла клетки.
		var center := Vector3(0.5,0.096+i*0.001,0.5)
		for j in 6:
			var a := PI*(j+0.5)/12
			var rot := Basis(Vector3.UP,-a)
			for r in [0.227,0.773]:
				s.m.box(center-rot.x*r,Vector3(0.065,0.047,r*0.262+0.012),PEARL,rot)
			if j in [1,3]:
				s.m.box(center-rot.x*0.5-Vector3.UP*0.032,Vector3(0.811,0.028,0.088),BARK,rot)
	s.m.frame = frame


static func add_wheel(root: Node3D, glow: StandardMaterial3D) -> Node3D:
	# Обод, лучи и круглые капсулы с иллюминаторами вращаются одним узлом.
	var pivot := Node3D.new()
	root.add_child(pivot)
	pivot.position = WHEEL
	var frame := Props.new()
	var m := frame.m
	for i in 12:
		var ray := Vector3.UP.rotated(Vector3.BACK,TAU*i/12)
		var next := ray.rotated(Vector3.BACK,TAU/12)
		var tint: Color = [BRICK,AMBER,TEAL,IRIS][i%4]
		m.rod(Vector3.ZERO,ray*1.17,0.038,IVORY,-1,5)
		m.rod(ray*1.13,next*1.13,0.056,BRICK,-1,6)
		m.rod(ray*0.91,next*0.91,0.028,AMBER,-1,4)
		var hub := ray*1.23
		m.rod(hub-Vector3.BACK*0.19,hub+Vector3.BACK*0.19,0.21,tint,-1,10)
		frame.lamps.rod(hub-Vector3.BACK*0.195,hub+Vector3.BACK*0.195,0.135,Color.WHITE,-1,8)
		frame.lamps.ball(next.lerp(ray,0.5)*1.13,Vector3.ONE*0.065,Color.WHITE,5,3)
	m.rod(Vector3.FORWARD*0.21,Vector3.BACK*0.21,0.31,TEAL,-1,12)
	frame.finish(pivot,glow)
	return pivot


class Model:
	var props: Props
	var m: Shapes
	var lights_mesh: Shapes

	func _init(s: Props) -> void:
		props = s
		m = s.m
		lights_mesh = s.lamps

	func box(x: float, y: float, z: float, w: float, h: float, d: float, color: Color, basis := Basis.IDENTITY) -> void:
		m.box(Vector3(x,y,z),Vector3(w,h,d),color,basis)

	func glow(x: float, y: float, z: float, w: float, h: float, d: float) -> void:
		lights_mesh.box(Vector3(x,y,z),Vector3(w,h,d),Color.WHITE)

	func oval(x: float, y: float, z: float, rx: float, ry: float, rz: float, color: Color) -> void:
		m.ball(Vector3(x,y,z),Vector3(rx,ry,rz),color,8,4)

	func badge(x: float, y: float, z: float, r: float, color: Color) -> void:
		m.rod(Vector3(x,y,z-0.032),Vector3(x,y,z),r,color,-1,10)

	func entrance(z: float, color: Color, x := 0.0) -> void:
		box(x,0.68,z,0.88,1.36,0.11,IVORY)
		box(x,0.64,z+0.057,0.73,1.28,0.066,color)
		for side in [-1,1]:
			glow(x+side*0.172,0.88,z+0.094,0.272,0.59,0.023)
			box(x+side*0.074,0.49,z+0.112,0.046,0.19,0.05,AMBER)
		box(x,0.065,z+0.12,1.02,0.13,0.30,IVORY)

	func pennant(x: float, y: float, z: float, color: Color) -> void:
		m.disk(x,y,z,0.023,0.82,INK,-1,5)
		box(x+0.218,y+0.64,z,0.44,0.256,0.036,color)
		box(x+0.218,y+0.64,z,0.44,0.043,0.044,IVORY)
		oval(x,y+0.853,z,0.065,0.065,0.065,AMBER)

	func fish(x: float, y: float, z: float, r: float, color: Color) -> void:
		oval(x,y,z,r*0.64,r*0.36,r*0.17,color)
		m.rod(Vector3(x-r,y,z),Vector3(x-0.42*r,y,z),r*0.36,color,0,4)
		oval(x+r*0.33,y+r*0.06,z+r*0.14,r*0.067,r*0.067,r*0.05,INK)

	func paw_tile(x: float, y: float, z: float, r: float, color: Color) -> void:
		m.disk(x,y,z,r,0.008,color,-1,9)
		for i in 4:
			var a := (i-1.5)*0.74
			m.disk(x+sin(a)*1.72*r,y,z-cos(a)*1.72*r,0.44*r,0.008,color,-1,7)

	func paving(kind: String) -> void:
		var base = {"path":OAK,"blvd":INK,"pawtile":IVORY,"flamingotile":IVORY,
			"rail":STEEL,"crossing":HONEY}.get(kind,Color("595a71"))
		box(0,0.025,0,1,0.05,1,base)
		match kind:
			"highway":
				for side in [-1,1]:
					box(side*0.022,0.053,0,0.024,0.006,1,AMBER)
					box(side*0.245,0.053,0,0.018,0.006,0.55,IVORY)
					box(side*0.48,0.053,0,0.024,0.006,1,IVORY)
			"path":
				for i in 4:
					box(0,0.055,(i-1.5)*0.25,0.974,0.01,0.228,Color("edbc89") if i%2 else SAND)
			"blvd":
				# Два вложенных контура, латунная кайма и медальон.
				for i in 10:
					var a := Vector3.FORWARD.rotated(Vector3.UP,TAU*i/10)*(0.44 if i%2==0 else 0.196)
					var b := Vector3.FORWARD.rotated(Vector3.UP,TAU*(i+1)/10)*(0.196 if i%2==0 else 0.44)
					for j in 2:
						var p := Vector3.UP*(0.052+j*0.003)
						var k := 1.0-j*0.128
						m._triangle(p,p+a*k,p+b*k,AMBER if j==0 else PINK,Vector3.UP)
				m.disk(0,0.055,0,0.097,0.006,AMBER)
			"pawtile":
				box(0,0.053,0,0.91,0.006,0.91,Color("d4a897"))
				for side in [-1,1]:
					paw_tile(0.219*side,0.056,0.09+0.075*side,0.097,BARK)
				box(0,0.06,0.367,0.53,0.008,0.064,IVORY)
			"flamingotile":
				box(0,0.053,0,0.944,0.006,0.944,AQUA)
				for side in [-1,1]:
					box(side*0.053,0.058,0.208,0.025,0.006,0.32,BRICK)
				oval(0.021,0.058,0.045,0.25,0.01,0.117,PINK)
				box(0.192,0.059,-0.109,0.083,0.009,0.316,PINK)
				m.disk(0.125,0.057,-0.269,0.107,0.011,PINK,-1,9)
				box(0.012,0.061,-0.258,0.103,0.009,0.062,INK)
				m.disk(0.103,0.068,-0.295,0.019,0.004,INK,-1,5)
			"parking":
				for side in [-1,1]:
					box(side*0.456,0.054,0,0.032,0.008,0.99,IVORY)
				box(0,0.054,-0.439,0.90,0.008,0.04,IVORY)
				box(0,0.054,0,0.53,0.008,0.62,BLUE)
				box(-0.109,0.061,0,0.068,0.007,0.404,IVORY)
				for z in [-0.168,0.024]:
					box(0,0.061,z,0.248,0.007,0.068,IVORY)
				box(0.094,0.061,-0.072,0.066,0.007,0.162,IVORY)
			"rail","crossing":
				for i in 4:
					box(0,0.066,(i-1.5)*0.25,0.84,0.032,0.134,BARK)
				for side in [-1,1]:
					box(0.273*side,0.09,0,0.065,0.046,1,INK)
					box(0.273*side,0.117,0,0.055,0.011,1,PEARL)
				if kind=="crossing":
					for x in [-0.416,0.416,0.0]:
						box(x,0.092,0,0.165 if x else 0.412,0.056,0.96,HONEY)
					box(0.408,0.487,-0.261,0.076,0.80,0.076,INK)
					for side in [-1,1]:
						box(0.408,0.886,-0.261,0.065,0.074,0.52,IVORY if side==1 else BRICK,Basis(Vector3.RIGHT,side*0.65))

	func garage() -> void:
		for y in [0.09,1.04,1.99,2.94]:
			box(0,y,0,2.85,0.18,2.67,PEARL)
			box(0,y,1.338,2.85,0.098,0.024,BLUE)
		for side in [-1,1]:
			for z in [-1.12,0,1.12]:
				box(1.238*side,1.5,z,0.208,3,0.21,STEEL)
			box(0.48*side,1.5,1.156,0.116,3,0.15,AMBER)
		for i in 5:
			var x := (-0.84 if i%2 else 0.84)
			var y := 0.18+floorf(i*0.5)*0.95
			box(x,y+0.214,0.249,0.596,0.256,1.193,[TEAL,IRIS,BRICK,AMBER,PINK][i])
			box(x,y+0.437,0.13,0.525,0.221,0.648,INK)
			for side in [-1,1]:
				glow(x+side*0.184,y+0.23,0.854,0.115,0.075,0.026)
				box(x+side*0.21,y+0.066,0.601,0.125,0.15,0.235,INK)
		box(0,2.67,1.38,0.728,0.756,0.087,BLUE)
		box(-0.135,2.671,1.43,0.091,0.537,0.036,IVORY)
		badge(0,2.765,1.46,0.19,IVORY)
		badge(0,2.765,1.469,0.104,BLUE)

	func platform() -> void:
		box(0,0.097,0,0.993,0.194,0.986,IVORY)
		box(0,0.203,0.397,0.956,0.022,0.067,AMBER)
		for side in [-1,1]:
			box(side*0.372,0.814,-0.29,0.074,1.38,0.075,TEAL)
		box(0,1.512,0,0.99,0.094,0.944,TEAL,Basis(Vector3.RIGHT,0.13))
		box(0,1.157,-0.295,0.692,0.42,0.065,INK)
		for j in 3:
			glow(-0.06,1.275-0.109*j,-0.25,0.462-j*0.046,0.043,0.031)
		box(0,0.48,-0.217,0.756,0.067,0.321,HONEY)

	func station() -> void:
		box(0,0.922,-0.12,2.69,1.844,1.92,Color("f2dcc0"))
		for side in [-1,1]:
			box(0,2.04,-0.12+0.56*side,2.84,0.153,1.225,BRICK,Basis(Vector3.RIGHT,side*0.391))
			m._triangle(Vector3(side*1.345,1.835,-1.167),Vector3(side*1.345,1.835,0.927),
				Vector3(side*1.345,2.268,-0.12),IVORY,Vector3.RIGHT*side)
			props.window(0.894*side,0.992,0.859,0.45,0.88,OAK)
			glow(1.353*side,0.943,-0.29,0.043,0.80,1.038)
			box(1.238*side,0.751,1.329,0.111,1.50,0.11,OAK)
		box(0,1.568,1.11,2.846,0.119,0.688,TEAL,Basis(Vector3.RIGHT,0.162))
		entrance(0.86,OAK)
		box(-0.603,2.48,-0.02,0.96,2.266,0.955,IVORY)
		box(-0.603,3.588,-0.02,1.11,0.116,1.117,OAK)
		m.disk(-0.603,3.64,-0.02,0.78,0.66,BRICK,0,4)
		badge(-0.603,3.07,0.49,0.397,INK)
		badge(-0.603,3.07,0.498,0.339,IVORY)
		for end in [Vector3(-0.603,3.352,0.524),Vector3(-0.418,3.009,0.524)]:
			m.rod(Vector3(-0.603,3.07,0.524),end,0.025,INK,-1,4)

	func airport() -> void:
		box(0,0.048,0,2.897,0.096,2.843,STEEL)
		box(0,0.75,-0.658,2.706,1.404,1.26,PEARL)
		glow(0,1.033,-0.643,2.725,0.578,1.264)
		box(0,1.48,-0.601,2.88,0.135,1.602,BLUE)
		entrance(0.011,BLUE)
		m.disk(0.70,1.528,-0.615,0.295,1.489,IVORY,0.235)
		m.disk(0.70,2.862,-0.615,0.322,0.25,BLUE,0.57)
		lights_mesh.disk(0.70,3.11,-0.615,0.481,0.414,Color.WHITE,0.54)
		m.disk(0.70,3.53,-0.615,0.586,0.131,BLUE,0.398)
		m.disk(0.70,3.654,-0.615,0.033,0.565,INK,-1,6)
		oval(0.70,4.223,-0.615,0.071,0.071,0.071,BRICK)
		box(0,0.112,0.889,2.891,0.029,0.972,INK)
		for i in 8:
			box(0.356*(i-3.5),0.131,0.88,0.196,0.012,0.042,IVORY)
		# Эмблема на крыше, полоса остаётся свободна для рейсов.
		m.disk(-0.61,1.544,-0.431,0.052,0.381,INK,-1,6)
		oval(-0.61,1.944,-0.431,0.671,0.151,0.147,IVORY)
		box(-0.67,1.92,-0.431,0.262,0.067,1.029,PEARL)
		box(-1.144,2.117,-0.431,0.194,0.378,0.076,BRICK,Basis(Vector3.BACK,0.441))
		box(-1.144,1.975,-0.431,0.163,0.064,0.487,BRICK)
		for side in [-1,1]:
			oval(-0.53,1.856,-0.431+0.323*side,0.171,0.088,0.088,BLUE)
			box(-0.427,1.992,-0.431+0.118*side,0.424,0.053,0.036,BLUE)

	func beach(domino: bool, style: int) -> void:
		var tint: Color = [BRICK,AQUA,PINK,AMBER][posmod(style,4)]
		var apex := Vector3(0,1.836 if domino else 1.48,0.0 if domino else -0.056)
		m.disk(0,0,apex.z,0.034,apex.y+0.03,BARK,-1,6)
		for i in 12:
			var radius := 0.468 if domino else 0.409
			var a := apex+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12)*radius-Vector3.UP*0.244
			var b := apex+Vector3.RIGHT.rotated(Vector3.UP,(i+1)*TAU/12)*radius-Vector3.UP*0.244
			var paint := tint if i%2 else IVORY
			for side in [-1,1]:
				m._triangle(apex,a,b,paint,Vector3.UP*side)
			m.rod(a,b,0.031,paint,-1,5)
		if not domino:
			box(0,0.028,0.23,0.862,0.056,0.402,tint)
			for side in [-1,1]:
				box(0.329*side,0.062,0.23,0.077,0.013,0.402,IVORY)
			return
		m.disk(0,0.584,0,0.318,0.082,OAK)
		m.disk(0,0.666,0,0.286,0.008,TEAL)
		for side in [-1,1]:
			box(0.395*side,0.228,0,0.181,0.456,0.279,HONEY)
			box(0.469*side,0.605,0,0.05,0.357,0.279,OAK)
			for j in 3:
				var x := 0.097*(j-1)
				box(x,0.687,side*0.142,0.083,0.026,0.04,IVORY)
				m.disk(x+0.021,0.70,side*0.142,0.011,0.005,INK,-1,4)

	func cushion(style: int) -> void:
		var tint: Color = [PINK,IRIS,AQUA,BRICK][posmod(style,4)]
		oval(0,0.137,0,0.487,0.172,0.45,tint)
		oval(0,0.158,0,0.492,0.036,0.455,IVORY)
		oval(0,0.224,0,0.376,0.119,0.336,IVORY)
		for side in [-1,1]:
			oval(side*0.191,0.228,-0.273,0.174,0.186,0.116,tint)
			oval(side*0.191,0.244,-0.216,0.114,0.128,0.099,SAND)
		oval(0,0.337,0,0.063,0.026,0.062,tint)

	func cat_tree() -> void:
		m.disk(0,0,0,0.484,0.127,IRIS)
		m.disk(0,0.12,0,0.097,1.95,HONEY,-1,7)
		for i in 4:
			var x := 0.165 if i%2 else -0.165
			m.disk(x,0.466+i*0.504,0,0.316,0.097,IRIS)
			m.disk(x,0.559+i*0.504,0,0.314,0.039,SAND)
		box(-0.027,1.26,0,0.624,0.537,0.62,IVORY)
		badge(-0.027,1.251,0.328,0.199,BARK)
		m.disk(0.349,1.632,0,0.012,0.393,BARK,-1,4)
		oval(0.349,1.617,0,0.084,0.084,0.084,PINK)

	func playground() -> void:
		box(0,0.048,0,2.898,0.096,2.854,HONEY)
		box(0,0.097,0,2.72,0.026,2.679,SAND)
		for side in [-1,1]:
			for z in [-1,1]:
				m.rod(Vector3(-0.739+side*0.533,0.104,-0.45+z*0.705),
					Vector3(-0.739+side*0.533,1.867,-0.45),0.068,TEAL,-1,6)
			m.rod(Vector3(-0.739+side*0.273,0.558,-0.45),
				Vector3(-0.739+side*0.273,1.873,-0.45),0.015,BARK,-1,4)
		box(-0.739,1.892,-0.45,1.276,0.126,0.119,BRICK)
		box(-0.739,0.551,-0.45,0.665,0.077,0.357,BRICK)
		box(0.687,1.433,-0.617,0.867,0.092,0.823,AMBER)
		for side in [-1,1]:
			for z in [-1,1]:
				box(0.687+side*0.358,1.188,-0.617+z*0.327,0.066,2.241,0.067,TEAL)
			box(0.687+side*0.333,0.874,0.471,0.069,0.187,2.061,BRICK,Basis(Vector3.RIGHT,0.722))
		box(0.687,0.803,0.471,0.662,0.076,2.061,AMBER,Basis(Vector3.RIGHT,0.722))
		m.disk(0.687,2.243,-0.617,0.681,0.624,BRICK,0,8)
		for j in 4:
			box(0.687,0.291+j*0.276,-0.972,0.713,0.089,0.112,HONEY)
		oval(-0.76,0.297,0.851,0.187,0.187,0.187,BRICK)

	func surf() -> void:
		box(0,0.17,0,2.827,0.34,2.198,HONEY)
		box(0,1.074,-0.291,2.51,1.495,1.581,AQUA)
		for j in 6:
			box(0,0.469+0.235*j,-0.291,2.548,0.034,1.608,TEAL)
		for side in [-1,1]:
			box(0.703*side,2.087,-0.217,1.543,0.181,2.24,HONEY,Basis(Vector3.BACK,-side*0.361))
			var wall: float = -0.291+side*0.79
			m._triangle(Vector3(-1.251,1.818,wall),Vector3(1.251,1.818,wall),
				Vector3(0,2.355,wall),AQUA,Vector3.BACK*side)
			props.window(0.842*side,1.123,0.494,0.487,0.54,IVORY)
			for j in 2:
				var x: float = side*(0.714+0.441*j)
				var z := 0.952+j*0.212
				var y := 1.18-j*0.175
				oval(x,y,z,0.19,y-0.27,0.082,[PINK,AMBER,BRICK,BLUE][j+(2 if side==1 else 0)])
				box(x,y,z+0.074,0.05,1.324-j*0.296,0.018,IVORY)
		entrance(0.55,BRICK)
		pennant(0,2.421,-0.56,PINK)
		badge(0,1.968,0.526,0.345,TEAL)
		fish(0.031,1.974,0.571,0.306,IVORY)

	func port(marina: bool) -> void:
		box(0,0.053,0,2.885,0.108,2.82,AQUA)
		for i in 11:
			box(0,0.191,0.399+0.09*i,2.88,0.163,0.081,HONEY)
			box(-0.694,0.183,-1.293+0.16*i,1.182,0.152,0.145,HONEY)
		for x in [-1.22,-0.15,1.219]:
			for z in [0.427,1.271]:
				m.disk(x,0,z,0.089,0.626,BARK,-1,7)
				m.disk(x,0.598,z,0.096,0.066,IVORY,-1,7)
		if marina:
			box(-0.696,0.944,-0.406,1.297,1.521,1.57,IVORY)
			glow(-0.696,1.13,-0.406,1.31,0.696,1.591)
			box(-0.696,1.744,-0.406,1.536,0.162,1.826,BLUE)
			entrance(0.399,BLUE,-0.696)
			pennant(-0.696,1.809,-0.581,BRICK)
		else:
			box(-0.687,0.465,-0.56,0.821,0.434,0.624,OAK)
			box(-0.687,0.688,-0.56,0.872,0.057,0.674,SAND)
			pennant(-0.284,0.253,-1.093,AMBER)
			badge(-0.687,0.482,-0.225,0.184,BRICK)
			badge(-0.687,0.482,-0.215,0.09,IVORY)
		# Лодка в отдельной бухте возле настила.
		oval(0.695,0.292,-0.533,0.434,0.211,0.862,IVORY)
		oval(0.695,0.318,-0.533,0.439,0.079,0.863,BLUE if marina else BRICK)
		box(0.695,0.541,-0.618,0.583,0.205,0.592,IVORY)
		if marina:
			m.disk(0.695,0.61,-0.58,0.031,1.854,INK,-1,5)
			for side in [-1,1]:
				for facing in [-1,1]:
					m._triangle(Vector3(0.69,2.362,-0.58),Vector3(0.69,0.711,-0.58),
						Vector3(0.69+side*0.691,0.754,-0.58+side*0.281),IVORY if side==1 else AMBER,Vector3.BACK*facing)
		else:
			box(0.695,0.723,-0.401,0.602,0.26,0.07,SKY,Basis(Vector3.RIGHT,0.311))
			box(0.695,0.449,-1.267,0.285,0.46,0.257,INK)

	func ramps() -> void:
		box(0,0.065,0,2.9,0.13,2.896,Color("c9c4d6"))
		for side in [-1,1]:
			var last := Vector3(side*0.281,0.137,-0.522)
			for j in 6:
				var a := (j+1)*PI/12
				var p := Vector3(side*(0.281+sin(a)),1.137-cos(a),-0.522)
				var dz := Vector3.BACK*0.866
				m.face(last-dz,p-dz,p+dz,last+dz,STEEL.lightened(j*0.058),Vector3.UP)
				for edge in [-1,1]:
					var b: Vector3 = last+dz*edge
					var c: Vector3 = p+dz*edge
					m.face(b,c,Vector3(c.x,0,c.z),Vector3(b.x,0,b.z),IRIS,Vector3.BACK*edge)
				last = p
			box(side*1.345,0.571,-0.522,0.13,1.142,1.735,TEAL)
			box(side*1.279,1.143,-0.522,0.081,0.061,1.772,BRICK)
			box(side*0.535,0.321,0.889,0.061,0.399,0.07,INK)
		box(0,0.524,0.889,1.718,0.082,0.093,AMBER)

	func court(tennis: bool) -> void:
		var paint := IVORY if tennis else BRICK
		box(0,0.063,0,2.914,0.127,2.799,TEAL if tennis else SAND)
		for side in [-1,1]:
			box(1.307*side,0.133,0,0.04,0.012,2.08,paint)
			box(0,0.133,1.024*side,2.618,0.012,0.04,paint)
			if tennis:
				box(0.792*side,0.133,0,0.029,0.012,1.598,paint)
				box(0,0.133,0.784*side,2.618,0.012,0.031,paint)
		if tennis:
			box(0,0.134,0,1.603,0.013,0.032,IVORY)
		var y := 0.697 if tennis else 1.611
		for side in [-1,1]:
			box(0,y*0.501,side*1.146,0.071,y+0.033,0.075,INK if tennis else BLUE)
		for i in 6:
			box(0,y-0.096*i,0,0.021,0.041 if i==0 else 0.013,2.275,IVORY)
		for j in 16:
			box(0,y-0.237,(j-7.5)*0.141,0.016,0.483,0.015,IVORY)
		var r := 0.077 if tennis else 0.153
		oval(0.644,r+0.138,0.473,r,r,r,LIME if tennis else BLUE)
		if not tennis:
			oval(0.644,r+0.138,0.473,r+0.004,r*0.558,r+0.004,AMBER)

	func nightlife(kind: String) -> void:
		var color: Color = {"bowling":BRICK,"arcade":IRIS,"nightclub":PINK}[kind]
		box(0,1.033,-0.146,2.574,2.066,2.34,IVORY if kind=="bowling" else INK)
		box(0,1.652,-0.037,2.766,0.327,2.709,color)
		box(0,1.648,-0.037,2.784,0.057,2.724,IVORY)
		box(0,2.102,-0.135,2.669,0.149,2.498,color)
		for side in [-1,1]:
			var x: float = side*0.874
			box(x,0.862,1.045,0.544,1.001,0.126,DENIM)
			for j in 5:
				glow(x+0.092*(j-2),0.797,1.117,0.058,0.392+0.179*sin(j*4.697),0.061)
			for i in 5:
				badge(0.263*side*(i+1),1.953,1.071,0.059,AMBER)
				var z := 0.661-0.412*i
				match kind:
					"arcade":
						for j in 2:
							box(side*1.291,0.543+j*0.387,z,0.038,0.346,0.329,[PINK,IRIS,AQUA][(i+j)%3])
					"bowling":
						box(side*1.299,0.486,z,0.062,0.669,0.3,BRICK)
						glow(side*1.299,1.091,z,0.063,0.391,0.301)
					"nightclub":
						box(side*1.299,0.651,z,0.061,0.933,0.245,IRIS)
						glow(side*1.334,0.257+0.088*((i*3)%5),z,0.027,0.17+0.176*((i*3)%5),0.237)
		entrance(1.056,color)
		match kind:
			"bowling":
				for i in 3:
					var x := 0.57*(i-1)
					var z := 0.346 if i==1 else -0.212
					oval(x,2.551,z,0.264,0.534,0.267,IVORY)
					m.disk(x,2.847,z,0.159,0.316,IVORY,0.115)
					m.disk(x,3.027,z,0.149,0.092,BRICK)
					oval(x,3.274,z,0.159,0.219,0.159,IVORY)
				oval(0.639,2.421,0.688,0.296,0.297,0.298,INK)
			"arcade":
				# Крестовина и кнопки большого геймпада.
				box(0,2.722,0,1.504,0.684,0.415,IRIS)
				for side in [-1,1]:
					oval(0.719*side,2.604,0,0.441,0.517,0.259,IRIS)
					badge(0.669+side*0.127,2.711+side*0.079,0.304,0.115,AMBER if side==1 else PINK)
				box(-0.664,2.711,0.281,0.481,0.141,0.09,IVORY)
				box(-0.664,2.711,0.283,0.137,0.465,0.09,IVORY)
			"nightclub":
				oval(0,2.736,-0.222,0.789,0.789,0.789,IRIS)
				for j in 3:
					for i in 10:
						var a := i*TAU/10+j*0.28
						var r := 0.776 if j==1 else 0.682
						var p := Vector3(r*sin(a),2.735+(j-1)*0.303,r*cos(a)-0.222)
						var rot := Basis(Vector3.UP,a)*Basis(Vector3.RIGHT,(1-j)*0.451)
						var layer := lights_mesh if (i+j)%3==0 else m
						layer.box(p,Vector3(0.305,0.23,0.057),[Color.WHITE,AQUA,PINK][(i+j)%3],rot)

	func aquarium() -> void:
		m.disk(0,0,0,1.401,0.376,BLUE,-1,18)
		m.disk(0,0.354,0,1.275,1.361,AQUA,-1,18)
		m.disk(0,1.681,0,1.42,0.276,BLUE,-1,18)
		oval(0,1.918,0,1.237,1.143,1.237,SKY)
		for i in 10:
			var a := i*TAU/10
			var n := Vector3(sin(a),0,cos(a))
			m.box(n*1.265+Vector3.UP*0.988,Vector3(0.055,1.282,0.076),IVORY,Basis(Vector3.UP,a))
			if i!=0 and i!=9:
				var r := n.rotated(Vector3.UP,PI/10)
				lights_mesh.ball(1.242*r+Vector3.UP*(0.774+0.42*(i%2)),Vector3.ONE*0.144,Color.WHITE,6,3)
		entrance(1.188,BLUE)
		for side in [-1,1]:
			var x: float = side*0.759
			fish(x,0.987,1.138,0.409,AMBER if side==-1 else BRICK)
			for j in 3:
				oval(x+side*0.168,1.159+j*0.174,1.124,0.067,0.067,0.065,IVORY)
		fish(0.121,2.312,1.122,0.759,BLUE)

	func zoo() -> void:
		box(0,0.048,0,2.875,0.096,2.776,LIME)
		for side in [-1,1]:
			for j in 7:
				box(1.341*side,0.429,(j-3)*0.41,0.104,0.826,0.109,OAK)
			for y in [0.307,0.657]:
				box(1.338*side,y,0,0.089,0.112,2.692,HONEY)
				box(0,y,-1.265,2.62,0.112,0.091,HONEY)
				box(0.971*side,y,1.252,0.757,0.109,0.079,HONEY)
			box(side*0.591,0.972,1.251,0.147,1.855,0.14,OAK)
		box(0,1.881,1.254,1.706,0.467,0.171,TEAL)
		props.paw(Vector3(0,1.851,1.349),0.134,IVORY)
		# Жираф над изгородью.
		oval(-0.604,0.913,-0.332,0.384,0.407,0.625,AMBER)
		m.rod(Vector3(-0.604,0.98,0.054),Vector3(-0.735,2.479,0.269),0.185,AMBER,0.126)
		oval(-0.735,2.551,0.419,0.243,0.256,0.349,AMBER)
		oval(-0.735,2.487,0.659,0.221,0.18,0.211,SAND)
		for side in [-1,1]:
			m.disk(-0.735+0.128*side,2.69,0.311,0.034,0.311,OAK,-1,5)
			oval(-0.735+0.128*side,3.016,0.311,0.065,0.068,0.064,OAK)
			oval(-0.735+0.191*side,2.62,0.58,0.049,0.054,0.05,INK)
			oval(-0.735+0.282*side,2.712,0.323,0.143,0.07,0.061,AMBER)
			for z in [-0.661,0.015]:
				m.disk(-0.604+side*0.188,0.087,z,0.076,0.744,AMBER,-1,6)
			oval(-0.604+0.316*side,1.023,-0.211,0.066,0.166,0.188,HONEY)
		for j in 4:
			oval(-0.629-j*0.023,1.357+j*0.273,0.257+j*0.031,0.102,0.106,0.044,OAK)
		m.disk(0.679,0.092,-0.301,0.608,0.096,SKY)
		for i in 2:
			var x := 0.474+i*0.458
			var z := -0.355+i*0.317
			oval(x,0.479,z,0.202,0.389,0.216,INK)
			oval(x,0.463,z+0.118,0.156,0.238,0.123,IVORY)
			oval(x,0.674,z+0.212,0.086,0.043,0.105,AMBER)

	func museum() -> void:
		box(0,1.097,-0.317,2.546,2.194,1.893,Color("eed9bb"))
		box(0,0.096,0,2.898,0.192,2.838,IVORY)
		entrance(0.63,BARK)
		for side in [-1,1]:
			props.window(0.854*side,1.122,0.637,0.404,0.815,OAK)
			for j in 3:
				var z := -0.897+j*0.57
				box(side*1.277,1.17,z,0.041,1.15,0.458,HONEY)
				glow(side*1.303,1.17,z,0.022,1.019,0.343)
			for x in [0.584,1.161]:
				m.disk(x*side,0.18,1.126,0.127,1.961,IVORY,0.099,8)
				for y in [0.191,1.947]:
					m.disk(x*side,y,1.126,0.176,0.146,HONEY,-1,8)
			box(0.696*side,2.575,0,1.545,0.143,2.777,BARK,Basis(Vector3.BACK,-side*0.406))
			m._triangle(Vector3(-1.37,2.265,1.319*side),Vector3(1.37,2.265,1.319*side),
				Vector3(0,2.906,1.319*side),IVORY,Vector3.BACK*side)
		box(0,2.172,0,2.903,0.218,2.774,HONEY)
		fish(0.078,2.529,1.329,0.455,OAK)

	func gallery() -> void:
		box(0,0.949,-0.16,2.62,1.898,2.169,Color.WHITE)
		glow(0,1.023,-0.16,2.641,1.052,2.011)
		box(-0.313,2.216,-0.63,1.874,0.818,1.136,INK)
		for j in 5:
			box(-1.058+0.363*j,2.196,-0.054,0.304,0.515,0.064,[PINK,AMBER,SKY,IRIS,AQUA][j])
		box(0,1.846,-0.019,2.838,0.198,2.581,INK)
		box(0.816,1.296,-0.15,0.725,2.592,2.54,PINK)
		entrance(0.944,INK)
		box(-0.949,0.282,1.165,0.454,0.564,0.442,INK)
		oval(-0.949,0.827,1.165,0.269,0.27,0.27,AMBER)
		for j in 6:
			var rot := Basis(Vector3.BACK,j*0.527)
			m.box(Vector3(-0.949,0.827,1.392)+rot*Vector3(0,0.117,0),Vector3(0.339,0.026,0.025),OAK,rot)

	func jacaranda(style: int) -> void:
		m.rod(Vector3.ZERO,Vector3(0.069,1.12,0),0.115,BARK,0.075,7)
		for j in 7:
			var a := j*2.39+style*0.674
			var head := Vector3(0.251*sin(a),1.502+j*0.057,0.251*cos(a))
			m.rod(Vector3(0.066,1.066,0),head,0.061,BARK,0.032,5)
			m.ball(head,Vector3(0.244,0.338,0.244),[IRIS,Color("bb86ec"),Color("bb9ef1")][j%3],7,4)
			oval(head.x*1.448,head.y-0.038,head.z*1.448,0.13,0.133,0.13,Color("dcacff"))
			m.disk(head.x*1.694,0.042,head.z*1.694,0.043,0.014,IRIS,-1,5)
		oval(0,1.946,0,0.356,0.306,0.353,Color("b898f1"))

	func statue() -> void:
		m.disk(0,0,0,0.481,0.229,INK,-1,8)
		m.disk(0,0.229,0,0.356,0.571,PEARL,0.317,8)
		m.disk(0,0.8,0,0.407,0.124,INK,-1,8)
		box(0,0.533,0.336,0.322,0.193,0.042,AMBER)
		oval(0,1.226,0,0.268,0.421,0.246,HONEY)
		oval(0,1.719,0,0.384,0.324,0.311,AMBER)
		for side in [-1,1]:
			m.disk(side*0.228,1.854,0,0.176,0.364,AMBER,0,4)
			oval(side*0.141,1.739,0.285,0.042,0.052,0.046,INK)
			oval(side*0.141,1.116,0.175,0.095,0.218,0.081,AMBER)
		oval(0,1.645,0.305,0.036,0.026,0.032,BARK)
		m.rod(Vector3(0,1.019,-0.176),Vector3(0.343,1.019,-0.193),0.081,HONEY)
		m.rod(Vector3(0.343,1.019,-0.193),Vector3(0.419,1.346,-0.203),0.079,HONEY)

	func billboard() -> void:
		box(0,1.076,0,0.096,2.152,0.10,INK)
		box(0,1.951,0,0.977,0.747,0.116,IVORY)
		box(0,1.951,0.063,0.909,0.679,0.015,TEAL)
		fish(0.078,1.971,0.099,0.469,AMBER)
		for side in [-1,1]:
			box(side*0.341,2.314,0.086,0.064,0.105,0.233,INK)
			glow(side*0.341,2.282,0.197,0.182,0.055,0.099)

	func water_tower() -> void:
		for i in 6:
			var a := i*TAU/6
			var u := Vector3.RIGHT.rotated(Vector3.UP,a)
			var v := u.rotated(Vector3.UP,TAU/6)
			m.rod(u*1.014,u*0.686+Vector3.UP*2.357,0.083,DENIM,-1,6)
			m.rod(u*0.984+Vector3.UP*0.255,v*0.712+Vector3.UP*2.135,0.029,STEEL,-1,4)
		m.disk(0,2.156,0,0.679,0.293,STEEL,1.102,16)
		m.disk(0,2.449,0,1.102,1.362,PEARL,-1,16)
		for j in 2:
			m.disk(0,2.551+j*1.066,0,1.116,0.098,BLUE,-1,16)
		m.disk(0,3.811,0,1.205,0.603,BRICK,0,16)
		props.paw(Vector3(0,3.078,1.097),0.263,BLUE)

	func kotowood() -> void:
		m.disk(0,0,0,1.472,0.562,HONEY,1.231,14)
		m.disk(0,0.562,0,1.244,0.247,LIME,1.036,14)
		for i in 8:
			var x := (i-3.5)*0.358
			var y := 1.235+0.077*cos(x*3.1)
			var z := 0.263-0.151*x*x
			box(x,0.535,z-0.076,0.057,1.086,0.071,BARK)
			box(x,y,z-0.067,0.333,0.556,0.082,LEAF)
			var letter := "KOTOWOOD"[i]
			match letter:
				"K":
					box(x-0.099,y,z,0.07,0.491,0.089,Color.WHITE)
					for side in [-1,1]:
						box(x+0.024,y+side*0.109,z,0.069,0.31,0.093,Color.WHITE,Basis(Vector3.BACK,-side*0.703))
				"T":
					box(x,y,z,0.077,0.491,0.089,Color.WHITE)
					box(x,y+0.211,z,0.297,0.071,0.09,Color.WHITE)
				"W":
					for side in [-1,1]:
						box(x+side*0.109,y,z,0.061,0.481,0.09,Color.WHITE,Basis(Vector3.BACK,-side*0.096))
						box(x+side*0.042,y-0.126,z,0.055,0.218,0.093,Color.WHITE,Basis(Vector3.BACK,side*0.358))
				"O","D":
					box(x,y,z,0.266,0.478,0.087,Color.WHITE)
					box(x,y,z+0.046,0.126,0.329,0.02,LEAF)
					if letter=="D":
						for side in [-1,1]:
							box(x+0.123,y+side*0.228,z+0.046,0.099,0.097,0.021,LEAF,Basis(Vector3.BACK,PI/4))
			oval(x*0.834,0.326,0.837,0.329,0.331,0.326,LEAF if i%2 else LIME)

	func lights() -> void:
		box(0,0.087,0,2.877,0.174,2.856,PEARL)
		for x in 4:
			for z in 4:
				var px := (x-1.5)*0.768
				var pz := (z-1.5)*0.766
				var h := 2.954-z*0.319
				m.disk(px,0.176,pz,0.142,0.321,STEEL,0.084,6)
				m.disk(px,0.497,pz,0.067,h-0.497,STEEL,0.039,6)
				m.disk(px,h,pz,0.074,0.109,DENIM,0.182,6)
				lights_mesh.ball(Vector3(px,h+0.267,pz),Vector3(0.176,0.225,0.176),Color.WHITE,6,4)
				m.disk(px,h+0.438,pz,0.161,0.145,DENIM,0.031,6)

	func pier() -> void:
		for i in 13:
			box(0,0.118,(i-6)*0.221,2.911,0.229,0.213,HONEY if i%2 else Color("eaad6d"))
		for side in [-1,1]:
			for signum in [-1,1]:
				var q: Vector3 = WHEEL+Vector3.BACK*0.253*signum
				m.rod(Vector3(0.751*side,0.234,q.z),q,0.069,BLUE,-1,6)
			for z in [-1.242,0.337,1.332]:
				m.disk(1.336*side,0,z,0.084,0.686,OAK,-1,7)
				lights_mesh.disk(1.336*side,0.689,z,0.091,0.158,Color.WHITE,-1,7)
			box(1.336*side,0.598,0,0.063,0.069,2.722,IVORY)
			# Полосатая будка у входа и тумба с афишей.
			box(0.887*side,0.547,0.929,0.638,0.641,0.624,TEAL)
			glow(0.887*side,0.971,0.929,0.611,0.26,0.567)
			for j in 5:
				box(0.887*side+(j-2)*0.149,1.131,0.929,0.148,0.105,0.731,BRICK if j%2==0 else IVORY)
		m.rod(WHEEL-Vector3.BACK*0.323,WHEEL+Vector3.BACK*0.323,0.161,AMBER)
		props.paw(WHEEL+Vector3.BACK*0.338-Vector3.UP*0.026,0.081,BRICK)

	func bowl() -> void:
		box(0,0.151,-0.682,2.764,0.302,1.379,OAK)
		# Вложенные арки концертной ракушки.
		for j in 6:
			var r := 1.326-j*0.159
			var center := Vector3(0,0.298,-0.195-j*0.181)
			for i in 12:
				var q := Vector3.RIGHT.rotated(Vector3.BACK,i*PI/12)
				var p := q.rotated(Vector3.BACK,PI/12)
				m.rod(center+q*r,center+p*r,0.119,IVORY if j%2==0 else STEEL,-1,6)
				if j==5:
					m._triangle(center,center+q*r,center+p*r,DENIM,Vector3.BACK)
				if j==0 and i%2==1:
					lights_mesh.ball(center+q*r+Vector3.BACK*0.114,Vector3.ONE*0.062,Color.WHITE,6,3)
		for i in 3:
			box(0,0.052+i*0.05,0.363+i*0.383,2.753,0.104+i*0.1,0.354,HONEY)
			for j in 8:
				if j in [3,4]:
					continue
				box((j-3.5)*0.34,0.207+i*0.114,0.45+i*0.383,0.264,0.229,0.107,BRICK)
		m.disk(0,0.292,-0.594,0.029,0.452,INK,-1,5)
		oval(0,0.731,-0.594,0.061,0.067,0.059,AMBER)

	func observatory() -> void:
		box(0,0.701,-0.204,2.831,1.402,1.823,IVORY)
		box(0,1.459,-0.204,2.902,0.124,1.886,PEARL)
		m.disk(0,1.517,-0.386,0.824,0.682,IVORY,-1,16)
		m.disk(0,2.199,-0.386,0.893,0.156,DENIM,-1,16)
		oval(0,2.347,-0.386,0.867,0.785,0.867,TEAL)
		m.rod(Vector3(0,2.514,-0.125),Vector3(0,3.238,0.851),0.107,INK,0.177)
		m.rod(Vector3(0,3.119,0.694),Vector3(0,3.17,0.762),0.205,AMBER)
		entrance(0.789,TEAL)
		for side in [-1,1]:
			var x: float = side*1.011
			m.disk(x,0,0.692,0.456,1.809,IVORY,-1,10)
			m.disk(x,1.773,0.692,0.48,0.079,DENIM,-1,10)
			oval(x,1.853,0.692,0.453,0.424,0.453,TEAL)
			for j in 3:
				glow(side*1.417,0.911,0.051-0.411*j,0.035,0.501,0.227)
			glow(x,0.939,1.132,0.219,0.597,0.049)
			box(side*0.488,0.808,1.094,0.094,1.577,0.104,PEARL)
		box(0,1.586,0.858,1.209,0.179,0.71,IVORY)

	func palace() -> void:
		box(0,1.111,-0.214,2.436,2.222,1.932,BRICK)
		box(0,1.042,0.791,1.432,2.088,0.141,INK)
		entrance(0.867,BRICK)
		for side in [-1,1]:
			m.disk(side*0.98,0,0.972,0.143,2.081,BRICK)
			for y in [0.163,1.891]:
				m.disk(side*0.98,y,0.972,0.172,0.124,AMBER)
			oval(side*0.67,1.774,1.026,0.153,0.184,0.151,AMBER)
			paw_tile(side*0.79,0.063,1.304,0.067,INK)
			box(side*0.79,0.033,1.281,0.383,0.062,0.366,SAND)
		for level in 3:
			var r := 1.424-level*0.291
			var y := 2.093+level*0.723
			box(0,y,-0.048,2*r,0.106,1.951*r,AMBER)
			for side in [-1,1]:
				# Приподнятые углы ската.
				box(side*0.837*r,y+0.091,-0.048,0.352*r,0.096,1.941*r,TEAL,Basis(Vector3.BACK,side*0.242))
				for edge in [-1,1]:
					oval(side*0.948*r,y+0.227,edge*0.957*r-0.048,0.091,0.083,0.088,AMBER)
			m.disk(0,y+0.056,-0.048,r*0.955,0.485,TEAL,0.611*r,8)
			m.disk(0,y+0.535,-0.048,0.617*r,0.194,BRICK,-1,8)
		m.disk(0,4.267,-0.048,0.559,0.699,TEAL,0,8)
		oval(0,4.955,-0.048,0.13,0.131,0.134,AMBER)
		props.paw(Vector3(0,1.719,0.877),0.179,AMBER)

	func concert() -> void:
		box(0,0.802,-0.172,2.438,1.604,2.076,DENIM)
		glow(0,1.003,-0.135,2.448,0.93,2.069)
		entrance(0.956,INK)
		# Листы стальной обшивки с ломаной кромкой.
		for j in 5:
			var z := -0.961+j*0.501
			var signum := 1 if j%2 else -1
			var h := 2.049+0.442*((j+1)%3)
			var prev := Vector3(-1.182*signum,1.327,z+0.317)
			var top := Vector3(-1.39*signum,h+0.589,z+0.39)
			for i in 6:
				var t := (i+1)/6.0
				var down := Vector3(signum*(2.389*t-1.182),1.327+0.495*sin(PI*t),z+0.317)
				var next := Vector3(signum*(2.581*t-1.39),h+0.589-1.174*t,z+0.39-0.433*sin(PI*t))
				var tint := PEARL if j%2 else STEEL
				for face in [-1,1]:
					m.face(prev,down,next,top,tint,Vector3.BACK*face)
				var back := Vector3.FORWARD*0.462
				m.face(top,next,next+back,top+back,PEARL,Vector3.UP)
				m.face(top+back,next+back,down+back,prev+back,tint,Vector3.FORWARD)
				if i in [0,5]:
					var a := prev if i==0 else down
					var b := top if i==0 else next
					m.face(a,b,b+back,a+back,SKY,Vector3.RIGHT*signum*(-1 if i==0 else 1))
				prev = down
				top = next

	func capitol() -> void:
		m.disk(0,0,0,1.294,1.444,IVORY,-1,18)
		entrance(1.198,TEAL)
		for j in 8:
			var y := 1.448+j*0.388
			m.disk(0,y,0,1.37,0.119,PEARL,-1,20)
			lights_mesh.disk(0,y+0.119,0,1.164,0.237,Color.WHITE,-1,18)
			m.disk(0,y+0.356,0,1.193,0.039,DENIM,-1,18)
		m.disk(0,4.548,0,1.361,0.18,IVORY,-1,20)
		m.disk(0,4.728,0,0.665,0.256,BRICK)
		m.disk(0,4.984,0,0.146,1.313,INK,0.018,6)
		lights_mesh.ball(Vector3(0,6.311,0),Vector3.ONE*0.082,Color.WHITE,6,3)
		for i in 12:
			var a := i*TAU/12
			m.disk(1.168*sin(a),1.472,1.168*cos(a),0.053,3.127,INK,-1,4)

	func stadium() -> void:
		m.disk(0,0,0,1.427,0.324,BLUE,-1,24)
		m.disk(0,0.324,0,0.991,0.013,LEAF,-1,20)
		box(0,0.349,0.18,0.742,0.029,0.742,HONEY,Basis(Vector3.UP,PI/4))
		box(0,0.365,0.18,0.482,0.019,0.482,LIME,Basis(Vector3.UP,PI/4))
		for i in 4:
			var p := Vector3.RIGHT.rotated(Vector3.UP,PI*i/2)*0.516
			box(p.x,0.382,0.18+p.z,0.114,0.036,0.112,IVORY,Basis(Vector3.UP,PI/4))
		for i in 20:
			var a := i*TAU/20
			if i in [9,10,11]:
				continue
			for j in 3:
				var r := 1.024+j*0.157
				var h := 0.156+j*0.143
				box(r*sin(a),0.326+h*0.5,r*cos(a),0.311*r,h,0.166,[AMBER,BRICK,SKY][j],Basis(Vector3.UP,a))
		for side in [-1,1]:
			box(1.046*side,0.963,-0.651,0.061,1.651,0.064,INK)
			box(1.046*side,1.799,-0.651,0.596,0.414,0.117,DENIM)
			for i in 3:
				glow(1.046*side+(i-1)*0.171,1.799,-0.585,0.141,0.308,0.029)
		box(0,1.166,-1.211,1.188,0.822,0.136,INK)
		props.paw(Vector3(0,1.082,-1.121),0.216,IVORY)

	func getty() -> void:
		for j in 3:
			box(0,0.127+j*0.223,-0.239*j,2.893,0.254,2.822-j*0.477,IVORY)
		box(-0.478,1.513,-0.752,1.696,1.811,1.076,PEARL)
		m.disk(0.698,0.68,-0.504,0.688,1.272,IVORY,-1,16)
		lights_mesh.disk(0.698,1.944,-0.504,0.692,0.353,Color.WHITE,-1,16)
		m.disk(0.698,2.295,-0.504,0.746,0.215,PEARL,-1,16)
		for j in 4:
			box(-1.139+j*0.382,2.493,-0.649,0.272,0.191,1.413,IVORY,Basis(Vector3.RIGHT,0.173))
			glow(-1.124+j*0.382,1.786,-0.211,0.227,0.652,0.04)
		entrance(0.046,TEAL)
		for side in [-1,1]:
			for i in 4:
				oval(side*1.109,0.508+i*0.196,1.171-i*0.327,0.256,0.364,0.258,LEAF if i%2 else LIME)
			for i in 3:
				oval(side*(0.512+0.231*i),0.364,1.113,0.133,0.128,0.133,BRICK if i%2 else PINK)
		m.disk(0,0.25,1.102,0.311,0.032,AQUA)

	func tower() -> void:
		m.disk(0,0,0,1.197,0.394,INK,1.094,16)
		m.disk(0,0.379,0,0.725,5.331,HONEY,0.526,14)
		for j in 18:
			var y := 0.468+j*0.288
			m.disk(0,y,0,0.775-j*0.011,0.17,SAND,-1,12)
			if j%4==0:
				var x := 0.307 if j%8 else -0.307
				m.disk(x,y,0,1.148,0.151,TEAL,-1,14)
				m.disk(x,y+0.148,0,1.121,0.094,IVORY,-1,14)
		box(0,1.021,0.746,0.661,1.232,0.101,BARK)
		badge(0,1.498,0.806,0.313,BARK)
		glow(0,1.092,0.811,0.495,0.997,0.042)
		m.disk(0,5.514,0,1.137,0.424,TEAL,1.388,16)
		oval(0,6.538,0,1.233,0.977,1.073,AMBER)
		for side in [-1,1]:
			m.disk(side*0.746,6.984,0,0.569,1.156,AMBER,0,4)
			m._triangle(Vector3(side*0.513,7.237,0.365),Vector3(side*0.969,7.237,0.365),
				Vector3(side*0.745,7.885,0.155),PINK,Vector3.BACK)
			oval(side*0.453,6.642,0.976,0.107,0.147,0.101,INK)
			oval(side*0.231,6.359,1.028,0.267,0.193,0.104,IVORY)
		oval(0,6.454,1.149,0.113,0.074,0.059,PINK)
