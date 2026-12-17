extends Node3D
const Cat = preload("res://scripts/island/cat.gd")
const Town = preload("res://scripts/island/town.gd")
const Land = preload("res://scripts/island/land.gd")
const Hud = preload("res://scripts/island/hud.gd")
const Civic = preload("res://scripts/island/civic.gd")
const IslandSave = preload("res://scripts/island/island_save.gd")
const Transport = preload("res://scripts/island/transport.gd")
const Interiors = preload("res://scripts/island/interiors.gd")
const Actions = preload("res://scripts/island/actions.gd")
const Music = preload("res://scripts/island/music.gd")
const Book = preload("res://scripts/island/build_book.gd")
const Catalog = Town.Catalog

var book := Book.new()
var music: Music
var city := Civic.new()
var storage := IslandSave.new()
var rooms := Interiors.new()
var transport := Transport.new()
var actions := Actions.new()
var autosave := 0.0
var sunset := 0.0
var leap := 0.0
var vertical_speed := 0.0
var focus := Vector3.ZERO
var follow_cat := -1
var destination := ""
var coast_project := -1
var joystick := Vector2.ZERO
var stick_id := -1
var stick_center := Vector2.ZERO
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
var has_classic := OS.has_feature("web") and "--pages" in OS.get_cmdline_user_args()


func _ready() -> void:
	storage.open_selected()
	town.blank = storage.slot>0
	setup_light()
	land.build(self,town.blank)
	add_child(town)
	add_child(mayor)
	mayor.setup("ginger",Cat.TUXEDO,true)
	mayor.position = Town.point(Vector2i(0,5))
	if not town.blank:
		add_locals()
	setup_player()
	storage.restore(self)
	setup_music.call_deferred()
	if OS.has_feature("web") and not OS.is_userfs_persistent():
		hud.toast("Браузер не сохраняет этот сеанс")
	focus = mayor.position
	dusk = darkness()
	night = dusk>0.5
	lighting()
	position_camera()
	if town.blank and not storage.blocked and not FileAccess.file_exists(storage.path):
		save_city.call_deferred()


func add_locals() -> void:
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


func setup_music() -> void:
	var root := get_tree().root
	music = root.get_node_or_null("IslandMusic") as Music
	if not music:
		music = Music.new()
		music.name = "IslandMusic"
	music.hour = city.hour
	if not music.is_inside_tree():
		root.add_child(music)
	hud.queue_redraw()


func setup_player() -> void:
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
	book.setup(self)
	add_child(city)
	city.setup(self)
	add_child(rooms)
	rooms.setup(self)
	add_child(transport)
	transport.setup(self)
	actions.game = self


func switch_map(id: int) -> void:
	if id==storage.slot:
		actions.show("")
		return
	save_city()
	if storage.failed or not storage.choose(id):
		actions.notice = "Не удалось записать карту. Вы остались здесь."
		hud.queue_redraw()
		return
	var tree := get_tree()
	if tree.reload_current_scene()!=OK:
		storage.choose(storage.slot)
		actions.notice = "Не удалось открыть карту"
		hud.queue_redraw()


func save_city() -> void:
	autosave = 0.0
	if not is_node_ready() or storage.path.is_empty() or storage.blocked:
		return
	storage.failed = not storage.write(self)
	if storage.failed:
		hud.toast("Не удалось сохранить остров")


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		if is_node_ready():
			save_city()
			pressed = false
			joystick = Vector2.ZERO
			stick_id = -1
			fingers.clear()
			pinching = false


func darkness() -> float:
	return 1.0-smoothstep(5.2,7.6,city.hour)+smoothstep(17.6,20.0,city.hour)


func update_daylight(delta: float) -> void:
	dusk = move_toward(dusk,darkness(),delta*1.35)
	night = dusk>0.5
	sunset = 1.0-absf(dusk*2.0-1.0)
	lighting()
	land.set_daylight(dusk,mayor.position,overview or rooms.active,camera)
	town.tick(delta)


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
	sky.sky_top_color = Color("338feb").lerp(Color("151943"),dusk).lerp(Color("795dc1"),sunset*0.48)
	sky.sky_horizon_color = Color("b7efff").lerp(Color("53598a"),dusk).lerp(Color("ff9c81"),sunset)
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = sky.sky_horizon_color
	env.ambient_light_color = Color("e6edff").lerp(Color("a0a9ef"),dusk)
	env.ambient_light_energy = lerpf(0.576,0.45,dusk)
	sun.light_energy = lerpf(0.542,0.236,dusk)
	sun.light_color = Color("fff1d2").lerp(Color("a0baff"),dusk).lerp(Color("ff905d"),sunset)
	sun.rotation_degrees = Vector3(lerpf(-47,-22,sunset),-38+22*sin((city.hour-10)*PI/12),0)
	if rooms.active:
		sun.light_energy = 0.49
		sun.light_color = Color("fff1de")
		env.ambient_light_color = Color("fffbf3")
		env.ambient_light_energy = 0.63
	town.glow.albedo_color = Color("61b8d2").lerp(Color("ffce66"),dusk)


func position_camera(delta := 0.0) -> void:
	camera.near = 2.0 if overview and not rooms.active else 0.05
	if rooms.active:
		rooms.position_camera()
		return
	focus = mayor.position if delta<=0 or item>=0 else focus.lerp(mayor.position,1.0-exp(-delta*12))
	var angle := 1.25 if overview else (1.104 if item>=0 else pitch)
	var aspect: float = float(get_viewport().size.x)/get_viewport().size.y
	var distance := zoom
	var target := focus+Vector3.UP*(1.32 if item<0 else 0.5)
	if overview:
		# Оставляем запас снизу под панель стройки, в том числе при поворотах карты.
		distance = Land.RADII.x*2.7*maxf(1,1.02/aspect)
		target = Vector3.BACK.rotated(Vector3.UP,yaw)*Land.RADII.x*0.15
	elif item>=0:
		distance = maxf(zoom,16.3*maxf(1,0.91/aspect))
		if Catalog.data(Town.ITEMS[item]).has("need_water") and Land.radius(focus.x,focus.z)>0.66:
			# В кадр должны попасть сам участок, полоса песка и океан.
			distance = maxf(distance,22.0)
			target += Vector3.FORWARD.rotated(Vector3.UP,yaw)*2.8
	elif transport.mode:
		distance = maxf(8.5,zoom)
		angle = maxf(0.42,pitch)
	camera.far = maxf(300.0,distance+100.0)
	land.clouds.visible = not overview
	camera.position = target+Vector3(0,sin(angle),cos(angle)).rotated(Vector3.UP,yaw)*distance
	camera.look_at(target)
	sun.directional_shadow_max_distance = distance+36 if overview else 46.0
	town.reveal_player(camera.position,mayor.position)


func _process(delta: float) -> void:
	delta = minf(delta,0.08)
	if actions.panel=="catalog":
		book.tick(delta)
		return
	if hud.help or actions.panel:
		return
	city.tick(delta)
	update_daylight(delta)
	if music:
		music.hour = city.hour
	autosave += delta
	if autosave>7.5:
		save_city()
	var direction := Vector3(
		float(down(KEY_D,KEY_RIGHT))-float(down(KEY_A,KEY_LEFT)),0,
		float(down(KEY_S,KEY_DOWN))-float(down(KEY_W,KEY_UP)))
	if not joystick.is_zero_approx():
		direction = Vector3(joystick.x,0,joystick.y)
	var old := mayor.position
	if rooms.active:
		rooms.move(direction,delta)
	elif transport.mode:
		transport.drive(direction.rotated(Vector3.UP,yaw),delta)
	elif item>=0:
		if not direction.is_zero_approx():
			key_repeat -= delta
			if key_repeat<=0:
				move_site(direction)
				key_repeat = 0.162
		else:
			key_repeat = 0.0
		site_refresh -= delta
		if site_refresh<=0:
			var empty := town.markers.multimesh.visible_instance_count==0
			town.show_sites(Town.ITEMS[item],mayor,cats)
			if empty!=(town.markers.multimesh.visible_instance_count==0):
				hud.queue_redraw()
			site_refresh = 0.32
	elif direction.length_squared()>0:
		stop_walking()
		var speed := 7.4 if Input.is_key_pressed(KEY_SHIFT) else 4.3
		var shift := direction.normalized().rotated(Vector3.UP,yaw)*delta*speed
		# Скользим вдоль стены при движении по диагонали.
		for component in [Vector3(shift.x,0,0),Vector3(0,0,shift.z)]:
			if town.can_move(mayor.position+component):
				mayor.position += component
	else:
		if follow_cat>=0:
			if mayor.position.distance_to(cats[follow_cat].position)<1.76:
				var who := follow_cat
				stop_walking()
				actions.meet(who)
			elif route.is_empty():
				route = town.route(mayor.position,Town.cell(cats[follow_cat].position))
				if route.is_empty():
					stop_walking()
				else:
					marker.position = town.spot(route.back())
		if not route.is_empty():
			var speed := 6.4 if follow_cat>=0 else 4.8
			if route.back()==Civic.PIER+Vector2i.UP*2 or coast_project>=0:
				speed = 9.5
			walk(mayor,route,speed*delta)
			if route.is_empty() and coast_project>=0:
				yaw = atan2(-mayor.position.x,-mayor.position.z)
				select(coast_project)
			elif route.is_empty() and destination:
				var building := destination
				stop_walking()
				actions.arrive(building)
	marker.visible = not route.is_empty()
	if not rooms.active and not transport.mode:
		if leap>0 or vertical_speed>0:
			vertical_speed -= 16*delta
			leap = maxf(0.0,leap+vertical_speed*delta)
		mayor.position.y = town.ground_height(mayor.position)+leap
		animate(mayor,old,delta)
	transport.tick(delta)
	for i in cats.size():
		var cat := cats[i]
		old = cat.position
		if not paths[i].is_empty():
			walk(cat,paths[i],delta*(2.25 if city.residents[i].moving else 0.83+(i%3)*0.14))
		else:
			waits[i] -= delta
			if waits[i]<=0:
				waits[i] = randf_range(0.3,2.1)
				paths[i] = city.new_route(i)
		cat.position.y = town.ground_height(cat.position)
		animate(cat,old,delta)
	land.animate(delta)
	position_camera(delta)
	actions.proximity()
	if item>=0:
		update_site()


func down(a: Key, b: Key) -> bool:
	return Input.is_physical_key_pressed(a) or Input.is_key_pressed(b)


func stop_walking() -> void:
	route.clear()
	follow_cat = -1
	destination = ""
	coast_project = -1


func walk(actor: Node3D, path: Array, distance: float) -> void:
	var target := Town.point(path[0])
	target.y = actor.position.y
	actor.position = actor.position.move_toward(target,distance)
	if actor.position.is_equal_approx(target):
		path.pop_front()


func animate(actor: Node3D, old: Vector3, delta: float) -> void:
	var v := actor.position-old
	v.y = 0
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
		leap = 0
		vertical_speed = 0
		stop_walking()
		key_repeat = 0.28
		var sites := town.show_sites(Town.ITEMS[item],mayor,cats)
		var preferred := Town.cell(mayor.position+Vector3(2.5,0,-1.7).rotated(Vector3.UP,yaw))
		var coastal := Catalog.data(Town.ITEMS[item]).has("need_water") and Land.radius(mayor.position.x,mayor.position.z)>0.66
		if coastal:
			preferred = Town.cell(mayor.position+mayor.position.normalized()*4.6)
		if was_building:
			preferred = tile
		tile = preferred
		var best := INF
		for site in sites:
			var score := float(site.distance_squared_to(preferred))
			if score < best:
				for i in (4 if Town.ITEMS[item] in Town.BUILDINGS else 1):
					var facing := posmod(i+roundi(yaw/(PI/2)),4) if coastal else i
					if Town.ITEMS[item] in Town.BUILDINGS and not town.open(Town.door_at(site,facing,Town.ITEMS[item])):
						continue
					tile = site
					turn = facing
					best = score
					break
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


func go_to_coast() -> void:
	# Сохраняем выбранный проект, пока мэр идёт к ближайшему свободному берегу.
	var kind: String = Town.ITEMS[item]
	var best := INF
	var target := Vector2i.ZERO
	for i in 180:
		var ray := Land.shore(TAU*i/180.0)
		var site := Town.cell(ray*0.794)
		var approach := Town.cell(ray*0.722)
		var distance := mayor.position.distance_squared_to(Town.point(approach))
		if distance>=best or not town.open(approach):
			continue
		if town.check_site(kind,site,null,[]).is_empty() and not town.route(mayor.position,approach).is_empty():
			best = distance
			target = approach
	if best==INF:
		hud.toast("На берегу тесно. Попробуйте создать пруд")
		return
	var project := item
	select(-1)
	actions.go(target)
	coast_project = project
	hud.toast("Идём к берегу с проектом")


func update_site() -> void:
	var result := town.check_site(Town.ITEMS[item],tile,mayor,cats)
	if result.is_empty() and Town.ITEMS[item] in Town.BUILDINGS and not town.open(Town.door_at(tile,turn,Town.ITEMS[item])):
		result = "Поверните вход к свободной клетке"
	var cost_error := city.spending_error(Town.PRICES[item],Catalog.housing(Town.ITEMS[item]))
	if cost_error:
		result = cost_error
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
	var access := town.access_error(Town.ITEMS[item],tile,turn,mayor)
	if not access.is_empty():
		hud.toast(access)
		return
	city.money -= Town.PRICES[item]
	town.add_prop(Town.ITEMS[item],tile,turn,town.placed.size()%4,true)
	city.built(town.placed.back())
	for path in paths:
		path.clear()
	hud.toast("Новосёл плывёт к причалу!" if Catalog.housing(Town.ITEMS[item]) else Town.NAMES[item]+" — готово!")
	if Town.ITEMS[item] in Town.GROUND:
		site_refresh = 0.0
		if Town.ITEMS[item] in ["rail","highway"]:
			var step: Vector2i = [Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP,Vector2i.LEFT][turn]
			tile += step
			update_site()
		else:
			move_site(Vector3.RIGHT)
	else:
		select(-1)
	save_city()


func action(key: String) -> void:
	if hud.help:
		hud.help = false
	elif actions.panel=="catalog":
		book.handle(key)
	elif actions.panel:
		actions.handle(key)
	elif key=="help":
		hud.help = true
	elif key=="classic" and has_classic:
		actions.show("classic")
	elif key=="night":
		city.hour = 10.0 if darkness()>=0.5 else 21.0
	elif key in ["city","music","maps"]:
		actions.handle(key)
	elif rooms.active:
		if key in ["cancel","ok","exit"]:
			actions.handle("exit")
		elif key in ["decor","wardrobe"]:
			actions.handle(key)
	elif transport.mode and key!="map":
		if key in ["cancel","ok","rides","walk"]:
			actions.handle("walk")
	elif key.is_valid_int() and int(key)>=0 and int(key)<town.item_count():
		select(int(key))
	else:
		match key:
			"map":
				if item>=0:
					select(-1)
				overview = not overview
			"cancel":
				stop_walking()
				select(-1)
				overview = false
			"build":
				overview = false
				book.open()
			"coast":
				if item>=0:
					go_to_coast()
			"rotate":
				if item>=0:
					turn = (turn+1)%4
					update_site()
			"jump":
				if item<0 and leap<=0 and not overview:
					vertical_speed = 5.85
			"ok":
				if item>=0:
					construct()
				elif actions.building:
					actions.handle("enter")
				elif actions.nearby>=0:
					actions.meet(actions.nearby)
				else:
					actions.show("guide")
			"undo":
				if town.placed.size()>city.locked:
					var last: Dictionary = town.placed.back()
					if last.get("under",{}).get("kind")=="t_water":
						for actor in cats+[mayor]:
							if Town.cell(actor.position)==last.tile:
								hud.toast("Подождите, пока участок освободится")
								return
					city.money += last.cost
					city.undo(last)
					town.undo()
					city.assign_jobs()
					actions.proximity()
					for path in paths:
						path.clear()
					stop_walking()
					hud.toast("Постройка убрана, монеты возвращены")
					if item>=0:
						town.show_preview(Town.ITEMS[item],town.placed.size()%4)
						site_refresh = 0.0
					save_city()
				else:
					hud.toast("Нет доступных отмен")
			_:
				if item<0:
					actions.handle(key)
	hud.queue_redraw()
	position_camera()


func target_at(screen: Vector2) -> void:
	if rooms.active:
		rooms.target_at(screen)
		return
	if transport.mode:
		return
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
		for i in cats.size():
			var target := cats[i].position+Vector3.UP*0.68
			if camera.is_position_behind(target):
				continue
			var radius := clampf(camera.unproject_position(target).distance_to(camera.unproject_position(target+Vector3.UP*0.53)),9,62)
			if camera.unproject_position(target).distance_to(screen)<radius:
				actions.approach(i)
				return
		for v in town.venues:
			if v.area.has_point(Town.cell(p)):
				actions.go(v.door,v.kind,v)
				return
		var surface: Dictionary = town.surfaces.get(Town.cell(p),{})
		if surface.get("kind")=="parking":
			actions.go(surface.tile,"parking",surface)
			return
		actions.go(Town.cell(p))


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
	if pressed and not hud.help and not actions.panel and not rooms.active:
		if start.distance_to(p)>5:
			dragging = true
		if dragging:
			yaw -= relative.x*0.007
			pitch = clampf(pitch-relative.y*0.005,0.12,1.11)


func change_zoom(factor: float) -> void:
	if actions.panel or hud.help or rooms.active:
		return
	overview = false
	zoom = clampf(zoom*factor,3.55,20)


func _input(event: InputEvent) -> void:
	if not is_node_ready():
		return
	if actions.panel=="catalog":
		book.input(event)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
			return
		if actions.panel or hud.help:
			if event.physical_keycode in [KEY_ESCAPE,KEY_H] or (event.physical_keycode==KEY_P and actions.panel in ["music","tracks"]):
				action("cancel")
			return
		if item>=0 and not hud.help and not actions.panel:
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
			KEY_K: action("maps")
			KEY_H: action("help")
			KEY_SPACE: action("jump")
			KEY_T: action("rides")
			KEY_G: action("guide")
			KEY_J: action("tasks")
			KEY_U: action("inspect")
			KEY_P: action("music")
			KEY_F: action("meet")
			KEY_Z: action("undo")
			KEY_R: action("rotate")
			KEY_E,KEY_ENTER: action("ok")
			KEY_0: action("9")
			KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9: action(str(event.physical_keycode-KEY_1))
	elif event is InputEventScreenTouch:
		if event.index==stick_id:
			if not event.pressed:
				stick_id = -1
				joystick = Vector2.ZERO
				hud.queue_redraw()
			return
		if event.pressed and item<0 and not overview and hud.hit(event.position)=="" and (
			event.position.x<hud.size.x*0.31 and event.position.y>hud.size.y*0.54):
			stick_id = event.index
			stick_center = event.position
			return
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
		if event.index==stick_id:
			joystick = ((event.position-stick_center)/52.0).limit_length()
			hud.queue_redraw()
			return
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
