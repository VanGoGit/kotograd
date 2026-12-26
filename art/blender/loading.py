"""Build the loading screen from the harbour models, or render the saved scene."""
from math import cos, sin, radians, tau
from pathlib import Path
from random import Random
import sys

import bpy
from mathutils import Color, Euler, Matrix, Vector

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE))
sys.dont_write_bytecode = True
from loading_logo import group, sign
from hud_kit import ball, box, poly
from kit import Part
import park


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
    sun = [(5.83*cos(i*tau/192), -.77+5.83*sin(i*tau/192)) for i in range(192)]
    _gradient(poly(sun, -19.3, .04, 'ffffff', 0), 'Sun',
              [(0, 'ff6383'), (.54, 'ff9c73'), (.77, 'ffce7a'), (1, 'fff7c0')])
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


def goldfish():
    # The golden fish that sits on top of the fountain, mid-leap.
    group('Goldfish')
    fish = Part()
    park.fish(fish)
    obj = fish.finish('Fountain fish', bpy.data.collections['Goldfish'], bpy.data.materials['Gouache'])
    obj.parent = bpy.data.objects['Goldfish']
    obj.data.transform(Matrix.Translation((0, 0, -2.01)))
    obj.rotation_euler = (radians(-90), 0, radians(-17))
    obj.location = (8.64, -1.40, -4.8)
    obj.scale = (-.78, .78, .78)
    _wash(9.07, -2.38, -5.3, .92, .102, 'ffe7be')
    _wash(9.12, -2.38, -5.2, .63, .064, 'f59b93')
    for dx, dy, r, turn in [(-.4,.11,.08,52), (-.52,.38,.06,21), (-.12,.15,.09,9),
                             (.20,.11,.10,-26), (.53,.27,.078,-52), (.43,.57,.047,-35)]:
        ball(9.1+dx, -2.39+dy, -4.1, r, r*1.71, r, '9cf6ed', turn)
    _glint(7.72, -1.17, -4, .154, 'fff7d4')
    _glint(8.07, -.76, -4, .094, 'fff7d4')


def _town_models():
    names = ['cat_head', 'cat_head_patch', 'cat_eyes', 'cat_jacket', 'cat_arm',
             'townhall','cafe','house','pier_wheel','pier_capsules','palm',
             'palm_1','palm_2','jacaranda','out_lighthouse','out_gull','vehicle_yacht']
    with bpy.data.libraries.load(str(HERE.parent/'Kotograd.blend')) as (library, target):
        target.objects = [n for n in library.objects if n.removesuffix('_glass') in names]
    # Keep the original painted coat, jacket twill and shopfronts. Pack the
    # shared brush atlas so the saved poster can be moved independently.
    atlas = bpy.data.images['Gouache']
    if not atlas.packed_file:
        atlas.filepath = str(ROOT/'assets'/'gouache.png')
        atlas.pack()
        atlas.filepath_raw = '//../assets/gouache.png'
    models = {}
    for obj in target.objects:
        mesh = obj.data
        if obj.name.endswith('_glass'):
            mesh.materials[0] = _emission('fff598')
        else:
            shader = mesh.materials[0].node_tree.nodes['Principled BSDF']
            shader.inputs['Roughness'].default_value = .56
            # Keep unprinted faces clear of the repeating brush at tile edges.
            if 'Print' in mesh.uv_layers:
                for uv in mesh.uv_layers['Print'].uv:
                    if uv.vector.x == 0:
                        uv.vector = (-1, -1)
        models[obj.name] = mesh
    bpy.data.batch_remove(ids=target.objects)
    return models


def mayor(models):
    # Keep the ginger mayor's geometry, original Paint layer and face pivots
    # from people_actor.gd. Only the pose differs from the in-game idle.
    root = group('Persik', (-.16, -1.72, 2.48))
    root.scale = (3.64,)*3

    def piece(name, x, y, z, angle=0, tilt=0):
        obj = bpy.data.objects.new(name, models[name])
        bpy.data.collections['Persik'].objects.link(obj)
        obj.parent = root
        obj.location = (x, y, z)
        obj.rotation_euler = (radians(-90+tilt), 0, radians(angle))
        return obj

    piece('cat_jacket', 0, 0, 0)
    head = piece('cat_head', -.012, 1.106, .02, 5)
    eyes = piece('cat_eyes', 0, 0, .015)
    eyes.parent = head
    eyes.rotation_euler = (0, 0, 0)
    piece('cat_arm', -.289, .668, .02, -43, -30)
    wave = piece('cat_arm', .289, .668, .16, 114, -40)
    wave.scale = (1.12, 1.12, 1.45)
    # The underside is only visible here. Give the raised mitten little pads.
    pads = group('Paw pads', (2.014, 1.235, 4.65), -24)
    bpy.context.view_layer.update()
    pads.parent = wave
    pads.matrix_parent_inverse = wave.matrix_world.inverted()
    for i in (-1, 0, 1):
        ball(.184*i, .148-.06*abs(i), -.02, .073, .095, .061, 'ff8173', -i*24)
    for s in (-1, 1):
        ball(s*.066, -.117, 0, .13, .099, .054, 'ff8173', -s*17)
    ball(0, -.043, 0, .111, .104, .06, 'ff8173')


def waterfront(models):
    collection = bpy.data.collections.new('Murlibu')
    bpy.context.scene.collection.children.link(collection)

    def place(name, x, y, z, scale, yaw=0, bank=0, pitch=12):
        for model in (name, name+'_glass'):
            if model not in models:
                continue
            obj = bpy.data.objects.new(model, models[model])
            collection.objects.link(obj)
            obj.location = (x, y, z)
            obj.scale = (scale,)*3
            roll = Euler((radians(-90-pitch), 0, radians(bank))).to_matrix()
            turn = Euler((0, 0, radians(yaw))).to_matrix()
            obj.rotation_euler = (roll @ turn).to_euler()

    group('Sandbar')
    for side in (-1, 1):
        x = side*17
        _wash(x, -1.54, -10, 2.05, .114, 'ffdb9a')
        ball(x, -1.48, -9, 1.78, .29, .45, 'ffc15c')
        ball(x, -1.31, -9, 1.48, .25, .48, '77bd71')
        place('palm_1', x, -1.19, -8, .63 if side < 0 else .52, side*74)
        if side < 0:
            place('palm_2', x-.7, -1.19, -8.13, .41, 39)
        for i, tint in enumerate(['227f74', '65c451', 'fedd92', '2ca572']):
            r = [.18, .24, .12, .17][i]
            ball(x+side*(i*.23-.3), -1.24, -7, r, .9*r, r, tint)
        if side > 0:
            place('out_gull', x-.81, -.93, -7.3, .73, -45, 12, 14)
            place('out_gull', x-1.6, -.42, -7.3, .56, -42, -15, 20)
    ball(0, -1.33, -4, 6.67, .81, 2.14, 'ffc15c')
    ball(0, -1.13, -4, 6.43, .73, 1.97, '79c45e')
    place('townhall', -3.73, -.59, -4, .60, 17)
    place('house', -4.89, -.84, -2.52, .45, 26)
    place('cafe', 4.93, -.95, -2.38, .43, -19)
    place('pier_wheel', 4.04, -.54, -5, .52, -15)
    place('pier_capsules', 4.18, 1.32, -5.10, .52, -15)
    place('out_lighthouse', 6.10, -.91, -5.52, .56, -7, 0, 6)
    place('palm_2', -5.93, -1.33, -3.07, .70, 18)
    place('palm_1', 6.10, -1.44, -2.64, .48, -97)
    place('palm', 2.88, -.95, -2.9, .43, -34)
    place('jacaranda', -2.23, -.76, -2.63, .57, 14)
    rng = Random(9)
    for s in (-1, 1):
        for i in range(17):
            x = s*(4.57+rng.random()*1.66)
            y = rng.uniform(-1.39,-1.03)
            r = rng.uniform(.18,.40)
            ball(x, y, rng.uniform(-1.55,-.33), r, r*.8, r*.81, rng.choice(['128779','33b36e','95d548']))
        for x, y, scale in [(5.40, -1.11, .131), (5.66, -1.31, .092), (6.02, -1.07, .075)]:
            for i in range(5):
                a = tau*i/5
                ball(s*x+scale*.67*cos(a), y+scale*.67*sin(a), .10,
                     scale*.53, scale*.5, scale*.38, 'ff5b67' if scale > .10 else 'fff6c1')
            ball(s*x, y, .15, scale*.46, scale*.46, scale*.39, 'ffbd20')
    for x, y, r, tilt in [(-6.52, 2.48, .84, -12), (-7.46, 2.10, .52, 15),
                           (2.69, 3.52, .87, 17), (3.49, 3.21, .53, -6)]:
        place('out_gull', x, y, -6.5, r, -18, tilt, 18)
    place('vehicle_yacht', -8.63, -1.80, -4.8, .83, 72)
    place('cat_head_patch', -8.23, -1.20, -5.4, .418, 13, -7, 0)
    place('cat_eyes', -8.23, -1.194, -5.4, .418, 13, -7, 0)
    ball(-8.23, -1.46, -5.39, .15, .16, .14, '237da2')
    for s in (-1, 1):
        ball(-8.23+s*.117, -1.412, -4.46, .066, .066, .066, 'fff2cd')
    _wash(-8.69, -1.89, -5.8, 1.21, .093, 'ffdeb1')


def setup(scene):
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()
    horizon()
    clouds()
    sea()
    models = _town_models()
    waterfront(models)
    goldfish()
    mayor(models)
    sign()
    bpy.ops.object.camera_add(location=(0, 0, 40))
    camera = scene.camera = bpy.context.object
    camera.data.type = 'ORTHO'
    camera.data.ortho_scale = WIDTH
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 128
    scene.cycles.max_bounces = 3
    scene.cycles.use_denoising = True
    scene.cycles.tile_size = 1024
    scene.cycles.denoising_prefilter = 'FAST'
    scene.cycles.denoising_use_gpu = True
    scene.render.resolution_x = 3360
    scene.render.resolution_y = 1200
    scene.render.resolution_percentage = 100
    scene.render.dither_intensity = 0
    scene.view_settings.view_transform = 'Standard'
    scene.world.node_tree.nodes['Background'].inputs['Color'].default_value = (.58, .38, .56, 1)
    for vector, strength, tint, spread in [
            ((.56, -.70, -1), 2.26, (1, .84, .66), 28),
            ((-.9, -.23, -.32), 1.1, (.66, .72, 1), 25),
            ((-.36, -.56, 1), 4.8, (1, .53, .24), 16),
            ((.65, -.28, 1), 2.3, (1, .62, .46), 15)]:
        bpy.ops.object.light_add(type='SUN', location=-Vector(vector)*15)
        lamp = bpy.context.object
        lamp.rotation_euler = Vector(vector).to_track_quat('-Z', 'Y').to_euler()
        lamp.data.energy = strength
        lamp.data.color = tint
        lamp.data.angle = radians(spread)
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
        scene.cycles.denoiser = 'OPTIX'
    if preview:
        (ROOT/'build'/'splash-check').mkdir(parents=True, exist_ok=True)
        scene.cycles.samples = 12
        scene.render.resolution_percentage = 60
        scene.render.filepath = str(ROOT/'build'/'splash-check'/'postcard.png')
    else:
        scene.render.filepath = str(ROOT/'splash.png')
    bpy.ops.render.render(write_still=True)
