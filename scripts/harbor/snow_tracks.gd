extends MultiMeshInstance3D
## Следы зависят от пройденного мэром пути. Смена скорости городских
## часов не влияет на шаг, а метель заметает отпечатки и на паузе.
const D = preload("res://scripts/defs.gd")
const Roads = preload("res://scripts/harbor/terrain_roads.gd")
const LIMIT := 64
const LIFE := 4.8
const STEP := PI / 4.2  # Половина взмаха лап в people_actor.animate.
const WIDTH := .112
var _marks: Array[Transform3D] = []
var _ages: Array[float] = []
var _path: Array[bool] = []
var _last := Vector3.INF
var _next := 0.0
var _side := 1.0
var _version := -1


func _init() -> void:
	# Область снегопада следует за камерой, отпечатки остаются на земле.
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = PlaneMesh.new()
	multimesh.instance_count = LIMIT
	multimesh.visible_instance_count = 0
	material_override = ShaderMaterial.new()
	material_override.shader = preload("res://scripts/harbor/snow_tracks.gdshader")


func clear() -> void:
	_marks.clear()
	_ages.clear()
	_path.clear()
	_last = Vector3.INF
	multimesh.visible_instance_count = 0


func _forget_oldest() -> void:
	_marks.pop_front()
	_ages.pop_front()
	_path.pop_front()


func update(g, dt: float) -> void:
	if _version != g.world.objs_version:
		# После изменения рельефа или стройки прежняя поверхность могла исчезнуть.
		clear()
		_version = g.world.objs_version
	var old_count := _marks.size()
	for i in _ages.size():
		_ages[i] += dt
	while not _ages.is_empty() and _ages[0] >= LIFE:
		_forget_oldest()
	var shifted := _marks.size() != old_count
	_walk(g,dt)
	while _marks.size() > LIMIT:
		_forget_oldest()
		shifted = true
	for i in _marks.size():
		if shifted or i >= old_count:
			multimesh.set_instance_transform(i,_marks[i])
		if shifted or i >= old_count or _ages[i] > 1.4:
			multimesh.set_instance_color(i,Color(float(_path[i]),1,1,1.0-smoothstep(1.4,LIFE,_ages[i])))
	if _marks.size() != old_count:
		multimesh.visible_instance_count = _marks.size()


func _walk(g, dt: float) -> void:
	var cat = g.mayor
	if g.rooms.active or g.mobility.mode != "" or g.jump > 0 or g.jump_speed > 0 or \
			cat.resting != "" or cat._off_time > 0 or not cat.visible:
		_last = Vector3.INF
		return
	var at: Vector3 = cat.position
	at.y = 0
	var distance := _last.distance_to(at)
	# Разрываем цепочку при переносе или возвращении из помещения.
	if not _last.is_finite() or distance > minf(.94,9.0*dt+.03):
		_last = at
		_next = STEP * .3
		return
	if distance < .001 or dt <= 0.0:
		return
	if absf(cat.position.y-g.at(g.pixel(at)).y) > .05:
		_last = Vector3.INF
		return
	var forward := _last.direction_to(at)
	while _next <= distance:
		var foot := _last + forward*_next + Vector3.UP.cross(forward)*WIDTH*_side
		_stamp(g,foot,forward.rotated(Vector3.UP,.085*_side))
		_side = -_side
		_next += STEP
	_next -= distance
	_last = at


func _stamp(g, point: Vector3, forward: Vector3) -> void:
	var i: int = g.index(point)
	if i < 0 or g.world.terrain[i] == D.WATER or g.terrain.land.platforms[i] > 0:
		return
	var o = g.world.objs[i]
	if o != null and o.t in Roads.PAVING and o.t != "path":
		return
	# Примеряем отпечаток по четырём точкам. На уступе тротуара
	# пропускаем шаг, чтобы часть лапки не висела над землёй.
	var across := Vector3.UP.cross(forward)*.12
	var along := forward*.12
	var left: Vector3 = g.at(g.pixel(point-across))
	var right: Vector3 = g.at(g.pixel(point+across))
	var front: Vector3 = g.at(g.pixel(point+along))
	var back: Vector3 = g.at(g.pixel(point-along))
	point.y = g.terrain.height_at(g.pixel(point))
	if maxf(absf(left.y+right.y-2*point.y),absf(front.y+back.y-2*point.y)) > .05:
		return
	var z := (front-back).normalized()
	var up := z.cross(right-left).normalized()
	var axes := Basis(up.cross(z),up,z).scaled(Vector3.ONE*.17)
	_marks.append(Transform3D(axes,point + up*.005))
	_ages.append(0.)
	_path.append(o != null and o.t == "path")
