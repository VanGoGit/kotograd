extends Node3D
const Cat = preload("res://scripts/island/cat.gd")
const Town = preload("res://scripts/island/town.gd")
const Land = preload("res://scripts/island/land.gd")
const Hud = preload("res://scripts/island/hud.gd")

var town := Town.new()
var mayor := Cat.new()
var cats: Array[Node3D] = []
var paths: Array = []
var waits: Array[float] = []
var route: Array[Vector2i] = []
var marker: MeshInstance3D
var land := Land.new()
var camera := Camera3D.new()
var sun := DirectionalLight3D.new()
var env := Environment.new()
var sky := ProceduralSkyMaterial.new()
var hud := Hud.new()

var yaw := 0.0
var pitch := 0.274
var zoom := 5.85
var overview := false
var night := false
var dusk := 0.0
var item := -1
var tile := Vector2i.ZERO
var turn := 0
var reason := ""
var start := Vector2.ZERO
var dragging := false
var pressed := false
var fingers := {}
var pinching := false
var key_repeat := 0.0
var site_refresh := 0.0


func _ready() -> void:
	setup_light()
	land.build(self)
	add_child(town)
	add_child(mayor)
	mayor.setup("ginger",Cat.TUXEDO,true)
	mayor.position = Town.point(Vector2i(0,5))
	for data in [
		["white","f45767",-2,1], ["gray","24b6a2",2,0], ["calico","926ada",4,2],
		["black","ff9d41",-5,2], ["siamese","56b6e2",2,-4], ["tabby","f68288",0,8],
		["ginger","65ac50",-7,0], ["white","3597ca",7,1],
		["gray","e9804f",-16,1], ["calico","288b8a",15,-7],
		["black","d67495",0,17], ["white","26aeb6",-7,-12]
	]:
		var cat := Cat.new()
		add_child(cat)
		cat.setup(data[0],Color(data[1]))
		cat.position = Town.point(Vector2i(data[2],data[3]))
		cat.clock = float(cats.size())
		cats.append(cat)
		paths.append([])
		waits.append(randf()*2.2)
	var circle := Town.Props.Shapes.new()
	circle.disk(0,0.048,0,0.21,0.017,Color("ff9542"))
	circle.disk(0,0.066,0,0.123,0.012,Color("fff0b5"))
	marker = circle.instance(self)
	marker.hide()
	camera.fov = 52
	camera.far = 300
	add_child(camera)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.game = self
	layer.add_child(hud)
	position_camera()


func setup_light() -> void:
	var world := WorldEnvironment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky
	sky.sky_curve = 0.26
	sky.sun_angle_max = 0.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment = env
	add_child(world)
	sun.rotation_degrees = Vector3(-47,-38,0)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_bias = 0.045
	add_child(sun)
	lighting()


func lighting() -> void:
	sky.sky_top_color = Color("3886ea").lerp(Color("162047"),dusk)
	sky.sky_horizon_color = Color("b7efff").lerp(Color("ce79a4"),dusk)
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = sky.sky_horizon_color
	env.ambient_light_color = Color("e6edff").lerp(Color("a0a9ef"),dusk)
	env.ambient_light_energy = lerpf(0.576,0.45,dusk)
	sun.light_energy = lerpf(0.542,0.42,dusk)
	sun.light_color = Color("fff1d2").lerp(Color("ff9067"),dusk)
	town.glow.albedo_color = Color("61b8d2").lerp(Color("ffce66"),dusk)
	land.sea.set_shader_parameter("evening",dusk)


func position_camera() -> void:
	var angle := 1.25 if overview else (1.104 if item>=0 else pitch)
	var aspect: float = float(get_viewport().size.x)/get_viewport().size.y
	var distance := zoom
	var target := mayor.position+Vector3.UP*(1.32 if item<0 else 0.5)
	if overview:
		# Оставляем запас снизу под панель стройки, в том числе при поворотах карты.
		distance = minf(250,Land.RADII.x*2.7*maxf(1,1.02/aspect))
		target = Vector3.BACK.rotated(Vector3.UP,yaw)*Land.RADII.x*0.15
	elif item>=0:
		distance = maxf(zoom,16.3*maxf(1,0.91/aspect))
	land.clouds.visible = not overview
	camera.position = target+Vector3(0,sin(angle),cos(angle)).rotated(Vector3.UP,yaw)*distance
	camera.look_at(target)
	sun.directional_shadow_max_distance = distance+36 if overview else 46.0
	town.reveal_player(camera.position,mayor.position)


func _process(delta: float) -> void:
	delta = minf(delta,0.08)
	if hud.help:
		return
	if dusk!=float(night):
		dusk = move_toward(dusk,float(night),delta*1.35)
		lighting()
	var direction := Vector3(
		float(down(KEY_D,KEY_RIGHT))-float(down(KEY_A,KEY_LEFT)),0,
		float(down(KEY_S,KEY_DOWN))-float(down(KEY_W,KEY_UP)))
	var old := mayor.position
	if item>=0:
		if not direction.is_zero_approx():
			key_repeat -= delta
			if key_repeat<=0:
				move_site(direction)
				key_repeat = 0.162
		else:
			key_repeat = 0.0
		site_refresh -= delta
		if site_refresh<=0:
			town.show_sites(Town.ITEMS[item],mayor,cats)
			site_refresh = 0.32
	elif direction.length_squared()>0:
		route.clear()
		var shift := direction.normalized().rotated(Vector3.UP,yaw)*delta*4.3
		# Скользим вдоль стены при движении по диагонали.
		for component in [Vector3(shift.x,0,0),Vector3(0,0,shift.z)]:
			if town.can_move(mayor.position+component):
				mayor.position += component
	elif not route.is_empty():
		walk(mayor,route,4.0*delta)
	marker.visible = not route.is_empty()
	animate(mayor,old,delta)
	for i in cats.size():
		var cat := cats[i]
		old = cat.position
		if not paths[i].is_empty():
			walk(cat,paths[i],delta*(0.83+(i%3)*0.14))
		else:
			waits[i] -= delta
			if waits[i]<=0:
				waits[i] = randf_range(0.3,2.1)
				var dest := Vector2i(randi_range(-19,19),randi_range(-15,18))
				if i<4:
					dest = Vector2i(randi_range(-9,9),randi_range(-5,7))
				if i%3==0:
					dest.y = randi_range(0,2)
				paths[i] = town.route(cat.position,dest)
		animate(cat,old,delta)
	land.animate(delta)
	position_camera()
	if item>=0:
		update_site()


func down(a: Key, b: Key) -> bool:
	return Input.is_physical_key_pressed(a) or Input.is_key_pressed(b)


func walk(actor: Node3D, path: Array, distance: float) -> void:
	var target := Town.point(path[0])
	actor.position = actor.position.move_toward(target,distance)
	if actor.position.is_equal_approx(target):
		path.pop_front()


func animate(actor: Node3D, old: Vector3, delta: float) -> void:
	var v := actor.position-old
	if not v.is_zero_approx():
		actor.rotation.y = lerp_angle(actor.rotation.y,atan2(v.x,v.z),1-exp(-delta*15))
	actor.animate(delta,v.length()/maxf(0.001,delta))


func select(index: int) -> void:
	var was_building := item>=0
	item = index
	turn = 0
	reason = ""
	if index>=0:
		overview = false
		route.clear()
		key_repeat = 0.28
		var sites := town.show_sites(Town.ITEMS[item],mayor,cats)
		var preferred := Town.cell(mayor.position+Vector3(2.5,0,-1.7).rotated(Vector3.UP,yaw))
		if was_building:
			preferred = tile
		tile = preferred
		var best := INF
		for site in sites:
			var score := float(site.distance_squared_to(preferred))
			if score < best:
				tile = site
				best = score
		site_refresh = 0.32
		town.show_preview(Town.ITEMS[item],town.placed.size()%4)
		update_site()
	else:
		town.show_preview("",0)
	hud.queue_redraw()
	position_camera()


func move_site(direction: Vector3) -> void:
	# Ближайшая к камере ось сетки. Один короткий нажим — ровно одна клетка.
	var axis := snappedf(yaw,PI/2)
	var next := tile+Town.cell(direction.rotated(Vector3.UP,axis))
	if Town.point(next).distance_to(mayor.position)<=7.5:
		tile = next
		update_site()
	else:
		hud.toast("Выйдите из стройки и подойдите ближе")


func update_site() -> void:
	var result := town.check_site(Town.ITEMS[item],tile,mayor,cats)
	if reason!=result:
		reason = result
		hud.queue_redraw()
	town.update_preview(tile,turn,reason.is_empty())


func construct() -> void:
	if item<0:
		return
	update_site()
	if not reason.is_empty():
		hud.toast(reason)
		return
	town.add_prop(Town.ITEMS[item],tile,turn,town.placed.size()%4,true)
	for path in paths:
		path.clear()
	hud.toast(Town.NAMES[item]+" — готово!")
	select(-1)


func action(key: String) -> void:
	if hud.help:
		hud.help = false
	elif key in ["0","1","2","3"]:
		select(int(key))
	else:
		match key:
			"help": hud.help = true
			"map":
				if item>=0:
					select(-1)
				overview = not overview
			"night": night = not night
			"cancel":
				select(-1)
				overview = false
			"build": select(-1 if item>=0 else 0)
			"rotate": turn = (turn+1)%4
			"ok": construct()
			"undo":
				if not town.placed.is_empty():
					town.undo()
					hud.toast("Последняя постройка убрана")
					if item>=0:
						town.show_preview(Town.ITEMS[item],town.placed.size()%4)
	hud.queue_redraw()
	position_camera()


func target_at(screen: Vector2) -> void:
	var ray := camera.project_ray_normal(screen)
	var p = Plane(Vector3.UP,0.03).intersects_ray(camera.project_ray_origin(screen),ray)
	if p==null:
		hud.toast("Выберите место на земле")
		return
	if item>=0:
		if Vector3(p).distance_to(mayor.position)>7.55:
			hud.toast("Слишком далеко от мэра")
		else:
			tile = Town.cell(p)
			update_site()
	else:
		var result := town.route(mayor.position,Town.cell(p))
		if result.is_empty():
			hud.toast("Сюда не пройти")
		else:
			route = result
			marker.position = Town.point(route.back())


func pointer(p: Vector2, begin: bool, primary := true) -> void:
	if begin:
		start = p
		pressed = true
		dragging = false
	else:
		if primary and pressed and not dragging:
			var key := hud.hit(p)
			if key:
				action(key)
			else:
				target_at(p)
		pressed = false
		dragging = false


func motion(p: Vector2, relative: Vector2) -> void:
	var key := hud.hit(p)
	if key!=hud.hover:
		hud.hover = key
		hud.queue_redraw()
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if key else Input.CURSOR_ARROW)
	if pressed and not hud.help:
		if start.distance_to(p)>5:
			dragging = true
		if dragging:
			yaw -= relative.x*0.007
			pitch = clampf(pitch-relative.y*0.005,0.12,1.11)


func change_zoom(factor: float) -> void:
	overview = false
	zoom = clampf(zoom*factor,3.55,20)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
			return
		if item>=0 and not hud.help:
			var step := Vector3.ZERO
			match event.physical_keycode:
				KEY_W,KEY_UP: step = Vector3.FORWARD
				KEY_S,KEY_DOWN: step = Vector3.BACK
				KEY_A,KEY_LEFT: step = Vector3.LEFT
				KEY_D,KEY_RIGHT: step = Vector3.RIGHT
			if not step.is_zero_approx():
				move_site(step)
				key_repeat = 0.31
				return
		match event.physical_keycode:
			KEY_ESCAPE: action("cancel")
			KEY_B: action("build")
			KEY_N: action("night")
			KEY_M: action("map")
			KEY_H: action("help")
			KEY_Z: action("undo")
			KEY_R: action("rotate")
			KEY_E,KEY_ENTER: action("ok")
			KEY_1,KEY_2,KEY_3,KEY_4: action(str(event.physical_keycode-KEY_1))
	elif event is InputEventScreenTouch:
		if event.pressed:
			fingers[event.index] = event.position
			if fingers.size()==1:
				pointer(event.position,true)
			else:
				pinching = true
				pressed = false
		else:
			fingers.erase(event.index)
			if fingers.is_empty():
				if not pinching:
					pointer(event.position,false)
				pinching = false
	elif event is InputEventScreenDrag:
		if fingers.size()==2:
			var pts := fingers.values()
			var before: float = pts[0].distance_to(pts[1])
			fingers[event.index] = event.position
			pts = fingers.values()
			change_zoom(before/maxf(1,pts[0].distance_to(pts[1])))
		elif not pinching:
			fingers[event.index] = event.position
			motion(event.position,event.relative)
	elif event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseButton:
			if event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]:
				pointer(event.position,event.pressed,event.button_index==MOUSE_BUTTON_LEFT)
			elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				change_zoom(0.87 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.15)
		elif event is InputEventMouseMotion:
			motion(event.position,event.relative)
