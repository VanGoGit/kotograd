"""Badges for the planner, indoor actions and the mayor's menu."""
from math import cos, radians, sin

from hud_kit import ball, box, disk, icon, line, poly, ring

INK = '293057'
MILK = 'fff4da'
GOLD = 'ffc03e'
PINK = 'ff5085'
MINT = '31dec6'
SEA = '148ead'


def build():
    icon('goal')
    poly([(0, 44), (-14, 17), (-44, 12), (-23, -10), (-28, -40),
          (0, -26), (28, -40), (23, -10), (44, 12), (14, 17)], 6, 18, GOLD, 7)
    for x in (-10, 10):
        ball(x, -6, 15, 4, 6, 3, INK)

    icon('clock')
    disk(0, 0, 4, 42, 14, PINK, 6)
    ring(0, 0, 10, 36, 5, 'ff83ab')
    disk(0, 0, 10, 31, 8, MILK, 3)
    line([(0, 20), (0, 0), (15, -9)], 15, 4.5, INK)
    disk(0, 0, 19, 6, 5, PINK, 2)

    icon('catalog')
    box(0, -4, 0, 88, 62, 14, SEA, 6)
    box(0, -8, 1, 21, 64, 13, SEA, 6)
    for side in (-1, 1):
        leaf = [(0, -33), (side*22, -24), (side*39, -26),
                (side*39, 32), (side*22, 36), (0, 29)]
        poly(leaf[::side], 8, 13, MILK if side < 0 else 'ffe0a2', 4)
    for y in (17, 3, -11):
        line([(-29, y), (-12, y-3)], 15, 3, INK)
    poly([(20, 24), (15, 11), (4, 6), (15, 1), (20, -12),
          (25, 1), (36, 6), (25, 11)], 17, 9, PINK, 3)

    icon('rotate')
    arc = [(-5+31*cos(radians(a)), -2+31*sin(radians(a))) for a in range(330, 39, -10)]
    line(arc, 6, 8, MINT)
    poly([(5, 6), (40, 0), (37, 35)], 11, 17, MINT, 5)
    ball(-6, -2, 6, 12, 12, 9, GOLD)

    icon('undo')
    line([(-16, 8), (9, 8), (19, 6), (27, 1), (32, -6), (34, -16), (34, -26)],
         6, 9, GOLD)
    poly([(-44, 8), (-9, -23), (-9, 39)], 8, 19, GOLD, 6)

    icon('confirm')
    disk(0, 0, 2, 42, 13, SEA, 6)
    disk(0, 2, 8, 40, 16, MINT, 7)
    line([(-21, 1), (-7, -13), (21, 17)], 17, 6.5, INK)

    icon('back')
    disk(0, 0, 2, 42, 13, 'c62f63', 6)
    disk(0, 2, 8, 40, 16, PINK, 7)
    for angle, z in [(-45, 17), (45, 17.2)]:
        box(0, 2, z, 56, 13, 12, MILK, 5.9, angle)

    icon('outfit')
    poly([(-16, 38), (-44, 20), (-34, -4), (-23, 1), (-23, -39),
          (23, -39), (23, 1), (34, -4), (44, 20), (16, 38), (0, 28)],
         4, 18, MINT, 6)
    for side in (-1, 1):
        box(side*10, 19, 15, 18, 19, 12, MILK, 5, side*15)
    ball(0, 19, 20, 7, 7, 5, PINK)
    for y in (-3, -21):
        disk(0, y, 14, 4, 5, INK, 2)

    icon('room_menu')
    ring(25, -10, 2, 13, 6, SEA)
    box(-8, -14, 5, 61, 48, 30, MINT, 14)
    box(-8, 6, 12, 65, 12, 19, MILK, 5)
    for x in (-18, 2):
        line([(x, 21), (x-3, 26), (x-3, 30), (x+1, 37)], 8, 4, MILK)
    poly([(-8, -29), (5, -16), (5, -9), (-1, -6), (-8, -11), (-15, -6),
          (-21, -9), (-21, -16)], 21, 7, PINK, 3)

    icon('leave')
    box(-14, 0, 3, 53, 81, 13, GOLD, 6)
    box(-13, -4, 10, 40, 73, 6, INK, 3)
    poly([(-37, -42), (-7, -34), (-7, 34), (-37, 42)], 14, 10, 'ff9559', 4)
    ball(-16, 0, 19, 4, 4, 4, MILK)
    line([(5, 0), (29, 0)], 18, 7, MINT)
    poly([(16, -24), (44, 0), (16, 24)], 19, 15, MINT, 5)

    icon('furnish')
    for side in (-1, 1):
        box(side*28, -27, 1, 11, 20, 12, GOLD, 4)
        box(side*17, 11, 3, 34, 45, 24, 'ff8db3', 11)
    box(0, -15, 13, 77, 24, 21, PINK, 9)
    for side in (-1, 1):
        box(side*34, -8, 16, 20, 35, 22, PINK, 9)

    icon('paw')
    for side in (-1, 1):
        ball(side*12, 27, 7, 10, 14, 9, 'ff8db3', -side*10)
        ball(side*34, 10, 7, 9, 12, 8, 'ff8db3', -side*23)
    poly([(-10, 8), (-30, -18), (-30, -31), (-20, -39), (0, -34),
          (20, -39), (30, -31), (30, -18), (10, 8)], 7, 21, PINK, 9)

    icon('settings')
    for y, x, color in [(26, -15, GOLD), (0, 15, MINT), (-26, -9, PINK)]:
        box(0, y, 2, 84, 11, 11, INK, 5)
        disk(x, y, 10, 13, 14, color, 6)

    icon('hide')
    poly([(-44, 0), (-25, -18), (-10, -25), (10, -25), (25, -18),
          (44, 0), (25, 18), (10, 25), (-10, 25), (-25, 18)], 3, 17, MINT, 7)
    disk(0, 0, 11, 17, 10, INK, 4)
    box(0, 0, 17, 87, 17, 10, MILK, 5, -45)
    box(0, 0, 23, 83, 10, 9, INK, 4, -45)

    icon('help')
    disk(0, 0, 4, 42, 18, GOLD, 8)
    line([(-13, 14), (-10, 20), (-4, 23), (5, 23), (12, 19), (14, 13),
          (12, 7), (0, -2), (0, -6)], 14, 5, INK)
    ball(0, -22, 14, 6, 6, 5, INK)
