extends SceneTree
## godot --headless --path . -s res://tests/people_test.gd
const People = preload("res://scripts/harbor/people.gd")
const Planner = preload("res://scripts/harbor/planner.gd")
const Cat = People.Cat
const D = People.D
const World = preload("res://scripts/harbor/simulation.gd")
const Sound = preload("res://scripts/sound.gd")
const UI = preload("res://tests/simulation_fixture.gd").SimulationUI
const Outfits = preload("res://scripts/harbor/outfits.gd")

class Stage extends Node3D:
	var camera := Camera3D.new()
	var overview := false
	var focus := Vector3.ZERO
	var world: World
	var mayor: Cat
	var terrain = null
	var mobility = null

	func after_edit() -> void:
		pass

	func at(wp: Vector2) -> Vector3:
		return Vector3(wp.x,0,wp.y)*0.2

	func cell(i: int) -> Vector3:
		return at(Vector2(i%D.W,i/D.W)*16+Vector2(8,8))

class Errors extends Logger:
	var count := 0

	func _log_error(_fn: String, _file: String, _line: int, _code: String, _reason: String, _show: bool, _type: int, _trace: Array[ScriptBacktrace]) -> void:
		count += 1

	func _log_message(_message: String, _error: bool) -> void:
		pass


var errors := Errors.new()
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		push_error(msg)


func _painted(mesh: Mesh, swatch: Color) -> bool:
	var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	for color in colors:
		var diff: Color = color-swatch
		if Vector3(diff.r,diff.g,diff.b).length_squared() < 0.00055:
			return true
	return false


func _check_wardrobe(actor: Cat, cache: Dictionary) -> void:
	actor.wear(cache,"ginger","surfer")
	_check(_painted(actor.shirt.mesh,Color("5fd3c8")),"Surfer's turquoise wave")
	var sleeve: Mesh = actor.arms[0].mesh
	actor.wear(cache,"ginger","developer")
	_check(actor.accessory.mesh != null and actor.accessory.get_child_count()==1,"Headphones and glasses")
	_check(actor.arms[0].mesh != sleeve,"Hoodie and surf shirt use different sleeves")
	actor.wear(cache,"ginger","wear:aloha:57a9b5+pack:ea7755")
	_check(actor.accessory.mesh == null and actor.accessory.get_child_count()==0,"No leftover headwear")
	_check(_painted(actor.shirt.mesh,Color("57a9b5")),"Custom shirt colour")
	var cells: PackedVector2Array = actor.shirt.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
	_check(Array(cells).any(func(uv: Vector2): return uv.x>.8 and uv.y>.8),"Printed hibiscus")
	var pack := actor.shirt.get_child(0) as MeshInstance3D
	_check(_painted(pack.mesh,Color("ea7755")) and _painted(pack.mesh,Color("ea7755").darkened(.18)),"Backpack and trim")
	actor.wear(cache,"ginger","casual0")
	_check(actor.shirt.get_child_count()==0,"Remove backpack when changing clothes")
	actor.carry("hammer")
	_check(actor.held.mesh == Cat.Studio.mesh("prop_hammer"),"Blender hammer")
	actor.carry("")


func _check_winter(people: People, actor: Cat, mayor: Cat) -> void:
	var key := "wear:aloha:57a9b5+glasses:ea7755"
	actor.wear(people.cache,"gray",key)
	actor.carry("book")
	actor.pose(1.0,true,false,false,false,false,true)
	var shirt := actor.shirt.mesh
	var sleeve: Mesh = actor.arms[0].mesh
	var glasses := actor.accessory.mesh
	var grip := actor.arms[1].transform
	var step := actor.feet[0].transform
	var saved := JSON.stringify(people.world.cats)
	people.set_winter(true)
	_check(actor.winter and actor.outfit == key and actor.shirt.mesh == shirt,"Keep selected clothes under scarf")
	_check(actor.arms[0].mesh != sleeve and actor.arms[1].transform == grip and actor.feet[0].transform == step and
			actor.held.visible,"Long sleeves preserve step and grip")
	_check(actor.accessory.mesh == Cat.Clothes.beanie("gray") and actor.accessory.get_child(0).mesh == glasses,
			"Glasses under pompom hat")
	_check(actor.shirt.get_child(0).mesh == Cat.Clothes.scarf("gray"),"Winter scarf")
	actor.wear(people.cache,"gray","builder+scarf:3f84ba")
	_check(_painted(actor.accessory.mesh,Color("ffd23f")) and actor.shirt.get_child_count() == 1 and
			_painted(actor.shirt.get_child(0).mesh,Color("3f84ba")),"Keep hard hat and personal scarf")
	actor.wear(people.cache,"gray","farmer")
	_check(actor.accessory.mesh.get_aabb() == Cat.Studio.mesh("hat_beanie").get_aabb() and
			Outfits.outfit("farmer").hat == "straw","Swap summer work hat without editing uniform")
	actor.wear(people.cache,"gray","casual1+straw:ffaa00")
	_check(actor.accessory.mesh.get_aabb() == Cat.Studio.mesh("hat_straw").get_aabb(),"Keep chosen hat")
	actor.wear(people.cache,"gray",key)
	people.set_winter(false)
	_check(actor.accessory.mesh == glasses and actor.accessory.get_child_count()==0 and
			actor.arms[0].mesh == sleeve and actor.shirt.get_child_count()==0,"Return to selected outfit")
	_check(saved == JSON.stringify(people.world.cats),"Only the projection changes")
	actor.carry("")
	actor.hide()
	people.set_winter(true)
	people.sync(0.1)
	_check(actor.visible and actor.winter,"Previously hidden resident returns in winter clothes")
	people.set_winter(false)

	mayor.set_outfit(3)
	var bare: Mesh = mayor.arms[0].mesh
	mayor.set_winter(true)
	_check(_painted(mayor.accessory.mesh,Cat.Clothes.SCARLET) and _painted(mayor.accessory.mesh,Color("fff6df")),
			"Red cap with white trim")
	_check(mayor.arms[0].mesh != bare and _painted(mayor.arms[0].mesh,Cat.Clothes.SCARLET),"Mayor's mittens")
	mayor.set_outfit(1)
	var sailor := mayor.shirt.mesh
	mayor.set_winter(true)
	_check(mayor.shirt.get_child_count()==1 and mayor.accessory.get_parent() == mayor.head,"One scarf after outfit change")
	mayor.set_winter(false)
	_check(mayor.accessory == null and mayor.shirt.get_child_count()==0 and mayor.shirt.mesh == sailor,
			"Leave the latest mayor outfit on indoors")


func _check_flight(stage: Stage, world: World, fx) -> void:
	var old: Array = world.parts.duplicate()
	world.parts.clear()
	for key in ["gull","bfly","balloon"]:
		world.add_p({"type":key,"x":stage.focus.x*5,"y":stage.focus.z*5,"vx":1.5,
				"vy":.5,"ph":.25,"life":4.0,"col":"ffb877"})
	fx.begin()
	fx.finish()
	for key in ["gull","bfly","balloon"]:
		var group = fx.flight.groups.get(key)
		_check(group != null,"Missing flying model "+key)
		if not group:
			continue
		var mm: MultiMesh = group.mesh
		_check(mm.use_colors and mm.use_custom_data and mm.visible_instance_count == 1,"Flying paint and phase "+key)
		_check(mm.mesh == Cat.Studio.mesh(fx.Flight.MODELS[key]),"Shared Blender model "+key)
	world.parts.clear()
	fx.begin()
	fx.finish()
	for group in fx.flight.groups.values():
		_check(group.mesh.visible_instance_count == 0,"Expired flight slot")
	world.parts.append_array(old)


func _check_celebration(stage: Stage, world: World, mayor: Cat) -> void:
	stage.world = world
	stage.mayor = mayor
	var planner := Planner.new()
	stage.add_child(planner)
	planner.setup(stage)
	world.tool = "road"
	world.unlimited = true
	var i := 0
	while i < world.objs.size()-1:
		if i%D.W < D.W-1 and world.objs[i] == null and world.objs[i+1] == null:
			break
		i += 1
	mayor.set_outfit(0)
	var origin := mayor.transform
	_check(planner.apply(i) and planner.apply(i+1,false),"Two adjacent road tiles")
	mayor.animate(0.24,0.0)
	_check(mayor.arms[1].rotation.z < 0.2,"No cheer until the stroke is complete")
	planner.finish()
	mayor.animate(0.24,0.0)
	_check(mayor.arms[1].rotation.z > 1.5 and mayor.head.rotation.z > 0.15 and mayor.eyes.scale.y > 1.2,"Mayor waves")
	var wag := mayor.tail.rotation.y
	var stride := mayor.stride
	planner.finish()
	mayor.set_outfit(1)
	mayor.animate(0.16,1.0)
	_check(mayor.stride > stride and mayor.transform == origin,"Can walk and change outfit during gesture")
	_check(absf(mayor.tail.rotation.y-wag) > 0.5,"Tail wag")
	mayor.animate(Cat.CHEER_SECONDS-0.39,0.0)
	_check(mayor.arms[1].rotation.z < 0.2 and is_zero_approx(mayor.head.rotation.z),"One gesture per stroke")
	planner.undo()
	mayor.animate(0.24,0.0)
	_check(is_equal_approx(mayor.eyes.scale.y,1.0) and mayor.arms[1].rotation.z < 0.2,"Undo does not cheer")


func _run() -> void:
	OS.set_environment("KOTO_TEST","1")
	OS.set_environment("KOTO_SAVE","user://people_test_unwritten.json")
	OS.add_logger(errors)
	seed(15473)
	var world := World.new()
	root.add_child(world)
	var stage := Stage.new()
	root.add_child(stage)
	stage.add_child(stage.camera)
	var sound := Sound.new()
	root.add_child(sound)
	sound._sfx.clear()
	var ui := UI.new()
	root.add_child(ui)
	ui.bind(world,sound)
	world.inhabited = true
	world.new_game()
	var people := People.new()
	stage.add_child(people)
	people.setup(world,stage)
	_check(world.cats.size() >= 2,"Need real town residents")
	var c: Dictionary = world.cats[0]
	c.state = "idle"
	c.job = -1
	c.wish = {"k":"pet","until":world.abs_hour()+4.0}
	stage.focus = stage.at(world.cats_ai.cat_pos(c))
	stage.camera.position = stage.focus+Vector3(0,8,11)
	stage.camera.look_at(stage.focus)
	stage.camera.make_current()
	_check_flight(stage,world,people.effects)
	people.sync(0.1)
	var model: Cat = people.actor(c)
	_check(model != null and model.position.is_equal_approx(stage.focus),"Cat world projection")
	model.pose(0.0)
	_check(is_equal_approx(model.eyes.scale.y,1.0),"Relaxed eyes")
	model.pose(PI/20,true)
	_check(model.eyes.scale.y > 1.0 and model.eyes.scale.y < 1.12,"Small bounce with each step")
	_check(is_same(people.pick(stage.camera.unproject_position(model.position+Vector3.UP*0.68)),c),"Pick exact dictionary")
	_check(people.effects.used > 0,"Wish bubble")
	_check(people.effects._wish(c.wish).get_width() == 96,"Smooth wish bubble")
	_check(people.effects.shadows.multimesh.visible_instance_count == 1,"Contact shadows")
	world.ui.zen = true
	people.sync(0.1)
	_check(people.effects.used == 0,"Zen hides wishes")
	world.ui.zen = false
	world.cats_ai.pet_cat(c)
	people.sync(0.1)
	_check(model.eyes.scale.y > 1.2 and model.head.rotation.z < 0.0,"Petting lifts the happy arcs")
	_check(c.wish == null and world.wishes_done == 1 and people.effects.used >= 5 and people.effects.count >= 1,"Pet, wish reward, hearts and labels")
	var original := model.shirt.mesh
	world.cats_ai.set_look(c,"cloth","aloha")
	world.cats_ai.set_look(c,"acc","glasses")
	people.sync(0.1)
	_check(model.shirt.mesh != original and model.accessory.mesh != null and model.outfit == world.cats_ai.outfit_key(c),"Changed live outfit")
	for w in [{"k":"meet"},{"k":"build","t":"shop"},{"k":"visit","t":"cafe"}]:
		c.wish = w
		people.sync(0.1)
	c.wish = null
	c.pet = 0.0
	c.state = "sleep"
	people.sync(0.1)
	_check(model.eyes.scale.y < 0.1 and model.body.position.y < 0,"Sleeping posture")
	c.state = "idle"
	c.seat = -1
	people.sync(0.1)
	_check(model.feet[0].rotation.x < -1,"Seated posture")
	c.erase("seat")
	for state in ["in","ride","drive"]:
		c.state = state
		people.sync(0.1)
		_check(people.actor(c) == null and not model.visible,"Double visible cat during "+state)
	c.state = "idle"
	for item in D.VISIT_PROPS.values()+["camera"]:
		c.prop = item
		c.prop_left = 1.1
		people.sync(0.1)
		_check(model.held.visible and model.held.mesh == Cat.Studio.mesh("prop_"+item),"Hand prop "+item)
	c.erase("prop")
	var mayor := Cat.new()
	stage.add_child(mayor)
	mayor.setup("ginger",Cat.TUXEDO,true)
	_check(mayor.scale == model.scale and mayor.accessory == null,"Mayor height and uncovered ears")
	var ginger: Mesh = mayor.head.mesh
	_check(_painted(ginger,mayor.fur) and _painted(ginger,mayor.stripe),"Painted ginger stripes")
	_check(_painted(mayor.shirt.mesh,Color("dc453a")),"Coral bow tie")
	_check(mayor.feet[0].mesh == mayor.feet[1].mesh and mayor.arms[0].mesh == mayor.arms[1].mesh,"Shared limb meshes")
	for coat in D.CAT_COLORS:
		mayor.set_coat(coat)
		_check(mayor.coat_name == coat and mayor.head.mesh != null and _painted(mayor.head.mesh,mayor.fur),"Mayor "+coat)
		_check(_painted(mayor.tail.mesh,mayor.stripe),"Tail stripes "+coat)
		if coat in ["black","siamese","tuxedo"]:
			_check(_painted(mayor.eyes.mesh,Cat.MILK),"Light eyes on "+coat)
		elif coat in ["white","ginger"]:
			_check(_painted(mayor.eyes.mesh,Color("43283a")),"Dark eyes on "+coat)
	mayor.set_coat("ginger")
	_check(mayor.head.mesh == ginger and _painted(ginger,mayor.fur),"Reused unmodified coat")
	for i in Cat.OUTFITS.size():
		mayor.set_outfit(i)
		mayor.animate(0.1,1.0)
		_check(mayor.arms.size() == 2 and mayor.feet.size() == 2 and mayor.shirt.mesh != null,"Mayor suit")
	var outfits := Outfits.OUTFITS.keys()+D.JOB_OUTFITS.keys()
	for style in D.CLOTHES:
		outfits.append("wear:"+style+":70ba93")
	for acc in D.ACCESSORIES:
		outfits.append("casual0+"+acc+":d3699c")
	for key in outfits:
		model.wear(people.cache,c.color,key,true)
		_check(model.shirt.mesh != null and model.outfit == key,"Outfit "+key)
	_check_wardrobe(model,people.cache)
	_check_winter(people,model,mayor)
	var pos := Vector2(c.x,c.y)
	people.set_winter(true)
	world.events._start("beach",{"pos":pos,"area":[Vector2i(pos)]})
	world.events._spawn_visitor()
	world.events._update_visitors(0.1)
	people.sync(0.1)
	_check(people.visitors.size()>0 and people.effects.flags.visible,"Visitors and bunting")
	_check(people.visitors[0].winter and people.visitors[0].shirt.get_child_count() > 0,"Warm guests on arrival")
	people.set_winter(false)
	_check(not people.visitors[0].winter,"Guest changes season without respawn")
	world.events._finish()
	world.events._update_visitors(2.0)
	people.sync(0.1)
	_check(not people.effects.flags.visible and not people.visitors[0].visible,"Guests gone")
	world.events._start("premiere",{"pos":pos,"area":[Vector2i(pos)]})
	world.dark = 0.42
	people.sync(0.1)
	_check(people.effects.beams.size() == 2 and people.effects.beams[1].visible,"Premiere searchlights")
	world.events._finish()
	world.dark = 0.0
	world.events.launch_rocket(pos*16)
	for iteration in 35:
		world.anim_time += 0.05
		world._update_parts(0.05)
		people.sync(0.05)
	_check(world.parts.any(func(p): return p.type == "spark"),"Fireworks burst")
	var producer: Dictionary
	for o in world.objs:
		if o != null and o.t == "farm":
			producer = o
			break
	producer.out = 12.0
	people.sync(0.31)
	_check(people.scenes.crates.has(producer.i) and people.scenes.stacks.has("farm3"),"Freight at the farm")
	producer.out = 0.0
	people.sync(0.31)
	_check(not people.scenes.crates.has(producer.i),"Goods loaded")
	world.parts.clear()
	world.ui._confetti(18)
	people.sync(0.1)
	_check(people.effects.used >= 18,"Goal confetti")
	var building = world.objs[c.home]
	building.build = D.def(building.t).build*0.5
	world.recalc()
	people.sync(0.1)
	_check(people.effects.icons.has("build/10") and people.scenes.nearby.has(c.home),"Half-built house, builder and progress")
	people.set_winter(true)
	_check(people.scenes.nearby[c.home].cast[0].winter,"Existing street scene changes season")
	building.build = 0
	world.recalc()
	for kind in People.Scenes.SCENES+["builder"]:
		var scene := people.scenes._make({"i":13,"v":17,"w":1},kind)
		_check(scene.cast[0].winter,"New winter street scene / "+kind)
		people.scenes._animate(scene,1.39)
		_check(not scene.cast.is_empty() and scene.cast[0].position.is_finite(),"Scene "+kind)
		if kind in ["domino", "playground"]:
			_check(scene.cast.size() == (2 if kind == "domino" else 1), "Seated players / "+kind)
			for time in [0.0, PI/4.4, PI/2.2, 3.0*PI/4.4, 4.0]:
				people.scenes._animate(scene,time)
				for player in scene.cast:
					var size: Vector3 = player.head.global_basis.get_scale()
					_check(size.is_equal_approx(Vector3.ONE*Cat.SIZE), "Pedestrian head size / "+kind)
					if kind == "playground":
						_check(player.get_parent() == scene.swing, "Swing carries its passenger")
					else:
						_check(is_equal_approx(absf(player.position.x),0.69), "Domino seat centre")
		scene.node.free()
	people.set_winter(false)
	world.cats.erase(c)
	people.sync(0.1)
	_check(not is_instance_valid(model),"Removed cat")
	world.new_game()
	for frame in 36:
		world._step(0.05)
		people.sync(0.05)
	_check(not people.visible_cats.is_empty(),"Simulation after respawn")
	_check_celebration(stage,world,mayor)
	OS.remove_logger(errors)
	print("people_test checks=",checks," errors=",errors.count)
	quit(1 if errors.count else 0)
