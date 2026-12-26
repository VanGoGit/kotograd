"""Rebuild the interface workshop, or render its hand-edited copy. See art/README.md."""
from math import cos, radians, sin
from pathlib import Path
import sys

import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE))
sys.dont_write_bytecode = True
import hud_city, hud_actions, hud_tools
from hud_kit import COLUMNS, SIDE, ball, box, disk, icon, line, poly, ring, cells


def controls():
    for hot in (False, True):
        for plus in (True, False):
            icon(('plus' if plus else 'minus') + ('_hot' if hot else ''))
            disk(0, -2, 0, 43, 16, 'bd255e' if hot else '241b43', 7)
            disk(0, 2, 6, 42, 18, 'ff83a5' if hot else '66548f', 8)
            box(0, 2, 15, 47, 10, 10, 'fff7e2', 4)
            if plus:
                box(0, 2, 15.1, 10, 47, 10, 'fff7e2', 4)
    icon('knob')
    ball(0, 0, 9, 43, 43, 23, 'ff6596')

    icon('bezel')
    disk(0, -2, 0, 45, 16, '271c42', 5)
    disk(0, 1, 7, 44, 13, 'ff507c', 5)
    ring(0, 1, 13, 39, 4, 'ffe590')

    icon('menu')
    for y in (-25, 0, 25):
        box(0, y, 4, 76, 14, 14, 'ff9ab3', 6)

    icon('sunset')
    disk(0, 0, 0, 42, 16, 'ffce57', 7)
    for i, width in enumerate((87, 76, 54)):
        box(0, -6-13*i, 9, width, 5+2*i, 6, 'ff6699', 2)


def frames():
    # 100 × 56 px crop at the centre of each tile. A level face with parallel
    # edges lets Godot extend the middle without stretching the moulded corners.
    for name, lower, rim, top in [
            ('night', '1d1534', '82517a', '302246'),
            ('plum', '36183f', 'aa6299', '614078'),
            ('rose', 'a82a53', 'ff7392', 'ff91ac'),
            ('lilac', '886399', 'c5a5e8', 'efdbff'),
            ('peach', 'bd573c', 'ff9b52', 'ffce70'),
            ('paper', 'cfa4c4', 'edbfd6', 'fffaf9'),
            ('sheet', '332045', 'ce97b5', 'ffeaf2'),
            ('mint', '167581', '44cebf', '7affd9')]:
        icon(name)
        # Model in pixel units here, with a slight shift for the lower lip.
        u = 100 / SIDE
        for y, z, w, h, radius, bevel, col in [
                (0, 0, 98, 54, 11, 2, lower), (1, 4, 97, 52, 11, 2, rim),
                (1.5, 8, 94, 48, 10, 4, top)]:
            outline = []
            for i, (sx, sy) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
                for step in range(7):
                    a = radians(i*90 + step*15)
                    outline.append((u*(sx*(w/2-radius) + radius*cos(a)),
                                    u*(y + sy*(h/2-radius) + radius*sin(a))))
            poly(outline, z*u, 10*u, col, bevel*u)


def widgets():
    # Godot sizes form controls from their texture, so bake at 24 px here.
    ink = '2a1c47'
    for name in ('close', 'arrow', 'unchecked', 'checked', 'off', 'on', 'search', 'slider'):
        icon(name)
        bpy.data.objects[name].scale = Vector((1, 1, 1)) * (24 / SIDE)
        if name == 'close':
            for angle in (-45, 45):
                box(0, 0, 8, 74, 15, 14, ink, 6, angle)
        elif name == 'arrow':
            line([(-22, 10), (0, -12), (22, 10)], 8, 8, ink)
        elif name in ('unchecked', 'checked'):
            box(0, 0, 0, 84, 84, 40, '78517c', 19)
            box(0, 2, 15, 72, 72, 32, 'fff7ff' if name == 'unchecked' else 'ff83a3', 15)
            if name == 'checked':
                line([(-20, 2), (-6, -12), (20, 15)], 33, 7, ink)
        elif name in ('off', 'on'):
            active = name == 'on'
            x = 45 if active else -45
            box(0, 0, 4, 182, 84, 84, 'ff74a3' if active else '94789f', 41)
            disk(x, 2, 44, 32, 24, 'fff4d7', 11)
            if active:
                line([(-62, 1), (-49, -10), (-26, 13)], 49, 6, ink)
            else:
                for angle in (-45, 45):
                    box(44, 1, 48, 46, 11, 10, 'fff4ff', 5, angle)
        elif name == 'search':
            box(20, -20, 2, 55, 17, 15, ink, 7, -45)
            disk(-9, 9, 11, 32, 14, ink, 6)
            ball(-9, 9, 19, 23, 23, 9, '4de4cf')
        elif name == 'slider':
            for x, r, color in [(-50, 40, 'ff85ae'), (50, 45, 'ff477d')]:
                disk(x, 0, 0, r, 22, '8e2858', 9)
                ball(x, 2, 8, r-5, r-5, 24, color)


def workshop(scene):
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()
    hud_city.build()
    hud_actions.build()
    hud_tools.build()
    controls()
    frames()
    widgets()
    rows = len(cells) // COLUMNS
    assert rows*COLUMNS == len(cells)
    origin = Vector(((COLUMNS-1)*50, -(rows-1)*50, 0))
    bpy.ops.object.camera_add(location=origin+Vector((0, 0, 900)))
    camera = scene.camera = bpy.context.object
    camera.data.type = 'ORTHO'
    camera.data.ortho_scale = COLUMNS*100
    camera.data.clip_end = 2000
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 48
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 3
    scene.render.resolution_x = COLUMNS*SIDE
    scene.render.resolution_y = rows*SIDE
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.view_settings.view_transform = 'Standard'
    scene.world.node_tree.nodes['Background'].inputs['Color'].default_value = (.5, .47, .6, 1)
    for ray, strength, tint, spread in [
            ((.45, -.74, -1), 2.05, (1, .9, .8), 29),
            ((-.95, -.2, -.22), 1.65, (.69, .84, 1), 20)]:
        bpy.ops.object.light_add(type='SUN', location=origin-Vector(ray)*400)
        sun = bpy.context.object
        sun.rotation_euler = Vector(ray).to_track_quat('-Z', 'Y').to_euler()
        sun.data.energy = strength
        sun.data.color = tint
        sun.data.angle = radians(spread)
    for area in bpy.context.screen.areas:
        if area.type == 'VIEW_3D':
            space = area.spaces.active
            space.shading.color_type = 'MATERIAL'
            space.shading.studio_light = 'paint.sl'
            space.overlay.show_overlays = False
            space.region_3d.view_perspective = 'CAMERA'
            space.region_3d.view_camera_zoom = 5
    scene.render.image_settings.file_format = 'PNG'
    scene.render.image_settings.color_mode = 'RGBA'
    scene.render.filepath = '//../assets/harbor_ui.png'
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art'/'Interface.blend'), compress=True,
                               relative_remap=False)


def export(scene):
    roots = [obj for obj in scene.objects if 'tile' in obj]
    names = {obj['tile']: obj.name for obj in roots}
    if (len(roots) != 64 or set(names) != set(range(64)) or
            scene.render.resolution_x != COLUMNS*SIDE or scene.render.resolution_y != 8*SIDE):
        raise ValueError('Expected Interface.blend with an 8 × 8 grid')
    for obj in roots:
        i = obj['tile']
        expected = Vector((100*(i % COLUMNS), -100*(i // COLUMNS), 0))
        if not obj.name.isidentifier() or (obj.location-expected).length > .01:
            raise ValueError(f'Check name and position of tile {i} ({obj.name})')
    scene.render.filepath = str(ROOT/'assets'/'harbor_ui.png')
    scene.render.resolution_percentage = 100
    bpy.ops.render.render(write_still=True)
    with (ROOT/'scripts'/'harbor'/'baked_ui.gd').open('w', encoding='utf8', newline='\n') as f:
        f.write('extends RefCounted\n## Generated with harbor_ui.png by art/blender/hud.py.\n')
        f.write(f'const SIDE := {SIDE}\nconst COLUMNS := {COLUMNS}\nconst KEYS := [\n')
        for i in range(0, len(names), COLUMNS):
            f.write('\t' + ', '.join(f'"{names[j]}"' for j in range(i, i+COLUMNS)) + ',\n')
        f.write(']\n')


if __name__ == '__main__':
    if '--export-only' not in sys.argv:
        workshop(bpy.context.scene)
    export(bpy.context.scene)
