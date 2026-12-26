"""Run in Blender in background mode. See art/README.md."""
from pathlib import Path
import sys

import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.dont_write_bytecode = True
from kit import Part
import jetty, houses, cats, park, scratcher, landmarks, vehicles, gouache
import outdoors, wardrobe, furnish, districts, coast, wildlife, rooms, comfort


PACKS = {
    'promenade': (houses, jetty, park, cats, scratcher, landmarks, vehicles),
    'outdoors': (outdoors, coast, wildlife),
    'districts': (districts,),
    'wardrobe': (wardrobe,),
    'furnish': (furnish, rooms, comfort),
}

# A separate side shelf for animated parts. Large light volumes stay
# clear of the street props, and the other libraries retain their positions.
EFFECTS = ('out_gull', 'out_butterfly', 'out_balloon', 'out_beacon',
           'out_headlights', 'out_wake', 'out_spotlight')


SQUARE = {
    'townhall': (-2.7, 4.5, 0), 'farm': (4.6, 4.6, 0),
    'house': (-7.3, 4.5, 0), 'house_1': (-10.6, 4.5, 0),
    'cafe': (5.16, -.35, 0), 'bakery': (-5.85, -.45, 0), 'shop': (8.61, -.35, 0),
    'palm': (6.34, .94, 0), 'palm_1': (-5.35, 1.24, 0), 'palm_2': (1.14, 2.4, 0),
    'palm_3': (-8.4, -.16, 0), 'fountain': (1.86, -.65, 0), 'flowers': (3.56, -2.35, 0),
    'bench': (-2.66, -.81, 0), 'lantern': (-3.81, -1.42, 0), 'jacaranda': (-8.5, 1.24, 0),
    'cattree': (2.12, -3.2, 0),
    'cat_jacket': (0, -3.1, 0), 'cat_head': (0, -3.1, 1.106),
    'cat_eyes': (0, -3.1, 1.121), 'cat_arm': (.289, -3.1, .668),
    'cat_leg': (.142, -3.1, .36), 'cat_tail': (0, -2.92, .34),
}


def display(scene, paint):
    # Linked copies complete the mayor, but only one arm and leg go to Godot.
    props = bpy.data.collections.new("Studio")
    scene.collection.children.link(props)
    for piece in bpy.data.collections["Mayor"].objects:
        piece.location.x -= .85
    for limb in ('cat_arm', 'cat_leg'):
        left = bpy.data.objects[limb].copy()
        props.objects.link(left)
        left.location.x -= 2 * SQUARE[limb][0]
        left['game_asset'] = False
    floor = Part()
    floor.box((-1, -.19, -1.83), (24., .36, 12.32), '88b879', .16)
    floor.box((-1, -.36, -1.83), (24.1, .22, 12.42), '178783', .1)
    for j in range(24):
        floor.box((j-12.5, -.029, 3.06), (.982, .058, 2.), 'ffdda2' if j%2 else 'f5c99b')
    floor.finish("Plinth", props, paint)
    bpy.ops.object.camera_add(location=(-3.9, -17.8, 6.21))
    camera = scene.camera = bpy.context.object
    camera.data.lens = 45
    camera.rotation_euler = (Vector((.05, 0, 2.15)) - camera.location).to_track_quat('-Z', 'Y').to_euler()
    scene.render.engine = 'BLENDER_WORKBENCH'
    scene.render.resolution_x = 1440
    scene.render.resolution_y = 900
    scene.render.resolution_percentage = 100
    scene.display.shading.color_type = 'VERTEX'
    scene.display.shading.show_backface_culling = True
    scene.display.shading.studio_light = 'paint.sl'
    scene.display.shading.shadow_intensity = .22
    scene.display.shading.show_cavity = True
    scene.display.shading.cavity_type = 'WORLD'
    scene.display.shading.show_shadows = True
    scene.world.color = (.32, .7, .83)
    for area in bpy.context.screen.areas:
        if area.type == 'VIEW_3D':
            space = area.spaces.active
            space.shading.color_type = 'VERTEX'
            space.shading.show_backface_culling = True
            space.shading.studio_light = 'paint.sl'
            space.overlay.show_overlays = False
            space.region_3d.view_distance = 15
            space.region_3d.view_rotation = camera.rotation_euler.to_quaternion()
            space.region_3d.view_location = Vector((.05, 0, 1.95))


def make_studio(texture_path):
    scene = bpy.context.scene
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()
    paint = bpy.data.materials.new(name='Gouache')
    paint.use_backface_culling = True
    nodes = paint.node_tree.nodes
    shader = nodes.get("Principled BSDF")
    shader.inputs['Roughness'].default_value = .95
    colors = nodes.new("ShaderNodeVertexColor")
    colors.layer_name = 'Paint'
    colors.location = (-350, 260)
    paint.node_tree.links.new(colors.outputs['Color'], shader.inputs['Base Color'])
    printed = gouache.preview(paint, gouache.bake(texture_path))
    parts = {}

    def kit(name):
        return parts.setdefault(name, Part(name.endswith('_glass')))

    libraries = {}
    for pack, modules in PACKS.items():
        for module in modules:
            module.build(kit)
        for key in parts:
            libraries.setdefault(key, pack)

    # Store alternate models on shelves behind the plaza. The game uses
    # only local mesh coordinates, so moving a model here is harmless.
    groups = {}
    shelves = {}
    row_y = 13
    last_pack = None
    for key, part in parts.items():
        name = key.removesuffix('_glass')
        group = 'Mayor' if name.startswith('cat_') and name in SQUARE else name
        if group not in groups:
            groups[group] = bpy.data.collections.new(group)
            scene.collection.children.link(groups[group])
        obj = part.finish(key, groups[group], printed if any(part.prints) else paint)
        obj['game_asset'] = True
        pack = obj['library'] = libraries[key]
        if pack != last_pack:
            if last_pack:
                row_y += ((len(shelves) + 9) // 10) * spacing + 6
            last_pack = pack
            shelves = {}
            spacing = {'promenade': 7, 'districts': 11, 'wardrobe': 2, 'furnish': 5}.get(pack, 6)
        if name in SQUARE:
            obj.location = SQUARE[name]
        elif name in EFFECTS:
            obj.location = (38, row_y + EFFECTS.index(name)*5, 16 if name == 'out_spotlight' else 0)
            obj.hide_render = True
        else:
            shelf = shelves.setdefault(name, len(shelves))
            obj.location = ((shelf % 10 - 4.5)*spacing, row_y + (shelf // 10)*spacing, 0)
            # The remote coastline is built in world metres. Keep the four
            # formations together at the back, clear of the street props.
            if name in ('out_light_islet', 'out_butte', 'out_cliffs', 'out_arch'):
                obj.location = {'out_light_islet':(-75,30,0), 'out_butte':(-75,60,0),
                                'out_cliffs':(73,40,0), 'out_arch':(75,105,0)}[name]
            elif name == 'out_bunting':
                obj.location = (56, row_y, 0)
            elif name in ('room_shell', 'room_parquet', 'room_ceramic', 'room_dancefloor'):
                bay = ('room_shell', 'room_parquet', 'room_ceramic', 'room_dancefloor').index(name)
                obj.location = (-35, row_y + bay*8, 0)
            obj.hide_render = True
    scene.view_settings.view_transform = 'Standard'
    display(scene, paint)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.context.preferences.filepaths.file_preview_type = 'NONE'
    bpy.ops.wm.save_as_mainfile(filepath=str(HERE.parent/'Kotograd.blend'), compress=True)


target = HERE.parents[1] / 'assets' / 'promenade.glb'
target.parent.mkdir(exist_ok=True)
if '--export-only' not in sys.argv:
    make_studio(target.with_name('gouache.png'))
models = [obj for obj in bpy.context.scene.objects if obj.get('game_asset')]
if not models:
    raise ValueError('Open art/Kotograd.blend for --export-only')
for pack in PACKS:
    target = target.with_name(pack + '.glb')
    bpy.ops.object.select_all(action='DESELECT')
    for obj in models:
        if obj.get('library', 'promenade') == pack:
            obj.select_set(True)
    if not bpy.context.selected_objects:
        raise ValueError(f'No selection for {pack}')
    bpy.ops.export_scene.gltf(filepath=str(target), export_format='GLB', export_yup=True,
                              use_selection=True, export_materials='NONE', export_vertex_color='ACTIVE',
                              export_animations=False, export_texcoords=True, export_apply=True)
    print("Packed", target, target.stat().st_size, "bytes")
