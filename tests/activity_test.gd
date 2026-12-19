extends SceneTree
## Real HUD, mayor routing, resident projection and camera in a temporary game.
const Game = preload("res://scenes/harbor.tscn")
const Monitor = preload("res://tests/harbor_life_test.gd").Monitor
var errors := Monitor.new()
var g
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		push_error(message)


func advance(n: int) -> void:
	for step in n:
		g.move(0.05)
		g.position_camera(0.05)


func _run() -> void:
	OS.set_environment("KOTO_TEST","1")
	OS.set_environment("KOTO_LANG","ru")
	OS.add_logger(errors)
	g = Game.instantiate()
	g.music.ready.connect(func(): g.music._sfx.clear())
	root.add_child(g)
	await process_frame
	g.set_process(false)
	var w = g.world
	var ui = g.ui
	var ai = w.cats_ai
	var cat = g.mayor
	var bench: int = w.objs.find_custom(func(o): return o != null and o.t == "bench")
	var post: int = w.objs.find_custom(func(o): return o != null and o.t == "cattree")
	var bed: int = w.objs.find_custom(func(o): return o != null and o.t == "cushion")
	check(mini(bench,mini(post,bed)) >= 0,"Starter furniture")
	ui.inspect(bench)
	check(ui.use_spot.visible and ui.invite.visible and not ui.use_spot.disabled,"Action card")
	ui.use_selected()
	advance(104)
	g.terrain.sync(0)
	check(cat.resting == "bench" and cat.settle == 1 and cat.feet[0].rotation.x < -0.85,"Walk and sit")
	check(g.terrain.blocks[bench].node.visible and g.camera.is_position_in_frustum(cat.position),"Visible bench")
	var friend: Dictionary = w.cats[0]
	check(ai.can_invite(bench),"Second seat is free")
	ui.action("invite")
	check(ui.busy(),"Invitation list")
	ui.invite_cat(friend,bench)
	check(is_same(w.follow_cat,friend) and not ui.busy(),"Follow invitee")
	check(not ai.can_invite(bench) and ai.available(bench),"Guest reserves last seat")
	for step in 230:
		ai._update_cat(friend,0.05)
		g.people.sync(0.05)
		advance(1)
		if ai.spot(friend) == bench and g.people.actor(friend).settle == 1:
			break
	advance(12)
	var guest = g.people.actor(friend)
	check(guest != null and guest.resting == "bench" and guest.position.distance_to(cat.position) > 0.77,"Two separate seats")
	ui.action("stop")
	g.controls.key(KEY_E)
	check(ai.mayor_spot == -1 and cat.resting == "" and is_equal_approx(cat.feet[0].position.y,0.36),"Release seat")
	var centre: Vector3 = g.terrain.blocks[bench].box.get_center()
	g.focus = centre-Vector3.UP*0.57
	g.camera.position = centre+Vector3.BACK*4
	g.terrain.sync(0)
	check(g.activity.camera_spot() == -1 and g.terrain.blocks[bench].node.visible,"Resident keeps bench when mayor leaves")
	for turn in 4:
		w.objs[post].turn = turn
		w.objs_version += 1
		g.terrain.sync(0)
		cat.position = g.cell(post)+Vector3(0,0,-2.62).rotated(Vector3.UP,turn*PI/2)
		g.controls.key(KEY_E)
		advance(59)
		check(ai.mayor_spot == post and cat.resting == "cattree" and cat.settle == 1,"Scratch from the back "+str(turn))
		check(cat.position.distance_to(g.activity.anchor(g.terrain,post,"cattree",0)) < 0.01,"Post rotation "+str(turn))
		check(cat.basis.z.normalized().dot(cat.position.direction_to(g.terrain.position_of(post))) > 0.99,"Faces post")
		var travel := 0.0
		for step in 30:
			advance(1)
			travel = maxf(travel,absf(cat.arms[0].rotation.x-cat.arms[1].rotation.x))
		check(travel > 0.8 and not ai.available(post,friend),"Alternating paws and exclusive post")
		g.controls.pad = Vector2.RIGHT
		advance(1)
		g.controls.pad = Vector2.ZERO
		check(cat.resting == "" and is_equal_approx(cat.arms[0].scale.y,1),"Walk away")
	ui.inspect(bed)
	g.controls.key(KEY_E)
	advance(125)
	check(cat.resting == "cushion" and cat.eyes.scale.y < 0.1,"Nap")
	ui.action("activity")
	check(cat.resting == "" and ai.mayor_spot == -1,"HUD wake up")
	ui.use_selected(post)
	check(ai.mayor_spot == post,"Reserve during walk")
	ui.choose("bench")
	check(ai.mayor_spot == -1 and g.route.is_empty(),"Building cancels activity")
	ui.choose("hand")
	g.activity.toggle(bench)
	ui.ride("bike")
	check(g.mobility.mode == "bike" and ai.mayor_spot == -1,"Riding cancels activity")
	ui.ride("bike")
	g.activity.toggle(post)
	advance(130)
	w.remove_obj(w.objs[post])
	g.after_edit()
	check(cat.resting == "" and ai.mayor_spot == -1,"Demolition releases mayor")
	g.free()
	await process_frame
	OS.remove_logger(errors)
	print("activity_test checks=",checks," errors=",errors.faults)
	quit(1 if errors.faults else 0)
