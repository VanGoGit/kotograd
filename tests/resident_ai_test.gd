extends SceneTree
## godot --headless --path . -s res://tests/resident_ai_test.gd
const Test = preload("res://tests/people_test.gd")
const Archive = preload("res://scripts/harbor/archive.gd")
const W := Test.D.W

var errors := Test.Errors.new()
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		push_error(msg)


func _arrive(ai, c: Dictionary, target: int) -> void:
	for step in 500:
		if c.state != "walk":
			break
		ai._update_cat(c,0.05)
	_check(ai.spot(c) == target and c.timer > 0,"Reached "+str(target))


func _check_break(world: Test.World, job: int) -> void:
	var worker: Dictionary = world.cats[2]
	var peer: Dictionary = world.cats[3]
	var ai = world.cats_ai
	world.time = 0.17
	for c in [worker,peer]:
		c.state = "in"
		c.job = job
		c.at = job
		c.timer = 0.0
	world.rebuild_maps()
	var staff: int = world.workers[job].size()
	var took_break := false
	for step in 480:
		world.time += 0.05/Test.D.DAY_LEN
		ai._update_cat(worker,0.05)
		ai._update_cat(peer,0.05)
		if ai.spot(worker) >= 0:
			took_break = true
	_check(took_break and not peer.has("break_day"),"One worker at a time")
	_check(worker.state == "in" and worker.at == job,"Walk back to work")
	world.rebuild_maps()
	_check(world.workers[job].size() == staff,"Keep employment during a break")


func _run() -> void:
	OS.set_environment("KOTO_TEST","1")
	OS.add_logger(errors)
	seed(4242)
	var world := Test.World.new()
	var sound := Test.Sound.new()
	var ui := Test.UI.new()
	var cam := Camera2D.new()
	for n in [sound,world,ui]:
		root.add_child(n)
	sound._sfx.clear()
	world.add_child(cam)
	world.saves = Archive.new(world)
	world.saves.enabled = false
	world.setup(Test.Sprites.new(),sound,ui,cam)
	ui.build(world,world.spr,sound)
	world.inhabited = true
	world.new_game()
	var ai = world.cats_ai
	var origin := Vector2i(world.mapgen.start_spot())
	var bench := (origin.y+2)*W+origin.x
	var post := bench+1
	var bed := bench-1
	world.place_obj(bench,"bench",0,0.0)
	world.place_obj(post,"path",0,0.0).decor = "cattree"
	world.place_obj(bed,"road",0,0.0).decor = "cushion"
	world.recalc()
	var a: Dictionary = world.cats[0]
	var b: Dictionary = world.cats[1]
	_check(not ai.available(-1) and not ai.use_spot(a,a.home),"Reject non-furniture")
	_check(ai.use_spot(a,post) and a.state == "walk" and ai.spot(a) < 0,"Leave home")
	_check(not ai.available(post) and not ai.use_spot(b,post),"Reserved in transit")
	_arrive(ai,a,post)
	_check(a.state == "idle" and not ai.available(post),"Sharpen claws")
	world.objs[post].erase("decor")
	_check(ai.spot(a) < 0,"Removing decor immediately releases the pose")
	ai._update_cat(a,0.05)
	_check(not a.has("resting"),"No stale activity")
	ai.mayor_spot = bench
	_check(ai.use_spot(b,bench) and not ai.use_spot(a,bench),"Reserve the second seat")
	_arrive(ai,b,bench)
	_check(b.has("seat") and ai.seat_side(b) == 1 and ai.seat_side({}) == -1,"Mayor and resident")
	ai.mayor_spot = -1
	_check(ai.seat_side(b) == 0 and ai.use_spot(a,bench),"Second resident joins")
	_arrive(ai,a,bench)
	_check(ai.seat_side(a)*ai.seat_side(b) == -1 and not ai.available(bench),"Shared bench")
	_check(ai.use_spot(a,bed) and ai.available(bench),"Vacate the bench")
	_arrive(ai,a,bed)
	_check(a.state == "sleep" and not ai.use_spot(b,bed),"Cushion on pavement")
	var saved: Dictionary = JSON.parse_string(world.saves.serialize())
	_check(world.saves._check_save(saved),"Archive")
	world.saves._apply_save(saved)
	a = world.cats[0]
	b = world.cats[1]
	_check(ai.spot(a) == bed and ai.spot(b) == bench,"Restore activities")
	ai._update_cat(a,a.timer+0.01)
	_check(ai.spot(a) < 0 and ai.available(bed),"Wake up")
	world.objs[post].decor = "cattree"
	b.job = -1
	b.timer = 0.01
	b.plan = {"kind":"stroll","tx":post%W,"ty":post/W,"sb":post,"until":world.abs_hour()+1.0}
	ai._update_cat(b,0.05)
	_check(b.state == "walk" and not ai.available(post),"Autonomous stroll to nearby post")
	_arrive(ai,b,post)
	_check(ai.use_spot(b,bed),"Route to cushion")
	world.remove_obj(world.objs[bed])
	ai._update_cat(b,0.05)
	_check(b.state == "idle" and b.dest == null and ai.spot(b) == -1,"Demolition in transit")
	b.state = "drive"
	_check(not ai.use_spot(b,bench),"Do not interrupt driving")
	_check_break(world,(origin.y-1)*W+origin.x+3)
	var walker: Dictionary = world.cats[4]
	_check(ai.use_spot(walker,post),"Second route from home")
	ai._update_cat(walker,0.05)
	_check(ai.use_spot(walker,bench) and ai.available(post),"Change plans mid-step")
	_arrive(ai,walker,bench)
	OS.remove_logger(errors)
	print("resident_ai_test checks=",checks," errors=",errors.count)
	quit(1 if errors.count else 0)
