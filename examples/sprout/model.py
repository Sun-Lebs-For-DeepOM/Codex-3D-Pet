"""Build the original Sprout robot using parametric surfaces. Run with Python 3 + Pillow."""
from math import sin, cos, pi, sqrt, copysign, dist
from pathlib import Path
from io import BytesIO
from struct import pack
from PIL import Image

dst = Path(__file__).parent
vertices = bytearray()
groups = [[] for _ in range(5)]
navy = '192940'
rim = '254458'
milk = 'fff5df'
teal = '17b4aa'
mint = '70f4ce'
sun = 'ff9140'
light = 'fffecb'

def vertex(pos, normal, color, part, weight=0, seed=0, uv=(0,0)):
    if 7 <= part <= 10: seed=252
    vertices.extend(pack('<3f4b4B2H4B', *pos, *(round(x*127) for x in normal), 0,
                         *bytes.fromhex(color), 255, *(round(x*65535) for x in uv), part,weight,seed,0))

def quad(batch, a,b,c,d):
    groups[batch].extend((a,b,c,c,b,d))

def power(x,e):
    return copysign(abs(x)**e,x)

def oval(center, radii, color, part=2, batch=0, weight=0, angle=0, e=1., seed=0, n=16):
    # A superellipsoid with an analytic gradient, rotated about local Z.
    def turn(v):
        x,y,z=v
        return x*cos(angle)-y*sin(angle),x*sin(angle)+y*cos(angle),z
    start=len(vertices)//28
    m=n//2
    for i in range(m+1):
        lat=pi*(i/m-.5)
        for j in range(n):
            lon=2*pi*j/n
            q=(cos(lat)*cos(lon),sin(lat),cos(lat)*sin(lon))
            p=turn([r*power(a,e) for r,a in zip(radii,q)])
            norm=turn([power(a,2-e)/r for r,a in zip(radii,q)])
            length=sqrt(sum(a*a for a in norm))
            vertex([a+b for a,b in zip(p,center)], [a/length for a in norm],color,part,weight,seed)
            if i:
                k=start+i*n+j
                b=start+i*n+(j+1)%n
                quad(batch,k-n,b-n,k,b)

def rod(a,b,r,c,part,batch=0,weight=0):
    # Capsule between ball joints, oriented with a local orthogonal basis.
    d=[(y-x)/dist(a,b) for x,y in zip(a,b)]
    l=sqrt(d[0]**2+d[1]**2)
    u=[-d[1]/l,d[0]/l,0]
    v=[-d[2]*u[1],d[2]*u[0],l]
    base=len(vertices)//28
    for i,p in enumerate([a,b]):
        for j in range(12):
            t=j*pi/6
            normal=[x*cos(t)+y*sin(t) for x,y in zip(u,v)]
            vertex([x+r*y for x,y in zip(p,normal)],normal,c,part,weight)
            if i:
                h=base+j
                k=base+(j+1)%12
                quad(batch,h,k,h+12,k+12)

# Ceramic helmet, tinted glass and LED face.
oval((0,4,0),(1.11,.84,.816),milk,e=.76,n=40)
oval((0,3.98,.481),(1.025,.743,.445),teal,e=.79,n=32)
oval((0,3.987,.551),(.974,.677,.46),navy,e=.78,n=40)
oval((-.42,4.49,.865),(.218,.03,.019),'607c90',angle=.11)
for s in (-1,1):
    oval((s*1.062,4,-.04),(.221,.412,.417),navy)
    oval((s*1.17,4,-.04),(.207,.355,.351),teal)
    oval((s*1.31,4,-.04),(.105,.241,.239),mint)
    oval((s*1.385,4,-.04),(.05,.13,.13),light)
    oval((s*.389,4.025,.989),(.105,.20,.047),mint,seed=251,e=.77,n=20)
    oval((s*.389-.02,4.099,1.032),(.052,.063,.012),light,seed=251,n=12)
    oval((s*.612,3.806,.922),(.128,.05,.022),'ff956b')
    oval((s*.084,3.832,1.009),(.109,.028,.027),mint,angle=s*.44)
    oval((s*.33,4.09,-.794),(.034,.174,.035),rim,angle=-.22,e=.72)
oval((0,4.809,0),(.253,.115,.248),sun)
oval((0,4.971,0),(.058,.213,.062),teal,5)
oval((-.294,5.128,0),(.396,.178,.181),'2cc484',5,angle=-.49,n=24)
oval((.314,5.168,0),(.439,.209,.194),'a3e838',5,angle=.61,n=24)
oval((.339,5.216,.17),(.235,.021,.025),'f0ffac',5,angle=.58)
oval((-.298,5.135,.148),(.223,.019,.022),'92ffac',5,angle=-.47)
# Battery pack, collar, suit and charge indicator.
oval((0,2.62,-.346),(.52,.557,.279),teal,0,e=.58)
oval((0,2.617,0),(.613,.739,.468),milk,0,e=.83,n=24)
oval((0,2.039,0),(.495,.297,.355),navy,0)
oval((0,3.146,0),(.613,.149,.471),sun,1)
oval((0,2.672,.446),(.353,.279,.092),rim,0,e=.74)
oval((0,2.674,.508),(.278,.208,.06),teal,0,e=.74)
for j in (-1,0,1):
    oval((.129*j,2.674,.567),(.039,.115,.014),light if j!=1 else mint,0,e=.67,n=10)
for s in (-1,1):
    # Legs use the same knee and ankle pivots as the shared biped rig.
    right=s<0
    leg=17 if right else 18
    hip=(.24*s,1.932,0)
    knee=(-.338,1.155,.077) if right else (.54,1.198,-.012)
    foot=(-.422,.34,.05) if right else (.767,.34,-.044)
    rod(hip,knee,.172,rim,leg)
    rod(knee,foot,.139,navy,leg,0,255)
    oval(knee,(.237,.238,.24),teal,leg,0,128)
    oval((knee[0],knee[1],knee[2]+.184),(.156,.161,.077),milk,leg,0,128)
    x,_,z=foot
    for y,rx,ry,rz,c in [(.37,.302,.318,.437,milk),(.142,.32,.134,.48,navy),(.225,.315,.074,.462,teal)]:
        oval((x,y,z+.097),(rx,ry,rz),c,leg,0,255,e=.67)
    oval((x,.405,z+.506),(.157,.05,.031),sun,leg,0,255)
    for active in (False,True):
        batch=2 if active else 1
        arm=7+(not right)+2*active
        sh=(s*.441,3.071,0)
        elbow=(-.68,2.549,.011) if right else (.732,2.549,.011)
        hand=(-.83,2.02,.154) if right else (.904,2.02,.154)
        if active:
            elbow=(-.894,2.879,.324) if right else (.585,2.662,.459)
            hand=(-1.219,3.254,.856) if right else (-.148,2.489,1.017)
        rod(sh,elbow,.159,rim,arm,batch)
        rod(elbow,hand,.162,teal,arm,batch,255)
        oval(sh,(.242,.241,.243),teal,arm,batch)
        oval(elbow,(.201,.203,.201),navy,arm,batch,128)
        oval(hand,(.239,.252,.243),milk,arm,batch,255)
        x,y,z=hand
        oval((x,y,z+.212),(.12,.121,.054),sun,arm,batch,255)
        oval((x-s*.17,y+.072,z+.066),(.127,.141,.135),milk,arm,batch,255)
# Shader-controlled panels, traces, confetti and prompt.
for kind,number,steps in [(11,1,1),(12,12,1),(13,3,32),(19,10,1)]:
    for j in range(number):
        for i in range(steps+1):
            for y in (0,1):
                vertex((0,0,0),(0,0,1),'ffffff',kind,0,j,(i/steps,y))
            if i:
                k=len(vertices)//28-4
                quad(4 if kind==19 else 3,k,k+2,k+1,k+3)
image=BytesIO()
Image.new('RGB',(1,1),'white').save(image,'PNG')
texture=image.getvalue()
indices=sum(groups,[])
assert len(vertices)//28<65536 and max(indices)<len(vertices)//28
header=pack('<8I',len(texture),len(vertices)//28,len(indices),*map(len,groups))
(dst/'pet.bin').write_bytes(header+texture+vertices+pack(f'<{len(indices)}H',*indices))
print(len(vertices)//28,'vertices',len(indices)//3,'triangles')
