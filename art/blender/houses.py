"""Kotograd's painted waterfront. Each façade has a companion mesh for lit glass."""
from math import cos, sin, pi


MILK, CREAM, INK = '#fff7de', '#ffedc5', '#18374a'
SUN, MELON, CORAL, BRICK = '#ffb638', '#ffce71', '#dc533e', '#a0393d'
MINT, SEA, DEEP = '#8cd6c1', '#178783', '#125861'
LEAF, LIME, SOIL, GLASS = '#4f945a', '#a3c953', '#a55940', '#7ac3cd'


def _arch(x, bottom, w, h):
    r = w / 2
    return [(x - r, bottom), (x + r, bottom)] + [
        (x + r * cos(i*pi/6), bottom + h - r + r*sin(i*pi/6)) for i in range(7)]


def _on_wall(x, y, z, angle):
    return (x*cos(angle) + z*sin(angle), y, z*cos(angle) - x*sin(angle))


def _window(m, glass, x, y, z, w, h, angle=0, frame=CREAM):
    """Local X goes along the wall and Z points away from it. Y is the sill."""
    rot = (0, angle, 0)
    m.prism(_arch(x, y, w, h), z-.025, z+.05, frame, rot=rot)
    for part, color, inset, depth in ((m, INK, .054, .055), (glass, GLASS, .105, .062)):
        shape = _arch(x, y+inset, w-2*inset, h-2*inset)
        part.face([_on_wall(a, b, z+depth, angle) for a, b in shape], color)
    m.box(_on_wall(x, y+.01, z+.065, angle), (w+.10, .086, .17), frame, rot=rot)
    m.box(_on_wall(x, y+h-.5*w, z+.073, angle), (w-.13, .045, .031), INK, rot=rot)
    m.box(_on_wall(x, y+.48*h, z+.074, angle), (.043, h-.18, .032), INK, rot=rot)


def _fish(m, x, y, z, scale, color):
    """The little gilded fish on town signs and on the mayor's weather vane."""
    body = [(-.56, 0), (-.36, -.16), (-.15, -.22), (.06, -.19), (.32, 0),
            (.06, .19), (-.15, .22), (-.36, .16)]
    tail = [(.20, 0), (.53, -.235), (.48, 0), (.53, .235)]
    for points in (body, tail):
        m.prism([(x+u*scale, y+v*scale) for u, v in points], z-.068, z+.068, color)
    m.tube((x-.33*scale, y+.025*scale, z-.08), (x-.33*scale, y+.025*scale, z+.08),
           .045*scale, INK, n=7)


def _door(m, glass, x, floor, z, color):
    m.prism(_arch(x, floor, .87, 1.53), z-.015, z+.064, MILK)
    m.prism(_arch(x, floor, .72, 1.455), z+.06, z+.094, INK)
    m.prism(_arch(x, floor, .63, 1.405), z+.09, z+.112, color, texture='boards')
    m.tube((x, floor+1.02, z+.107), (x, floor+1.02, z+.14), .196, CREAM, n=10)
    glass.face([(x+.14*cos(i*pi/5), floor+1.02+.14*sin(i*pi/5), z+.145) for i in range(10)], GLASS)
    m.tube((x+.2, floor+.60, z+.1), (x+.2, floor+.60, z+.18), .052, SUN, n=7)
    m.box((x, floor/2, z+.17), (.99, floor, .37), CREAM, .035)


def _hip(m, z, y, w, d, top, upper_w, upper_d, color):
    # Four roof slopes with a ridge wide enough for a small lookout.
    def rim(x, h, r):
        return [(-x, h, z+r), (x, h, z+r), (x, h, z-r), (-x, h, z-r)]
    a = rim(w, y, d)
    b = rim(upper_w, top, upper_d)
    for i in range(4):
        m.face([a[i-1], a[i], b[i], b[i-1]], color, texture='tiles')
    m.face(b, color)


def _clock(m):
    cy, z = 3.47, 2.45
    for s in (-1, 1):
        m.prism([(s*.19, cy+.58), (s*.79, cy+.22), (s*.76, cy+.88)],
                z-.12, z+.035, DEEP, .034)
        m.prism([(s*.38, cy+.56), (s*.695, cy+.39), (s*.68, cy+.714)],
                z+.03, z+.045, CORAL)
    for r, depth, color in ((.805, .05, DEEP), (.717, .095, SUN), (.655, .11, MILK)):
        m.tube((0, cy, z-.06), (0, cy, z+depth), r, color, n=20)
    for i in range(12):
        angle = pi*i/6
        x, y = -.532*sin(angle), cy+.532*cos(angle)
        m.box((x, y, z+.125), (.07, .16 if i % 3 == 0 else .08, .036), INK, rot=(0, 0, angle))
    # Motion tags are read in terrain_square.gdshader. Keep both hands
    # in the façade so the clock still fits in one draw.
    for key, angle, length in ((1, 1.03, .37), (2, -.94, .50)):
        start = len(m.vertices)
        m.box((-length*.44*sin(angle), cy+length*.44*cos(angle), z+.16),
              (.084, length, .057), INK, rot=(0, 0, angle))
        m.tag(start, key)
    m.tube((0, cy, z+.14), (0, cy, z+.22), .092, CORAL, n=10)


def _hall(m, glass):
    # Broad wings under a shallow terracotta roof.
    m.box((0, 1.42, -.14), (5.66, 2.84, 3.94), MELON, .095, texture='plaster')
    m.box((0, .23, -.14), (5.81, .46, 4.06), SEA, .065, texture='brick')
    m.box((0, .49, -.14), (5.87, .125, 4.11), CREAM)
    m.box((0, 2.67, -.14), (5.94, .22, 4.19), CREAM, .052)
    m.box((0, 2.81, -.14), (6.1, .14, 4.32), BRICK)
    _hip(m, -.14, 2.86, 3.095, 2.20, 3.69, 1.82, .58, CORAL)
    m.box((0, 3.69, -.14), (3.76, .13, 1.27), '#f77a50', .06)
    for s in (-1, 1):
        for x in (1.51, 2.33):
            _window(m, glass, s*x, .76, 1.83, .725, 1.61)
        for x in (-1.35, 0, 1.35):
            _window(m, glass, x+s*.14, .74, 2.83, .97, 1.64, s*pi/2)
        for x in (.7, 2.02):
            _window(m, glass, s*x, .74, 2.11, .97, 1.64, pi)
        # Raised terracotta seams and matching end caps on each hip.
        m.tube((s*3.06, 2.87, 2.04), (s*1.80, 3.68, .47), .068, '#f77a50', n=6)
        m.tube((s*3.06, 2.87, -2.32), (s*1.80, 3.68, -.75), .068, '#f77a50', n=6)

    # Stepped portal, double doors, fanlight and gilded sign.
    m.box((0, 2.2, 1.48), (2.12, 4.4, 1.86), CREAM, .10, texture='plaster')
    for i in range(3):
        m.box((0, .065+i*.13, 2.58-i*.125), (2.54-.1*i, .13, 1.06-.18*i), CREAM, .035)
    for s in (-1, 1):
        _window(m, glass, -s*1.72, 3.17, 1.06, .735, .995, s*pi/2, MELON)
    m.prism(_arch(0, .38, 1.43, 2.13), 2.40, 2.51, DEEP)
    m.prism(_arch(0, .38, 1.22, 2.02), 2.50, 2.55, SEA, texture='boards')
    glass.face([(x, y, 2.566) for x, y in _arch(0, 1.78, 1.08, .57)], GLASS)
    m.box((0, 1.79, 2.575), (1.24, .08, .052), DEEP)
    m.box((0, 1.38, 2.58), (.062, 1.97, .056), DEEP)
    for s in (-1, 1):
        m.tube((0, 1.78, 2.58), (s*.39, 2.18, 2.58), .028, DEEP, n=6)
        m.box((s*.115, 1.10, 2.58), (.051, .27, .12), SUN)
        m.box((s*.89, 1.48, 2.46), (.208, 2.23, .28), MILK, .044)
        m.box((s*.89, .54, 2.46), (.29, .34, .34), MELON)
    m.box((0, 2.625, 2.49), (2.55, .22, .58), SEA, .064)
    m.box((0, 2.525, 2.50), (2.58, .057, .59), DEEP)
    _fish(m, 0, 2.63, 2.80, .81, SUN)
    _clock(m)

    # Steep, two-step teal roof and fish weather vane.
    m.box((0, 4.39, 1.48), (2.34, .17, 2.04), DEEP)
    m.box((0, 4.51, 1.48), (2.56, .125, 2.26), SEA, .057)
    _hip(m, 1.48, 4.57, 1.26, 1.11, 4.82, .72, .67, SEA)
    _hip(m, 1.48, 4.82, .72, .67, 5.48, .17, .17, '#32aba0')
    m.tube((0, 5.47, 1.48), (0, 6.01, 1.48), .055, DEEP, n=7)
    m.oval((0, 5.52, 1.48), (.154, .154, .154), SUN, n=8, rings=4)
    start = len(m.vertices)
    _fish(m, 0, 6.02, 1.48, 1.21, SUN)
    m.tag(start, 3)


def _house(m, glass, tall):
    # Two different roof moulds. Keep paint slots stable for the in-game variants.
    wall, roof, cap, edge = ((MINT, SEA, '#32aba0', DEEP) if tall else
                             (MELON, CORAL, '#f77a50', BRICK))
    door = CORAL if tall else SEA
    rise = .24 if tall else 0
    ridge = 2.51+rise
    profile = ([(0, ridge), (.63, ridge-.06), (1.13, 2.38), (1.50, 1.82)] if tall else
               [(0, ridge), (.52, 2.39), (1.18, 1.97), (1.50, 1.87)])
    outline = [(-x, y) for x, y in profile[:0:-1]] + profile
    eave = 2.26 if tall else 1.98
    m.prism([(-1.22, 0), (1.22, 0), (1.22, eave)] + outline[-2:0:-1] +
            [(-1.22, eave)], -1.08, 1.08, wall, texture='plaster')
    m.box((0, .11, 0), (2.51, .22, 2.24), edge, .034)
    # Bent roof boards, with a narrow painted lip along the cut edge.
    for z, d, offset, tint in ((0, 2.56, .02, edge), (0, 2.605, .13, roof), (1.321, .06, .067, CREAM)):
        m.prism([(x, y+offset-.083) for x, y in outline] +
                [(x, y+offset+.083) for x, y in reversed(outline)], z-d*.5, z+d*.5, tint, texture='tiles' if tint == roof else None)
    for x, y in outline[1:-1]:
        m.tube((x, y+.191, -1.32), (x, y+.191, 1.32), .059, cap, n=6)
    for s in (-1, 1):
        ear = [(.36, ridge+.08), (1.18, 2.07), (1.11, ridge+.74), (.97, ridge+.77)]
        m.prism([(s*x, y) for x, y in ear], -.23, .44, roof, .065)
        m.prism([(s*.60, ridge+.19), (s*.99, ridge+.04), (s*.985, ridge+.57)], .432, .47, '#ffab92')
        for x in (-.48, .48):
            _window(m, glass, x, .66, 1.22, .73, .94, s*pi/2)
        _window(m, glass, s*.55, .61, 1.08, .79, 1.07, pi)
    # Round attic window and the box of geraniums beside the door.
    y = ridge-.30
    m.tube((0, y, 1.066), (0, y, 1.152), .247, MILK, n=12)
    m.tube((0, y, 1.14), (0, y, 1.172), .196, edge, n=12)
    glass.face([(.145*cos(i*pi/6), y+.145*sin(i*pi/6), 1.18) for i in range(12)], GLASS)
    m.box((0, y, 1.195), (.034, .33, .045), edge)
    m.box((0, y, 1.195), (.33, .034, .045), edge)
    side = 1 if tall else -1
    _door(m, glass, side*.53, .14, 1.08, door)
    x = -side*.49
    _window(m, glass, x, .70, 1.08, .81, .98, frame=MILK)
    for s in (-1, 1):
        m.box((x+s*.487, 1.11, 1.142), (.135, .74, .11), door)
    m.box((x, .54, 1.23), (.94, .235, .29), door, .04)
    m.box((x, .655, 1.23), (.99, .067, .335), CREAM)
    for j in range(5):
        cx = x+.179*(j-2)
        m.oval((cx, .715, 1.287), (.15, .115, .12), LEAF, n=6, rings=3)
        m.oval((cx, .796+(j%2)*.06, 1.31), (.088, .09, .09),
               SUN if j%2 else '#ee626d', n=5, rings=3)
    m.box((-.89*side, 2.39, -.78), (.358, .96, .36), wall, .035, texture='brick')
    m.box((-.89*side, 2.86, -.78), (.456, .18, .45), edge, .032)


def _awning(m, angle, z, width, reach, color, stripes):
    """Stripes follow the rounded canopy, then turn down into a scalloped edge."""
    w = width/stripes
    for i in range(stripes):
        x = i*w - width/2
        tint = MILK if i % 2 else color
        a = (2.12, z-.02)
        for b in [(2.07, z+reach*.56), (1.96, z+reach*.88), (1.79, z+reach)]:
            m.face([_on_wall(u, y, d, angle) for u, (y, d) in
                    [(x, b), (x+w, b), (x+w, a), (x, a)]], tint, texture='canvas')
            a = b
        shape = [(x, 1.80), (x, 1.727), (x+w*.21, 1.657), (x+w*.5, 1.632),
                 (x+w*.79, 1.657), (x+w, 1.727), (x+w, 1.80)]
        start = len(m.vertices)
        m.prism(shape, z+reach-.035, z+reach+.009, tint, rot=(0, angle, 0), texture='canvas')
        m.tag(start, 5 if angle == 0 else 6)


def _medallion(m, trim, emblem):
    """Enamel on the door side of the awning. Leave the round window clear."""
    x, y = 1.275, 1.359
    m.box((x, 1.87, 1.063), (.054, .061, .437), DEEP)
    m.box((x, 1.969, .91), (.054, .255, .053), DEEP)
    m.box((x, 1.691, 1.238), (.043, .361, .043), SUN)
    m.tube((x,y,1.193), (x,y,1.265), .221, SUN, n=14)
    m.tube((x,y,1.26), (x,y,1.28), .185, trim, n=14)
    if emblem == 'coffee':
        m.oval((x,y,1.28), (.092,.136,.013), CREAM, 9, 4, rot=(0,0,-.55))
        m.tube((x-.055,y-.113,1.294), (x+.055,y+.113,1.294), .014, trim, n=5)
    elif emblem == 'bread':
        m.oval((x,y,1.28), (.144,.082,.016), MELON, 10, 4)
        for i in (-1,0,1):
            m.box((x+i*.062,y+.02,1.297), (.021,.076,.008), BRICK, rot=(0,0,-.37))
    else:
        # A button with contrasting thread.
        m.tube((x,y,1.278), (x,y,1.292), .127, MILK, n=12)
        for s in (-1,1):
            m.box((x,y,1.301), (.027,.171,.011), CORAL, rot=(0,0,s*pi/4))


def _store(m, glass, wall, trim, stripe, emblem):
    m.box((0, 1.075, -.13), (2.46, 2.15, 2.06), wall, .074, texture='plaster')
    m.box((0, .146, -.13), (2.55, .292, 2.15), trim, .042, texture='brick')
    m.box((0, .315, -.13), (2.60, .07, 2.20), CREAM)
    for s in (-1, 1):
        _window(m, glass, s*.55, .65, 1.16, .86, 1.16, pi)
        _window(m, glass, s*.45+.13, .57, 1.23, .79, 1.08, pi/2)
    _window(m, glass, -.13, .60, 1.23, 1.47, 1.17, -pi/2)
    _door(m, glass, .68, .132, .9, trim)
    _window(m, glass, -.466, .58, .90, 1.25, 1.16, frame=MILK)
    m.box((-.466, .65, 1.094), (1.46, .10, .444), trim, .039, texture='wood')
    m.box((0, 2.099, -.13), (2.71, .16, 2.34), trim, .04)
    _awning(m, 0, .90, 2.62, .60, stripe, 9)
    _awning(m, -pi/2, 1.23, 1.93, .295, stripe, 7)
    _medallion(m, trim, emblem)


def _cafe(m, glass):
    _store(m, glass, MINT, DEEP, CORAL, 'coffee')
    m.box((0, 2.236, -.13), (2.89, .175, 2.47), CORAL, .075)
    m.box((0, 2.338, -.13), (2.73, .071, 2.33), MILK)
    for x in (-.834, -.128):
        m.tube((x, 0, 1.387), (x, .40, 1.387), .085, DEEP, n=7)
        m.tube((x, .37, 1.387), (x, .46, 1.387), .162, CORAL, n=10)
    _fish(m, -.47, .432, .942, .51, SUN)

    # Oversized ceramic latte cup, looking towards the fountain.
    for y, h, r, upper, tint in [
            (2.36, .12, .80, 1.04, CORAL), (2.47, .07, 1.04, 1.055, CREAM),
            (2.53, .14, .44, .55, CORAL), (2.65, .60, .53, .72, CREAM),
            (3.225, .09, .76, .76, CORAL), (3.31, .024, .67, .67, SOIL)]:
        m.tube((0, y, 0), (0, y+h, 0), r, tint, upper, n=16)
    rot = (0, -.54, 0)
    handle = [(.56, 2.80), (.78, 2.76), (1.03, 2.82), (1.15, 2.98), (1.13, 3.14),
              (1, 3.23), (.65, 3.19), (.65, 3.06), (.951, 3.098), (1, 3.022),
              (.94, 2.934), (.8, 2.9), (.55, 2.935)]
    m.prism(handle, -.092, .092, CORAL, .025, rot=rot)
    for s in (-1, 1):
        m.prism([(s*.27, 3.26), (s*.64, 3.26), (s*.55, 3.655)],
                .133, .32, CREAM, .038, rot=rot)
        m.prism([(s*.37, 3.32), (s*.57, 3.32), (s*.532, 3.533)],
                .31, .335, CORAL, rot=rot)
        # The coffee shop greets the square with the mayor's smiling eyes.
        arc = [_on_wall(s*x, y, z, rot[1]) for x,y,z in
               [(.165,2.966,.613),(.221,3.027,.61),(.267,3.045,.592),
                (.318,3.026,.568),(.361,2.961,.526)]]
        for a,b in zip(arc,arc[1:]):
            m.tube(a,b,.032,INK,n=6)
        m.oval(_on_wall(s*.356, 2.883, .501, rot[1]), (.085, .042, .045),
               '#f58377', n=7, rings=4, rot=(0, rot[1]+s*.61, 0))
    m.prism([(-.085, 2.965), (0, 2.89), (.085, 2.965)],
            .592, .661, INK, rot=rot)
    # Two tapered strokes of steam, in the same ink style as the cup.
    for s in (-1, 1):
        start = len(m.vertices)
        height = .57 if s < 0 else .76
        x = s * .132
        prev = None
        for i in range(8):
            t = i/7
            r = .012+.034*sin(t*pi)
            center = x+.052*sin(t*2*pi)
            ring = [_on_wall(center+r*sin(j*2*pi/5), 3.34+height*t,
                             -.12+r*cos(j*2*pi/5), rot[1]) for j in range(5)]
            if prev:
                for j in range(5):
                    m.face([prev[j-1], prev[j], ring[j], ring[j-1]], MILK)
            prev = ring
        m.face(ring, MILK)
        m.tag(start, 7 if s < 0 else 8)


def _bakery(m, glass):
    _store(m, glass, MELON, BRICK, SUN, 'bread')
    # A long, scored loaf forms the entire barrel roof.
    m.box((0, 2.201, -.13), (2.81, .131, 2.46), CREAM, .045)
    loaf = [(-1.30, 2.2), (1.30, 2.2), (1.409, 2.52), (1.327, 2.73),
            (1.125, 2.86), (.81, 2.93), (-.81, 2.93), (-1.125, 2.86),
            (-1.327, 2.73), (-1.409, 2.52)]
    m.prism(loaf, -1.32, 1.085, '#d97933', .077, texture='stone')
    for s in (-1, 0, 1):
        m.oval((s*.508, 2.92, -.118), (.138, .046, .827), MELON,
               n=9, rings=4, rot=(0, .27, 0))
        m.oval((-.469+s*.368, .794, 1.169), (.169, .131, .131), '#d97933', n=8, rings=4)
    m.box((-.94, 2.924, -.81), (.393, .94, .398), BRICK, .04, texture='brick')
    m.box((-.94, 3.389, -.81), (.54, .225, .533), CORAL, .05)
    m.box((0, 2.555, 1.111), (1.82, .528, .126), BRICK, .053, texture='wood')
    _fish(m, 0, 2.554, 1.187, .965, CREAM)
    for s in (-1, 1):
        m.box((s*.694, 2.55, 1.178), (.135, .135, .056), SUN, rot=(0, 0, pi/4))


def _shop(m, glass):
    _store(m, glass, '#9ccfe4', SEA, SEA, 'button')
    m.box((0, 2.246, -.13), (2.86, .164, 2.41), MILK, .054)
    m.box((0, 2.352, -.13), (2.678, .113, 2.292), SEA, .04)
    # Yarn with two knitting needles. Wide overlapping wraps read from above.
    m.oval((0, 2.96, -.105), (.69, .67, .68), CORAL, n=12, rings=7)
    for turn, radius, tint in [(-.56, .714, '#f58664'), (.82, .731, '#ffa66c')]:
        for i in (-1, 0, 1):
            rings = []
            for lat in (.245*i-.073, .245*i+.073):
                ring = []
                for j in range(16):
                    a = j*pi/8
                    x = radius*sin(a)*cos(lat)
                    y = radius*sin(lat)
                    z = radius*cos(a)*cos(lat)
                    ring.append((x*cos(turn)-y*sin(turn), 2.96+y*cos(turn)+x*sin(turn), z-.105))
                rings.append(ring)
            lo, hi = rings
            for j in range(16):
                m.face([lo[j-1], lo[j], hi[j], hi[j-1]], tint)
    for s in (-1, 1):
        tip = (s*.73, 3.829, -.15)
        m.tube((-s*.46, 2.39, -.15), tip, .047, DEEP, n=7)
        m.oval(tip, (.114, .114, .114), SUN, n=7, rings=4)
    for j, tint in enumerate([CORAL, MINT, SUN, SEA]):
        m.oval((-.961+j*.327, .827, 1.158), (.167, .164, .164), tint, n=7, rings=4)


def _farm(m, glass):
    # Gambrel barn. Set the barn back so the farm has its own fenced yard.
    x = -1.05
    slope = [(-1.91, 1.84), (-1.285, 2.946), (0, 3.459), (1.285, 2.946), (1.91, 1.84)]
    m.prism([(x-1.64, 0), (x+1.64, 0), (x+1.64, 2.333)] +
            [(x+u, y) for u, y in slope[-2:0:-1]] + [(x-1.64, 2.333)], -2.65, .88, CORAL, texture='boards')
    m.box((x, .143, -.886), (3.365, .286, 3.634), BRICK, .037, texture='brick')
    for z, depth, tint, offset in [(-.89, 4.04, DEEP, .02), (-.89, 4.065, SEA, .144),
                                    (1.171, .115, CREAM, .081), (-2.927, .115, CREAM, .081)]:
        profile = [(x+u, y+offset-.112) for u, y in slope]
        profile += [(x+u, y+offset+.112) for u, y in reversed(slope)]
        m.prism(profile, z-depth/2, z+depth/2, tint, texture='tiles' if tint == SEA else None)
    for u, y in slope[1:-1]:
        m.tube((x+u, y+.216, -2.965), (x+u, y+.216, 1.213), .084, '#32aba0', n=7)
    for s in (-1, 1):
        direction = s*pi/2
        for z in (-1.56, -.20):
            _window(m, glass, -s*z, .767, 1.64+s*x, .889, 1.10, direction)
        _window(m, glass, -x+s*.752, .76, 2.65, .92, 1.161, pi)
        for z in (-2.61, .836):
            m.box((x+s*1.578, 1.173, z), (.156, 2.346, .164), CREAM)
    # A sun-lit attic above the crossed planks of the big barn doors.
    m.box((x, .909, .959), (1.913, 1.818, .176), CREAM)
    m.box((x, .832, 1.053), (1.65, 1.664, .059), BRICK)
    m.box((x, .833, 1.09), (.084, 1.666, .067), CREAM)
    for s in (-1, 1):
        m.box((x, .875, 1.124), (.105, 2.289, .062), CREAM, rot=(0, 0, s*pi/4))
        m.box((x+s*1.298, 1.067, .929), (.139, 2.134, .108), '#f77a50')
    _window(m, glass, x, 2.012, .88, .91, .973)
    m.box((x, 1.858, 1.027), (2.205, .146, .476), SEA, .035)
    # Striped silo and its spun cap.
    def silo(y, h, r, upper, tint):
        m.tube((1.77, y, -1.778), (1.77, y+h, -1.778), r, tint, upper, n=12)

    silo(0, 3.353, .891, .792, MILK)
    silo(.129, .492, .913, .90, SEA)
    silo(2.404, .426, .847, .834, CORAL)
    silo(3.177, .241, .971, .997, DEEP)
    silo(3.418, .503, 1.004, .408, SEA)
    silo(3.921, .167, .408, .078, '#32aba0')
    silo(4.086, .703, .05, .05, DEEP)
    start = len(m.vertices)
    _fish(m, 1.77, 4.663, -1.778, .85, SUN)
    m.tag(start, 4)

    # Two beds of catnip and a sunny orange harvest. The gate lines up with the barn.
    for cx, count, tint in [(-2.506, 2, LEAF), (.693, 4, LEAF), (2.03, 4, LIME)]:
        length = count*.772
        m.box((cx, .121, 2.70-length/2), (.937, .242, length), SOIL, .061)
        for i in range(count):
            z = 2.316-i*.772
            for s in (-1, 1):
                m.oval((cx+s*.19, .392, z), (.293, .278, .293), tint, n=6, rings=3)
            if cx > 1:
                m.oval((cx, .569, z), (.227, .231, .224), '#ff873b', n=7, rings=4)
            else:
                m.tube((cx, .334, z), (cx, .823, z), .236, LIME, .012, n=5)
    for start, end in [(-2.958, -1.931), (-.186, 2.933)]:
        for y in (.297, .602):
            m.box(((start+end)/2, y, 2.88), (end-start, .119, .091), CREAM)
        for px in (start, (start+end)/2, end):
            m.prism([(px-.092, 0), (px+.092, 0), (px+.092, .742),
                     (px, .868), (px-.092, .742)], 2.884, 3.021, MILK)


def build(kit):
    _hall(kit('townhall'), kit('townhall_glass'))
    _house(kit('house'), kit('house_glass'), False)
    _house(kit('house_1'), kit('house_1_glass'), True)
    _cafe(kit('cafe'), kit('cafe_glass'))
    _bakery(kit('bakery'), kit('bakery_glass'))
    _shop(kit('shop'), kit('shop_glass'))
    _farm(kit('farm'), kit('farm_glass'))
