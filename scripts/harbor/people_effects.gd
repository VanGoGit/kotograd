extends Node3D
## Жизнью частиц управляет KotoWorld. Здесь только их вид и проекция на сцену.
const Studio = preload("res://scripts/harbor/studio.gd")
const Icons = preload("res://scripts/harbor/icons.gd")
const Flight = preload("res://scripts/harbor/flight.gd")
const Defs = preload("res://scripts/defs.gd")
const Lettering = preload("res://scripts/harbor/lettering.gd")
const INK := Color("3b3045")

var world
var stage
var winter := false
var icons := {}
var flight := Flight.new()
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
var _preload_at := Vector3.INF


func setup(w, s) -> void:
	world = w
	stage = s
	icons = Icons.effects().duplicate()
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
	var key: String = "wish/"+w.k+"/"+w.get("t","")+("/winter" if winter else "")
	if icons.has(key):
		return icons[key]
	var img: Image = icons.bubble.get_image().duplicate()
	img.clear_mipmaps()
	var source: Texture2D = icons.heart if w.k in ["pet","meet"] else Icons.tool(w.get("t",""),winter)
	if not source:
		source = icons.star
	var image := source.get_image().duplicate() as Image
	var side := 38 if w.k == "meet" else 61
	image.resize(side,side,Image.INTERPOLATE_LANCZOS)
	var p := Vector2i(48,43)-Vector2i.ONE*(side/2)
	if w.k == "meet":
		img.blend_rect(image,Rect2i(Vector2i.ZERO,image.get_size()),p-Vector2i(17,0))
		p += Vector2i(17,0)
	img.blend_rect(image,Rect2i(Vector2i.ZERO,image.get_size()),p)
	if w.k == "build":
		var sparkle: Image = icons.sparkle.get_image().duplicate()
		sparkle.resize(32,32,Image.INTERPOLATE_LANCZOS)
		img.blend_rect(sparkle,Rect2i(0,0,32,32),Vector2i(61,1))
	img.fix_alpha_edges()
	img.generate_mipmaps()
	icons[key] = ImageTexture.create_from_image(img)
	return icons[key]


func _stamp(tex: Texture2D, p: Vector3, w: float, color := Color.WHITE,
		angle := 0.0, stretch := Vector2.ONE) -> void:
	if used >= sprites.size():
		var item := Sprite3D.new()
		item.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(item)
		sprites.append(item)
	var sprite := sprites[used]
	sprite.texture = tex
	var facing: Basis = stage.camera.global_basis * Basis(Vector3.BACK,angle)
	sprite.transform = Transform3D(facing.scaled_local(Vector3(stretch.x,stretch.y,1)),p)
	sprite.pixel_size = w/tex.get_width()
	sprite.modulate = color
	sprite.show()
	used += 1


func prepare_web(sample: Transform3D) -> void:
	flight.prepare(self,sample)
	_preload_at = sample.origin


func begin() -> void:
	used = 0
	count = 0
	footprints.clear()
	if _preload_at.is_finite():
		_stamp(icons.heart,_preload_at,0.0001)
		var label := _next_label()
		label.text = "+"
		label.pixel_size = 0.000001
		label.position = _preload_at
		_preload_at = Vector3.INF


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
	if is_same(c,world.tut_cat) and not world.ui.zen:
		_stamp(icons.tutorial,p+Vector3.UP*(1.964+sin(world.anim_time*5.0)*0.13),0.689,Color("ff8fb1"))
		wish = false
	if selected:
		_stamp(icons.heart,p+Vector3.UP*(1.56+sin(world.anim_time*5.0)*0.064),0.36)
	if wish:
		var h := 2.19 if selected else 1.861
		var point := p+Vector3.UP*(h+sin(world.anim_time*2.0+c.id)*0.048)
		var width := minf(0.966,stage.camera.global_position.distance_to(point)*0.098)
		_stamp(_wish(c.wish),point,width)


func _premiere() -> void:
	var ev = world.events.active
	var dark: float = world.light_darkness()
	if ev == null or ev.kind != "premiere" or dark <= 0.05:
		for beam in beams:
			beam.hide()
		return
	if beams.is_empty():
		var cone := Studio.mesh("out_spotlight")
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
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
		beam.material_override.albedo_color = Color(1.0,0.92,0.69,clampf(dark*0.33,0,0.146))
		beam.rotation.z = sin(world.anim_time*0.7+i*2.4)*0.45
		beam.rotation.x = cos(world.anim_time*0.42+i*2.6)*0.31
		beam.position = origin+beam.basis.y*16.0


func _party() -> void:
	var origin := preload("res://scripts/harbor/walk_space.gd").flag_origin(world)
	if not origin.is_finite():
		if flags:
			flags.hide()
		return
	if not flags:
		flags = Studio.place(self, "out_bunting")
	flags.position = stage.at(origin)
	flags.show()


func _particle(p: Dictionary, next: Array) -> void:
	var k: String = p.type
	if winter and k in ["drop","bfly","petal"]:
		return
	var rgb := Color(p.get("col","ffffff"))
	var age: float = p.mx-p.life
	var alpha := minf(1,p.life/p.mx*2.0)
	# Симуляция хранит высоту и глубину на одной оси. Восстанавливаем
	# точку старта из скорости и возраста, не меняя словарь частицы.
	var fall: float = age*(p.vy-0.5*p.get("g",0)*age)
	var z: float = p.y-fall
	var y := 1.364-fall*0.097
	var w := 0.32
	var angle := 0.
	var stretch := Vector2.ONE
	var phase: float = p.get("ph",0.) + age*4.6
	var point := Vector3.INF
	var offset := Vector3.ZERO
	match k:
		"heart", "flash", "z":
			z += 12.0
			if k == "z" and p.mx > 1.7:
				z += 6.0
				y += 2.0
			if k == "flash":
				w = 0.989*sin(PI*age/p.mx)
				angle = phase*.42
			elif k == "heart":
				angle = .16*sin(phase+p.x)
		"note":
			angle = .28*sin(phase)
			w = .37
		"coin":
			w = 0.459
			z += 14.0
			y += 1.873
		"smoke":
			if p.has("source"):
				var terrain = stage.get("terrain")
				if terrain:
					point = terrain.chimney(p.source,p.vx >= 5.)
					if not point.is_finite():
						return
					point.y += .10-age*p.vy*.108
					point.x += age*(.17+.056*p.vx) + age*.072*sin(phase)
					point.z += age*.065*sin(phase*.7)
			z += 18.
			y += 3.245
			w = .39+age*.42
			angle = .22*sin(phase) - age*.16
			alpha *= .74*(1.-smoothstep(.2,1.,age/p.mx))
			rgb = Color("fff5ed")
		"petal":
			w = .179
			y += .998
			angle = phase*.78
			stretch.y = .32+.68*absf(sin(phase))
			rgb = Color("f4b0f2").lerp(Color("fff3e7"),.5+.5*sin(p.ph*8.))
		"drop":
			z += 11.
			w = .112
			angle = atan2(p.vx,p.vy)
			stretch.y = 1.+minf(.56,absf(p.vy)*.023)
		"dust":
			y -= 1.289
			w = .14+age*.57
			angle = -.025*p.vx
			alpha *= .79
			rgb = Color("ffe1af")
		"confetti":
			# За достижение цели конфетти падают с верхнего края экрана. У стадиона
			# та же частица живёт ровно 2.5 с и привязана к полю.
			angle = phase*1.65
			stretch.x = .27+.73*absf(sin(phase*1.21))
			if p.mx > 2.5:
				var area: Vector2 = world.view_size()
				var uv: Vector2 = (Vector2(p.x,p.y)-world.map_focus)/area+Vector2.ONE*0.5
				var screen: Vector2 = stage.camera.get_viewport().get_visible_rect().size*uv
				point = stage.camera.project_position(screen,1.485)
				_stamp(icons.confetti,point,.027,Color(rgb,alpha),angle,stretch)
				return
			y += 3.767
			z += 30.0
			w = .174
		"firefly","bfly","gull":
			z = p.y
			y = 1.258+sin(age*4.417+p.ph)*0.309
			if k == "gull":
				y += 3.141
			elif k == "firefly":
				w = .14+.058*sin(age*5+p.ph)
				rgb = Color("fff7a4")
		"rocket":
			w = .56
			angle = atan2(-p.vx,-p.vy)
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
			var velocity := Vector3(p.vx*.2,-p.vy*.153,0)
			var screen_velocity: Vector3 = stage.camera.global_basis.inverse()*velocity
			angle = atan2(-screen_velocity.x,screen_velocity.y)
			w = .56
			stretch.y = clampf(screen_velocity.length()*.31,1.,2.8)
			point = stage.at(Vector2(p.x,z))+Vector3.UP*maxf(.055,y)
			# The bright tip sits at the simulation point, the tail follows behind.
			var trail := Vector3(-screen_velocity.x,-screen_velocity.y,0).normalized()
			offset = stage.camera.global_basis*trail*w*stretch.y*.26
		"sparkle":
			y += .466
			angle = age*1.5
	if not point.is_finite():
		point = stage.at(Vector2(p.x,z))+Vector3.UP*maxf(.055,y)
	if not stage.camera.is_position_in_frustum(point):
		return
	if k in Flight.MODELS:
		flight.draw(self,p,point,rgb)
	elif icons.has(k):
		if k in ["spark","firefly","rocket","flash"]:
			var spread := 3.35 if k == "firefly" else 2.3
			_stamp(icons.halo,point,w*spread,Color(rgb,alpha*(.23 if k == "firefly" else .36)))
			rgb = rgb.lightened(.18)
		_stamp(icons[k],point+offset,w,Color(rgb,alpha),angle,stretch)


func _next_label() -> Label3D:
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
	txt.show()
	return txt


func _float_text(f: Dictionary) -> void:
	var age: float = f.mx-f.life
	var p: Vector3 = stage.at(f.pos+Vector2(0,14))+Vector3.UP*(2.521+age*0.863)
	if not stage.camera.is_position_in_frustum(p):
		return
	var txt := _next_label()
	var alpha := clampf(f.life*2.4,0,1)
	txt.text = f.text
	txt.position = p
	txt.pixel_size = clampf(p.distance_to(stage.camera.position)*0.00103,0.011,0.056)
	txt.modulate = Color(f.color,alpha)
	txt.outline_modulate = Color(INK,alpha)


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
			var img: Image = icons.track.get_image().get_region(Rect2i(0,38,96,20))
			if progress > 0:
				img.fill_rect(Rect2i(8,6,progress*4,8),Color("36bf85"))
			img.generate_mipmaps()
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
	flight.flush()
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
