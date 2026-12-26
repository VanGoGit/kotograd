"""Kotograd transport. Nose +Z, tyres touch Y=0, boats sit on the waterline.

Traffic is batched, so each vehicle is one mesh. The mayor's rides have
separate wheel and pedal pivots. Lights and passengers are placed in Godot.
"""
from math import cos, sin, tau, pi


# The first two swatches are remapped by mobility_models.gd for each livery.
PAINT, SHADE = 'ef6352', 'b83c45'
INK, GLASS, SKY = '29334a', '477594', 'a4ddeb'
MILK, GOLD, RED = 'fff1cd', 'ffbd43', 'e3384b'
STEEL, NAVY, WOOD = '94adbd', '285089', 'b56d4b'
SIDES = (-1, 1)


def pane(m, quad):
    """Paint the exact cabin opening for parked cars and distant traffic."""
    m.face(quad, GLASS)
    a, b, c, d = quad

    def at(u, v):
        return tuple((1-u)*((1-v)*a[i] + v*b[i]) + u*((1-v)*d[i] + v*c[i])
                     + (.003 if i == 2 else 0) for i in range(3))

    for u, w in ((.103, .091), (.237, .038)):
        m.face([at(u, .178), at(u+.234, .848), at(u+.234+w, .848), at(u+w, .178)], '79aec3')


def loft(m, layers, steps=2, window=None, glass_mesh=None):
    """Horizontal rounded rectangles. Each layer colours the band below it."""
    for level, (y, w, back, front, radius, color) in enumerate(layers):
        ring = []
        for corner, (x, z) in enumerate(((w-radius, front-radius), (radius-w, front-radius),
                                         (radius-w, back+radius), (w-radius, back+radius))):
            for i in range(steps+1):
                a = (corner + i/steps)*pi/2
                ring.append((x + radius*cos(a), y, z + radius*sin(a)))
        if not level:
            m.face(ring, color)
        else:
            for i in range(len(ring)):
                # The front and side windows are open all the way to the
                # rear pillar, with no glass sorting over the cat's face.
                glass = window is not None and level == 1
                quad = [prev[i-1], ring[i-1], ring[i], prev[i]]
                if glass and i == steps+1:
                    if glass_mesh:
                        pane(glass_mesh, quad)
                    continue
                if glass and i in (0, 2*(steps+1)):
                    if glass_mesh:
                        glass_mesh.face([(x, h, max(z, window)) for x, h, z in quad], GLASS)
                    quad = [(x, h, min(z, window)) for x, h, z in quad]
                m.face(quad, color)
                if glass:
                    m.face(quad[::-1], INK)
            if window is not None and level == 1:
                m.face(ring, INK)
        prev = ring
    m.face(ring[::-1], color)


def decal(m, x, zy, color):
    """A flush, single-sided hand-painted detail on a flank."""
    if x * sum(zy[i-1][0]*p[1] - zy[i-1][1]*p[0] for i, p in enumerate(zy)) > 0:
        zy = zy[::-1]
    m.face([(x, y, z) for z, y in zy], color)


def stripe(m, x, y, z, height, length, color):
    h, l = height*.5, length*.5
    decal(m, x, [(z-l, y-h), (z+l, y-h), (z+l, y+h), (z-l, y+h)], color)


def hub(m, x, y, z, r, color, n=8):
    decal(m, x, [(z+r*cos(i*tau/n), y+r*sin(i*tau/n)) for i in range(n)], color)


def driver(m):
    # Local origin is the centre of cat_head. Short sleeves curve towards
    # the steering wheel, keeping the paws just below the muzzle.
    m.oval((0, -.574, -.019), (.414, .313, .321), NAVY, 8, 4, texture='twill')
    for s in SIDES:
        m.tube((s*.301, -.54, .086), (s*.332, -.498, .488), .131, NAVY, .102, 6, texture='twill')
        m.oval((s*.332, -.485, .523), (.116, .117, .141), MILK, 8, 4)
    # One tilted steering wheel for every cockpit, gripped by both paws.
    rim = [(.341*cos(a), -.524+.127*sin(a), .526-.082*sin(a))
           for a in (i*pi/6 for i in range(7))]
    for a, b in zip(rim, rim[1:]):
        m.tube(a, b, .028, '654455', n=5)
    m.box((0, -.51, .527), (.624, .045, .045), STEEL)
    m.tube((0, -.51, .506), (0, -.51, .557), .075, INK, n=8)
    m.tube((0, -.51, .557), (0, -.51, .574), .046, GOLD, n=6)


def lens(m, center, size, color):
    """Same softened corners on the unlit glass and its night insert."""
    w, h, d = (v*.5 for v in size)
    r = h*.47
    m.prism([(-w,-h+r),(-w+r,-h),(w-r,-h),(w,-h+r),
             (w,h-r),(w-r,h),(-w+r,h),(-w,h-r)],-d,d,color,center=center)


def chassis(m, long, belt, ride=False):
    # Night headlights, stop signals and strobes are separate animated draws.
    length, axle = (1.025, .656) if long else (.795, .497)
    if not ride:
        loft(m, [(.16, .361, .034-length, length-.034, .109, INK),
                 (.23, .412, -length, length, .102, SHADE),
                 (belt-.054, .412, -length, length, .102, PAINT),
                 (belt, .385, .042-length, length-.042, .111, PAINT)])
        for s in SIDES:
            for z in (-axle, axle):
                m.tube((s*.277, .16, z), (s*.45, .16, z), .16, INK, n=8)
                hub(m, s*.452, .16, z, .102, MILK)
                hub(m, s*.454, .16, z, .061, STEEL)
            stripe(m, s*.414, .26, 0, .027, 2*axle, MILK)
    for s in SIDES:
        m.box((0, .222, length*s), (.686, .071, .06), STEEL)
        for end, glass in ((1, MILK), (-1, RED)):
            lens(m, (s*.29, .339, end*length), (.175, .113, .034), INK)
            lens(m, (s*.29, .339, end*(length+.018)), (.15, .091, .009), glass)
            m.box((s*.29, .36, end*(length+.024)), (.097, .013, .004),
                  'ffffff' if end == 1 else 'ffb172')
    m.box((0, .326, length), (.271, .086, .022), INK)
    m.box((0, .338, length+.014), (.194, .021, .01), STEEL)
    m.box((0, .329, -length), (.153, .069, .023), MILK)


def sedan(m, kind, glass_mesh):
    # A full-size citizen rides in a toy-like high cabin. At 1.30 times the
    # local road width the open windows leave room for the cat's whiskers.
    sport = kind == 'sport'
    belt = .416 if sport else .465
    chassis(m, False, belt)
    if kind == 'convertible':
        m.box((0, .47, -.065), (.697, .021, .972), INK)
        m.box((0, .586, -.521), (.606, .243, .102), WOOD, .041, texture='twill')
        m.box((0, .535, .51), (.673, .16, .032), SKY, rot=(-.5, 0, 0))
        m.box((0, .609, .469), (.69, .027, .036), STEEL)
    else:
        roof = 1.265 if sport else 1.332
        loft(m, [(belt-.021, .408, -.602, .536, .064, INK),
                 (roof, .373, -.448, .243, .075, GLASS),
                 (roof+.031, .392, -.456, .251, .096, PAINT),
                 (roof+.065, .312, -.39, .186, .115, PAINT)], window=-.284, glass_mesh=glass_mesh)
        m.box((0, belt+.006, -.042), (.739, .027, 1.055), INK)
        for s in SIDES:
            m.tube((.408*s, belt, -.284), (.373*s, roof, -.284), .034, PAINT, n=4)
            m.tube((.388*s, belt, .517), (.35*s, roof, .221), .028, PAINT, n=4)
            stripe(m, .414*s, belt-.089, -.081, .025, .114, STEEL)
    if sport:
        m.box((0, .538, -.702), (.856, .054, .12), INK)
        for s in SIDES:
            m.box((s*.27, .478, -.697), (.038, .126, .04), INK)
            m.box((s*.073, belt, .633), (.09, .012, .214), MILK)
            m.box((s*.073, roof+.065, -.109), (.09, .012, .55), MILK)
    elif kind == 'taxi':
        m.box((0, roof+.121, .011), (.354, .128, .18), GOLD, .028)
        for i in SIDES:
            m.box((.088*i, roof+.121, .011), (.055, .061, .188), INK)
            for j in range(12):
                stripe(m, i*.414, .35+(j%2)*.039, .077*(j-5.5), .04, .077, INK)
    elif kind == 'police':
        m.box((0, roof+.063, -.061), (.581, .036, .153), INK)
        for s in SIDES:
            stripe(m, s*.414, .345, 0, .119, 1.235, NAVY)
            decal(m, s*.416, [(-.079, .405), (0, .425), (.079, .405),
                              (.07, .325), (0, .274), (-.07, .325)], GOLD)
    elif kind == 'car':
        for s in SIDES:
            m.box((s*.405, .53, .47), (.096, .071, .069), PAINT)


def route_one(m, y, z):
    for s in SIDES:
        m.box((0, y, z*s), (.393, .174, .041), INK)
        m.box((0, y, (z+.023)*s), (.043, .115, .016), GOLD)
        m.box((-.037*s, y+.032, (z+.023)*s), (.038, .034, .016), GOLD)


def truck(m, kind, glass_mesh):
    chassis(m, True, .514)
    if kind == 'bus':
        loft(m, [(.491, .403, -.981, .981, .066, INK),
                 (1.408, .388, -.972, .97, .071, GLASS),
                 (1.462, .427, -1.017, 1.017, .128, MILK),
                 (1.543, .351, -.94, .94, .152, MILK)], window=.043, glass_mesh=glass_mesh)
        for s in SIDES:
            for z in (-.845, -.413, .043, .893):
                m.box((s*.396, .957, z), (.033, .916, .052), MILK)
            stripe(m, .414*s, .424, 0, .061, 1.831, MILK)
        m.box((0, .52, .307), (.72, .029, 1.29), INK)
        route_one(m, 1.461, 1.021)
        return
    nose = MILK if kind in ('cargo', 'empty') else PAINT
    loft(m, [(.5, .408, .161, .998, .064, INK),
             (1.373, .379, .18, .862, .078, GLASS),
             (1.417, .409, .161, .916, .097, nose),
             (1.472, .34, .215, .862, .112, nose)], window=.301, glass_mesh=glass_mesh)
    m.box((0, .52, .574), (.724, .029, .817), INK)
    for s in SIDES:
        m.tube((s*.408, .504, .301), (s*.379, 1.383, .301), .037, nose, n=4)
        m.box((s*.409, .589, .912), (.087, .08, .069), STEEL)
    if kind in ('truck', 'cargo', 'empty', 'fire'):
        pickup(m, kind)
        return
    loft(m, [(.472, .418, -1.025, .152, .064, SHADE),
             (1.293, .418, -1.025, .152, .064, PAINT),
             (1.41, .35, -.957, .084, .061, MILK)], steps=1)
    m.box((0, .887, -1.027), (.023, .81, .017), STEEL)
    for s in SIDES:
        m.box((s*.084, .674, -1.027), (.085, .029, .028), INK)
        x = s*.42
        if kind == 'ambulance':
            stripe(m, x, .896, -.436, .467, .149, RED)
            stripe(m, x+s*.002, .896, -.436, .149, .431, RED)
            stripe(m, x, .529, -.436, .063, 1.041, RED)
        elif kind == 'mail':
            stripe(m, x, .876, -.436, .415, .649, MILK)
            decal(m, x+s*.002, [(-.756, 1.076), (-.436, .875), (-.116, 1.076),
                                 (-.116, 1.018), (-.436, .817), (-.756, 1.018)], NAVY)
        else:
            stripe(m, x, .567, -.436, .048, 1.041, SKY)
            for i in range(3):
                stripe(m, x, 1.104-.061*i, -.758, .032, .212, STEEL)


def pickup(m, kind):
    m.box((0, .519, -.418), (.74, .023, 1.132), STEEL)
    for s in SIDES:
        m.box((s*.381, .592, -.429), (.054, .204, 1.146), PAINT)
        stripe(m, s*.41, .553, -.429, .047, 1.12, MILK)
    if kind == 'fire':
        for s in SIDES:
            m.box((s*.212, .768, -.42), (.046, .061, 1.11), MILK)
            m.box((s*.212, .636, -.38), (.144, .212, .791), SHADE)
        for i in range(6):
            m.box((0, .774, -.873+i*.197), (.427, .05, .044), STEEL)
    elif kind != 'empty':
        for i in range(3):
            z = -.793+i*.372
            m.box((0, .71, z), (.657, .364, .347), PAINT if kind == 'cargo' else WOOD, texture='wood')
            m.box((0, .71, z), (.081, .378, .355), MILK)
            m.box((0, .71, z), (.666, .37, .052), GOLD)


def train(m, engine):
    blue = NAVY if engine else '447fa9'
    m.box((0, .124, 0), (.522, .116, 1.15), INK)
    loft(m, [(.153, .315, -.586, .586, .068, INK),
             (.24, .349, -.64, .64, .09, blue),
             (.399, .349, -.64, .64, .09, blue),
             (.464, .349, -.64, .64, .09, MILK),
             (.477, .33, -.624, .624, .074, blue),
             (.773, .32, -.611, .611, .079, GLASS),
             (.811, .365, -.657, .657, .104, MILK),
             (.878, .292, -.577, .577, .118, MILK)])
    for s in SIDES:
        m.box((0, .735, .616*s), (.286, .088, .023), INK)
        m.box((0, .735, .629*s), (.24, .061, .012), GOLD)
        for i in range(-2, 3):
            m.box((.324*s, .626, .261*i), (.024, .316, .034), MILK)
        for end in SIDES:
            z = .374*end
            m.tube((.214*s, .098, z), (.332*s, .098, z), .098, INK, n=8)
            hub(m, .333*s, .098, z, .051, STEEL)
            m.box((.213*s, .302, .64*end), (.084, .073, .021), MILK)
            stripe(m, .351*s, .318, .394*end, .151, .236, NAVY if not engine else INK)
        stripe(m, .351*s, .324, 0, .021, .365, GOLD)
    if engine:
        m.box((0, .345, .649), (.264, .135, .032), GOLD)
        m.box((0, .917, 0), (.396, .084, .417), blue)
        for s in SIDES:
            elbow = (0, 1.053, .198*s)
            for h in (.941, 1.184):
                m.tube(elbow, (0, h, 0), .017, INK, n=4)
        m.box((0, 1.184, 0), (.327, .039, .07), STEEL)
    else:
        for z in (-.287, .287):
            m.box((0, .892, z), (.396, .052, .207), STEEL)


def plane(m):
    # Swept wings with raised tips. The red and green beacons sit at ±.641.
    m.oval((0, .229, 0), (.166, .169, .704), MILK, 12, 8)
    m.oval((0, .276, .425), (.136, .108, .165), GLASS, 10, 4)
    m.box((0, .419, -.469), (.071, .29, .181), RED, .021, rot=(-.42, 0, 0))
    m.box((0, .283, -.508), (.58, .036, .168), RED)
    for s in SIDES:
        wing = [(.108*s, .194, .141), (.586*s, .219, -.041),
                (.61*s, .219, -.208), (.093*s, .194, -.143)]
        if s < 0:
            wing.reverse()
        top = [(x, y+.026, z) for x, y, z in wing]
        m.face(wing[::-1], STEEL)
        m.face(top, MILK)
        for i in range(4):
            m.face([wing[i-1], wing[i], top[i], top[i-1]], MILK)
        m.box((.62*s, .252, -.126), (.065, .072, .186), RED, rot=(0, .138*s, .27*s))
        m.tube((.348*s, .13, -.165), (.348*s, .13, .112), .063, RED, .087, 8)
        m.tube((.348*s, .13, .112), (.348*s, .13, .139), .087, STEEL, .077, 8)
        m.tube((.348*s, .13, .139), (.348*s, .13, .141), .059, INK, n=8)
        m.tube((.07*s, .061, -.175), (.145*s, .061, -.175), .061, INK, n=8)
        for i in range(4):
            z = .205-.119*i
            m.tube((.127*s, .281, z), (.162*s, .281, z), .034, INK, .032, 6)
    m.tube((0, .065, .358), (0, .149, .358), .021, STEEL, n=5)
    m.tube((-.032, .053, .358), (.032, .053, .358), .053, INK, n=8)


def heli(m):
    m.oval((0, .595, .11), (.463, .472, .753), PAINT, 12, 6)
    m.oval((0, .656, .415), (.447, .353, .516), GLASS, 12, 6)
    m.tube((0, .551, -.2), (0, .784, -1.225), .188, SHADE, .072, 8)
    m.box((0, .876, -1.18), (.103, .43, .212), MILK, .021, rot=(-.41, 0, 0))
    m.box((0, .819, -.936), (.629, .049, .197), PAINT)
    m.tube((0, 1, 0), (0, 1.201, 0), .058, INK, n=8)
    for s in SIDES:
        for z in (-.295, .483):
            m.tube((s*.21, .392, z), (s*.376, .042, z), .035, STEEL, n=5)
        m.tube((s*.376, .042, -.591), (s*.376, .042, .617), .042, INK, n=6)
        m.tube((s*.376, .042, .617), (s*.376, .121, .74), .042, INK, .032, 6)
        m.box((s*.456, .603, .091), (.045, .052, .249), MILK)
        m.tube((s*.279, .836, -.168), (s*.279, .836, -.456), .091, STEEL, .062, 7)
    m.oval((0, .358, .736), (.106, .075, .084), MILK, 8, 4)


def rotor(m):
    for i in range(3):
        a = i*tau/3
        for z, size, color in ((.57, 1.06, INK), (1.13, .06, GOLD)):
            m.box((z*sin(a), 0, z*cos(a)), (.11, .03, size), color, rot=(0, a, 0))
    m.tube((0, -.046, 0), (0, .039, 0), .12, STEEL, .076, 8)


def hull(m, yacht):
    # A raked bow, wider amidships, dark keel and a continuous cream gunwale.
    profile = [(.33, -.99), (.464, -.842), (.486, -.28), (.457, .309),
               (.353, .655), (.201, .908), (.048, 1.085)]
    profile += [(-x, z) for x, z in profile[::-1]]
    for y, width, length, color in ((-.139, .653, .867, SHADE), (.045, .887, .944, SHADE),
                                    (.239, .972, .973, PAINT), (.328, 1, 1, MILK)):
        ring = [(x*width, y + max(z-.26, 0)**2*.128, z*length) for x, z in profile]
        if y < 0:
            m.face(ring, color)
        else:
            for i in range(len(ring)):
                m.face([prev[i-1], ring[i-1], ring[i], prev[i]], color)
        prev = ring
    for i in range(len(profile)//2-1):
        m.face([ring[i], ring[-1-i], ring[-2-i], ring[i+1]], MILK)
    for i in range(-2, 3):
        m.box((i*.139, .338, -.212), (.133, .024, 1.069), WOOD, texture='wood')
    m.box((0, .435, -.676), (.575, .183, .092), SHADE, .033)
    if yacht:
        m.tube((0, .323, .106), (0, 2.479, .106), .029, STEEL, .018, 7)
        m.box((0, 2.351, -.052), (.035, .154, .319), RED, texture='canvas')
        # A lightly billowing mainsail and jib. Above the skipper's ears.
        for s in SIDES:
            for j in range(6):
                t = j/6
                y, span = 1.246+.981*t, (.948 if s == 1 else .798)*(1-t)
                row = [(s*(.169*k/4+.129*sin(pi*k/4))*span, y,
                        .106-s*(.042+span*k/4)) for k in range(5)]
                if j:
                    color = PAINT if s == 1 and j in (2, 4) else MILK
                    for k in range(4):
                        quad = [lower[k], lower[k+1], row[k+1], row[k]]
                        m.face(quad, color, texture='canvas')
                        m.face(quad[::-1], color, texture='canvas')
                lower = row
    else:
        m.box((0, .21, -1.015), (.263, .472, .222), INK, .055)
        m.box((0, .405, .199), (.687, .117, .177), PAINT)
        m.box((0, .511, .234), (.679, .176, .036), SKY, rot=(-.34, 0, 0))
        for s in SIDES:
            m.tube((s*.409, .341, -.669), (s*.408, .341, -.364), .054, RED, n=6)
            m.tube((s*.409, .341, -.556), (s*.408, .341, -.479), .057, MILK, n=6)


def ride_car(m):
    # Open cockpit at full scale for the mayor. The seats, axle height
    # and steering wheel match the animated cat's feet and paws.
    loft(m, [(.143, .385, -.728, .728, .077, INK),
             (.226, .453, -.795, .795, .101, SHADE),
             (.416, .458, -.795, .795, .101, PAINT),
             (.473, .409, -.744, .744, .115, PAINT)])
    chassis(m, False, .473, ride=True)
    m.box((0, .477, -.079), (.663, .016, .817), INK)
    m.box((0, .534, -.411), (.675, .173, .119), WOOD, .045, texture='twill')
    m.tube((0, .478, .264), (0, .58, .191), .022, STEEL, n=5)
    m.tube((0, .58, .191), (0, .61, .184), .144, INK)
    for s in SIDES:
        for z, length in ((.527, .392), (-.603, .245)):
            m.box((.097*s, .476, z), (.065, .012, length), MILK)
        m.tube((.324*s, .477, .375), (.461*s, .58, .331), .017, STEEL, n=5)
        m.oval((.461*s, .58, .331), (.078, .051, .043), PAINT, 8, 4)
        stripe(m, .461*s, .377, 0, .04, 1.37, MILK)


def ride_bus(m):
    loft(m, [(.155, .457, -1.087, 1.087, .126, INK),
             (.284, .512, -1.146, 1.146, .134, SHADE),
             (.527, .512, -1.146, 1.146, .134, PAINT),
             (.591, .525, -1.152, 1.152, .141, MILK)])
    loft(m, [(1.356, .536, -1.167, 1.167, .133, MILK),
             (1.395, .536, -1.167, 1.167, .133, MILK),
             (1.487, .459, -1.076, 1.076, .141, MILK)])
    route_one(m, 1.316, 1.149)
    m.box((0, 1.509, -.309), (.653, .051, .806), PAINT)
    for s in SIDES:
        for z in (-1.048, 0, 1.048):
            m.box((s*.464, .978, z), (.079, .796, .091), MILK)
        m.box((0, .219, 1.139*s), (.903, .088, .086), INK)
        m.tube((.346*s, .393, 1.119), (.346*s, .393, 1.168), .079, MILK, n=8)
        m.box((s*.338, .391, -1.151), (.128, .113, .048), RED)
        m.box((0, .658, s*.548-.39), (.622, .224, .123), SHADE, texture='twill')
        stripe(m, s*.514, .432, 0, .047, 2.013, MILK)


def wheel(m, bike=False):
    if bike:
        # A continuous rim with open spokes, rotating about local X.
        n = 16
        rim = [[(x, r*cos(i*tau/n), r*sin(i*tau/n))
                for x, r in ((-.026, .18), (-.026, .215), (0, .224),
                             (.026, .215), (.026, .18))] for i in range(n)]
        for i in range(n):
            for j in range(len(rim[i])):
                m.face([rim[i-1][j-1], rim[i-1][j], rim[i][j], rim[i][j-1]],
                       STEEL if j == 0 else INK)
            if i%2 == 0:
                m.tube((0, 0, 0), (0, .181*cos(i*tau/n), .181*sin(i*tau/n)), .008, STEEL, n=4)
        m.tube((-.073, 0, 0), (.073, 0, 0), .039, INK, n=8)
    else:
        m.tube((-.095, 0, 0), (.095, 0, 0), .177, INK, n=12)
        for s in SIDES:
            hub(m, s*.097, 0, 0, .12, MILK, 12)
            hub(m, s*.099, 0, 0, .064, STEEL)
            for i in range(3):
                hub(m, s*.101, .091*cos(i*tau/3), .091*sin(i*tau/3), .015, INK, 5)


def bicycle(m, crank):
    saddle, stem, hub = (0, .489, -.11), (0, .493, .302), (0, .298, .012)
    m.tube(hub, saddle, .028, PAINT, n=6)
    m.tube(hub, stem, .027, PAINT, n=6)
    m.tube(saddle, stem, .021, PAINT, n=6)
    m.tube(stem, (0, .63, .242), .021, STEEL, n=6)
    m.tube((-.253, .625, .242), (.253, .625, .242), .025, STEEL, n=6)
    m.oval(saddle, (.145, .042, .163), WOOD, 8, 4)
    for s in SIDES:
        x = .051*s
        m.tube((x, .224, -.41), (x, .489, -.11), .015, PAINT, n=5)
        m.tube((x, .224, -.41), (x, .298, .012), .015, PAINT, n=5)
        m.tube((x, .224, .41), (x, .493, .302), .017, PAINT, n=5)
        m.tube((.15*s, .625, .242), (.259*s, .625, .242), .033, WOOD, n=6)
        pin = (.061*s, .08*s, 0)
        crank.tube((0, 0, 0), pin, .016, STEEL, n=5)
        crank.box((.113*s, .08*s, 0), (.102, .042, .066), INK)
    m.tube(stem, (0, .493, .37), .055, MILK, n=8)


def observation(m):
    # An open deck replaces the first carriage when the mayor boards.
    loft(m, [(.102, .907, -1.108, 1.108, .141, INK),
             (.228, .991, -1.169, 1.169, .157, NAVY),
             (.506, .991, -1.169, 1.169, .157, NAVY),
             (.529, .957, -1.141, 1.141, .153, WOOD)])
    m.box((0, .731, 1.072), (1.882, .484, .193), NAVY)
    m.box((0, .956, 1.063), (1.924, .078, .242), MILK)
    m.box((0, .693, 1.178), (.649, .249, .054), GOLD)
    loft(m, [(.525, .955, -1.11, -.612, .137, NAVY),
             (.915, .955, -1.11, -.612, .137, NAVY),
             (1.477, .947, -1.101, -.621, .131, GLASS),
             (1.545, .971, -1.131, -.591, .151, NAVY),
             (1.606, 1.034, -1.192, -.379, .172, MILK),
             (1.671, .954, -1.109, -.465, .165, MILK)], steps=1)
    for s in SIDES:
        x = s*.914
        m.box((x, .907, .21), (.079, .083, 1.646), MILK)
        m.box((x, .587, .21), (.134, .223, 1.648), NAVY)
        m.tube((s*.691, .69, 1.143), (s*.691, .69, 1.227), .106, MILK, n=8)
        for z in (-.71, .71):
            m.tube((s*.768, .158, z), (x, .158, z), .158, INK, n=8)
        for j in range(4):
            m.box((x, .793, j*.438-.47), (.067, .267, .071), NAVY)


def ferry(m):
    # The newcomer stands on the forward deck. Godot turns the ferry
    # relative to its +X route so this hull still points along local +Z.
    loft(m, [(-.175, .548, -.976, 1.018, .22, NAVY),
             (.033, .677, -1.133, 1.167, .302, NAVY),
             (.337, .714, -1.184, 1.189, .368, RED),
             (.479, .755, -1.216, 1.216, .396, MILK)], steps=3)
    loft(m, [(.467, .573, -1.004, .022, .139, GOLD),
             (.817, .573, -1.004, .022, .139, GOLD),
             (1.194, .568, -.999, .017, .137, GLASS),
             (1.327, .573, -1.004, .022, .139, GOLD),
             (1.354, .664, -1.097, .112, .169, MILK),
             (1.452, .626, -1.057, .072, .171, MILK)])
    for s in SIDES:
        m.box((.564*s, 1.003, -.49), (.045, .41, .062), GOLD)
        m.box((0, 1.003, .509*s-.49), (.064, .41, .045), GOLD)
        for z in (.254, .798):
            m.box((.672*s, .601, z), (.043, .261, .043), STEEL)
        m.box((.672*s, .725, .526), (.051, .059, .616), NAVY)
        for z in (-.713, -.355):
            hub(m, .723*s, .189, z, .106, MILK)
            hub(m, .725*s, .189, z, .066, GLASS)
    m.tube((0, 1.438, -.65), (0, 1.824, -.65), .161, INK, n=10)
    m.tube((0, 1.809, -.65), (0, 1.956, -.65), .187, RED, n=10)


def build(kit):
    for name in ('car', 'convertible', 'sport', 'police', 'taxi'):
        glass = kit('vehicle_glass_'+name) if name in ('car', 'sport') else None
        sedan(kit('vehicle_'+name), name, glass)
    for name in ('bus', 'van', 'mail', 'ambulance', 'fire', 'truck', 'cargo', 'empty'):
        glass = kit('vehicle_glass_'+name) if name in ('truck', 'bus') else None
        truck(kit('vehicle_'+name), name, glass)
    train(kit('vehicle_train'), True)
    train(kit('vehicle_coach'), False)
    hull(kit('vehicle_boat'), False)
    hull(kit('vehicle_yacht'), True)
    plane(kit('vehicle_plane'))
    heli(kit('vehicle_heli'))
    rotor(kit('vehicle_rotor'))
    driver(kit('vehicle_driver'))
    ride_car(kit('vehicle_ride_car'))
    ride_bus(kit('vehicle_ride_bus'))
    bicycle(kit('vehicle_ride_bike'), kit('vehicle_crank'))
    wheel(kit('vehicle_wheel'))
    wheel(kit('vehicle_rim'), bike=True)
    observation(kit('vehicle_observation'))
    ferry(kit('vehicle_ferry'))
