extends MultiMeshInstance3D
## Один вызов отрисовки. Снежинки движутся в мировых координатах, без узлов,
## физики или случайных чисел симуляции на каждую частицу.
const Tracks = preload("res://scripts/harbor/snow_tracks.gd")
var drift := 0.0
var tracks: Tracks


func setup(mobile: bool) -> void:
	var flakes := MultiMesh.new()
	flakes.transform_format = MultiMesh.TRANSFORM_3D
	flakes.mesh = QuadMesh.new()
	flakes.instance_count = 3000 if mobile else 5700
	flakes.custom_aabb = AABB(-Vector3.ONE*15.0,Vector3.ONE*30.0)
	multimesh = flakes
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var snow := ShaderMaterial.new()
	snow.shader = preload("res://scripts/harbor/snowfall.gdshader")
	material_override = snow
	tracks = Tracks.new()
	add_child(tracks)
	visibility_changed.connect(_visibility)


func _visibility() -> void:
	if not is_visible_in_tree():
		tracks.clear()


func update(camera: Camera3D, span: float, wind: float, dt: float) -> void:
	visible = span < 32.0
	if not visible:
		return
	tracks.update(get_parent().stage,dt)
	position = camera.global_position
	drift = fposmod(drift + (wind*.63+.13)*dt,29.)
	material_override.set_shader_parameter("drift",drift)
	material_override.set_shader_parameter("density",1.0-smoothstep(11.,32.,span))
