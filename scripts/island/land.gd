extends RefCounted
const Shapes = preload("res://scripts/island/shapes.gd")
const SAND := Color("ffdb91")
const CREAM := Color("ffefd1")
const LAWN := Color("92cf54")
const PAVING := [Color("f7c589"),Color("ffcf96"),Color("fbca90"),Color("fbc58b")]
var random := RandomNumberGenerator.new()
var sea := ShaderMaterial.new()
var boats: Array[Node3D] = []
var clouds: MeshInstance3D
var time := 0.0


static func radius(x: float, z: float) -> float:
	return Vector2(x/15.0,z/12.5).length()


static func road(x: int, z: int) -> bool:
	return (abs(x) <= 1 and z >= -6 and z <= 10) or (abs(z-1)<=1 and abs(x)<=11) or (
		abs(x)==7 and z>=-5 and z<=6) or (z==-5 and abs(x)<7) or (
		abs(x)<=2 and z>=-4 and z<=-1)


func build(parent: Node3D) -> void:
	random.seed = 97
	var ocean := MeshInstance3D.new()
	ocean.mesh = PlaneMesh.new()
	ocean.mesh.size = Vector2(280,280)
	ocean.position.y = -0.51
	sea.shader = preload("res://scripts/island/sea.gdshader")
	ocean.material_override = sea
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ocean)
	var m := Shapes.new()
	# Плоская лужайка, край дёрна и несколько полос мокрого песка.
	for i in 64:
		var a := i*TAU/64
		var b := (i+1)*TAU/64
		var u := Vector3(15*cos(a),0,12.5*sin(a))
		var v := Vector3(15*cos(b),0,12.5*sin(b))
		var r := 0.885+0.014*sin(a*8)+0.011*cos(a*13)
		var s := 0.885+0.014*sin(b*8)+0.011*cos(b*13)
		m._triangle(Vector3.ZERO,u*r,v*s,LAWN,Vector3.UP)
		m.face(u*r,v*s,v*(s+0.013)+Vector3.DOWN*0.088,u*(r+0.013)+Vector3.DOWN*0.088,Color("79bb51"),Vector3.UP)
		m.face(u*(r+0.013)+Vector3.DOWN*0.088,v*(s+0.013)+Vector3.DOWN*0.088,
			v*1.026+Vector3.DOWN*0.236,u*1.026+Vector3.DOWN*0.236,SAND,Vector3.UP)
		m.face(u*1.026+Vector3.DOWN*0.236,v*1.026+Vector3.DOWN*0.236,
			v*1.058+Vector3.DOWN*0.75,u*1.058+Vector3.DOWN*0.75,Color("ffb472"),Vector3.UP)
	# Каменная набережная с бордюром.
	for z in range(-6,11):
		for x in range(-11,12):
			if not road(x,z):
				continue
			m.box(Vector3(x,0.008,z),Vector3(1,0.014,1),Color("e6ad7d"))
			for j in 2:
				var p := Vector3(x,0.022,z-0.25+j*0.5)
				var tint: Color = PAVING[random.randi()%4]
				var cut: float = [0.34,0.67][j]
				m.box(p+Vector3.LEFT*(1.0-cut)*0.5,Vector3(cut-0.016,0.016,0.482),tint)
				m.box(p+Vector3.RIGHT*cut*0.5,Vector3(0.984-cut,0.016,0.482),tint.lightened(0.032))
			for dir in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				if not road(x+dir.x,z+dir.y):
					m.box(Vector3(x+dir.x*0.47,0.037,z+dir.y*0.47),
						Vector3(0.126 if dir.x else 0.99,0.063,0.126 if dir.y else 0.99),CREAM)
	# Мелкие мазки травы и соцветия.
	for j in 820:
		var x := random.randf_range(-13,13)
		var z := random.randf_range(-11,11)
		if radius(x,z)>0.86 or road(roundi(x),roundi(z)):
			continue
		var tint := Color("aadb58") if j%2 else Color("75bd46")
		m.disk(x,0.001,z,random.randf_range(0.05,0.19),0.004,tint,-1,6)
		if j%4==0:
			for k in 3:
				var dir := Vector3(cos(k*2.1),0,sin(k*2.1))
				var p := Vector3(x,0,z)+dir*0.046
				m.rod(p,p+dir*0.051+Vector3.UP*0.135,0.041,Color("549c42"),0.001,4)
			if j%8==0:
				m.ball(Vector3(x,0.131,z),Vector3.ONE*0.064,Color("fff5be") if j%16 else Color("ff7b55"),6,4)
	for i in 46:
		var a := random.randf()*TAU
		var p := Vector3(15*cos(a),-0.372,12.5*sin(a))*random.randf_range(1.018,1.10)
		var size := random.randf_range(0.17,0.71)
		m.ball(p,Vector3(size,size*0.73,size*0.83),Color("9e99a5") if i%2 else Color("c2b6aa"),7,4)
	# Причал с кнехтами и канатами.
	for j in 17:
		m.box(Vector3(0,-0.096,10.63+j*0.292),Vector3(2.07,0.15,0.271),Color("c27746") if j%2 else Color("dc9051"))
	for side in [-1,1]:
		for i in 4:
			var p := Vector3(0.936*side,0.315,10.71+i*1.55)
			m.rod(p+Vector3.DOWN,p,0.108,Color("874932"))
			m.rod(p,p+Vector3.UP*0.071,0.119,CREAM)
			if i:
				var mid := p+Vector3(0,-0.157,-0.775)
				m.rod(p,mid,0.023,CREAM)
				m.rod(mid,p+Vector3.FORWARD*1.55,0.023,CREAM)
	# Дальние утёсы расставлены кольцом, чтобы панорама работала при поворотах.
	for i in 22:
		var a := i*2.4
		var p := Vector3(cos(a),0,sin(a))*random.randf_range(36,65)
		p.y = -1.51
		var size := random.randf_range(3,8)
		m.ball(p,Vector3(size,size*0.78,size),Color("79bdac"),9,5)
		m.ball(p+Vector3.RIGHT*size*0.85,Vector3(size*0.7,size*0.54,size*0.8),Color("659f9c"),8,4)
	m.instance(parent)
	m = Shapes.new()
	for i in 17:
		var p := Vector3(53*cos(i*2.4),random.randf_range(5.5,15),53*sin(i*2.4))
		for j in 5:
			var offset := Vector3(j*1.78-3.54,0,0).rotated(Vector3.UP,-i*2.4+PI/2)
			m.ball(p+offset,Vector3(2.48,random.randf_range(1,2.4),2.48),Color("fff7ec"),9,6)
	clouds = m.instance(parent)
	clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 7:
		m = Shapes.new()
		var tint := Color("f45347") if i%2 else Color("1e80b0")
		m.disk(0,-0.146,0,0.46,0.404,tint,0.791,9)
		m.disk(0,0.258,0,0.812,0.091,CREAM,-1,9)
		m.disk(0,0.319,0,0.044,2.331,Color("744122"))
		for side in [-1,1]:
			var a := Vector3(0.046*side,0.514,0)
			var b := Vector3(0.87*side,0.514,0)
			var c := Vector3(0.046*side,2.49 if side==1 else 2.013,0)
			for normal in [Vector3.BACK,Vector3.FORWARD]:
				m._triangle(a,b,c,CREAM if side==1 else Color("ffc435"),normal)
		m.box(Vector3(0.263,2.597,0),Vector3(0.497,0.238,0.021),tint)
		boats.append(m.instance(parent))


func animate(delta: float) -> void:
	time += delta
	clouds.rotation.y = time*0.006
	for i in boats.size():
		var a := i*TAU/boats.size()+time*0.027+0.345
		var boat := boats[i]
		boat.position = Vector3(sin(a)*(18+i),-0.47+0.061*sin(time*2+i),cos(a)*(16+i))
		boat.rotation = Vector3(0.048*sin(time*2.1+i),a,0.094*sin(time*2.3+i))
