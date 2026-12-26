"""Public buildings of the bay. Local +Z faces the street, Y is up."""
from math import cos, sin, pi

from houses import (MILK, CREAM, INK, SUN, MELON, CORAL, BRICK, MINT, SEA, DEEP,
                    GLASS, _arch, _door, _fish, _hip, _on_wall, _window)


PEACH, ROSE, BERRY = '#ffae86', '#eb7068', '#bd4151'
POOL, SKY, NAVY = '#43bbb5', '#a8e1e6', '#344674'


def _panel(m, x, y, z, w, h, color, angle=0):
    """Flat inlay on a wall. Local X runs along the wall, Y through its centre."""
    m.face([_on_wall(x+i*w, y+j*h, z, angle) for i, j in
            ((-.5, -.5), (.5, -.5), (.5, .5), (-.5, .5))], color)


def _bay(m, glass, x, y, z, w, h, angle=0, frame=MILK, divisions=2):
    # A single pane number lights the whole room, including the transom.
    _panel(m, x, y, z+.012, w, h, frame, angle)
    _panel(m, x, y, z+.023, w-.09, h-.09, INK, angle)
    _panel(glass, x, y, z+.034, w-.19, h-.19, GLASS, angle)
    for i in range(1, divisions):
        _panel(m, x+(i/divisions-.5)*(w-.15), y, z+.048, .052, h-.14, INK, angle)
    if h > .6:
        _panel(m, x, y+.21*h, z+.052, w-.14, .045, INK, angle)


def _lobby(m, glass, x, z, width, color):
    m.box((x, .88, z+.015), (width+.17, 1.56, .11), color)
    _bay(m, glass, x, .88, z+.07, width, 1.49)
    for s in (-1, 1):
        m.box((x+s*.083, .78, z+.135), (.052, .33, .058), SUN)
    m.box((x, .08, z+.14), (width+.32, .16, .46), CREAM, .038)


def _school(m, glass):
    # Two sunny classroom wings around the school bell.
    z = -.16
    m.box((0, 1.68, z), (5.66, 3.36, 4), MELON, .09, texture='plaster')
    m.box((0, .23, z), (5.77, .46, 4.13), SEA, .065, texture='brick')
    for y in (.49, 1.93, 3.26):
        m.box((0, y, z), (5.85, .105, 4.23), MILK)
    m.box((0, 3.38, z), (6.02, .15, 4.32), BRICK)
    _hip(m, z, 3.44, 3.05, 2.21, 4.16, 1.77, .42, CORAL)
    m.box((0, 4.16, z), (3.68, .12, .95), PEACH, .05)
    for s in (-1, 1):
        for side in (-1, 1):
            m.tube((s*3.03, 3.45, z+side*2.19), (s*1.77, 4.16, z+side*.42),
                   .065, '#fa774d', n=6)
        for y in (1.13, 2.54):
            for x in (1.59, 2.33):
                _bay(m, glass, s*x, y, 1.84, .68, 1.04)
            for x in (.65, 1.95):
                _bay(m, glass, s*x, y, 2.16, 1.1, 1.04, pi)
            for x in (-1.24, 0, 1.24):
                _bay(m, glass, x-s*z, y, 2.83, 1.04, 1.04, s*pi/2)
    # Large coloured pencils turn the porch into a school sign.
    m.box((0, 1.79, 1.85), (2.27, 3.58, 1.28), CREAM, .075, texture='plaster')
    _lobby(m, glass, 0, 2.49, 1.18, DEEP)
    for s, paint in ((-1, POOL), (1, CORAL)):
        x = s*.96
        m.tube((x, .02, 2.55), (x, .34, 2.55), .22, ROSE, n=8)
        m.tube((x, .30, 2.55), (x, .54, 2.55), .23, MILK, n=8)
        m.tube((x, .54, 2.55), (x, 2.67, 2.55), .217, paint, n=8)
        m.tube((x, 2.67, 2.55), (x, 3.03, 2.55), .217, MELON, .079, 8)
        m.tube((x, 3.03, 2.55), (x, 3.23, 2.55), .079, INK, 0, 8)
    m.box((0, 1.75, 2.66), (2.1, .155, .61), SEA, .04)
    m.box((0, 2.35, 2.52), (1.47, .94, .13), SUN, .055)
    _panel(m, 0, 2.35, 2.60, 1.32, .79, DEEP)
    _fish(m, 0, 2.35, 2.66, .96, MILK)
    # Open belfry and clapper. The golden bell reads against the dark recess.
    m.box((0, 3.47, 1.81), (2.49, .19, 1.74), SEA)
    m.box((0, 3.59, 1.81), (2.58, .12, 1.83), MINT)
    m.box((0, 4.19, 1.72), (1.42, 1.23, 1.2), CREAM, texture='plaster')
    m.prism(_arch(0, 3.73, 1.04, 1.04), 2.31, 2.34, DEEP)
    m.box((0, 4.603, 2.334), (.094, .225, .274), BRICK, texture='wood')
    m.tube((0, 4.05, 2.43), (0, 4.54, 2.43), .284, SUN, .157, 10)
    m.tube((0, 3.99, 2.43), (0, 4.10, 2.43), .362, MELON, .28, 10)
    m.oval((0, 3.97, 2.43), (.105, .135, .105), CORAL, 7, 4)
    m.box((0, 4.83, 1.78), (1.73, .13, 1.67), BRICK)
    _hip(m, 1.78, 4.89, .9, .88, 5.29, .23, .21, CORAL)
    m.tube((0, 5.26, 1.78), (0, 5.95, 1.78), .045, DEEP, n=6)
    m.prism([(0, 5.5), (.69, 5.67), (0, 5.91)], 1.75, 1.81, SEA)


def _plus(m, x, y, z, r, color, rot=(0, 0, 0)):
    outline = [(-1, -3), (1, -3), (1, -1), (3, -1), (3, 1), (1, 1),
               (1, 3), (-1, 3), (-1, 1), (-3, 1), (-3, -1), (-1, -1)]
    m.prism([(a*r/3, b*r/3) for a, b in outline], -.04, .11, color,
            center=(x, y, z), rot=rot)


def _hospital(m, glass):
    # Horizontal wards, a glazed stairwell and an ambulance canopy.
    m.box((0, 2.95, -.22), (5.64, 5.9, 4.15), MILK, .20, texture='plaster')
    m.box((0, .18, -.22), (5.74, .36, 4.25), DEEP, .09, texture='brick')
    for y in (1.96, 3.31, 4.66, 6.01):
        m.box((0, y-.075, -.22), (5.91, .21, 4.42), POOL, .07)
        m.box((0, y+.04, -.22), (5.98, .115, 4.47), MINT)
    for y in (1.04, 2.59, 3.94, 5.29):
        for s in (-1, 1):
            _bay(m, glass, s*1.96, y, 1.855, 1.31, .87, frame=SEA, divisions=3)
            for x in (.64, 1.97):
                _bay(m, glass, s*x, y, 2.295, 1.25, .87, pi, SEA)
            for x in (-1.27, 0, 1.27):
                _bay(m, glass, x+s*.22, y, 2.82, 1.18, .87, s*pi/2, SEA)
    m.box((0, 3.36, 1.51), (2.41, 6.72, 1.26), SEA, .144, texture='brick')
    m.box((0, 3.33, 2.14), (1.91, 6.66, .26), MINT, .1)
    for y in (2.78, 3.99):
        _bay(m, glass, 0, y, 2.27, 1.67, 1.13, frame=DEEP, divisions=3)
    _lobby(m, glass, 0, 2.27, 1.6, DEEP)
    m.box((0, 1.8, 2.49), (3.07, .23, 1.18), ROSE, .105)
    m.box((0, 1.96, 2.49), (3.16, .15, 1.26), MILK, .065)
    for x in (-1.32, 1.32):
        m.tube((x, 0, 2.83), (x, 1.75, 2.83), .089, SEA, n=8)
    # Two signs. The second lies flat on the roof for the top-down camera.
    m.tube((0, 5.69, 2.16), (0, 5.69, 2.36), 1.119, DEEP, n=16)
    m.tube((0, 5.69, 2.32), (0, 5.69, 2.42), 1.015, MILK, n=16)
    _plus(m, 0, 5.69, 2.44, .776, CORAL)
    m.box((0, 6.15, -.64), (3.46, .22, 2.47), MILK, .09)
    _plus(m, 0, 6.26, -.64, 1.015, CORAL, (-pi/2, 0, 0))
    for s in (-1, 1):
        for z in (-1.37, -.23):
            m.box((s*2.27, 6.19, z), (.79, .37, .88), SKY, .065)
            m.tube((s*2.27, 6.36, z), (s*2.27, 6.41, z), .277, DEEP, n=8)
            m.box((s*2.27, 6.42, z), (.45, .05, .084), MINT, rot=(0, .6, 0))


def _hotel(m, glass):
    # Coral balconies wrap the ivory wings of a seaside Art Deco hotel.
    m.box((0, 3.86, -.28), (5.46, 7.72, 3.84), CREAM, .13, texture='plaster')
    m.box((0, .19, -.28), (5.55, .38, 3.94), SEA, .06, texture='brick')
    for i in range(5):
        y = 1.95+1.165*i
        m.box((0, y, -.21), (5.86, .16, 4.33), PEACH, .07)
        m.box((0, y-.075, -.21), (5.72, .07, 4.2), BERRY)
        for s in (-1, 1):
            _bay(m, glass, s*1.875, y+.565, 1.64, 1.42, 1.012, frame=SEA, divisions=3)
            _bay(m, glass, s*1.87, y+.565, 2.2, 1.43, .91, pi)
            for x in (-.69, .69):
                _bay(m, glass, x+s*.28, y+.565, 2.73, .98, .91, s*pi/2)
            _bay(m, glass, s*.6, y+.565, 2.2, .92, .91, pi)
            # Solid rails with a contrasting brass lip.
            m.box((s*1.907, y+.201, 1.864), (1.705, .294, .115), ROSE)
            m.box((s*1.907, y+.36, 1.864), (1.72, .067, .136), MILK)
            m.box((s*2.706, y+.201, 1.674), (.103, .294, .28), ROSE)
    m.box((0, 7.83, -.28), (5.83, .28, 4.21), ROSE, .10)
    m.box((0, 7.968, -.28), (5.93, .12, 4.29), PEACH, .055)
    m.box((0, 4.239, .62), (2.24, 8.478, 3.32), MILK, .13, texture='plaster')
    m.box((0, 4.53, .88), (1.686, 9.06, 3.06), ROSE, .09, texture='plaster')
    m.box((0, 4.65, 1.02), (1.091, 9.3, 2.92), CREAM, .065)
    for y in (2.54, 3.705, 4.87, 6.035):
        _bay(m, glass, 0, y, 2.48, .92, 1.036, frame=SEA, divisions=2)
    for s in (-1, 1):
        x = s*.71
        m.box((x, 5.464, 2.4), (.098, 6.774, .189), SUN)
        _window(m, glass, s*1.914, .53, 1.64, 1.04, 1.225)
        _bay(m, glass, s*1.32, 1.044, 2.2, 2.18, 1.125, pi, SEA, 4)
        _bay(m, glass, s*.28, 1.044, 2.73, 2.77, 1.125, s*pi/2, SEA, 4)
    _lobby(m, glass, 0, 2.48, 1.387, SEA)
    m.box((0, 1.76, 2.53), (2.16, .218, 1.131), SEA, .09)
    m.box((0, 1.934, 2.53), (2.22, .143, 1.183), MINT, .06)
    # The hotel crest is a setting sun, reflected in the bay.
    m.tube((0, 7.804, 2.27), (0, 7.804, 2.562), 1.16, SUN, n=20)
    m.tube((0, 7.804, 2.55), (0, 7.804, 2.61), 1.065, DEEP, n=20)
    m.tube((0, 7.748, 2.603), (0, 7.748, 2.669), .502, MELON, n=16)
    for i in range(-3, 4):
        a = i*pi/7
        m.box((-.74*sin(a), 7.748+.74*cos(a), 2.648), (.077, .274, .062), SUN, rot=(0, 0, a))
    for i, width in enumerate((1.79, 1.51, 1.087)):
        m.box((0, 7.56-i*.195, 2.69), (width, .132, .09), (MINT, POOL, SEA)[i])


def _cinema(m, glass):
    # A midnight-blue picture palace with a marquee of carnival lights.
    m.box((0, 1.48, -.21), (2.68, 2.96, 2.26), NAVY, .12, texture='brick')
    m.box((0, .13, -.21), (2.77, .26, 2.35), INK, .054, texture='brick')
    m.box((0, 2.971, -.21), (2.856, .195, 2.42), BERRY, .088)
    m.box((0, 3.08, -.21), (2.9, .092, 2.46), SUN)
    _lobby(m, glass, 0, .92, 1.29, BERRY)
    for s in (-1, 1):
        x = s*1.061
        m.box((x, 1.69, .925), (.36, 3.38, .24), ROSE, .08)
        m.box((x, 1.767, 1.057), (.122, 3.255, .088), MELON)
        _bay(m, glass, s*.64, 1.28, 1.34, .77, 1.54, pi)
        # Painted film strips on the side walls.
        angle = s*pi/2
        _panel(m, s*.21, 1.45, 1.355, 1.88, 1.31, INK, angle)
        for i in (-1, 0, 1):
            _panel(glass, s*.21+.599*i, 1.45, 1.375, .5, .864, GLASS, angle)
        for i in range(-4, 5):
            for y in (.924, 1.976):
                _panel(m, s*.21+.188*i, y, 1.373, .101, .088, MILK, angle)
    m.box((0, 2.056, 1.116), (2.91, .753, .821), CORAL, .094)
    _panel(m, 0, 2.056, 1.539, 2.565, .565, INK)
    for y in (1.846, 2.266):
        for i in range(-5, 6):
            m.face([(.225*i+.052*cos(t*pi/3), y+.052*sin(t*pi/3), 1.55)
                    for t in range(6)], MILK)
    for x in (-.684, 0, .684):
        star = []
        for i in range(10):
            r = .203 if i % 2 == 0 else .094
            star.append((x-r*sin(i*pi/5), 2.056+r*cos(i*pi/5)))
        m.prism(star, 1.54, 1.584, SUN)
    # A striped popcorn carton seen in the round from the neighbouring streets.
    z = .233
    m.tube((0, 3.11, z), (0, 4.164, z), .436, MILK, .645, 16)
    for i in range(8):
        a = i*pi/4
        m.face([(r*cos(a+b), y, z-r*sin(a+b)) for b, r, y in (
            (0, .449, 3.11), (pi/8, .449, 3.11),
            (pi/8, .658, 4.164), (0, .658, 4.164))], CORAL)
    m.tube((0, 4.07, z), (0, 4.187, z), .695, SUN, n=16)
    for i in range(7):
        a = i*2*pi/7
        m.oval((.416*cos(a), 4.244+.077*(i % 3), z+.416*sin(a)),
               (.267, .272, .29), (MILK, CREAM, MELON)[i % 3], 7, 4)
    m.oval((0, 4.461, z), (.39, .361, .36), CREAM, 8, 4)


def _library(m, glass):
    # A tiny reading room under a very big book.
    m.box((0, 1.285, -.151), (2.626, 2.57, 2.21), MINT, .094, texture='plaster')
    m.box((0, .194, -.151), (2.748, .388, 2.34), SEA, .077, texture='brick')
    m.box((0, 2.456, -.151), (2.815, .202, 2.4), CREAM, .081)
    m.box((0, 2.59, -.063), (2.929, .143, 2.762), DEEP)
    _door(m, glass, 0, .155, .954, BRICK)
    for s in (-1, 1):
        _window(m, glass, s*.807, .593, .954, .557, 1.474)
        _window(m, glass, s*.6, .593, 1.256, .832, 1.474, pi)
        for x in (-.469, .469):
            _window(m, glass, x+s*.151, .593, 1.313, .762, 1.474, s*pi/2)
        m.tube((s*1.207, .109, 1.148), (s*1.207, 2.452, 1.148), .115, MILK, n=8)
        for y in (.127, 2.363):
            m.box((s*1.207, y, 1.148), (.343, .251, .343), MELON)
    m.box((0, 2.535, 1.06), (2.819, .187, .505), CREAM)
    m.tube((0, 1.962, .94), (0, 1.962, 1.062), .325, DEEP, n=10)
    _fish(m, 0, 1.962, 1.137, .491, SUN)
    for s in (-1, 1):
        m.prism([(0, 2.552), (1.52*s, 2.868), (1.52*s, 3.03), (0, 2.696)],
                -1.51, 1.394, BRICK)
        page = [(0, 2.668), (1.396, 2.965), (1.396, 3.325), (.991, 3.351),
                (.661, 3.312), (.319, 3.211), (0, 3.012)]
        m.prism([(s*x, y) for x, y in page], -1.432, 1.302, MILK)
        for y in (2.783, 2.897):
            m.prism([(0, y), (s*1.344, y+.288), (s*1.344, y+.314), (0, y+.026)],
                    1.296, 1.314, MELON)
    m.box((.799, 3.331, -.034), (.28, .067, 2.888), CORAL, rot=(0, 0, .119))
    m.prism([(.66, 3.35), (.94, 3.388), (.94, 2.437), (.8, 2.569), (.66, 2.437)],
            1.357, 1.444, CORAL)


def _station(m, glass):
    # Union Station. A shaded platform, tall fanlights and a tiled clock tower.
    m.box((0, 1.64, -.32), (5.66, 3.28, 4.32), CREAM, .112, texture='plaster')
    m.box((0, .299, -.32), (5.77, .598, 4.427), BRICK, .056, texture='brick')
    m.box((0, 3.26, -.32), (5.89, .188, 4.55), SUN)
    m.box((0, 3.382, -.32), (6.005, .125, 4.66), BRICK)
    _hip(m, -.32, 3.436, 3.044, 2.38, 4.282, 1.85, .266, CORAL)
    m.box((0, 4.285, -.32), (3.848, .13, .647), BRICK, .052)
    for s in (-1, 1):
        for x in (1.413, 2.298):
            _window(m, glass, x*s, .674, 1.84, .721, 2.346, frame='#f6bd76')
        for x in (.626, 1.927):
            _bay(m, glass, x*s, 1.846, 2.48, 1.102, 2.197, pi, BRICK)
        _window(m, glass, .32*s, .724, 2.83, 1.677, 2.362, s*pi/2, '#f6bd76')
        for x in (-1.382, 1.382):
            _bay(m, glass, .32*s+x, 1.661, 2.83, .822, 1.845, s*pi/2, BRICK)
        for x in (1.032, 2.726):
            m.box((s*x, .979, 2.719), (.113, 1.958, .113), DEEP, texture='wood')
            m.box((s*x, .234, 2.719), (.216, .468, .216), MELON)
    m.box((0, .049, 2.285), (6.053, .098, 1.541), MILK)
    m.box((0, 1.974, 2.363), (5.998, .144, 1.292), SEA, rot=(.13, 0, 0))
    m.box((0, 1.899, 2.98), (6.021, .162, .153), MINT)
    _lobby(m, glass, 0, 1.84, 1.692, DEEP)
    # Train pictogram above the platform.
    m.box((0, 2.611, 1.871), (1.636, 1.007, .112), BRICK, .045)
    m.box((0, 2.685, 1.955), (.761, .679, .12), MILK, .059)
    _panel(m, 0, 2.776, 2.034, .581, .263, DEEP)
    for s in (-1, 1):
        m.tube((s*.206, 2.491, 2.01), (s*.206, 2.491, 2.04), .079, SUN, n=7)
        m.box((s*.231, 2.294, 1.994), (.097, .243, .055), MILK, rot=(0, 0, s*.6))

    x, y, z = -1.27, 5.23, .486
    m.box((x, 4.807, z), (1.903, 2.812, 1.903), MILK, .077, texture='plaster')
    m.box((x, 4.315, z), (1.957, .133, 1.957), MELON)
    m.box((x, 6.162, z), (2.071, .182, 2.071), SEA)
    m.box((x, 6.317, z), (2.186, .138, 2.186), BRICK)
    corners = [(x+dx, 6.376, z+dz) for dx, dz in
               ((-1.11, 1.11), (1.11, 1.11), (1.11, -1.11), (-1.11, -1.11))]
    for i in range(4):
        m.face([corners[i-1], corners[i], (x, 7.112, z)], CORAL, texture='tiles')
    m.oval((x, 7.098, z), (.131, .131, .131), SUN, 8, 4)
    for s in (-1, 1):
        _bay(m, glass, -s*z, 5.221, .952+s*x, 1.134, 1.435, s*pi/2, SEA, 3)
    m.tube((x, y, 1.41), (x, y, 1.517), .817, INK, n=16)
    m.tube((x, y, 1.5), (x, y, 1.549), .741, MELON, n=16)
    m.tube((x, y, 1.53), (x, y, 1.565), .661, MILK, n=16)
    for i in range(12):
        a = i*pi/6
        _panel(m, x-.561*sin(a), y+.561*cos(a), 1.579, .078, .078, INK)
    # The hands share a pivot with the station clock in terrain_square.gdshader.
    for key, a, length in ((71, 1.03, .366), (72, -.94, .512)):
        start = len(m.vertices)
        m.box((x-length*.44*sin(a), y+length*.44*cos(a), 1.601),
              (.084, length, .057), INK, rot=(0, 0, a))
        m.tag(start, key)
    m.tube((x, y, 1.61), (x, y, 1.672), .096, CORAL, n=8)


def _lifeguard(m, glass):
    # A beach lookout on stilts. The ladder fits between the front rails.
    for s in (-1, 1):
        for z in (-1, .78):
            m.box((s*.913, .636, z), (.184, 1.272, .184), DEEP, texture='wood')
        m.box((s*.913, 1.04, -.04), (.133, .228, 2.519), DEEP, texture='wood')
        m.box((s*.866, 1.503, 1.168), (.881, .097, .097), MILK)
        for x in (.487, 1.207):
            m.box((s*x, 1.406, 1.168), (.092, .496, .092), SEA)
        m.box((s*.366, .628, 1.206), (.099, 1.3, .119), CREAM, rot=(-.37, 0, 0))
    for i in range(5):
        m.box((0, .205+i*.223, 1.369-i*.086), (.74, .068, .155), MELON, texture='wood')
    m.box((0, 1.149, -.067), (2.799, .172, 2.747), PEACH, .052, texture='boards')
    m.box((0, 2.067, -.327), (2.088, 1.667, 1.783), MILK, .086, texture='boards')
    m.box((0, 1.485, -.327), (2.106, .255, 1.815), CORAL)
    for s in (-1, 1):
        _bay(m, glass, s*.327, 2.31, 1.044, 1.53, .881, s*pi/2, SEA)
        _bay(m, glass, s*.646, 2.31, .565, .521, .881, frame=SEA, divisions=1)
    _bay(m, glass, 0, 2.31, 1.219, 1.747, .881, pi, SEA, 3)
    m.box((0, 1.986, .586), (.669, 1.506, .102), POOL, texture='wood')
    _bay(m, glass, 0, 2.31, .644, .578, .881, frame=SEA, divisions=1)
    m.tube((.204, 1.745, .634), (.204, 1.745, .738), .052, SUN, n=7)
    m.box((0, 2.914, -.256), (2.555, .161, 2.366), BRICK)
    _hip(m, -.256, 2.987, 1.307, 1.217, 3.384, .604, .599, CORAL)
    m.box((0, 3.391, -.256), (1.265, .104, 1.259), MILK)
    m.tube((-.467, 3.414, -.336), (-.467, 4.282, -.336), .048, DEEP, n=6)
    m.prism([(-.466, 3.737), (.491, 3.996), (-.466, 4.235)], -.372, -.299, CORAL)
    # Striped life ring on the porch, hollow in the middle.
    for i in range(16):
        a, b = (i-.5)*pi/8, (i+.5)*pi/8
        m.prism([(.874-r*sin(t), 1.626+r*cos(t)) for r, t in
                 ((.357, a), (.357, b), (.196, b), (.196, a))],
                1.203, 1.331, MILK if i % 4 == 0 else CORAL)


def _post(m, glass):
    # Blue-and-ivory post office, with the wings of the express mail service.
    m.box((0, 1.315, -.19), (2.619, 2.63, 2.156), MILK, .076, texture='plaster')
    m.box((0, .194, -.19), (2.731, .388, 2.239), NAVY, texture='brick')
    m.box((0, 2.577, -.19), (2.783, .133, 2.327), NAVY)
    _hip(m, -.19, 2.637, 1.454, 1.228, 3.283, .936, .556, '#536bad')
    m.box((0, 3.303, -.19), (1.939, .127, 1.161), NAVY, .051)
    for s in (-1, 1):
        _bay(m, glass, s*.642, 1.386, 1.268, 1.039, 1.572, pi, NAVY)
        _bay(m, glass, s*.19, 1.386, 1.31, 1.656, 1.572, s*pi/2, NAVY, 3)
        _bay(m, glass, s*.91, 1.074, .888, .547, 1.138, frame=NAVY, divisions=1)
    _lobby(m, glass, 0, .888, 1.014, NAVY)
    m.box((0, 1.794, 1.081), (2.768, .184, .65), NAVY)
    for i in range(-5, 6):
        m.box((.245*i, 1.778, 1.415), (.245, .148, .048), MILK if i%2 else ROSE)
    for s in (-1, 1):
        for i in range(3):
            x = s*(1.404-i*.128)
            y = 2.637-i*.203
            m.prism([(s*.597, y-.103), (x-s*.079, y-.103), (x, y+.061),
                     (s*.597, y+.061)], .923, 1.103, SUN)
    m.box((0, 2.434, .937), (1.478, 1.012, .289), NAVY, .089)
    _panel(m, 0, 2.434, 1.1, 1.299, .847, CREAM)
    m.prism([(-.655, 2.865), (.655, 2.865), (0, 2.234)], 1.091, 1.122, '#536bad')
    m.prism([(-.619, 2.858), (.619, 2.858), (0, 2.351)], 1.11, 1.143, MILK)
    m.tube((0, 2.375, 1.123), (0, 2.375, 1.193), .138, CORAL, n=8)
    m.box((.961, .365, 1.225), (.506, .73, .518), CORAL, .047)
    m.prism(_arch(.961, .566, .569, .389), .942, 1.507, ROSE)
    _panel(m, .961, .713, 1.52, .396, .094, INK)
    _panel(m, .961, .399, 1.496, .235, .153, MILK)


def _police(m, glass):
    # A two-storey precinct under a pair of police beacons.
    blue = '#536bad'
    m.box((0, 1.659, -.138), (2.665, 3.318, 2.317), MILK, .125, texture='plaster')
    m.box((0, .262, -.138), (2.735, .524, 2.387), NAVY, .062, texture='brick')
    m.box((0, 1.805, -.138), (2.779, .168, 2.427), blue, .056)
    m.box((0, 3.318, -.138), (2.925, .218, 2.562), NAVY, .096)
    m.box((0, 3.468, -.138), (2.808, .142, 2.493), blue)
    for y in (1.134, 2.526):
        for s in (-1, 1):
            _bay(m, glass, s*.621, y, 1.297, 1.099, .998, pi, NAVY, 3)
            for x in (-.516, .516):
                _bay(m, glass, x+s*.138, y, 1.333, .888, .998, s*pi/2, NAVY)
            _bay(m, glass, s*.912, y, 1.021, .557, .998, frame=NAVY, divisions=1)
    _lobby(m, glass, 0, 1.021, 1.035, NAVY)
    m.box((0, 1.824, 1.196), (1.602, .185, .673), NAVY, .074)
    m.box((0, 1.951, 1.196), (1.687, .096, .701), MELON)
    # A gold star on an enamel shield, with two cat ears above the badge.
    shield = [(-.606, 2.592), (-.711, 3.312), (-.354, 3.136), (0, 3.371),
              (.354, 3.136), (.711, 3.312), (.606, 2.592), (.438, 2.351),
              (0, 2.116), (-.438, 2.351)]
    m.prism(shield, .987, 1.207, SUN, .032)
    m.prism([(.874*x, 2.79+.86*(y-2.79)) for x, y in shield], 1.175, 1.232, NAVY)
    m.prism([(-r*sin(i*pi/5), 2.754+r*cos(i*pi/5))
             for i, r in enumerate([.476, .224]*5)], 1.227, 1.303, MELON)
    m.tube((0, 2.749, 1.297), (0, 2.749, 1.329), .113, SUN, n=8)
    m.box((0, 3.623, .244), (1.992, .207, .867), INK, .078)
    for s, color in ((-1, CORAL), (1, '#3a9ae3')):
        x = s*.534
        m.tube((x, 3.699, .244), (x, 3.785, .244), .412, MILK, n=12)
        m.tube((x, 3.767, .244), (x, 4.141, .244), .366, color, .308, 12)
        m.tube((x, 4.141, .244), (x, 4.232, .244), .308, color, .194, 12)
    # Short-wave aerial.
    m.box((-.894, 3.645, -.924), (.464, .234, .445), INK)
    m.tube((-.894, 3.713, -.924), (-.894, 4.91, -.924), .046, NAVY, n=6)
    m.oval((-.894, 4.932, -.924), (.091, .091, .091), CORAL, 7, 4)
    for y in (4.257, 4.577):
        m.box((-.894, y, -.924), (.637, .064, .052), MILK)


def _fire(m, glass):
    # Brick engine house. Sectional doors are tall enough to admit the tender.
    m.box((0, 1.357, -.117), (2.709, 2.714, 2.327), CORAL, .082, texture='brick')
    m.box((0, .163, -.117), (2.817, .326, 2.407), BRICK, .056, texture='brick')
    m.box((0, 2.639, -.117), (2.852, .173, 2.465), MELON)
    m.box((0, 2.788, -.117), (2.968, .186, 2.583), INK, .069)
    m.box((0, 2.896, -.117), (2.845, .103, 2.451), BRICK)
    for s in (-1, 1):
        _window(m, glass, s*.624, .626, 1.281, .909, 1.652, pi)
        for x in (-.529, .529):
            _bay(m, glass, x+s*.117, 1.435, 1.355, .844, 1.558, s*pi/2)
    m.box((0, 1.022, 1.077), (2.362, 2.044, .202), MILK, .053)
    _panel(m, 0, .946, 1.191, 2.108, 1.892, INK)
    for i in range(6):
        m.box((0, .181+.304*i, 1.212), (1.961, .274, .065), BERRY, texture='wood')
    for x in (-.639, 0, .639):
        _bay(m, glass, x, 1.232, 1.251, .567, .421, frame=INK, divisions=1)
    m.box((0, 2.068, 1.143), (2.583, .166, .491), INK, .061)
    for i in range(-4, 5):
        m.box((i*.25, 2.061, 1.398), (.158, .124, .041), SUN, rot=(0, 0, .341))
    # Enamel flame on the parapet.
    m.tube((.482, 2.772, .933), (.482, 2.772, 1.223), .675, MELON, n=16)
    m.tube((.482, 2.772, 1.21), (.482, 2.772, 1.259), .575, BRICK, n=16)
    flame = [(-.296, -.231), (-.328, .092), (-.181, -.022), (-.079, .164),
             (-.094, .481), (.111, .279), (.172, .043), (.316, .195),
             (.342, -.134), (.209, -.332), (.04, -.421), (-.134, -.378)]
    m.prism([(.482+x, 2.781+y) for x, y in flame], 1.24, 1.314, SUN)
    m.prism([(.482+.509*x, 2.599+.581*y) for x, y in flame], 1.302, 1.342, MILK)
    # Watchtower, ladder and fire bell.
    x, z = -.642, -.486
    m.box((x, 3.658, z), (1.311, 1.566, 1.418), BRICK, .055, texture='brick')
    for s in (-1, 1):
        _bay(m, glass, -s*z, 3.836, .656+s*x, .874, .887, s*pi/2)
    m.prism(_arch(x, 3.291, .945, .961), .218, .278, INK)
    m.box((x, 4.081, .304), (.088, .183, .216), MELON, texture='wood')
    m.tube((x, 3.513, .367), (x, 4.028, .367), .244, SUN, .132, 8)
    m.tube((x, 3.477, .367), (x, 3.589, .367), .301, MELON, .234, 8)
    m.oval((x, 3.437, .367), (.091, .102, .091), CORAL, 6, 4)
    m.box((x, 4.463, z), (1.519, .146, 1.584), MELON)
    m.box((x, 4.595, z), (1.638, .16, 1.663), INK, .067)
    for s in (-1, 1):
        m.box((x+s*.231, 2.45, -1.398), (.062, 4.514, .094), INK)
        for y in (.481, 2.459, 4.184):
            m.box((x+s*.231, y, -1.285), (.076, .081, .254), INK)
    for i in range(13):
        m.box((x, .41+.339*i, -1.389), (.446, .054, .069), MELON)


def build(kit):
    for name, make in (('school', _school), ('hospital', _hospital), ('hotel', _hotel),
                       ('cinema', _cinema), ('library', _library), ('station', _station),
                       ('lifeguard', _lifeguard), ('post', _post), ('police', _police),
                       ('fire', _fire)):
        make(kit(name), kit(name+'_glass'))
