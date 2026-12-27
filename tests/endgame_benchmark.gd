extends SceneTree
## Время работы сцены без GPU. Аргументы после -- это скорость, число кадров,
## высота обзора (0 у мэра) и необязательный путь к файлу города v5.
## godot --headless --path . -s res://tests/endgame_benchmark.gd -- 3 600 271
const Game = preload("res://scenes/harbor.tscn")
const Archive = preload("res://scripts/harbor/archive.gd")
const Monitor = preload("res://tests/harbor_life_test.gd").Monitor
const DT := 1.0 / 60.0
var errors := Monitor.new()


func _initialize() -> void:
	_run.call_deferred()


func _measure(stage, speed: int, frames: int) -> void:
	var w = stage.world
	w.speed = speed
	var start_hour: float = w.abs_hour()
	var peak := 0
	var times: Array[float] = []
	var total := 0.0
	for frame in frames:
		var start := Time.get_ticks_usec()
		stage._process(DT)
		var ms := (Time.get_ticks_usec() - start) * 0.001
		times.append(ms)
		total += ms
		peak = maxi(peak, w.cars.size())
		if errors.faults:
			return
	times.sort()
	print("speed=%d frames=%d peak_cars=%d ms avg=%.2f p50=%.2f p95=%.2f p99=%.2f max=%.2f" % [
		speed, frames, peak, total / frames, times[frames / 2], times[int(frames * 0.95)],
		times[int(frames * 0.99)], times.back()])
	var seconds: float = (w.abs_hour() - start_hour) * w.DAY_LEN / 24.0
	if absf(seconds - frames * DT * speed) > 0.001:
		push_error("Unexpected simulation time: " + str(seconds))


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var speed := int(args[0]) if args.size() > 0 else 1
	var frames := int(args[1]) if args.size() > 1 else 600
	var height := float(args[2]) if args.size() > 2 else 0.0
	var source := args[3] if args.size() > 3 else "res://saves/san-andreas.json"
	if speed not in [1, 2, 3] or frames < 1 or not FileAccess.file_exists(source):
		push_error("Expected speed 1–3, positive frame count and an existing save file: " + source)
		quit(1)
		return
	var doc = JSON.parse_string(FileAccess.get_file_as_string(source))
	if not doc is Dictionary or doc.get("v") != Archive.SAVE_V or not Archive.new(null)._check_save(doc):
		push_error("Expected a valid v5 city")
		quit(1)
		return
	OS.set_environment("KOTO_TEST", "1")
	OS.add_logger(errors)
	var folder := ProjectSettings.globalize_path("user://bench_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	var slot := folder.path_join("harbor_0.json")
	if DirAccess.make_dir_absolute(folder) != OK:
		push_error("Could not create an isolated save slot")
		quit(1)
		return
	if DirAccess.copy_absolute(ProjectSettings.globalize_path(source), slot) != OK:
		DirAccess.remove_absolute(folder)
		push_error("Could not copy the city")
		quit(1)
		return
	var stage = Game.instantiate()
	stage.storage = folder
	root.add_child(stage)
	var w = stage.world
	w.saves.enabled = false
	DirAccess.remove_absolute(slot)
	DirAccess.remove_absolute(folder)
	if not stage.started or w.saves.save_notice != "" or w.cats.size() != doc.cats.size():
		push_error("Could not load benchmark city")
	else:
		seed(62451)
		stage.music._sfx.clear()
		if height > 0:
			stage.show_at(Vector2(w.W, w.H) * w.T * 0.5, height)
			stage.position_camera(0)
		print("city=", w.city_name, " residents=", w.cats.size(), " day=", w.day, " height=", height)
		w.speed = 0
		for i in 12:
			stage._process(DT)
		_measure(stage, 0, 120)
		_measure(stage, speed, frames)
		var start := Time.get_ticks_usec()
		var saved: String = w.saves.serialize()
		print("serialize_ms=", (Time.get_ticks_usec() - start) * 0.001, " residents=", w.cats.size(),
			" deliveries=", w.deliveries, " rides=", w.transit.rides)
		if w.cats.size() < doc.cats.size() or not w.saves._check_save(JSON.parse_string(saved)):
			push_error("Invalid final state")
	stage.free()
	OS.remove_logger(errors)
	quit(1 if errors.faults else 0)
