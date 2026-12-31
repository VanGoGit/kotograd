extends Node3D
## Один скелет для мэра, жителей и гостей. +Z — мордочка, начало координат у лап.
const Defs = preload("res://scripts/defs.gd")
const INK := Color("292035")
const MILK := Color("fff4db")
const TUXEDO := Color("242432")
const BOW := Color("11111b")
const SIZE := 0.73
const OUTFITS := ["Смокинг", "Моряк", "Дождевик", "Гавайка", "Джентльмен"]
const JACKETS := [TUXEDO, Color("2c6097"), Color("ffbe18"), Color("0d9986"), MILK]
const Outfits = preload("res://scripts/harbor/outfits.gd")
const Clothes = preload("res://scripts/harbor/people_clothes.gd")
const Studio = preload("res://scripts/harbor/studio.gd")
const Face = preload("res://scripts/harbor/people_face.gd")
const CHEER_SECONDS := 0.84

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
var coat_name := ""
var outfit := ""
var female := false
var winter := false
var _style := -1
var _jacket: Color
var eyes: MeshInstance3D
var face: Face
var accessory: MeshInstance3D
var held: MeshInstance3D
var cache: Dictionary
var prop := ""
var heading := 0.0
var corner := Vector2.INF
var _cheer_left := 0.0
var resting := ""
var settle := 0.0
var _off_time := 0.0
var _off_start := Vector3.ZERO


func setup(coat: String, jacket: Color, mayor := false) -> void:
	# У мэра свои лацканы, бабочка, запонки и набор костюмов.
	dress({},coat,jacket,0 if mayor else -1)


func dress(shared: Dictionary, coat: String, jacket: Color, style: int) -> void:
	_rig(shared)
	_coat(coat,false)
	_dress(jacket,style)


func set_outfit(index: int) -> void:
	if index<0 or index>=JACKETS.size():
		return
	_dress(JACKETS[index],index)


func set_winter(on: bool) -> void:
	if winter == on:
		return
	winter = on
	# Обновляем только сетки. Положение лап, поза и выбранный наряд сохраняются.
	if not body:
		return
	if outfit.is_empty():
		_dress(_jacket,_style)
	else:
		_uniform()


func set_coat(coat: String) -> void:
	if Defs.CAT_COLORS.has(coat):
		_coat(coat,female)


func _rig(shared: Dictionary) -> void:
	cache = shared
	if not cache.has("paint"):
		cache.paint = Studio.ink()
	scale = Vector3.ONE*SIZE
	body = Node3D.new()
	add_child(body)
	head = _piece(body,Vector3(0,1.106,0))
	eyes = _piece(head,Vector3(0,0.015,0))
	face = Face.new(head,eyes)
	tail = _piece(body,Vector3(0,0.34,-0.18))
	shirt = _piece(body,Vector3.ZERO)
	_limbs()


func _piece(parent: Node3D, p: Vector3) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.material_override = cache.paint
	piece.position = p
	parent.add_child(piece)
	return piece


func _limbs() -> void:
	for s in [-1,1]:
		var arm := _piece(body,Vector3(s*0.289,0.668,0))
		arm.rotation.z = s*0.14
		arms.append(arm)
		feet.append(_piece(self,Vector3(s*0.142,0.36,0)))


func _cloth(key: String, tint: Color) -> Mesh:
	return Studio.recolor(key,{} if tint == Color("19334b") else {"19334b":tint})


func _dye(sleeves: Color, pants: Color, short_sleeve := false) -> void:
	var arm: Mesh
	var leg: Mesh
	if winter:
		# Белые лапки на сетках рукава и штанины становятся варежками и сапожками.
		var mittens: Color = Clothes.SCARLET if _style >= 0 else Clothes.wool(coat_name)[0]
		arm = Studio.recolor("cat_arm",{"19334b":sleeves,"fff1cd":mittens})
		leg = Studio.recolor("cat_leg",{"19334b":pants,"fff1cd":Color("814038"),"ff8173":INK})
	else:
		arm = _cloth("wear_short_sleeve" if short_sleeve else "cat_arm",sleeves)
		leg = _cloth("cat_leg",pants)
	for i in 2:
		arms[i].mesh = arm
		feet[i].mesh = leg


func _dress(jacket: Color, style: int) -> void:
	_style = style
	_jacket = jacket
	var tint := Color("19334b") if jacket == TUXEDO else jacket
	var pants := Color("19334b")
	match style:
		0,4:
			# Смокинг и светлый костюм отличаются расцветкой лацканов.
			shirt.mesh = _cloth("cat_jacket",tint) if style == 0 else Studio.recolor(
					"cat_jacket",{"19334b":tint,"355975":Color("bd946c")})
		1:
			shirt.mesh = Clothes.shirt("sailor",tint,BOW,MILK,pants)
		2:
			pants = Color("316c83")
			shirt.mesh = Clothes.shirt("raincoat",tint,Color("ee8d10"),MILK,pants)
		3:
			pants = Color("ce894e")
			shirt.mesh = Clothes.shirt("aloha",tint,Color("ff7e77"),MILK,pants)
		_:
			# Попутчик в автобусе или на катере.
			pants = fur
			shirt.mesh = Clothes.shirt("tee",tint,tint,MILK,pants)
	if winter:
		if not accessory:
			accessory = _piece(head,Vector3.ZERO)
			accessory.material_overlay = head.material_overlay
		if style >= 0:
			accessory.mesh = Studio.recolor("hat_nightcap",{Clothes.COAT:Clothes.SCARLET})
			# Белый помпон свисает перед ухом, не закрывая мордочку.
			accessory.rotation.y = -0.5
			accessory.scale = Vector3.ONE*1.1
		else:
			accessory.mesh = Clothes.beanie(coat_name)
		Clothes._fit(shirt,[shirt.mesh,Clothes.scarf(coat_name,style >= 0)])
	elif accessory:
		accessory.free()
		accessory = null
		Clothes._fit(shirt,[shirt.mesh])
	_dye(tint,pants,style == 3)


func wear(shared: Dictionary, coat: String, key: String, is_female := false) -> void:
	if not body:
		_rig(shared)
		accessory = _piece(head,Vector3.ZERO)
	var new_coat := coat != coat_name
	if new_coat or female != is_female:
		_coat(coat,is_female)
	if outfit == key and not (winter and new_coat):
		return
	outfit = key
	_uniform()


func _uniform() -> void:
	var o := Outfits.outfit(outfit)
	var winter_coat := coat_name if winter else ""
	# Летние уборы из рабочей формы меняем на шапку того же цвета.
	# Сохраняем защитные каски и головные уборы, которые выбрал игрок.
	if winter and o.get("hat","") in ["straw","sombrero","band"] and not outfit.contains("+%s:" % o.hat):
		o = o.duplicate()
		o.hat = "beanie"
	Clothes.headwear(accessory,o,winter_coat)
	var cut := Clothes.uniform(shirt,o,outfit,winter_coat)
	var short_sleeve := cut in ["aloha","surfshirt","tee","sundress","guayabera"]
	_dye(Color(o.s),MILK if o.get("dress",false) and not winter else Color(o.l),short_sleeve)


func _coat(coat: String, is_female: bool) -> void:
	coat_name = coat
	female = is_female
	var look := portrait(coat, female)
	fur = look.fur
	stripe = look.stripe
	head.mesh = look.head
	eyes.mesh = look.eyes
	tail.mesh = Studio.recolor("cat_tail",look.palette)


## У пешехода и водителя одна и та же мордочка, включая рисунок шерсти и глаза.
static func portrait(coat: String, is_female: bool) -> Dictionary:
	var color: Dictionary = Defs.CAT_COLORS.get(coat,Defs.CAT_COLORS.ginger)
	var pattern: String = color.get("pat","")
	if coat == "siamese":
		pattern = "mask"
	elif coat == "calico":
		pattern = "patch"
	# Перекрашиваем размеченные в Blender грани. Смена шерсти не трогает позу и одежду.
	var main := Color("ffab47") if coat == "ginger" else Color(color.a)
	var accent := Color("ce532b") if coat == "ginger" else Color(color.b)
	var palette := {} if coat == "ginger" else {"ffab47":main,"ce532b":accent}
	if pattern == "patch":
		palette["674962"] = INK if coat == "calico" else main
	var shape := "cat_head" if pattern in ["","stripes"] else "cat_head_"+pattern
	var mask := accent if pattern == "mask" else main
	var eye_mesh := Studio.recolor("cat_eyes_lash" if is_female else "cat_eyes",
			{"43283a":MILK} if mask.get_luminance() < 0.43 else {})
	return {"head": Studio.recolor(shape,palette), "eyes": eye_mesh,
			"fur": main, "stripe": accent, "palette": palette}


func carry(key: String) -> void:
	if prop == key:
		return
	if prop != "":
		release_grip()
	prop = key
	var model := Studio.mesh("prop_"+key) if key != "" else null
	if model == null:
		if held:
			held.hide()
		return
	if not held:
		held = _piece(body,Vector3.ZERO)
	held.mesh = model
	held.show()


func release_grip() -> void:
	for i in 2:
		arms[i].position.z = 0.0
		arms[i].scale = Vector3.ONE
		arms[i].rotation = Vector3(0,0,(i*2-1)*.14)


func grip(i: int, point: Vector3) -> void:
	# Центр лапки лежит на оси -Y рукава. Когда предмет поднят к мордочке,
	# подаём плечо вперёд и тянемся к его краю, сохраняя размер предмета.
	var arm := arms[i]
	arm.position.z = clampf(point.z-.34,0,.139)
	var delta := point-arm.position
	arm.basis = Basis(Quaternion(Vector3.DOWN,delta.normalized())).scaled_local(
			Vector3(1,clampf(delta.length()/.313,.96,1.42),1))


func lift_prop(lift: float) -> void:
	var view := prop in ["camera","binoculars","mirror","book","program"]
	var top := held.mesh.get_aabb().end.y
	var high := .835 if view else .963-top
	held.position = Vector3(.321,.447,.443).lerp(Vector3(.104,high,.616),lift)
	held.rotation.x = -.089*lift
	grip(1,held.position+Vector3(.09,.051,-.079))


func celebrate() -> void:
	_cheer_left = CHEER_SECONDS


func stand() -> void:
	_off_time = 0.0
	resting = ""
	settle = 0.0
	_reset_pose()


func _reset_pose() -> void:
	body.position = Vector3.ZERO
	body.rotation = Vector3.ZERO
	tail.rotation = Vector3.ZERO
	release_grip()
	for i in 2:
		feet[i].position = Vector3((i*2-1)*0.142,0.36,0)


func step_off(from: Vector3) -> void:
	_off_time = 0.28
	_off_start = from-position


func _dismount(delta: float) -> void:
	if _off_time <= 0.0:
		return
	_off_time = maxf(0.0,_off_time-delta)
	var t := _off_time/0.28
	var offset := basis.inverse()*(_off_start*smoothstep(0,1,t)+Vector3.UP*0.16*sin(t*PI))
	body.position += offset
	for foot in feet:
		foot.position += offset


func animate(delta: float, speed: float) -> void:
	if resting != "":
		stand()
	elif _off_time > 0:
		_reset_pose()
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
	# Жест накладывается на походку. Положение мэра и управление не меняются.
	_cheer_left = maxf(0.0, _cheer_left-delta)
	var t := 1.0 - _cheer_left/CHEER_SECONDS
	var joy := smoothstep(0.0,0.23,t) * (1.0-smoothstep(0.60,1.0,t))
	head.rotation.z = 0.22*joy
	head.rotation.x -= 0.16*joy
	arms[1].rotation.x *= 1.0-joy
	arms[1].rotation.z = 0.14 + joy*(1.82 + 0.21*sin(t*TAU*2.0))
	tail.rotation.y = lerpf(tail.rotation.y,-0.48 + 0.79*sin(t*TAU*2.35),joy)
	face.animate(clock,sin(stride)*clampf(speed,0,1),joy)
	_dismount(delta)


const WALK_RATE := 10.0


func walk_step() -> int:
	return floori(clock * WALK_RATE / PI)


func pose(time: float, walk := false, sit := false, sleep := false, dance := false, pet := false, raise := false) -> void:
	if resting != "":
		stand()
	elif _off_time > 0:
		_reset_pose()
	var dt := maxf(0,time-clock)
	clock = time
	var step := sin(time*WALK_RATE) if walk else 0.0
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
	face.animate(clock,step,1.0 if pet else hop,sleep,sit)
	for i in 2:
		var swing := step if i == 0 else -step
		feet[i].position.y = 0.36+hop*0.137+rest
		feet[i].rotation.x = -1.32 if sit or sleep else 0.78*swing
		arms[i].rotation.x = -1.83 if dance else -0.56 if sit else -0.65*swing
		arms[i].rotation.z = (-1 if i == 0 else 1)*(0.153+hop*0.74)
	if held and held.visible:
		arms[1].rotation.x = -1.15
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
				lift_prop(1.0 if raise else 0.0)
	_dismount(dt)


## Общий финальный шаг и поза для мэра и горожан. Якорь стоит на поверхности
## сиденья, а у когтеточки — перед обмоткой, лицом к ней.
func use_furniture(kind: String, anchor: Vector3, yaw: float, dt: float, pet := false) -> void:
	var gap := Vector2(position.x-anchor.x,position.z-anchor.z).length()
	if gap > 0.62 and resting != kind:
		var toward := Vector3(anchor.x,position.y,anchor.z)
		rotation.y = lerp_angle(rotation.y,atan2(toward.x-position.x,toward.z-position.z),1-exp(-16*dt))
		position = position.move_toward(toward,dt*4.4)
		pose(clock+dt,true)
		return
	if resting != kind:
		stand()
		resting = kind
		_cheer_left = 0
		carry("")
	var last := settle
	settle = minf(1,settle+dt*2.7)
	var blend := (settle-last)/maxf(0.0001,1.0-last) if last < 1 else 1.0-exp(-9*dt)
	position = position.lerp(anchor,blend)
	rotation.y = lerp_angle(rotation.y,yaw,blend)
	clock += dt
	if kind == "cattree":
		_scratch(pet)
	else:
		_sit(kind == "cushion",pet)


func _sit(sleeping: bool, pet: bool) -> void:
	var k := smoothstep(0.0,1.0,settle)
	var breath := sin(clock*2.6)
	var swing := sin(clock*3.65)
	var hop := sin(PI*settle)*0.26
	body.position.y = hop+k*(-0.211+breath*0.012)
	body.rotation.x = k*(0.206 if sleeping else -0.042)
	body.rotation.z = k*breath*0.026
	head.rotation = Vector3(0.225 if sleeping else -0.086+breath*0.048,
			sin(clock*1.25)*(0.056 if sleeping else 0.32),-0.26 if pet else 0.19 if sleeping else 0.083*breath)
	tail.rotation.y = -1.78 + (0.055 if sleeping else 0.18)*swing
	for i in 2:
		var side := i*2-1
		feet[i].position.y = 0.36+hop-k*0.20
		feet[i].rotation.x = k*(-1.32 if sleeping else -1.19+side*0.22*swing)
		arms[i].rotation.x = k*(-1.04 if sleeping else -0.65+0.07*breath)
		arms[i].rotation.z = side*(0.13-0.32*k)
	face.animate(clock,0,1.0 if pet else 0.0,sleeping,true)


func _scratch(pet: bool) -> void:
	var k := smoothstep(0.0,0.85,settle)
	# Две лапы по очереди проводят по верёвке. Короткая пауза между сериями.
	var t := fposmod(clock,2.4)
	var strokes := smoothstep(0,0.18,t)*(1-smoothstep(1.75,2.05,t))
	var step := sin(t*TAU*2.42)*strokes
	body.position.y = k*(0.028-0.032*step*step)
	body.rotation.z = k*step*0.058
	body.rotation.x = -k*(0.09-0.038*strokes)
	head.rotation = Vector3(-0.06-0.102*step*step,-0.46+0.14*step,0.094*step)
	tail.rotation.y = -0.39+0.52*sin(clock*4.1)
	tail.rotation.x = k*(0.18+0.12*strokes)
	for i in 2:
		var side := i*2-1
		var stroke := side*step
		feet[i].rotation.x = 0.0
		feet[i].position.z = -k*0.083
		arms[i].rotation = Vector3(-k*(1.34+0.27*strokes+0.53*stroke),-side*k*0.21,0)
		arms[i].position.z = k*(0.157+0.052*stroke*stroke)
		arms[i].scale.y = 1.0+0.27*k
	face.animate(clock,step,1.0 if pet else 0.0,false,false,true)
