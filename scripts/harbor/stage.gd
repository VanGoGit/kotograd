extends Node3D
## Projection and input for a living KotoWorld. A world pixel is 20 cm.
const D = preload("res://scripts/defs.gd")
const I18n = preload("res://scripts/i18n.gd")
const Catalog = preload("res://scripts/island/catalog.gd")
const Civic = preload("res://scripts/island/civic.gd")
const Archive = preload("res://scripts/harbor/archive.gd")
const Cat = preload("res://scripts/harbor/people_actor.gd")
const W := D.W
const H := D.H
const TILE := D.T * 0.2
var world = preload("res://scripts/harbor/simulation.gd").new()
var music = preload("res://scripts/island/music.gd").new()
var terrain = preload("res://scripts/harbor/terrain.gd").new()
var people = preload("res://scripts/harbor/people.gd").new()
var mobility = preload("res://scripts/harbor/mobility.gd").new()
var rooms = preload("res://scripts/harbor/rooms.gd").new()
var ui = preload("res://scripts/harbor/ui.gd").new()
var planner = preload("res://scripts/harbor/planner.gd").new()
var controls = preload("res://scripts/harbor/input.gd").new()
var activity = preload("res://scripts/harbor/activity.gd").new()
var requests = preload("res://scripts/harbor/requests.gd").new()
var light_preview := -1.0
var mayor := Cat.new()
var camera := Camera3D.new()
var sky := ShaderMaterial.new()
var env := Environment.new()
var sun := DirectionalLight3D.new()
var focus := Vector3.ZERO
var overview := false
var yaw := -0.46
var pitch := 0.18
var zoom := 6.35
var altitude := 33.0
var route := []
var destination := -1
var jump := 0.0
var jump_speed := 0.0
var coat := "ginger"
var wardrobe := [0]
var started := false
var storage := ""


func _ready() -> void:
	randomize()
	var config := ConfigFile.new()
	config.load("user://settings.cfg")
	I18n.set_lang(OS.get_environment("KOTO_LANG") if OS.has_environment("KOTO_LANG") else str(config.get_value("game","lang","ru")))
	for node in [music,world,camera,terrain,people,mobility,mayor,rooms,planner,ui]:
		add_child(node)
	var cam := Camera2D.new()
	cam.enabled = false
	world.add_child(cam)
	world.saves = Archive.new(world)
	world.saves.configure(storage)
	var spr = preload("res://scripts/sprites.gd").new()
	var loaded: bool = world.setup(spr,music,ui,cam)
	world.set_process(false)
	world.set_process_unhandled_input(false)
	if not loaded:
		world.unlimited = world.saves.request.get("sandbox",false)
	lighting_setup()
	camera.fov = 52
	camera.far = 750
	camera.current = true
	var profile: Dictionary = world.profile
	if D.CAT_COLORS.has(profile.get("coat")):
		coat = profile.coat
	mayor.setup(coat,Cat.TUXEDO,true)
	activity.setup(self)
	rooms.setup(self)
	for key in ["furniture","wardrobe"]:
		if profile.get(key) is Array:
			for n in profile[key]:
				if typeof(n) in [TYPE_FLOAT,TYPE_INT] and n >= 0 and n < 5:
					if key == "furniture":
						rooms.furnish(int(n))
					elif not wardrobe.has(int(n)):
						wardrobe.append(int(n))
	if Archive._is_num(profile.get("outfit")) and wardrobe.has(int(profile.outfit)):
		rooms.set_outfit(int(profile.outfit))
	var wp: Vector2 = world.cam.position
	var loc = profile.get("loc")
	if loc is Array and loc.size() >= 3 and loc.slice(0,3).all(Archive._is_num):
		wp = Vector2(loc[0],loc[1])
		yaw = float(loc[2])
	focus = Vector3(wp.x,0,wp.y)*0.2
	mayor.position = focus
	terrain.setup(world,self)
	mayor.position = nearest(focus)
	focus = mayor.position
	mayor.rotation.y = yaw + (PI if loaded else 0.1)
	position_camera(0)
	people.setup(world,self)
	mobility.setup(world,self)
	planner.setup(self)
	controls.setup(self)
	add_child(requests)
	requests.setup(self)
	ui.stage = self
	ui.build(world,spr,music)
	world.navigate.connect(show_at)
	world.saves.capture = capture
	started = true
	after_edit()
	if not loaded and not world.inhabited:
		ui.start_tutorial()
	if not loaded and world.saves.slot == 0 and world.saves.enabled:
		if FileAccess.file_exists("user://kotograd_3d_v1.json") or FileAccess.file_exists(Archive.CLASSIC):
			ui.toast(ui.l("Ваши прежние города можно перенести через «Карты».","Use Islands to bring in your previous towns."),true)
	match world.saves.save_notice:
		"newer": ui.toast("Этот город из более новой версии. Сохранение защищено.")
		"restored": ui.toast("Город восстановлен из резервной копии")
		"broken": ui.toast("Повреждённое сохранение отложено")
	if not loaded and world.saves.enabled:
		world.saves.save_game()


func capture() -> void:
	var p: Vector2 = pixel(rooms.outside_position if rooms.active else mobility.safe_position())
	world.profile.merge({"loc":[p.x,p.y,yaw], "coat":coat, "wardrobe":wardrobe,
		"outfit":rooms.outfit,"furniture":rooms.furniture},true)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_CLOSE_REQUEST] and started:
		controls.release()
		world.saves.save_game()


func switch_map(id: int, details := {}) -> void:
	if not ui.before_exit():
		return
	if world.saves.select(id,details):
		restart()
	else:
		ui.toast("Не удалось открыть карту")


func restart(path := "res://scenes/harbor.tscn") -> void:
	started = false
	get_tree().change_scene_to_file.call_deferred(path)


func at(wp: Vector2) -> Vector3:
	return Vector3(wp.x*0.2,terrain.height_at(wp),wp.y*0.2)


func pixel(p: Vector3) -> Vector2:
	return Vector2(p.x,p.z)*5.0


func cell(i: int) -> Vector3:
	return at(Vector2(i%W,i/W)*D.T+Vector2(8,8))


func index(p: Vector3) -> int:
	var v := Vector2i((pixel(p)/D.T).floor())
	return v.y*W+v.x if world.in_map(v.x,v.y) else -1


func walkable(p: Vector3) -> bool:
	var i := index(p)
	return i >= 0 and world.walkable_idx(i)


func nearest(p: Vector3) -> Vector3:
	if walkable(p):
		return at(pixel(p))
	var best := INF
	var id := -1
	var tile_pos := pixel(p)/D.T-Vector2(0.5,0.5)
	for i in W*H:
		var distance := tile_pos.distance_squared_to(Vector2(i%W,i/W))
		if distance < best and world.walkable_idx(i):
			best = distance
			id = i
	return cell(id if id >= 0 else (H/2)*W+W/2)


func after_edit() -> void:
	requests.check()
	if activity.kind != "" and world.cats_ai.spot_kind(world.cats_ai.mayor_spot) != activity.kind:
		activity.stop()
	if not rooms.active and mobility.mode == "" and not walkable(mayor.position):
		mayor.position = nearest(mayor.position)
	terrain.sync(0)


func project(screen: Vector2) -> int:
	return terrain.project(screen)


func lighting_setup() -> void:
	var environment := WorldEnvironment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	sky.shader = preload("res://scripts/harbor/pacific.gdshader")
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# A cooler, paler background separates the small silhouettes in town
	# from the cliffs. Keep full contrast across the entire building grid.
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 20.0
	env.fog_depth_end = 210.0
	env.fog_depth_curve = 0.8
	env.fog_density = 0.34
	env.fog_sky_affect = 0
	environment.environment = env
	add_child(environment)
	sun.shadow_enabled = not world.mobile
	sun.shadow_opacity = 0.74
	sun.shadow_blur = 1.45
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 55
	sun.shadow_bias = 0.05
	add_child(sun)
	var lines := MeshInstance3D.new()
	var frame := QuadMesh.new()
	frame.size = Vector2(2, 2)
	lines.mesh = frame
	lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lines.ignore_occlusion_culling = true
	lines.extra_cull_margin = 2.0
	lines.position.z = -1.0
	var pen := ShaderMaterial.new()
	pen.shader = preload("res://scripts/harbor/outlines.gdshader")
	pen.render_priority = -100
	lines.material_override = pen
	camera.add_child(lines)
	lighting()


func lighting() -> void:
	var h: float = world.hour() if light_preview < 0 else light_preview
	var night: float = clampf(world.dark*2.15,0,1)
	preload("res://scripts/harbor/studio.gd").ink().set_shader_parameter("night",0.0 if rooms.active else night)
	var gold := maxf(0,1-minf(absf(h-18.5),absf(h-6.25))/2)
	sky.set_shader_parameter("zenith",Color("2479b3").lerp(Color("0c1537"),night))
	var horizon := Color("abe3e8").lerp(Color("53527f"),night).lerp(Color("ffad70"),gold)
	sky.set_shader_parameter("horizon",horizon)
	env.fog_enabled = not rooms.active
	env.fog_light_color = horizon
	sky.set_shader_parameter("gold",gold)
	sky.set_shader_parameter("night",night)
	sky.set_shader_parameter("indoors",rooms.active)
	env.ambient_light_color = Color("f0efff").lerp(Color("abb6f6"),night)
	env.ambient_light_energy = lerpf(0.57,0.38,night)
	sun.light_energy = lerpf(0.30,0.15,night)
	sun.light_color = Color("fff3db").lerp(Color("a2baff"),night).lerp(Color("ff925c"),gold)
	sun.rotation_degrees = Vector3(lerpf(-51,-24,gold),-38+22*sin((h-10)*PI/12),0)
	sky.set_shader_parameter("sunlight",sun.basis.z)
	terrain.visible = not rooms.active
	people.visible = not rooms.active
	mobility.visible = not rooms.active
	if rooms.active:
		env.ambient_light_color = Color("fff9ed")
		env.ambient_light_energy = 0.51
		sun.light_color = Color("fff1de")
		sun.light_energy = 0.38


func show_at(wp: Vector2) -> void:
	if rooms.active:
		rooms.leave()
	world.follow_cat = null
	overview = true
	focus = at(wp)


func toggle_map() -> void:
	if rooms.active:
		return
	overview = not overview
	world.follow_cat = null
	if not overview:
		focus = mayor.position
	position_camera(0)


func position_camera(dt: float) -> void:
	camera.near = 0.6 if overview and not rooms.active else 0.07
	if rooms.active:
		rooms.position_camera()
		return
	var close: float = activity.frame(dt)
	var angle: float = 1.27 if overview else (0.91 if started and planner.active() else pitch)
	var distance: float = altitude if overview else activity.distance()
	var target := mayor.position
	if world.follow_cat != null:
		var c: Dictionary = world.follow_cat
		var rider = mobility.vehicle_pos(c)
		var actor = people.actor(c)
		if rider != null:
			target = rider
		elif actor != null and actor.visible:
			target = actor.position
		elif c.at >= 0 and world.objs[c.at] != null:
			target = cell(c.at)
		else:
			target = at(world.cats_ai.cat_pos(c))
	var spot: int = activity.camera_spot()
	if spot >= 0 and world.cats_ai.spot_kind(spot) == "bench" and target.distance_squared_to(terrain.position_of(spot)) < 1:
		# Оба места остаются в центре, даже если смотрим за одним из друзей.
		target = activity.anchor(terrain,spot,"bench",0)
	if not overview or world.follow_cat != null:
		focus = target if dt == 0 else focus.lerp(target,1-exp(-11*dt))
	if started and planner.active() and not overview:
		distance = maxf(distance,16)
	var center := focus+Vector3.UP*(0.2 if overview else lerpf(1.48,0.66,close))
	var dir := Vector3(0,sin(angle),cos(angle)).rotated(Vector3.UP,yaw)
	camera.position = center+dir*distance
	# Roofs between the camera and its subject are cut away by Terrain.
	# Keep zoom stable in narrow streets and rise gently over the hills.
	if not overview and angle < 0.9 and started:
		var steps := ceili(distance / 1.1)
		for j in range(1, steps+1):
			var t := float(j) / steps
			var p := center + dir * (distance*t)
			var above: float = terrain.height_at(pixel(p)) + 0.38
			if above > p.y:
				camera.position.y = maxf(camera.position.y, center.y + (above-center.y) / t)
	camera.look_at(center)


func travel(i: int, enter := false) -> bool:
	if i < 0 or rooms.active or mobility.mode != "":
		return false
	planner.select("hand")
	var start := index(mayor.position)
	if start < 0:
		return false
	var goals := {}
	if world.objs[i] != null and not world.walkable_idx(i):
		i = world.objs[i].i
		goals = world.paths.goals_around(i)
	elif world.walkable_idx(i):
		goals[i] = true
	var path = world.paths.walk_path(start%W,start/W,goals)
	if path == null:
		ui.toast(ui.l("Пешком не добраться","No footpath"))
		return false
	activity.stop()
	route = path
	destination = i if enter else -1
	world.follow_cat = null
	world.info_target = null
	if overview:
		toggle_map()
	return true


func enter_at(i: int) -> void:
	if i < 0 or world.objs[i] == null or not world.is_ready(i):
		return
	var tile := index(mayor.position)
	if tile < 0 or not world.paths.goals_around(i).has(tile):
		return
	var kind := Catalog.kind(world.objs[i].t)
	if rooms.layout(kind).is_empty():
		return
	world.info_target = null
	planner.select("hand")
	rooms.enter(kind)


func shop(which: int, decor: bool) -> void:
	var owned: Array = rooms.furniture if decor else wardrobe
	if which not in owned:
		var price: int = Civic.FURNITURE_PRICES[which] if decor else Civic.CLOTH_PRICES[which]
		if not world.unlimited and world.coins < price:
			ui.toast(tr("Не хватает монеток"))
			return
		if not world.unlimited:
			world.coins -= price
		if decor:
			rooms.furnish(which)
		else:
			wardrobe.append(which)
	if not decor:
		rooms.set_outfit(which)
	ui.close_modals()
	world.saves.save_game()


func move(dt: float) -> void:
	if ui.busy():
		return
	var input: Vector3 = controls.direction()
	if rooms.active:
		rooms.move(input,dt)
		return
	input = input.rotated(Vector3.UP,yaw)
	if input.length_squared() > 0:
		world.follow_cat = null
		activity.stop()
		route.clear()
		destination = -1
	if overview:
		focus += input*dt*altitude*0.65
		focus.x = clampf(focus.x,0.2,W*TILE-0.2)
		focus.z = clampf(focus.z,0.2,H*TILE-0.2)
		focus.y = terrain.height_at(pixel(focus))
		input = Vector3.ZERO
	if mobility.mode != "":
		mobility.drive(input,dt)
		return
	var old := mayor.position
	if activity.update(dt):
		if mayor.resting == "":
			var approach: Vector3 = people.space.slide(old,Vector3(mayor.position.x,old.y,mayor.position.z),0.0)
			mayor.position = at(pixel(approach))
		return
	var dist := dt * (8.5 if Input.is_physical_key_pressed(KEY_SHIFT) else 5.2)
	if not route.is_empty():
		var tile: Vector2i = route.front()
		var to := cell(tile.y*W+tile.x)
		if not walkable(to):
			activity.stop()
			route.clear()
			destination = -1
		else:
			to.y = old.y
			var ahead := clampf(old.distance_to(to)-dist,0,people.space.LOOKAHEAD)
			mayor.position = people.space.slide(old,old.move_toward(to,dist),ahead)
			if people.space.reached(mayor.position,to):
				route.pop_front()
	elif destination >= 0:
		enter_at(destination)
		destination = -1
		return
	else:
		for shift in [Vector3(input.x,0,0),Vector3(0,0,input.z)]:
			if walkable(mayor.position+shift*dist):
				mayor.position += shift*dist
		mayor.position = people.space.slide(old,mayor.position)
	if jump > 0 or jump_speed > 0:
		jump_speed -= 20*dt
		jump = maxf(0,jump+jump_speed*dt)
	var v := mayor.position-old
	mayor.position.y = terrain.height_at(pixel(mayor.position))+jump
	if v.length_squared() > 0.00001:
		mayor.rotation.y = lerp_angle(mayor.rotation.y,atan2(v.x,v.z),1-exp(-dt*15))
	mayor.animate(dt,v.length()/maxf(0.001,dt))


func _process(delta: float) -> void:
	if not started:
		return
	var dt := minf(0.1,delta)
	world.cam.position = pixel(focus)
	world._process(dt)
	if light_preview >= 0:
		world.dark = world.darkness(light_preview)
	music.hour = world.hour()
	move(dt)
	position_camera(dt)
	lighting()
	terrain.sync(dt)
	mobility.sync(dt if world.speed > 0 else 0.0)
	people.sync(dt)
	controls.tick(dt)


func _unhandled_input(event: InputEvent) -> void:
	if started:
		controls.handle(event)


# GUI controls can consume a release after a stroke started out on the map.
# Defer cleanup until after the ordinary tap/drag handlers have run.
func _input(event: InputEvent) -> void:
	if not started:
		return
	if event is InputEventMouseButton and not event.pressed and controls.pressed and event.device != InputEvent.DEVICE_ID_EMULATION:
		controls.end_capture.call_deferred(-1)
	elif event is InputEventScreenTouch and not event.pressed:
		controls.end_capture.call_deferred(event.index)
