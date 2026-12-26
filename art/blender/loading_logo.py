"""Hand-lettered name on the harbour sign. Camera looks down -Z."""
from math import cos, sin, radians, tau

import bpy
from mathutils import Vector

import hud_kit as kit


def group(name, origin=(0, 0, 0), roll=0):
    kit.icon(name)
    root = bpy.data.objects[name]
    del root['tile']
    root.location = origin
    root.rotation_euler.z = radians(roll)
    return root


# The counters are separate closed loops. Vertices are written in sign units,
# with the baseline at zero and the cap height at one.
def _oval(w, h, x, y):
    def bend(v):
        return (1 if v >= 0 else -1)*abs(v)**.74
    return [(x+w*bend(cos(tau*i/64)), y+h*bend(sin(tau*i/64))) for i in range(64)]


GLYPHS = {
    'К': (.91, [(0, 0), (.293, 0), (.293, .389), (.408, .389), (.62, 0), (.947, 0),
                (.628, .529), (.922, 1), (.595, 1), (.398, .635), (.293, .635), (.293, 1), (0, 1)]),
    'О': (.91, _oval(.456, .512, .455, .5), _oval(.164, .27, .455, .5)),
    'Т': (.855, [(0, 1), (0, .74), (.275, .74), (.275, 0), (.58, 0), (.58, .74),
                 (.855, .74), (.855, 1)]),
    'Г': (.72, [(0, 0), (.30, 0), (.30, .731), (.72, .731), (.72, 1), (0, 1)]),
    'Р': (.827, [(0, 0), (.297, 0), (.297, .279), (.51, .279), (.684, .32),
                 (.781, .411), (.825, .553), (.825, .731), (.768, .883),
                 (.659, .964), (.491, 1), (0, 1)], _oval(.132, .14, .415, .638)),
    'А': (.948, [(-.019, 0), (.282, 0), (.336, .19), (.623, .19), (.674, 0), (.982, 0),
                 (.672, 1), (.286, 1)], [(.366, .397), (.596, .397), (.481, .803)]),
    'Д': (1.024, [(0, -.15), (.236, -.15), (.236, 0), (.787, 0), (.787, -.15),
                  (1.024, -.15), (1.024, .226), (.913, .226), (.913, 1), (.192, 1),
                  (.168, .566), (.121, .328), (.07, .226), (0, .226)],
          [(.348, .229), (.638, .229), (.638, .778), (.457, .778), (.433, .536), (.388, .328)]),
}


def _smooth(points):
    if len(points) > 40:
        return points
    result = []
    for i, pt in enumerate(points):
        v = Vector(pt)
        a = Vector(points[i-1])-v
        b = Vector(points[(i+1) % len(points)])-v
        r = min(.068, .43*a.length, .43*b.length)
        for j in range(7):
            t = j/6
            result.append(v+r*((1-t)**2*a.normalized()+t*t*b.normalized()))
    return result


def _letter(glyph, height, colour, z, drop, edge, thickness):
    width, *loops = GLYPHS[glyph]
    data = bpy.data.curves.new(glyph, 'CURVE')
    data.dimensions = '2D'
    data.fill_mode = 'BOTH'
    data.extrude = thickness
    data.bevel_depth = edge
    data.bevel_resolution = 5
    for loop in loops if edge < .1 else loops[:1]:
        pts = _smooth(loop)
        contour = data.splines.new('POLY')
        contour.use_cyclic_u = True
        contour.points.add(len(pts)-1)
        for p, (x, y) in zip(contour.points, pts):
            p.co = ((x-width/2)*height, (y-.5)*height, 0, 1)
    obj = bpy.data.objects.new(glyph+' · '+colour, data)
    name = kit.cells[-1]
    bpy.data.collections[name].objects.link(obj)
    obj.parent = bpy.data.objects[name]
    obj.location = (0, drop, z)
    data.materials.append(kit._paint(colour))


def sign():
    title = 'КОТОГРАД'
    spacing = .13
    widths = [GLYPHS[c][0]*1.24+spacing for c in title]
    x = -sum(widths)/2
    for i, (c, w) in enumerate(zip(title, widths)):
        x += w/2
        level = -.71-.024*x*x
        group(f'Sign {i+1} · {c}', (x, level, 4.5), -2.72*x)
        _letter(c, 1.24, '481438', 0, -.212, .178, .10)
        _letter(c, 1.24, 'd72051', .214, -.097, .132, .084)
        _letter(c, 1.24, 'ff6681', .337, -.048, .097, .046)
        _letter(c, 1.24, 'fffbdb', .488, 0, .028, .077)
        x += w/2
