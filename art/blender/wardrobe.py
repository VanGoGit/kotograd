"""Mix-and-match tailoring and hand props. Coordinates match the cats.py rig.

Only the cut is modelled here. people_clothes.gd maps the four cloth swatches
to a resident's own dyes. The front is +Z, and hand props rest on local Y=0.
"""
from math import cos, sin, tau, pi


COAT, TRIM, COLLAR, PANTS = '187f94', '244a69', 'fff2bc', '454066'
CREAM, RED, YELLOW, INK, PINK = 'fff6df', 'e54a4d', 'ffc338', '332c48', 'ff8f99'
MINT, TEAL, SKY, LEAF = '9be4ce', '24847d', '69cce3', '62aa57'
BROWN, BREAD, HONEY, PAPER = '884438', 'f39842', 'ffce74', 'fff3d4'


def _turn(m, rows, depth=1., n=12, cloth=None):
    """Joined rings with the row colour applied below the seam."""
    last = None
    for y, r, color in rows:
        row = [(r*sin(i*tau/n-pi), y, depth*r*cos(i*tau/n-pi)) for i in range(n)]
        if last is None:
            m.face(row[::-1], color)
        else:
            for i in range(n):
                j = (i+1) % n
                texture = 'twill' if cloth and color in (COAT, PANTS) else None
                uv = None
                # One rectangular swatch per band, seam hidden at the spine.
                if (cloth == 'aloha' and color == COAT) or (cloth == 'dots' and color == PANTS):
                    texture = 'calico'
                    low, high, offset = (.31, .676, 0) if cloth == 'aloha' else (.169, .407, .5)
                    a, b = [offset+.46-.42*(h-low)/(high-low) for h in (last[i][1], y)]
                    u = 3*i/n
                    uv = [(u,a), (u+3/n,a), (u+3/n,b), (u,b)]
                m.face([last[i],last[j],row[j],row[i]], color, texture=texture, uv=uv)
        last = row
    m.face(last, rows[-1][2])


def _arc(m, x, y, z, rx, ry, thickness, color, start=0, stop=tau, count=12):
    """Oval wire loop in the XY plane. Used by glasses and handles."""
    last = None
    for j in range(count+1):
        a = start+(stop-start)*j/count
        row = [(x+(rx+thickness*cos(tau*i/5))*cos(a),
                y+(ry+thickness*cos(tau*i/5))*sin(a), z+thickness*sin(tau*i/5))
               for i in range(5)]
        if last:
            for i in range(5):
                m.face([last[i-1],row[i-1],row[i],last[i]],color)
        last = row


def _stud(m, x, y, z, r=.022, color=YELLOW):
    m.tube((x,y,z-.017), (x,y,z+.004), r, color, n=7)


def _badge(m, x, y, z):
    m.prism([(x+dx,y+dy) for dx,dy in ((0,-.061),(.05,-.012),(.053,.038),
            (0,.056),(-.053,.038),(-.05,-.012))],z-.02,z,YELLOW)
    _stud(m,x,y,z+.005,.022,CREAM)


def _shirt(m, cut):
    # The shoulders sit under the head. Leave the lap clear when seated.
    skirt = cut in ('dress','sundress','dots')
    if skirt:
        hem = [(.169,.327,PANTS),(.19,.364,PANTS),(.22,.362,COLLAR if cut=='sundress' else PANTS),
               (.407,.284,PANTS),(.44,.286,TRIM)]
    elif cut in ('raincoat','poncho'):
        hem = [(.217,.304,COAT),(.246,.364,COAT),(.277,.364,COLLAR),(.322,.36,COAT)]
    else:
        hem = [(.223,.247,PANTS),(.262,.279,PANTS),(.31,.28,PANTS),(.343,.317,COAT)]
    rows = hem[:]
    if cut == 'surfshirt':
        rows.extend([(.373,.317,COLLAR),(.404,.313,TRIM),(.541,.301,COAT),(.582,.297,COLLAR)])
    elif cut in ('stripes','sailor','poncho'):
        for i in range(3):
            y = .37+.092*i
            r = (.35-.015*i) if cut=='poncho' else (.316-.006*i)
            rows.extend([(y,r,COAT),(y+.047,r-.003,COLLAR)])
    rows.extend([(.601,.293,COAT),(.65,.292,COAT),(.683,.257,COLLAR),(.732,.219,COLLAR)])
    _turn(m,rows,.927,n=14,cloth=cut)
    if cut == 'surfshirt':
        # A crest breaking into foam. Readable from either side of the board.
        wave = [(-.118,.446),(-.071,.473),(-.027,.509),(.03,.522),(.073,.505),
                (.023,.495),(.003,.472),(.056,.439),(.124,.453),(.054,.412),(-.024,.421)]
        for s in (-1,1):
            m.prism(wave,s*.241,s*.292,COLLAR)
    elif cut in ('suit','uniform','medic','service'):
        m.prism([(-.171,.657),(0,.386),(.171,.657)],.213,.284,COLLAR)
        m.prism([(-.029,.612),(-.041,.409),(0,.36),(.041,.409),(.029,.612)],.278,.316,TRIM)
        m.prism([(-.057,.658),(.057,.658),(0,.571)],.274,.323,TRIM)
        if cut == 'service':
            _badge(m,.169,.503,.261)
        elif cut == 'medic':
            for s in (-1,1):
                m.tube((s*.139,.667,.258),(0,.453,.344),.016,INK,n=5)
            _stud(m,0,.445,.357,.057,SKY)
        elif cut == 'suit':
            for s in (-1,1):
                m.prism([(s*x,y) for x,y in ((.17,.648),(.228,.56),(.16,.541),
                        (.19,.499),(.015,.366))],.143,.292,PANTS)
    elif cut in ('hoodie','raincoat'):
        m.oval((0,.584,-.211),(.294,.177,.167),COAT,10,5,texture='twill')
        if cut=='raincoat':
            m.box((0,.461,.297),(.03,.323,.026),TRIM)
            for y in (.378,.47,.562):
                _stud(m,.023,y,.31)
            for s in (-1,1):
                m.box((s*.181,.39,.245),(.112,.097,.042),TRIM,.013,(0,s*.61,0))
        else:
            m.prism([(-.151,.373),(.151,.373),(.088,.482),(-.088,.482)],.228,.294,TRIM)
            for s in (-1,1):
                m.tube((s*.058,.663,.255),(s*.08,.531,.308),.013,CREAM,n=5)
    elif cut in ('guayabera','overalls','apron','vest'):
        if cut in ('apron','overalls'):
            color = COLLAR if cut=='apron' else TRIM
            m.prism([(-.198,.309),(.198,.309),(.126,.586),(-.126,.586)],.211,.299,color)
            m.box((0,.424,.301),(.164,.093,.027),COAT,bevel=.012)
        if cut == 'vest':
            m.prism([(-.139,.676),(.139,.676),(0,.473)],.21,.294,COLLAR)
        else:
            for s in (-1,1):
                m.tube((s*.152,.657,.214),(s*.094,.551,.29),.028,COLLAR,n=6)
                if cut=='guayabera':
                    m.box((s*.107,.451,.265),(.037,.217,.037),COLLAR)
                _stud(m,s*.094,.55,.311)
        if cut in ('guayabera','vest'):
            for y in (.377,.463):
                _stud(m,0,y,.294)
    elif cut == 'sailor':
        for s in (-1,1):
            m.prism([(s*x,y) for x,y in ((.198,.638),(.132,.661),(0,.515),
                    (.076,.388),(.104,.428),(.049,.513))],.19,.309,RED)
        _stud(m,0,.521,.318,.041,RED)
    elif cut in ('pajamas','aloha'):
        for y in (.392,.483,.574):
            _stud(m,0,y,.293,.017,COLLAR)
        for s in (-1,1):
            m.prism([(s*.157,.672),(s*.135,.547),(0,.626)],.201,.289,COLLAR)
    elif skirt:
        for s in (-1,1):
            m.prism([(0,.423),(s*.073,.475),(s*.079,.386)],.245,.288,COLLAR)
        _stud(m,0,.425,.292)


def _hat(m, kind):
    if kind == 'bow':
        for s in (-1,1):
            m.prism([(.352+s*dx,y) for dx,y in ((.009,.357),(.147,.436),(.143,.247),(.01,.308))],
                    .214,.327,COAT,bevel=.022)
        m.oval((.352,.331,.325),(.057,.053,.041),YELLOW,8,4)
    elif kind in ('flower','hibiscus'):
        r = .127 if kind=='hibiscus' else .095
        for i in range(5):
            a = tau*i/5
            m.oval((.361+r*.7*cos(a),.353+r*.7*sin(a),.278),
                   (r*.68,r*.459,.042),COAT,6,3,(0,0,a))
        _stud(m,.361,.353,.323,r*.52)
    elif kind in ('band','visor'):
        # Follow the same flattened brow and exact angular samples as cats.head.
        last = None
        for y,rx,rz,color in ((.143,.596,.456,TRIM),(.157,.602,.461,TRIM),
                              (.234,.566,.426,COAT),(.242,.541,.407,COAT)):
            row = []
            for i in range(24):
                a = (i-.5)*tau/24
                row.append((rx*sin(a),y,rz*max(-1,min(1,cos(a)/.79))))
            if last:
                for i in range(24):
                    m.face([last[i-1],last[i],row[i],row[i-1]],color)
            else:
                m.face(row[::-1],color)
            last = row
        m.face(last,COAT)
        if kind == 'visor':
            m.oval((0,.166,.454),(.368,.029,.223),COAT,12,4)
        else:
            for s in (-1,1):
                m.tube((0,.192,-.458),(.098*s,-.072,-.506),.062,COAT,.032,5)
    elif kind == 'chef':
        _turn(m,[(.303,.323,COAT),(.369,.331,COAT),(.492,.3,COAT)],.95,cloth=kind)
        for i in range(5):
            a = tau*i/5
            m.oval((.19*sin(a),.561,.19*cos(a)),(.18,.167,.18),COAT,8,4)
        m.oval((0,.655,0),(.219,.149,.216),COAT,8,4)
    elif kind in ('hard','cap','beanie'):
        brim = .48 if kind=='hard' else .442
        _turn(m,[(.271,brim,TRIM),(.312,brim,TRIM),(.351,.407,COAT),(.49,.314,COAT),
                 (.551,.183,COAT),(.576,.047,COAT)],.93,n=14,cloth=kind if kind!='hard' else None)
        if kind=='beanie':
            _turn(m,[(.245,.439,TRIM),(.27,.477,TRIM),(.364,.443,COAT)],.914)
            m.oval((0,.62,0),(.103,.111,.103),CREAM,8,4)
        elif kind=='hard':
            m.box((0,.537,0),(.106,.123,.493),COAT,.041)
            for s in (-1,1):
                m.box((s*.19,.479,0),(.056,.097,.475),TRIM,.019)
        else:
            m.oval((0,.289,.363),(.291,.035,.23),TRIM,12,4)
            m.oval((0,.574,0),(.053,.031,.053),TRIM,7,3)
    elif kind == 'nightcap':
        _turn(m,[(.275,.454,CREAM),(.358,.434,CREAM),(.51,.254,COAT),(.663,.115,COAT)],.916,cloth=kind)
        m.tube((.043,.559,0),(.467,.486,.11),.154,COAT,.04,9)
        m.oval((.489,.458,.128),(.094,.104,.094),CREAM,8,4)
    elif kind in ('beret','sailcap','sou'):
        _turn(m,[(.287,.367,INK),(.384,.349,INK)],.926)
        if kind == 'beret':
            m.oval((-.09,.413,.023),(.456,.151,.407),COAT,12,5,(.063,0,.129),texture='twill')
            m.tube((-.106,.524,.029),(-.116,.602,.025),.029,COAT,n=6)
        elif kind == 'sou':
            _turn(m,[(.287,.565,TRIM),(.331,.583,COAT),(.599,.103,COAT),(.623,.049,COAT)],.917)
        else:
            _turn(m,[(.372,.349,COAT),(.483,.446,COAT),(.512,.405,COAT),(.533,.312,COAT)],.91)
            _badge(m,0,.412,.397)
            for s in (-1,1):
                m.tube((0,.338,-.29),(.173*s,.059,-.411),.063,INK,.037,5)
    elif kind == 'mushroom':
        _turn(m,[(.312,.416,CREAM),(.375,.621,CREAM),(.463,.579,COAT),
                 (.581,.482,COAT),(.675,.332,COAT),(.71,.136,COAT)],.944,n=16)
        for i in range(7):
            a = tau*i/7
            m.oval((.492*sin(a),.551,.467*cos(a)),(.082,.085,.081),CREAM,7,3)
    elif kind == 'grad':
        _turn(m,[(.303,.341,COAT),(.473,.334,COAT)],.917)
        m.box((0,.489,0),(.802,.066,.802),COAT,.012,(0,pi/4,0))
        m.tube((.535,.219,0),(.535,.493,0),.027,YELLOW,n=6)
        m.tube((.535,.153,0),(.535,.289,0),.049,YELLOW,.028,7)
    else:
        ribbon = INK if kind in ('fedora','top') else RED
        rim = {'top':.454,'fedora':.48,'sunhat':.576,'straw':.642,'sombrero':.702}[kind]
        _turn(m,[(.278,rim*.68,COAT),(.303,rim,TRIM),(.339,rim,COAT),
                 (.345,.351,COAT),(.415,.34,ribbon),(.451,.339,COAT),
                 (.73 if kind in ('top','sombrero') else .548,
                  {'sombrero':.098,'top':.358,'straw':.223}.get(kind,.299),COAT)],.914,n=16,cloth=kind)
        if kind=='sunhat':
            _stud(m,.113,.382,.313,.056)


def _glasses(m, kind):
    m.tube((-.074,.036,.51),(.074,.036,.51),.019,INK,n=6)
    for s in (-1,1):
        m.tube((s*.395,.041,.506),(s*.598,.01,.006),.019,INK,n=5)
        x = .235*s
        if kind=='glasses':
            _arc(m,x,.022,.508,.165,.141,.02,INK)
        else:
            m.tube((x,.025,.478),(x,.025,.523),.17,INK,n=12)
            _stud(m,x,.025,.529,.144,SKY if kind=='goggles' else PANTS)
            for i in (0,1):
                px = x-.072+i*.056
                m.tube((px-.036,-.018,.539),(px+.031,.098,.539),.014-i*.005,CREAM,n=5)


def _accessories(kit):
    for kind in ('glasses','shades','goggles'):
        _glasses(kit('hat_'+kind),kind)
    m = kit('hat_badge')
    _badge(m,0,.392,.381)
    m = kit('hat_phones')
    for s in (-1,1):
        m.tube((s*.561,0,0),(s*.683,0,0),.168,INK,n=12)
        m.tube((s*.675,0,0),(s*.709,0,0),.122,COAT,.107,12)
        m.tube((s*.63,.077,0),(s*.504,.329,0),.042,INK,n=6)
    m = kit('hat_mask')
    m.box((0,-.162,.474),(.519,.213,.089),MINT,.041)
    for y in (-.113,-.162,-.211):
        m.box((0,y,.518),(.4,.014,.009),CREAM)
    for s in (-1,1):
        m.tube((s*.226,-.147,.501),(s*.54,.008,.221),.014,CREAM,n=5)
    m = kit('wear_scarf')
    _turn(m,[(.559,.302,TRIM),(.589,.349,TRIM),(.687,.345,COAT),(.71,.299,COAT)],.961,cloth='scarf')
    m.box((-.16,.462,.302),(.123,.306,.059),COAT,.024,(0,-.19,-.212),texture='twill')
    m.box((-.187,.352,.315),(.127,.045,.067),TRIM,.012,(0,-.19,-.212))
    m = kit('wear_satchel')
    m.tube((-.181,.654,.262),(.212,.377,.362),.034,COAT,n=6)
    m.box((.205,.352,.328),(.256,.206,.137),TRIM,.037)
    m.box((.205,.39,.39),(.26,.12,.038),COAT,.017)
    _stud(m,.205,.349,.415,.029)
    m = kit('wear_pack')
    m.box((0,.503,-.328),(.476,.427,.207),COAT,.055,texture='twill')
    m.box((0,.444,-.429),(.346,.182,.098),TRIM,.031)
    m.box((0,.481,-.481),(.289,.027,.02),YELLOW)
    for s in (-1,1):
        m.tube((s*.239,.667,.173),(s*.239,.382,.199),.036,COAT,n=6)
        m.tube((s*.239,.664,.173),(s*.184,.673,-.283),.036,COAT,n=6)


def _drinks(kit):
    m = kit('prop_cup')
    _turn(m,[(0,.094,TEAL),(.016,.117,TEAL),(.091,.141,TEAL),(.234,.157,TEAL),
             (.255,.158,CREAM),(.259,.134,CREAM),(.249,.132,BROWN)])
    _arc(m,.129,.135,0,.098,.084,.023,TEAL,-1.62,1.62,9)
    _stud(m,0,.128,.156,.048)
    for i in (-1,0,1):
        _stud(m,i*.05,.197-.019*abs(i),.162-.009*abs(i),.016)
    for kind in ('tea','juice'):
        m = kit('prop_'+kind)
        tea = kind=='tea'
        _turn(m,[(0,.085,CREAM),(.018,.099,CREAM),(.239,.127,PINK if tea else YELLOW),
                 (.259,.133,CREAM),(.27,.134,CREAM),(.299,.092,CREAM)])
        m.tube((0,.29,0),(.059,.426,0),.021,INK if tea else LEAF,n=6)
        if tea:
            for j in range(9):
                a = tau*j/9
                m.oval((.101*sin(a),.058+j%2*.041,.101*cos(a)),(.028,.03,.029),INK,6,3)
        else:
            _stud(m,-.07,.293,.055,.077,BREAD)
            _stud(m,-.07,.293,.06,.062,HONEY)
    m = kit('prop_water')
    _turn(m,[(0,.078,SKY),(.032,.096,SKY),(.107,.097,SKY),(.219,.097,CREAM),
             (.265,.097,SKY),(.316,.053,SKY),(.367,.055,TEAL)])
    _stud(m,0,.163,.1,.041,SKY)


def _food(kit):
    m = kit('prop_cone')
    _turn(m,[(0,.019,BREAD),(.212,.116,BREAD),(.239,.122,HONEY)],n=10)
    for y,r,tint in ((.245,.143,PINK),(.377,.101,CREAM)):
        m.oval((0,y,0),(r,.857*r,r),tint,10,5)
    m.oval((-.037,.461,0),(.041,.045,.041),RED,7,4)
    m = kit('prop_burger')
    _turn(m,[(0,.117,HONEY),(.034,.18,HONEY),(.072,.18,BREAD),(.079,.184,LEAF),
             (.107,.199,LEAF),(.119,.167,BROWN),(.17,.18,BROWN),(.195,.183,RED),
             (.209,.18,HONEY),(.242,.189,BREAD),(.312,.127,HONEY),(.33,.077,HONEY)])
    m.box((0,.172,0),(.316,.02,.316),YELLOW,.009,(0,.59,0))
    for j in range(7):
        a = tau*j/7
        m.oval((.118*sin(a),.312,.118*cos(a)),(.012,.008,.027),CREAM,5,3,(0,a+.31,0))
    m = kit('prop_roll')
    _turn(m,[(0,.103,INK),(.027,.147,INK),(.204,.152,INK),(.218,.131,CREAM),
             (.23,.065,CREAM),(.231,.057,RED)])
    m.oval((0,.235,.006),(.073,.021,.063),PINK,9,3)
    m = kit('prop_taco')
    m.oval((0,.121,0),(.197,.105,.094),BROWN,10,4)
    for i in range(-2,3):
        m.oval((i*.074,.238-i*i*.021,0),(.077,.067,.088),RED if i%2 else LEAF,7,3)
    for s in (-1,1):
        m.oval((0,.105,s*.068),(.216,.16,.047),HONEY,10,4,(s*.201,0,0))
    m = kit('prop_slice')
    profile = [(0,0),(.183,.309),(.092,.341),(-.092,.341),(-.183,.309)]
    m.prism(profile,-.054,.047,BREAD,bevel=.014)
    m.prism([(x*.957,y*.938+.014) for x,y in profile],.039,.056,YELLOW)
    for s in (-1,1):
        m.tube((0,.343,0),(s*.177,.306,0),.047,BREAD,n=7)
        _stud(m,s*.079,.244,.065,.044,RED)
    _stud(m,0,.132,.065,.04,RED)
    m = kit('prop_donut')
    # Two continuous sweeps share the same icing seam.
    for i in range(14):
        for j in range(8):
            def point(a,b):
                a,b = tau*a/14,tau*b/8
                radius = .122+.061*cos(b)
                return (radius*cos(a),.177+radius*sin(a),.061*sin(b))
            m.face([point(i,j),point(i+1,j),point(i+1,j+1),point(i,j+1)],PINK if j<4 else BREAD)
        a = i*tau/14
        m.box((.126*cos(a),.177+.126*sin(a),.061),(.035,.013,.012),
              (YELLOW,CREAM,MINT)[i%3],rot=(0,0,1.31*i))
    m = kit('prop_loaf')
    m.oval((0,.202,0),(.127,.265,.119),BREAD,10,5,(.025,0,-.415))
    for i in (-1,0,1):
        m.oval((.051*i,.228+.111*i,.118-.016*abs(i)),(.085,.021,.015),HONEY,7,3,(0,0,.273))
    m = kit('prop_popcorn')
    for i in range(12):
        points = [(sin(j*tau/12)*r,y,cos(j*tau/12)*r) for j,y,r in
                  ((i,0,.102),(i+1,0,.102),(i+1,.241,.156),(i,.241,.156))]
        m.face(points,RED if i%2 else CREAM)
    m.tube((0,.221,0),(0,.255,0),.159,RED,n=12)
    for i in range(7):
        a = tau*i/7
        m.oval((.109*sin(a),.279+i%2*.014,.109*cos(a)),(.064,.062,.064),HONEY if i%3==0 else CREAM,6,3)
    m.oval((0,.32,0),(.087,.057,.091),CREAM,8,4)
    m = kit('prop_apple')
    _turn(m,[(0,.066,RED),(.071,.132,RED),(.201,.164,RED),(.27,.127,RED),
             (.302,.078,RED),(.276,.031,RED)],n=11)
    m.tube((0,.273,0),(-.026,.369,0),.016,BROWN,n=6)
    m.oval((.053,.337,0),(.087,.035,.025),LEAF,8,4,(0,0,.409))
    _stud(m,-.068,.217,.151,.023,CREAM)


def _goods(kit):
    m = kit('prop_hammer')
    m.tube((0,-.091,0),(0,.377,0),.044,BROWN,.032,8,texture='wood')
    m.tube((0,.273,-.17),(0,.273,.127),.088,PANTS,.064,8)
    m.tube((0,.273,.113),(0,.273,.186),.074,INK,.091,8)
    m.tube((0,-.094,0),(0,.066,0),.05,HONEY,n=8)
    m = kit('prop_bag')
    m.box((0,.129,0),(.324,.267,.177),HONEY,.027)
    m.box((0,.253,0),(.336,.049,.186),BREAD,.018)
    for s in (-1,1):
        _arc(m,0,.256,s*.064,.084,.093,.017,BROWN,0,pi,7)
    _stud(m,0,.133,.097,.063,RED)
    m = kit('prop_box')
    m.box((0,.139,0),(.367,.275,.304),BREAD,.034)
    m.box((0,.144,0),(.069,.281,.312),HONEY)
    m.box((.097,.144,.157),(.094,.071,.016),PAPER)
    m = kit('prop_balloon')
    _turn(m,[(0,.047,RED),(.038,.013,RED),(.145,.147,PINK),(.308,.193,PINK),
             (.401,.151,PINK),(.462,.071,PINK)])
    m.oval((-.077,.343,.163),(.034,.059,.014),CREAM,7,4,(0,-.33,-.517))
    m.tube((-.302,-.694,-.034),(0,.024,0),.009,PAPER,n=5)
    m = kit('prop_music')
    for s in (-1,1):
        x,y = s*.108,s*.041
        m.oval((x-.043,y+.062,0),(.089,.062,.047),PINK,9,4,(0,0,.273))
        m.box((x,y+.187,0),(.032,.269,.046),INK)
    m.box((0,.324,0),(.256,.062,.054),INK,.012,(0,0,.36))
    m = kit('prop_flower')
    m.tube((0,0,0),(0,.381,0),.018,LEAF,n=6)
    for s in (-1,1):
        m.oval((s*.063,.135+s*.041,0),(.099,.038,.03),LEAF,7,3,(0,0,.574*s))
    for j in range(5):
        a = tau*j/5+.31
        m.oval((.086*cos(a),.365+.086*sin(a),0),(.072,.059,.032),PINK,7,3,(0,0,a))
    _stud(m,0,.365,.039,.061)
    m = kit('prop_plush')
    m.oval((0,.14,0),(.126,.157,.111),HONEY,9,5,texture='coat')
    m.oval((0,.296,0),(.166,.128,.124),HONEY,10,5,texture='coat')
    for s in (-1,1):
        m.oval((s*.126,.398,0),(.064,.061,.045),BREAD,7,4)
        _stud(m,s*.126,.393,.042,.035,PINK)
        m.oval((s*.113,.131,.068),(.056,.097,.064),HONEY,7,4)
        m.oval((s*.079,.026,.046),(.076,.056,.084),BREAD,7,4)
        _stud(m,s*.067,.312,.127,.016,INK)
    m.oval((0,.261,.115),(.062,.04,.019),PAPER,8,4)
    _stud(m,0,.268,.136,.021,INK)
    m.box((0,.195,.107),(.144,.047,.046),RED,.014)
    m = kit('prop_mirror')
    m.tube((0,0,0),(0,.22,0),.026,PINK,.038,7)
    m.oval((0,.28,0),(.133,.163,.053),PINK,12,5)
    for s in (-1,1):
        m.oval((0,.28,s*.037),(.109,.13,.021),SKY,12,5)
        m.tube((-.061,.277,.057*s),(.029,.356,.057*s),.014,CREAM,n=5)
    m = kit('prop_camera')
    m.box((0,.129,0),(.421,.259,.173),INK,.031)
    m.box((0,.216,0),(.426,.078,.181),SKY,.024)
    m.box((0,.269,0),(.183,.092,.131),INK,.018)
    m.box((0,.276,.067),(.098,.036,.012),CREAM)
    m.tube((-.13,.244,0),(-.13,.281,0),.044,RED,n=8)
    m.tube((0,.12,.064),(0,.12,.187),.105,PANTS,.087,12)
    _stud(m,0,.12,.203,.074,SKY)
    _stud(m,-.019,.148,.213,.019,CREAM)
    m = kit('prop_binoculars')
    m.box((0,.126,0),(.237,.093,.173),PANTS,.022)
    for s in (-1,1):
        x = .124*s
        m.tube((x,.123,-.134),(x,.123,.114),.069,INK,.114,10)
        _stud(m,x,.123,.127,.091,SKY)
        _stud(m,x-.031,.159,.133,.021,CREAM)
    for kind in ('program','book'):
        m = kit('prop_'+kind)
        color = RED if kind=='program' else TEAL
        d = .027 if kind=='program' else .073
        m.box((0,.176,0),(.269,.345,d),PAPER,.011)
        for s in (-1,1):
            m.box((0,.176,s*d/2),(.285,.363,.016),color)
        m.box((-.131,.176,0),(.039,.361,d+.019),YELLOW,.009)
        _stud(m,0,.243,d/2+.011,.063,YELLOW)
        for i in range(2):
            m.box((0,.11-i*.039,d/2+.011),(.161-i*.037,.015,.007),PAPER)


def _gesture(kit):
    m = kit('prop_open_book')
    for s in (-1,1):
        rot = (0,0,s*.19)
        m.box((s*.16,0,0),(.328,.043,.378),TEAL,.014,rot)
        m.box((s*.16,.042,0),(.297,.052,.343),PAPER,.011,rot)
        m.box((s*.16,0,.186),(.23,.022,.012),YELLOW,rot=rot)
        for j in range(4):
            m.box((s*.162,.07,-.109+j*.058),(.191,.006,.011),BREAD,rot=rot)
    m = kit('prop_book_page')
    m.box((.143,0,0),(.287,.008,.334),CREAM)
    for s in (-1,1):
        for i in range(4):
            m.box((.14,s*.005,-.109+i*.057),(.183-.043*(i==3),.007,.012),TEAL)
    m = kit('prop_water_plant')
    _turn(m,[(0,.146,TEAL),(.023,.184,TEAL),(.218,.194,TEAL),(.247,.191,MINT),
             (.259,.163,TEAL),(.233,.147,INK)])
    m.tube((0,.067,0),(0,.26,.41),.065,TEAL,.042)
    m.tube((0,.234,.37),(0,.286,.449),.039,YELLOW,.084)
    for a,b in [((0,.036,-.151),(0,.072,-.291)),
                ((0,.072,-.291),(0,.219,-.303)),((0,.219,-.303),(0,.228,-.159))]:
        m.tube(a,b,.027,YELLOW,n=6)
    m = kit('prop_drop')
    _turn(m,[(-.071,.017,SKY),(-.038,.047,SKY),(.006,.043,SKY),(.076,.004,SKY)],n=7)


def build(kit):
    from cats import lathe, CLOTH, MILK
    lathe(kit('wear_short_sleeve'), [
        (-.392,.06,.062,.015,MILK), (-.356,.105,.104,.015,MILK),
        (-.305,.118,.116,.015,MILK), (-.15,.095,.095,.006,MILK),
        (-.149,.124,.121,0,CLOTH), (-.068,.116,.114,0,CLOTH),
        (-.019,.089,.092,0,CLOTH), (.003,.048,.045,0,CLOTH)], n=8)
    for cut in ('tee','suit','uniform','medic','service','hoodie','raincoat','sailor','aloha',
                'guayabera','overalls','apron','vest','pajamas','stripes','surfshirt','poncho',
                'dress','dots','sundress'):
        _shirt(kit('wear_'+cut),cut)
    for kind in ('bow','flower','hibiscus','band','visor','chef','hard','cap','beanie',
                 'nightcap','beret','sailcap','sou','mushroom','grad','sunhat','straw',
                 'sombrero','fedora','top'):
        _hat(kit('hat_'+kind),kind)
    _accessories(kit)
    _drinks(kit)
    _food(kit)
    _goods(kit)
    _gesture(kit)
