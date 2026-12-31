"""Render a winter edition of the harbour from the editable Loading.blend.

blender -b art/Loading.blend --python art/blender/loading_winter.py [-- --draft]
This is a non-destructive variation. The source scene is never saved.
"""
from pathlib import Path
from math import cos, sin, tau
from random import Random
import sys

import bpy

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.dont_write_bytecode = True
from loading import ROOT, HEIGHT, _emission, _rgb, illustration


def winter_palette():
    # Keep Persik, the sign and the original warm window light.
    for obj in bpy.data.collections['Dusk'].objects:
        if obj.name == 'Sun' or (obj.active_material and obj.active_material.name == 'Light · ffebb0'):
            obj.location.y += .78
    for name, colours in {
        'Sky': ['ffbc9b','b998db','5a8bd3','3552a1','161648'],
        'Lagoon': ['12163c','26376d','316db2','80cde6','f7c5e0'],
        'Sun': ['ffd596','ffe3ab','ffedbc','fffbe8'],
    }.items():
        mat = bpy.data.objects[name].active_material
        ramp = next(n for n in mat.node_tree.nodes if n.type == 'VALTORGB')
        for elem, code in zip(ramp.color_ramp.elements, colours):
            elem.color = _rgb(code)
    for obj in bpy.data.collections['Clouds'].objects:
        if obj.active_material:
            shader = next(n for n in obj.active_material.node_tree.nodes if n.type == 'GROUP')
            shader.inputs['Paint'].default_value = _rgb('98d5fc')
    for shelf, palette in {
        'Dusk': {'ffebb0':'fff6dc', 'ed8493':'8387cb','c26b90':'465c9d',
                 'ac5981':'43427e', 'bc5a84':'2e3b72', 'ae598e':'3a427a'},
        'Murlibu': {'ffad58':'bce5ff','ffe596':'fffde9','e77a52':'8cb4ef',
                    'ffb856':'d6ecff','ffdf81':'fffeec','ffe291':'d1e6ff',
                    '56b76c':'e6f4ff','aa5ca4':'5590c6','ee96da':'e0f6ff',
                    'ffd7cc':'fffef4','59ba60':'cbecff','b5e261':'ffffff',
                    '11766a':'167380','52bf68':'bfeaff','ffe67d':'f7fbff'},
        'Ripples': {'ffafbd':'e7deff','bb77a6':'5a8ad3','ff9d96':'64bae5',
                    'fcaa94':'7ac8e9','ffe0a2':'ffe1b4','54d3ce':'66bceb',
                    '8085c3':'63a8e3','8d70af':'6682cd','6168ac':'6290bb',
                    '39336d':'192557','444789':'244282','434180':'243972'}
    }.items():
        for obj in bpy.data.collections[shelf].objects:
            if obj.active_material:
                code = obj.active_material.name.split(' · ')[-1]
                if code in palette:
                    obj.data.materials[0] = _emission(palette[code])


def snowfall():
    rng = Random(2601)
    # Backlit flakes on the far shore. Leave the logo and progress bar clear.
    specks = {shade: [] for shade in ['fffdea','bde8fc','d6e8ff']}
    for _ in range(510):
        x, y = rng.uniform(0,3360), rng.uniform(0,1200)
        if abs(x-1680) < 595 and y > 776:
            continue
        r = 1.15 + 3.65*rng.random()**3
        specks[rng.choice(list(specks))].append([(x+r*cos(a*tau/10),y+r*sin(a*tau/10)) for a in range(10)])
    for x,y,r in [(1212,194,30),(1094,340,15),(813,446,34),(977,97,16),
                  (593,616,19),(2179,143,26),(2370,300,17),(2510,435,30),
                  (2671,103,17),(3021,361,20),(440,110,29),(604,816,13),
                  (1358,264,16),(1930,311,18),(2263,858,14),(1218,894,19)]:
        pts = []
        for i in range(6):
            a = tau*i/6+x
            for u, v in ((.15,-.09),(.47,-.09),(.68,-.31),(.78,-.21),(.65,-.08),
                         (1,-.08),(1,.08),(.65,.08),(.78,.21),(.68,.31),(.47,.09)):
                pts.append((x+r*(u*cos(a)-v*sin(a)),y+r*(v*cos(a)+u*sin(a))))
        specks['fffdea'].append(pts)
    pixel = HEIGHT/1200
    for tint, polygons in specks.items():
        data = bpy.data.curves.new('Falling snow', 'CURVE')
        data.dimensions = '2D'
        data.fill_mode = 'BOTH'
        for points in polygons:
            spline = data.splines.new('POLY')
            spline.use_cyclic_u = True
            spline.points.add(len(points)-1)
            for p,(x,y) in zip(spline.points, points):
                p.co = ((x-1680)*pixel, (600-y)*pixel, 0, 1)
        data.materials.append(_emission(tint))
        obj = bpy.data.objects.new('Falling snow · '+tint,data)
        obj.location.z = -7
        bpy.context.scene.collection.objects.link(obj)


if __name__ == '__main__':
    scene = bpy.context.scene
    if 'Persik' not in scene.objects:
        raise ValueError('Open art/Loading.blend before running loading_winter.py')
    winter_palette()
    snowfall()
    illustration('Winter', 'frost.svg', 3360, 1200, 0, 3.0)
    # Only the snow on the lettering crosses in front of the solid sign.
    for obj in bpy.data.collections['Winter'].objects:
        if obj.name.startswith('Snowcap-'):
            obj.location.z += 3
    target = ROOT/'splash_winter.png'
    if '--draft' in sys.argv:
        scene.cycles.samples = 5
        scene.render.resolution_percentage = 45
        target = ROOT/'build'/'splash-check'/'winter.png'
        target.parent.mkdir(parents=True, exist_ok=True)
    scene.render.filepath = str(target)
    bpy.ops.render.render(write_still=True)
