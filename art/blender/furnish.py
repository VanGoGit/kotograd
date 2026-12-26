"""Blender furniture for the shared 3D rooms. Metres, +Z faces the entrance.

The low byte of Paint alpha selects a pattern from room_prints.svg via
room_finish.gdshader. DYE and LIGHT are the two swatches customised per room.
"""
from math import cos, sin, tau, pi
from mathutils import Vector


CREAM, WHITE, PALE = 'fff3d4', 'fffef1', '9edae7'
WOOD, WALNUT, OAK = 'b76239', '753e32', 'd98649'
HONEY, ROSE, TEAL = 'ffbe42', 'ee5c55', '12847d'
NAVY, INK, LEAF = '273858', '392638', '4ca75d'
CORAL, MINT, PLUM = 'fb775d', '73dbbf', '6b5199'
DYE, LIGHT = '009086', '52bca5'
GRAIN, QUILT, PANEL, SEA = 2, 3, 5, 13
SIDES = (-1, 1)


def box(m, p, size, c, bevel=0, finish=0, rot=(0, 0, 0)):
    first = len(m.colors)
    m.box(p, size, c, bevel, rot)
    if finish:
        m.tag(first, finish)


def disk(m, x, y, z, r, h, c, end=None, n=10, finish=0):
    first = len(m.colors)
    m.tube((x, y, z), (x, y+h, z), r, c, end, n)
    if finish:
        m.tag(first, finish)


def dot(m, x, y, z, r, c, depth=.023, n=10):
    m.tube((x, y, z), (x, y, z+depth), r, c, n=n)


def paw(m, x, y, z, r, c):
    dot(m, x, y-r*.32, z, r*.52, c, .014)
    for i in range(4):
        a = (i-1.5)*.81
        dot(m, x+r*.83*sin(a), y+r*.82*cos(a), z, r*.21, c, .014, 7)


def window(m):
    box(m, (0, 2.035, -.081), (1.872, 1.82, .14), WALNUT, .043, GRAIN)
    box(m, (0, 2.054, 0), (1.675, 1.622, .049), PALE)
    box(m, (0, 1.543, .042), (1.675, .599, .04), '45b5bf', finish=SEA)
    dot(m, .433, 2.42, .034, .212, HONEY, .026, 18)
    for i in range(3):
        m.oval((-.548+i*.172, 2.48, .045), (.185, .127+.05*(i%2), .051), WHITE, 8, 4)
    for size in [(.073, 1.674, .066), (1.712, .072, .066)]:
        box(m, (0, 2.05, .103), size, CREAM)
    box(m, (0, 1.175, 0), (2.146, .131, .465), CREAM, .038)
    box(m, (0, 2.985, .059), (2.196, .091, .11), WALNUT)
    for s in SIDES:
        edge = s*.858
        for pleat in range(3):
            x = edge+(pleat-1)*.059
            z = .128+(.038 if pleat == 1 else 0)
            tint = LIGHT if pleat == 1 else DYE
            m.tube((x+s*(pleat-1)*.043, 1.296, z), (x, 1.785, z), .114, tint, .061, 7)
            m.tube((x, 1.785, z), (x+s*(pleat-1)*.069, 2.937, z), .067, tint, .136, 7)
        disk(m, edge, 1.746, .128, .148, .101, HONEY)
        dot(m, edge, 1.789, .262, .044, CREAM)


def seal(m):
    dot(m, 0, 0, 0, .852, HONEY, .162, 28)
    dot(m, 0, 0, .162, .787, CREAM, .029, 28)
    dot(m, 0, 0, .191, .739, DYE, .022, 28)
    paw(m, 0, 0, .215, .61, HONEY)


def rug(m):
    # Only the outside hem has depth. Embroidery lies flat on the fabric.
    def patch(x, y, z, r, c, n, style=0):
        first = len(m.colors)
        m.face([(x+r*cos(tau*j/n), y, z-r*sin(tau*j/n)) for j in range(n)], c)
        if style:
            m.tag(first, style)
    disk(m, 0, .020, 0, 1, .007, DYE, n=32)
    patch(0, .031, 0, .924, HONEY, 32)
    patch(0, .035, 0, .886, DYE, 32, QUILT)
    patch(0, .039, 0, .624, DYE, 32)
    patch(0, .042, .116, .248, CREAM, 18)
    for i in range(4):
        a = (i-1.5)*.756
        patch(.451*sin(a), .042, .066-.451*cos(a), .108, CREAM, 12)


def plant(m):
    disk(m, 0, .028, 0, .244, .475, 'd77045', .366, 12)
    disk(m, 0, .258, 0, .309, .044, HONEY, .32, 12)
    disk(m, 0, .448, 0, .391, .083, CREAM, n=12)
    disk(m, 0, .531, 0, .34, .019, WALNUT, n=12)
    # A folded, two-sided blade, with its lighter half facing the window.
    for i in range(11):
        a = i*2.4
        d = Vector((cos(a), 0, sin(a)))
        w = Vector((-sin(a), 0, cos(a)))*.163
        stem = Vector((0, .541, 0))
        base = stem+d*.199+Vector((0, .31+i%4*.19, 0))
        m.tube(stem, base, .023, TEAL, .017, 5)
        v = d*.205+Vector((0, .33-i%3*.15, 0))
        crest = base+v+Vector((0, .08, 0))
        tip = base+2*v
        for s in SIDES:
            blade = [base, base+.62*v+s*w*.9, base+v*1.35+s*w*.8, tip, crest]
            color = [LEAF, '76c14f', '14835c', '39a159'][(i%2)*2+(s>0)]
            m.face(blade, color)
            m.face(blade[::-1], color)


def sofa(m):
    box(m, (0, .199, 0), (2.08, .257, .898), WALNUT, .054, GRAIN)
    box(m, (0, .302, 0), (2.117, .067, .929), OAK)
    for s in SIDES:
        box(m, (s*.488, .677, -.314), (.984, .694, .326), DYE, .099, QUILT, (-.109, 0, 0))
        box(m, (s*.988, .48, 0), (.308, .541, .982), DYE, .09)
        box(m, (s*.414, .427, .129), (.813, .196, .741), LIGHT, .082)
        box(m, (s*.609, .754, .005), (.421, .44, .228), HONEY if s == 1 else CREAM,
            .095, QUILT, (-.227, 0, s*.247))
        dot(m, s*.61, .774, .109, .044, CREAM if s == 1 else HONEY, .025, 8)
        for t in SIDES:
            disk(m, s*.889, .022, t*.349, .061, .104, WOOD, .085, 6)


def chair(m):
    for s in SIDES:
        for t in SIDES:
            m.tube((s*.337, .02, t*.301), (s*.302, .455, t*.27), .047, WALNUT, .064, 6)
        disk(m, s*.302, .44, -.31, .05, .536, WOOD, n=6)
    box(m, (0, .406, 0), (.85, .106, .757), WOOD, .034, GRAIN)
    box(m, (0, .493, 0), (.792, .097, .708), LIGHT, .041, QUILT)
    box(m, (0, .908, -.31), (.866, .324, .137), DYE, .062)
    paw(m, 0, .901, -.241, .103, CREAM)


def shelves(m):
    box(m, (0, 1.014, -.217), (1.93, 2.016, .094), WALNUT)
    for s in SIDES:
        box(m, (s*.89, 1.021, 0), (.132, 2.022, .59), WOOD, .021, GRAIN)
    for shelf in range(4):
        y = .166+.613*shelf
        box(m, (0, y, 0), (1.952, .108, .607), WOOD, .022, GRAIN)
        box(m, (0, y, .302), (1.849, .024, .012), HONEY)
        if shelf == 3:
            break
        for j in range(10):
            h = .344+.037*((j*3+shelf)%5)
            x = -.727+j*.162
            tone = [ROSE, TEAL, NAVY, HONEY, CREAM][(j+2*shelf)%5]
            box(m, (x, y+.056+h/2, .058), (.143, h, .308), tone)
            stripe = NAVY if tone == CREAM else CREAM
            # The spines are flush with the front, so the gold rules need only a face.
            for height, depth in ((y+.11, .018), (y+h-.056, .038)):
                m.face([(x-.056, height, .214), (x+.056, height, .214),
                        (x+.056, height+depth, .214), (x-.056, height+depth, .214)], stripe)


def globe(m):
    disk(m, 0, .02, 0, .369, .086, WALNUT, .306)
    disk(m, 0, .1, 0, .109, .593, WOOD, .061)
    disk(m, 0, .139, 0, .166, .045, HONEY, .117)
    center = Vector((0, 1.118, 0))
    axis = Vector((.332, .943, 0))
    m.tube(center-axis*.581, center+axis*.581, .039, HONEY, n=6)
    m.oval(center, (.426,)*3, '409ecd', 16, 10)
    for i in range(6):
        a = 2.4*i
        spot = Vector((cos(a), .492*(i%3-1), sin(a))).normalized()
        m.oval(center+spot*.316, (.191, .197, .151), LEAF, 7, 4)
    for i in range(16):
        def arc(j):
            a = j*pi/16
            return center+Vector((axis.x*cos(a)-axis.y*sin(a), axis.x*sin(a)+axis.y*cos(a), 0))*.521
        m.tube(arc(i), arc(i+1), .022, HONEY, n=5)


def mug(m):
    disk(m, 0, 0, 0, .179, .024, CREAM, n=12)
    disk(m, 0, .024, 0, .068, .132, DYE, .118)
    disk(m, 0, .156, 0, .119, .014, LIGHT)
    disk(m, 0, .17, 0, .1, .003, WALNUT)
    for i in range(5):
        def handle(j):
            a = pi*j/5
            return (.087+.067*sin(a), .103+.047*cos(a), 0)
        m.tube(handle(i), handle(i+1), .013, DYE, n=5)


def desk(m):
    box(m, (0, .421, 0), (2.718, .807, .904), WALNUT, .052, GRAIN)
    box(m, (0, .404, .463), (2.51, .562, .058), WOOD, .022, GRAIN)
    for s in SIDES:
        box(m, (s*1.133, .409, .493), (.039, .51, .033), HONEY)
    dot(m, 0, .408, .495, .248, HONEY, .021, 18)
    dot(m, 0, .408, .516, .212, TEAL, .019, 18)
    paw(m, 0, .408, .535, .133, CREAM)
    box(m, (0, .813, 0), (2.92, .107, 1.036), HONEY, .038)
    box(m, (0, .886, 0), (2.99, .071, 1.088), WALNUT, .026, GRAIN)
    box(m, (0, .933, 0), (1.17, .015, .595), TEAL)
    box(m, (0, .949, 0), (.504, .014, .369), CREAM, rot=(0, .249, 0))
    for i, c in enumerate([ROSE, NAVY, TEAL]):
        box(m, (-.997, .979+i*.098, 0), (.431, .092, .325), c, rot=(0, i*.188, 0))
        box(m, (-.997, .979+i*.098, 0), (.435, .044, .328), CREAM, rot=(0, i*.188, 0))


def mayor_seat(m):
    box(m, (0, .73, -.325), (.94, 1.444, .207), WALNUT, .075, GRAIN)
    box(m, (0, .996, -.205), (.829, .868, .134), TEAL, .061, QUILT)
    box(m, (0, .547, 0), (.859, .187, .713), TEAL, .079)
    for s in SIDES:
        disk(m, .331*s, .025, .276, .047, .435, WOOD)
        dot(m, .326*s, 1.341, -.143, .036, HONEY)


def counter(m):
    box(m, (0, .4, 0), (2.82, .78, .74), DYE, .028, PANEL)
    box(m, (0, .7, 0), (2.9, .08, .8), HONEY)
    box(m, (0, .84, 0), (3, .12, .92), WALNUT, .035, GRAIN)
    box(m, (0, .113, 0), (2.883, .093, .785), LIGHT)


def register(m):
    box(m, (0, .068, 0), (.601, .137, .456), NAVY, .034)
    box(m, (0, .316, 0), (.466, .337, .122), INK, .032, rot=(-.15, 0, 0))
    box(m, (0, .32, .061), (.407, .289, .037), PALE, rot=(-.15, 0, 0))
    for i, c in enumerate([TEAL, MINT, ROSE]):
        box(m, ((i-1)*.109, .144, .146), (.087, .035, .105), c)


def bag(m):
    box(m, (0, .209, 0), (.419, .418, .266), DYE, .028)
    box(m, (0, .414, 0), (.364, .013, .207), WALNUT)
    for s in SIDES:
        m.tube((s*.099, .417, 0), (s*.064, .588, 0), .02, HONEY, n=6)
    m.tube((-.064, .588, 0), (.064, .588, 0), .02, HONEY, n=6)
    paw(m, 0, .224, .134, .116, CREAM)


def rack(m):
    for s in SIDES:
        x = s*1.214
        disk(m, x, .023, 0, .221, .067, NAVY)
        disk(m, x, .089, 0, .034, 1.764, HONEY)
    m.tube((-1.3, 1.803, 0), (1.3, 1.803, 0), .053, HONEY)


def garment(m):
    disk(m, 0, 1.566, -.001, .022, .254, WOOD, n=6)
    first = len(m.colors)
    m.prism([(-.209, .878), (.209, .878), (.197, 1.49), (.112, 1.586),
             (-.112, 1.586), (-.197, 1.49)], -.083, .099, DYE, .027)
    m.tag(first, QUILT)
    for s in SIDES:
        box(m, (.244*s, 1.412, .009), (.165, .288, .161), DYE, .027, rot=(0, 0, s*.442))
        box(m, (.072*s, 1.523, .109), (.117, .14, .031), CREAM, rot=(0, 0, s*.566))
    box(m, (0, 1.01, .117), (.407, .044, .027), CREAM)


def display(m):
    disk(m, 0, .026, 0, .593, .428, DYE, n=18, finish=PANEL)
    disk(m, 0, .454, 0, .63, .052, HONEY, n=18)


def awning(m):
    box(m, (0, 0, 0), (.312, .099, .714), DYE, rot=(.356, 0, 0))
    m.prism([(-.156, -.086), (.156, -.086), (.156, -.181), (.089, -.244),
             (0, -.263), (-.089, -.244), (-.156, -.181)], .284, .365, DYE, .015)


def cafe_bar(m):
    box(m, (0, .438, 0), (4.641, .83, .981), TEAL, .037)
    for i in range(17):
        box(m, ((i-8)*.261, .414, .512), (.076, .738, .06), '46ad95')
    box(m, (0, .78, 0), (4.706, .074, 1.045), HONEY, .019)
    box(m, (0, .881, 0), (4.83, .118, 1.086), WALNUT, .034, GRAIN)


def cake(m):
    disk(m, 0, 0, 0, .438, .037, CREAM, n=16)
    for i in range(4):
        disk(m, 0, .037+i*.071, 0, .351, .071, 'c46252' if i%2 == 0 else CREAM, n=16)
    for i in range(6):
        x, z = cos(i*pi/3)*.21, sin(i*pi/3)*.21
        m.oval((x, .36, z), (.065, .082, .065), ROSE, 7, 4)
        disk(m, x, .43, z, .046, .044, LEAF, .016, 5)


def espresso(m):
    box(m, (0, .349, 0), (.907, .676, .352), ROSE, .069)
    box(m, (0, .594, .198), (.941, .173, .521), ROSE, .059)
    box(m, (0, .329, .18), (.797, .298, .066), NAVY)
    for s in SIDES:
        disk(m, s*.202, .391, .299, .051, .137, NAVY)
        dot(m, s*.202, .589, .45, .043, HONEY)
    dot(m, 0, .589, .458, .061, CREAM)
    disk(m, 0, .689, .011, .176, .196, WALNUT, .217)
    disk(m, 0, .88, .011, .223, .046, NAVY)


def cafe_table(m):
    disk(m, 0, .015, 0, .292, .094, WALNUT)
    disk(m, 0, .101, 0, .069, .519, WALNUT)
    disk(m, 0, .523, 0, .089, .087, HONEY, .267)
    disk(m, 0, .608, 0, .658, .096, WOOD, n=20, finish=GRAIN)
    disk(m, 0, .623, 0, .662, .023, HONEY, n=20)


def stool(m):
    disk(m, 0, .027, 0, .183, .335, WALNUT, .126)
    disk(m, 0, .329, 0, .257, .044, HONEY)
    disk(m, 0, .362, 0, .301, .107, ROSE, n=14, finish=QUILT)
    disk(m, 0, .469, 0, .301, .039, ROSE, .258, 14, QUILT)


def clock(m):
    dot(m, 0, 0, 0, .582, WOOD, .184, 20)
    dot(m, 0, 0, .184, .491, CREAM, .055, 20)
    for s in SIDES:
        disk(m, s*.388, .284, .091, .197, .413, WOOD, 0, 4)
        m.tube((0, 0, .263), (.191*s, .25+.079*s, .263), .027, NAVY, n=6)
    for i in range(12):
        a = i*pi/6
        dot(m, .428*sin(a), .428*cos(a), .239, .033 if i%3 == 0 else .015, WOOD, .013, 6)
    dot(m, 0, 0, .264, .061, ROSE)


def bed(m):
    box(m, (0, .234, 0), (2.134, .423, 2.867), WALNUT, .065, GRAIN)
    box(m, (0, .683, -1.41), (2.161, 1.321, .169), WOOD, .075, GRAIN)
    box(m, (0, 1.073, -1.326), (1.895, .354, .079), OAK, .033)
    paw(m, 0, 1.073, -1.286, .132, CREAM)
    box(m, (0, .571, .036), (2.032, .303, 2.637), CREAM, .116)
    box(m, (0, .698, .451), (2.087, .208, 1.874), ROSE, .099, QUILT)
    box(m, (0, .786, -.418), (2.064, .1, .203), CORAL, .044, QUILT)
    for s in SIDES:
        box(m, (s*.468, .793, -.869), (.87, .225, .542), WHITE, .109, QUILT, (0, s*.055, 0))
        box(m, (0, .81, 1.058+s*.075), (2.058, .041, .069), HONEY, .018)


def nightstand(m):
    box(m, (0, .356, 0), (.714, .686, .689), WOOD, .041, GRAIN)
    for y in (.196, .504):
        box(m, (0, y, .356), (.624, .272, .041), OAK, .017, GRAIN)
        dot(m, 0, y, .376, .049, HONEY, .06)
    disk(m, 0, .698, 0, .139, .051, WALNUT, .103)
    disk(m, 0, .731, 0, .046, .379, WALNUT)
    disk(m, 0, 1.092, 0, .299, .268, HONEY, .159, 12, QUILT)
    disk(m, 0, 1.078, 0, .3, .017, CREAM, n=12)


def coffee_table(m):
    box(m, (0, .264, 0), (1.321, .478, .786), WALNUT, .046, GRAIN)
    box(m, (0, .52, 0), (1.434, .086, .862), WOOD, .036, GRAIN)
    for s in SIDES:
        box(m, (s*.305, .282, .394), (.55, .28, .031), OAK, .012)
        dot(m, s*.305, .282, .41, .042, HONEY, .047)


def cooler(m):
    box(m, (0, .55, 0), (.61, 1.04, .61), CREAM, .062)
    box(m, (0, .7, .31), (.44, .46, .05), NAVY, .019)
    box(m, (0, .451, .369), (.486, .046, .181), TEAL)
    for s in SIDES:
        disk(m, s*.11, .79, .366, .045, .12, ROSE if s == 1 else PALE, n=7)
    disk(m, 0, 1.07, 0, .16, .13, TEAL, .28)
    disk(m, 0, 1.2, 0, .28, .44, PALE)
    disk(m, 0, 1.64, 0, .28, .05, MINT, .22)
    for y in (1.24, 1.54):
        disk(m, 0, y, 0, .289, .036, MINT)


def speaker(m):
    box(m, (0, .76, 0), (.78, 1.48, .66), NAVY, .055)
    for y in (.47, 1.13):
        r = .3 if y < 1 else .214
        dot(m, 0, y, .33, r, HONEY, .031, 16)
        dot(m, 0, y, .361, r*.8, INK, .032, 16)
        dot(m, 0, y, .393, r*.4, PLUM, .034, 12)
    box(m, (0, 1.438, .33), (.153, .031, .025), HONEY)


def suitcase(m):
    box(m, (0, .393, 0), (.73, .718, .5), DYE, .076)
    for s in SIDES:
        box(m, (s*.2, .393, 0), (.054, .733, .532), WALNUT, .021)
        box(m, (s*.2, .52, .267), (.094, .087, .035), HONEY)
        disk(m, s*.15, .75, 0, .026, .32, INK, n=6)
        dot(m, s*.201, .066, -.13, .058, INK, .203, 8)
    box(m, (0, 1.07, 0), (.37, .054, .08), NAVY, .024)
    dot(m, -.034, .33, .251, .101, WHITE)
    dot(m, -.034, .33, .274, .078, TEAL)


def computer(m):
    box(m, (0, .27, 0), (.18, .54, .15), NAVY)
    box(m, (0, .62, 0), (1.34, .85, .13), INK, .051)
    box(m, (0, .62, .07), (1.21, .72, .036), PALE)
    for i in range(4):
        box(m, (-.29+.11*(i%3), .82-i*.137, .11), (.45+.22*(i%3), .046, .026), CREAM)
    box(m, (0, .026, .47), (.81, .044, .25), NAVY, .016)
    for i in range(3):
        box(m, (0, .053, .397+i*.067), (.72-i*.077, .012, .038), PALE)
    box(m, (.529, .037, .468), (.109, .077, .185), CREAM, .031)


def cursor(m):
    box(m, (0, 0, 0), (.052, .036, .026), NAVY)


def hammer(m):
    disk(m, 0, 0, 0, .052, .59, WOOD, n=7)
    disk(m, 0, 0, 0, .063, .162, WALNUT, n=7)
    box(m, (0, .61, 0), (.382, .195, .18), DYE, .033)


def crate(m):
    box(m, (0, 0, 0), (.81, .778, .78), WOOD, .036, GRAIN)
    box(m, (0, 0, 0), (.098, .79, .8), HONEY)
    box(m, (-.2, .13, .393), (.219, .16, .018), CREAM)


def apple(m):
    m.oval((0, 0, 0), (.148, .138, .148), DYE, 9, 5)
    m.tube((0, .1, 0), (.05, .22, 0), .021, WALNUT, n=5)
    m.oval((-.02, .189, 0), (.071, .036, .034), LEAF, 6, 3, (0, 0, -.49))


def perfume(m):
    disk(m, 0, 0, 0, .099, .211, DYE, n=8)
    disk(m, 0, .211, 0, .099, .023, LIGHT, .045, 8)
    disk(m, 0, .234, 0, .056, .086, HONEY, n=8)
    dot(m, 0, .124, .091, .051, CREAM, .012, 8)


def medicine(m):
    disk(m, 0, 0, 0, .114, .34, PALE, .072)
    disk(m, 0, .32, 0, .088, .08, TEAL)
    disk(m, 0, .089, 0, .109, .141, CREAM, .091)
    for w, h in ((.07, .021), (.021, .07)):
        box(m, (0, .156, .102), (w, h, .017 if w > h else .019), TEAL)


def handbook(m):
    box(m, (0, .09, 0), (.58, .18, .48), TEAL, .023)
    box(m, (0, .1, .02), (.595, .103, .47), CREAM)
    for w, d in ((.174, .058), (.058, .174)):
        box(m, (0, .181, 0), (w, .005 if w > d else .007, d), CREAM)


def mat(m):
    box(m, (0, .03, 0), (1.04, .026, 2.27), DYE, finish=QUILT)
    m.tube((-.52, .126, -1.16), (.52, .126, -1.16), .106, DYE, n=12)
    for s in SIDES:
        box(m, (s*.396, .045, 0), (.029, .005, 2.24), CREAM)


def washer(m):
    box(m, (0, .7, 0), (1.29, 1.33, 1.06), CREAM, .078)
    dot(m, 0, .613, .53, .489, NAVY, .059, 18)
    dot(m, 0, .613, .589, .39, '438dab', .037, 18)
    dot(m, 0, .613, .626, .349, PALE, .018, 18)
    for i, x in enumerate((-.206, -.117, .129)):
        dot(m, x, .616+(.191 if i == 1 else -.087), .645, .048+i*.017, WHITE, .017)
    dot(m, .26, 1.211, .53, .075, ROSE)
    dot(m, .474, 1.211, .53, .055, TEAL)
    box(m, (-.24, 1.21, .527), (.42, .118, .048), MINT, .019)


def mixer(m):
    box(m, (0, .009, 0), (1.398, .027, .79), NAVY)
    for i in range(8):
        x = i*.154-.528
        box(m, (x, .024, .03), (.033, .02, .514), PALE)
        disk(m, x, .021, -.304, .041, .043, CORAL if i%2 else MINT, n=6)


def fader(m):
    box(m, (0, 0, 0), (.104, .07, .09), DYE, .013)


def microphone(m):
    disk(m, 0, 0, 0, .171, .054, INK)
    disk(m, 0, .04, 0, .034, .43, HONEY)
    m.oval((0, .59, 0), (.15, .23, .15), NAVY, 10, 6)
    for i in range(4):
        box(m, (0, .52+i*.054, .142), (.135, .016, .026), PALE)
    disk(m, 0, .418, 0, .125, .035, HONEY)


def tripod(m, height):
    for i in range(3):
        x, z = .49*sin(i*tau/3), .49*cos(i*tau/3)
        m.tube((x, .038, z), (0, height, 0), .037, NAVY, .058, 6)
        disk(m, x, .019, z, .065, .077, HONEY, n=6)


def camera(m):
    tripod(m, 1.41)
    box(m, (0, 1.41, 0), (.81, .54, .49), NAVY, .057)
    box(m, (0, 1.7, 0), (.34, .16, .269), NAVY, .039)
    dot(m, 0, 1.41, .244, .222, INK, .128, 16)
    dot(m, 0, 1.41, .372, .156, PALE, .026, 16)
    dot(m, -.046, 1.455, .399, .048, WHITE)
    dot(m, .277, 1.547, .245, .039, CORAL)


def fish(m):
    m.oval((0, 0, 0), (.46, .266, .179), DYE, 12, 6)
    m.prism([(-.29, 0), (-.75, .249), (-.662, 0), (-.75, -.249)], -.049, .049, LIGHT, .024)
    m.prism([(-.25, .199), (.116, .226), (-.189, .368)], -.042, .042, LIGHT, .016)
    m.oval((-.134, -.058, .156), (.162, .061, .043), LIGHT, 7, 4, (0, 0, .262))
    dot(m, .23, .049, .139, .069, INK, .036)
    dot(m, .248, .066, .175, .02, WHITE, .011, 7)


def curtain(m):
    disk(m, 0, 1.19, 0, .104, 1.83, DYE, n=9, finish=QUILT)
    disk(m, 0, 1.19, 0, .108, .047, HONEY, n=9)


def popcorn(m):
    disk(m, 0, 0, 0, .231, .51, ROSE, .32, 12)
    for i in range(12):
        x, z = sin(i*pi/6), cos(i*pi/6)
        m.tube((x*.228, 0, z*.228), (x*.317, .51, z*.317), .033, CREAM, n=5)
        m.oval((x*.212, .51, z*.212), (.103,)*3, CREAM, 5, 3)
    m.oval((0, .533, 0), (.207, .171, .207), HONEY, 8, 4)


def cinema_seat(m):
    disk(m, 0, .02, 0, .32, .35, NAVY, .23)
    box(m, (0, .437, -.073), (.87, .207, .788), CORAL, .09)
    box(m, (0, .74, .315), (.908, .758, .202), ROSE, .095, QUILT, (.11, 0, 0))
    dot(m, 0, .868, .427, .087, HONEY)
    for s in SIDES:
        box(m, (s*.469, .493, -.007), (.151, .339, .79), ROSE, .055)
        box(m, (s*.469, .676, -.007), (.175, .072, .81), WALNUT, .032, GRAIN)
        disk(m, s*.469, .709, -.24, .061, .014, NAVY, n=8)


def record(m):
    disk(m, 0, 0, 0, .398, .045, INK, n=22)
    disk(m, 0, .046, 0, .144, .012, DYE, n=12)
    disk(m, .078, .059, 0, .042, .01, CREAM, n=7)
    box(m, (-.254, .048, 0), (.156, .009, .059), PLUM)


def turntable(m):
    box(m, (0, .009, 0), (.906, .033, .796), NAVY, .015)
    m.tube((.39, .065, -.37), (.23, .07, .04), .024, HONEY, n=6)
    box(m, (.23, .061, .04), (.069, .061, .051), HONEY)


def disco(m):
    disk(m, 0, .32, 0, .029, .94, HONEY, n=6)
    # Faceted mirrored panels read when the camera is high above the room.
    def tile(i, j):
        angle = i*tau/14
        lat = (j/8-.5)*pi
        return (.49*cos(lat)*cos(angle), .49*sin(lat), -.49*cos(lat)*sin(angle))
    for j in range(8):
        for i in range(14):
            pts = [tile(i, j), tile(i+1, j), tile(i+1, j+1), tile(i, j+1)]
            if j == 0:
                pts.pop(0)
            elif j == 7:
                pts.pop()
            m.face(pts, [PALE, MINT, WHITE, 'bca7df', '6cb5d3'][(i*3+j*2+i*j)%5])


def game(m):
    box(m, (0, .44, 0), (1.24, .82, 1.04), DYE, .051)
    box(m, (0, .91, .1), (1.29, .16, 1.07), HONEY, .05)
    box(m, (0, 1.54, -.23), (1.27, 1.16, .63), DYE, .06)
    box(m, (0, 1.54, .1), (1.06, .92, .06), INK, .025)
    box(m, (0, 2.119, -.148), (1.307, .154, .8), LIGHT, .047)
    box(m, (0, .5, .52), (.376, .231, .054), INK, .019)
    box(m, (0, .51, .55), (.211, .046, .033), HONEY)
    for s in SIDES:
        disk(m, .267+s*.119, .99, .39, .084, .067, TEAL if s < 0 else ROSE)
        for i in range(3):
            dot(m, s*(.447-.098*i), 2.123, .253, .045, HONEY, .022, 7)


def stick(m):
    disk(m, 0, 0, 0, .039, .23, NAVY, n=7)
    m.oval((0, .21, 0), (.117,)*3, ROSE, 9, 5)


def lane(m):
    box(m, (0, .031, 0), (1.89, .022, 3.18), HONEY, finish=GRAIN)
    for s in SIDES:
        box(m, (s*.891, .037, 0), (.087, .026, 3.18), WALNUT)
    for i in range(5):
        disk(m, .21*(i-2), .044, .798+.145*abs(i-2), .047, .004, WALNUT, n=5)


def pin(m):
    disk(m, 0, .045, 0, .113, .175, CREAM, .139)
    disk(m, 0, .22, 0, .139, .225, CREAM, .067)
    disk(m, 0, .445, 0, .072, .059, ROSE)
    m.oval((0, .561, 0), (.099, .132, .099), CREAM, 9, 5)


def sculpture(m):
    box(m, (0, .51, 0), (.87, .97, .87), CREAM, .038)
    box(m, (0, 1.03, 0), (1.12, .104, 1.12), WALNUT, .031, GRAIN)
    box(m, (0, .739, .436), (.49, .177, .034), HONEY)
    m.oval((0, 1.59, 0), (.521,)*3, DYE, 10, 6)
    for i in range(6):
        box(m, (0, 1.59, 0), (1.122, .089, .099), HONEY, rot=(.51*i, .53*i, .782*i))


def telescope(m):
    tripod(m, 1.48)
    center = Vector((0, 1.48, 0))
    axis = Vector((-.79, .52, -.33)).normalized()
    m.tube(center-.66*axis, center+.94*axis, .13, CREAM, .24, 12)
    m.tube(center+.84*axis, center+1.05*axis, .29, NAVY, n=12)
    m.tube(center+1.05*axis, center+1.07*axis, .238, PALE, n=12)
    m.tube(center-.8*axis, center-.58*axis, .15, HONEY)
    m.tube(center-.91*axis, center-.8*axis, .104, INK)
    for d in (-.26, .48):
        r = .19 if d < 0 else .229
        m.tube(center+d*axis, center+(d+.071)*axis, r, NAVY, n=12)


def aquarium(m):
    box(m, (0, .32, 0), (4.62, .59, 1.27), NAVY, .073)
    box(m, (0, .504, 0), (4.635, .053, 1.278), HONEY)
    box(m, (0, 1.54, -.55), (4.62, 2, .134), TEAL)
    box(m, (0, 2.56, 0), (4.62, .134, 1.27), NAVY, .061)
    for s in SIDES:
        box(m, (s*2.24, 1.58, 0), (.138, 2, 1.27), NAVY, .034)
        for i in range(4):
            p = Vector((s*(1.07+i*.28), .6, .37-i*.126))
            q = p+Vector((.09, .35+i*.192, 0))
            m.tube(p, q, .128, MINT, .028, 6)
            m.tube(p.lerp(q, .32), q+Vector((-.211, -.089, 0)), .056, TEAL, .01, 5)
            m.oval((p.x, .638, p.z), (.218, .119, .137), CORAL if i%2 else CREAM, 6, 3)


def bubble(m):
    m.oval((0, 0, 0), (.05,)*3, PALE, 8, 4)


def picture_frame(m):
    box(m, (0, 0, 0), (.82, .93, .117), WALNUT, .027, GRAIN)
    box(m, (0, 0, .065), (.748, .858, .039), HONEY, .014)


def menu(m):
    box(m, (0, 0, 0), (2.618, 1.318, .156), WOOD, .044, GRAIN)
    box(m, (0, 0, .095), (2.472, 1.177, .051), '205452')


def panel(m):
    box(m, (0, 0, 0), (3.12, 1.58, .17), DYE, .038)
    box(m, (0, 0, .1), (2.94, 1.4, .06), LIGHT)


def metro(m):
    for s in SIDES:
        last = None
        for i in range(-3, 4):
            p = (i*.4, min(max(i, -1), 1)*s*.36, 0)
            if last:
                m.tube(last, p, .045, MINT if s == 1 else CORAL, n=6)
            if s == 1 or i:
                dot(m, p[0], p[1], .04, .079, CREAM, n=9)
            last = p


def report(m):
    for i in range(9):
        h = .23+.07*i+.094*((i*5)%4)
        box(m, (.296*(i-4), h/2, 0), (.179, h, .05), HONEY if i%2 else MINT)


def mirror(m):
    dot(m, 0, 0, 0, .67, HONEY, .04, 24)
    dot(m, 0, 0, .04, .61, PALE, .034, 24)
    for s in SIDES:
        for i in range(4):
            dot(m, s*1.14, -.5+i*.33, 0, .105, CREAM, .057)
    for i in (0, 1):
        box(m, (-.212+i*.16, .167, .078), (.061+i*.044, .476, .012), WHITE,
            rot=(0, 0, -.38))


def cross(m):
    box(m, (0, 0, 0), (1.09, .35, .09), CREAM, .031)
    box(m, (0, 0, 0), (.35, 1.09, .1), CREAM, .031)


def equalizer(m):
    for i in range(17):
        h = .21+.094*((i*7)%10)
        box(m, ((i-8)*.156, 0, 0), (.084, h, .044), MINT if i < 9 else CORAL)


def stars(m):
    last = None
    for i in range(8):
        p = (i*.32-1.11, .39*sin(i*1.84), 0)
        if last:
            m.tube(last, p, .019, PALE, n=5)
        dot(m, p[0], p[1], 0, .047+.018*(i%3), HONEY, n=8)
        last = p


def build(kit):
    for draw in (window, seal, rug, plant, sofa, chair, shelves, globe, mug, desk,
                 mayor_seat, counter, register, bag, rack, garment, display, awning,
                 cafe_bar, cake, espresso, cafe_table, stool, clock, bed, nightstand,
                 coffee_table, cooler, speaker, suitcase, computer, cursor, hammer,
                 crate, apple, perfume, medicine, handbook, mat, washer, mixer, fader,
                 microphone, camera, fish, curtain, popcorn, cinema_seat, record,
                 turntable, disco, game, stick, lane, pin, sculpture, telescope,
                 aquarium, bubble, picture_frame, menu, panel, metro, report, mirror,
                 cross, equalizer, stars):
        draw(kit('room_' + draw.__name__))
