"""Murlibu street tools and room tabs, in atlas order."""
from math import cos, radians, sin

from hud_kit import ball, box, disk, icon, line, poly


INK, MILK, GOLD = '293057', 'fff4da', 'ffc03e'
CORAL, PINK, MINT, SEA, WOOD = 'ff7851', 'ff5085', '31dec6', '148ead', 'e48a44'


def _paving(parquet=False):
    # Project the paving grid onto a diamond, showing the tile edges below.
    def slab(u, v, w, h, color):
        points = [(u, v), (u+w, v), (u+w, v+h), (u, v+h)]
        poly([(22*(x-y), 15*(x+y-2)+6) for x, y in points], 12, 12, color, 3)

    poly([(-44, 5), (-44, -7), (0, -37), (44, -7), (44, 5), (0, 35)],
         4, 9, 'a7503a' if parquet else PINK, 2)
    if parquet:
        slab(0, 0, 2, 2/3, WOOD)
        slab(0, 2/3, 1, 2/3, 'ffe19d')
        slab(1, 2/3, 1, 2/3, GOLD)
        slab(0, 4/3, 2, 2/3, 'ffb967')
    else:
        for u in range(2):
            for v in range(2):
                slab(u, v, 1, 1, 'ffbd82' if u == v else 'ffe2bc')


def build():
    icon('house')
    box(0, -10, 4, 67, 53, 16, 'ffce71', 7)
    box(0, -33, 12, 70, 9, 9, MILK, 4)
    for s in (-1, 1):
        x = 26*s
        poly([(x-14, 14), (x+14, 14), (x+8*s, 41)], 6, 14, PINK, 4)
        box(21*s, -11, 13, 10, 16, 8, INK, 4)
    poly([(-43, 4), (-37, -5), (0, 17), (37, -5), (43, 4), (0, 37)],
         14, 14, CORAL, 4)
    disk(0, -18, 13.5, 11, 10, SEA, 3)
    box(0, -27, 14, 22, 21, 10, SEA, 3)
    disk(5, -24, 20, 2.8, 3, GOLD)

    icon('road')
    poly([(-43, -36), (43, -36), (19, 36), (-19, 36)], 3, 13, MILK, 4)
    poly([(-35, -35), (35, -35), (14, 35), (-14, 35)], 11, 9, INK, 3)
    for s in (-1, 1):
        line([(s*29, -30), (s*10, 29)], 16, 2.5, GOLD)
    box(0, -16, 16, 9, 23, 5, MILK)
    box(0, 15, 16, 7, 17, 5, MILK)

    icon('path')
    _paving()

    icon('palm')
    line([(-18, -35), (-5, -23), (2, -6), (4, 17)], 6, 8, WOOD)
    ball(-18, -35, 7, 16, 6, 7, GOLD)
    for s in (-1, 1):
        ball(17*s, 27, 8, 23, 10, 8, MINT, 33*s)
        ball(21*s, 15, 13, 22, 10, 9, '20c09c', -17*s)
        ball(15*s, 4, 16, 21, 9, 8, MINT, -48*s)
        ball(6*s, 11, 22, 7, 7, 6, GOLD)

    icon('bench')
    for x in (-27, 27):
        box(x, -6, 4, 10, 62, 12, SEA, 4)
    box(0, 26, 12, 75, 15, 14, 'ffae58', 5)
    box(0, 9, 12, 75, 15, 14, WOOD, 5)
    box(0, -13, 15, 86, 17, 19, 'ffce71', 7)

    icon('flowers')
    line([(0, -35), (0, 10)], 3, 5, SEA)
    for s in (-1, 1):
        ball(16*s, -30, 7, 20, 9, 8, MINT, 26*s)
    for angle in range(18, 360, 72):
        a = radians(angle)
        ball(18*cos(a), 10+18*sin(a), 12, 16, 13, 10, PINK, angle)
    ball(0, 10, 21, 13, 13, 8, GOLD)

    icon('bulldoze')
    line([(-19, -19), (23, 23)], 6, 6, WOOD)
    line([(12, 20), (20, 37), (37, 20), (20, 12), (12, 20)], 12, 6, PINK)
    poly([(-41, -41), (-10, -36), (4, -23), (-23, 4), (-36, -10)], 11, 13, MINT, 4)
    line([(-24, -24), (-10, -10)], 17, 4, SEA)

    icon('kitchen')
    for x in (-20, 20):
        line([(x, 17), (x-3, 24), (x+2, 32), (x, 39)], 7, 3.5, MILK)
    box(0, -10, 4, 87, 13, 12, GOLD, 5)
    box(0, -17, 9, 63, 39, 24, MINT, 11)
    box(0, 21, 9, 20, 14, 15, GOLD, 6)
    ball(0, 5, 11, 34, 13, 12, PINK)
    box(0, 3, 19, 71, 9, 10, CORAL, 4)

    icon('bath')
    line([(-30, 1), (-30, 26), (-23, 33), (-15, 33), (-10, 25)], 5, 4, GOLD)
    for x in (-21, 21):
        box(x, -32, 7, 11, 16, 11, GOLD, 5)
    for x, y, r in [(-20, 6, 12), (0, 11, 15), (19, 6, 12), (23, 32, 8)]:
        ball(x, y, 11, r, r, r, MILK if y < 28 else MINT)
    box(0, -14, 12, 70, 34, 23, '43b7eb', 11)
    box(0, -2, 20, 82, 13, 15, MINT, 6)

    icon('wc')
    poly([(-39, 0), (39, 0), (32, 37), (13, 21), (-13, 21), (-32, 37)], 5, 14, PINK, 4)
    ball(0, 4, 12, 35, 11, 8, 'ffe09d')
    poly([(-39, 4), (-30, -35), (30, -35), (39, 4)], 16, 14, 'ff90af', 5)
    box(0, 1, 20, 80, 10, 10, PINK, 4)
    for x in (-14, 14):
        line([(x-6, -17), (x, -11), (x+6, -17)], 23, 2.6, INK)
    ball(0, -22, 23, 5, 4, 3, INK)

    icon('edit')
    line([(19, 22), (36, 22), (36, -1), (0, -9), (0, -23)], 6, 4, MILK)
    box(-8, 22, 10, 65, 33, 28, PINK, 10)
    line([(-26, 13), (-26, -6)], 11, 5, PINK)
    box(0, -27, 10, 19, 31, 17, GOLD, 8)

    icon('wall')
    box(-6, 4, 5, 61, 70, 12, 'ff84ad', 5)
    poly([(-6, 32), (-12, 18), (-25, 12), (-12, 6), (-6, -8), (0, 6),
          (13, 12), (0, 18)], 13, 8, MILK, 2)
    box(-2, -25, 13, 71, 24, 23, GOLD, 10)
    ball(29, -25, 15, 10, 12, 11, 'ffe39c')
    ball(30, -25, 23, 5, 7, 4, WOOD)

    icon('floor')
    _paving(parquet=True)
