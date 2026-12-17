extends RefCounted
const Shapes = preload("res://scripts/island/shapes.gd")
const Scenery = preload("res://scripts/island/scenery.gd")
const RADII := Vector2(60,50)
const PIER_START := 42
const PIER_END := 58
const RING := Vector2i(34,26)
const WALK_EDGE := 0.855
const SAND := Color("ffdb91")
const CREAM := Color("ffefd1")
const LAWN := Color("92cf54")
const PAVING := [Color("f7c589"),Color("ffcf96"),Color("fbca90"),Color("fbc58b")]
var random := RandomNumberGenerator.new()
var sea := ShaderMaterial.new()
var boats: Array[Node3D] = []
var clouds: MeshInstance3D
var scenery := Scenery.new()
var wind := 0.0
var time := 0.0


static func radius(x: float, z: float) -> float:
	return (Vector2(x,z)/RADII).length()


static func shore(angle: float) -> Vector3:
	return Vector3(RADII.x*cos(angle),0,RADII.y*sin(angle))


static func scenic_blocked(x: int, z: int) -> bool:
	return Scenery.blocked(Vector2i(x,z))


static func road(x: int, z: int) -> bool:
	var avenue := (absi(x)<=1 and z>=-6 and z<PIER_START) or (absi(z-1)<=1 and absi(x)<=23)
	var square := (z==-5 and absi(x)<7) or (absi(x)<=2 and z>=-4 and z<=-1)
	var blocks := (absi(x) in [7,15] and absi(z)<=12) or (absi(z)==12 and absi(x)<=15)
	# Объездная и продолжение проспекта лежат целиком за пределами старых участков.
	var ring := (absi(x)==RING.x and absi(z)<=RING.y) or (absi(z)==RING.y and absi(x)<=RING.x)
	return avenue or square or blocks or ring or (x==0 and z>=-19 and z<=-12)


func paver(m: Shapes, p: Vector3, width: float, tint: Color) -> void:
	# Плашки лежат на сплошной подложке, достаточно нарисовать верхнюю грань.
	var a := Vector3.RIGHT*width*0.5
	var b := Vector3.BACK*0.241
	m.face(p-a-b,p-a+b,p+a+b,p+a-b,tint,Vector3.UP)


func meadow(parent: Node3D, blank: bool) -> void:
	# Низкую траву рисуем только вокруг камеры. Фрагменты скрываются под мощением.
	var extent := Vector2i(RADII)
	for left in range(-extent.x,extent.x,20):
		for top in range(-extent.y,extent.y,20):
			var m := Shapes.new()
			var center := Vector3(left+10,0,top+10)
			m.frame.origin = -center
			for j in 322:
				var x := left+random.randf()*20
				var z := top+random.randf()*20
				if radius(x,z)>WALK_EDGE or (not blank and road(roundi(x),roundi(z))):
					continue
				var tint := Color("aadb58") if j%2 else Color("75bd46")
				var p := Vector3(x,0.006,z)
				var a := Vector3.RIGHT.rotated(Vector3.UP,random.randf()*PI)*random.randf_range(0.06,0.175)
				var b := a.cross(Vector3.UP)*0.68
				m.face(p+a,p+b,p-a,p-b,tint,Vector3.UP)
				if j%4:
					continue
				for k in 3:
					var d := a.rotated(Vector3.UP,k*TAU/3)
					var w := d.cross(Vector3.UP)*0.21
					m._triangle(p+w,p-w,p+d*0.73+Vector3.UP*0.036,Color("549c42"),Vector3.UP)
				if j%8==0:
					var flower := Color("fff5be") if j%16 else Color("ff7b55")
					var bud := p+Vector3.UP*0.028
					m.face(bud+a*0.45,bud+b*0.65,bud-a*0.45,bud-b*0.65,flower,Vector3.UP)
			if not m.vertices.is_empty():
				var patch := m.instance(parent)
				patch.position = center
				patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				patch.visibility_range_end = 42.0


func build(parent: Node3D, blank := false) -> void:
	random.seed = 97
	var ocean := MeshInstance3D.new()
	ocean.mesh = PlaneMesh.new()
	ocean.mesh.size = Vector2(470,470)
	ocean.mesh.subdivide_width = 135
	ocean.mesh.subdivide_depth = 135
	ocean.position.y = -0.51
	sea.shader = preload("res://scripts/island/sea.gdshader")
	sea.set_shader_parameter("island_radii",RADII)
	ocean.material_override = sea
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ocean)
	var m := Shapes.new()
	# Плоская лужайка, край дёрна и несколько полос мокрого песка.
	for i in 128:
		var a := i*TAU/128
		var b := (i+1)*TAU/128
		var u := shore(a)
		var v := shore(b)
		var r := 0.885+0.014*sin(a*8)+0.011*cos(a*13)
		var s := 0.885+0.014*sin(b*8)+0.011*cos(b*13)
		m._triangle(Vector3.ZERO,u*r,v*s,LAWN,Vector3.UP)
		m.face(u*r,v*s,v*(s+0.013)+Vector3.DOWN*0.088,u*(r+0.013)+Vector3.DOWN*0.088,Color("79bb51"),Vector3.UP)
		m.face(u*(r+0.013)+Vector3.DOWN*0.088,v*(s+0.013)+Vector3.DOWN*0.088,
			v*1.026+Vector3.DOWN*0.236,u*1.026+Vector3.DOWN*0.236,SAND,Vector3.UP)
		m.face(u*1.026+Vector3.DOWN*0.236,v*1.026+Vector3.DOWN*0.236,
			v*1.058+Vector3.DOWN*0.75,u*1.058+Vector3.DOWN*0.75,Color("ffb472"),Vector3.UP)
	# Каменная набережная с бордюром.
	for z in range(-int(RADII.y),PIER_START):
		for x in range(-int(RADII.x),int(RADII.x)+1):
			if blank or not road(x,z):
				continue
			m.box(Vector3(x,0.008,z),Vector3(1,0.014,1),Color("e6ad7d"))
			for j in 2:
				var p := Vector3(x,0.030,z-0.25+j*0.5)
				var tint: Color = PAVING[random.randi()%4]
				var cut: float = [0.34,0.67][j]
				paver(m,p+Vector3.LEFT*(1.0-cut)*0.5,cut-0.016,tint)
				paver(m,p+Vector3.RIGHT*cut*0.5,0.984-cut,tint.lightened(0.032))
			for dir in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				if not road(x+dir.x,z+dir.y):
					m.box(Vector3(x+dir.x*0.47,0.037,z+dir.y*0.47),
						Vector3(0.126 if dir.x else 0.99,0.063,0.126 if dir.y else 0.99),CREAM)
	meadow(parent,blank)
	for i in 164:
		var a := random.randf()*TAU
		var p := shore(a)*random.randf_range(1.018,1.10)+Vector3.DOWN*0.372
		if absf(p.x)<1.9 and p.z>0:
			continue
		var size := random.randf_range(0.17,0.71)
		m.ball(p,Vector3(size,size*0.73,size*0.83),Color("9e99a5") if i%2 else Color("c2b6aa"),7,4)
	# Причал с кнехтами и канатами.
	var length := PIER_END-PIER_START+1
	for j in length*3:
		m.box(Vector3(0,-0.053,PIER_START+(j-1)/3.0),Vector3(2.07,0.15,0.314),Color("c27746") if j%2 else Color("dc9051"))
	for side in [-1,1]:
		var spans := roundi(length/1.47)
		var spacing := (length-0.14)/spans
		for i in spans+1:
			var p := Vector3(0.936*side,0.381,PIER_START-0.42+i*spacing)
			m.rod(p+Vector3.DOWN,p,0.108,Color("874932"))
			m.rod(p,p+Vector3.UP*0.071,0.119,CREAM)
			if i:
				var mid := p+Vector3(0,-0.157,-spacing*0.5)
				m.rod(p,mid,0.023,CREAM)
				m.rod(mid,p+Vector3.FORWARD*spacing,0.023,CREAM)
	# Дальние утёсы расставлены кольцом, чтобы панорама работала при поворотах.
	for i in 30:
		var a := i*2.4
		var p := Vector3(cos(a),0,sin(a))*random.randf_range(93,126)
		p.y = -1.51
		var size := random.randf_range(4,11)
		m.ball(p,Vector3(size,size*0.78,size),Color("79bdac"),9,5)
		m.ball(p+Vector3.RIGHT*size*0.85,Vector3(size*0.7,size*0.54,size*0.8),Color("659f9c"),8,4)
	m.instance(parent)
	m = Shapes.new()
	for i in 24:
		var p := Vector3(87*cos(i*2.4),random.randf_range(7.5,20),87*sin(i*2.4))
		for j in 5:
			var offset := Vector3(j*1.78-3.54,0,0).rotated(Vector3.UP,-i*2.4+PI/2)
			m.ball(p+offset,Vector3(2.48,random.randf_range(1,2.4),2.48),Color("fff7ec"),9,6)
	clouds = m.instance(parent)
	clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scenery.build(parent,RADII,blank)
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


func set_daylight(dusk: float, focus: Vector3, overview: bool, camera: Camera3D) -> void:
	sea.set_shader_parameter("evening",dusk)
	var sunset := 1.0-absf(2.0*dusk-1.0)
	clouds.material_override.albedo_color = Color.WHITE.lerp(Color("ffd2c3"),sunset)
	scenery.set_daylight(dusk,focus,overview,camera)


func animate(delta: float) -> void:
	time += delta
	wind += delta*0.012
	clouds.rotation.y = wind
	clouds.position.y = 0.65*sin(wind*4)
	scenery.animate(time)
	for i in boats.size():
		var a := i*TAU/boats.size()+time*0.027+0.345
		var boat := boats[i]
		boat.position = Vector3(sin(a)*(RADII.x+12+i),-0.47+0.061*sin(time*2+i),cos(a)*(PIER_END+5+i))
		boat.rotation = Vector3(0.048*sin(time*2.1+i),a,0.094*sin(time*2.3+i))
