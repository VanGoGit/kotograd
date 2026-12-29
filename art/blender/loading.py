"""Assemble the illustrated loading screen, or render the saved scene."""
from math import cos, sin, tau
from pathlib import Path
from random import Random
import sys

import bpy
from mathutils import Color, Matrix

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE))
sys.dont_write_bytecode = True
from loading_ink import illustrate
from loading_logo import group, sign
from hud_kit import ball, box, poly


# Keep the 16:10 composition in the centre. The extra coast at either
# side is for wide windows, up to 32:9, where the sky and sea are cropped.
HEIGHT = 14.0625
WIDTH = HEIGHT * 2.8
HORIZON = -.86


def _rgb(colour):
    return (*Color([v/255 for v in bytes.fromhex(colour)]).from_srgb_to_scene_linear(), 1)


def _emission(colour):
    name = 'Light · ' + colour
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    paint = bpy.data.materials.new(name)
    paint.diffuse_color = _rgb(colour)
    nodes = paint.node_tree.nodes
    shader = nodes.new('ShaderNodeEmission')
    shader.inputs['Color'].default_value = paint.diffuse_color
    paint.node_tree.links.new(shader.outputs[0], nodes['Material Output'].inputs[0])
    return paint


def _flat(obj, mat):
    obj.data.materials[0] = mat
    obj.visible_shadow = obj.visible_diffuse = obj.visible_glossy = False
    return obj


def _gradient(obj, name, stops):
    m = _emission(stops[0][1])
    nodes, links = m.node_tree.nodes, m.node_tree.links
    coords = nodes.new('ShaderNodeTexCoord')
    vector = nodes.new('ShaderNodeSeparateXYZ')
    grad = nodes.new('ShaderNodeValToRGB')
    grad.color_ramp.interpolation = 'EASE'
    grad.color_ramp.elements.remove(grad.color_ramp.elements[-1])
    for i, (h, code) in enumerate(stops):
        elem = grad.color_ramp.elements.new(h) if i else grad.color_ramp.elements[0]
        elem.color = _rgb(code)
    coords.location, vector.location, grad.location = (-800, 0), (-600, 0), (-400, 0)
    links.new(coords.outputs['Generated'], vector.inputs[0])
    links.new(vector.outputs['Y'], grad.inputs[0])
    links.new(grad.outputs[0], nodes['Emission'].inputs[0])
    _flat(obj, m).name = name


def _haze(name, z, bottom, top, stops):
    _gradient(box(0, (bottom+top)/2, z, WIDTH+.4, top-bottom, .01, 'ffffff', .001), name, stops)


def _glint(x, y, z, r, tint):
    profile = [(0, 1), (.21, .24), (.78, 0), (.21, -.24),
               (0, -1), (-.21, -.24), (-.78, 0), (-.21, .24)]
    _flat(poly([(x+u*r, y+v*r) for u, v in profile], z, .01, 'ffffff', .002), _emission(tint))


def horizon():
    group('Dusk')
    _haze('Sky', -20, HORIZON-.04, HEIGHT/2+.08,
          [(0, 'ffda92'), (.22, 'ffac83'), (.43, 'ff85a1'),
           (.69, 'ae69b8'), (1, '4c398b')])
    _haze('Lagoon', -16, -HEIGHT/2-.08, HORIZON,
          [(0, '292452'), (.32, '383a79'), (.63, '5764a6'),
           (.93, 'f58b9f'), (1, 'ffda9d')])
    sun = [(6.33*cos(i*tau/192), -.77+6.33*sin(i*tau/192)) for i in range(192)]
    _gradient(poly(sun, -19.3, .04, 'ffffff', 0), 'Sun',
              [(0, 'ff6383'), (.54, 'ff9c73'), (.77, 'ffce7a'), (1, 'fff7c0')])
    # Cut the rays on the same perimeter so the disc stays sharp.
    for i in range(4, 94, 6):
        beam = [(0, -.77)] + sun[i:i+3]
        _flat(poly(beam, -19.2, .02, 'ffffff', 0), _emission('ffebb0'))
    for x, y, r in [(-3.34, 3.92, .23), (-3.04, 4.12, .09), (2.15, 4.59, .13)]:
        _glint(x, y, -19, r, 'fffef1')
    rng = Random(82)
    for side in (-1, 1):
        for i in range(17):
            x = side*(4.4+i*.99)
            _flat(ball(x, HORIZON-.035, -17.8, 1.6, rng.uniform(.26,.9), .09,
                       'ffffff'), _emission('ed8493'))
        for i in range(14):
            x = side*(5.3+i*1.16)
            _flat(ball(x, HORIZON-.079, -17.3, 1.5, rng.uniform(.2,.62), .1,
                       'ffffff'), _emission('c26b90'))
    for i in range(94):
        x, y = rng.uniform(-WIDTH/2, WIDTH/2), rng.uniform(1.7,6.9)
        if y > 5.15 or abs(x) > 5.15:
            _glint(x, y, -19.1, rng.uniform(.022, .080), 'ffe2bc')
    for x, y, r in [(-7.75,4.24,.15), (6.54,4.68,.17), (6.85,4.37,.069),
                    (-3.81,5.69,.13), (-3.52,5.90,.06), (2.90,5.27,.09)]:
        _glint(x, y, -19, r, 'fff7d4')
    # A distant strip of illuminated houses across the water.
    for side in (-1, 1):
        x = 6.35
        while x < 14:
            w, h = rng.uniform(.18, .52), rng.uniform(.10,.43)
            shade = rng.choice(['ac5981', 'bc5a84', 'ae598e'])
            _flat(box(x*side, HORIZON+h/2-.012, -16.6, w, h, .04, 'ffffff', .015),
                  _emission(shade))
            if h > .18:
                for i in (-1, 1):
                    _wash(x*side+i*w*.21, HORIZON+h-.09, -16.41, .024, .031, 'ffe494')
            x += w+.05


def clouds():
    group('Clouds')
    for j, (x, y, scale) in enumerate([(-10.54, 3.19, 1.64), (9.64, 2.71, 1.46),
                                      (-5.74, 3.54, .57), (5.20, 3.98, .83),
                                      (7.68, .93, .78), (-7.92, .74, .91),
                                      (14.69, 1.19, 1.23), (-14.66, 1.37, 1.1),
                                      (-18.81, 3.46, 1.54), (18.47, 3.33, 1.67)]):
        for k, (dx, dy, r) in enumerate([(-1.53, -.09, .43), (-.91, .12, .65),
                                          (-.09, .30, .98), (.75, .05, .72),
                                          (1.45, -.06, .48), (1.99, -.19, .25)]):
            obj = ball(x+dx*scale*(-1)**j, y+dy*scale, -15+j*.3+k*.065, 1.17*r*scale,
                       (.63 if j in (0, 3, 5) else .77)*r*scale, .74*r*scale, 'ffd5c0')
            obj.visible_shadow = False


def _wash(x, y, z, w, h, shade):
    # A single polygon keeps the distant highlights crisp at poster size.
    pts = [(x+w*cos(i*tau/24), y+h*sin(i*tau/24)) for i in range(24)]
    _flat(poly(pts, z, .01, 'ffffff', 0), _emission(shade))


def _reflection(x, y, z, r, shades):
    for i, (offset, length) in enumerate([(0, .96), (.16, .69), (-.18, .59),
                                          (-.09, .41), (.14, .26), (-.2, .19)]):
        _wash(x+r*offset, y-r*.106*i, z+i*.032, r*length, r*.059, shades[i//2])


def sea():
    group('Ripples')
    rng = Random(140)
    for i in range(314):
        t = rng.random()**1.4
        x = rng.uniform(-WIDTH/2, WIDTH/2)
        if abs(x) < 4.5 and t > .26:
            continue
        y = HORIZON-.07-5.8*t
        colour = rng.choice([('fff4b7','fcaa94','ffe0a2'), ('ffafbd','bb77a6','ff9d96'),
                             ('8085c3','8d70af','6168ac'), ('525497','444789','6659a2'),
                             ('39336d','434180','353468')][min(4,int(t*5))])
        _wash(x, y, -14+rng.random(), rng.uniform(.09,.54)*(.6+t), rng.uniform(.009,.034), colour)
    for x, y, r in [(-8.1,-3.3,.14), (-7.92,-3.05,.08), (-5.41,-4.4,.15),
                    (7.2,-2.61,.14), (5.82,-3.23,.08), (9.2,-4.52,.19),
                    (-12.26,-2.48,.13), (-17.91,-3.19,.15), (16,-3.54,.12),
                    (12.57,-1.84,.12), (12.86,-2.14,.067), (-13.6,-4.24,.088)]:
        _glint(x, y, -12, r, 'ffecb4')
    _wash(0, -1.79, -10.0, 6.99, .87, '9973ac')
    _wash(0, -1.56, -9.94, 7.07, .82, 'fee5b0')
    _wash(0, -1.49, -9.88, 6.82, .79, '54d3ce')
    for side in (-1, 1):
        for i in range(45):
            x = rng.uniform(.6, 7.2)
            y = -1.56-.82*max(0,1-(x/7.07)**2)**.5
            _wash(x*side, y+rng.uniform(-.13,.14), -9.5+i*.024,
                  rng.uniform(.08,.47), rng.uniform(.014,.053),
                  rng.choice(['fff4bd','ffcb99','ae86ad','7cbbd8']))
        for i in range(17):
            x = rng.uniform(.4, 6.5)
            y = -1.81-.86*max(0,1-(x/7.2)**2)**.5
            _wash(x*side, y+rng.uniform(-.23,.12), -9.25+i*.025,
                  rng.uniform(.10,.57), rng.uniform(.016,.040),
                  rng.choice(['b47ba9','8d70a9','de8c9d','7b73ae']))
    _reflection(-8.66,-2.00,-6.2,.95,['c26286','ad6697','9b71a3'])
    _reflection(8.68,-2.52,-6.2,.73,['ee8a86','cf82a5','8b76a9'])
    for side in (-1, 1):
        _reflection(17*side, -1.60, -10.2, 1.68, ['c46a8f','c2789e','a576a9'])


def illustration(name, source, width, height, y, z):
    # Blender imports SVG paths from the bottom left at 90 dpi. Keep each
    # shape editable with its own colour, in the original painter's order.
    bpy.ops.import_curve.svg(filepath=str(HERE/source))
    collection = bpy.data.collections[source]
    collection.name = name
    root = bpy.data.objects.new(name, None)
    pixel = HEIGHT/1200
    root.location = (0, y*pixel, z)
    transform = Matrix.Translation((-width*pixel/2, -height*pixel/2, 0)) @ Matrix.Scale(pixel*90/.0254, 4)
    for i, obj in enumerate(collection.objects):
        obj.parent = root
        obj.data.transform(transform)
        obj.data.resolution_u = 16
        # The near paw rests on the lettering, the rest sits behind it.
        obj.location.z = i*.006 + (3 if obj.name.startswith('Grip-') else 0)
        colour = Color(obj.active_material.diffuse_color[:3]).from_scene_linear_to_srgb()
        obj.data.materials[0] = _emission(bytes(round(v*255) for v in colour).hex())
    collection.objects.link(root)


def setup(scene):
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()
    horizon()
    clouds()
    sea()
    illustration('Murlibu', 'waterfront.svg', 3360, 1200, 0, -6)
    illustration('Persik', 'persik.svg', 560, 500, 179, 2.4)
    sign()
    bpy.ops.object.camera_add(location=(0, 0, 40))
    camera = scene.camera = bpy.context.object
    camera.data.type = 'ORTHO'
    camera.data.ortho_scale = WIDTH
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 64
    scene.cycles.max_bounces = 0
    scene.cycles.use_denoising = False
    scene.cycles.tile_size = 1024
    scene.render.resolution_x = 3360
    scene.render.resolution_y = 1200
    scene.render.resolution_percentage = 100
    scene.render.dither_intensity = 0
    scene.view_settings.view_transform = 'Standard'
    illustrate(scene)
    scene.render.image_settings.file_format = 'PNG'
    scene.render.image_settings.color_mode = 'RGB'
    scene.render.image_settings.compression = 95
    scene.render.filepath = '//../splash.png'
    for area in bpy.context.screen.areas:
        if area.type == 'VIEW_3D':
            view = area.spaces.active
            view.shading.color_type = 'MATERIAL'
            view.overlay.show_overlays = False
            view.region_3d.view_perspective = 'CAMERA'
            view.region_3d.view_camera_zoom = 4


if __name__ == '__main__':
    scene = bpy.context.scene
    preview = '--draft' in sys.argv
    if '--export-only' in sys.argv and 'Persik' not in scene.objects:
        raise ValueError('Open art/Loading.blend before using --export-only')
    if '--export-only' not in sys.argv:
        setup(scene)
        if not preview:
            prefs = bpy.context.preferences.filepaths
            prefs.save_version = 0
            prefs.file_preview_type = 'NONE'
            bpy.ops.wm.save_as_mainfile(filepath=str(HERE.parent/'Loading.blend'),
                                       compress=True, relative_remap=False)
    if '--optix' in sys.argv:
        prefs = bpy.context.preferences.addons['cycles'].preferences
        prefs.compute_device_type = 'OPTIX'
        prefs.refresh_devices()
        for device in prefs.devices:
            device.use = device.type == 'OPTIX'
        scene.cycles.device = 'GPU'
    if preview:
        (ROOT/'build'/'splash-check').mkdir(parents=True, exist_ok=True)
        scene.cycles.samples = 12
        scene.render.resolution_percentage = 60
        scene.render.filepath = str(ROOT/'build'/'splash-check'/'postcard.png')
    else:
        scene.render.filepath = str(ROOT/'splash.png')
    bpy.ops.render.render(write_still=True)
