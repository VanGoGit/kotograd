"""Murlibu promenade. All dimensions in metres, Y up, sea front on +Z."""
from math import cos, hypot, pi, sin, tau

INK = "#18374a"
TEAL = "#178783"
CREAM = "#ffedc5"
CORAL = "#dc533e"
GOLD = "#ffb638"
MANGO = "#f58438"
HONEY = "#e69c53"
MINT = "#93d6af"
WATER = "#35c5cf"
FOAM = "#dafff2"
PARASOLS = (CORAL, TEAL, "#f67878", GOLD)


def radial(angle, distance, height, side=0):
    """Local coordinates along the radius, up, and tangent to a circle."""
    return (distance*sin(angle) + side*cos(angle), height,
            distance*cos(angle) - side*sin(angle))


def band(m, rings, n, colors):
    """Turn a moulding. A pair of colours makes a zigzag mosaic strip."""
    prev = None
    for k, (height, radius) in enumerate(rings):
        belt = [radial(i*tau/n, radius, height) for i in range(n)]
        if prev:
            tint = colors[k-1]
            for i in range(n):
                a, b, c, d = prev[i-1], prev[i], belt[i], belt[i-1]
                if isinstance(tint, tuple):
                    m.face([a, b, c if i % 2 else d], tint[0])
                    m.face([c, d, a if i % 2 else b], tint[1])
                else:
                    m.face([a, b, c, d], tint)
        prev = belt


def fish(m):
    # A forked tail and a vivid saffron silhouette broadside to the town square.
    # Keep it three dimensional so the back and the sides read from every street.
    yaw, h = -0.38, 2.01
    turn = (0, yaw, 0)

    def p(x, y, z):
        return radial(yaw, z, y+h, x)

    m.prism([(-.35, -.24), (-.68, -.52), (-.95, -.54), (-.79, -.35),
             (-.72, -.19), (-.92, .16), (-.94, .31), (-.69, .23),
             (-.53, .07), (-.36, -.04)], -.09, .09, CORAL, bevel=.036,
            center=(0, h, 0), rot=turn)
    m.prism([(-.29, .08), (-.43, .40), (-.23, .36), (-.27, .53),
             (.02, .49), (.25, .31), (.18, .16)], -.065, .065, MANGO,
            bevel=.025, center=(0, h, 0), rot=turn)

    # Taper the cross sections towards the tail and paint the belly separately.
    prev = None
    colors = ("#ffce4d", GOLD, GOLD, GOLD, "#ffda79", CREAM,
              CREAM, "#ffda79", GOLD, GOLD, GOLD, "#ffce4d")
    for x, y, r in [(-.55, -.135, .12), (-.40, -.13, .15), (-.13, -.09, .275),
                    (.11, -.03, .37), (.37, .04, .40), (.61, .095, .337),
                    (.764, .147, .218), (.856, .197, .078)]:
        ring = [p(x, y+r*cos(i*tau/12), .84*r*sin(i*tau/12)) for i in range(12)]
        if prev:
            for i in range(12):
                m.face([prev[i-1], prev[i], ring[i], ring[i-1]], colors[i-1])
        else:
            m.face(ring[::-1], MANGO)
        prev = ring
    m.face(prev, MANGO)
    m.oval(p(.842, .177, 0), (.073, .095, .11), CORAL, 8, 4, rot=turn)
    for s in (-1, 1):
        # Painted pectoral fin and beady eye with a dot of white enamel.
        m.oval(p(.025, -.115, s*.29), (.233, .107, .077), MANGO, 8, 4,
               rot=(0, yaw, .43))
        m.oval(p(.525, .161, s*.279), (.123, .123, .049), CREAM, 10, 4, rot=turn)
        m.oval(p(.536, .167, s*.31), (.085, .087, .054), INK, 10, 4, rot=turn)
        m.oval(p(.564, .198, s*.359), (.025, .025, .016), "#ffffff", 6, 3, rot=turn)
        m.oval(p(.536, .022, s*.301), (.09, .038, .019), "#fc7850", 8, 4, rot=turn)


def jet(m, theta):
    """Sweep a strip of lacquered blue glass along a parabolic water jet."""
    prev = None
    for j in range(9):
        t = j/8
        x, y = .2 + .76*t, 1.185 + 1.45*t - 2.22*t*t
        dx, dy = .76, 1.45 - 4.44*t
        r = (.063 + .018*cos(t*tau))
        ring = []
        for i in range(6):
            step = r*cos(i*tau/6)/hypot(dx, dy)
            ring.append(radial(theta, x-step*dy, y+step*dx, -r*sin(i*tau/6)))
        if prev:
            for i, tint in enumerate((FOAM, "#8deedc", WATER, "#239aba", WATER, "#66d9dc")):
                m.face([prev[i-1], prev[i], ring[i], ring[i-1]], tint)
        prev = ring
    m.oval(radial(theta, .96, .461), (.184, .058, .156), FOAM, 8, 4)
    m.oval(radial(theta, .89, .536, .065), (.082, .111, .078), "#9cefdc", 6, 3)


def fountain(m):
    # Cream rolled lip above a zigzag mosaic, like a ceramic fruit bowl.
    band(m, [(0, 1.29), (.09, 1.35), (.14, 1.29), (.37, 1.29), (.415, 1.36),
             (.514, 1.36), (.55, 1.313), (.55, 1.186), (.51, 1.142), (.409, 1.142)],
         24, ["#af6849", CREAM, (TEAL, MINT), HONEY, CREAM, CREAM, CREAM, CREAM, "#43adb1"])
    m.tube((0, .404, 0), (0, .442, 0), 1.164, WATER, n=24)
    band(m, [(.44, .47), (.56, .47), (.66, .33), (.94, .212), (1.11, .43),
             (1.18, .43), (1.24, .33)], 12, [TEAL, CREAM, MINT, TEAL, GOLD, CREAM])
    m.tube((0, 1.237, 0), (0, 1.83, 0), .347, "#67dbe3", r2=.17, n=12)
    for i in range(5):
        theta = i*tau/5 + .21
        start = len(m.vertices)
        jet(m, theta)
        m.tag(start, 10+i)
        start = len(m.vertices)
        m.oval(radial(theta, .16, 1.528 + .045*sin(i*3)),
               (.154, .172, .156), FOAM if i % 2 else "#99eacc", 7, 4)
        m.tag(start, 21)
        start = len(m.vertices)
        m.oval(radial(theta, .55, 1.605 + .11*cos(i*1.72)),
               (.058, .087, .058), "#96f5ed", 6, 3)
        m.tag(start, 15+i)
    start = len(m.vertices)
    fish(m)
    m.tag(start, 20)


def palm_leaf(m, origin, angle, length, lift, colors):
    """A folded paper shape with a V cut out of each edge."""
    x, y, z = origin

    def point(t, across=0):
        a, b, c = radial(angle, t*length, lift*t + 1.94*t*(1-t), across)
        return x+a, y+b-.46*abs(across), z+c

    base, hinge, bend, tip = origin, point(.35), point(.71), point(1)
    for sign, color in zip((-1, 1), colors[:2]):
        wide = point(.325, .346*sign)
        cut = point(.445, .141*sign)
        outer = point(.575, .345*sign)
        end = point(.808, .232*sign)
        for pts in ([base, hinge, wide], [hinge, cut, wide], [hinge, bend, cut],
                    [bend, outer, cut], [bend, end, outer], [bend, tip, end]):
            # Fold the veins with the leaf, even at the cuts in its edge.
            uv = [(((a-x)*sin(angle)+(c-z)*cos(angle))/length,
                   .5+((a-x)*cos(angle)-(c-z)*sin(angle))/.7) for a, _, c in pts]
            m.face(pts[::sign], color, 'leaf', uv[::sign])
            m.face(pts[::-sign], colors[2] if sign > 0 else color, 'leaf', uv[::-sign])


def palm(m, style):
    h, lean, angle = [(3.14, .35, 1.56), (3.68, -.52, .31),
                      (4.11, .26, -.78), (3.53, -.37, 1.14)][style]
    prev = None
    for k in range(10):
        t = k/9
        x, y, z = radial(angle, lean*(1-(1-t)**2), h*t)
        r = .181 - .08*t + .074*(1-t)**8
        belt = [(x+r*sin(i*tau/7), y, z+r*cos(i*tau/7)) for i in range(7)]
        if prev:
            for i, tint in enumerate(("#c57749", "#da975c", "#e7ae6a", "#d18c56",
                                      "#b46843", "#bc6d47", "#c47347")):
                hi = (belt[i][0], y-.048, belt[i][2])
                lo = (belt[i-1][0], y-.048, belt[i-1][2])
                m.face([prev[i-1], prev[i], hi, lo], tint, texture='bark')
                m.face([lo, hi, belt[i], belt[i-1]], "#905339")
        prev = belt

    for i in range(3):
        a, b, c = radial(i*tau/3 + angle, .157, h-.168)
        m.oval((x+a, b, z+c), (.173, .218, .171), (MANGO, GOLD, "#d97736")[i], 7, 4)
    # Cool jade in the shade, lime on the new fronds.
    paints = [("#258964", "#67ae5a", "#207756"), ("#489e55", "#86bf53", "#36895a"),
              ("#79b948", "#acce4c", "#529d48"), ("#62ad4b", "#9ac554", "#388d55")]
    for i in range(6):
        palm_leaf(m, (x, y, z), i*tau/6 + angle, 1.55 + .1*cos(i*2.7),
                  -.68 + .237*sin(i*1.78), paints[i % 2])
    for i in range(4):
        palm_leaf(m, (x, y, z), i*tau/4 + angle + .45, 1.12 + .15*cos(i*1.7),
                  .325 + .227*sin(i*2.47), paints[2+i % 2])


def jacaranda(m, style):
    # Offset candelabra branches, big clusters of lilac interrupted by little
    # bursts of blossom. Fallen petals echo the drifting petals in the game.
    lean = (.157, -.23, .052, -.13)[style]
    lift = (.122, .237, 0, -.097)[style]
    fork = (lean, 1.27 + lift, .035)
    m.tube((0, 0, 0), fork, .176, "#975340", .106, 7, texture='bark')
    m.tube(fork, (0, 2.43 + lift, 0), .106, "#9d5940", .074, 7, texture='bark')
    colors = ("#a378d5", "#c698eb", "#976bc6", "#b981d4", "#c38ce2")
    for i in range(5):
        a = i*tau/5 + style*1.71
        x, y, z = radial(a, .63, 2.01 + lift + .185*sin(i*2.59))
        p = (x*.79, y-.397, z*.79)
        m.tube(fork, p, .079, "#9d5940", .066, 4)
        m.tube(p, (x, y, z), .067, "#ae6b49", .046, 4)
        m.oval((x, y-.176, z), (.54, .299, .47), "#437f63", 5, 3)
        m.oval((x, y+.105, z), (.634, .51, .633), colors[i], 6, 4, rot=(0, a, .215), texture='petals')
        m.oval(radial(a, 1.117, y+.059), (.242, .27, .216), "#e8b3ef", 5, 3)
        m.oval(radial(a, .72+.16*sin(a*7), .03), (.093, .032, .058),
               colors[i], 5, 2, rot=(0, a, 0))
    m.oval((-.09, 2.667 + lift, .042), (.82, .672, .78), "#ba94e7", 8, 4, texture='petals')
    m.oval((.27, 2.962 + lift, .24), (.52, .377, .433), "#deb5f2", 7, 4, texture='petals')


def agave(m, style):
    # Thick, pointed leaves, each folded around a high central rib.
    for i in range(15):
        theta = i*2.4 + style
        t = i/14
        mid, height = .474-.388*t, .225+.48*t
        p = radial(theta, mid-.094, height+.092)
        l, r = (radial(theta, mid, height, s) for s in (-.165, .165))
        tip = radial(theta, .976-.882*t, .357+.975*t+.086*sin(i+style))
        b = radial(theta, .075, .017)
        m.face([b, l, p], "#378b6c")
        m.face([p, l, tip], "#75b974")
        m.face([b, p, r], "#228469")
        m.face([p, tip, r], "#48a492")
        m.face([b, tip, l], "#277461")
        m.face([b, r, tip], "#277461")


def rocks(m, style):
    # Low sandstone stacks with an angled seam between the ochre layers.
    for k, (r, x, z) in enumerate(((.797, -.157, -.19), (.458, .587, .233),
                                    (.338, -.539, .451), (.15, .076, .642))):
        prev = None
        for y, size, tint in [(-.162, .977, None), (.39, 1, "#b36b53"),
                              (.453, .975, "#f5c590"), (.811, .854, "#da9061"),
                              (1, .608, "#e5aa77")]:
            belt = []
            for i in range(7):
                dx, _, dz = radial(i*tau/7 + k, size*r*(1 + .092*sin(i*8 + style)), 0)
                belt.append((x + dx, y*r*(.88 + style*.085) + dx*.153, z + dz*.855))
            if prev:
                for i in range(7):
                    m.face([prev[i-1], prev[i], belt[i], belt[i-1]], tint)
            prev = belt
        m.face(prev, "#ffcb91")


def bench(m):
    # Seat, back and legs fit the character's three possible seating anchors.
    # Leave space on the right for the library's book swap shelf.
    for s in (-1, 1):
        x = .523*s
        for z in (-1, 1):
            m.box((x, .177, z*.187), (.091, .364, .098), INK, rot=(z*-.208, 0, 0))
        m.box((x, .335, 0), (.117, .096, .529), TEAL, .017)
        m.box((x, .613, -.276), (.091, .615, .077), INK, rot=(-.148, 0, 0))
    for i in range(3):
        m.box((0, .404, i*.174-.155), (1.399, .079, .16),
              (MANGO, HONEY, CORAL)[i], .015, texture='wood')
    m.box((0, .641, -.2), (1.4, .158, .078), HONEY, .021, rot=(-.148, 0, 0), texture='wood')
    m.box((0, .857, -.232), (1.4, .223, .078), TEAL, .023, rot=(-.148, 0, 0), texture='wood')
    for s in (-1, 1):
        m.oval((.523*s, .865, -.19), (.038, .038, .016), GOLD, 6, 3)
    m.prism([(-.171, .788), (-.093, .834), (-.037, .792), (.048, .784),
             (.135, .832), (.153, .86), (.088, .906), (.007, .927),
             (-.093, .87), (-.171, .918)], -.219, -.165, CREAM)
    m.oval((.083, .866, -.162), (.015, .015, .009), INK, 6, 3)


def lantern(m, glass):
    band(m, [(0, .196), (.078, .196), (.136, .164), (.374, .13), (.451, .093),
             (.49, .093), (1.859, .062), (1.914, .082), (2.028, .199), (2.073, .208)],
         10, [INK, TEAL, TEAL, INK, GOLD, INK, GOLD, TEAL, INK])
    glass.oval((0, 2.273, 0), (.286, .316, .286), "#fff6b8", 12, 6)
    # A parasol cap with a gold finial above the frosted ball.
    band(m, [(2.48, .182), (2.48, .322), (2.532, .322), (2.656, .086),
             (2.728, .048)], 12, [INK, GOLD, TEAL, INK])
    m.oval((0, 2.74, 0), (.073, .082, .073), GOLD, 8, 4)


def blossom(m, theta, reach, height, size, tint):
    """Five paper petals, the yellow centre facing out and up."""
    def point(a, r, lift):
        u, v = r*size*cos(a), r*size*sin(a)
        return radial(theta, reach-.658*v+.753*lift, height+.753*v+.658*lift, u)

    rim = [point(i*tau/10, .56 if i % 2 else 1, 0) for i in range(10)]
    core = [point((2*i+1)*tau/10, .36, .029) for i in range(5)]
    for i in range(5):
        left, petal, right = rim[2*i-1], rim[2*i], rim[2*i+1]
        m.face([left, petal, core[i-1]], tint)
        m.face([petal, right, core[i], core[i-1]], tint)
        m.face([right, petal, left, point(0, 0, -.076)], tint)
    m.face(core, MANGO if tint == GOLD else GOLD)


def flowers(m):
    band(m, [(0, .446), (.055, .446), (.188, .552), (.208, .581), (.283, .581),
             (.283, .493)], 12, [TEAL, "#e07d53", MANGO, CREAM, CREAM])
    m.tube((0, .261, 0), (0, .276, 0), .508, "#8d4932", n=12)
    start = len(m.vertices)
    for i in range(8):
        a = i*tau/8
        y = .472 + .067*cos(i*2.761)
        m.oval(radial(a, .299, .37), (.182, .193, .236),
               ("#579951", "#3a8955", "#69a860")[i % 3], 5, 3, rot=(.51, a, 0))
        blossom(m, a, .471, y, .177, (CORAL, CREAM, GOLD)[i % 3])
    m.oval((0, .474, 0), (.273, .207, .273), "#70ae5d", 7, 4)
    for i in range(3):
        blossom(m, i*tau/3 + .375, .13, .683, .175, (GOLD, CORAL, "#f77977")[i])
    m.tag(start, 9)


def parasol(m, tint, table=False):
    # Broad bands continue over the scalloped valance. Giving each wedge a
    # rounded belly keeps the alternating colours visible from the street.
    peak = 2.44 if table else 2.098
    radius = 1.24 if table else 1.017
    z = 0 if table else -.208
    m.tube((0, 0, z), (0, peak + .088, z), .043, HONEY, n=8)
    m.oval((0, peak + .054, z), (.093, .093, .093), GOLD, 8, 4)
    start = len(m.vertices)
    for i in range(10):
        color = CREAM if i % 2 else tint
        prev = None
        for j in range(4):
            a = (i+j/3)*tau/10

            def at(r, drop):
                return radius*r*sin(a), peak-drop, z+radius*r*cos(a)

            mid = at(.553, .151-.026*sin(j*pi/3))
            edge = at(1, .414)
            hem = at(1, .452 + .164*sin(j*pi/3)**.65)
            if prev:
                p, q, r = prev
                for face in [[(0, peak, z), p, mid], [p, q, edge, mid], [q, r, hem, edge]]:
                    m.face(face, color, texture='canvas')
                    m.face(face[::-1], color, texture='canvas')
            prev = (mid, edge, hem)
    m.tag(start, 22)


def umbrella(m, style):
    tint = PARASOLS[style]
    parasol(m, tint)
    m.box((0, .043, .359), (1.56, .084, .742), tint, .031, texture='canvas')
    for s in (-1, 1):
        m.box((s*.612, .089, .359), (.103, .014, .724), CREAM)
        m.box((s*.717, .089, .359), (.037, .014, .724), CREAM)
        for j in range(7):
            m.box((s*.817, .035, .053+j*.103), (.112, .039, .058), CREAM)


def domino(m, style):
    tint = PARASOLS[style]
    parasol(m, tint, True)
    m.tube((0, 0, 0), (0, .734, 0), .171, TEAL, .121, 8)
    m.tube((0, .707, 0), (0, .797, 0), .472, HONEY, n=14, texture='wood')
    m.tube((0, .796, 0), (0, .811, 0), .421, TEAL, n=14)
    for s in (-1, 1):
        x = .69*s
        m.box((x, .253, 0), (.216, .506, .33), HONEY, texture='wood')
        m.box((x, .501, 0), (.45, .107, .61), tint, .029, texture='canvas')
        m.box((x+s*.246, .676, 0), (.074, .465, .59), CORAL, .029, texture='wood')
        m.box((x+s*.246, .88, 0), (.08, .045, .555), CREAM)
        for j in range(3):
            x = .139*(j-1)
            m.box((x, .828, s*.246), (.122, .036, .064), CREAM)
            m.box((x+.032, .85, s*.246), (.02, .014, .02), INK)


def build(kit):
    fountain(kit("fountain"))
    bench(kit("bench"))
    flowers(kit("flowers"))
    lantern(kit("lantern"), kit("lantern_glass"))
    for style in range(4):
        suffix = f"_{style}" if style else ""
        palm(kit("palm"+suffix), style)
        jacaranda(kit("jacaranda"+suffix), style)
        agave(kit("agave"+suffix), style)
        rocks(kit("rock"+suffix), style)
        umbrella(kit("umbrella"+suffix), style)
        domino(kit("domino"+suffix), style)
