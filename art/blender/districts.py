"""The outer districts of Kotograd. A plot is 3.2 m square, street at +Z.

Each address owns its silhouette and one optional set of numbered window panes.
Recesses, lettering and shop emblems use planar inlays to keep the models light.
"""
from math import cos, sin, pi, tau

from houses import (MILK, CREAM, INK, SUN, MELON, CORAL, BRICK, MINT, SEA, DEEP,
                    LEAF, LIME, SOIL, GLASS, _hip, _door, _fish)
from landmarks import _panel, _bay, _lobby, PEACH, POOL, SKY, NAVY

PINK, BERRY, PURPLE, LILAC = 'ff94b1', 'c93661', '67519e', 'bcb1ef'
BLUE, DENIM, STEEL, SLATE = '3b89bb', '304f78', '9dbac9', '526477'
FOAM, WOOD, WATER, RUST = 'd8f6df', 'cf8652', '48d5dd', 'ac503e'
SIDES = (-1, 1)


def _badge(m, x, y, z, r, color, sides=12, ry=None):
    m.face([(x+r*cos(tau*i/sides), y+(ry or r)*sin(tau*i/sides), z)
            for i in range(sides)], color)


def _stripe(m, x, y, z, w, d, color):
    m.face([(x+i*w, y, z+j*d) for i, j in
            ((-.5, .5), (.5, .5), (.5, -.5), (-.5, -.5))], color)


def _bed(m, x, y, z, w):
    m.box((x, y, z), (w, .2, .26), WOOD, texture='wood')
    m.box((x, y+.14, z), (w+.06, .15, .29), LEAF, texture='petals')
    for s in (-1, 0, 1):
        m.oval((x+s*w*.32, y+.23, z+.04), (.11, .13, .11), SUN if s else PINK, 5, 2)


def _flag(m, x, y, z, color):
    m.tube((x, y, z), (x, y+1.02, z), .035, INK, n=5)
    m.prism([(x, y+.48), (x+.67, y+.74), (x, y+.98)], z-.026, z+.026, color, texture='canvas')


def _canopy(m, x, y, z, w, color, stripes=7):
    for i in range(stripes):
        tint = color if i % 2 == 0 else MILK
        a = x + w*((i+.5)/stripes-.5)
        m.box((a, y, z+.235), (w/stripes, .105, .58), tint,
              rot=(.51, 0, 0), texture='canvas')
        _panel(m, a, y-.169, z+.504, w/stripes, .147, tint)


def _shell(m, w, h, d, z, wall, trim, finish='plaster'):
    m.box((0, h/2, z), (w, h, d), wall, .07, texture=finish)
    m.box((0, .144, z), (w+.06, .288, d+.06), trim, texture='brick')
    m.box((0, h-.022, z), (w+.204, .164, d+.204), trim)
    m.box((0, h+.062, z), (w+.24, .074, d+.24), MILK, texture='stone')


def _sides(m, g, w, z, row, h, pane, frame=MILK):
    # The side windows follow the centre of the building, even with a front yard.
    for s in SIDES:
        _bay(m, g, -s*z, row, w/2, pane, h, s*pi/2, frame, 2)


def _front(m, g, w, z, row, h, count, pane, frame=MILK, divisions=2):
    for i in range(count):
        _bay(m, g, ((i+.5)/count-.5)*w, row, z, pane, h, 0, frame, divisions)


def _emblem(m, symbol, x, y, z, r, trim):
    """Individual illustrated signs. Coordinates below are relative to the badge."""
    m.box((x,y-.22*r,z-.243),(.42*r,.51*r,.414),trim)
    m.tube((x, y, z-.12), (x, y, z), r, trim, n=14)
    _badge(m, x, y, z+.007, r*.898, CREAM)
    _badge(m, x, y, z+.014, r*.808, INK if trim != INK else DEEP)
    layer = 2

    def shape(col, *xy):
        nonlocal layer
        layer += 1
        pts = [(x+u*r, y+v*r, z+.007*layer) for u, v in xy]
        if sum(a[0]*b[1]-b[0]*a[1] for a, b in zip(pts, pts[1:]+pts[:1])) < 0:
            pts.reverse()
        m.face(pts, col)

    def bar(a, b, w, h, col=MILK):
        shape(col, (a-w/2, b-h/2), (a+w/2, b-h/2), (a+w/2, b+h/2), (a-w/2, b+h/2))

    def dot(u, v, radius, col, ry=None):
        nonlocal layer
        layer += 1
        _badge(m, x+u*r, y+v*r, z+.007*layer, r*radius, col, 10, r*(ry or radius))

    def slash(a, b, c, d, col, width=.065):
        length = ((c-a)**2+(d-b)**2)**.5
        i, j = width*(d-b)/length, width*(a-c)/length
        shape(col, (a+i,b+j), (c+i,d+j), (c-i,d-j), (a-i,b-j))

    if symbol in ('techstore', 'itoffice', 'tvcenter', 'adagency', 'studio'):
        bar(0, .03, 1.05, .72)
        bar(0, .03, .91, .59, BLUE)
        if symbol in ('tvcenter', 'studio', 'adagency'):
            shape(SUN, (-.17,-.21), (.23,.02), (-.17,.25))
            for s in SIDES:
                slash(0,.37,s*.23,.57,MILK,.04)
        else:
            bar(0, -.45, .5, .105)
            slash(-.23,-.13,.14,.22,FOAM)
    elif symbol in ('bookstore', 'newspaper', 'university', 'coworking'):
        for s in SIDES:
            shape(MILK, (0,-.44), (s*.53,-.25), (s*.53,.43), (0,.26))
            for i in range(3):
                slash(s*.08, .11-.16*i, s*.43, .22-.16*i, CORAL if i==0 else BLUE,.03)
    elif symbol in ('boutique','clothing'):
        shape(PINK, (-.29,.49), (-.12,.49), (0,.28), (.12,.49), (.29,.49),
              (.19,.07), (.49,-.41), (0,-.52), (-.49,-.41), (-.19,.07))
        bar(0, .04, .48, .105, SUN)
    elif symbol in ('petshop','groomer','vet','zoo'):
        dot(0,-.23,.359, PINK if symbol=='groomer' else MELON,.268)
        for u,v in ((-.45,.11),(-.17,.38),(.17,.38),(.45,.11)):
            dot(u,v,.134,MILK,.164)
        if symbol=='vet':
            bar(0,-.23,.3,.091,CORAL)
            bar(0,-.23,.09,.3,CORAL)
    elif symbol=='spa':
        for i,col in enumerate((STEEL,SKY,MILK)):
            dot(0,-.331+i*.304,.551-i*.117,col,.159)
    elif symbol=='yoga':
        dot(0,0,.353,SUN)
        for j in range(8):
            u,v = cos(j*pi/4),sin(j*pi/4)
            slash(.453*u,.453*v,.642*u,.642*v,MELON,.049)
    elif symbol=='florist':
        for j in range(6):
            dot(.32*cos(j*pi/3), .32*sin(j*pi/3), .235, PINK if j%2 else MILK)
        dot(0,0,.224,SUN)
    elif symbol in ('pharmacy','dentist','lab'):
        if symbol=='lab':
            shape(MILK,(-.17,.45),(.17,.45),(.17,.12),(.48,-.4),(-.48,-.4),(-.17,.12))
            shape(POOL,(-.36,-.32),(.36,-.32),(.15,-.02),(-.15,-.02))
            bar(0,.45,.5,.1)
        elif symbol=='dentist':
            shape(MILK,(-.43,.2),(-.31,-.49),(-.18,-.54),(0,-.13),(.18,-.54),(.31,-.49),(.43,.2),(.27,.44),(0,.39),(-.27,.44))
        else:
            bar(0,0,1.04,.34,CORAL)
            bar(0,0,.34,1.04,CORAL)
    elif symbol=='pizzeria':
        shape(MELON,(-.57,.29),(-.15,-.6),(.55,.28),(0,.5))
        slash(-.56,.34,0,.48,WOOD,.08)
        slash(0,.48,.54,.29,WOOD,.08)
        for u,v in ((-.29,.17),(.17,.18),(-.11,-.16)):
            dot(u,v,.104,CORAL)
    elif symbol in ('icecream','juicebar','boba'):
        if symbol=='icecream':
            shape(MELON,(-.33,.12),(0,-.66),(.33,.12))
            dot(0,.206,.32,PINK)
            dot(.12,.527,.116,CORAL)
        else:
            slash(.07,.01,.37,.57,CORAL)
            shape(PINK if symbol=='boba' else SUN,(-.37,.28),(-.26,-.5),(.26,-.5),(.37,.28))
            bar(0,.26,.88,.14)
            for u,v in ((-.13,-.34),(.13,-.26),(-.07,-.12)):
                dot(u,v,.074,INK if symbol=='boba' else CREAM)
    elif symbol=='donut':
        dot(0,0,.55,WOOD)
        dot(0,.043,.48,PINK)
        dot(0,0,.19,INK)
        for i in range(5):
            dot(.33*cos(tau*i/5),.33*sin(tau*i/5),.048, MILK)
    elif symbol=='burger':
        dot(0,0,.547,MELON,.436)
        bar(0,-.07,1.17,.226,RUST)
        bar(0,.087,1.09,.106,LIME)
        for i in (-1,0,1):
            dot(.227*i,.279,.043,MILK)
    elif symbol in ('supermarket','mall','market','gasstation'):
        if symbol=='gasstation':
            bar(-.08,0,.53,.9,CORAL)
            bar(-.08,.177,.383,.292)
            bar(0,-.46,.86,.12)
            slash(.18,.08,.42,-.22,MILK)
            slash(.42,-.23,.42,.25,MILK)
        else:
            shape(SUN,(-.5,-.4),(.5,-.4),(.405,.211),(-.405,.211))
            for s in SIDES:
                slash(s*.25,.17,s*.11,.48,MILK)
            bar(0,.46,.263,.102)
    elif symbol in ('toystore', 'kindergarten'):
        for s in SIDES:
            dot(.359*s,.29,.206,WOOD)
        dot(0,0,.485,MELON)
        for s in SIDES:
            dot(s*.18,.046,.065,INK)
        dot(0,-.22,.205,MILK,.124)
        dot(0,-.156,.09,INK)
    elif symbol in ('tattoo','design','architect','gallery'):
        slash(-.32,-.34,.34,.32, SUN,.14)
        slash(.26,.26,.414,.41, PINK,.14)
        shape(MILK,(-.415,-.25),(-.55,-.56),(-.214,-.43))
        dot(-.29,.34,.132,POOL)
        dot(.38,-.24,.118,CORAL)
    elif symbol in ('recording','radio','blogstudio','nightclub','theater'):
        for s in SIDES:
            bar(s*.269,.04,.119,.66)
            dot(s*.269-.083,-.276,.19,SUN,.144)
        slash(-.325,.31,.334,.47,MILK,.099)
    elif symbol in ('barber','gym','bowling','laundry'):
        if symbol=='gym':
            bar(0,0,1.26,.126)
            for s in SIDES:
                bar(s*.426,0,.213,.667,SUN)
        elif symbol=='barber':
            for s in SIDES:
                dot(.26*s,-.26,.18,MILK)
                dot(.26*s,-.26,.091,INK)
                slash(.19*s,-.149,-.35*s,.494,MILK,.056)
        else:
            dot(0,0,.536,MILK if symbol=='laundry' else PURPLE)
            if symbol=='laundry':
                dot(0,0,.372,POOL)
                slash(-.22,-.06,.12,.124,MILK)
            else:
                for u,v in ((-.21,.19),(.018,.28),(.06,.069)):
                    dot(u,v,.072,CREAM)
    elif symbol=='metro':
        for s in SIDES:
            bar(.421*s,0,.173,.831)
            slash(s*.421,.378,0,-.167,MILK,.089)
    elif symbol=='autorepair':
        slash(-.391,-.391,.338,.338,MILK,.149)
        dot(-.35,-.35,.217,MILK)
        dot(-.35,-.35,.105,INK)
        dot(.249,.249,.344,MILK)
        dot(.382,.382,.227,INK)
    elif symbol in ('taxidepot','busstation','cardealer','carwash'):
        bar(0,-.08,1.06,.411,SUN)
        bar(0,.18,.78,.37,PEACH)
        bar(0,.19,.61,.23,DEEP)
        for s in SIDES:
            dot(.34*s,-.313,.127,MILK)
        if symbol=='carwash':
            for u in (-.26,0,.26):
                dot(u,.527,.066,WATER)
    elif symbol=='motel':
        bar(-.486,0,.145,.871)
        bar(.471,-.16,.145,.501)
        bar(0,-.147,1.103,.216)
        bar(.173,.084,.631,.275,MELON)
        dot(-.247,.097,.14,MILK)
    elif symbol=='museum':
        for s in SIDES:
            dot(s*.364,.336,.159,SUN)
            dot(s*.366,-.361,.137,SUN)
            slash(.385*s,-.331,.366*s,.364,SUN,.071)
        bar(0,0,.582,.747,MILK)
        slash(-.137,-.163,.101,.137,SEA,.074)
    elif symbol in ('bank','lawfirm','courthouse'):
        bar(0,-.356,1.107,.145)
        for a in (-1,0,1):
            bar(a*.369,0,.158,.612)
        shape(SUN,(-.593,.218),(.593,.218),(0,.561))
    elif symbol=='insurance':
        shape(POOL,(-.491,.301),(0,.539),(.491,.301),(.362,-.217),(0,-.556),(-.362,-.217))
        slash(-.27,.086,-.073,-.112,MILK)
        slash(-.073,-.112,.264,.216,MILK)
    elif symbol=='datacenter':
        for i in (-1,0,1):
            bar(0,.333*i,.964,.25,SKY)
            dot(.317,.333*i,.072,CORAL)
    elif symbol=='exchange':
        slash(-.512,-.332,-.189,.071,POOL,.081)
        slash(-.189,.071,.105,-.121,POOL,.081)
        slash(.105,-.121,.47,.374,SUN,.081)
        shape(SUN,(.182,.374),(.526,.501),(.58,.14))
    elif symbol=='office':
        for j in (-1,0,1):
            bar(.306*j,.113*j,.173,.573+.226*j, [POOL,MILK,SUN][j+1])
    elif symbol in ('gamestudio','arcade'):
        bar(0,0,.91,.548,FOAM)
        for s in SIDES:
            dot(.351*s,-.044,.242,FOAM)
        bar(-.237,0,.324,.08,INK)
        bar(-.237,0,.08,.32,INK)
        dot(.242,.018,.112,CORAL)
    else:
        _fish(m, x, y, z+.078, r*1.12, SUN)

# Shopfronts share the same door height. The silhouettes, signs, shutters, walls
# and rooflines distinguish the shops from the street and on the overhead map.
SHOPS = {
    # wall, trim, roof
    'techstore': (SKY, DENIM, 'fin'), 'boutique': (PINK, BERRY, 'crown'),
    'bookstore': (MELON, SEA, 'tiles'), 'toystore': (MINT, CORAL, 'crown'),
    'petshop': (PEACH, BLUE, 'ears'), 'florist': (FOAM, BERRY, 'garden'),
    'pharmacy': (MILK, SEA, 'fin'), 'sushi': (CREAM, RUST, 'tiles'),
    'pizzeria': (MELON, CORAL, 'tiles'), 'icecream': (PINK, SEA, 'crown'),
    'burger': (CORAL, SUN, 'fin'), 'donut': (LILAC, BERRY, 'crown'),
    'boba': (PEACH, PURPLE, 'garden'), 'juicebar': (MINT, SUN, 'garden'),
    'groomer': (PINK, PURPLE, 'ears'), 'gym': (SKY, NAVY, 'fin'),
    'barber': (MILK, BLUE, 'crown'), 'spa': (FOAM, SEA, 'garden'),
    'yoga': (LILAC, SEA, 'garden'), 'tattoo': (NAVY, BERRY, 'fin'),
    'dentist': (FOAM, BLUE, 'tiles'), 'vet': (MILK, CORAL, 'ears'),
    'laundry': (SKY, BLUE, 'fin'), 'kindergarten': (MELON, POOL, 'ears'),
    'arcade': (PURPLE, BERRY, 'fin'), 'nightclub': (NAVY, PURPLE, 'crown'),
    'gallery': (MILK, BERRY, 'fin'),
}


def _shop_sculpture(m,g,key,h):
    """Keep the original rooftop landmarks legible from a high camera."""
    y = h+.083
    z = -.423
    if key=='icecream':
        m.tube((0,y,z),(0,y+.861,z),.096,WOOD,.431,9,texture='canvas')
        for x,t,col in ((-.265,.954,FOAM),(.26,.954,PINK),(0,1.307,SKY)):
            m.oval((x,y+t,z),(.346,.356,.341),col,8,4)
        m.oval((.083,y+1.673,z),(.115,.121,.113),CORAL,6,3)
    elif key=='burger':
        stack = ((MELON,.699),(RUST,.761),(SUN,.733),(LEAF,.801),(CORAL,.713))
        for i,(col,r) in enumerate(stack):
            m.tube((0,y+i*.151,z),(0,y+(i+1)*.151,z),r,col,n=10)
        m.tube((0,y+.746,z),(0,y+1.068,z),.752,MELON,.411,10)
        for j in range(5):
            m.oval((.313*sin(j*1.257),y+1.058,z+.31*cos(j*1.257)),(.081,.043,.047),MILK,5,2)
    elif key=='donut':
        for i in range(12):
            a,b = i*pi/6,(i+1)*pi/6
            p = (.563*cos(a),y+.742+.563*sin(a),z)
            q = (.563*cos(b),y+.742+.563*sin(b),z)
            m.tube(p,q,.218,PINK if i%3 else PEACH,n=7)
            m.box((p[0],p[1],z+.194),(.183,.062,.054),[MILK,SUN,SKY][i%3],rot=(0,0,a))
    elif key=='boba':
        m.tube((0,y,z),(0,y+1.139,z),.403,PINK,.562,9)
        m.tube((0,y+1.137,z),(0,y+1.254,z),.611,CREAM,n=9)
        m.tube((0,y+1.241,z),(.37,y+1.803,z),.077,CORAL,n=7)
        for j in range(8):
            m.oval((.432*sin(j*pi/4),y+.213+j%2*.167,z+.432*cos(j*pi/4)),(.099,.099,.099),INK,6,3)
    elif key=='juicebar':
        m.oval((0,y+.627,z),(.634,.657,.642),SUN,10,5)
        m.oval((.264,y+1.349,z),(.392,.137,.188),LEAF,7,3,rot=(0,0,.396))
        m.tube((0,y+1.196,z),(-.064,y+1.435,z),.044,SOIL,n=5)
    elif key in ('toystore','kindergarten'):
        for s in (-1,0,1):
            tip = (s*.64,y+1.29-.327*abs(s),z)
            m.tube((0,y,z),tip,.019,INK,n=4)
            m.oval(tip,(.357,.428,.341),[POOL,PINK,SUN][s+1],7,4)
    elif key=='sushi':
        for s in SIDES:
            m.tube((s*.986,1.191,1.304),(s*.986,1.648,1.304),.145,CORAL,n=8)
            g.tube((s*.986,1.336,1.304),(s*.986,1.467,1.304),.15,MILK,n=8)
        for bottom,top,col,r in ((.487,1.113,INK,.515),(1.112,1.18,CREAM,.458),(1.179,1.244,CORAL,.235)):
            m.tube((0,y+bottom,z),(0,y+top,z),r,col,n=10)
    elif key=='nightclub':
        m.oval((0,y+.705,z),(.726,.726,.726),PURPLE,10,6)
        for j in range(3):
            for i in range(9):
                a = tau*i/9+j*.349
                r = .699 if j==1 else .635
                (g if i%3==0 else m).box((r*sin(a),y+.705+(j-1)*.301,z+r*cos(a)),
                                          (.276,.236,.07),POOL if i%2 else PINK,rot=((1-j)*.46,a,0))
    elif key=='gym':
        m.tube((-.963,y+.681,z),(.963,y+.681,z),.098,STEEL,n=8)
        for s in SIDES:
            m.tube((s*.526,y+.681,z),(s*.832,y+.681,z),.492,DENIM,n=10)
            m.box((s*.396,y+.323,z),(.082,.637,.105),STEEL)
    elif key=='bookstore':
        m.box((.561,.184,1.19),(1.173,.327,.406),WOOD,texture='boards')
        for j,col in enumerate((RUST,SEA,SUN,PINK,BLUE)):
            height=.331+j%3*.079
            m.box((.173+.191*j,.341+height/2,1.189),(.156,height,.279),col)
    elif key=='laundry':
        m.box((.579,.459,1.146),(.869,.919,.492),CREAM,.051,texture='stone')
        _badge(m,.579,.417,1.404,.314,INK)
        _badge(m,.579,.417,1.412,.231,SKY)
        _panel(m,.76,.799,1.401,.291,.081,POOL)
    elif key=='spa':
        for i,col in enumerate((SLATE,STEEL,SKY)):
            m.oval((0,y+.202+i*.327,z),(.672-i*.136,.215,.49-i*.096),col,8,4)


def _shop(m, g, key):
    wall, trim, roof = SHOPS[key]
    kiosk = key in ('icecream','boba','juicebar','burger','donut')
    w, h, z = (2.24, 1.94, .653) if kiosk else (2.59, 2.329, .882)
    _shell(m, w, h, 2*z+.48, -.24, wall, trim,
           'boards' if kiosk else 'brick' if key in ('pizzeria','bookstore','tattoo') else 'plaster')
    _sides(m, g, w, -.24, 1.07, .91, 1.2)
    _bay(m, g, 0, .979, z+.48, w*.59, .93, pi, CREAM, 3)
    if kiosk:
        _bay(m, g, 0, 1.148, z, 1.875, .95, frame=MILK, divisions=3)
        m.box((0,.698,z+.16), (2.05,.117,.45), CREAM, .038, texture='wood')
        for s in SIDES:
            m.box((s*.899,1.12,z+.149), (.084,.861,.09), trim)
        for i,col in enumerate((PINK, MELON, MINT)):
            a = -.48+i*.27
            m.tube((a,.754,z+.24), (a,1.014,z+.24), .077, col, .114, 7)
            m.tube((a,1.011,z+.24), (a,1.048,z+.24), .12, MILK, n=7)
    else:
        _lobby(m, g, -.66, z, .819, trim)
        _bay(m, g, .548, 1.042, z, 1.265, 1.24, divisions=2)
        m.box((.554,.426,z+.054), (1.36,.1,.19), MILK)
        if key in ('florist','spa','yoga'):
            _bed(m, .55, .316, z+.31, 1.13)
        if key=='barber':
            for j in range(7):
                m.tube((1.12,.529+.18*j,z+.121), (1.12,.709+.18*j,z+.121),
                       .098, (CORAL,MILK,BLUE,MILK)[j%4], n=7)
    if roof=='fin':
        m.box((0,1.775,z+.209), (w+.139,.178,.59), trim, .042)
        _panel(m, 0, 1.779, z+.51, w-.089, .055, MILK)
        if key!='gym':
            for j in range(3):
                m.box((-.89+j*.219,h+.216,-.39), (.11, .38+.311*j, 1.272), trim)
    else:
        _canopy(m, 0, 1.803 if not kiosk else 1.728, z, w+.04, trim)
        if roof=='tiles':
            _hip(m,-.24,h+.096,w*.5+.126,z+.357,h+.704,.76,.153,trim)
            m.box((0,h+.698,-.24), (1.64,.083,.32), BRICK)
        if roof=='crown':
            for i in range(3):
                m.box((0,h+.166+.179*i,z-.24), (w-.464*i,.18,.55), MILK if i==1 else trim)
        if roof=='garden' and key not in ('spa','juicebar','boba'):
            for s in SIDES:
                _bed(m, s*.446,h+.18,-.744,.746)
            m.box((0,h+.143,-.09), (w-.45,.089,.147), trim)
        if roof=='ears':
            for s in SIDES:
                m.prism([(s*1.169,h), (s*1.147,h+.704), (s*.364,h)], z-.583, z+.087, trim)
                m.prism([(s*1.064,h+.132), (s*1.04,h+.467), (s*.689,h+.132)], z+.086,z+.103,PINK)
    _shop_sculpture(m,g,key,h)
    _emblem(m,key,0,h+.121,z+.238,.594 if not kiosk else .433,trim)


def _caravan(m, g, tacos):
    trim = CORAL if tacos else SEA
    m.box((0,.404,-.09),(2.58,.2,1.798), INK)
    m.box((0,1.156,-.09),(2.793,1.568,1.818), CREAM,.243,texture='plaster')
    m.box((0,.685,-.09),(2.809,.389,1.826), trim,.107)
    m.box((0,1.966,-.09),(2.496,.153,1.569), trim,.07)
    m.box((.612,2.104,-.392),(.56,.16,.558), MILK)
    for s in SIDES:
        _bay(m,g,-s*.2,1.304,1.399,.827,.577,s*pi/2,trim)
        _bay(m,g,.619*s,1.295,.999,.84,.622,pi,trim)
        for a in SIDES:
            m.tube((.863*s,.329,a*.768),(.863*s,.329,a*.959),.323,INK,n=9)
            m.tube((.863*s,.329,a*.954),(.863*s,.329,a*.98),.17,STEEL,n=8)
    if tacos:
        _bay(m,g,.291,1.274,.823,1.787,.74,frame=SEA)
        _bay(m,g,-.923,1.308,.823,.514,.73,divisions=1)
        m.box((.297,.913,.971),(1.91,.094,.418), WOOD,texture='boards')
        _canopy(m,.286,1.807,.817,1.94,SEA,5)
        for col,r,z in ((LIME,.62,.417),(CORAL,.561,.511),(SUN,.537,.583)):
            m.prism([(r*cos(i*pi/8),2.01+r*sin(i*pi/8)) for i in range(9)],
                    z-.181,z,col)
        for x in (-.351,-.134,.2,.39):
            _badge(m,x,2.135+(.136 if abs(x)<.3 else 0),.59,.044,WOOD,6)
    else:
        for s in SIDES:
            _bay(m,g,.832*s,1.286,.82,.648,.652,frame=SEA,divisions=1)
        _lobby(m,g,0,.816,.692,trim)
        _canopy(m,0,1.762,.814,1.322,trim,5)


def _home(m, g, key):
    if key=='trailer':
        _caravan(m,g,False)
        return
    small = key in ('bungalow','townhouse')
    pool = key in ('villa','mansion')
    w,d,z = (2.53,2.001,-.234) if small else (5.316,3.349,-.852 if pool else -.391)
    floors = 2 if key in ('townhouse','mansion') else 1
    trim = CORAL if key in ('villa','bungalow') else SEA
    wall = dict(bungalow=PEACH,townhouse=MELON,cottage=MELON,villa=MILK,mansion=CREAM)[key]
    h = 2.071+1.412*(floors-1)
    _shell(m,w,h,d,z,wall,trim,'boards' if key=='bungalow' else 'plaster')
    a = z+d/2
    for j in range(floors):
        y = 1.106+1.512*j
        _sides(m,g,w,z,y,.991,1.169 if small else 2.19)
        _bay(m,g,0,y,d/2-z,w*.655,.974,pi,CREAM,3)
        if j==0:
            _door(m,g,-.558 if small else 0,.121,a,trim)
            if small:
                _bay(m,g,.579,y,a,.952,1.093)
            else:
                for s in SIDES:
                    _bay(m,g,1.548*s,y,a,1.512,1.173)
                    _bed(m,1.548*s,.468,a+.261,1.394)
        else:
            _front(m,g,w*.948,a,y,.979,2 if small else 4, .908)
            m.box((0,y-.61,a+.153),(w+.068,.135,.57),trim,texture='wood')
            m.box((0,y-.297,a+.412),(w+.078,.24,.082),MILK,texture='boards')
    if key=='villa':
        m.box((1.534,h+.208,z),(1.617,.223,1.261),SEA,texture='stone')
        m.box((1.534,h+.337,z),(1.72,.083,1.359),MILK)
    else:
        _hip(m,z,h+.083,w/2+.134,d/2+.153,h+.824,w*.312,.142,trim)
        m.box((0,h+.817,z),(w*.66,.106,.304),DEEP if trim==SEA else BRICK)
        m.box((-.329*w,h+.573,z-.348),(.36,1.153,.42),BRICK,texture='brick')
        m.box((-.329*w,h+1.16,z-.348),(.422,.115,.482),CREAM)
    if not small:
        for s in SIDES:
            m.tube((s*.798,0,a+.574),(s*.798,1.867,a+.574),.102,MILK,n=6)
        m.box((0,1.912,a+.328),(2.049,.147,.933),trim)
        m.prism([(-.992,1.981),(.992,1.981),(0,2.413)],a-.056,a+.791,CREAM)
        _badge(m,0,2.14,a+.797,.133,trim)
        if pool:
            m.box((.995,.076,2.32),(3.477,.152,1.419),CREAM,.053,texture='stone')
            m.box((.995,.154,2.32),(3.216,.025,1.194),WATER)
            for s in SIDES:
                m.box((-1.774+.428*s,.238,2.119),(.58,.176,1.371),POOL,texture='canvas')
                m.box((-1.774+.428*s,.446,1.572),(.58,.114,.581),MILK,rot=(.793,0,0))
        else:
            for s in SIDES:
                m.box((s*1.844,.131,2.571),(2.1,.248,.197),MILK)
                for i in range(5):
                    m.box((s*(1.008+.423*i),.327,2.571),(.223,.644,.151),CREAM,texture='wood')


def _tower(m,g,key):
    floors, wall, trim = {
        'apartments':(4,MELON,SEA), 'condo':(5,FOAM,DENIM),
        'itoffice':(5,SKY,BLUE), 'office':(4,CREAM,NAVY),
        'exchange':(6,STEEL,SEA), 'gamestudio':(3,PINK,PURPLE),
        'datacenter':(3,SLATE,POOL), 'tvcenter':(4,LILAC,BLUE), 'lab':(3,MILK,POOL)
    }[key]
    h = 1.78+1.29*floors
    _shell(m,5.073,h,3.966,-.521,wall,trim)
    living = key in ('apartments','condo')
    for j in range(floors):
        y = 2.439+1.29*j
        _front(m,g,4.963,1.462,y,.962,4,1.063, MILK if living else trim,1)
        for s in SIDES:
            _panel(g, .52*s,y,2.548,3.519,.816,GLASS,s*pi/2)
        _panel(g,0,y,2.517,4.672,.812,GLASS,pi)
        if living:
            m.box((0,y-.58,1.596),(5.317,.149,.714),MILK)
            m.box((0,y-.342,1.924),(5.22,.316,.072),trim,texture='boards')
        else:
            m.box((0,y-.603,-.521),(5.302,.115,4.133),trim)
    for s in SIDES:
        _bay(m,g,1.663*s,.979,1.462,1.282,1.211)
        m.box((s*2.424,h/2,1.527),(.219,h,.226),MILK)
    _lobby(m,g,0,1.462,1.618,trim)
    m.box((0,1.818,1.846),(2.293,.18,1.231),trim)
    m.box((-.922,h+.375,-.906),(1.79,.593,1.441),trim,texture='plaster')
    if not living:
        _emblem(m,key,0,h-.108,1.826,.817,trim)
    if key=='tvcenter':
        _mast(m,h+.674,-.922,-.906)
    elif key=='itoffice':
        # A glass atrium and a violet fin carry the computer logo above the roof.
        m.box((0,h+.686,-.509),(3.897,1.203,2.411),BLUE,texture='plaster')
        _bay(m,g,0,h+.687,.697,3.669,1.012,frame=DENIM,divisions=5)
        m.box((0,h+1.317,-.509),(4.13,.184,2.718),PURPLE)
    elif key=='gamestudio':
        m.box((0,h+.237,-.203),(1.651,.27,1.125),PURPLE)
        m.tube((0,h+.371,-.203),(.419,h+1.379,-.203),.169,INK,n=7)
        m.oval((.419,h+1.379,-.203),(.474,.485,.474),CORAL,8,5)
        for i,col in enumerate((POOL,SUN)):
            m.tube((1.274+i*.589,h+.089,.181),(1.274+i*.589,h+.381,.181),.223,col,n=8)
    elif key=='lab':
        for i,col in enumerate((WATER,PINK,MELON)):
            x = .573+i*.647
            m.tube((x,h+.07,-.6),(x,h+.801+i*.393,-.6),.247,col,n=8)
            m.tube((x,h+.791+i*.393,-.6),(x,h+.956+i*.393,-.6),.282,STEEL,n=8)
    elif key in ('condo','datacenter','exchange'):
        for i in range(3):
            m.box((1.213,h+.244,-1.593+.873*i),(1.123,.352,.648),CREAM,texture='stone')
            _stripe(m,1.213,h+.426,-1.593+.873*i,.779,.416,SLATE)
        if key=='exchange':
            m.tube((0,h+.071,-.581),(0,h+1.129,-.581),1.136,SEA,.471,8,texture='tiles')
            m.tube((0,h+1.127,-.581),(0,h+2.357,-.581),.108,SUN,.035,6)
        elif key=='condo':
            _bed(m,-1.211,h+.194,.743,1.799)
    elif key=='apartments':
        for i in range(2):
            _bed(m,(-1+2*i)*1.188,h+.169,.717,2.069)

def _mast(m,y,x=0,z=0):
    for j in range(5):
        m.tube((x,y+.475*j,z),(x,y+.475*(j+1),z),.174-.027*j,CORAL if j%2==0 else MILK,.147-.027*j,6)
    for s in SIDES:
        m.tube((x+.652*s,y,z),(x,y+1.864,z),.045,INK,n=4)
    m.oval((x,y+2.42,z),(.124,.124,.124),SUN,6,3)


# Small offices with shaded stairwells, distinct tenant signage and roof equipment.
WORK = {
    'blogstudio':(PINK,PURPLE), 'radio':(MELON,CORAL), 'recording':(LILAC,NAVY),
    'newspaper':(CREAM,BLUE), 'insurance':(SKY,SEA), 'lawfirm':(PEACH,DENIM),
    'design':(FOAM,BERRY), 'architect':(MILK,DEEP), 'coworking':(MINT,PURPLE),
    'adagency':(SUN,BERRY), 'motel':(PINK,SEA),
}


def _office(m,g,key):
    wall,trim = WORK[key]
    h = 3.138 if key in ('newspaper','design','recording','radio') else 3.739
    _shell(m,2.526,h,2.201,-.172,wall,trim,'brick' if key in ('radio','newspaper','lawfirm') else 'plaster')
    _lobby(m,g,.442,.929,1.139,trim)
    _bay(m,g,.463,(h+1.863)*.5,.929,1.302,h-2.077)
    for y in (1.048,(h+1.863)*.5):
        _sides(m,g,2.526,-.172,y,.941,1.617)
        _bay(m,g,0,y,1.273,1.987,.926,pi,CREAM,3)
    m.box((-.758,h*.54,.915),(.914,h*1.08,.354),trim,texture='brick')
    _bay(m,g,-.758,1.199,1.092,.656,1.238,divisions=1)
    _emblem(m,key,-.706,h-.471,1.273,.578,trim)
    m.box((.441,1.772,1.139),(1.799,.144,.663),trim)
    if key in ('radio','blogstudio'):
        _mast(m,h+.106,.618,-.384)
    elif key=='motel':
        for s in SIDES:
            m.box((s*1.116,.935,1.351),(.113,1.87,.134),MILK)
        m.box((0,2.057,1.293),(2.643,.372,.099),MILK,texture='boards')
    elif key=='architect':
        m.prism([(-1.17,h),(1.211,h),(1.211,h+.874)],-1.227,.673,POOL,texture='tiles')
    else:
        for i in range(3):
            m.box((.449,h+.2,-.941+i*.415),(1.178,.211,.242),INK if i==1 else trim)


def _hall(m,g,key):
    wall,trim = {
        'supermarket':(MINT,SEA), 'mall':(CREAM,PURPLE), 'restaurant':(MELON,CORAL),
        'market':(FOAM,SEA), 'studio':(SKY,DENIM), 'theater':(LILAC,BERRY),
        'museum':(MILK,SEA), 'university':(PEACH,BRICK), 'bank':(CREAM,DENIM),
        'courthouse':(MILK,SLATE), 'bowling':(PURPLE,BERRY)
    }[key]
    classical = key in ('bank','courthouse','university','museum')
    tall = classical or key in ('theater','mall','studio')
    h = 3.948 if tall else 2.869
    _shell(m,5.384,h,3.966,-.565,wall,trim,'brick' if classical else 'plaster')
    for s in SIDES:
        for j in range(2 if tall else 1):
            y = 1.137+1.629*j
            _bay(m,g,s*1.816,y,1.418,1.447,1.213)
            _bay(m,g,s*1.237,y,2.548,2.123,1.163,pi)
            _bay(m,g,s*.565,y,2.692,2.939,1.163,s*pi/2,MILK,4)
        if key in ('restaurant','market'):
            _canopy(m,s*1.836,1.926,1.418,1.682,trim,5)
            _bed(m,s*1.836,.312,1.729,1.571)
    _lobby(m,g,0,1.418,1.515,trim)
    if classical:
        for i in range(3):
            m.box((0,.042+i*.082,2.339-.203*i),(5.393-i*.403,.091,1.322-i*.276),CREAM,texture='stone')
        for x in (-2.228,-.975,.975,2.228):
            m.tube((x,.193,2.195),(x,h-.682,2.195),.185,MILK,.156,8,texture='stone')
            m.box((x,h-.699,2.195),(.496,.185,.496),MELON)
        m.box((0,h-.513,1.923),(5.415,.27,1.227),trim)
        m.prism([(-2.928,h-.395),(2.928,h-.395),(2.928,h+.116),(0,h+1.151),(-2.928,h+.116)],
                -2.732,2.604,trim,texture='tiles')
        m.prism([(-2.576,h-.241),(2.576,h-.241),(0,h+.89)],2.604,2.653,CREAM)
        _emblem(m,key,0,h-.081,2.738,.588,trim)
        if key=='courthouse':
            _flag(m,0,h+.688,-.12,CORAL)
        elif key=='museum':
            m.tube((0,h+.391,-.583),(0,h+1.258,-.583),1.384,CREAM,n=12,texture='stone')
            m.oval((0,h+1.137,-.583),(1.389,1.078,1.389),POOL,12,6)
        elif key=='university':
            for s in SIDES:
                _flag(m,1.713*s,h+.467,-.804,SEA if s<0 else SUN)
        return
    if key=='restaurant':
        _hip(m,-.565,h+.088,2.846,2.14,h+.776,1.61,.3,CORAL)
    if key=='market':
        for s in SIDES:
            m.box((s*1.832,.341,2.472),(1.609,.684,.742),WOOD,texture='boards')
            for j in range(4):
                m.oval((s*1.832+(j-1.5)*.371,.753,2.483),(.215,.204,.221),CORAL if s>0 else LIME,6,3)
    if key=='bowling':
        for j in (-1,0,1):
            x,z = j*.769,-.847 if j else -.115
            m.oval((x,h+.636,z),(.383,.614,.382),MILK,8,4)
            m.tube((x,h+.983,z),(x,h+1.42,z),.185,MILK,.162,8)
            m.tube((x,h+1.23,z),(x,h+1.338,z),.183,CORAL,n=8)
            m.oval((x,h+1.561,z),(.213,.284,.221),MILK,7,4)
        m.oval((1.33,h+.56,.258),(.476,.48,.483),PURPLE,9,5)
    if key=='supermarket':
        for s in SIDES:
            x=s*1.806
            m.box((x,.566,2.04),(.907,.521,.627),STEEL,texture='stone')
            m.box((x,.84,2.04),(.978,.121,.676),SEA)
            for t in SIDES:
                m.tube((x+t*.279,.179,1.776),(x+t*.279,.179,2.33),.175,INK,n=7)
    if key=='theater':
        m.box((0,2.266,2.118),(4.213,.389,1.102),BERRY)
        for i in range(11):
            _badge(g,(i-5)*.375,2.266,2.684,.084,MILK,7)
    if key in ('studio','bowling','theater'):
        for s in SIDES:
            for j in range(3):
                m.box((s*(2.14+j*.208),h*.67,1.535),(.139,h*.677+.269*j,.26),SUN if j==1 else trim)
    if key=='mall':
        m.box((0,h+.297,-.519),(3.948,.563,2.185),MINT,.221,texture='plaster')
        _flag(m,0,h+.568,-.511,BERRY)
    m.box((0,1.968,1.797),(2.367,.249,1.044),trim,.061)
    m.box((0,2.112,1.797),(2.442,.105,1.101),MILK)
    _emblem(m,key,0,h-.211,1.692,.852,trim)


def _garage_shop(m,g,key):
    wide = key in ('cardealer','busstation')
    trim = dict(taxidepot=SUN,busstation=SEA,carwash=BLUE,autorepair=CORAL,
                cardealer=DENIM,gasstation=CORAL,metro=SEA)[key]
    gas = key=='gasstation'
    w = 5.587 if wide else 2.646
    z = -.337 if gas else .548 if wide else .921
    d = z+(2.274 if wide else 1.265)
    _shell(m,w,2.167,d,z-d/2,CREAM,trim)
    _sides(m,g,w,z-d/2,1.089,.827,d*.69)
    for x in ((-1.334,1.334) if wide else (0,)):
        if key in ('metro','gasstation','cardealer'):
            _bay(m,g,x,1.013,z,2.294,1.698,frame=INK,divisions=3)
        else:
            _panel(m,x,.874,z+.015,2.236,1.748,INK)
            for i in range(5):
                _panel(m,x,1.618-.169*i,z+.026,2.07,.15,STEEL if i<4 else trim)
            _panel(g,x,1.247,z+.031,1.784,.187,GLASS)
    front = 2.164 if wide else 1.196
    for s in SIDES:
        x = s*(w/2-.133)
        m.box((x,.953,front),(.148,1.906,.19),trim)
        if gas:
            m.box((x*.689,.473,.733),(.39,.946,.418),trim,texture='plaster')
            _panel(m,x*.689,.707,.949,.31,.215,INK)
            _panel(g,x*.689,.706,.958,.258,.115,GLASS)
        if key=='taxidepot':
            for j in range(4):
                _stripe(m,x*.262*j,.017,1.157,.204,.272,INK)
    m.box((0,1.95,(front+z)/2),(w+.184,.199,front-z+.465),trim)
    m.box((0,2.062,(front+z)/2),(w+.23,.07,front-z+.491),MILK)
    _emblem(m,key,0,2.318,front+.274,.513,trim)


def _pad(m,x,y,z,r):
    m.tube((x,y-.069,z),(x,y-.011,z),r,MILK,n=20,texture='stone')
    m.tube((x,y-.011,z),(x,y,z),r*.918,INK,n=20,texture='tar')
    _stripe(m,x,y+.006,z,r*.73,.151,MILK)
    for s in SIDES:
        _stripe(m,x+s*.334*r,y+.007,z,.188,r*1.119,MILK)


def _airport(m,g):
    # mobility._flight and _pad rely on the runway centre and heliport heights.
    m.box((0,.1,0),(9.312,.2,9.254),SLATE,texture='stone')
    m.box((0,.23,2.667),(8.706,.06,2.836),INK,texture='tar')
    for i in range(9):
        _stripe(m,(i-4)*.789,.266,2.667,.491,.083,MILK)
    for s in SIDES:
        for i in range(6):
            _stripe(m,s*3.93,.266,1.73+i*.374,.563,.192,MILK)
        for i in range(11):
            g.box(((i-5)*.81,.249,2.667+s*1.486),(.123,.101,.094),GLASS)
    _shell(m,8.528,3.012,3.758,-1.85,CREAM,SEA)
    _front(m,g,8.383,.029,2.227,1.022,8,.999,SEA,1)
    for i in range(5):
        _bay(m,g,(i-2)*1.676,2.227,3.729,1.539,1.022,pi,SEA)
    _sides(m,g,8.528,-1.85,2.227,1.022,3.124)
    _lobby(m,g,0,.029,1.574,SEA)
    m.box((0,1.774,.387),(2.457,.197,1.035),SUN)
    for x in (-2.92,0):
        _pad(m,x,3.147,-1.85,1.37)
    for y,h,r1,r2,col in ((3.08,2.593,.718,.534,CREAM),(5.661,.49,.59,1.218,SEA),
                          (6.138,.893,1.117,1.314,GLASS),(7.023,.21,1.404,1.118,SEA)):
        (g if col==GLASS else m).tube((2.92,y,-1.85),(2.92,y+h,-1.85),r1,col,r2,10)
    _mast(m,7.218,2.92,-1.85)


def _parking(m,g,garage):
    if not garage:
        m.box((0,.052,0),(3.121,.104,3.121),SLATE,texture='tar')
        for s in (-1,0,1):
            _stripe(m,s*1.497,.109,0,.063,3.026,MILK)
        _stripe(m,0,.11,0,3.061,.068,MILK)
        return
    for j in range(4):
        y = .13+j*1.11
        m.box((0,y-.065,0),(5.84,.13,5.84),SLATE,texture='tar')
        for s in SIDES:
            m.box((s*2.83,y+.06,0),(.16,.21,5.83),CREAM,texture='stone')
            for i in range(6):
                _stripe(m,i-2.5,y+.005,s*1.28,.042,1.937,MILK)
            for side in SIDES:
                m.box((side*1.92,y+.03,s*2.88),(1.91,.222,.13),SEA)
                if j<3:
                    m.box((s*2.72,y+.56,side*2.63),(.27,1.12,.32),CREAM,texture='brick')
                    g.box((s*2.72,y+.94,side*2.63),(.294,.12,.343),GLASS)
                m.box((s*2.72,y+.16,side*2.63),(.31,.3,.36),SUN)


def _platform(m,g):
    m.box((0,.116,0),(1.766,.232,1.473),CREAM,texture='stone')
    _stripe(m,0,.239,.562,1.71,.105,SUN)
    for s in SIDES:
        m.box((s*.692,.988,-.483),(.132,1.91,.115),SEA)
        m.box((s*.473,.411,-.328),(.091,.362,.123),INK)
    m.box((0,1.924,0),(1.915,.146,1.561),SEA,rot=(.133,0,0),texture='tiles')
    m.box((0,1.362,-.456),(1.333,.61,.151),INK)
    for j in range(3):
        _panel(g,-.06,1.519-.151*j,-.369,.94-j*.137,.071,GLASS)
    m.box((0,.566,-.344),(1.32,.133,.523),WOOD,texture='wood')

def _crane(m,g,port):
    m.box((0,.091,0),(5.763,.182,5.712),STEEL,texture='stone')
    col = CORAL if port else SUN
    for s in SIDES:
        m.box((-1.524+s*.463,2.369,-.89),(.196,4.49,.31),col)
        for j in range(5):
            m.tube((-1.524+s*.463,.249+.84*j,-.89),(-1.524,.669+.84*j,-.89),.061,INK,n=4)
            m.tube((-1.524,.669+.84*j,-.89),(-1.524+s*.463,1.089+.84*j,-.89),.061,INK,n=4)
    m.box((0,4.713,-.89),(5.713,.309,.574),col)
    m.box((-1.567,4.242,-.735),(1.122,.856,1.05),CREAM,texture='boards')
    _bay(m,g,-1.567,4.294,-.21,.933,.613)
    m.box((-1.515,5.383,-.89),(.244,1.424,.24),col)
    for x in (-2.823,2.715):
        m.tube((-1.515,6.042,-.89),(x,4.851,-.89),.048,INK,n=4)
    m.box((1.45,3.664,-.89),(.053,1.88,.059),INK)
    for x in (.524,2.397):
        m.tube((1.45,2.779,-.89),(x,2.298,-.89),.041,INK,n=4)
    if port:
        for i,col in enumerate((POOL,CORAL,SUN,BLUE)):
            x,y,z = ((-1.339,.722,1.556),(1.394,.722,1.556),(-1.339,1.806,1.556),(1.457,1.754,-.89))[i]
            m.box((x,y,z),(2.565,1.073,1.298),col,texture='boards')
            for j in range(7):
                _panel(m,x+(j-3)*.338,y,z+.659,.069,.932,CREAM)
    else:
        m.box((1.457,2.202,-.89),(2.31,.217,.381),SLATE)
        for j in range(3):
            m.box((0,.283+j*1.034,1.666),(4.959,.181,1.991),CREAM,texture='stone')
            for s in SIDES:
                m.box((s*2.223,.696+j*1.034,2.432),(.217,1.009,.231),RUST,texture='brick')


def _field(m,cotton):
    m.box((0,.067,0),(5.882,.134,5.664),WOOD if cotton else MELON,texture='meadow')
    for s in SIDES:
        m.box((s*2.792,.324,0),(.11,.214,5.467),CREAM,texture='boards')
        for z in (-2.485,0,2.485):
            m.box((s*2.792,.306,z),(.164,.61,.163),MILK,texture='wood')
    for j in range(5):
        x = (j-2)*1.045
        m.box((x,.282,0),(.843,.378,5.084),LEAF if cotton else SUN,texture='petals' if cotton else 'meadow')
        for i in range(6):
            z = (i-2.5)*.81
            y = .589+.126*sin(i*1.823+j*2)
            if cotton:
                m.oval((x,y,z),(.341,.323,.32),MILK,5,3)
            else:
                for s in SIDES:
                    m.tube((x+.139*s,.442,z),(x+.213*s,y+.651,z+.125),.139,MELON if s<0 else CREAM,0,4)


def _industry(m,g,key):
    if key=='solar':
        m.box((0,.116,0),(5.88,.232,5.873),LEAF,texture='meadow')
        for s in SIDES:
            for j in range(3):
                x,z = s*1.37,(j-1)*1.787
                m.box((x,.495,z),(.242,.853,.283),SLATE)
                m.box((x,.898,z),(2.625,.154,1.654),CREAM,rot=(.415,0,0))
                for i in range(5):
                    m.box((x+.511*(i-2),.986,z+.039),(.487,.041,1.537),DENIM if i%2 else BLUE,rot=(.415,0,0))
        return
    if key=='waterplant':
        m.box((0,.139,0),(5.722,.278,5.847),STEEL,texture='stone')
        for s in SIDES:
            for t in SIDES:
                p = (s*1.345,1.383,t*1.369)
                m.tube((p[0],.21,p[2]),p,1.239,CREAM,n=12,texture='brick')
                m.tube(p, (p[0],1.452,p[2]),1.089,WATER,n=12)
                m.box((p[0],1.537,p[2]),(.146,.152,2.574),SEA)
            m.tube((-1.345,1.716,s*1.369),(1.345,1.716,s*1.369),.105,BLUE,n=7)
        return
    wall,trim = {'factory':(RUST,SLATE),'clothing':(PEACH,BERRY),'warehouse':(CREAM,DENIM),
                 'recycling':(FOAM,SEA),'powerplant':(SKY,NAVY)}[key]
    _shell(m,5.227,2.847,3.511,-.787,wall,trim,'brick')
    _front(m,g,5.,.969,2.267,.819,4,1.134)
    _sides(m,g,5.227,-.787,1.654,1.469,2.958)
    _lobby(m,g,-1.723,.969,1.007,trim)
    m.box((.764,.887,1.019),(2.719,1.774,.174),INK)
    for j in range(6):
        _panel(m,.764,1.623-.268*j,1.117,2.551,.239,STEEL if j<5 else SUN)
    if key=='powerplant':
        for s in SIDES:
            x = s*1.122
            for y,h,ra,rb,col in ((2.891,1.71,1.021,.651,MILK),(4.6,.781,.651,.835,CREAM),(5.38,.211,.835,.876,CORAL)):
                m.tube((x,y,-.927),(x,y+h,-.927),ra,col,rb,10)
            m.tube((x,5.594,-.927),(x,5.613,-.927),.732,INK,n=10)
    else:
        for j in range(3):
            x = 1.691*(j-1)
            m.prism([(x-.815,2.925),(x+.832,2.925),(x+.832,3.566)],-2.414,.993,trim,texture='tiles')
        if key=='factory':
            for j in range(5):
                m.tube((-1.384,2.979+j*.662,-1.684),(-1.384,3.641+j*.662,-1.684),
                       .397-j*.031,RUST if j%2==0 else CREAM,.366-j*.031,8)
            m.tube((-1.384,6.218,-1.684),(-1.384,6.331,-1.684),.29,SLATE,n=8)
            m.tube((-1.384,6.331,-1.684),(-1.384,6.338,-1.684),.222,INK,n=8)
        elif key=='clothing':
            _emblem(m,key,0,3.302,1.121,.697,BERRY)
            # The dye works vent has the silhouette of a spool of thread.
            m.tube((1.41,2.96,-1.42),(1.41,4.24,-1.42),.326,BERRY,.283,10)
            for y in (3.56,4.18):
                m.tube((1.41,y,-1.42),(1.41,y+.096,-1.42),.371,CREAM,n=10)
            m.tube((1.41,4.27,-1.42),(1.41,4.29,-1.42),.228,INK,n=10)
        elif key=='recycling':
            for j in range(3):
                m.box(((j-1)*1.53,.653,2.23),(1.23,1.306,.817),[SUN,SEA,BLUE][j],.073,texture='boards')
                _panel(m,(j-1)*1.53,.911,2.65,.739,.184,INK)
        else:
            for i in range(3):
                m.box((1.761-i*.758,.412,1.692),(.737,.821,.767),WOOD,texture='boards')


def _playground(m):
    # Moving seat, centred at (-1.478, 2.658, 1.327), belongs to people_scenes.
    m.box((0,.074,0),(5.85,.148,5.781),WOOD,texture='wood')
    m.box((0,.14,0),(5.613,.049,5.544),MELON,texture='beach')
    for side in SIDES:
        for z in SIDES:
            x = -1.478+side*.949
            m.tube((x,.148,-.913+z*.914),(x,2.658,-.913),.089,SEA,n=6)
        x = -1.478+side*.502
        m.tube((x,.791,-.913),(x,2.658,-.913),.026,SOIL,n=5)
    m.box((-1.478,2.658,-.913),(2.224,.156,.159),CORAL)
    m.box((-1.478,.786,-.913),(1.09,.098,.486),CORAL,texture='boards')
    m.box((1.34,2.036,-1.248),(1.796,.143,1.651),SUN,texture='boards')
    for s in SIDES:
        for t in SIDES:
            m.box((1.34+.737*s,1.787,-1.248+t*.642),(.145,3.34,.153),SEA)
        m.box((1.34+s*.618,1.263,1.036),(.131,.289,3.613),CORAL,rot=(.531,0,0))
    m.box((1.34,1.124,1.036),(1.242,.133,3.613),MELON,rot=(.531,0,0))
    m.tube((1.34,3.28,-1.248),(1.34,4.138,-1.248),1.371,CORAL,.145,8,texture='tiles')
    _flag(m,1.34,4.126,-1.248,MINT)
    for j in range(5):
        m.box((1.34,.437+j*.392,-1.927),(1.455,.151,.158),WOOD,texture='wood')


def _skate(m):
    # Same ellipse and ground plane as the skating animation.
    m.box((0,.094,0),(5.868,.188,5.776),STEEL,texture='stone')
    for s in SIDES:
        ramp = [(s*2*(.281+sin(j*pi/32)),1.44*(1.137-cos(j*pi/32))) for j in range(17)]
        m.prism(ramp+[(s*2.562,.181),(s*.562,.181)],-2.778,.69,BLUE,texture='boards')
        m.box((s*2.664,.9,-1.044),(.223,1.49,3.461),SEA)
        m.box((s*2.575,1.624,-1.044),(.111,.117,3.513),CORAL)
        m.box((s*1.07,.476,1.778),(.119,.591,.124),INK)
    m.box((0,.774,1.778),(3.424,.14,.164),SUN)


def _court(m,tennis):
    r,y,h = (2,.211,1.126) if tennis else (1,.149,1.685)
    line = MILK if tennis else CORAL
    m.box((0,(y-.011)/2,0),(2.942*r,y-.011,2.809*r), SEA if tennis else MELON,
          texture='tar' if tennis else 'beach')
    for s in SIDES:
        _stripe(m,s*1.294*r,y,0,.048*r,2.122*r,line)
        _stripe(m,0,y,s*1.041*r,2.552*r,.048*r,line)
        if tennis:
            _stripe(m,s*1.597,y,0,.058,3.226,line)
            _stripe(m,0,y,s*1.623,5.212,.063,line)
        m.tube((0,y,s*1.163*r),(0,h+.114,s*1.163*r),.058,INK,n=6)
    if tennis:
        _stripe(m,0,y,0,3.129,.071,line)
    m.box((0,h,0),(.069,.084,2.343*r),MILK)
    for j in range(4):
        m.box((0,h-.154*(j+1),0),(.023,.026,2.318*r),CREAM)
    for j in range(13):
        m.box((0,h-.316,(j-6)*.179*r),(.021,.627,.019),CREAM)

def _waterfront(m,g,marina):
    k = 2 if marina else 1
    m.box((0,.048,0),(2.876*k,.096,2.788*k),WATER)
    m.box((0,.213,.866*k),(2.946*k,.241,1.128*k),WOOD,texture='boards')
    m.box((-.763*k,.213,-.503*k),(1.347*k,.241,1.61*k),WOOD,texture='boards')
    for x in (-1.327,-.237,1.302):
        for z in (.464,1.268):
            m.tube((x*k,.032,z*k),(x*k,.716,z*k),.103*k,SOIL,n=6,texture='wood')
            m.tube((x*k,.694,z*k),(x*k,.777,z*k),.112*k,CREAM,n=6)
    if marina:
        m.box((-1.442,1.374,-.967),(2.632,2.127,3.151),CREAM,texture='boards')
        _lobby(m,g,-1.442,.61,1.302,BLUE)
        _bay(m,g,-.967,1.429,2.759,2.33,.986,-pi/2)
        _bay(m,g,.967,1.429,-.126,2.33,.986,pi/2)
        m.box((-1.442,2.53,-.967),(2.94,.214,3.53),BLUE)
        _flag(m,-1.528,2.631,-.456,CORAL)
    else:
        _flag(m,-.352,.331,-.992,SUN)
        m.box((-.728,.582,-.599),(.896,.499,.679),MELON,texture='boards')
        _fish(m,-.732,.577,-.274,.523,CORAL)
    x,z = .678*k,-.516*k
    m.oval((x,.249,z),(.479*k,.258,.848*k),CREAM,10,4)
    m.oval((x,.346,z),(.492*k,.091,.856*k),BLUE if marina else CORAL,10,3)
    m.box((x,.512,z),(.631*k,.221,.579*k),MILK,texture='boards')
    if marina:
        m.tube((x,.541,z),(x,4.039,z),.054,INK,n=6)
        for s in SIDES:
            m.prism([(x+s*.065,3.896),(x+s*.065,.82),(x+s*1.196,.82)],z-.04,z+.04,
                    MILK if s>0 else SUN,texture='canvas')
    else:
        m.box((x,.74,z+.234),(.688,.327,.072),SKY,rot=(.319,0,0))
        m.box((x,.456,z-.744),(.286,.458,.218),INK)


def _surf(m,g):
    _shell(m,2.49,1.979,1.799,-.458,MINT,SEA,'boards')
    _hip(m,-.458,2.049,1.4,1.04,2.759,.669,.195,CORAL)
    _door(m,g,0,.117,.441,CORAL)
    _sides(m,g,2.49,-.458,1.132,.931,1.319)
    _flag(m,0,2.74,-.45,PINK)
    for s in SIDES:
        _bay(m,g,s*.847,1.239,.441,.618,.838,divisions=1)
        for j in range(2):
            x = s*(.719+j*.445)
            y = 1.105-j*.141
            z = .988+j*.226
            m.oval((x,y,z),(.209,y,.112),[PINK,SUN,BLUE,CORAL][j+(2 if s>0 else 0)],6,5)
            m.box((x,y,z+.092),(.076,1.367,.034),CREAM)


def _cushion(m):
    # The sleeping pose is anchored at y=.354, slightly in front of centre.
    m.oval((0,.161,0),(.948,.161,.747),SEA,14,4,texture='canvas')
    m.oval((0,.247,.067),(.821,.114,.578),MELON,14,4,texture='twill')
    for i in range(11):
        a,b = (i-1)*pi/8,(i)*pi/8
        m.tube((.829*cos(a),.288,-.626*sin(a)),(.829*cos(b),.288,-.626*sin(b)),
               .154,MINT,n=6,texture='canvas')
    _fish(m,0,.189,.737,.362,MILK)


def _cat(m,x,y,z,r,col):
    m.oval((x,y,z),(r,.737*r,.757*r),col,10,4,texture='coat')
    for s in SIDES:
        m.prism([(x+s*.878*r,y+.27*r),(x+s*.819*r,y+.999*r),(x+s*.217*r,y+.618*r)],
                z-.217*r,z+.314*r,col)
        _badge(m,x+s*.357*r,y+.064*r,z+.724*r,.079*r,INK,7,.124*r)
    _badge(m,x,y-.086*r,z+.761*r,.084*r,PINK,6)


def _aquarium(m,g):
    m.tube((0,0,0),(0,.539,0),2.842,BLUE,n=16,texture='stone')
    m.tube((0,.537,0),(0,2.47,0),2.559,WATER,n=16)
    m.tube((0,2.463,0),(0,2.764,0),2.854,SEA,n=16)
    m.oval((0,2.633,0),(2.424,1.991,2.424),SKY,16,8)
    for j in range(12):
        a = (j+.5)*pi/6
        x,z = 2.517*sin(a),2.517*cos(a)
        m.tube((x,.531,z),(x,2.48,z),.071,CREAM,n=6)
        if j>0:
            g.oval((2.519*sin(j*pi/6),1.221+j%2*.527,2.519*cos(j*pi/6)),
                   (.157,.167,.157),GLASS,6,3)
    _lobby(m,g,0,2.52,1.283,DENIM)
    m.box((0,1.853,2.563),(1.816,.209,.845),SUN)
    _fish(m,0,3.669,2.277,2.938,CORAL)
    m.tube((0,3.732,1.019),(0,3.732,2.235),.102,SEA,n=6)
    for i in range(3):
        m.oval((-1.723-.147*i,3.83+i*.324,1.88),(.104,.12,.112),WATER,7,3)


def _zoo(m,g):
    m.box((0,.105,0),(5.864,.21,5.896),LIME,texture='meadow')
    for s in SIDES:
        x = s*1.857
        m.box((x,1.312,1.892),(.464,2.368,.446),WOOD,texture='wood')
        for z in (-1.583,.026):
            m.tube((x,.19,z),(x,1.565,z),.189,SOIL,n=6)
            m.oval((x,1.783,z),(.937,.859,.828),LEAF if z<0 else LIME,7,4,texture='petals')
        for z in (-2.541,-1.283,0,1.283,2.541):
            m.box((s*2.716,.648,z),(.166,.888,.169),MILK)
        m.box((s*2.716,.892,0),(.201,.124,5.434),CREAM,texture='wood')
        m.box((s*1.746,.731,2.522),(1.987,.174,.151),CREAM,texture='wood')
    m.box((0,2.426,1.892),(4.34,.523,.567),SEA,texture='boards')
    for x in (-1.522,-.971,.971,1.522):
        _panel(g,x,2.426,2.183,.232,.193,GLASS)
    _cat(m,0,2.768,1.982,.936,MELON)
    m.oval((0,.246,-.702),(1.131,.097,1.289),WATER,9,3)
    # A giraffe peeks out beyond the ticket arch, with a clear view over the fence.
    m.oval((1.028,1.336,.728),(.562,.624,.858),SUN,8,4)
    for s in SIDES:
        for t in SIDES:
            x,z = 1.028+s*.312,.728+t*.519
            m.tube((x,.219,z),(x,1.335,z),.116,MELON,.168,6)
    m.tube((1.113,1.493,.949),(1.771,3.927,1.168),.247,SUN,.187,8)
    for i in range(4):
        m.oval((1.232+i*.169,1.951+i*.557,1.229+i*.058),(.116,.16,.075),SOIL,6,3)
    m.oval((1.797,3.953,1.333),(.448,.424,.486),SUN,9,4)
    m.oval((1.791,3.811,1.676),(.34,.282,.346),CREAM,8,4)
    for s in SIDES:
        x = 1.795+s*.236
        m.tube((x,4.118,1.153),(x,4.593,1.159),.057,SOIL,n=5)
        m.oval((x,4.597,1.159),(.115,.111,.114),SOIL,6,3)
        m.oval((x,4.006,1.672),(.069,.091,.064),INK,6,3)


def _monument(m,key):
    if key=='statue':
        m.tube((0,0,0),(0,.424,0),.912,CREAM,.736,9,texture='stone')
        m.tube((0,.412,0),(0,.57,0),.774,SEA,n=10)
        m.oval((0,1.024,-.1),(.48,.599,.511),SUN,9,5)
        for s in SIDES:
            m.oval((s*.286,.722,.331),(.201,.19,.188),MELON,7,3)
        _cat(m,0,1.844,0,.717,MELON)
        m.tube((.421,.899,.171),(.728,1.579,.412),.157,SUN,n=7)
        m.oval((.743,1.596,.426),(.219,.264,.198),MELON,7,4)
    elif key=='billboard':
        for s in SIDES:
            m.box((s*.682,1.123,0),(.123,2.238,.154),SLATE)
        m.box((0,1.954,0),(2.681,1.539,.262),CREAM,.093,texture='boards')
        _panel(m,0,1.954,.143,2.471,1.312,SEA)
        _badge(m,.519,2.208,.152,.314,MELON)
        _fish(m,-.249,1.887,.231,1.543,CORAL)
        for j in range(3):
            _badge(m,-1.069+j*.175,2.098+j*.152,.161,.051,MILK)
    elif key=='watertower':
        for s in SIDES:
            for t in SIDES:
                m.tube((s*.719,0,t*.718),(s*.47,2.419,t*.47),.096,DENIM,n=5)
                m.tube((s*.689,.266,t*.666),(-s*.517,1.818,t*.509),.039,SLATE,n=4)
        m.tube((0,1.982,0),(0,3.496,0),.86,POOL,1.04,12,texture='boards')
        m.tube((0,3.447,0),(0,3.995,0),1.141,CORAL,.136,12,texture='tiles')
        for y,r in ((2.18,.922),(3.269,1.039)):
            m.tube((0,y,0),(0,y+.105,0),r,MILK,n=12)
        _fish(m,0,2.782,1.003,.971,MILK)


def _sign(m):
    letters = {
        'K': ((0,0,0,1),(0,.44,1,1),(0,.5,1,0)),
        'O': ((0,0,0,1),(1,0,1,1),(0,0,1,0),(0,1,1,1)),
        'T': ((0,1,1,1),(.5,0,.5,1)),
        'W': ((0,1,.2,0),(.2,0,.5,.5),(.5,.5,.8,0),(.8,0,1,1)),
        'D': ((0,0,0,1),(0,0,.724,0),(0,1,.724,1),(.724,1,1,.762),(1,.762,1,.238),(1,.238,.724,0))
    }
    m.oval((0,.027,-.13),(3.084,.728,2.325),LEAF,12,4,texture='meadow')
    for i,ch in enumerate('KOTOWOOD'):
        x,y = (i-3.5)*.732,.948+.308*cos((i-3)*.614)
        m.box((x,y,-.217),(.067,2*y,.098),SOIL)
        for a,b,c,d in letters[ch]:
            m.tube((x+.497*(a-.5),y+b*1.021,0),(x+.497*(c-.5),y+d*1.021,0),.101,MILK,n=5)


def _lights(m,g):
    m.box((0,.073,0),(5.729,.147,5.624),STEEL,texture='stone')
    for i in range(5):
        for j in range(4):
            x,z = (i-2)*1.12,(j-1.5)*1.178
            y = 2.781+(.844 if i%2==0 else .237)-j*.307
            m.tube((x,.138,z),(x,.544,z),.235,SLATE,.158,6)
            m.tube((x,.535,z),(x,y,z),.087,STEEL,n=5)
            m.tube((x,y-.069,z),(x,y+.108,z),.112,SLATE,.217,6)
            g.oval((x,y+.326,z),(.274,.327,.274),MILK,6,3)


def _pier(m,g):
    m.box((0,.161,0),(5.779,.322,5.739),WOOD,texture='boards')
    for s in SIDES:
        for t in SIDES:
            z = -.86+t*.516
            m.tube((1.591*s,.317,z),(0,3.418,z),.104,BLUE,n=6)
        for z in (-2.516,.289,2.491):
            x = 2.676*s
            m.tube((x,.264,z),(x,1.118,z),.126,SOIL,n=6,texture='wood')
            g.oval((x,1.206,z),(.168,.181,.168),MILK,6,3)
        m.box((2.676*s,.939,0),(.099,.089,5.014),CREAM)
        x = 1.665*s
        m.box((x,.996,1.901),(1.346,1.348,1.187),SEA,texture='boards')
        _bay(m,g,x,1.135,2.491,1.238,.746)
        _canopy(m,x,1.694,2.492,1.375,CORAL,5)
    m.tube((0,3.418,-1.611),(0,3.418,-.137),.199,MELON,n=9)


def _wheel(m,g):
    # Its local origin is the axle, so the complete assembly can rotate as one.
    for i in range(12):
        a,b = tau*i/12,tau*(i+1)/12
        x,y = cos(a),sin(a)
        m.tube((0,0,0),(x*2.414,y*2.414,0),.05,CREAM,n=4)
        for r,c in ((1.821,SUN),(2.334,CORAL)):
            m.tube((x*r,y*r,0),(r*cos(b),r*sin(b),0),.067,c,n=5)
        co = [POOL,CORAL,SUN,PURPLE][i%4]
        p,q = x*2.452,y*2.452
        m.tube((p,q,-.324),(p,q,.324),.361,co,n=10,texture='canvas')
        g.tube((p,q,-.332),(p,q,.332),.244,GLASS,n=8)
        g.oval((2.317*cos(a+pi/12),2.317*sin(a+pi/12),0),(.091,.091,.091),MILK,5,3)
    m.tube((0,0,-.417),(0,0,.417),.569,SEA,n=12)
    _fish(m,0,0,.463,.729,MELON)

def _bowl(m,g):
    m.box((0,.079,0),(5.774,.158,5.631),WOOD,texture='boards')
    for i, col in enumerate((CREAM,SEA,FOAM,BLUE,CREAM,DENIM)):
        r = 2.71-.299*i
        z = -2.218+.193*i
        m.prism([(r*cos(pi*j/16), .29+r*sin(pi*j/16)) for j in range(17)],z-.516,z,
                col,texture='stone')
        if i%2==0:
            for j in range(7):
                a = pi*(j+.5)/7
                _badge(g,(r-.139)*cos(a),.29+(r-.139)*sin(a),z+.025,.085,GLASS,7)
    m.box((0,.348,-1.633),(5.531,.381,2.38),SUN,texture='boards')
    for j in range(3):
        for s in SIDES:
            m.box((s*1.485,.334+.097*j,.369+.908*j),(2.391,.349,.415),CORAL,texture='wood')


def _observatory(m,g):
    _shell(m,5.418,1.956,3.073,-.364,CREAM,SEA)
    for s in SIDES:
        _bay(m,g,s*1.996,1.013,1.173,1.163,1.114)
        _bay(m,g,0,1.012,2.709,1.831,.953,s*pi/2)
        m.tube((s*1.973,1.922,-.446),(s*1.973,2.499,-.446),.924,MILK,n=10)
        m.oval((s*1.973,2.462,-.446),(.949,.87,.949),SEA,10,5)
    m.box((0,1.563,.424),(2.578,3.126,3.126),CREAM,texture='stone')
    _lobby(m,g,0,1.987,1.277,SEA)
    _bay(m,g,0,2.411,1.987,1.532,.796)
    m.tube((0,3.034,.253),(0,3.296,.253),1.436,DEEP,n=14)
    m.oval((0,3.24,.253),(1.389,1.415,1.389),POOL,14,7)
    m.tube((.284,3.707,.821),(.975,4.506,2.113),.217,INK,.293,9)
    m.tube((.949,4.469,2.067),(1.053,4.595,2.244),.338,MELON,n=9)


def _pagoda(m,g):
    _shell(m,5.084,2.666,3.842,-.245,CORAL,BRICK,'boards')
    _lobby(m,g,0,1.676,1.509,INK)
    for j in range(3):
        y = 2.639+j*1.113
        w = 3.005-j*.664
        d = 2.418-j*.439
        _hip(m,-.245,y,w,d,y+.784,w*.615,d*.566,SEA)
        m.box((0,y,-.245),(w*2,.128,d*2),MELON)
        if j<2:
            m.box((0,y+.799,-.245),(w*1.266,.866,d*1.159),BRICK,texture='boards')
            _front(m,g,w*1.188,d*.5795-.245,y+.92,.507,4,.486,CREAM,1)
        for s in SIDES:
            for t in SIDES:
                m.tube((s*(w-.531),y,t*d-.245),(s*(w+.118),y+.391,t*d-.245),.141,MELON,.031,5)
    for s in SIDES:
        _bay(m,g,1.542*s,1.341,1.676,1.175,1.292)
        m.tube((2.275*s,0,1.911),(2.275*s,2.656,1.911),.167,MELON,n=8)
        g.oval((1.112*s,2.124,2.001),(.256,.317,.256),MILK,7,4)
    _emblem(m,'chinese',0,2.225,1.973,.513,BRICK)


def _concert(m,g):
    _shell(m,4.692,2.168,3.412,-.292,STEEL,BLUE)
    _lobby(m,g,0,1.414,1.553,INK)
    for s in SIDES:
        _bay(m,g,s*1.602,1.08,1.414,1.316,1.412)
    # Curved sails lean away from the glass lobby.
    for i in range(5):
        h = (3.191,4.131,5.451,4.591,3.512)[i]
        x = (i-2)*1.047
        a = -.381+.671*sin(2*i)
        outline = [(x-.481,1.72),(x+.48,1.72)]
        for j in range(6):
            t = j/5
            outline.append((x+.48+.408*t*t,1.72+(h-1.72)*t))
        outline += [(x-.447,h*.795),(x-.633,h*.613)]
        m.prism(outline,a-1.886,a+1.861,MILK if i%2==0 else SKY,texture='stone')
    _emblem(m,'theater',0,2.187,2.313,.683,BLUE)


def _capitol(m,g):
    m.box((0,.913,0),(5.274,1.826,4.711),CREAM,.189,texture='plaster')
    _lobby(m,g,0,2.356,1.568,SEA)
    for s in SIDES:
        _bay(m,g,1.663*s,.947,2.356,1.359,1.105)
    for j in range(6):
        y = 1.821+j*.816
        m.tube((0,y,-.137),(0,y+.846,-.137),2.006,SEA,n=14)
        m.tube((0,y,-.137),(0,y+.173,-.137),2.318,MILK,n=14)
        for i in range(14):
            a = tau*i/14
            angle = a+pi/14
            _panel(g, .137*sin(angle),y+.462,1.974-.137*cos(angle),.696,.462,GLASS,angle)
    m.tube((0,6.717,-.137),(0,6.976,-.137),2.347,MILK,n=14)
    m.tube((0,6.931,-.137),(0,7.386,-.137),1.143,CORAL,n=12)
    _mast(m,7.386,0,-.137)


def _stadium(m,g):
    m.box((0,.079,0),(5.977,.158,5.045),LIME,texture='meadow')
    for s in SIDES:
        _stripe(m,s*1.933,.163,0,.065,2.398,MILK)
        _stripe(m,0,.163,s*1.178,3.853,.064,MILK)
        for j in range(4):
            h = .46+j*.364
            m.box((0,h/2,s*(1.576+.342*j)),(5.217,h,.372),DENIM if j==3 else (CORAL,SKY,MELON)[j],texture='stone')
        for t in SIDES:
            m.box((s*2.694,1.45,t*1.838),(.144,2.9,.146),STEEL)
            m.box((s*2.694,2.863,t*1.838),(.375,.638,1.144),INK)
            for i in range(3):
                g.box((s*2.694,2.863,t*1.838+.343*(i-1)),(.392,.483,.255),GLASS)
        m.box((s*2.351,.792,0),(.875,1.584,2.849),BLUE,texture='brick')
    _stripe(m,0,.163,0,.046,2.386,MILK)
    m.tube((0,.162,0),(0,.171,0),.511,MILK,n=16)
    m.tube((0,.171,0),(0,.181,0),.455,LEAF,n=16)
    _lobby(m,g,0,2.798,1.34,SEA)


def _getty(m,g):
    m.box((0,.182,0),(5.96,.364,5.672),CREAM,texture='stone')
    for j in range(4):
        x,z = ((-1.427,-1.388),(1.143,-1.403),(-1.264,1.052),(1.417,.617))[j]
        h = (2.979,4.133,2.184,2.863)[j]
        m.box((x,h/2,z),(2.172,h,2.081),MILK,texture='stone')
        m.box((x,h,z),(2.303,.128,2.21),MELON)
        _bay(m,g,x,h-.66,z+1.04,1.951,.907,frame=CREAM,divisions=3)
        _bay(m,g,z if x<0 else -z,h-.66,abs(x)+1.085,1.897,.907,
             -pi/2 if x<0 else pi/2,CREAM)
    _lobby(m,g,-1.264,2.092,1.241,SEA)
    _bed(m,1.442,.502,2.295,1.862)


def _lookout(m,g):
    m.tube((0,0,0),(0,.325,0),1.276,SEA,n=10)
    m.tube((0,.313,0),(0,4.417,0),.82,CREAM,.415,9,texture='brick')
    m.tube((0,4.289,0),(0,4.735,0),.567,SEA,1.257,10)
    g.tube((0,4.735,0),(0,5.451,0),1.195,GLASS,1.257,10)
    m.tube((0,5.433,0),(0,5.711,0),1.434,MELON,1.164,10)
    _cat(m,0,6.238,0,1.113,CORAL)
    _door(m,g,0,.325,.786,SEA)

def build(kit):
    addresses = set()

    def register(key, builder, *args, windows=True):
        if key in addresses:
            raise ValueError(f'Duplicate district asset: {key}')
        addresses.add(key)
        m = kit(key)
        g = kit(key+'_glass') if windows else None
        builder(m, g, *args)
        if not m.faces or (windows and not g.faces):
            raise ValueError(f'Empty district asset: {key}')

    for builder, keys in (
        (_home, ('trailer','bungalow','townhouse','cottage','villa','mansion')),
        (_tower, ('apartments','condo','itoffice','office','exchange','gamestudio','datacenter','tvcenter','lab')),
        (_shop, SHOPS),
        (_office, WORK),
        (_hall, ('supermarket','mall','restaurant','market','studio','theater','museum',
                 'university','bank','courthouse','bowling')),
        (_garage_shop, ('taxidepot','busstation','carwash','autorepair','cardealer','gasstation','metro')),
        (_industry, ('factory','clothing','warehouse','recycling','powerplant','waterplant','solar'))
    ):
        for key in keys:
            register(key,builder,key,windows=key not in ('waterplant','solar'))
    for key,builder in (
        ('airport',_airport), ('platform',_platform), ('surf',_surf), ('zoo',_zoo), ('aquarium',_aquarium),
        ('urban_light',_lights), ('pier_wheel',_pier), ('bowl',_bowl),
        ('observatory',_observatory), ('chinese',_pagoda), ('concert',_concert),
        ('capitol',_capitol), ('stadium',_stadium), ('getty',_getty), ('tower',_lookout)
    ):
        register(key,builder)
    register('tacotruck',_caravan,True)
    register('boatdock',_waterfront,False,windows=False)
    register('marina',_waterfront,True)
    register('garage',_parking,True)
    register('parking',_parking,False,windows=False)
    register('construction',_crane,False)
    register('cargoport',_crane,True)
    _wheel(kit('pier_capsules'),kit('pier_capsules_glass'))
    landing = kit('helipad')
    landing.tube((0,0,0),(0,.169,0),1.489,SLATE,1.413,16,texture='stone')
    _pad(landing,0,.232,0,1.413)
    _field(kit('wheat'),False)
    _field(kit('cottonfield'),True)
    _skate(kit('skatepark'))
    _court(kit('tennis'),True)
    _court(kit('volleyball'),False)
    _playground(kit('playground'))
    _cushion(kit('cushion'))
    _sign(kit('sign'))
    for key in ('statue','billboard','watertower'):
        _monument(kit(key),key)
