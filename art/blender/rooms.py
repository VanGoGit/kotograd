"""Shared dollhouse joinery, inset floors and picture planes. Units in metres."""
from furnish import (box, dot, DYE, LIGHT, GRAIN, PANEL, HONEY, CREAM, WOOD,
                     WALNUT, MINT, INK, SIDES)

PAPER, TILE, PLANK, MAT, GLASS = 1, 4, 11, 12, 14
BRASS, LEMON = 'e89a43', 'ffdf8a'


def shell(m):
    # Recessed plinth with a fine two-colour line around the exposed edge.
    box(m, (0, -.289, 0), (9.31, .362, 6.62), WALNUT, .075, GRAIN)
    box(m, (0, -.138, 0), (9.412, .115, 6.717), BRASS, .024)
    box(m, (0, -.058, 0), (9.44, .111, 6.76), WOOD, .018, GRAIN)
    box(m, (0, -.225, 3.314), (9.08, .023, .017), BRASS)
    box(m, (0, 1.66, -3.22), (9.35, 3.32, .19), CREAM, finish=PAPER)
    box(m, (0, .56, -3.093), (9.13, 1.12, .093), DYE, finish=PANEL)
    # Back rail, crown and picture ledge.
    for y, h, z, depth, color in [(3.295, .168, -3.156, .398, WOOD),
                                  (3.185, .052, -3.121, .221, LEMON),
                                  (3.133, .058, -3.127, .188, DYE),
                                  (1.094, .107, -3.089, .232, BRASS),
                                  (1.021, .049, -3.094, .176, LIGHT),
                                  (.1, .151, -3.075, .185, WALNUT)]:
        box(m, (0, y, z), (9.32, h, depth), color)
    for s in SIDES:
        x = s*4.55
        box(m, (x, .388, 0), (.2, .776, 6.62), DYE, finish=PANEL)
        box(m, (x, .77, 0), (.24, .061, 6.62), LEMON)
        box(m, (x, .835, 0), (.288, .08, 6.62), WOOD, .019, GRAIN)
        box(m, (x, .111, 0), (.24, .175, 6.62), WALNUT)
        for z, h in ((-3.08, 3.38), (0., .912), (3.17, .912)):
            box(m, (x, h/2, z), (.298, h, .302), WALNUT, finish=GRAIN)
            box(m, (x, h-.14, z), (.314, .043, .319), LIGHT)
            box(m, (x, h-.044, z), (.328, .093, .34), WOOD)
            box(m, (x, h+.026, z), (.356, .075, .361), HONEY, .021)
            box(m, (x, h+.07, z), (.23, .017, .24), LEMON)
            if z >= 0:
                dot(m, x, h-.27, z+.15, .043, LEMON, .012, 8)
            else:
                box(m, (x, 1.64, z+.154), (.11, 2.91, .017), WOOD, finish=GRAIN)
        for k in (-1, 1):
            box(m, (x-.104*s, .44, k*1.556), (.018, .41, 2.6), LIGHT, finish=PANEL)
            box(m, (x-.118*s, .437, k*1.556), (.014, .34, 2.52), DYE, finish=PANEL)
    # Fish or star pattern on the woven doormat uses the existing print sheet.
    box(m, (0, .027, 2.733), (1.78, .019, .875), WALNUT)
    box(m, (0, .037, 2.733), (1.73, .013, .828), DYE, finish=MAT)
    for s in SIDES:
        for x, width in ((.706, .064), (.786, .018)):
            box(m, (x*s, .044, 2.733), (width, .004, .815), LEMON)
        for i in range(6):
            box(m, (s*.89, .026, 2.422+i*.127), (.087, .01, .068), CREAM)


def top(m, x, z, w, d, y, color, finish=0):
    a, b = w/2, d/2
    m.face([(x-a,y,z-b), (x-a,y,z+b), (x+a,y,z+b), (x+a,y,z-b)], color)
    if finish:
        m.tag(len(m.colors)-4, finish)


def parquet(m):
    # Omit the invisible sides. The solid plinth is visible in the joints.
    colors = ('cd784c', 'e49b63', 'ecab71', 'd98352', 'e8965c', 'e99f69')
    for row in range(15):
        z = (row-7)*.44
        x = -4.5
        col = 0
        while x < 4.49:
            d = min(4.5-x, .98+(row*3%5)*.371 if not col else 2.83)
            tint = colors[(row*7+col*2+row//3) % len(colors)]
            top(m, x+d*.5, z, d-.011, .431, .02, tint, PLANK)
            top(m, x+d*.5, z-.207, d-.019, .014, .021, 'f8bf82')
            x += d
            col += 1
    for s in SIDES:
        box(m, (s*4.303, .015, 0), (.222, .023, 6.61), WOOD, finish=GRAIN)
        top(m, s*4.218, 0, .027, 6.597, .028, HONEY)
    box(m, (0, .015, 3.238), (8.408, .023, .162), WOOD, finish=GRAIN)
    top(m, 0, 3.183, 8.407, .026, .028, HONEY)


def ceramic(m):
    top(m, 0, 0, 9.02, 6.611, .014, 'e2c197')
    for i in range(15):
        for j in range(11):
            x, z = (i-7)*.6, (j-5)*.6
            rim = i in (0,14) or j in (0,10)
            main, alt = ('249990','70c9b0') if rim else ('fff1cb','9bdec5')
            top(m, x,z,.584,.584,.02, main if (i+j)%2 else alt,TILE)
            if rim:
                for r, color, y in ((.104, LEMON, .022), (.057, '238981', .023)):
                    m.face([(x-r,y,z),(x,y,z+r),(x+r,y,z),(x,y,z-r)], color)
    for s in SIDES:
        top(m, s*3.911, 0, .031, 5.41, .024, HONEY)
        top(m, 0, s*2.71, 7.84, .031, .024, HONEY)


def dancefloor(m):
    # Small luminous tiles recessed in brass and navy frames.
    box(m, (0, .027, .49), (4.181, .021, 2.462), HONEY)
    box(m, (0, .037, .49), (4.106, .012, 2.384), INK)
    for i in range(7):
        for j in range(4):
            col = ('53e9bc', '9764de', 'fd6280', 'ffd064', '489ac9')[(i+2*j)%5]
            x, z = (i-3)*.58,-.38+j*.58
            top(m, x,z,.546,.546,.045,col,GLASS)
            top(m, x,z-.224,.444,.025,.048,'ffe5b6')


def build(kit):
    for draw in (shell, parquet, ceramic, dancefloor):
        draw(kit('room_'+draw.__name__))
    # Red and green hold the UV corners of the five illustrations.
    for f in range(6,11):
        m = kit('room_print_'+str(f))
        m.face([(-.5,-.5,0),(.5,-.5,0),(.5,.5,0),(-.5,.5,0)], CREAM)
        m.colors = [(0,1,0,f/255), (1,1,0,f/255), (1,0,0,f/255), (0,0,0,f/255)]
    top(kit('room_backdrop'),0,0,1,1,0,'26465e')
