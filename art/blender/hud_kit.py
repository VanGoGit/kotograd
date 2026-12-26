"""Orthographic miniatures, in 100-unit cells. Positive Z faces the camera."""
from math import cos, sin, tau, radians

import bmesh
import bpy
from mathutils import Color


COLUMNS = 8
SIDE = 128
cells = []


def icon(name):
    """Keep parts editable, with a single parent for moving the whole badge."""
    i = len(cells)
    if name in cells:
        raise ValueError(name)
    cells.append(name)
    group = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(group)
    root = bpy.data.objects.new(name, None)
    group.objects.link(root)
    root.empty_display_size = 3
    root.location = (100 * (i % COLUMNS), -100 * (i // COLUMNS), 0)
    root['tile'] = i


def _paint(code):
    if code in bpy.data.materials:
        return bpy.data.materials[code]
    paint = bpy.data.materials.new(code)
    paint.use_nodes = True
    rgb = Color([v / 255 for v in bytes.fromhex(code)]).from_srgb_to_scene_linear()
    paint.diffuse_color = (*rgb, 1)
    shader = paint.node_tree.nodes['Principled BSDF']
    shader.inputs['Base Color'].default_value = paint.diffuse_color
    shader.inputs['Roughness'].default_value = .34
    shader.inputs['Specular IOR Level'].default_value = .32
    return paint


def _part(data, color, x, y, z, angle=0, bevel=0):
    name = cells[-1]
    obj = bpy.data.objects.new(name + ' · ' + color, data)
    bpy.data.collections[name].objects.link(obj)
    obj.parent = bpy.data.objects[name]
    obj.location = (x, y, z)
    obj.rotation_euler.z = radians(angle)
    data.materials.append(_paint(color))
    for face in data.polygons:
        face.use_smooth = True
    if bevel:
        edge = obj.modifiers.new('Round', 'BEVEL')
        edge.width = bevel
        edge.segments = 6
        edge.harden_normals = True
        edge.angle_limit = .36
        obj.modifiers.new('Enamel', 'WEIGHTED_NORMAL')
    return obj


def poly(points, z, d, color, bevel=1):
    points = list(points)
    if points[0] == points[-1]:
        points.pop()
    n = len(points)
    if sum(x * points[(i+1) % n][1] - y * points[(i+1) % n][0]
           for i, (x, y) in enumerate(points)) < 0:
        points.reverse()
    verts = [(x, y, h) for h in (-d/2, d/2) for x, y in points]
    faces = [range(n-1, -1, -1), range(n, 2*n)]
    for i in range(n):
        j = (i+1) % n
        faces.append((i, j, j+n, i+n))
    mesh = bpy.data.meshes.new(cells[-1])
    mesh.from_pydata(verts, [], faces)
    return _part(mesh, color, 0, 0, z, bevel=min(bevel, d*.49))


def box(x, y, z, w, h, d, color, r=2, angle=0):
    a, b = w/2, h/2
    obj = poly([(-a, -b), (a, -b), (a, b), (-a, b)], z, d, color, r)
    obj.location = (x, y, z)
    obj.rotation_euler.z = radians(angle)
    return obj


def disk(x, y, z, r, d, color, bevel=1):
    points = [(r*cos(i*tau/64), r*sin(i*tau/64)) for i in range(64)]
    obj = poly(points, z, d, color, bevel)
    obj.location = (x, y, z)
    return obj


def ball(x, y, z, rx, ry, rz, color, angle=0):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=16, radius=1)
    mesh = bpy.data.meshes.new(cells[-1])
    bm.to_mesh(mesh)
    bm.free()
    obj = _part(mesh, color, x, y, z, angle)
    obj.scale = (rx, ry, rz)
    return obj


def _tube(points, z, r, color, closed):
    path = bpy.data.curves.new(cells[-1], 'CURVE')
    path.dimensions = '3D'
    path.bevel_depth = r
    path.bevel_resolution = 4
    stroke = path.splines.new('POLY')
    stroke.points.add(len(points)-1)
    stroke.use_cyclic_u = closed
    for p, (x, y) in zip(stroke.points, points):
        p.co = (x, y, 0, 1)
    obj = bpy.data.objects.new(cells[-1] + ' · ' + color, path)
    bpy.data.collections[cells[-1]].objects.link(obj)
    obj.parent = bpy.data.objects[cells[-1]]
    obj.location.z = z
    path.materials.append(_paint(color))


def line(points, z, r, color):
    _tube(points, z, r, color, False)
    for x, y in (points[0], points[-1]):
        ball(x, y, z, r, r, r, color)


def ring(x, y, z, r, t, color):
    points = [(x+r*cos(i*tau/64), y+r*sin(i*tau/64)) for i in range(64)]
    _tube(points, z, t, color, True)
