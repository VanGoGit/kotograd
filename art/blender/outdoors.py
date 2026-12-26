"""Shared street furniture, play equipment and shore details in metres."""
from math import cos, sin, pi, tau

CREAM, OAK, HONEY, ROSE = 'fff1cd', 'a55837', 'ffb444', 'f35f4f'
SEA, MINT, INK, SLATE = '138787', '6cd8bc', '31324d', '789caa'


def play(kit):
    # The moving part rotates around the axle. Its ropes clear the whiskers
    # and taper to the hand holds just above the padded wooden seat.
    frame = kit('out_swing_frame')
    seat = kit('out_swing')
    frame.box((0, 0, 0), (2.31, .178, .194), ROSE, .036, texture='wood')
    for s in (-1, 1):
        for d in (-1, 1):
            frame.tube((s*.986, 0, 0), (s*.986, -2.52, d*.91), .075, SEA, .095, n=8)
            frame.tube((s*.986, -2.35, d*.846), (s*.986, -2.53, d*.91), .103, MINT, .112, n=8)
        frame.tube((s*.986, 0, -.125), (s*.986, 0, .125), .116, HONEY, n=10)
        frame.tube((s*.986, 0, .125), (s*.986, 0, .14), .064, CREAM, n=8)
        frame.box((s*1.097, 0, 0), (.04, .18, .195), CREAM)
        frame.tube((s*.645, -.03, 0), (s*.645, -.152, 0), .066, SEA, n=8)
        seat.tube((s*.645, -.06, 0), (s*.645, -1.375, 0), .023, OAK, n=6)
        for z in (-.162, .162):
            seat.tube((s*.645, -1.375, 0), (s*.59, -1.86, z), .023, OAK, n=6)
        seat.oval((s*.645, -1.375, 0), (.06, .076, .06), HONEY, 8, 4)
        seat.tube((s*.62, -1.536, .06), (s*.42, -1.536, .078), .04, SEA, n=8)
        seat.tube((s*.441, -1.536, .078), (s*.441, -1.71, .078), .04, ROSE, n=8)
        seat.oval((s*.441, -1.71, .078), (.053, .053, .053), CREAM, 7, 3)
    seat.box((0, -1.933, 0), (1.356, .098, .48), OAK, .034, texture='wood')
    seat.box((0, -1.871, 0), (1.105, .078, .465), ROSE, .032, texture='canvas')
    for x in (-.493, -.436, .436, .493):
        seat.box((x, -1.869, 0), (.033, .081, .468), CREAM)

    tile = kit('out_domino')
    tile.box((0, 0, 0), (.135, .038, .074), CREAM, .009)
    tile.box((0, .02, 0), (.004, .003, .064), OAK)
    for x, z in ((-.043, -.013), (-.024, .013), (.032, 0)):
        tile.tube((x, .019, z), (x, .022, z), .009, INK, n=6)

    racket = kit('out_racket')
    racket.tube((0, -.23, 0), (0, .103, 0), .032, INK, .024, n=8)
    for s in (-1, 1):
        racket.tube((0, .078, 0), (0, .225, s*.104), .017, ROSE, n=6)
    for i in range(16):
        def rim(angle):
            return 0, .421 + .226*cos(angle), .185*sin(angle)
        racket.tube(rim(i*tau/16), rim((i+1)*tau/16), .019, CREAM if i in (0, 7, 8, 15) else ROSE, n=5)
    for i in range(-2, 3):
        length = (1 - (i/3)**2)**.5
        racket.box((0, .421, i*.061), (.009, .45*length, .009), CREAM)
        racket.box((0, .421+i*.074, 0), (.009, .009, .37*length), CREAM)
    kit('out_tennis_ball').oval((0, 0, 0), (.084,)*3, 'd5e75f', 9, 5)
    ball = kit('out_volleyball')
    ball.oval((0, 0, 0), (.156,)*3, CREAM, 12, 8)
    ball.tube((0, -.061, 0), (0, .061, 0), .155, ROSE, n=12)
    ball.tube((0, .027, 0), (0, .044, 0), .157, HONEY, n=12)

    skate = kit('out_skate')
    skate.prism([(-.506,.064),(-.389,.003),(.389,.003),(.506,.064),(.49,.1),
                 (.37,.045),(-.37,.045),(-.49,.1)], -.176, .176, SEA, .014)
    skate.box((0,.048,0), (.73,.01,.34), INK)
    for s in (-1, 1):
        skate.tube((s*.274,-.045,-.155), (s*.274,-.045,.155), .043, SLATE, n=7)
        for d in (-1, 1):
            skate.tube((s*.274,-.049,d*.106),(s*.274,-.049,d*.185),.077,HONEY,n=10)
            skate.tube((s*.274,-.049,d*.184),(s*.274,-.049,d*.19),.04,ROSE,n=8)
        skate.box((s*.277,0,0), (.059,.09,.075), SLATE)
        skate.box((s*.322,.055,0), (.033,.009,.324), CREAM)
    board = kit('out_surf')
    # Rounded longboard with a wraparound pinstripe and a single fin.
    for y, h, x, z, color in ((-.02,.058,.937,.265,ROSE),(.006,.051,.937,.265,CREAM),
                              (.016,.05,.916,.239,MINT)):
        board.oval((0,y,0), (x,h,z), color, 18, 5)
    board.oval((0,.04,0), (.856,.034,.034), HONEY, 12, 4)
    board.prism([(-.736,0),(-.79,-.193),(-.661,-.132),(-.533,0)],-.019,.019,SEA)

    pole = kit('out_fishing')
    a, b = (.245,.687,1.105), (.325,1.781,2.563)
    pole.tube(a,b,.033,OAK,.013,n=7)
    pole.tube((.241,.632,1.033),(.26,.9,1.389),.046,INK,n=8)
    pole.tube((.21,.823,1.415),(.302,.823,1.415),.068,HONEY,n=10)
    pole.tube(b,(.325,-.015,2.563),.006,CREAM,n=4)
    cork = kit('out_bobber')
    cork.oval((0,0,0),(.081,.121,.081),ROSE,9,5)
    cork.tube((0,-.041,0),(0,.021,0),.081,CREAM,n=9)
    cork.tube((0,.105,0),(0,.17,0),.02,HONEY,n=6)


def roadside(kit):
    light = kit('out_traffic')
    light.tube((0,0,0),(0,.22,0),.088,INK,.064,n=7)
    light.tube((0,.22,0),(0,1.27,0),.04,SLATE,n=7)
    light.box((0,1.434,0),(.259,.605,.183),INK,.034)
    light.box((0,1.434,-.088),(.215,.506,.025),SEA)
    for i in range(3):
        y = 1.599 - .164*i
        light.box((0,y+.082,.134),(.201,.025,.113),INK)
        light.tube((0,y,.09),(0,y,.106),.073,'435572',n=10)
    for s in (-1,1):
        light.prism([(s*.029,1.724),(s*.115,1.815),(s*.114,1.687)],-.064,.062,INK)
        light.prism([(s*.046,1.73),(s*.098,1.784),(s*.097,1.73)],.062,.065,ROSE)
    kit('out_lens').tube((0,0,-.5),(0,0,.5),.5,'ffffff',n=10)

    gate = kit('out_gate')
    gate.box((0,.37,0),(.183,.74,.238),HONEY,.021)
    gate.box((0,.632,0),(.21,.23,.269),INK,.018)
    gate.box((0,1.047,0),(.049,.811,.058),SLATE)
    for s in (-1,1):
        gate.box((0,1.322,0),(.534,.077,.075),CREAM,rot=(0,0,s*pi/4))
        gate.tube((.119*s,.982,-.084),(.119*s,.982,.103),.108,INK,n=10)
        gate.box((s*.15,1.47,.04),(.09,.078,.01),ROSE,rot=(0,0,s*pi/4))
    boom = kit('out_boom')
    for i in range(6):
        boom.box((.189+.378*i,0,0),(.378,.082,.075),CREAM if i%2 else ROSE)
    boom.tube((0,0,-.049),(0,0,.049),.067,HONEY,n=8)

    sign = kit('out_ramp')
    sign.box((0,.672,0),(.048,1.344,.048),SLATE)
    sign.box((0,1.28,0),(.729,.487,.068),CREAM,.028)
    sign.box((0,1.28,0),(.676,.439,.072),SEA,.02)
    for s in (-1,1):
        sign.box((.084*s,1.348,0),(.235,.06,.095),CREAM,rot=(0,0,-s*pi/4))
    sign.box((0,1.26,0),(.058,.251,.095),CREAM)
    for name in ('driveway','entrance'):
        m = kit('out_'+name)
        m.box((0,0,0),(1.634,.054,1),'afaab0',texture='tar')
        for s in (-1,1):
            m.box((.834*s,.022,0),(.096,.067,1),CREAM)
        if name == 'entrance':
            for i in range(5):
                m.box((.32*(i-2),.035,-.36),(.18,.012,.061),CREAM)
            for s in (-1,1):
                m.box((.162*s,.035,.142),(.443,.014,.081),HONEY,rot=(0,s*pi/4,0))


def terrace(kit):
    works = kit('out_scaffold')
    for s in (-1,1):
        for d in (-1,1):
            x,z = s*1.52,d*1.52
            works.box((x,1.6,z),(.078,3.2,.078),HONEY)
            for j in range(3):
                works.box((x,.122+j*.19,z),(.087,.091,.087),INK)
        works.box((s*1.52,2.1,0),(.103,.109,3.13),HONEY)
        works.tube((s*1.52,.07,-1.52),(s*1.52,2.1,1.52),.038,INK,n=4)
        works.box((0,3.14,s*1.52),(3.13,.11,.103),HONEY)
        works.box((0,.505,s*1.52),(3.13,.245,.097),ROSE)
        for i in range(8):
            works.box(((i-3.5)*.38,.505,s*1.52),(.175,.251,.105),CREAM)

    table = kit('out_table')
    table.tube((0,0,0),(0,.642,0),.113,OAK,.075,n=9)
    table.tube((0,0,0),(0,.079,0),.315,SEA,.279,n=11)
    table.tube((0,.576,0),(0,.646,0),.551,OAK,n=16,texture='wood')
    table.tube((0,.646,0),(0,.668,0),.556,CREAM,n=16)
    for s in (-1,1):
        x = .321*s
        table.tube((x,.668,0),(x,.683,0),.138,MINT,n=12)
        table.tube((x,.682,0),(x,.852,0),.071,'c393dd',.104,n=10)
        table.tube((x,.839,0),(x,.858,0),.108,CREAM,n=10)
        table.tube((x,.858,0),(x,.86,0),.093,'784538',n=10)
        table.oval((x,.86,0),(.042,.004,.028),CREAM,8,3)
        table.oval((x,.771,s*.1),(.025,.051,.042),'c393dd',7,4)
    kit('out_steam').oval((0,0,0),(.046,)*3,CREAM,6,3)

    for count in range(1,5):
        m = kit('out_stock_'+str(count))
        for j in range(count):
            x,y = (j%2)*.433, (j//2)*.334+.165
            m.box((x,y,0),(.418,.328,.333),OAK,.018,texture='wood')
            m.box((x,y,0),(.355,.237,.34),'ef6352')
            m.box((x,y+.16,0),(.347,.021,.26),'ef6352')
            m.box((x,y,0),(.052,.347,.35),CREAM)
            m.box((x,y,0),(.422,.058,.357),HONEY)
    flags = kit('out_bunting')
    for s in (-1,1):
        flags.tube((6.8*s,0,0),(6.8*s,3.588,0),.077,OAK,n=6)
        flags.oval((6.8*s,3.622,0),(.117,)*3,HONEY,7,4)
    prev = (-6.8,3.455,0)
    for i in range(1,17):
        p = (13.6*i/16-6.8,3.455-.779*sin(pi*i/16),0)
        flags.tube(prev,p,.022,INK,n=4)
        tip = ((prev[0]+p[0])/2,(prev[1]+p[1])/2-.503,.118)
        tint = ('ff6b8b',HONEY,'7fc4e8',MINT,'c8a8ff')[i%5]
        for face in ([prev,p,tip],[p,prev,tip]):
            flags.face(face,tint,texture='canvas')
        prev = p

    box = kit('out_herbs')
    box.box((0,.16,0),(.79,.32,.24),'bc6140',.021,texture='wood')
    box.box((0,.30,0),(.84,.1,.31),CREAM)
    for j in range(5):
        x,y = (j-2)*.15,.42+.047*sin(j)
        box.oval((x,y-.043,0),(.137,.111,.12),'59964b',6,3)
        box.oval((x,y+.048,.044),(.082,.083,.073),ROSE if j%2 else HONEY,6,3)
        box.oval((x,y+.062,.109),(.034,.031,.026),CREAM,5,3)

    library = kit('out_bookcase')
    library.box((.98,.33,-.07),(.51,.66,.29),OAK,texture='wood')
    library.box((.98,.48,.083),(.43,.32,.04),INK)
    for j,tint in enumerate((ROSE,CREAM,MINT,HONEY)):
        h = .24-j%3*.04
        library.box((.83+j*.102,.32+h*.5,.099),(.082,h,.12),tint)
        library.box((.83+j*.102,.35,.16),(.079,.012,.01),CREAM)
    library.box((.98,.69,-.02),(.58,.08,.40),SEA,.016)

    deck = kit('out_deck')
    for j in range(10):
        deck.box((0,.014,(j-4.5)*.316),(3.13,.036,.304),'e2ad7f' if j%3 else 'da986e',texture='wood')
    deck.box((0,.041,1.17),(1.09,.019,.76),CREAM,texture='canvas')
    for s in (-1,1):
        deck.box((.42*s,.057,1.17),(.07,.018,.71),ROSE)
    link = kit('out_gallery')
    link.box((1.6,.72,0),(1.48,1.44,1.86),'f5cd91',texture='plaster')
    link.box((1.6,1.48,0),(1.6,.13,2.09),SEA,texture='tiles')
    for s in (-1,1):
        link.box((1.6,1.12,s*.945),(.57,.48,.066),INK)
        link.box((1.6,1.12,s*.979),(.48,.4,.017),'6dabbd')
        link.box((1.6,1.12,s*.993),(.046,.415,.019),CREAM)


def build(kit):
    play(kit)
    roadside(kit)
    terrace(kit)
