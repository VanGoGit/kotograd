"""Stepped colour on the clouds and on the rim of the harbour sign."""
import bpy


def _node(tree, kind, x, y):
    node = tree.nodes.new(kind)
    node.location = (x, y)
    return node


def _cel_shader():
    tree = bpy.data.node_groups.new('Harbour · cel paint', 'ShaderNodeTree')
    tree.interface.new_socket(name='Paint', in_out='INPUT', socket_type='NodeSocketColor')
    tree.interface.new_socket(name='Surface', in_out='OUTPUT', socket_type='NodeSocketShader')
    link = tree.links.new
    paint = _node(tree, 'NodeGroupInput', -210, 230)
    geo = _node(tree, 'ShaderNodeNewGeometry', -690, 0)
    light = _node(tree, 'ShaderNodeNormal', -480, 0)
    light.outputs['Normal'].default_value = (-.56, .73, .39)
    link(geo.outputs['Normal'], light.inputs['Normal'])
    bands = _node(tree, 'ShaderNodeValToRGB', -270, 0)
    link(light.outputs['Dot'], bands.inputs[0])
    ramp = bands.color_ramp
    ramp.interpolation = 'CONSTANT'
    ramp.elements[0].color = (.68, .39, .52, 1)
    ramp.elements.new(.12).color = (.94, .68, .62, 1)
    ramp.elements.new(.31).color = (1, .99, .95, 1)
    ramp.elements[-1].position = .87
    ramp.elements[-1].color = (1.17, 1.10, .99, 1)
    multiply = _node(tree, 'ShaderNodeVectorMath', 35, 185)
    multiply.operation = 'MULTIPLY'
    link(paint.outputs['Paint'], multiply.inputs[0])
    link(bands.outputs['Color'], multiply.inputs[1])
    emit = _node(tree, 'ShaderNodeEmission', 245, 185)
    link(multiply.outputs[0], emit.inputs['Color'])
    out = _node(tree, 'NodeGroupOutput', 455, 185)
    link(emit.outputs[0], out.inputs['Surface'])
    return tree


def illustrate(scene):
    shader = _cel_shader()
    for mat in {o.active_material for o in scene.objects if o.active_material}:
        tree = mat.node_tree
        surface = tree.nodes['Material Output'].inputs['Surface']
        bsdf = surface.links[0].from_node
        if bsdf.type != 'BSDF_PRINCIPLED':
            continue
        cel = _node(tree, 'ShaderNodeGroup', *bsdf.location)
        cel.node_tree = shader
        cel.inputs['Paint'].default_value = mat.diffuse_color
        tree.links.new(cel.outputs['Surface'], surface)
        tree.nodes.remove(bsdf)
