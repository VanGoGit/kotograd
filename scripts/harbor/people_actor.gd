extends "res://scripts/island/cat.gd"
## Один скелет для мэра, жителей и гостей. +Z — мордочка, начало координат у лап.
const Sprites = preload("res://scripts/sprites.gd")
const Clothes = preload("res://scripts/harbor/people_clothes.gd")

var coat_name := ""
var outfit := ""
var female := false
var eyes: MeshInstance3D
var accessory: MeshInstance3D
var held: MeshInstance3D
var cache: Dictionary
var prop := ""
var heading := 0.0


func setup(coat: String, jacket: Color, mayor := false) -> void:
	# У мэра свои лацканы, бабочка, запонки и набор костюмов из островной версии.
	_rig({})
	_coat(coat,false)
	_dress(jacket,0 if mayor else -1)


func set_coat(coat: String) -> void:
	if Defs.CAT_COLORS.has(coat):
		_coat(coat,female)


func _rig(shared: Dictionary) -> void:
	cache = shared
	if not cache.has("paint"):
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.roughness = 1.0
		paint.metallic_specular = 0.0
		cache.paint = paint
	scale = Vector3.ONE*SIZE
	body = Node3D.new()
	add_child(body)
	head = _piece(body,Vector3(0,1.106,0))
	eyes = _piece(head,Vector3(0,0.015,0))
	tail = _piece(body,Vector3(0,0.34,-0.18))


func _piece(parent: Node3D, p: Vector3) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.material_override = cache.paint
	piece.position = p
	parent.add_child(piece)
	return piece


func _shape(key: String, make: Callable) -> Mesh:
	if cache.has(key):
		return cache[key]
	var m := Shapes.new()
	make.call(m)
	if m.vertices.is_empty():
		cache[key] = null
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = m.vertices
	arrays[Mesh.ARRAY_NORMAL] = m.normals
	arrays[Mesh.ARRAY_COLOR] = m.colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	# Не сохраняем навсегда все сочетания цветов, примеренные в гардеробе.
	if cache.size() >= 512:
		var oldest: String = cache.keys()[1]
		cache.erase(oldest)
	cache[key] = mesh
	return mesh


func wear(shared: Dictionary, coat: String, key: String, is_female := false) -> void:
	if not body:
		_rig(shared)
		accessory = _piece(head,Vector3.ZERO)
		shirt = _piece(body,Vector3.ZERO)
		for s in [-1,1]:
			var arm := _piece(body,Vector3(s*0.289,0.668,0))
			arm.rotation.z = s*0.14
			arms.append(arm)
			feet.append(_piece(self,Vector3(s*0.142,0.36,0)))
	if coat != coat_name or female != is_female:
		_coat(coat,is_female)
	if outfit == key:
		return
	outfit = key
	var o := Sprites.outfit(key)
	accessory.mesh = _shape("hat/"+key,Clothes.cap.bind(o))
	shirt.mesh = _shape("shirt/"+key,Clothes.torso.bind(o,key))
	var leg := "fff4db" if o.get("dress",false) else str(o.l)
	for i in 2:
		arms[i].mesh = _shape("arm/"+o.s,_limb.bind(Color(o.s),true))
		feet[i].mesh = _shape("leg/"+leg,_limb.bind(Color(leg),false))


func _coating() -> Dictionary:
	return Defs.CAT_COLORS.get(coat_name,Defs.CAT_COLORS.ginger)


func _coat(coat: String, is_female: bool) -> void:
	coat_name = coat
	female = is_female
	var color := _coating()
	fur = Color(color.a)
	stripe = Color(color.b)
	head.mesh = _shape("face/"+coat,_face)
	eyes.mesh = _shape("eyes/"+color.get("e","292035")+str(female),_eyes)
	tail.mesh = _shape("tail/"+coat,_tail)


func _face(m: Shapes) -> void:
	var pattern: String = _coating().get("pat","")
	if coat_name == "siamese":
		pattern = "mask"
	elif coat_name == "calico":
		pattern = "patch"
	m.ball(Vector3.ZERO,Vector3(0.536,0.441,0.454),fur,16,10)
	for side in [-1,1]:
		var inner := Vector3(0.103*side,0.308,0.115)
		var outer := Vector3(0.491*side,0.105,0.118)
		var tip := Vector3(0.424*side,0.62,0.015)
		var back := Vector3(0.336*side,0.2,-0.275)
		var ear := stripe if pattern == "mask" or (pattern == "patch" and side < 0) else fur
		if coat_name == "calico" and side > 0:
			ear = INK
		if pattern == "fold":
			tip = Vector3(0.525*side,0.304,0.238)
		if pattern == "bald":
			tip.x *= 1.21
		m._triangle(outer,inner,tip,ear,Vector3.BACK)
		m._triangle(inner,back,tip,ear.darkened(0.12),Vector3(-side,0,-1))
		m._triangle(outer,back,tip,ear,Vector3(side,0,-1))
		m._triangle(outer,inner,back,ear,Vector3.DOWN)
		if pattern != "fold":
			m._triangle(Vector3(0.225*side,0.284,0.19),Vector3(0.431*side,0.19,0.14),
				tip.lerp(inner,0.21)+Vector3.BACK*0.052,Color("fa8c82"),Vector3.BACK)
		match pattern:
			"patch":
				if side < 0 or coat_name == "calico":
					m.ball(Vector3(0.23*side,0.145,-0.036),Vector3(0.268,0.258,0.406),ear,10,6)
			"tux":
				m.ball(Vector3(0.096*side,-0.177,0.266),Vector3(0.224,0.204,0.174),stripe,8,5)
			"mask":
				m.ball(Vector3(0.164*side,0.01,0.309),Vector3(0.21,0.181,0.127),stripe,9,5)
			"spots":
				for i in 5:
					var v := Vector3(side*0.454,0.11*(i%2),0).rotated(Vector3.UP,0.48*i)
					m.ball(v,Vector3.ONE*0.083,stripe,6,4)
			"bald", "fold":
				pass
			_:
				for i in (3 if pattern == "stripes" else 2):
					m.ball(Vector3(side*0.473,0.115-i*0.115,-0.057),Vector3(0.071,0.042,0.242),stripe,8,4)
		# Щёчки и тёмные кончики усов остаются видны и на светлой набережной.
		m.ball(Vector3(side*0.104,-0.126,0.401),Vector3(0.146,0.11,0.074),MILK,9,5)
		m.box(Vector3(side*0.31,-0.081,0.357),Vector3(0.106,0.039,0.03),Color("ff988d"),Basis(Vector3.UP,0.51*side))
		for s in [-1,1]:
			m.rod(Vector3(0.282*side,-0.139+s*0.031,0.373),Vector3(0.58*side,-0.141+s*0.082,0.326),0.01,INK,0.004,4)
		m.rod(Vector3(0,-0.141,0.481),Vector3(0.055*side,-0.16,0.481),0.011,INK,-1,4)
	if pattern in ["","stripes","spots"]:
		for x in [-0.129,0.0,0.129]:
			m.ball(Vector3(x,0.327,0.23),Vector3(0.04,0.094,0.116),stripe,7,4)
			m.ball(Vector3(x,0.184,-0.365),Vector3(0.05,0.132,0.057),stripe,7,4)
	m.rod(Vector3(0,-0.09,0.48),Vector3(0,-0.142,0.48),0.01,INK,-1,4)
	m.rod(Vector3(0,-0.108,0.486),Vector3(0,-0.052,0.486),0.018,Color("844252"),0.056,4)


func _eyes(m: Shapes) -> void:
	var iris := Color(_coating().get("e","292035"))
	for s in [-1,1]:
		var p := Vector3(0.203*s,0,0.423)
		m.ball(p,Vector3(0.078,0.096,0.035),iris,9,5)
		m.ball(p+Vector3(0,0.012,0.022),Vector3(0.057,0.075,0.032),INK,8,5)
		m.box(p+Vector3(0.013,0.043,0.054),Vector3.ONE*0.031,Color.WHITE)
		if female:
			m.rod(p+Vector3(0.042*s,0.047,0.022),p+Vector3(0.095*s,0.087,0.011),0.016,INK,0.007,4)


func _tail(m: Shapes) -> void:
	var prev := Vector3.ZERO
	for i in 6:
		var t := (i+1)/6.0
		var point := Vector3(0.105*sin(PI*t),0.365*t*t,-0.5*sin(t*1.76))
		var tint := MILK if i == 5 else (stripe if i%2 == 0 else fur)
		m.rod(prev,point,0.073,tint,-1,6)
		m.ball(point, Vector3.ONE*0.075,tint,6,3)
		prev = point


func _limb(m: Shapes, tint: Color, arm: bool) -> void:
	if arm:
		m.ball(Vector3(0,-0.158,0),Vector3(0.118,0.176,0.115),tint,8,4)
		m.ball(Vector3(0,-0.293,0.015),Vector3(0.113,0.106,0.109),MILK,8,4)
	else:
		m.ball(Vector3(0,-0.145,0),Vector3(0.124,0.177,0.124),tint,8,4)
		m.ball(Vector3(0,-0.255,0.043),Vector3(0.14,0.105,0.175),MILK,8,4)


func _prop(m: Shapes, src: Texture2D) -> void:
	if prop == "hammer":
		m.disk(0,-0.08,0,0.033,0.402,Color("a25b35"))
		m.box(Vector3(0,0.33,0),Vector3(0.14,0.118,0.29),Color("52485e"))
		return
	var img := src.get_image()
	var unit := 0.083
	for x in img.get_width():
		for y in img.get_height():
			var c := img.get_pixel(x,y)
			if c.a > 0.5:
				m.box(Vector3((x-img.get_width()*0.5+0.5)*unit,(img.get_height()-y)*unit,0),Vector3(unit,unit,0.12),c)
	if prop == "balloon":
		m.disk(0,-0.617,0,0.012,0.646,MILK,-1,4)


func carry(key: String, src: Texture2D = null) -> void:
	if prop == key:
		return
	prop = key
	if key == "" or (not src and key != "hammer"):
		if held:
			held.hide()
		return
	if not held:
		held = _piece(body,Vector3.ZERO)
	held.mesh = _shape("prop/"+key,_prop.bind(src))
	held.show()


func animate(delta: float, speed: float) -> void:
	super.animate(delta,speed)
	_blink(false)


func _blink(shut: bool) -> void:
	var open := clampf(absf(fposmod(clock+1.3,4.87)-2.4)*12.0,0.095,1.0)
	eyes.scale.y = 0.095 if shut else open


func pose(time: float, walk := false, sit := false, sleep := false, dance := false, pet := false, raise := false) -> void:
	clock = time
	var step := sin(time*10.0) if walk else 0.0
	var hop := absf(sin(time*6.4)) if dance or pet else 0.0
	var breath := sin(time*2.9)
	var rest := -0.216 if sleep or sit else 0.0
	var bob := absf(step)*0.064+hop*0.137
	body.position.y = bob+rest+breath*0.013
	body.rotation.z = step*0.049+hop*0.102
	body.rotation.x = 0.328 if sleep else -0.064 if walk else 0.0
	head.rotation.y = sin(time*1.45)*(0.026 if walk else 0.23)
	head.rotation.z = 0.341 if sleep else -0.225 if pet else 0.044*breath
	head.rotation.x = 0.219 if sleep else -0.232 if pet else -0.071+0.045*breath
	tail.rotation.y = -0.52+sin(time*3.2)*(0.126 if sleep else 0.57)
	_blink(sleep or pet)
	for i in 2:
		var swing := step if i == 0 else -step
		feet[i].position.y = 0.36+hop*0.137+rest
		feet[i].rotation.x = -1.32 if sit or sleep else 0.78*swing
		arms[i].rotation.x = -1.83 if dance else -0.56 if sit else -0.65*swing
		arms[i].rotation.z = (-1 if i == 0 else 1)*(0.153+hop*0.74)
	if held and held.visible:
		arms[1].rotation.x = -1.15 if not raise else -1.88
		held.rotation.x = 0.0
		held.position = Vector3(0.369,0.461,0.411)
		match prop:
			"hammer":
				var hit := sin(time*PI*4.0)
				arms[1].rotation.x = -1.425+hit*0.765
				held.position = arms[1].position+arms[1].basis*Vector3(0,-0.329,0.057)
				held.rotation.x = hit*0.824+0.705
			"balloon":
				held.position += Vector3(0.305,0.71+0.068*breath,0)
			"music":
				held.position += Vector3(0.31,0.376+fposmod(time*0.6,1.0),0)
			_:
				if raise:
					held.position = Vector3(0.142,0.843,0.53)
					held.rotation.x = -0.137
