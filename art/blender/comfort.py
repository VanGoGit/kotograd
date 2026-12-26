"""Small-room furniture. Shared enamel bowl for a bath, a sink and a litter tray."""
from math import cos, sin, pi
from furnish import (box, disk, dot, DYE, LIGHT, CREAM, CORAL, ROSE, SIDES,
                     INK, NAVY, HONEY, PALE, TEAL, MINT, WHITE, WALNUT)


def basin(m):
    # Each ring has a different corner radius. The two inner colours are
    # replaced independently to suggest water, porcelain or warm sand.
    def ring(x, y, z, r):
        return [(sx*(x-r)+r*cos(a), y, sz*(z-r)+r*sin(a))
                for i, (sx, sz) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1)))
                for a in (i*pi/2, i*pi/2+pi/4, (i+1)*pi/2)]

    last = ring(.82, .016, .52, .22)
    m.face(last, DYE)
    for x, y, z, radius, c in [(.89, .09, .59, .25, DYE),
                               (.97, .46, .67, .27, DYE),
                               (1, .49, .7, .28, LIGHT),
                               (1, .548, .7, .28, LIGHT),
                               (.963, .58, .663, .25, CREAM),
                               (.862, .58, .562, .22, CREAM),
                               (.83, .535, .53, .2, WHITE),
                               (.78, .356, .48, .18, '57b3bf')]:
        row = ring(x, y, z, radius)
        for i in range(len(row)):
            m.face([last[i-1], row[i-1], row[i], last[i]], c)
        last = row
    m.face(last[::-1], '85dfeb')


def tap(m):
    # Brass crook with an enamel spout. Its base sits just behind the bowl.
    path = [(0, 0, 0), (0, .36, 0), (0, .43, .068), (0, .43, .29), (0, .343, .29)]
    for a, b in zip(path, path[1:]):
        m.tube(a, b, .036, HONEY, n=6)
    disk(m, 0, .34, .29, .046, .051, CREAM, n=6)
    for s in SIDES:
        disk(m, s*.151, 0, 0, .059, .095, ROSE if s < 0 else PALE, n=6)


def duck(m):
    m.oval((0, .05, 0), (.19, .121, .137), HONEY, 9, 4)
    m.oval((.095, .178, 0), (.122, .125, .115), 'ffdb46', 9, 4)
    m.oval((-.042, .072, .101), (.097, .063, .056), 'ffec81', 7, 3, (0, 0, -.2))
    m.prism([(.148, .169), (.147, .116), (.279, .137), (.279, .158)], -.06, .06, CORAL)
    m.prism([(-.149, .048), (-.088, .09), (-.228, .175)], -.051, .051, HONEY)
    for s in SIDES:
        m.oval((.148, .202, .088*s), (.023,)*3, INK, 5, 3)


def kitten(m):
    # Little ears behind the rim, a sleepy face on the front of the tray.
    for s in SIDES:
        ear = [(.365*s, .47), (.887*s, .48), (.805*s, .914), (.742*s, .925)]
        m.prism(ear, -.59, -.489, DYE, .019)
        m.face([(.532*s, .557, -.464), (.787*s, .557, -.464),
                (.75*s, .833, -.464)][::s], CORAL)
        for sign in SIDES:
            box(m, (s*(.282+sign*.046), .29, .65), (.128, .039, .035),
                INK, rot=(0, 0, -s*sign*.47))
        for j in SIDES:
            box(m, (s*.558, .232+j*.047, .645), (.199, .023, .063),
                CREAM, rot=(0, 0, s*j*.154))
        box(m, (.059*s, .179, .623), (.134, .028, .048), INK, rot=(0, 0, .29*s))
    m.prism([(-.077, .251), (.077, .251), (0, .168)], .602, .665, 'bd4661')


def stove(m):
    box(m, (0, .445, 0), (1.22, .85, .92), DYE, .045)
    box(m, (0, .878, 0), (1.24, .056, .954), NAVY)
    box(m, (0, .382, .465), (1.03, .514, .051), CREAM)
    box(m, (0, .346, .493), (.891, .35, .012), '385570')
    for s in SIDES:
        box(m, (s*.245, .347, .504), (.059, .271, .011), PALE, rot=(0, 0, -.43))
        disk(m, s*.302, .906, 0, .254, .019, INK)
        disk(m, s*.302, .926, 0, .195, .009, '748197')
        dot(m, s*.449, .745, .46, .067, CREAM, .062, 7)
    box(m, (0, .612, .537), (.91, .062, .08), HONEY)
    box(m, (0, .753, .464), (.29, .109, .014), NAVY)
    for i in range(3):
        box(m, ((i-1)*.063, .754, .475), (.031, .056, .01), MINT)


def fridge(m):
    box(m, (0, .973, -.083), (1.146, 1.892, .809), DYE, .067)
    for y, h in ((.644, 1.167), (1.586, .65)):
        box(m, (0, y, .348), (1.148, h, .226), LIGHT, .072)
        box(m, (-.449, y+.14 if y < 1 else y, .493), (.059, h*.46, .103), HONEY)
    # The grocery list has just one entry, a fish.
    box(m, (.125, 1.004, .476), (.406, .409, .012), CREAM, rot=(0, 0, -.16))
    m.prism([(-.03, 1.054), (.07, 1.003), (-.03, .946)], .486, .494, TEAL)
    m.prism([(.035, 1.006), (.149, .934), (.277, .97), (.178, 1.046)], .486, .494, TEAL)
    dot(m, .153, 1.166, .481, .053, ROSE, .037, 7)
    dot(m, -.111, 1.568, .459, .089, HONEY, .043, 6)
    box(m, (.318, 1.641, .477), (.145, .145, .036), ROSE, rot=(0, 0, .41))


def build(kit):
    for draw in (basin, tap, duck, kitten, stove, fridge):
        draw(kit('room_' + draw.__name__))
    # Shared joinery for shelves, drawer fronts, towels and the little scoop.
    box(kit('room_board'), (0, 0, 0), (1, 1, 1), DYE, .093)
    disk(kit('room_round'), 0, 0, 0, .5, 1, DYE, n=12)
