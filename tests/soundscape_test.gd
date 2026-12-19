extends SceneTree
## Exercise the 3D scene using the browser mix without writing any settings or saves.
const Game = preload("res://scenes/harbor.tscn")
const Monitor = preload("res://tests/harbor_life_test.gd").Monitor
var logbook := Monitor.new()
var checks := 0
var g
var s


func _initialize() -> void:
	_run.call_deferred()


func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		push_error(message)


func recent(offset := 1) -> AudioStreamPlayer:
	return s._sfx_players[posmod(s._sp-offset, s._sfx_players.size())]


func _actions() -> void:
	s.music_on = false
	s.sfx_vol = 0.5
	s.amb_vol = 0.0
	s.listen(g, 3.0)
	var before: int = s._sp
	s.play("purr")
	expect(s._sp == before and not s._street.playing, "Wait for a browser gesture")
	var input := InputEventScreenTouch.new()
	input.pressed = true
	s._input(input)
	s.play("mew")
	expect(s._sp == before and not s._sfx.has("mew"), "Classic meows disabled in 3D")
	g.ui.pet(g.world.cats[0])
	expect(recent().stream == s.CLIPS.purr, "Petting plays the gentle chime and purr")
	expect(is_equal_approx(recent().volume_db, -1.0+linear_to_db(0.5)), "Independent web SFX level")
	before = s._sp
	s.play("mew")
	s.play("purr")
	expect(s._sp == before, "Rapid taps do not stack sounds")
	g.ui.zen = false
	g.mayor.stride += TAU
	s.listen(g, 1.0)
	expect(recent().stream == s.CLIPS.step, "Mayor's footsteps follow the walk animation")
	expect(recent().volume_db <= -18.0 + linear_to_db(s.sfx_vol), "Footfalls stay soft at the chosen volume")
	before = s._sp
	s.listen(g, 0.3)
	expect(s._sp == before, "No steps at rest")
	g.jump = 0.4
	g.mayor.stride += TAU
	s.listen(g, 0.3)
	expect(s._sp == before, "No steps in the air")
	g.jump = 0
	g.ui.vehicle({})
	expect(recent().stream == s.CLIPS.beep, "Tap a car")
	g.ui.ride("bike")
	expect(recent().stream == s.CLIPS.ring, "Bicycle bell on mounting")
	g.mayor.stride += TAU
	s.listen(g, 0.3)
	expect(recent().stream == s.CLIPS.ring, "No footsteps while riding")
	g.ui.ride("bike")
	g.mayor.resting = "cattree"
	s.listen(g, 0.1)
	expect(recent().stream == s.CLIPS.scratch, "Scratching post")
	g.mayor.resting = ""
	s.sfx_vol = 0.0
	before = s._sp
	s.play("paws")
	expect(s._sp == before, "Muted effects")


func _street() -> void:
	g.world.speed = 1
	g.ui.zen = false
	g.position_camera(0)
	g.people.visible_cats = [[g.mayor, {"state":"sleep","pet":0.0}]]
	g.world.cars.clear()
	s.amb_vol = 0.7
	s.listen(g, 3.0)
	expect(not s._street.playing, "Sleeping cats are quiet")
	g.people.visible_cats[0][1].state = "walk"
	s.listen(g, 0.4)
	expect(s._street.playing and s._street.stream == s.CLIPS.step, "Nearby resident's footsteps")
	var level: float = s._street.volume_db
	expect(level <= -17.0 + linear_to_db(s.amb_vol), "Even nearby residents have quiet paws")
	g.view.span = 21
	s.listen(g, 0.1)
	expect(s._street.volume_db < level, "Zoom attenuation")
	g.view.span = 50
	s.listen(g, 0.1)
	expect(not s._street.playing, "Island view")
	g.view.span = 6.35
	s.listen(g, 0.4)
	expect(not s._street.playing, "No double tap for a single step")
	g.mayor.clock += 0.35
	s.listen(g, 0.4)
	expect(s._street.playing, "Next footfall")
	s._street.stop()
	g.people.visible_cats.clear()
	var p: Vector2 = g.pixel(g.focus)
	var car := {"px":p.x, "py":p.y, "stopped":true}
	g.world.cars.append(car)
	s.listen(g, 5.0)
	expect(not s._street.playing, "Stopped traffic")
	car.stopped = false
	g.rooms.active = true
	s.listen(g, 0.4)
	expect(not s._street.playing, "No cars indoors")
	g.rooms.active = false
	s.listen(g, 0.4)
	expect(s._street.playing and s._street.stream in [s.CLIPS.beep,s.CLIPS["pass"]], "Passing car with SFX muted")
	g.world.speed = 0
	s.listen(g, 0.1)
	expect(not s._street.playing, "Pause")
	g.world.speed = 1
	s.amb_vol = 0
	s.listen(g, 15.0)
	expect(not s._street.playing, "Muted ambient sound")


func _run() -> void:
	OS.set_environment("KOTO_TEST","1")
	OS.add_logger(logbook)
	root.size = Vector2i(1280,720)
	await process_frame
	g = Game.instantiate()
	s = g.music
	s._web = true
	s.waiting_for_input = true
	root.add_child(g)
	await process_frame
	g.set_process(false)
	s.set_process(false)
	expect(g.started and not g.world.saves.enabled, "Isolated session")
	_actions()
	_street()
	for player in s.get_children():
		if player is AudioStreamPlayer:
			player.stop()
	await create_timer(0.15).timeout
	g.free()
	await create_timer(0.18).timeout
	print("soundscape_test checks=",checks," errors=",logbook.faults)
	OS.remove_logger(logbook)
	quit(1 if logbook.faults else 0)
