"""Seamless brush masks for the Compatibility renderer, baked once in Blender.

Each cell holds three independent paints: shadow, highlight and a spot colour.
A wrapped border keeps bilinear filtering on the correct side of the seams.
The palette stays on the mesh so all colour variants use the same print.
"""
from math import atan2, cos, sin, tau, ceil
from random import Random

import bpy
import numpy as np


SIDE, BORDER = 352, 16
Y, X = (np.indices((SIDE, SIDE), dtype=np.float32) + .5) / SIDE


class Block:
    def __init__(self, seed):
        self.rng = Random(seed)
        self.pix = np.zeros((SIDE, SIDE, 3), dtype=np.float32)

    def dab(self, x, y, a, b, ink, angle=0, edge=5):
        """One tapered brush impression, wrapping at the repeat boundaries."""
        r = ceil(max(a, b)*SIDE)+1
        i = np.arange(-r, r+1)+int(x*SIDE)
        j = np.arange(-r, r+1)+int(y*SIDE)
        dx, dy = (i+.5)/SIDE-x, ((j+.5)/SIDE-y)[:, None]
        u = (dx*cos(angle)+dy*sin(angle))/a
        v = (dy*cos(angle)-dx*sin(angle))/b
        weight = np.clip((1-u*u-v*v)*edge, 0, 1)
        ix = np.ix_(j % SIDE, i % SIDE)
        self.pix[ix] = np.maximum(self.pix[ix], weight[:, :, None]*ink)

    def line(self, a, b, width, ink):
        dx, dy = b[0]-a[0], b[1]-a[1]
        size = (dx*dx+dy*dy)**.5
        self.dab(a[0]+dx/2, a[1]+dy/2, size*.59, width, ink, atan2(dy, dx), 14)

    def fleck(self, count, size, flat, dark, light):
        r = self.rng.uniform
        for _ in range(count):
            w = r(.31, 1)*size
            ink = (r(.4, 1)*dark, 0, 0) if r(0, 1) < .57 else (0, r(.4, 1)*light, 0)
            self.dab(r(0, 1), r(0, 1), w, flat*w, ink, r(-.4, .4))

    def washes(self, scale=1):
        r = self.rng.uniform
        for _ in range(24):
            ink = (r(.065, .18)*scale, 0, 0) if r(0, 1) < .5 else (0, r(.06, .16)*scale, 0)
            x, y = r(0, 1), r(0, 1)
            for _ in range(4):
                self.dab(x+r(-.06,.06), y+r(-.052,.052), r(.06,.129), r(.021,.068),
                         ink, r(-.35,.35), 1.65)

    def flower(self, x, y, size, petals):
        for i in range(5):
            a = i*tau/5+.8
            self.dab(x+size*cos(a), y+size*sin(a), size, .73*size, petals, a)
        self.dab(x, y, .83*size, .83*size, (0, .35, 1))


def meadow(t):
    t.washes()
    t.fleck(86, .013, .46, .28, .36)
    r = t.rng.uniform
    for _ in range(31):
        x, y, w = r(0, 1), r(0, 1), r(.011, .026)
        tint = (.46, 0, 0) if r(0, 1) < .65 else (0, .37, 0)
        t.dab(x, y, 1.15*w, .39*w, (.19, 0, 0), edge=1.5)
        for i in range(-1, 2):
            t.line((x+i*w*.24, y), (x+w*(.99*i+.27), y-w*(1.32-.55*abs(i))),
                   w*.187, tint if i else (0,.58,0))
    for x, y in ((.1,.19), (.42,.87), (.46,.895), (.73,.52), (.69,.55)):
        t.flower(x, y, r(.006,.009), (0,.94,0))


def beach(t):
    t.washes(.8)
    t.fleck(540, .008, .62, .46, .56)
    r = t.rng.uniform
    for _ in range(21):
        x, y = r(0, 1), r(0, 1)
        t.dab(x, y, .044, .003, (.27,0,0), -.12)
        t.dab(x+.018, y+.005, .051, .0034, (0,.49,0), -.12)
    # A trail of little paws and two fan shells.
    for i in range(5):
        x, y = .17+i*.055+(i%2)*.051, .71-i*.077
        t.dab(x, y+.004, .016, .011, (0,.58,0), .54)
        t.dab(x, y, .016, .011, (.56,0,0), .54)
        for j in range(3):
            a = -.98+.85*(j-1)
            t.dab(x+.021*cos(a), y+.021*sin(a), .006, .005, (.51,0,0), a)
    for x, y in ((.13,.14),(.76,.67)):
        t.dab(x,y, .036,.015,(.42,0,0))
        for i in range(-2,3):
            a = -1.57+i*.46
            t.dab(x+.022*cos(a),y+.022*sin(a),.024,.012,(0,.36,.83),a)
            t.dab(x+.025*cos(a),y+.025*sin(a),.014,.0028,(0,1,0),a)


def stone(t):
    t.washes(.69)
    t.fleck(112, .011, .49, .27, .33)
    r = t.rng.uniform
    for _ in range(16):
        x, y = r(0,1), r(0,1)
        t.dab(x,y,.031,.008,(.26,0,0),-.17)
        t.dab(x+.007,y+.006,.024,.004,(0,.49,0),-.16)
        t.dab(x-.04,y+.007,.006,.004,(.24,0,0))


def tar(t):
    t.washes(.7)
    t.fleck(1960,.006,.69,.36,.31)
    for path in (((.72,.31),(.67,.34),(.68,.37),(.59,.43),(.49,.44),(.46,.51)),
                 ((.59,.43),(.575,.41),(.54,.41),(.53,.37)),
                 ((.1,.77),(.09,.83),(.113,.86),(.1,.895))):
        for a,b in zip(path,path[1:]):
            t.line((a[0],a[1]+.0035),(b[0],b[1]+.0035),.002,(0,.22,0))
            t.line(a,b,.0027,(.64,0,0))


def tiles(t):
    # Rows of curved, overlapping barrel tiles, scalloped at the eaves.
    pitch = Y*5+.013*np.sin(tau*(3*X+Y))
    for row in range(-1,5):
        u = (6*X+row*.4+.019*np.sin(tau*Y*2)) % 1
        arc = np.sin(np.pi*u)
        v = pitch-row+.21*(1-arc)
        wash = np.sin(tau*(np.floor(6*X+row*.4)*3/6+row/5))
        shade = .095*(1+wash)+.41*(1-arc)**3+.42*(v < .16)+.32*(v > .95)
        glint = .32*np.exp(-((u-.34)*7)**2)+.32*((v > .83) & (v < .914))
        active = (v>=0) & (v<1)
        t.pix[active,0] = shade[active]
        t.pix[active,1] = glint[active]
    t.fleck(75,.022,.28,.29,.45)


def masonry(t, plaster=False):
    t.washes(.72)
    t.fleck(146,.009,.56,.27,.39)
    r = t.rng.uniform
    for j in range(8):
        for i in range(4):
            if plaster and (i,j) not in ((0,1),(3,2),(0,2),(1,5),(2,5),(2,6)):
                continue
            x, y = (i+.5+.5*(j%2))/4, (j+.5)/8
            dx = abs((X-x+.5)%1-.5)+.003*np.sin(Y*tau*7)
            dy = abs(Y-y)+.003*np.sin(X*tau*6)
            brick = ((dx/.118)**9 + (dy/.055)**7 < 1)
            if plaster:
                t.pix[brick,0] = r(.22,.41)
                t.pix[brick,2] = r(.14,.28)
            else:
                t.pix[brick,0] += r(.02,.19)
            t.pix[brick & (Y<y-.037),1] += .32
            t.pix[brick & (Y>y+.035),0] += .27
            if not plaster:
                t.pix[(dx<=.125) & (dy<=.0625) & ~brick,0] = .57


def grain(t):
    y = Y+.008*np.sin(tau*X*3)+.027*np.sin(tau*(X+Y*2))
    t.pix[:,:,0] = .21*(.5+.5*np.cos(16*tau*y))**4
    t.pix[:,:,1] = .22*(.5+.5*np.cos(16*tau*y-.95))**5
    for x, v in ((.18,.19),(.69,.65)):
        t.dab(x,v,.089,.041,(.31,0,0))
        t.dab(x,v,.069,.034,(0,.36,0))
        t.dab(x,v,.043,.021,(.75,0,0))
    t.fleck(74,.071,.073,.58,.58)


def frond(t):
    off = abs(Y-.5)
    line = (X*9-3.1*off-.75*off*off) % 1
    t.pix[:,:,0] = .48*(line < .075)+.19*line
    t.pix[:,:,1] = .42*((line>.08) & (line<.16))+.67*(off<.021)


def bark(t):
    t.washes(1.13)
    for _ in range(25):
        x,y = t.rng.random(),t.rng.random()
        t.dab(x,y,.017,.089,(.43,0,0),.09)
        t.dab(x+.021,y,.008,.072,(0,.39,0),.09)
    t.fleck(69,.026,.29,.52,.33)


def blossom(t):
    t.washes(1.6)
    for _ in range(25):
        x,y = t.rng.random(),t.rng.random()
        t.dab(x,y,.082,.041,(.42,0,0),.28)
        t.dab(x-.034,y-.04,.058,.027,(0,.4,0),.51)
    for x,y in ((.2,.28),(.34,.36),(.77,.78),(.65,.85)):
        t.flower(x,y,.03,(0,.88,0))


def canvas(t):
    u,v = X*6%1, Y*3%1
    t.pix[:,:,0] = .18*(u<.07)+.25*(v>.91)
    t.pix[:,:,1] = .57*((v>.75) & (v<.83) & (u>.18))+.18*(u>.93)


def coat(t):
    # Small paired tufts, leaving broad areas of uninterrupted colour.
    for x, y, flip in ((.14,.26,1),(.58,.42,-1),(.39,.8,-1),(.61,.8,1)):
        t.dab(x,y,.043,.012,(.29,0,0),-.83*flip)
        t.dab(x+.048*flip,y-.016,.031,.012,(.25,0,0),-.96*flip)
        t.dab(x-.028*flip,y-.05,.043,.009,(0,.55,0),-.85*flip)


def twill(t):
    u,v = X*6%1, Y*6%1
    t.pix[:,:,1] = .35*(u<.094)+.13*(v<.08)
    t.pix[:,:,0] = .28*(u>.82)+.12*(v>.77)


def siding(t):
    grain(t)
    v = Y*4%1
    t.pix[:,:,0] += .6*(v>.94)
    t.pix[:,:,1] += .38*(v<.047)


def calico(t):
    """Top half printed hibiscus, bottom half a dotted skirt, see wardrobe.py."""
    for x, y, r in ((.22, .192, .081), (.72, .312, .077)):
        t.dab(x-.156, y+.077, .078, .032, (.78, 0, 0), -.49)
        t.dab(x+.161, y-.048, .073, .027, (.8, 0, 0), -.69)
        t.flower(x, y, r, (0, 1, 0))
    for i in range(3):
        x = i/3+.09
        t.dab(x, .637, .048, .069, (0, 1, 0))
        t.dab(x+1/6, .863, .048, .069, (0, 1, 0))


# Order matches the four rows of the atlas. Sizes are repeats in metres.
BLOCKS = {
    'meadow': (meadow, 7, 7), 'beach': (beach, 5, 5), 'stone': (stone, 2.4, 2.4),
    'tar': (tar, 4, 4), 'tiles': (tiles, 1.96, 1.39), 'brick': (masonry, 1.53, 1.47),
    'wood': (grain, 1.38, .69), 'plaster': (lambda t: masonry(t, True), 1.75, 1.57),
    'leaf': (frond, 1, 1), 'bark': (bark, .47, .77), 'petals': (blossom, 1.05, 1.05),
    'canvas': (canvas, .48, .57), 'coat': (coat, .86, .73), 'twill': (twill, .36, .36),
    'boards': (siding, 1.84, 1.07), 'calico': (calico, 1, 1),
}


def unwrap(part, mesh):
    """Local repeat UVs + constant cell centre. No extra materials or draws."""
    if not any(part.prints):
        return
    layer = mesh.uv_layers.new(name='Brush')
    cell = mesh.uv_layers.new(name='Print')
    for face, kind in zip(mesh.polygons, part.prints):
        nx, nz, ny = face.normal
        is_end = abs(nx) > abs(nz)
        if kind == 'tiles' and ny < .14:
            kind = None
        if kind is None:
            for i in face.loop_indices:
                cell.uv[i].vector = (0, 1)
            continue
        tile = list(BLOCKS).index(kind)
        _, width, height = BLOCKS[kind]
        for j, i in enumerate(face.loop_indices):
            x, z, y = mesh.vertices[mesh.loops[i].vertex_index].co
            z = -z
            # Slope direction points down the roof on both sides of the ridge.
            if face.index in part.uv:
                u, v = part.uv[face.index][j]
            elif kind == 'tiles':
                u = z if is_end else x
                v = x*(1 if nx>0 else -1) if is_end else z*(-1 if nz>0 else 1)
            elif abs(ny) > .71:
                u, v = x, z
            else:
                u, v = (z if is_end else x), -y
                if kind == 'boards':
                    u, v = v, u
            layer.uv[i].vector = (u/width, 1-v/height)
            cell.uv[i].vector = ((tile%4+.5)/4, 1-(tile//4+.5)/4)
    mesh.uv_layers.active_index = 0


def bake(path):
    span = SIDE+2*BORDER
    size = 4*span
    rgba = np.zeros((size, size, 4), dtype=np.float32)
    rgba[:,:,3] = 1
    for i, (draw, _, _) in enumerate(BLOCKS.values()):
        t = Block(153+i)
        draw(t)
        x, y = (i%4)*span, (i//4)*span
        rgba[y:y+span,x:x+span,:3] = np.pad(t.pix, ((BORDER,BORDER),(BORDER,BORDER),(0,0)), 'wrap')
    img = bpy.data.images.new("Gouache", width=size, height=size, alpha=False)
    img.colorspace_settings.name = 'Non-Color'
    img.pixels.foreach_set(np.clip(rgba[::-1],0,1).ravel())
    img.file_format = 'PNG'
    img.filepath_raw = str(path)
    img.save()
    img.filepath = '//../assets/' + path.name
    return img


def preview(paint, image):
    """Approximate the ink contrast in Blender's Material Preview.

    The game adds the accent colour and distance filtering in gouache.gdshaderinc.
    Workbench and Vertex Paint still show the editable base colour.
    """
    material = paint.copy()
    material.name = 'Gouache.Print'
    tree = material.node_tree

    def node(kind, x, y, operation=None):
        result = tree.nodes.new('ShaderNode' + kind)
        result.location = x, y
        if operation:
            result.operation = operation
        return result

    local = node('UVMap', -1720, -40)
    local.uv_map = 'Brush'
    fract = node('VectorMath', -1520, -40, 'FRACTION')
    shift = node('VectorMath', -1330, -40, 'SUBTRACT')
    shift.inputs[1].default_value = (.5, .5, 0)
    scale = node('VectorMath', -1140, -40, 'SCALE')
    scale.inputs['Scale'].default_value = SIDE / (4*(SIDE+2*BORDER))
    center = node('UVMap', -1140, -300)
    center.uv_map = 'Print'
    atlas = node('VectorMath', -950, -40, 'ADD')
    tree.links.new(center.outputs[0], atlas.inputs[1])
    tex = node('TexImage', -760, -40)
    tex.image = image
    # Unprinted faces point at (0,1). Outside the atlas, use neutral black.
    tex.extension = 'CLIP'
    tone = node('VectorMath', -440, -50, 'DOT_PRODUCT')
    tone.inputs[1].default_value = (-.72, .62, -.4)
    for src, dst in zip((local,fract,shift,scale,atlas,tex), (fract,shift,scale,atlas,tex,tone)):
        tree.links.new(src.outputs[0], dst.inputs[0])
    bias = node('Math', -245, -50, 'ADD')
    bias.inputs[1].default_value = 1
    tree.links.new(tone.outputs['Value'], bias.inputs[0])
    stroke = node('VectorMath', -50, 260, 'SCALE')
    tree.links.new(bias.outputs[0], stroke.inputs['Scale'])
    color = next(n for n in tree.nodes if n.type == 'VERTEX_COLOR')
    tree.links.new(color.outputs['Color'], stroke.inputs[0])
    bsdf = tree.nodes.get("Principled BSDF")
    bsdf.location.x = 150
    tree.nodes.get("Material Output").location.x = 480
    tree.links.new(stroke.outputs[0], bsdf.inputs['Base Color'])
    return material
