"""Optional New Year decorations, in the same local metres as park.py.

Build with blender -b --factory-startup --python art/blender/winter.py.
The town workshop and its five permanent libraries are left untouched.
"""
from pathlib import Path
from math import cos, sin, tau, pi
import sys

import bpy

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.dont_write_bytecode = True
from kit import Part
from houses import _fish
from park import band, radial, TEAL, MINT, HONEY, CREAM, INK

PINE, FIR, JADE = '125354', '107566', '28a378'
SNOW, ICE, WHITE = 'ecfaff', 'a4d5ef', 'fff8db'
RED, RUBY, GOLD, PINK = 'f03748', 'b7214b', 'ffb423', 'ff8894'
LIGHTS = ['ff3150', 'ffd43c', '2ae3d9', 'ffad27', 'ff669d', '88ef53']


def bulb(m, pos, r, i, stretch=1., tier=0):
    # One alpha byte per bulb. Godot uses these groups for both the
    # pulsing paint and a single soft halo centred on each lamp.
    start = len(m.vertices)
    m.oval(pos, (r, r*stretch, r), LIGHTS[i % len(LIGHTS)], 6, 3)
    m.tag(start, 1 + i + 12*tier)


def gift(m, x, z, w, h, color, tape, turn):
    def box(y, size, tint):
        m.box((x, .54+y, z), size, tint, rot=(0, turn, 0))

    box(h/2, (w, h, w), color)
    box(h-.04, (w+.039, .1, w+.039), color)
    for size in [(w*.18,h+.027,w+.046),(w+.046,h+.027,w*.18)]:
        box(h/2, size, tape)
    for s in (-1, 1):
        m.oval((x+s*.083, .59+h, z), (.118, .051, .059), tape, 6, 3, (0,0,.42*s))


def tree(m):
    # Same footprint and mosaic as the fountain. Snow settles inside the rim.
    band(m, [(0,1.29),(.09,1.35),(.14,1.29),(.37,1.29),(.415,1.36),(.514,1.36),(.55,1.313)],
         24, ['af6849', CREAM, (TEAL, MINT), HONEY, CREAM, SNOW])
    m.oval((0,.515,0), (1.36,.129,1.36), SNOW, 16, 4)
    m.tube((0,.52,0), (0,2.,0), .244, '864138', .138, 8)
    gift(m, -.68, .47, .54, .52, RED, GOLD, -.29)
    gift(m, .05, .86, .44, .336, '26b7be', WHITE, .1)
    gift(m, .66, .35, .43, .56, 'ad5fbb', PINK, .35)
    gift(m, .21, -.78, .58, .48, GOLD, RED, -.34)

    # Offset the scallops between tiers. The snow follows the branch tips
    # and spills further down on alternate boughs.
    for j, (base, radius, height, count) in enumerate((
            (1.13,1.24,1.38,12), (1.86,1.031,1.24,10),
            (2.54,.793,1.118,8), (3.15,.556,1.056,6))):
        def point(i, k, lift):
            return radial(tau*i/(2*count)+.49*j, k*radius, base+lift*height)

        last = None
        for row, (rise, width, tint) in enumerate((
                (.088,.28,PINE), (.01,1.,PINE), (.197,.813,FIR),
                (.354,.676,JADE), (.391,.704,ICE), (.446,.682,SNOW), (1.,.026,SNOW))):
            rim = []
            for i in range(2*count):
                h, r = rise, width
                if row in (1, 2):
                    h += .075*(i%2) - .016*cos(2*i+3*j)
                    r -= .094*(i%2)
                if row in (3, 4, 5):
                    h += .065*(i%2) + .046*cos(1.81*i+2*j)
                    r -= .96*(h-rise)
                rim.append(point(i, r, h))
            if last:
                for i in range(2*count):
                    col = JADE if row == 2 and i%3 == 0 else tint
                    m.face([last[i-1],last[i],rim[i],rim[i-1]], col)
            last = rim
        m.face(last, SNOW)
        for i in range(count):
            angle = tau*i/count + .49*j
            if j or i:  # The front of the bottom tier carries the gold fish.
                bulb(m, radial(angle, radius*.878, base+height*.18), .108-.011*j, i+2*j, tier=j)
            # Tiny gold beads in the valleys between large ornaments.
            a = angle + pi/count
            m.oval(radial(a,radius*.807,base+height*.256),(.047,.048,.047),GOLD,5,2)
    _fish(m, 0, 1.418, 1.068, .47, GOLD)
    # A dimensional, five-pointed star, bright on both faces.
    m.tube((0,4.14,0), (0,4.36,0), .042, GOLD, n=6)
    star = [(sin(pi*i/5)*r,4.402+cos(pi*i/5)*r,0)
            for i in range(10) for r in [.398 if i%2==0 else .19]]
    start = len(m.vertices)
    for i in range(10):
        for s in (-1,1):
            m.face([star[i],star[(i-s)%10],(0,4.402,s*.156)], GOLD if i%2 else 'ffec76')
    m.tag(start, 64)


def snowcat(m):
    # Built in the old terracotta planter. Two balls, coal whiskers,
    # a stripy scarf and a carrot nose.
    band(m, [(0,.446),(.055,.446),(.188,.552),(.208,.581),(.283,.581)],
         12, [TEAL, 'e07d53', 'f58438', CREAM])
    m.oval((0,.278,0), (.596,.122,.596), SNOW, 12, 4)
    m.oval((0,.604,0), (.412,.417,.401), SNOW, 12, 6)
    for y, z in ((.56,.405),(.727,.388)):
        m.oval((0,y,z),(.041,.045,.028),INK,6,3)
    m.oval((0,1.133,0), (.44,.336,.36), SNOW, 14, 6)
    for s in (-1,1):
        m.prism([(s*.137,1.346),(s*.388,1.195),(s*.371,1.602)],-.112,.136,SNOW,.032)
        m.prism([(s*.238,1.338),(s*.342,1.271),(s*.338,1.493)],.11,.139,PINK)
        m.oval((.174*s,1.181,.322),(.041,.051,.035),INK,7,3)
        m.oval((.232*s,1.093,.302),(.056,.026,.027),PINK,7,3)
        for v in (-1,1):
            m.tube((s*.277,1.062+v*.025,.244),(s*.484,1.058+v*.059,.216),.016,INK,.011,5)
        m.oval((.359*s,.705,.175),(.102,.115,.109),SNOW,7,4)
    m.tube((0,1.109,.342),(-.052,1.097,.541),.056,'ff811b',.009,8)
    m.tube((0,.786,0),(0,.935,0),.399,RED,.384,12)
    m.tube((0,.804,0),(0,.834,0),.404,WHITE,.398,12)
    m.box((-.162,.661,.377),(.147,.329,.073),RED,.023,(0,-.17,-.28))
    m.box((-.19,.574,.389),(.15,.049,.079),WHITE,.01,(0,-.17,-.28))
    m.tube((0,1.391,0),(0,1.497,0),.246,TEAL,.237,10)
    m.tube((0,1.497,0),(-.076,1.689,0),.222,RED,.052,10)
    m.oval((-.077,1.703,0),(.085,.084,.085),WHITE,8,4)


def wreath(m):
    for i in range(16):
        a = i*tau/16
        m.oval((.292*cos(a),.292*sin(a),0), (.113,.139,.083),
               (PINE,FIR,JADE,FIR)[i%4],6,3,(0,0,a+.36))
        if i%2 == 0:
            bulb(m, (.293*cos(a),.293*sin(a),.073), .048, i//2)
    for s in (-1,1):
        m.prism([(s*x,y) for x,y in ((0,-.271),(.092,-.302),(.195,-.518),(.102,-.487),(.052,-.551))],
                .067,.125,RUBY)
        m.prism([(s*x,y) for x,y in ((.021,-.245),(.238,-.151),(.211,-.389),(.034,-.335))],
                .114,.218,RED,.016)
    m.oval((0,-.298,.208),(.095,.087,.063),GOLD,8,4)


def garland(m):
    # One lamp halfway along each link. The ends meet cleanly when
    # several swags follow a long roof or meet at the gable.
    for i in range(13):
        t = i/12
        p = ((t-.5)*2.6,-.19*abs(sin(t*tau)),0)
        if i:
            m.tube(last,p,.049,PINE if i%2 else FIR,n=5)
            x,y,z = ((a+b)*.5 for a,b in zip(last,p))
            pendant = i%3 == 2
            if pendant:
                m.tube((x,y-.025,z),(x,y-.171,z),.014,'914845',n=4)
            bulb(m,(x,y-.121 if pendant else y-.038,.044),.074,i-1,1.24 if pendant else 1.)
        last = p


def export():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()
    paint = bpy.data.materials.new(name='Gouache')
    for make in (tree, snowcat, wreath, garland):
        part = Part()
        make(part)
        part.finish('winter_'+make.__name__, bpy.context.scene.collection, paint)
    bpy.ops.export_scene.gltf(filepath=str(HERE.parents[1]/'assets/winter.glb'), export_format='GLB',
                              export_yup=True, export_materials='NONE', export_vertex_color='ACTIVE',
                              export_animations=False, export_texcoords=True, export_apply=True)


if __name__ == '__main__':
    export()
