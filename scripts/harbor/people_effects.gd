extends Node3D
## Значки из атласа 2D и частицы мира. Жизнью частиц управляет только KotoWorld.
const Shapes = preload("res://scripts/island/shapes.gd")
const Sprites = preload("res://scripts/sprites.gd")
const Defs = preload("res://scripts/defs.gd")
const Lettering = preload("res://scripts/harbor/lettering.gd")
const INK := Color("3b3045")
const PATTERNS := {
	"claws":["..#..#..#","..#..#..#",".#..#..#.",".#..#..#.","#..#..#..","#..#..#.."],
	"nap":["kkkkkkkk","k######k","kkkkk##k","...k##k.","..k##k..",".k##k...","k##kkkkk","k######k","kkkkkkkk"],
	"tutorial":["..kkk..","..k#k..","..k#k..","kkk#kkk","k#####k",".k###k.","..k#k..","...k..."],
	"note":["..###","..#.#","..#..","..#..","###..","###.."],
	"balloon":["..###..",".#####.","##oo###","##o####","#######",".#####.","..###..","...#...","..###..","...k...","....k..","...k...","..k...."],
	"flash":["...#...","...#...","..###..","#######","..###..","...#...","...#..."],
	"spark":[".#.","###",".#."], "dust":["##","##"], "petal":["##.",".##"],
	"drop":["#","#","#"], "smoke":["..###..",".#####.","#######","#######",".#####."],
	"firefly":[".o.","o#o",".o."], "confetti":["###","###"],
	"gull":["#.....#",".#...#.","..###.."], "glide":["###.###","..###.."],
	"bfly":["##.##","##k##",".#k#."],"flap":[".#.#.",".#k#.","..k.."],
	"rocket":[".#.","###","###",".o.",".o.",".o.",".o.",".o."],
}

var world
var stage
var icons := {}
var sprites: Array[Sprite3D] = []
var labels: Array[Label3D] = []
var floating_font := Lettering.body()
var used := 0
var count := 0
var flags: MeshInstance3D
var rockets := []
var beams: Array[MeshInstance3D] = []
var shadows := MultiMeshInstance3D.new()
var footprints: Array[Transform3D] = []


func setup(w, s) -> void:
	world = w
	stage = s
	for k in ["heart","z","sparkle"]:
		icons[k] = world.spr.small[k]
	icons.coin = world.spr.icons.coin
	for k in PATTERNS:
		var img := Sprites.grid(PATTERNS[k],{"#":"ffffff","k":"5a4058","o":"fff2c7"})
		icons[k] = ImageTexture.create_from_image(img)
	# Общее мягкое пятно для контактных теней и слабого ореола свечения.
	var roundel := Image.create_empty(32,32,false,Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var t := Vector2(x-15.5,y-15.5).length()/16.0
			roundel.set_pixel(x,y,Color(Color.WHITE,1.0-smoothstep(0.06,1.0,t)))
	icons.halo = ImageTexture.create_from_image(roundel)
	var shade := StandardMaterial3D.new()
	shade.albedo_color = Color(0.121,0.073,0.155,0.366 if world.mobile else 0.254)
	shade.albedo_texture = icons.halo
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.032,0.797)
	shadows.multimesh = MultiMesh.new()
	shadows.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	shadows.multimesh.mesh = plane
	shadows.material_override = shade
	shadows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadows)


func _wish(w: Dictionary) -> Texture2D:
	var key: String = "wish/"+w.k+"/"+w.get("t","")
	if icons.has(key):
		return icons[key]
	var img := Image.create_empty(21,22,false,Image.FORMAT_RGBA8)
	for border in 2:
		var c := Color("fff9e6") if border else INK
		img.fill_rect(Rect2i(2,2+border,17,17-2*border),c)
		img.fill_rect(Rect2i(border,4,21-2*border,13),c)
		img.fill_rect(Rect2i(1+border,3+border,19-2*border,15-2*border),c)
		img.fill_rect(Rect2i(9,18,3,3-border),c)
	img.set_pixel(10,21,INK)
	var source: Texture2D
	if w.k in ["pet","meet"]:
		source = icons.heart
	else:
		source = world.spr.tool_texture(w.get("t",""))
	if not source:
		source = world.spr.small.star
	var image := source.get_image().duplicate() as Image
	var factor := (8.0 if w.k == "meet" else 13.0)/maxi(image.get_width(),image.get_height())
	image.resize(maxi(1,roundi(image.get_width()*factor)),maxi(1,roundi(image.get_height()*factor)),Image.INTERPOLATE_NEAREST)
	var p := Vector2i((21-image.get_width())/2,(21-image.get_height())/2)
	if w.k == "meet":
		img.blend_rect(image,Rect2i(Vector2i.ZERO,image.get_size()),p-Vector2i(4,0))
		p += Vector2i(4,0)
	img.blend_rect(image,Rect2i(Vector2i.ZERO,image.get_size()),p)
	if w.k == "build":
		var sparkle: Image = icons.sparkle.get_image()
		img.blend_rect(sparkle,Rect2i(Vector2i.ZERO,sparkle.get_size()),Vector2i(16,0))
	icons[key] = ImageTexture.create_from_image(img)
	return icons[key]


func _stamp(tex: Texture2D, p: Vector3, w: float, color := Color.WHITE) -> void:
	if used >= sprites.size():
		var item := Sprite3D.new()
		item.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		item.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(item)
		sprites.append(item)
	var sprite := sprites[used]
	sprite.texture = tex
	sprite.position = p
	sprite.pixel_size = w/tex.get_width()
	sprite.modulate = color
	sprite.show()
	used += 1


func begin() -> void:
	used = 0
	count = 0
	footprints.clear()


func shade(p: Vector3, size := 1.0) -> void:
	footprints.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),p+Vector3.UP*0.027))


func furniture(cat) -> void:
	if cat.resting == "cattree" or cat.resting == "":
		shade(cat.position)
	if cat.settle < 0.9:
		return
	if cat.resting == "cushion":
		var rise := fposmod(cat.clock*0.65,1.0)
		_stamp(icons.nap,cat.position+Vector3(0.35+0.12*rise,1.04+0.35*rise,0),0.15+rise*0.07)
	elif cat.resting == "cattree":
		# Вспышка возле опускающейся лапы, без постоянной системы частиц.
		var t := fposmod(cat.clock,2.4)
		var phase := fposmod(t*2.42-0.25,1.0)
		var hit := fposmod(phase,0.5)
		if t < 1.9 and hit < 0.35:
			var paw := Vector3(0.34 if phase < 0.5 else -0.34,0.86-hit*0.85,0.54)
			_stamp(icons.claws,cat.transform*paw,0.16*sin(hit*PI/0.35),Color("fff0b0"))


func _shadow_pass() -> void:
	var mm := shadows.multimesh
	if mm.instance_count < footprints.size():
		mm.instance_count = maxi(16,footprints.size()*2)
	mm.visible_instance_count = footprints.size()
	for i in footprints.size():
		mm.set_instance_transform(i,footprints[i])


func mark(c: Dictionary, p: Vector3, selected: bool, wish: bool) -> void:
	if is_same(c,world.drawer.tut_cat) and not world.ui.zen:
		_stamp(icons.tutorial,p+Vector3.UP*(1.964+sin(world.anim_time*5.0)*0.13),0.689,Color("ff8fb1"))
		wish = false
	if selected:
		_stamp(icons.heart,p+Vector3.UP*(1.56+sin(world.anim_time*5.0)*0.064),0.36)
	if wish:
		var h := 2.19 if selected else 1.861
		var point := p+Vector3.UP*(h+sin(world.anim_time*2.0+c.id)*0.048)
		var width := minf(0.922,stage.camera.global_position.distance_to(point)*0.085)
		_stamp(_wish(c.wish),point,width)


func _premiere() -> void:
	var ev = world.events.active
	if ev == null or ev.kind != "premiere" or world.dark <= 0.05:
		for beam in beams:
			beam.hide()
		return
	if beams.is_empty():
		var cone := CylinderMesh.new()
		cone.height = 32
		cone.bottom_radius = 0.173
		cone.top_radius = 2.872
		cone.cap_bottom = false
		cone.cap_top = false
		cone.radial_segments = 12
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		for i in 2:
			var beam := MeshInstance3D.new()
			beam.mesh = cone
			beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			beam.material_override = paint
			add_child(beam)
			beams.append(beam)
	var origin: Vector3 = stage.at(ev.pos*16.0+Vector2(8,8))+Vector3.UP*2.23
	for i in beams.size():
		var beam := beams[i]
		beam.show()
		beam.material_override.albedo_color = Color(1.0,0.92,0.69,clampf(world.dark*0.33,0,0.146))
		beam.rotation.z = sin(world.anim_time*0.7+i*2.4)*0.45
		beam.rotation.x = cos(world.anim_time*0.42+i*2.6)*0.31
		beam.position = origin+beam.basis.y*16.0


func _party() -> void:
	var ev = world.events.active
	if ev == null or ev.kind not in ["beach","market","tourists"]:
		if flags:
			flags.hide()
		return
	if not flags:
		var m := Shapes.new()
		var colors := ["ff6b8b","ffd75e","7fc4e8","9ed8c8","c8a8ff"]
		for s in [-1,1]:
			m.disk(6.8*s,0,0,0.077,3.588,Color("946347"))
			m.ball(Vector3(6.8*s,3.622,0),Vector3.ONE*0.117,Color("ffd75e"),7,4)
		var prev := Vector3(-6.8,3.455,0)
		for i in range(1,17):
			var t := i/16.0
			var p := Vector3(13.6*t-6.8,3.455-0.779*sin(t*PI),0)
			m.rod(prev,p,0.022,INK,-1,4)
			var q := prev.lerp(p,0.5)+Vector3(0,-0.503,0.118)
			var tint := Color(colors[i%5])
			m._triangle(prev,p,q,tint,Vector3.BACK)
			m._triangle(prev,p,q,tint,Vector3.FORWARD)
			prev = p
		flags = m.instance(self)
	flags.position = stage.at(ev.pos*16+Vector2(8,8))
	flags.show()


func _particle(p: Dictionary, next: Array) -> void:
	var k: String = p.type
	var rgb := Color(p.get("col","ffffff"))
	var age: float = p.mx-p.life
	var alpha := minf(1,p.life/p.mx*2.0)
	# В 2D высота и глубина проецировались на одну ось. Восстанавливаем
	# точку старта из скорости и возраста, не меняя словарь частицы.
	var fall: float = age*(p.vy-0.5*p.get("g",0)*age)
	var z: float = p.y-fall
	var y := 1.364-fall*0.097
	var w := 0.294
	match k:
		"heart", "flash", "z":
			z += 12.0
			if k == "z" and p.mx > 1.7:
				z += 6.0
				y += 2.0
			if k == "flash":
				w = 0.989
		"coin":
			w = 0.459
			z += 14.0
			y += 1.873
		"smoke":
			w = 0.449+age*0.222
			z += 18.0
			y += 3.245
			alpha *= 0.567
			rgb = Color("efe7dc")
		"petal":
			w = 0.154
			y += 0.998
			rgb = Color("db9be9")
		"drop":
			z += 11.0
			w = 0.059
			rgb = Color("b0ebff")
		"dust":
			y -= 1.289
			w = 0.207
			rgb = Color("f5d399")
		"balloon":
			w = 0.571
		"confetti":
			# Цели в 2D бросают конфетти от верхней кромки экрана. У стадиона
			# та же частица живёт ровно 2.5 с и привязана к полю.
			if p.mx > 2.5:
				var area: Vector2 = world.view_size()
				var uv: Vector2 = (Vector2(p.x,p.y)-world.cam.position)/area+Vector2.ONE*0.5
				var screen: Vector2 = stage.camera.get_viewport().get_visible_rect().size*uv
				var point: Vector3 = stage.camera.project_position(screen,1.485)
				_stamp(icons.confetti,point,0.023 if int(p.life*8)%2 else 0.014,Color(rgb,alpha))
				return
			y += 3.767
			z += 30.0
			w = 0.186 if int(p.life*8)%2 else 0.091
		"firefly","bfly","gull":
			z = p.y
			y = 1.258+sin(age*4.417+p.ph)*0.309
			if k == "gull":
				if int(p.life*5+p.ph)%2:
					k = "glide"
				y += 3.141
				w = 0.836
			elif k == "bfly":
				if int(p.life*8)%2:
					k = "flap"
			else:
				w = 0.151+0.114*sin(age*6+p.ph)
				rgb = Color("f9fc75")
		"rocket":
			w = 0.336
			y = 0.825-fall*0.153
			alpha = 1.0
			next.append(Vector3(p.y+p.vy*p.life,z,world.anim_time+p.life+1.6))
		"spark":
			# Взрыв остаётся там, где взлетела ракета, даже после удаления
			# её из мира. Поддерживаем одновременные залпы разных цветов.
			var closest := 100.0
			var origin := z+84.0
			for r in rockets:
				if absf(r.x-z) < closest:
					closest = absf(r.x-z)
					origin = r.y
			y = 0.825+(origin-p.y)*0.153
			z = origin
			w = 0.343
		"sparkle":
			y += 0.466
	if not icons.has(k):
		return
	var position3: Vector3 = stage.at(Vector2(p.x,z))+Vector3.UP*maxf(0.055,y)
	if stage.camera.is_position_in_frustum(position3):
		if k in ["spark","firefly","rocket","flash"]:
			_stamp(icons.halo,position3,w*3.1,Color(rgb,alpha*0.352))
		_stamp(icons[k],position3,w,Color(rgb,alpha))


func _float_text(f: Dictionary) -> void:
	var age: float = f.mx-f.life
	var p: Vector3 = stage.at(f.pos+Vector2(0,14))+Vector3.UP*(2.521+age*0.863)
	if not stage.camera.is_position_in_frustum(p):
		return
	if count >= labels.size():
		var label := Label3D.new()
		label.font = floating_font
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 34
		label.outline_size = 9
		label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(label)
		labels.append(label)
	var txt := labels[count]
	count += 1
	var alpha := clampf(f.life*2.4,0,1)
	txt.text = f.text
	txt.position = p
	txt.pixel_size = clampf(p.distance_to(stage.camera.position)*0.00103,0.011,0.056)
	txt.modulate = Color(f.color,alpha)
	txt.outline_modulate = Color(INK,alpha)
	txt.show()


func _construction() -> void:
	var terrain = stage.get("terrain")
	for i in world.stats.constructing:
		var o = world.objs[i]
		if o == null or o.build <= 0.0:
			continue
		var p: Vector3 = stage.cell(i)
		if p.distance_squared_to(stage.focus) > 40*40:
			continue
		if terrain:
			if terrain.hidden.has(i):
				continue
			p = terrain.position_of(i)
			p.y = terrain.bounds(i).end.y
		else:
			p.y += 3.0
		p.y += 0.415
		if not stage.camera.is_position_in_frustum(p):
			continue
		var progress := clampi(roundi((1.0-o.build/maxf(0.01,Defs.def(o.t).get("build",1.0)))*20.0),0,20)
		var icon := "build/"+str(progress)
		if not icons.has(icon):
			var img := Image.create_empty(22,4,false,Image.FORMAT_RGBA8)
			img.fill(INK)
			img.fill_rect(Rect2i(1,1,20,2),Color("fff0cb"))
			if progress > 0:
				img.fill_rect(Rect2i(1,1,progress,2),Color("36bf85"))
			icons[icon] = ImageTexture.create_from_image(img)
		_stamp(icons[icon],p,1.865)


func finish() -> void:
	_shadow_pass()
	_construction()
	_premiere()
	_party()
	var next := []
	for p in world.parts:
		_particle(p,next)
	for r in rockets:
		if r.z >= world.anim_time and not next.any(func(n): return absf(n.x-r.x)<0.01 and absf(n.y-r.y)<0.01):
			next.append(r)
	rockets = next
	for f in world.floats:
		_float_text(f)
	for i in range(used,sprites.size()):
		sprites[i].hide()
	for i in range(count,labels.size()):
		labels[i].hide()
