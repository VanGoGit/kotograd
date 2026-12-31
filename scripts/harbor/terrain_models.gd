extends RefCounted
## Модели кварталов. Храним только сетки и материалы, чтобы копии, включая
## полупрозрачную модель для примерки, жили независимо друг от друга.

const Catalog = preload("res://scripts/harbor/building_types.gd")
const Tiles = preload("res://scripts/harbor/terrain_tiles.gd")
const Shapes = Tiles.Shapes
const Roads = preload("res://scripts/harbor/terrain_roads.gd")
const Studio = preload("res://scripts/harbor/studio.gd")
const PALETTES := {
	"trailer1": {"178783":Color("d36159")},
	"trailer2": {"178783":Color("5579ad")},
	"trailer3": {"178783":Color("b9699e")},
	"townhouse1": {"ffce71":Color("f6ae86"), "178783":Color("a24253")},
	"townhouse2": {"ffce71":Color("abcde2"), "178783":Color("38619c")},
	"townhouse3": {"ffce71":Color("ffbace"), "178783":Color("815488")},
	"cottage1": {"ffce71":Color("99d6bd"), "178783":Color("dc533e")},
	"cottage2": {"ffce71":Color("fbc9b2"), "178783":Color("3568a2")},
	"cottage3": {"ffce71":Color("e1c4ee"), "178783":Color("8069a8")},
	"apartments1": {"ffce71":Color("ffbbaf"), "178783":Color("a64947")},
	"apartments2": {"ffce71":Color("a2d4eb"), "178783":Color("37639d")},
	"apartments3": {"ffce71":Color("96ccbc"), "178783":Color("486869")},
	"cushion1": {"ffce71":Color("ffc6b4"), "8cd6c1":Color("ef7586")},
	"cushion2": {"ffce71":Color("bbe7ec"), "8cd6c1":Color("6689b9")},
	"cushion3": {"ffce71":Color("f5d4fb"), "8cd6c1":Color("a887c8")},
	"house2": {"ffce71":Color("f4b4bf"), "dc533e":Color("536bad"), "f77a50":Color("8194ce"), "a0393d":Color("3e497c")},
	"house3": {"8cd6c1":Color("ffd2a3"), "178783":Color("cd4e5e"), "32aba0":Color("f3797b"), "125861":Color("973951")},
	"cafe0": {"8cd6c1":Color("ffd992"), "dc533e":Color("178783")},
	"cafe1": {"8cd6c1":Color("b0cdee"), "dc533e":Color("d94f75")},
	"cafe3": {"8cd6c1":Color("ffc0a7"), "dc533e":Color("4e68a5")},
}
const VARIED := ["house", "cafe", "palm", "wildpalm", "agave", "rock", "trailer", "townhouse",
	"cottage", "apartments", "umbrella", "domino", "cushion", "jacaranda"]
const WILD := ["agave", "rock", "wildpalm"]
const SQUARE := ["townhall", "station", "farm", "cafe", "bakery", "shop", "fountain", "flowers", "umbrella", "domino"]
var windows := StandardMaterial3D.new()
var light_on := Studio.painted(preload("res://scripts/harbor/terrain_windows.gdshader"))
var light_off := Studio.painted(light_on.shader)
# Уличный снег не должен попадать на мебель и транспорт с тем же шейдером.
var paint := Studio.painted().duplicate() as ShaderMaterial
var palm := Studio.painted(preload("res://scripts/harbor/terrain_palm.gdshader"))
var square := Studio.painted(preload("res://scripts/harbor/terrain_square.gdshader"))
var meshes := {}


func _init() -> void:
	light_on.set_shader_parameter("occupied", true)
	light_off.set_shader_parameter("occupied", false)
	windows.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lighting(0.0)


func lighting(dark: float, wind := 0.0, hour := 0.0) -> void:
	windows.albedo_color = Color("7ac3cd").lerp(Color("ffcf74"), smoothstep(0.0, 0.42, dark))
	light_on.set_shader_parameter("dusk", dark)
	light_off.set_shader_parameter("dusk", dark)
	palm.set_shader_parameter("wind", wind)
	square.set_shader_parameter("wind", wind)
	square.set_shader_parameter("hour", hour)


static func extent(node: Node3D) -> AABB:
	if node is MeshInstance3D:
		return node.get_aabb()
	var result := AABB()
	for child in node.get_children():
		var box: AABB = child.transform * extent(child)
		result = box if result.size == Vector3.ZERO else result.merge(box)
	return result


func _studio(kind: String, style: int, key: String) -> Array:
	var name := "palm" if kind == "wildpalm" else kind
	if kind == "lighthouse":
		name = "out_lighthouse"
	if name == "house":
		style %= 2
	if style and name in ["house","palm","jacaranda","agave","rock","umbrella","domino"]:
		name += "_" + str(style)
	var surface := Studio.recolor(name, PALETTES.get(key, {}))
	if surface == null:
		return []
	var material: Material = palm if kind in ["palm","wildpalm","jacaranda"] else paint
	if kind in SQUARE:
		material = square
	var parts := [[surface, material, Vector3.ONE]]
	var panes := Studio.mesh(name + "_glass")
	if panes:
		parts.append([panes, windows, Vector3.ONE])
	return parts


func model(kind: String, style: int) -> Node3D:
	style = posmod(style, 4)
	var key := kind + str(style) if kind in VARIED else kind
	var root := Node3D.new()
	if not meshes.has(key):
		meshes[key] = _studio(kind, style, key)
	if meshes[key].is_empty():
		var s := Tiles.new()
		# В каталоге форма рельефа и путей зависит от соседних клеток.
		# Для миниатюры достаточно одного плоского участка.
		var scale := Vector3.ONE
		if kind.begins_with("t_"):
			s.ground_tile(Catalog.kind(kind))
			scale = Vector3(3.2, 1, 3.2)
		elif kind in Roads.PAVING:
			Roads.draw(s.m, kind, 5, 10 if kind == "crossing" else 5, false, false)
		else:
			push_error("Missing district model: " + kind)
			return root
		if not s.m.vertices.is_empty():
			s.m.instance(root, paint)
		for part in root.get_children():
			part.scale = scale
			meshes[key].append([part.mesh, part.material_override, scale])
	else:
		for part in meshes[key]:
			var copy := MeshInstance3D.new()
			copy.mesh = part[0]
			copy.material_override = part[1]
			copy.scale = part[2]
			root.add_child(copy)
	if kind == "pier_wheel":
		# Центр вращения совпадает с осью в districts._pier.
		var wheel := model("pier_capsules", 0)
		wheel.name = "Wheel"
		wheel.position = Vector3(0, 3.418, -0.86)
		root.add_child(wheel)
	return root
