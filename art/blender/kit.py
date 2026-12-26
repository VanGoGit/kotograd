"""One vertex-painted Blender mesh per moving part. Input axes are Godot's."""
from math import cos, sin, tau, pi

import bmesh
import bpy
from mathutils import Euler, Vector


class Part:
    def __init__(self, windows=False):
        self.vertices = []
        self.faces = []
        self.colors = []
        self.prints = []
        self.uv = {}
        self.windows = windows
        self.pane = 0

    def _add(self, points, faces, color, bevel=0.0, texture=None):
        if bevel:
            # Work on a single solid so joined details never weld to a neighbour.
            bm = bmesh.new()
            verts = [bm.verts.new(p) for p in points]
            for f in faces:
                bm.faces.new([verts[i] for i in f])
            bm.normal_update()
            bmesh.ops.bevel(bm, geom=list(bm.edges) + verts, offset=bevel,
                            segments=1, affect='EDGES', clamp_overlap=True)
            bm.verts.index_update()
            points = [v.co.copy() for v in bm.verts]
            faces = [[v.index for v in f.verts] for f in bm.faces]
            bm.free()
        base = len(self.vertices)
        self.vertices.extend((x, -z, y) for x, y, z in points)
        self.faces.extend(tuple(base + v for v in face) for face in faces)
        self.prints.extend([texture] * len(faces))
        rgb = tuple(v / 255 for v in bytes.fromhex(color.lstrip('#')))
        # An opaque shader reads a stable pane number in the alpha channel.
        alpha = (self.pane % 255) / 255 if self.windows else 1.0
        self.colors.extend([(*rgb, alpha)] * len(points))
        self.pane += 1

    def tag(self, start, key):
        """Store a motion key for the newly added vertices in the opaque paint."""
        for i in range(start, len(self.colors)):
            self.colors[i] = (*self.colors[i][:3], key / 255)

    def face(self, points, color, texture=None, uv=None):
        if uv is not None:
            self.uv[len(self.faces)] = uv
        self._add(points, [range(len(points))], color, texture=texture)

    def prism(self, profile_xy, z_back, z_front, color, bevel=0, center=(0, 0, 0), rot=(0, 0, 0), texture=None):
        profile = list(profile_xy)
        if profile[0] == profile[-1]:
            profile.pop()
        n = len(profile)
        if sum(x * profile[(i+1) % n][1] - y * profile[(i+1) % n][0]
               for i, (x, y) in enumerate(profile)) < 0:
            profile.reverse()
        mat = Euler(rot).to_matrix()
        pos = Vector(center)
        vs = [pos + mat @ Vector((x, y, z))
              for z in sorted([z_back, z_front]) for x, y in profile]
        fs = [range(n-1, -1, -1), range(n, n*2)]
        for i in range(n):
            j = (i+1) % n
            fs.append((i, j, j+n, i+n))
        self._add(vs, fs, color, bevel, texture)

    def box(self, center, size, color, bevel=0, rot=(0, 0, 0), texture=None):
        x, y, z = [v * 0.5 for v in size]
        self.prism([(-x, -y), (x, -y), (x, y), (-x, y)], -z, z, color,
                   min(bevel, min(x, y, z) * 0.98), center, rot, texture)

    def tube(self, a, b, r, color, r2=None, n=10, texture=None):
        axis = (Vector(b) - Vector(a)).normalized()
        u = Vector((1, 0, 0) if abs(axis.x) < 0.95 else (0, 1, 0))
        v = axis.cross(u).normalized()
        u = v.cross(axis)
        vs, fs = [], []
        for center, radius in [(a, r), (b, r if r2 is None else r2)]:
            if radius:
                vs.extend(Vector(center) + radius * (u*cos(tau*i/n) + v*sin(tau*i/n)) for i in range(n))
                fs.append(list(range(n-1, -1, -1) if center == a else range(len(vs)-n, len(vs))))
            else:
                vs.append(Vector(center))
        for i in range(n):
            j = (i+1) % n
            if len(vs) == 2*n:
                fs.append((i, j, j+n, i+n))
            else:
                fs.append((i, j, n) if r else (0, 1+j, 1+i))
        self._add(vs, fs, color, texture=texture)

    def oval(self, center, radii, color, n=12, rings=6, rot=(0, 0, 0), texture=None):
        mat = Euler(rot).to_matrix()
        pos = Vector(center)
        x, y, z = radii
        vs = [pos + mat @ Vector((0, -y, 0))]
        for j in range(1, rings):
            lat = pi * (j / rings - 0.5)
            vs.extend(pos + mat @ Vector((x*cos(tau*i/n)*cos(lat), y*sin(lat),
                                           -z*sin(tau*i/n)*cos(lat))) for i in range(n))
        vs.append(pos + mat @ Vector((0, y, 0)))
        fs = []
        for i in range(n):
            a, b = 1+i, 1+(i+1)%n
            fs.append((0, b, a))
            for _ in range(rings-2):
                fs.append((a, b, b+n, a+n))
                a, b = a+n, b+n
            fs.append((a, b, len(vs)-1))
        self._add(vs, fs, color, texture=texture)

    def finish(self, name, collection, paint):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.vertices, [], self.faces)
        if mesh.validate(verbose=True):
            raise ValueError(f'Bad mesh: {name}')
        attr = mesh.color_attributes.new(name="Paint", type='BYTE_COLOR', domain='POINT')
        for v, c in zip(attr.data, self.colors):
            v.color_srgb = c
        mesh.materials.append(paint)
        mesh.update()
        if not self.windows:
            from gouache import unwrap
            unwrap(self, mesh)
            soften(mesh, .64 if name.startswith('cat_') else .43)
        obj = bpy.data.objects.new(name, mesh)
        collection.objects.link(obj)
        print(name, len(mesh.loop_triangles), "triangles")
        return obj


def soften(mesh, weight):
    """Keep cut edges, gently round adjacent facets of the same silhouette."""
    at = [tuple(round(c, 6) for c in v.co) for v in mesh.vertices]
    neighbors = {}
    for face in mesh.polygons:
        face.use_smooth = True
        for i in face.vertices:
            neighbors.setdefault(at[i], []).append(face.normal.copy())
    normals = []
    for face in mesh.polygons:
        n = face.normal
        for i in face.vertices:
            group = (other for other in neighbors[at[i]] if n.dot(other) > .67)
            avg = sum(group, Vector()).normalized()
            normals.append(n.lerp(avg, weight).normalized())
    mesh.normals_split_custom_set(normals)
