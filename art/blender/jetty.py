"""Fisherman's wharf. Chunky enamel sign and a garland of signal flags."""
from math import sin, cos, tau

CREAM = "ffedc5"
CORAL = "dc533e"
GOLD = "ffb638"
JADE = "178783"
INK = "18374a"
BARK = "874635"


def build(kit):
    m = kit("pier")
    for j in range(12):
        m.box((0, .13, (j-5.5)*.242), (2.76, .13, .235),
              ["d18653", "eda763", "ec9454", "e59b5e"][j%4], .014, texture='wood')
    for x in [-1.22, 1.22]:
        m.box((x, .01, 0), (.19, .14, 3.04), BARK)
        for z in [-1.32, 0, 1.32]:
            top = .56 if z else 2.45
            m.tube((x,-.55,z), (x,top,z), .105, BARK, n=8, texture='bark')
            m.tube((x,top-.12,z), (x,top,z), .119, JADE, n=8)
            m.tube((x,top,z), (x,top+.035,z), .1, CREAM, n=8)
            m.tube((x,.36,z), (x,.42,z), .112, GOLD, n=8)
        m.tube((x,.39,-1.32), (x,.39,1.32), .035, CREAM, n=6)
    # A scalloped line between the bollards, visible from both sides.
    for i in range(10):
        x = (i-4.5)*.24
        a, b = 2+.23*(x-.12)**2, 2+.23*(x+.12)**2
        m.tube((x-.12,a,0), (x+.12,b,0), .018, INK, n=5)
        m.prism([(x-.102,a), (x,(a+b)*.5-.27), (x+.102,b)], -.018,.018,
                [CORAL, CREAM, JADE, GOLD][i%4])
    # Small bait stall with a fish-shaped weather vane.
    x = -.45
    m.box((x,.6,-.64), (1.09,.79,.78), JADE, .05, texture='wood')
    for j in range(5):
        m.box((x+(j-2)*.196, .61, -.25), (.045,.66,.033), "50b1a2")
    m.box((x,1.01,-.64), (1.28,.13,.95), CREAM, .03)
    for s in [-1,1]:
        m.tube((x+s*.49,1,-.93),(x+s*.49,1.73,-.93),.04,INK,n=6)
        m.box((x+s*.306,1.63,-.64),(.73,.09,1.12),CORAL,.025,rot=(0,0,-s*.34), texture='tiles')
    m.tube((x,1.74,-1.18),(x,1.74,-.08),.065,GOLD,n=8)
    m.oval((x,1.33,-.55),(.32,.147,.081),GOLD)
    m.prism([(x-.24,1.33),(x-.45,1.46),(x-.45,1.20)],-.58,-.52,CORAL)
    m.oval((x+.21,1.36,-.48),(.037,.037,.023),INK,n=6,rings=3)
    # Life ring and two colourful fish crates.
    for j in range(12):
        a,b = j*tau/12,(j+1)*tau/12
        m.tube((1.18+.27*cos(a),1.22+.27*sin(a),.12),
               (1.18+.27*cos(b),1.22+.27*sin(b),.12), .077,
               CREAM if j%3==0 else CORAL, n=8)
    for x,z in [(.6,-.83),(-.74,.81)]:
        m.box((x,.38,z),(.68,.35,.55),"b76838",.025, texture='wood')
        m.box((x,.508,z),(.72,.06,.58),GOLD)
        for j in [-1,0,1]:
            m.oval((x,.55,z+j*.142),(.262,.103,.071),"a3d8d1",n=8,rings=4)
            m.oval((x+.175,.615,z+j*.142),(.022,.016,.022),INK,n=6,rings=3)
