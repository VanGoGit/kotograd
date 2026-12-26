"""Persik, city resources and travel souvenirs for the waterfront."""
from hud_kit import ball, box, disk, icon, line, poly, ring

INK, MILK, GOLD = '262042', 'fff3d9', 'ffb12f'
PINK, MINT, SEA = 'ff4276', '31dec6', '128aa8'


def cat(mayor):
    coat = 'ff942b' if mayor else MILK
    for s in (-1, 1):
        poly([(s*9, 20), (s*37, 43), (s*39, 0)], 1, 19, coat, 5)
        poly([(s*20, 19), (s*32, 32), (s*35, 5)], 9, 7, 'ff6372', 2)
    if mayor:
        for s in (-1, 1):
            box(13*s, -32, 7, 22, 18, 12, PINK, 5, s*15)
        ball(0, -32, 14, 8, 8, 6, GOLD)
    ball(0, 0, 5, 40, 30, 18, coat)
    if mayor:
        for x in (-11, 0, 11):
            ball(x, 20, 18, 3.6, 9 if x else 11, 2.8, 'c74420', x)
    else:
        ball(-19, 16, 13, 16, 12, 6, 'ff9936', 24)
        ball(23, 14, 12, 13, 12, 6, '584776')
    for s in (-1, 1):
        ball(s*8, -14, 19, 13, 9, 5, 'fff9ed')
        ball(s*25, -9, 18, 6, 3.5, 2, 'ff6f77')
        if mayor:
            line([(s*10, 0), (s*13, 4), (s*16, 5), (s*19, 4), (s*22, 0)], 22, 2.8, INK)
        else:
            ball(s*16, 1, 21, 5, 7, 3, INK)
            ball(s*16-1, 4, 24, 1.8, 1.8, 1, MILK)
        for y in (-7, -13):
            line([(29*s, y), (43*s, y+(-4 if y < -8 else 3))], 18, 1.6, INK)
    ball(0, -10, 24, 5, 3.8, 3, '572242')


def build():
    icon('mayor')
    cat(True)

    icon('coin')
    disk(0, -2, 1, 42, 16, 'ef7320', 6)
    disk(0, 2, 7, 42, 15, GOLD, 6)
    ring(0, 2, 14, 35, 5, 'ffe377')
    poly([(0, 29), (9, 11), (27, 2), (9, -7), (0, -25), (-9, -7),
          (-27, 2), (-9, 11)], 16, 10, 'fff3ac', 4)

    icon('fish')
    poly([(11, 0), (42, 26), (39, 0), (42, -26)], 2, 14, MINT, 5)
    ball(-4, 17, 1, 16, 14, 7, SEA, -28)
    ball(-8, 0, 7, 35, 25, 16, MINT)
    ball(3, -7, 21, 12, 7, 4, SEA, -26)
    ball(-22, 3, 21, 7.5, 8, 4, INK)
    ball(-24, 6, 25, 2.8, 2.8, 2, MILK)

    icon('cat')
    cat(False)

    icon('job')
    box(0, 27, 0, 38, 27, 12, GOLD, 6)
    box(0, 25, 6, 23, 14, 8, INK, 3)
    box(0, -7, 6, 86, 62, 22, '8060d6', 10)
    box(0, 8, 13, 86, 34, 20, 'b398ff', 9)
    box(0, -7, 23, 21, 22, 10, GOLD, 4)

    icon('heart')
    poly([(0, 23), (-12, 34), (-29, 34), (-43, 21), (-43, 3), (-35, -10),
          (0, -42), (35, -10), (43, 3), (43, 21), (29, 34), (12, 34)],
         4, 24, PINK, 11)
    ball(-22, 17, 16, 9, 4, 2, 'ffd5c1', 38)

    icon('build')
    # Hard hat with two ear pockets.
    for s in (-1, 1):
        poly([(s*8, 16), (s*34, 40), (s*36, 1)], 3, 16, 'ff8a27', 5)
        poly([(s*19, 15), (s*30, 27), (s*32, 10)], 12, 6, PINK, 2)
    ball(0, -6, 7, 37, 34, 18, GOLD)
    box(0, 6, 21, 14, 50, 14, 'ffe066', 6)
    box(0, -21, 22, 88, 17, 20, 'ff9816', 8)
    disk(0, -9, 31, 14, 7, MILK, 3)
    box(0, -9, 36, 6, 19, 5, SEA)
    box(0, -9, 36.2, 19, 6, 5, SEA)

    icon('map')
    for i, shade in enumerate((MINT, SEA, MINT)):
        x = i*28-42
        y = 11 if i == 1 else 0
        poly([(x, y-39), (x+28, -28-y), (x+28, 17-y), (x, y+6)], 3, 12, shade, 3)
    poly([(-20, 14), (0, -20), (20, 14)], 13, 12, PINK, 3)
    disk(0, 20, 14, 23, 15, PINK, 6)
    disk(0, 20, 22, 10, 6, MILK, 2)

    icon('rides')
    box(2, 12, 4, 58, 42, 20, 'ff7365', 10)
    box(1, 12, 12, 45, 28, 13, '97f4f3', 6)
    box(1, 12, 18, 6, 30, 7, INK, 3)
    box(0, -9, 13, 88, 36, 21, PINK, 10)
    box(-35, -5, 24, 12, 10, 8, GOLD, 3)
    for x in (-24, 24):
        disk(x, -24, 21, 15, 13, INK, 5)
        disk(x, -24, 28, 7, 6, MILK, 2)

    icon('guide')
    box(0, -1, 2, 11, 85, 10, 'f99b50', 4)
    for y, s, shade in [(17, 1, MINT), (-13, -1, GOLD)]:
        poly([(-35*s, y-13), (28*s, y-13), (44*s, y),
              (28*s, y+13), (-35*s, y+13)], 12, 13, shade, 5)
        line([(-20*s, y), (15*s, y)], 19, 3, MILK)

    icon('maps')
    disk(-18, 16, 1, 21, 10, 'ff795b', 4)
    ball(0, -24, 1, 45, 15, 8, SEA)
    ball(0, -18, 9, 35, 14, 8, 'ffcd63')
    line([(-6, -13), (2, -2), (8, 8), (10, 21)], 15, 6, 'bc6037')
    for s in (-1, 1):
        ball(10+s*13, 30, 18, 19, 8, 6, MINT, 30*s)
        ball(10+s*14, 15, 21, 21, 9, 7, '1bd1a2', -27*s)
    ball(10, 15, 26, 7, 7, 5, GOLD)

    icon('music')
    line([(-28, 17), (25, 41)], 0, 3.5, 'f5c2ff')
    box(0, -7, 4, 86, 61, 22, 'ff7062', 10)
    disk(-14, -7, 16, 23, 8, MILK, 4)
    disk(-14, -7, 21, 18, 9, INK, 4)
    ball(-14, -7, 26, 9, 9, 6, PINK)
    box(23, 3, 17, 21, 11, 9, GOLD, 4)
    box(23, -15, 17, 21, 8, 9, INK, 3)
