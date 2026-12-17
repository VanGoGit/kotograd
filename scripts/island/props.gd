extends RefCounted
## Местные координаты фасадов. Ширина дома — три клетки.
const Shapes = preload("res://scripts/island/shapes.gd")
const CREAM := Color("fff3d4")
const WOOD := Color("a65337")
const BARK := Color("794033")
const INK := Color("34324a")
const JADE := Color("138677")
const CORAL := Color("ef5341")
const SUN := Color("ffbc35")
const LEAF := Color("479b53")
const ROOFS := [Color("f15542"),Color("1999a4"),Color("6360bb"),Color("e68829")]
const WALLS := [Color("ffcc75"),Color("ffe2b7"),Color("ffa498"),Color("92dccc")]

var m := Shapes.new()
var lamps := Shapes.new()


func at(x: float, z: float, angle := 0.0, y := 0.0) -> void:
	m.frame = Transform3D(Basis(Vector3.UP,angle),Vector3(x,y,z))
	lamps.frame = m.frame


func finish(parent: Node3D, glow: Material) -> void:
	if not m.vertices.is_empty():
		m.instance(parent)
	if not lamps.vertices.is_empty():
		lamps.instance(parent,glow)


func paw(p: Vector3, r: float, tint: Color) -> void:
	m.ball(p,Vector3(1,0.78,0.32)*r,tint,10,5)
	for j in 4:
		var a := (j-1.5)*0.75
		m.ball(p + r*Vector3(sin(a)*1.31,cos(a)*1.42,0), Vector3(0.35,0.43,0.25)*r,tint,8,4)


func window(x: float, y: float, z: float, width: float, height: float, accent: Color) -> void:
	var p := Vector3(x,y,z)
	m.box(p,Vector3(width+0.12,height+0.12,0.08),accent)
	lamps.box(p+Vector3.BACK*0.05,Vector3(width,height,0.035),Color.WHITE)
	m.box(p+Vector3.BACK*0.084,Vector3(0.047,height,0.05),CREAM)
	m.box(p+Vector3.BACK*0.084,Vector3(width,0.048,0.05),CREAM)
	m.box(p+Vector3(0,-height*0.5-0.045,0.064),Vector3(width+0.20,0.09,0.22),CREAM)


func house(style: int, cafe := false) -> void:
	var roof: Color = ROOFS[style]
	var wall: Color = WALLS[style]
	var h := 2.18 if cafe else 1.94
	m.box(Vector3(0,h*0.5,0),Vector3(2.62,h,2.24),wall)
	m.box(Vector3(0,0.115,0),Vector3(2.68,0.23,2.31),WOOD)
	for side in [-1,1]:
		var z: float = side*1.12
		m._triangle(Vector3(-1.31,h,z),Vector3(1.31,h,z),Vector3(0,h+1.04,z),wall,Vector3.BACK*side)
		for edge in [-1,1]:
			m.box(Vector3(1.265*edge,h*0.5,z),Vector3(0.12,h,0.096),CREAM)
		# Свес, контрастная окантовка и ряды черепицы.
		var rot := Basis(Vector3.BACK,-side*0.681)
		var center := Vector3(side*0.765,h+0.481,0)
		m.box(center,Vector3(2,0.19,2.72),roof.darkened(0.31),rot)
		for j in 7:
			var offset := Vector3(side*(0.89-j*0.29),0.11,0)
			m.box(center+rot*offset,Vector3(0.32,0.10,2.77), roof.lightened((j%3)*0.045),rot*Basis(Vector3.BACK,side*0.14))
		for edge in [-1,1]:
			m.box(center+Vector3(0,0.018,edge*1.403),Vector3(2.05,0.215,0.072),CREAM,rot)
		# Ушки по обе стороны конька.
		var a := Vector3(0.39*side,h+0.84,-0.25)
		var b := Vector3(1.06*side,h+0.34,-0.25)
		var tip := Vector3(0.96*side,h+1.24,-0.33)
		var c := Vector3(0.78*side,h+0.54,-0.90)
		m._triangle(a,b,tip,roof,Vector3.BACK)
		m._triangle(a,c,tip,roof,Vector3(-side,0,-1))
		m._triangle(b,c,tip,roof,Vector3(side,0,-1))
		m._triangle(a.lerp(b,0.28)+Vector3.BACK*0.02,b.lerp(a,0.16)+Vector3.BACK*0.02,
			tip.lerp(b,0.27)+Vector3.BACK*0.045,Color("ffac8c"),Vector3.BACK)
		var saved := m.frame
		m.frame = saved * Transform3D(Basis(Vector3.UP,side*PI/2),Vector3.ZERO)
		lamps.frame = m.frame
		for i in [-1,1]:
			window(i*0.5,1.08,1.317,0.47,0.64,roof)
		m.frame = saved
		lamps.frame = saved
	m.rod(Vector3(0,h+1.145,-1.47),Vector3(0,h+1.145,1.47),0.112,roof)
	m.box(Vector3(-0.88,h+0.63,-0.94),Vector3(0.38,1.15,0.36),WOOD)
	m.box(Vector3(-0.88,h+1.18,-0.94),Vector3(0.48,0.145,0.465),CREAM)
	m.box(Vector3(0,0.695,1.148),Vector3(0.751,1.39,0.1),CREAM)
	m.box(Vector3(0,0.65,1.212),Vector3(0.628,1.30,0.085),JADE if style%2==0 else WOOD)
	lamps.rod(Vector3(0,0.961,1.24),Vector3(0,0.961,1.27),0.164,Color.WHITE, -1,12)
	m.ball(Vector3(0.219,0.64,1.311),Vector3.ONE*0.056,SUN)
	m.box(Vector3(0,0.055,1.353),Vector3(0.917,0.11,0.335),CREAM)
	for side in [-1,1]:
		var x: float = side*0.825
		window(x,1.026,1.145,0.555,0.75,WOOD)
		m.box(Vector3(x,0.546,1.278),Vector3(0.708,0.197,0.21),roof)
		for j in 5:
			var f := Vector3(x+(j-2)*0.123,0.70,1.331)
			m.ball(f,Vector3.ONE*0.105,LEAF,6,4)
			m.ball(f+Vector3.UP*(0.091+0.028*(j%2)),Vector3.ONE*0.068,SUN if j%2 else CORAL,6,4)
	m.rod(Vector3(0,h+0.29,1.127),Vector3(0,h+0.29,1.242),0.338,WOOD,-1,18)
	m.rod(Vector3(0,h+0.29,1.242),Vector3(0,h+0.29,1.253),0.294,CREAM,-1,18)
	paw(Vector3(0,h+0.251,1.271),0.132,roof)
	if cafe:
		for j in 11:
			var tint := CORAL if j%2==0 else CREAM
			var x := (j-5)*0.243
			m.box(Vector3(x,1.788,1.438),Vector3(0.244,0.085,0.699),tint,Basis(Vector3.RIGHT,0.34))
			m.box(Vector3(x,1.598,1.75),Vector3(0.244,0.166,0.074),tint)
			m.ball(Vector3(x,1.53,1.75),Vector3(0.122,0.104,0.045),tint,8,4)


func hall() -> void:
	house(0)
	for s in [-1,1]:
		m.disk(1.165*s,0,1.405,0.101,1.78,CREAM)
		m.disk(1.165*s,0,1.405,0.154,0.205,WOOD)
	m.box(Vector3(0,1.755,1.334),Vector3(2.69,0.154,0.601),CREAM)
	m.box(Vector3(0,1.787,1.683),Vector3(1.45,0.207,0.105),JADE)
	for s in [-1,1]:
		m.ball(Vector3(s*0.62,1.79,1.751),Vector3.ONE*0.049,SUN)
	m.rod(Vector3(0,2.25,1.324),Vector3(0,2.25,1.49),0.408,WOOD,-1,20)
	m.rod(Vector3(0,2.25,1.49),Vector3(0,2.25,1.50),0.355,CREAM,-1,20)
	for i in 12:
		m.ball(Vector3(sin(i*PI/6)*0.304,2.25+cos(i*PI/6)*0.304,1.513),Vector3.ONE*0.021,INK,6,4)
	for p in [Vector3(0.167,2.39,1.529),Vector3(-0.2,2.4,1.529)]:
		m.rod(Vector3(0,2.25,1.529),p,0.024,INK)
	m.disk(0,3.073,0,0.035,1.23,INK)
	m.box(Vector3(0.46,4.027,0),Vector3(0.921,0.50,0.051),JADE)
	for s in [-1,1]:
		paw(Vector3(0.469,4.0,0.04*s),0.133,CREAM)
	m.ball(Vector3(0,4.323,0),Vector3.ONE*0.089,SUN)


func shop() -> void:
	house(3)
	for i in 9:
		var tint := JADE if i%2==0 else CREAM
		m.box(Vector3((i-4)*0.294,1.61,1.396),Vector3(0.295,0.119,0.506),tint,Basis(Vector3.RIGHT,0.38))
	for s in [-1,1]:
		m.box(Vector3(0.863*s,0.264,1.463),Vector3(0.709,0.413,0.376),WOOD)
		for i in 4:
			m.ball(Vector3(0.863*s+(i-1.5)*0.166,0.507,1.464),Vector3.ONE*0.115,CORAL if s==1 else SUN,7,5)


func ground_tile(kind: String) -> void:
	match kind:
		"t_grass","t_dry","t_meadow":
			var top := Color("ceb16a") if kind=="t_dry" else Color("85cb60") if kind=="t_meadow" else Color("92cf54")
			m.box(Vector3(0,0.013,0),Vector3(1,0.032,1),top)
			for j in 6:
				var p := Vector3(sin(j*2.7)*0.37,0.03,cos(j*1.14)*0.38)
				if kind=="t_meadow":
					m.rod(p,p+Vector3.UP*0.1,0.013,LEAF,-1,4)
					m.disk(p.x,0.124,p.z,0.058,0.032,CREAM if j%2 else CORAL,-1,6)
					m.disk(p.x,0.151,p.z,0.024,0.018,SUN,-1,5)
				else:
					m.rod(p,p+Vector3(0.053,0.09,0),0.042,top.darkened(0.14),0.001,4)
		"t_water":
			m.box(Vector3(0,0.008,0),Vector3(1,0.023,1),Color("18a7bf"))
			for j in 3:
				m.box(Vector3(0.23*sin(j*4.2),0.022,j*0.31-0.31),Vector3(0.26,0.006,0.037),Color("83e6eb"))
		"t_mountain":
			for j in 3:
				m.box(Vector3(0,0.135+j*0.26,0),Vector3(1,0.262,1),[Color("8b6b61"),Color("ac8770"),Color("ceb08c")][j])
			m.box(Vector3(0,0.802,0),Vector3(1,0.056,1),Color("a4b361"))
		"road":
			m.box(Vector3(0,0.018,0),Vector3(1,0.042,1),BARK)
			for i in [-1,1]:
				for j in [-1,1]:
					m.box(Vector3(i*0.25,0.045,j*0.25),Vector3(0.486,0.019,0.486),
						Color("ffc992") if i==j else Color("f5bd82"))
		"sand":
			m.box(Vector3(0,0.024,0),Vector3(1,0.049,1),Color("ffdb91"))
			for j in 3:
				m.disk(j*0.224-0.207,0.05,cos(j*3.1)*0.23,0.06,0.005,CREAM,-1,6)
		"hill":
			m.box(Vector3(0,0.187,0),Vector3(1,0.374,1),Color("bd8054"))
			m.box(Vector3(0,0.388,0),Vector3(1,0.14,1),Color("79bb51"))


func palm(height := 3.2) -> void:
	var prev := Vector3.ZERO
	for j in 8:
		var t := (j+1)/8.0
		var point := Vector3(0.48*t*t,height*t,0)
		m.rod(prev,point,0.217-0.10*t,Color("b36a3c") if j%2 else Color("cd8150"),0.185-0.11*t,7)
		prev = point
	for i in 11:
		var dir := Vector3(cos(i*2.4),0,sin(i*2.4))
		var across := dir.cross(Vector3.UP)
		var length := 1.24+0.24*(i%3)
		var rise := 0.36+0.39*(i%2)
		var last := prev
		var w := Vector3.ZERO
		for j in 4:
			var t := (j+1)/4.0
			var mid := prev+dir*t*length+Vector3.UP*(rise*1.65*sin(t*2.19)-0.938*t*t)
			var width := across*sin(t*PI)*0.335
			for s in [-1,1]:
				var tint := Color("239661") if i%2 else Color("54b544")
				if s == 1:
					tint = tint.lightened(0.17)
				var a: Vector3 = last+w*s-Vector3.UP*w.length()*0.49
				var b: Vector3 = mid+width*s-Vector3.UP*width.length()*0.49
				m.face(last,mid,b,a,tint,Vector3.UP)
				m.face(last,mid,b,a,tint.darkened(0.1),Vector3.DOWN)
			last = mid
			w = width
	for j in 3:
		m.ball(prev+Vector3(cos(j*2.1)*0.18,-0.092,sin(j*2.1)*0.18),Vector3.ONE*0.159,BARK,7,5)


func bench() -> void:
	for side in [-1,1]:
		for z in [-0.17,0.17]:
			m.box(Vector3(side*0.44,0.19,z),Vector3(0.081,0.38,0.091),INK)
		m.box(Vector3(side*0.44,0.572,-0.19),Vector3(0.081,0.588,0.074),INK)
	for j in 3:
		m.box(Vector3(0,0.405,0.167*j-0.17),Vector3(1.224,0.085,0.147),Color("c76b39"))
	for y in [0.628,0.814]:
		m.box(Vector3(0,y,-0.132),Vector3(1.224,0.152,0.079),Color("ef9041"))


func flowers() -> void:
	m.disk(0,0,0,0.494,0.128,CREAM,0.454)
	m.disk(0,0.128,0,0.402,0.019,BARK)
	for j in 9:
		var p := Vector3(cos(j*2.4),0,sin(j*2.4))*sqrt(j/9.0)*0.36
		p.y = 0.214+(j%3)*0.047
		m.ball(p,Vector3(0.152,0.172,0.145),LEAF,7,4)
		m.ball(p+Vector3.UP*0.145,Vector3.ONE*0.093,[CORAL,CREAM,SUN][j%3],7,4)


func lamp() -> void:
	m.disk(0,0,0,0.153,0.254,INK,0.11)
	m.disk(0,0.25,0,0.077,1.759,INK,0.05)
	m.disk(0,1.934,0,0.159,0.179,INK,0.239,6)
	lamps.disk(0,2.113,0,0.184,0.389,Color.WHITE,0.234,6)
	m.disk(0,2.502,0,0.299,0.221,INK,0.055,6)
	m.ball(Vector3(0,2.76,0),Vector3.ONE*0.079,SUN)


func lighthouse() -> void:
	for j in 5:
		m.disk(0,j*0.92,0,1.07-j*0.083,0.92,CREAM if j%2==0 else CORAL,0.987-j*0.083,16)
		m.box(Vector3(0,j*0.92+0.479,1.051-j*0.083),Vector3(0.219,0.37,0.069),INK)
	m.disk(0,4.6,0,0.941,0.174,INK,1.017,16)
	lamps.disk(0,4.783,0,0.593,0.913,Color.WHITE)
	for j in 12:
		var d := Vector3(cos(j*PI/6),0,sin(j*PI/6))
		m.rod(d*0.60+Vector3.UP*4.77,d*0.60+Vector3.UP*5.739,0.039,INK)
		m.rod(d*0.95+Vector3.UP*4.77,d*0.95+Vector3.UP*5.119,0.028,INK)
		var next := d.rotated(Vector3.UP,PI/6)
		m.rod(d*0.95+Vector3.UP*5.119,next*0.95+Vector3.UP*5.119,0.029,INK)
	m.disk(0,5.696,0,0.88,0.624,CORAL,0.154)
	m.disk(0,6.32,0,0.055,0.825,INK)
	m.box(Vector3(0.329,6.957,0),Vector3(0.677,0.389,0.048),CORAL)


func fountain() -> void:
	m.disk(0,0,0,1.32,0.32,Color("c78764"),1.29,20)
	m.disk(0,0.32,0,1.37,0.157,CREAM,-1,20)
	m.disk(0,0.477,0,1.19,0.012,Color("36cfe3"),-1,20)
	m.disk(0,0.49,0,0.354,0.558,CREAM,0.192)
	m.disk(0,1.048,0,0.27,0.234,CREAM,0.756,16)
	m.disk(0,1.282,0,0.753,0.067,Color("36cfe3"),-1,16)
	for j in 8:
		var d := Vector3(cos(j*PI/4),0,sin(j*PI/4))
		m.rod(d*0.7+Vector3.UP*1.318,d*0.867+Vector3.UP*1.178,0.06,Color("8deffe"))
		m.rod(d*0.867+Vector3.UP*1.178,d*0.935+Vector3.UP*0.49,0.052,Color("aceefa"))
		m.ball(d*0.938+Vector3.UP*0.51,Vector3(0.137,0.071,0.137),Color("cffffa"),7,4)
	m.ball(Vector3(0,1.612,0),Vector3(0.378,0.321,0.309),SUN)
	for s in [-1,1]:
		m.disk(0.231*s,1.775,0,0.164,0.289,SUN,0,4)
		m.ball(Vector3(0.127*s,1.634,0.289),Vector3.ONE*0.039,INK)
