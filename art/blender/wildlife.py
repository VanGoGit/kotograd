"""Small moving silhouettes for the waterfront. +Z points along the beak.

Wing and streamer IDs live in Paint.a. flight.gdshader folds the wing at
the shoulder and the wrist, so the geometry stays shared by the flock.
"""
from math import cos, sin, tau
from vehicles import lens

CLOUD, MILK, PEARL, SLATE, INK = 'fff9e8', 'fffef8', 'c1d4df', '6a8cac', '342d48'
GOLD, MANGO, RED = 'ffbd40', 'ed8630', 'ed6743'


def gull(m):
    m.oval((0, -.006, .002), (.096, .095, .217), CLOUD, 10, 5, (-.1, 0, 0))
    m.oval((0, .024, -.03), (.093, .077, .188), PEARL, 8, 4)
    m.oval((0, .067, .163), (.089, .096, .097), MILK, 10, 5)
    # A two-colour bill, slightly hooked at the tip.
    m.tube((0, .058, .226), (0, .055, .315), .038, GOLD, .019, 7)
    m.tube((0, .055, .311), (0, .037, .335), .020, MANGO, .005, 6)
    m.tube((0, .041, .234), (0, .035, .304), .020, RED, .008, 6)
    for s in (-1, 1):
        m.oval((s*.063, .083, .217), (.025, .03, .019), INK, 7, 4)
        m.oval((s*.072, .093, .232), (.008, .009, .008), MILK, 5, 2)
        m.oval((s*.079, .049, .196), (.009, .012, .023), 'ff9e7d', 6, 2)
        m.tube((s*.034, -.04, -.115), (s*.052, -.066, -.217), .012, MANGO, .018, 5)
        m.prism([(.005, 0), (.157, .035), (.164, -.054), (.082, -.073), (0, -.026)],
                -.009, .009, MILK, center=(0, .009, -.141), rot=(1.68, -.94*s+1.57, 0))
        start = len(m.colors)
        # Leading edge, raised fold, trailing feathers. The outer primaries
        # sweep back, with white tips on a dark blue band.
        sections = [(.052, .044, .111, -.095), (.173, .094, .105, -.092),
                    (.303, .098, .059, -.081), (.410, .063, .032, -.081),
                    (.486, .045, -.016, -.092), (.586, .055, -.118, -.121)]
        def pt(i, f, height=0.):
            x, y, a, b = sections[i]
            return (s*x, y+height, a+(b-a)*f)
        for i in range(len(sections)-1):
            shade = (PEARL, PEARL, '9eb9cb', SLATE, INK)[i]
            m.face([pt(i, 0), pt(i+1, 0), pt(i+1, .44, .012), pt(i, .44, .012)],
                   CLOUD if i < 3 else shade)
            m.face([pt(i, .44, .012), pt(i+1, .44, .012), pt(i+1, 1), pt(i, 1)],
                   shade if i < 4 else '30415f')
            if i < 4:
                x, y, z = pt(i, 1.)
                m.face([pt(i, 1.), pt(i+1, 1.), (x+s*.083, y-.014, z-.034)], shade)
        for x, y, z in ((.524, .053, -.08), (.473, .051, -.066)):
            m.oval((s*x, y, z), (.012, .009, .013), MILK, 5, 2)
        m.tag(start, 1)


def butterfly(m):
    m.oval((0, 0, -.008), (.016, .018, .086), INK, 6, 4)
    m.oval((0, .008, .068), (.024, .023, .021), INK, 6, 3)
    for s in (-1, 1):
        m.tube((s*.007, .01, .068), (s*.041, .06, .105), .0036, INK, n=4)
        m.oval((s*.041, .06, .105), (.006, .006, .006), INK, 4, 2)
        start = len(m.colors)
        for j, profile in enumerate((
            [(.004, .022), (.052, .083), (.149, .124), (.191, .117), (.189, .058),
             (.164, .014), (.108, -.004), (.042, -.017)],
            [(.009, -.011), (.106, -.001), (.141, -.047), (.137, -.088), (.102, -.112),
             (.064, -.106), (.034, -.076)])):
            # An inset colour field, with a vein left between the two lobes.
            center = (.104, .049) if j == 0 else (.078, -.051)
            def wing_pt(x, z, t):
                u = center[0] + (x-center[0])*t
                v = center[1] + (z-center[1])*t
                return (u*s, u*.14+j*.001, v)
            outer = [wing_pt(*p, 1.) for p in profile]
            inner = [wing_pt(*p, .76) for p in profile]
            for i, p in enumerate(outer):
                m.face([outer[i-1], p, inner[i], inner[i-1]], '483452')
            m.face(inner, 'fff7d1' if j == 0 else 'ffd79e')
        for x, z, r in ((.151, .077, .019), (.114, .073, .009), (.103, -.064, .014)):
            m.oval((s*x, .14*x, z), (r, .005, r), MILK, 6, 2)
        m.tag(start, 2)


def balloon(m):
    # The envelope tapers into the tied neck. Tint only the envelope.
    profile = [(-.205, .025), (-.148, .107), (-.05, .178), (.053, .202),
               (.134, .188), (.203, .144), (.252, .083), (.269, .001)]
    n = 12
    verts = [(r*cos(i*tau/n), h, -r*sin(i*tau/n)) for h, r in profile for i in range(n)]
    faces = [list(range(n-1, -1, -1)), list(range(len(verts)-n, len(verts)))]
    for j in range(len(profile)-1):
        for i in range(n):
            a, b = j*n+i, j*n+(i+1)%n
            faces.append((a, b, b+n, a+n))
    m._add(verts, faces, 'ffffff')
    m.tube((0, -.238, 0), (0, -.195, 0), .044, 'dfb9ce', .014, n=7)
    start = len(m.colors)
    m.oval((-.09, .169, .131), (.035, .063, .015), MILK, 8, 4, (-.56, -.54, -.37))
    m.oval((-.146, .092, .139), (.013, .018, .013), MILK, 6, 2)
    m.tag(start, 3)
    start = len(m.colors)
    p = (0, -.203, 0)
    for i in range(6):
        end = (.021*sin((i+1)*1.37), -.25-.054*i, 0)
        m.tube(p, end, .006, '7b4e56', n=4)
        p = end
    m.tag(start, 4)


def lamps(kit):
    # The lamp pair has the same local centres on the front and back.
    pair = kit('out_headlights')
    for s in (-1, 1):
        x = .29*s
        lens(pair, (x, 0, 0), (.151, .091, .009), 'ffffff')
        for face in (-1, 1):
            pair.box((x, .018, face*.006), (.106, .016, .003), 'ffffff')
            pair.tag(len(pair.colors)-8, 5)
    lamp = kit('out_beacon')
    lamp.box((0, -.414, 0), (1.016, .175, .985), '6b6177', .077)
    lamp.box((0, .012, 0), (.992, .902, 1), 'ffffff', .202)
    start = len(lamp.colors)
    lamp.box((0, .085, 0), (.995, .159, 1.01), 'ffffff', .068)
    lamp.tag(start, 5)


def spotlight(m):
    """Open cone, pivot halfway above the cinema. Fade into the night sky."""
    for i in range(12):
        a = i*tau/12
        b = (i+1)*tau/12
        def point(t, u):
            radius = .173 + (2.872-.173)*u
            return (radius*cos(t), 32*u-16, -radius*sin(t))
        m.face([point(a,0),point(b,0),point(b,1),point(a,1)],'ffffff')
        m.tag(len(m.colors)-2, 1)


def build(kit):
    gull(kit('out_gull'))
    butterfly(kit('out_butterfly'))
    balloon(kit('out_balloon'))
    lamps(kit)
    spotlight(kit('out_spotlight'))
    # Waterline footprint for the two diverging foam crests. The pigment
    # and phase live in wake.gdshader, independent of the boat's roll.
    kit('out_wake').face([(-.64, 0, -.18), (.64, 0, -.18),
                          (1.84, 0, -3.76), (-1.84, 0, -3.76)], 'f4fff1')
