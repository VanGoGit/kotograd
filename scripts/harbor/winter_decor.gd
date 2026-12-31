extends RefCounted
## Местные координаты фасадов в метрах. Крепим к модели, чтобы поворот участка,
## высота этажей и положение на склоне одинаково действовали на все украшения.
const Studio = preload("res://scripts/harbor/studio.gd")
const PLANTERS := {"fountain":"winter_tree", "flowers":"winter_snowcat"}
# Ширина, высота карниза, выступ к улице (+Z). У витрин и служб общие фасады.
const EAVES := {
	"library": Vector3(2.84,2.60,1.35), "lifeguard": Vector3(2.51,2.93,.96),
	"fire": Vector3(2.48,2.11,1.44), "post": Vector3(2.67,1.82,1.46),
	"police": Vector3(1.57,1.96,1.536), "cinema": Vector3(1.95,3.04,1.06),
	"station": Vector3(5.94,1.94,3.08), "hospital": Vector3(3.0,1.95,3.12),
	"hotel": Vector3(2.14,1.96,3.12), "platform": Vector3(1.86,1.86,.808),
	"surf": Vector3(2.68,2.04,.61), "airport": Vector3(8.65,3.06,.18),
	"garage": Vector3(5.78,3.53,2.98), "zoo": Vector3(4.28,2.65,2.2),
	"aquarium": Vector3(1.8,1.94,3.01), "observatory": Vector3(5.57,2.,1.32),
	"stadium": Vector3(5.15,1.52,2.82), "capitol": Vector3(5.01,1.8,2.39),
	"trailer": Vector3(1.30,1.64,1.34), "tacotruck": Vector3(1.9,1.69,1.34),
	"bungalow": Vector3(2.74,2.13,.955), "townhouse": Vector3(2.74,3.53,.955),
	"cottage": Vector3(2.02,1.94,2.11), "villa": Vector3(2.02,1.94,1.65),
	"mansion": Vector3(2.02,1.94,1.65),
	"construction": Vector3(4.87,2.4,2.68), "cargoport": Vector3(5.58,4.78,-.56),
	"waterplant": Vector3(2.69,1.725,1.49), "billboard": Vector3(2.62,2.71,.19),
	"bowl": Vector3(5.45,.52,-.421), "boatdock": Vector3(2.63,.69,1.37),
	"urban_light": Vector3(4.48,1.885,1.866)
}

var enabled := false
var lights := ShaderMaterial.new()
var halos := ShaderMaterial.new()
var _meshes := {}
var _bulbs := {}


func _init() -> void:
	lights.shader = preload("res://scripts/harbor/winter_lights.gdshader")
	halos.shader = preload("res://scripts/harbor/winter_halos.gdshader")
	halos.render_priority = -90


func _lamps(key: String) -> Array:
	if _bulbs.has(key):
		return _bulbs[key]
	# Номера ламп в альфа-канале из winter.py. По границам каждой группы
	# восстанавливаем центр и размер, в том числе у звезды на макушке.
	var data := Studio.mesh(key).surface_get_arrays(0)
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
	var bounds := {}
	var dyes := {}
	for i in points.size():
		var id := colors[i].a8
		if id == 255:
			continue
		if not bounds.has(id):
			bounds[id] = AABB(points[i],Vector3.ZERO)
			dyes[id] = colors[i]
		else:
			bounds[id] = bounds[id].expand(points[i])
	var lamps := []
	for id in bounds:
		var box: AABB = bounds[id]
		lamps.append([box.get_center(),box.size.y * (1.55 if id == 64 else 2.4),dyes[id]])
	_bulbs[key] = lamps
	return lamps


func _bake(parts: Array) -> ArrayMesh:
	# Две поверхности на весь фасад, включая все нити и венок.
	var solid := SurfaceTool.new()
	var glow := SurfaceTool.new()
	solid.begin(Mesh.PRIMITIVE_TRIANGLES)
	glow.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lit := false
	for part in parts:
		var key: String = part[0]
		var pose: Transform3D = part[1]
		solid.append_from(Studio.mesh(key),0,pose)
		# У гирлянд блики слабее при взгляде вдоль фасада. У ёлки
		# вертикальная нормаль отмечает круговой обзор.
		var normal := Vector3.UP if key == "winter_tree" else pose.basis.z.normalized()
		for lamp in _lamps(key):
			lit = true
			var center: Vector3 = pose * lamp[0]
			var size: float = pose.basis.y.length() * lamp[1]
			# Шейдер раскрывает углы в плоскости экрана. Границы для
			# камеры и выбора здания совпадают с видимой геометрией.
			for corner in [Vector2(-1,-1),Vector2(-1,1),Vector2.ONE,Vector2.ONE,Vector2(1,-1),Vector2(-1,-1)]:
				glow.set_color(lamp[2])
				glow.set_normal(normal)
				glow.set_uv(corner * size)
				glow.add_vertex(center)
	solid.set_material(lights)
	var mesh := solid.commit()
	if lit:
		glow.set_material(halos)
		glow.commit(mesh)
	return mesh


func _place(parts: Array, key: String, p: Vector3, size := 1.0, yaw := 0.0) -> void:
	parts.append([key,Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size),p)])


func _string(parts: Array, p: Vector3, width: float, yaw := 0.0, slope := 0.0) -> void:
	var spans := maxi(1,roundi(width / 2.6))
	var length := width / spans
	var scale := clampf(length / 2.6,.68,1.15)
	var facing := Basis(Vector3.UP,yaw) * Basis(Vector3.BACK,slope)
	# Глубина до 6,5 см, чтобы огоньки соседних домов не пересекались.
	var axes := facing.scaled_local(Vector3(length/2.6, scale, .64))
	for j in spans:
		var center := p + facing.x * (length*(j+.5) - width*.5)
		parts.append(["winter_garland",Transform3D(axes,center)])


func _trim(kind: String) -> Vector3:
	match kind:
		"icecream","boba","juicebar","burger","donut": return Vector3(2.24,1.65,1.195)
		"techstore","boutique","bookstore","toystore","petshop","florist","pharmacy","sushi", \
		"pizzeria","groomer","gym","barber","spa","yoga","tattoo","dentist","vet","laundry", \
		"kindergarten","arcade","nightclub","gallery": return Vector3(2.6,1.75,1.45)
		"apartments","condo","itoffice","office","exchange","gamestudio","datacenter","tvcenter","lab":
			return Vector3(2.26,1.89,2.49)
		"blogstudio","radio","recording","newspaper","insurance","lawfirm","design","architect","coworking","adagency","motel":
			return Vector3(1.77,1.81,1.49)
		"bank","courthouse","university","museum": return Vector3(5.36,3.47,2.63)
		"theater": return Vector3(4.21,2.45,2.71)
		"supermarket","mall","restaurant","market","studio","bowling":
			return Vector3(2.43,2.12,2.38)
		"cardealer","busstation": return Vector3(5.74,2.04,2.45)
		"taxidepot","carwash","autorepair","gasstation","metro": return Vector3(2.79,2.01,1.49)
		"factory","clothing","warehouse","recycling","powerplant": return Vector3(5.37,2.9,1.13)
	return EAVES.get(kind, Vector3.ZERO)


## Возвращаем true, если нужно пересчитать границы для выбора мышью.
func apply(building: Node3D, kind: String, style: int) -> bool:
	var old := building.get_node_or_null("NewYear")
	var changed := old != null
	if changed:
		old.free()
	if kind in PLANTERS:
		building.get_child(0).visible = not enabled
	if not enabled:
		return changed
	var trim := _trim(kind)
	var key: Variant = trim if trim != Vector3.ZERO else kind
	if kind == "house" and style % 2:
		key = "house_1"
	elif kind in ["bakery","cafe"]:
		key = "shop"
	if not _meshes.has(key):
		_meshes[key] = _layout(kind,style,trim)
	if _meshes[key] == null:
		return changed
	var view := MeshInstance3D.new()
	view.name = "NewYear"
	view.mesh = _meshes[key]
	if kind not in PLANTERS:
		view.visibility_range_end = 63.0
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	building.add_child(view)
	return true


func _layout(kind: String, style: int, trim: Vector3) -> ArrayMesh:
	var decor := []
	match kind:
		"fountain","flowers":
			_place(decor,PLANTERS[kind],Vector3.ZERO,1.0,-.68 if kind == "flowers" else 0.0)
		"townhall","school":
			var hall := kind == "townhall"
			for side in [-1,1]:
				_string(decor,Vector3(side*2.08,2.84 if hall else 3.42,2.1),1.92)
				_string(decor,Vector3(side*3.1,2.83 if hall else 3.42,-.14),4.34,side*PI/2)
			_string(decor,Vector3(0,4.52 if hall else 3.6,2.63 if hall else 2.75),2.47)
			if hall:
				_place(decor,"winter_wreath",Vector3(0,1.64,2.67),1.12)
				_string(decor,Vector3(0,2.51,2.82),2.43)
		"house":
			var tall := style%2 == 1
			var slope := .51 if tall else .39
			for side in [-1,1]:
				_string(decor,Vector3(side*.74,2.37 if tall else 2.25,1.37),1.48/cos(slope),0,-side*slope)
				_string(decor,Vector3(side*1.51,1.91,0),2.51,side*PI/2)
			_place(decor,"winter_wreath",Vector3(.53 if tall else -.53,1.12,1.26),.65)
		"farm":
			_string(decor,Vector3(-1.05,3.08,1.26),2.59)
			_place(decor,"winter_wreath",Vector3(-1.05,1.29,1.23))
		"shop","bakery","cafe":
			_string(decor,Vector3(0,1.82,1.52),2.58)
			_string(decor,Vector3(-1.53,1.82,-.13),1.91,-PI/2)
			_place(decor,"winter_wreath",Vector3(.68,1.11,1.08),.58)
		"lantern":
			_place(decor,"winter_wreath",Vector3(0,1.58,.13),.79)
		"pier":
			_string(decor,Vector3(-.45,1.57,-.04),1.27)
		"marina":
			_string(decor,Vector3(-1.442,2.54,.833),2.88)
		"playground":
			_string(decor,Vector3(-1.478,2.665,-.806),2.19)
		"getty":
			_string(decor,Vector3(-1.264,2.19,2.19),2.26)
			_string(decor,Vector3(1.417,2.87,1.754),2.26)
		"tower":
			_place(decor,"winter_wreath",Vector3(0,2.62,.66),1.1)
		"statue":
			_place(decor,"winter_wreath",Vector3(0,1.09,.472),.61)
		"watertower":
			_place(decor,"winter_wreath",Vector3(0,1.49,.665),.97)
		"chinese":
			for j in 3:
				_string(decor,Vector3(0,2.65+j*1.113,2.22-j*.439),5.86-j*1.328)
		"concert":
			_place(decor,"winter_wreath",Vector3(-1.047,2.74,2.135),.85)
			_place(decor,"winter_wreath",Vector3(2.094,2.67,2.19),.85)
		"pier_wheel":
			for side in [-1,1]:
				_string(decor,Vector3(side*1.665,1.57,3.027),1.35)
		"solar":
			for side in [-1,1]:
				_string(decor,Vector3(side*1.37,.61,2.59),2.61)
		_:
			if trim == Vector3.ZERO:
				return null
			_string(decor,Vector3(.286 if kind == "tacotruck" else 0.,trim.y,trim.z),trim.x)
	return _bake(decor)
