"""Kotograd's cartoon cats. Local +Z points toward the nose.

The pivots belong to people_actor.gd. Each part is a single mesh, including
the features painted into the head's faces. The camera inks every silhouette
in town in the same pass, so characters need no extra outline geometry.
"""
from math import cos, sin, tau


# Keep the dye swatches in sync with people_actor.gd.
FUR, STRIPE, PATCH = 'ffab47', 'ce532b', '674962'
CLOTH, SATIN = '19334b', '355975'
MILK, INK, BLOOM = 'fff1cd', '43283a', 'ff8173'
CORAL, GOLD = 'dc453a', 'ffb638'


# The face shader reads the unused alpha byte. 255 = still, 0..127 =
# centreline of an eye stroke in millimetres, relative to -64 mm.
EAR, WHISKER, CHEEK, NOSE, MOUTH, TONGUE = range(128, 134)


def ring(y, rx, rz, n, z=0.0):
    return [(rx * sin((i-.5)*tau/n), y, z + rz * cos((i-.5)*tau/n)) for i in range(n)]


def band(m, lower, upper, color):
    for i in range(len(lower)):
        m.face([lower[i-1], lower[i], upper[i], upper[i-1]], color, texture='twill' if color==CLOTH else None)


def lathe(m, rows, n=12):
    """Horizontal rings, with each row specifying the paint below it."""
    previous = None
    for y, rx, rz, z, color in rows:
        row = ring(y, rx, rz, n, z)
        if previous is None:
            m.face(row[::-1], color)
        else:
            band(m, previous, row, color)
        previous = row
    m.face(previous, color)


def ear(m, s, pattern):
    fur = STRIPE if pattern=='mask' or (pattern=='patch' and s<0) else FUR
    width = 1.1 if pattern=='bald' else 1
    edge = [(.116,.284),(.525,.072),(.529,.493),(.499,.562),(.449,.564)]
    if pattern=='fold':
        edge = [(.16,.29),(.391,.42),(.568,.29),(.484,.18)]
    m.prism([(s*x*width,y) for x,y in edge],-.214,.196,fur,bevel=.047)
    if pattern!='fold':
        m.prism([(s*x*width,y) for x,y in ((.289,.305),(.46,.22),(.458,.463),(.426,.457))],
                .188,.21,BLOOM,bevel=.009)


def head(m, pattern):
    # A broad, soft trapezoid. A low flat band across the cheeks makes a
    # natural drawing surface for the expression, including in profile.
    profile = [(-.39,.24,.186),(-.363,.42,.294),(-.301,.542,.379),
               (-.172,.612,.449),(-.036,.623,.449),(.115,.585,.449),
               (.232,.521,.391),(.317,.422,.298),(.362,.312,.196),(.38,.187,.117)]
    rows = []
    for j,(y,rx,rz) in enumerate(profile):
        row = []
        for i in range(24):
            a = (i-.5)*tau/24
            h = y
            if j==3 and cos(a)>.58:
                h = -.078 - .142*abs(sin(a))**1.75
            row.append((rx*sin(a),h,rz*max(-1,min(1,cos(a)/.79))))
        rows.append(row)
    m.face(rows[0][::-1],MILK)
    for j,(lower,upper) in enumerate(zip(rows,rows[1:])):
        for i in range(24):
            sector = i if i<=12 else i-24
            color = markings(pattern, sector, j)
            if j==2 and abs(sector)<=3:
                color=MILK
            if pattern=='tabby' and j==5 and abs(sector) in (0,2,10,12):
                color=FUR
            a,b,c,d=lower[i],lower[(i+1)%24],upper[(i+1)%24],upper[i]
            if j==5 and abs(sector) in (0,2,10,12) and pattern=='tabby':
                cut = .26 if abs(sector) in (0,12) else .58
                p = tuple(a[k]+(d[k]-a[k])*cut for k in range(3))
                q = tuple(b[k]+(c[k]-b[k])*cut for k in range(3))
                m.face([a,b,q,p],FUR, texture='coat')
                m.face([p,q,c,d],STRIPE, texture='coat')
            else:
                m.face([a,b,c,d],color, texture='coat' if pattern != 'bald' and color != MILK else None)
    m.face(rows[-1], FUR)
    for s in (-1,1):
        first = len(m.vertices)
        ear(m,s,pattern)
        m.tag(first,EAR)
        # Cheek dashes, short comic whiskers.
        first = len(m.vertices)
        m.oval((s*.343,-.106,.446),(.066,.033,.016),BLOOM,n=10,rings=4)
        m.tag(first,CHEEK)
        first = len(m.vertices)
        for k in [-1,1]:
            m.tube((s*.436,-.116+k*.035,.421),(s*.681,-.124+k*.072,.284),
                   .0175,INK,r2=.014,n=6)
        m.tag(first,WHISKER)
    # A dark button nose above a tiny smiling open mouth and pink tongue.
    first = len(m.vertices)
    m.prism([(-.044,-.066),(-.037,-.052),(.037,-.052),(.044,-.066),(0,-.104)],
            .447,.465,INK,bevel=.005)
    m.tag(first,NOSE)
    first = len(m.vertices)
    m.prism([(-.104,-.115),(-.071,-.126),(0,-.103),(.071,-.126),(.104,-.115),
             (.084,-.185),(.052,-.212),(0,-.223),(-.052,-.212),(-.084,-.185)],
            .394,.456,INK)
    m.tag(first,MOUTH)
    first = len(m.vertices)
    m.prism([(-.062,-.178),(-.037,-.158),(0,-.155),(.037,-.158),(.062,-.178),
             (.039,-.2),(0,-.205),(-.039,-.2)],.453,.461,BLOOM)
    m.tag(first,TONGUE)


def eyes(m, lashes):
    # Keep the stroke legible even when the arch flattens to a dash.
    def stroke(a, b, r=.024, r2=None):
        first = len(m.vertices)
        m.tube(a,b,r,INK,r2=r2,n=6)
        m.tag(first,64+round(a[1]*1000))
        m.tag(first+6,64+round(b[1]*1000))

    for s in [-1,1]:
        arc = [(s*x,y,.461) for x,y in
               ((.146,-.033),(.18,.006),(.211,.025),(.241,.031),
                (.271,.025),(.302,.006),(.331,-.033))]
        if lashes:
            stroke((s*.307,-.004,.461),(s*.352,.013,.461),.016,.01)
        for a,b in zip(arc,arc[1:]):
            stroke(a,b)
        for pt in arc:
            first = len(m.vertices)
            m.oval(pt,(.024,.024,.024),INK,n=6,rings=3)
            m.tag(first,64+round(pt[1]*1000))


def markings(pattern, sector, j):
    """Paint the facets themselves. Sector 0 is the nose, 12 the nape."""
    i = abs(sector)
    if pattern == 'patch':
        if 3 <= j and (3 if j < 6 else 2) <= i <= (9 if j < 6 else 11):
            return STRIPE if sector < 0 else PATCH
    elif pattern == 'tux':
        if j < 3 or (i == 0 and j <= 4):
            return MILK
    elif pattern == 'mask':
        if (j in (3,4,5) and i <= 3) or (j == 6 and i in (1,2)):
            return STRIPE
    elif pattern == 'spots':
        if (j in (3,5) and i in (4,7,10)) or (j in (4,6) and i in (5,8,11)):
            return STRIPE
    elif pattern == 'tabby':
        # Three long brushstrokes over the crown, two flashes on each cheek.
        if j >= 6 and i in (0,2,10,12) or j == 5 and i == 12:
            return STRIPE
        if j in (3,5) and 5 <= i <= 7:
            return STRIPE
    if j == 0 or (j == 1 and i < 6) or (j == 2 and i < 3):
        return MILK
    return FUR


def tail(m):
    # One swept volume with a slight sideways curl. No intersecting end caps.
    path = [(0,0,0,.073,STRIPE), (.025,.001,-.15,.077,STRIPE),
            (.057,.035,-.308,.081,FUR), (.09,.115,-.45,.086,STRIPE),
            (.126,.237,-.532,.09,FUR), (.163,.344,-.548,.094,STRIPE),
            (.185,.423,-.528,.096,FUR), (.197,.496,-.471,.091,MILK),
            (.202,.531,-.408,.067,MILK), (.205,.55,-.371,.034,MILK)]
    previous = None
    for i,(x,y,z,r,color) in enumerate(path):
        a, b = path[max(i-1,0)], path[min(i+1,len(path)-1)]
        dy, dz = b[1]-a[1], b[2]-a[2]
        length = (dy*dy + dz*dz)**.5
        row = []
        for j in range(8):
            angle = tau*j/8
            h = r*sin(angle)/length
            row.append((x+r*cos(angle), y+dz*h, z-dy*h))
        if previous is None:
            m.face(row[::-1], color)
        else:
            band(m, previous, row, color)
        previous = row
    m.face(previous, MILK)


def suit(m):
    # A satin shawl collar, warm white bib and a coral silk bow.
    lathe(m, [(.222,.288,.261,0,CLOTH), (.254,.328,.295,0,CLOTH),
              (.32,.326,.293,0,CLOTH), (.57,.295,.263,0,CLOTH),
              (.646,.301,.271,0,SATIN), (.689,.264,.246,0,MILK),
              (.751,.233,.202,0,MILK)], n=16)
    m.prism([(-.173,.673),(.173,.673),(0,.326)],.225,.301,MILK)
    for s in (-1,1):
        lapel = [(.172,.69),(.243,.59),(.188,.566),(.214,.517),(0,.319)]
        m.prism([(s*x,y) for x,y in lapel],.153,.318,SATIN, bevel=.009)
        m.prism([(s*x,y) for x,y in ((.011,.615),(.177,.67),(.176,.506),(.011,.565))],
                .301,.385,CORAL, bevel=.016)
        m.tube((s*.062,.416,-.288),(s*.135,.245,-.278),.014,SATIN,n=5)
        m.oval((s*.117,.416,-.266),(.024,.024,.021),GOLD,n=6,rings=4)
    m.oval((0,.584,.384),(.049,.055,.036),'ac3241',n=8,rings=4)
    for y in (.398,.478):
        m.oval((0,y,.31),(.018,.018,.016),INK,n=6,rings=4)
    m.oval((0,.272,.296),(.032,.032,.019),GOLD,n=8,rings=4)
    # The town's enamel fish clasp is on the back of the jacket.
    m.prism([(-.087,.515),(-.123,.573),(-.123,.457)],-.294,-.26,GOLD)
    m.prism([(-.091,.515),(-.031,.561),(.04,.561),(.111,.515),(.04,.469),(-.031,.469)],
            -.295,-.26,GOLD,bevel=.008)
    m.oval((.055,.524,-.297),(.011,.011,.007),INK,n=6,rings=3)


def build(kit):
    for pattern in ('tabby','patch','spots','fold','bald','mask','tux'):
        head(kit('cat_head' if pattern == 'tabby' else 'cat_head_'+pattern), pattern)
    eyes(kit('cat_eyes'), False)
    eyes(kit('cat_eyes_lash'), True)
    tail(kit('cat_tail'))
    suit(kit('cat_jacket'))

    arm = kit('cat_arm')
    lathe(arm, [(-.392,.06,.062,.015,MILK), (-.356,.105,.104,.015,MILK),
                (-.305,.118,.116,.015,MILK), (-.264,.11,.11,.007,MILK),
                (-.254,.124,.121,0,MILK), (-.214,.124,.121,0,MILK),
                (-.192,.12,.117,0,CLOTH), (-.081,.118,.114,0,CLOTH),
                (-.019,.089,.092,0,CLOTH), (.003,.048,.045,0,CLOTH)], n=8)
    arm.oval((0,-.235,.118),(.022,.02,.014),GOLD,n=6,rings=3)
    leg = kit('cat_leg')
    lathe(leg, [(-.36,.117,.141,.057,MILK), (-.325,.142,.176,.057,MILK),
                (-.272,.142,.175,.057,MILK), (-.20,.12,.132,.029,MILK),
                (-.174,.122,.119,0,CLOTH), (-.04,.12,.114,0,CLOTH),
                (.036,.071,.071,0,CLOTH)], n=10)
    leg.oval((0,-.360,.052),(.071,.006,.064),BLOOM,n=8,rings=3)
