extends RefCounted
## Простые тела с плоскими гранями. Один меш на квартал или подвижную деталь.
var frame := Transform3D.IDENTITY
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()


func _triangle(a: Vector3, b: Vector3, c: Vector3, tint: Color, outward: Vector3) -> void:
	var n := (c - a).cross(b - a)
	if n.length_squared() < 1e-14:
		return
	if n.dot(outward) < 0:
		var tmp := c
		c = b
		b = tmp
		n = -n
	n = frame.basis * n.normalized()
	vertices.append(frame * a)
	vertices.append(frame * b)
	vertices.append(frame * c)
	for i in 3:
		normals.append(n)
		colors.append(tint)


func face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color, outward: Vector3) -> void:
	_triangle(a, b, c, tint, outward)
	_triangle(c, d, a, tint, outward)


func box(p: Vector3, size: Vector3, tint: Color, basis := Basis.IDENTITY) -> void:
	var v := [basis.x * size.x * 0.5, basis.y * size.y * 0.5, basis.z * size.z * 0.5]
	for i in 3:
		var u: Vector3 = v[(i + 1) % 3]
		var w: Vector3 = v[(i + 2) % 3]
		for signum in [-1, 1]:
			var n: Vector3 = v[i] * signum
			var q := p + n
			face(q-u-w, q+u-w, q+u+w, q-u+w, tint, n)


func rod(a: Vector3, b: Vector3, r: float, tint: Color, end := -1.0, sides := 8) -> void:
	if end < 0:
		end = r
	var axis := (b - a).normalized()
	var x := axis.cross(Vector3.UP if absf(axis.y) < 0.99 else Vector3.FORWARD).normalized()
	var z := axis.cross(x)
	var prev := x
	for i in range(1, sides + 1):
		var angle := TAU * i / sides
		var v := x * cos(angle) + z * sin(angle)
		face(a+r*prev, a+r*v, b+end*v, b+end*prev, tint, v+prev)
		_triangle(a, a+r*prev, a+r*v, tint, -axis)
		_triangle(b, b+end*prev, b+end*v, tint, axis)
		prev = v


func disk(x: float, y: float, z: float, r: float, h: float, tint: Color, end := -1.0, sides := 12) -> void:
	rod(Vector3(x,y,z), Vector3(x,y+h,z), r, tint, end, sides)


func ball(p: Vector3, radii: Vector3, tint: Color, sides := 10, rings := 6) -> void:
	var row := PackedVector3Array()
	for j in range(rings + 1):
		var phi := PI * (float(j) / rings - 0.5)
		var prev := Vector3.ZERO
		var old := Vector3.ZERO
		for i in range(sides + 1):
			var angle := TAU * i / sides
			var pt := p + radii * Vector3(cos(angle)*cos(phi), sin(phi), sin(angle)*cos(phi))
			if j == 0:
				row.append(pt)
			else:
				if i > 0:
					face(prev, pt, row[i], old, tint, (pt+prev+old+row[i])*0.25-p)
				old = row[i]
				row[i] = pt
			prev = pt


func instance(parent: Node3D, material: Material = null) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var result := MeshInstance3D.new()
	result.mesh = ArrayMesh.new()
	result.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if material == null:
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.roughness = 1.0
		paint.metallic_specular = 0.0
		material = paint
	result.material_override = material
	parent.add_child(result)
	return result
