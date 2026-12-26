extends "res://scripts/harbor/music.gd"
## Короткие отклики идут через «Звуки». У улицы своя громкость и один
## голос на весь квартал, сколько бы машин и жителей ни попало в кадр.
const CLIPS := {
	"step": preload("res://assets/sounds/step.wav"),
	"purr": preload("res://assets/sounds/purr.wav"),
	"paws": preload("res://assets/sounds/paws.wav"),
	"scratch": preload("res://assets/sounds/scratch.wav"),
	"beep": preload("res://assets/sounds/beep.wav"),
	"pass": preload("res://assets/sounds/pass.wav"),
	"ring": preload("res://assets/sounds/ring.wav"),
}
var _street := AudioStreamPlayer.new()
var _rng := RandomNumberGenerator.new()
var _mayor_step := 0
var _walker_id := -1
var _walker_step := -1
var _rest := ""
var _quiet := 0.0
var _next_scratch := 0.0
var _next_car := 4.5
var _check := 0.0
var _level := 0.0
var _cooldown := {}


func _ready() -> void:
	super()
	_rng.randomize()
	# В 3D нет голосов и сигналов из пробок на другом конце острова.
	_sfx.erase("mew")
	_sfx.erase("honk")
	_sfx.merge(CLIPS)
	_street.bus = _b("Ambient")
	add_child(_street)


func play(name: String, pitch := 1.0, db := -4.0) -> void:
	if not CLIPS.has(name):
		super(name, pitch, db)
		return
	if waiting_for_input or sfx_vol <= 0.001 or _cooldown.has(name):
		return
	if name != "step":
		_quiet = 2.0
	_cooldown[name] = CLIPS[name].get_length() * 0.86
	super(name, pitch * _rng.randf_range(0.96, 1.04), db)


func listen(g, dt: float) -> void:
	for key in _cooldown.keys():
		_cooldown[key] -= dt
		if _cooldown[key] <= 0:
			_cooldown.erase(key)
	# Один мягкий удар на полный цикл быстрой походки мэра.
	var stride := floori(g.mayor.stride / TAU)
	if stride != _mayor_step:
		_mayor_step = stride
		if g.jump <= 0 and not g.overview and g.mobility.mode == "" and not g.ui.zen:
			play("step", 1.04 if stride % 2 else 0.96, -19.0)
	if _rest != g.mayor.resting:
		_rest = g.mayor.resting
		if _rest == "cattree":
			play("scratch", 1.0, -1.0)
		elif _rest == "cushion":
			play("purr", 1.0, -1.0)

	var gain := 1.0 - smoothstep(9.0, 29.0, g.view.span)
	if waiting_for_input or g.rooms.active or g.world.speed <= 0 or g.ui.zen or amb_vol <= 0.001 or gain < 0.01:
		if _street.playing:
			_street.stop()
		return
	var volume := _lin(gain) + (_lin(amb_vol) if _web else 0.0)
	if _street.playing:
		_street.volume_db = _level + volume
	_quiet -= dt
	_next_scratch -= dt
	_next_car -= dt
	_check -= dt
	if _check > 0 or _quiet > 0 or _street.playing:
		return
	_check = 0.08
	if _next_car <= 0:
		if _traffic(g, volume):
			_next_car = _rng.randf_range(6.0, 12.0)
			return
		_next_car = 0.4
	_resident(g, volume)


func _resident(g, volume: float) -> void:
	var nearest := 8.0
	var actor = null
	for hit in g.people.visible_cats:
		var cat = hit[0]
		if hit[1].state != "walk" and not (cat.resting == "cattree" and _next_scratch <= 0):
			continue
		var distance: float = cat.position.distance_to(g.focus)
		if distance >= nearest:
			continue
		if g.camera.is_position_in_frustum(cat.position + Vector3.UP*0.65):
			nearest = distance
			actor = cat
	if actor == null:
		return
	if actor.resting == "cattree":
		_emit("scratch", -4.0 - nearest, volume)
		_next_scratch = 4.0
		return
	# Слышим только ближайшую пару лап и следуем анимации, даже на 3×.
	var step: int = actor.walk_step()
	if actor.get_instance_id() == _walker_id and step == _walker_step:
		return
	_walker_id = actor.get_instance_id()
	_walker_step = step
	_emit("step", -18.0 - nearest*1.35, volume)


func _traffic(g, volume: float) -> bool:
	var nearest := 15.0
	var center: Vector2 = g.pixel(g.focus)
	for car in g.world.cars:
		if is_same(car, g.mobility.bus) or car.get("stopped", false):
			continue
		var point := Vector2(car.px, car.py)
		var distance := point.distance_to(center)*0.2
		if distance < nearest and g.camera.is_position_in_frustum(g.at(point) + Vector3.UP*0.5):
			nearest = distance
	if nearest >= 15.0:
		return false
	var beep := _rng.randf() < 0.22
	_emit("beep" if beep else "pass", (-10.0 if beep else -3.0) - nearest*0.72, volume)
	return true


func _emit(clip: String, level: float, volume: float) -> void:
	_level = level
	_street.stream = CLIPS[clip]
	_street.pitch_scale = _rng.randf_range(0.91, 1.08)
	_street.volume_db = level + volume
	_street.play()
	_quiet = 0.21 if clip == "step" else 2.5
