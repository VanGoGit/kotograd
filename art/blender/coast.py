"""Island silhouettes and beach finds. The wave line is at Y = -0.44."""
from math import cos, sin, pi, tau

CREAM, OCHRE, PEACH, CORAL = 'fff1cd', 'e59e56', 'fd9b61', 'f54d42'
INK, JADE, LEAF, LIME = '40344d', '38806b', '6fa253', 'b2cf68'


def stack(m, x, z, radius, height, seed):
    n = 6 + seed % 3
    palette = ('a96150','bc7157','e19f73','f3bf86')
    rings = []
    for j in range(5):
        h = (-1.71, height*.28, height*.52, height*.9, height)[j]
        ring = []
        for i in range(n):
            angle = tau*i/n + seed
            r = radius * (.94+.12*cos(3.53*i+seed)) * (1.,.928,.81,.657,.58)[j]
            ring.append((x+r*cos(angle), h + (.22*sin(angle*2+j) if j in (1,2,3) else 0), z+r*sin(angle)))
        if rings:
            prev = rings[-1]
            for i in range(n):
                m.face([prev[i-1],ring[i-1],ring[i],prev[i]],palette[j-1])
        rings.append(ring)
    m.face(rings[-1][::-1], LEAF if seed%2 else 'edc681')
    for i in range(0,n,2):
        a,b = rings[0][i-1],rings[0][i]
        def foam(v,scale):
            return x+(v[0]-x)*scale,-.405,z+(v[2]-z)*scale
        m.face([foam(a,.9),foam(b,.9),foam(b,1.08),foam(a,1.035)],'b3ebd9')


def horizon(kit):
    # Four separate groups for culling. Origins are relative to the map edges.
    m = kit('out_light_islet')
    stack(m,0,0,14,4.85,7)
    for i in range(5):
        stack(m,3.43*i-14,7.5+2.18*cos(i),4.5-i*.31,1.79+1.35*cos(i),i+3)
    m = kit('out_cliffs')
    for i in range(11):
        h = 12.7 + sin(i*2.2)*5.6 + sin(i*.51)*7.4
        stack(m,i*7.72,-abs(cos(i))*15,8+h*.31,h,i)
    m = kit('out_butte')
    for i in range(6):
        stack(m,-i*3,i*9,9+1.6*i,18-2.31*i,i+4)
    m = kit('out_arch')
    for z,r,h,j in ((-13,11.46,21,0),(13,11.63,19,2),(-27,8,12.4,3),(30,7,6.7,5)):
        stack(m,7 if j==5 else 0,z,r,h,j)
    # Keystone and stratified rock ribs, with daylight between the pillars.
    for i in range(7):
        a = (i-3)*.361
        m.box((0,10.88+8.8*cos(a),10.44*sin(a)),(9.9+.5*sin(i),5.31,4.66),
              ('d29770','d8a176','d49c70')[i%3],.38,rot=(a,0,0))
        m.box((0,10.88+11.35*cos(a),13.1*sin(a)),(9.62,1.46,5.08),'ebba83',.36,rot=(a,0,0))
    m.oval((0,23.2,-1.59),(4.33,1.13,5.71),LEAF,9,4)

    m = kit('out_lighthouse')
    for j in range(5):
        r = 1.07-j*.083
        m.tube((0,j*.92,0),(0,(j+1)*.92,0),r,CREAM if j%2==0 else CORAL,r-.083,n=14,texture='plaster')
        for s in (-1,1):
            m.tube((0,j*.92+.48,(r-.12)*s),(0,j*.92+.48,r*s),.153,INK,n=9)
            m.tube((0,j*.92+.48,r*s),(0,j*.92+.48,(r+.028)*s),.1,'70bfc7',n=9)
    m.tube((0,4.6,0),(0,4.78,0),.935,INK,1.017,n=12)
    kit('out_lighthouse_glass').tube((0,4.78,0),(0,5.696,0),.595,CREAM,n=12)
    for i in range(12):
        def at(r,y,j=i):
            return r*cos(j*pi/6),y,r*sin(j*pi/6)
        m.tube(at(.6,4.77),at(.6,5.736),.04,INK,n=5)
        m.tube(at(.95,4.77),at(.95,5.12),.026,INK,n=4)
        m.tube(at(.95,5.12),at(.95,5.12,i+1),.027,INK,n=4)
    m.tube((0,5.696,0),(0,6.32,0),.9,CORAL,.154,n=12)
    m.tube((0,6.32,0),(0,7.22,0),.048,INK,n=6)
    m.prism([(0,7.12),(.85,7.01),(.69,6.87),(.85,6.67),(0,6.72)],-.036,.036,CORAL)
    m.oval((.32,6.91,0),(.129,.085,.043),CREAM,8,3)


def crab(m):
    m.oval((0,.112,0),(.177,.119,.14),CORAL,8,4)
    m.oval((0,.089,.073),(.128,.064,.08),PEACH,7,3)
    for s in (-1,1):
        for j in range(3):
            bend = (s*(.214+.021*cos(j*2.1)),.103,.056-.079*j)
            m.tube((s*.092,.093,0),bend,.022,CORAL,.019,n=4)
            m.tube(bend,(bend[0]*1.17,.003,bend[2]),.019,PEACH,.008,n=4)
        m.tube((s*.103,.124,.045),(s*.232,.171,.128),.022,CORAL,.032,n=5)
        m.oval((s*.227,.185,.126),(.065,.057,.051),PEACH,6,3)
        for k in (-1,1):
            m.tube((s*.231+k*.033,.2,.13),(s*.231+k*.058,.28,.16),.037,CORAL,.007,n=5)
        m.oval((s*.065,.22,.059),(.044,.051,.041),CREAM,7,4)
        m.oval((s*.065,.226,.095),(.021,.028,.018),INK,6,3)
    for j in range(3):
        m.oval(((j-1)*.026,.117-.01*(j%2),.151),(.015,.006,.007),INK,5,3)


def shore(kit):
    crab(kit('out_crab'))
    m = kit('out_starfish')
    for i in range(5):
        a = tau*i/5
        def at(r,ang,h):
            return r*sin(ang), h, r*cos(ang)
        base = (0,.056,0)
        left,right = [at(.066,a+s*pi/5,.014) for s in (-1,1)]
        tip = at(.18,a,.01)
        m.face([base,left,tip],PEACH)
        m.face([base,tip,right],CORAL)
        m.oval(at(.055,a,.046),(.012,.008,.012),CREAM,5,2)
    m = kit('out_shell')
    for i in range(7):
        a = (i-3)*.242
        m.tube((0,0,-.055),(.107*sin(a),.019,.13*cos(a)-.055),.009,
               CREAM if i%2 else 'ffa889',.026,n=5)
    m = kit('out_branch')
    m.tube((-.52,.03,0),(.39,.085,0),.077,'bc7748',.054,n=6)
    m.tube((0,.055,0),(.39,.085,.27),.049,'d5a171',.032,n=5)
    m.tube((.31,.08,0),(.43,.11,-.085),.036,'dfa46b',.021,n=5)
    for j in (0,1):
        kit('out_stone_'+str(j)).oval((0,-.062,0),(1,.57,.86),('bb735d','d99b69')[j],6,3)


def plants(kit):
    for name,color in (('dune','91ad4c'),('yucca',JADE)):
        m = kit('out_'+name)
        for j in range(8):
            a = tau*j*.382
            def point(r,y,w):
                return r*sin(a)+w*cos(a),y,r*cos(a)-w*sin(a)
            tip = point(.27+.09*cos(j),.33+.14*sin(j*4.06),0)
            for s in (-1,1):
                m.face([point(.061,-.045,.064*s), point(.061,-.045,-.064*s),
                        point(.18,.21,-.043*s),point(.18,.21,.043*s)],color)
                m.face([point(.18,.21,.043*s),point(.18,.21,-.043*s),tip],LIME if j%3 else color)
                m.tag(len(m.vertices)-1,36)
    # Each tuft is copied into the existing patch of land. Keep these
    # especially light, including the back faces on the upturned petals.
    for j in range(3):
        tuft(kit('out_grass_'+str(j)), j)
        m = kit('out_bloom_'+str(j))
        tuft(m, j % 2)
        for i in range(2):
            blossom(m, .137 if i else -.095, .08 if i else -.12,
                    .231 if i else .32, (j+i)%3, 1.1*j+i*2.4)


def tuft(m, variety):
    a, b, c = (('39755b','68a454','a0c95d'), ('388256','6fac63','b4d578'),
               ('99833c','c7a041','efd168'))[variety]
    for j in range(5):
        angle = j*2.399 + variety
        h = .192+.052*sin(2.86*j+variety)
        reach = .173+.072*cos(angle)
        def leaf(d, y, w):
            return (d*cos(angle)+w*sin(angle), y, d*sin(angle)-w*cos(angle))
        base = leaf(.041,-.027,0.)
        mid = leaf(reach*.56,h*.58,0.)
        tip = leaf(reach,h,0.)
        for s in (-1, 1):
            edge = leaf(reach*.53,h*.49,s*.042)
            # A fold of lighter paint reaches the tip. Wind moves the tip
            # more than the centre, and the buried base never slides.
            m.face([base,edge,mid], a if s < 0 else b)
            m.tag(len(m.colors)-2, 20)
            m.face([mid,edge,tip], b if s < 0 else c)
            m.tag(len(m.colors)-3, 20)
            m.tag(len(m.colors)-1, 36)


def blossom(m, x, z, h, kind, phase):
    # Cream daisies, orange poppies and coral beach primroses.
    dark, light, center = [('ffd78d','fff9e2','f6a82a'),('ff8129','ffbc39','bb4729'),
                           ('e7514a','ff8c79','ffd567')][kind]
    n = (7, 4, 5)[kind]
    root = (x*.54, -.022, z*.55)
    def pt(a,r,y):
        return (x+cos(a)*r,h+sin(a+.55)*r*.37+y,z+sin(a)*r)
    start = len(m.colors)
    m.tube(root,(x,h,z),.012,LEAF,.009,3)
    # The upper ring of the stem shares its wind weight with the petals.
    m.tag(start+3,36)
    for i in range(n):
        a = i*tau/n+phase
        delta = 2.67/n
        reach = (.109 if kind == 0 else .094)+.007*cos(a*3)
        lip = .048 if kind == 1 else .018
        left, right = pt(a-delta,reach*.74,lip*.8), pt(a+delta,reach*.74,lip*.8)
        m.face([(x,h,z),right,pt(a,reach,lip),left], light if i%2 else dark)
    m.tube((x,h-.017,z),(x,h+.036,z),.041,center,.026,5)
    m.tag(start+3,36)


def build(kit):
    horizon(kit)
    shore(kit)
    plants(kit)
