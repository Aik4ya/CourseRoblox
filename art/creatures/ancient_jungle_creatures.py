# Génère les cinq créatures de la Jungle antique au format CreatureProps, avec leurs squelettes (CreatureBones).
# Fil commun (décor IMP-156) : feuillages verts intenses, fleurs rouges, orange et jaunes, pierre de temple sculptée,
# jade et or. Aucun élément lumineux ni magique (la zone l'interdit). Validé par le propriétaire le 2026-12-10.
import math
from creature_kit import C, PAL, GLOW
h=lambda s:tuple(int(s[i:i+2],16) for i in(0,2,4))
PAL.update({k:(h(v),t) for k,v,t in(
 ("leaf","3fae3a","feuille"),("leafl","7fd64a","feuille claire"),("leafd","1f7a3a","feuille sombre"),
 ("red","e8402e","fleur rouge"),("orange","f28a2a","fleur orange"),("yellow","ffd23a","fleur jaune"),
 ("stone","a9a58c","pierre de temple"),("stones","8c8a72","pierre ombrée"),("stonel","c9c4a6","pierre claire"),
 ("jade","3fbf8f","jade"),("jadel","7ee0b4","jade clair"),("jaded","2a8c68","jade sombre"),("gold","ffc42e","or"),
 ("fur","9a6a42","pelage de capybara"),("furl","b98a5c","museau clair"),("furd","6e4a2c","pelage sombre"),("frog","f2d23a","grenouille"),
 ("black","2c2834","plumes noires"),("white","f4f0e0","blanc"),("legs","5a7fa8","pattes bleutées"),
 ("tapir","4e4a52","peau de tapir"),("tapirl","d8d2c6","selle claire"),("tapird","34313a","peau sombre"),
 ("gor","3d3843","pelage de gorille"),("gorc","5d5864","pelage argenté"),("face","2a2428","face"),
 ("jag","e8a83a","pelage de jaguar"),("jagl","f6d896","pelage clair"),("spot","3a2a1e","rosette"),("nose","8a4a4a","truffe"),
 ("green","2fae5a","plume verte"),("fur2","b88a5a","pelage clair"),("blackl","4a4458","reflet des plumes"),("skin","6fb7e0","peau bleue"),
 ("water","5ec8e6","eau"),("stoned","6f6c5a","pierre sombre"),("moss","5a8a3a","mousse"),("gorl","6a6572","touffes"),("jagd","c98626","pelage foncé"),("hoof","5c5850","sabot"),("blue","2f7fd8","plume bleue"),
 ("pink","f48cc0","rose"),("dark","221b20","sombre"),("iris","ffc42e","iris doré"))})

class Rig(C):
    """Créature dont chaque bloc porte le nom de son os ; k agrandit tout le dessin (les taches gardent leur taille)."""
    def __init__(s,n,k=1): C.__init__(s,n); s.cur=None; s.bones=[]; s.mir=False; s.k=k
    def bone(s,name,parent,px,py,pz): s.bones.append([name,parent,[round(px*s.k,2),round(py*s.k,2),round(pz*s.k,2)]]); s.cur=name
    def use(s,name): s.cur=name
    def a(s,*v): C.a(s,*[round(t*s.k,2) for t in v[:6]],v[6]); s.b[-1]+=[s.cur,s.mir]
    def m(s,x,y,z,sx,sy,sz,c): s.a(x,y,z,sx,sy,sz,c); s.mir=True; s.a(-x-sx,y,z,sx,sy,sz,c); s.mir=False
    def speckle(s,*v): s.cur=None; k=s.k; s.k=1; C.speckle(s,*v); s.k=k
def bones_lua(x,label):
    """Squelette au format CreatureBones : un os = un pivot et le centre de chacun de ses blocs (côté droit pour les paires « * »)."""
    f=lambda v:("%.2f"%v).rstrip("0").rstrip(".").replace("-0","0") if abs(v)<.005 else ("%.2f"%v).rstrip("0").rstrip(".")
    q=lambda v:float("%.2f"%v)
    o=[f"do -- {label} (os écrits par art/creatures/ancient_jungle_creatures.py : modifier les deux ensemble)",f'\tlocal b = skeleton("{x.n}")']
    names={n for n,_,_ in x.bones}
    for k,(name,parent,pv) in enumerate(x.bones):
        assert parent is None or parent in names or parent.replace("*","") in names,(x.n,parent)
        cs=[]
        for b in x.b:
            if b[8]!=name or (name[0]=="*" and b[9]): continue
            c=[q(b[i])+q(b[3+i])/2 for i in range(3)]
            assert name[0]!="*" or c[0]>0,(x.n,name,c)
            cs+=c
        assert k==0 or cs,(x.n,"os vide",name)
        args=", ".join(f(v) for v in pv)
        par="nil" if parent is None else f'"{parent}"'
        o.append(f'\tb("{name}", {par}, {args}'+(", centers("+", ".join(f(v) for v in cs)+")" if cs and k>0 else "")+")")
    o.append("end")
    print("--",x.n,len(x.bones)+sum(1 for n,_,_ in x.bones if n[0]=="*"),"os")
    return "\n".join(o)

def eye(d,x,y,z,brow,on_brow=None):
    """Œil des épiques et légendaires (même dessin qu'en zone 6), posé sur la face avant z ; d = bloc en miroir, x = bord intérieur, y = bas."""
    H=3.6
    d(x-.3,y,z-.5,3.9,H,.8,"dark"); d(x,y+.3,z-.75,3.3,H-.6,.5,"iris"); d(x+.5,y+.3,z-.95,1.5,2,.4,"dark"); d(x+.6,y+1.5,z-1.1,.7,.7,.3,"white")
    on_brow and on_brow()
    d(x-.6,y+H-.5,z-1.3,2.2,1.1,1.8,brow); d(x+1.4,y+H+.1,z-1.3,2.8,1.1,1.8,brow)
def simple_eye(m,x,y,z,w=2.6,H=3.2):
    """Œil des communes, peu communes et rares : bloc sombre, reflet blanc et petit second reflet."""
    m(x,y,z-.6,w,H,.6,"dark"); m(x+w*.3,y+H*.55,z-.8,w*.38,w*.38,.4,"white"); m(x+w*.72,y+H*.2,z-.8,w*.18,w*.18,.4,"white")
def bez(p0,p1,p2,p3,t): u=1-t; return [u**3*p0[k]+3*u*u*t*p1[k]+3*u*t*t*p2[k]+t**3*p3[k] for k in range(3)]

# 1. Capybrome : capybara à la broméliade ------------------------------------
x=Rig("BromeliadCapybara",1.8); a,m=x.a,x.m
x.bone("Body",None,0,6,0); x.c("corps en tonneau"); a(-4.5,3,-7,9,7,14,"fur"); a(-4,2.6,-6,8,.6,12,"furl"); a(-3.6,10,-5.6,7.2,.8,11,"furd")
x.bone("*FrontLeg","Body",3.6,4,-4.5); x.c("pattes avant"); m(2.4,0,-6.4,2.6,3.6,2.8,"furd"); m(2.4,0,-6.8,2.6,.8,.6,"dark")
x.bone("*BackLeg","Body",3.6,4,4.5); x.c("pattes arrière"); m(2.4,0,3.2,2.8,3.6,3,"furd"); m(2.4,0,2.8,2.8,.8,.6,"dark")
x.bone("Head","Body",0,8,-7); x.c("tête carrée"); a(-3.6,4.6,-13,7.2,6,6.4,"fur"); a(-3.2,10.6,-12.4,6.4,.6,5,"furd")
x.c("museau large et plat"); a(-3.2,4.6,-15.2,6.4,4,2.4,"fur"); a(-3,4.4,-15.6,6,1.4,.6,"furl"); m(.9,8.3,-15.3,.6,.3,.6,"dark")
x.c("oreilles"); m(2.4,10.6,-9.4,1.4,1.2,1,"furd")
x.c("joues"); m(3.0,7.9,-13.3,.6,.5,.3,"pink")
x.c("yeux"); simple_eye(m,1.2,8.6,-13,1.6,1.8)
x.bone("Plant","Body",0,10,0); x.c("broméliade : rosette rouge et orange")
a(-2.2,10.6,-2.2,4.4,1.2,4.4,"leafd"); a(-1.6,11.6,-1.6,3.2,1.6,3.2,"red")
for i in range(8):
    th=2*math.pi*i/8; dx,dz=math.cos(th),math.sin(th); col=("red","orange")[i%2]
    a(dx*2.4-.7,11,dz*2.4-.7,1.4,2.6,1.4,col); a(dx*3.4-.5,13.4,dz*3.4-.5,1,1.4,1,"yellow" if i%2 else "orange")
for i in range(4):
    th=2*math.pi*(i+.5)/4; dx,dz=math.cos(th),math.sin(th)
    a(dx*3.2-.9,10.6,dz*3.2-.9,1.8,1,1.8,"leaf"); a(dx*4.4-.6,11.4,dz*4.4-.6,1.2,.8,1.2,"leafl")
x.bone("Frog","Plant",0,13.2,0); x.c("petite grenouille jaune"); a(-.7,13.2,-.7,1.4,.9,1.4,"frog"); m(.1,14,-.8,.4,.4,.3,"dark")
x.use("Body"); x.c("rondeurs, flancs et touffes"); a(-4,3.6,-7.6,8,5.4,.6,"fur"); a(-4,3.6,7,8,5.4,.6,"fur"); m(4.5,3,-6.4,.3,1,12.8,"furd")
for Y,Z,L in((4.4,-5.4,3),(5.6,-.8,2.4),(4.2,3.4,2.8),(8.4,-3.2,2.2),(8.8,2.6,1.8)): m(4.5,Y,Z,.3,.9,L,"fur2")
for Z in(-5,-1.4,2.2): m(4.6,7.6,Z,.4,.9,1.8,"fur2"); m(4.6,6.2,Z+1,.4,.7,1.2,"furd")
a(-.8,6,7.5,1.6,1.4,.8,"furd"); a(2.2,10.8,2.6,1.4,.4,1.2,"leafl"); a(-3,10.8,-3.6,1.2,.4,1,"leaf")
x.use("*FrontLeg"); x.c("genoux et doigts"); m(2.3,2.6,-6.6,2.8,1,3.2,"fur")
for X in(2.5,3.3,4.1): m(X,0,-6.95,.6,.5,.5,"dark")
x.use("*BackLeg"); x.c("cuisses et doigts"); m(2.2,3,2.4,3.2,4.4,4.4,"fur"); m(2.3,6.6,3,2.6,1,3.4,"fur2")
for X in(2.5,3.4,4.3): m(X,0,2.65,.6,.5,.5,"dark")
x.use("Head"); x.c("joues, sourcils, moustaches et dents"); m(3.5,5.4,-12.4,.5,3,4,"fur2"); m(1,10.4,-13.2,2.4,.5,.4,"furd")
m(3.1,6.6,-15.3,1.2,.2,.2,"dark"); m(3.1,7.2,-15.1,1,.2,.2,"dark"); a(-.7,4.2,-15.5,1.4,.6,.3,"white"); a(-2.8,8.6,-15,5.6,.4,2,"fur2")
m(2.6,10.8,-9.6,.8,.7,.2,"pink"); m(2.2,11.6,-9.4,1.8,.4,1,"furd"); a(-2.4,10.8,-11,4.8,.5,2.4,"fur2")
x.use("Plant"); x.c("eau, fleurettes et longues feuilles"); a(-1.2,13.1,-1.2,2.4,.2,2.4,"water")
for X,Z in((1,1),(-1.4,.6),(.9,-1.3)): a(X-.3,13.2,Z-.3,.6,.8,.6,"yellow")
for i in range(8):
    th=2*math.pi*(i+.25)/8; dx,dz=math.cos(th),math.sin(th)
    a(dx*4.2-.5,10.5,dz*4.2-.5,1,.5,1,"leaf"); a(dx*5.1-.4,10.1,dz*5.1-.4,.8,.5,.8,"leafd")
x.use("Frog"); x.c("yeux, pattes et ventre de la grenouille"); m(.15,14,-.75,.55,.55,.55,"frog"); m(.25,14.2,-.85,.3,.3,.2,"dark"); m(.55,13.2,-.95,.4,.3,.5,"frog"); m(.6,13.2,.3,.5,.4,.7,"frog"); a(-.4,13.2,-.8,.8,.5,.2,"orange")
x.speckle(14,{"fur"},51); A=x

# 2. Toucanjade : toucan au bec de jade cerclé d'or --------------------------
x=Rig("JadeToucan",1.9); a,m=x.a,x.m
x.bone("Body",None,0,8,0); x.c("corps"); a(-3.4,4,-3.6,6.8,8,7.2,"black"); a(-2.8,6.4,-3.9,5.6,3,.4,"white"); a(-2.8,9.4,-3.9,5.6,2.4,.4,"yellow"); a(-2,4,3.5,4,1.4,.4,"red")
x.bone("*Leg","Body",1.6,4,0); x.c("pattes bleutées"); m(1,1,-.5,1,3,1,"legs"); m(.6,0,-1.8,1.8,1,2.6,"legs")
x.bone("*Wing","Body",3.4,11,0); x.c("ailes"); m(3.4,5,-2.6,1,6.4,6.4,"black"); m(3.5,5,2.6,.9,2.4,1.6,"jaded")
x.bone("Tail","Body",0,6,3.6); x.c("queue en feuilles de bananier"); m(.2,4.2,3.6,2.2,.8,7.4,"leaf"); m(1.1,5,3.6,.4,.2,7,"leafl"); m(.4,3.8,10.4,1.8,.8,1.4,"leafd")
x.bone("Head","Body",0,12,-1); x.c("tête"); a(-3.6,12,-4,7.2,6,6,"black"); m(3.55,13.4,-3,.3,3,2.6,"orange")
x.c("yeux au-dessus du bec"); simple_eye(m,2,15.4,-4,1.4,1.8)
x.bone("Beak","Head",0,14,-4); x.c("grand bec de jade, anneaux d'or")
a(-1.8,12.4,-12,3.6,3.8,8,"jade"); a(-1.5,16.2,-11.4,3,.6,7.4,"jadel"); a(-1.4,12.4,-13.4,2.8,2.8,1.4,"jaded")
a(-1.9,12.3,-7.4,3.8,4,.6,"gold"); a(-1.9,12.3,-10.2,3.8,4,.6,"gold")
m(1.75,13.4,-9.2,.2,1.2,.6,"jaded"); m(1.75,14.8,-8.6,.2,.6,1.2,"jaded")
x.use("Body"); x.c("épaules, dos, ventre et liseré du plastron"); a(-3.8,7.4,-3.2,7.6,4,6,"black"); a(-3,11.6,2,6,.6,1.6,"blackl"); a(-3,3.4,-3.2,6,.6,6.4,"black"); a(-2.8,11.8,-4,5.6,.4,.4,"orange")
a(-1.6,3.4,3,3.2,.8,1.2,"red"); a(-1.4,3.6,3.6,2.8,.8,4,"black")
for i,X in enumerate((-2.2,-.8,.6,2)): a(X-.5,6.1,-3.95,1,.5,.5,("white","yellow")[i%2])
x.use("*Wing"); x.c("plumes des ailes"); m(3.45,9.4,-2.4,.9,1.4,5.4,"blackl"); m(3.5,3.2,1.8,.8,2.4,3.8,"black"); m(3.55,2.8,4.4,.7,1,1.4,"blackl"); m(4.35,6,-1.4,.3,.5,3.4,"blackl"); m(4.35,7.6,-1,.3,.5,3,"blackl")
x.use("*Leg"); x.c("doigts et griffes"); m(.6,0,-2,.5,.4,.3,"dark"); m(1.9,0,-2,.5,.4,.3,"dark"); m(.9,3.6,-.6,1.2,.8,1.2,"black"); m(1,0,.8,.8,.6,1,"legs")
x.use("Tail"); x.c("nervures et bords déchirés des feuilles")
for Z in(5,7,9): m(.5,5,Z,.6,.2,.4,"leafl"); m(1.6,5,Z+.6,.6,.2,.4,"leafl")
m(.05,4.3,6,.3,.5,1,"leafd"); m(2.1,4.3,8.4,.3,.5,1,"leafd")
x.use("Head"); x.c("calotte, peau bleue et nuque"); a(-3.2,18,-3.6,6.4,.6,5.2,"blackl"); m(1.7,14.9,-4.1,2.1,2.8,.2,"skin"); a(-3,13,1.6,6,4,.8,"black")
x.use("Beak"); x.c("base, bec inférieur, narines, dents et gravures"); a(-2.1,12.2,-6.2,4.2,4.4,2.2,"jade"); a(-1.85,13.4,-12.2,3.7,.3,5.6,"jaded"); m(.6,16.4,-5.6,.4,.3,.4,"dark")
a(-1.2,11.8,-14,2.4,1.2,.8,"jaded"); a(-.5,16.8,-11,1,.3,6.4,"jadel")
for Z in(-8.4,-9.4,-11.4,-12.4): m(1.75,12.3,Z,.2,.5,.6,"jaded")
m(1.85,14,-11.6,.2,.6,.6,"gold"); m(1.85,14.2,-8.6,.2,.6,.6,"gold")
x.speckle(10,{"black"},52); B=x

# 3. Masquapir : tapir au masque de temple -----------------------------------
x=Rig("MaskTapir",1.6); a,m=x.a,x.m
x.bone("Body",None,0,9,0); x.c("corps et selle claire"); a(-4.5,5,-8,9,8,17,"tapir"); a(-4.6,5.6,-1,9.2,7.6,6,"tapirl"); a(-4,4.6,-7,8,.6,15,"tapird")
x.bone("*FrontLeg","Body",3.6,6,-5.5); x.c("pattes avant"); m(2.4,0,-7,3,5.6,3,"tapird"); m(2.3,0,-7.3,3.2,1,.8,"dark")
x.bone("*BackLeg","Body",3.6,6,6); x.c("pattes arrière"); m(2.4,0,4.6,3,5.6,3,"tapird"); m(2.3,0,4.3,3.2,1,.8,"dark")
x.bone("Tail","Body",0,11,9); x.c("queue"); a(-.8,10,9,1.6,1.6,1,"tapird")
x.bone("Head","Body",0,10,-8); x.c("tête"); a(-3.6,6,-13,7.2,7.4,5.4,"tapir")
x.c("masque de pierre sculpté"); a(-4.2,6.4,-13.8,8.4,8,.8,"stone"); a(-4.4,14.2,-14,8.8,1,1.4,"stonel"); a(-3.6,7.2,-14.1,7.2,.4,.3,"stones"); a(-.5,8,-14.1,1,5.4,.3,"stones")
m(.9,9.6,-14.1,3.2,2.8,.3,"jade")
x.c("yeux de jade"); simple_eye(m,1.4,9.9,-14.1,2.2,2.2)
x.c("disques d'oreilles en or"); m(4,9.6,-12.4,1,2.8,2.8,"gold"); m(4.8,10.4,-11.6,.4,1.2,1.2,"jaded")
x.c("trompe qui s'affine en courbe douce sous le masque")
N=5
for i in range(N):
    t=i/(N-1); _,Y,Z=bez((0,7.6,-14.2),(0,6.6,-16.4),(0,5.2,-17.4),(0,3.6,-17.6),t); w=2.8-1.2*t
    x.bone("Trunk" if i==0 else ("TrunkTip" if i==N-1 else f"Trunk{i+1}"),"Head" if i==0 else ("Trunk" if i==1 else f"Trunk{i}"),0,Y,Z)
    a(-w/2,Y-w/2,Z-w/2,w,w,w,("tapir","tapird")[i>=3])
    if i<N-1:  # bloc intermédiaire : la courbe reste douce
        _,Y2,Z2=bez((0,7.6,-14.2),(0,6.6,-16.4),(0,5.2,-17.4),(0,3.6,-17.6),t+.5/(N-1)); w2=w-.6/(N-1)*2
        a(-w2/2,Y2-w2/2,Z2-w2/2,w2,w2,w2,("tapir","tapird")[i>=2])
a(-.6,2.6,-18.1,1.2,.4,.3,"dark")
x.bone("Crest","Head",0,15,-11); x.c("crête de fougères")
for i in range(4):
    Z=-12.6+i*2.6; H=3.4-.5*i
    a(-.5,15.2,Z,1,H,1.2,"leaf"); m(.5,15.6+H*.4,Z+.1,1.2,.5,.9,"leafl"); a(-.6,15.2+H,Z+.6,1.2,.8,1.4,"leafd")
x.use("Body"); x.c("bosse, croupe, cou, plis et mousse"); a(-4.2,12.6,-7.4,8.4,1,6,"tapir"); a(-4.2,12.6,3,8.4,1,5,"tapir"); a(-4.2,12.6,-1.2,8.4,1,4.4,"tapirl"); a(-3.6,7,-9.6,7.2,6,2,"tapir")
for Z in(-6.4,-4.6): m(4.55,8.4,Z,.3,2.8,.4,"tapird")
for Z in(6.6,8.2): m(4.55,8,Z,.3,2.6,.4,"tapird")
a(1,13.6,4,2,.4,2,"moss"); a(1.4,14,4.4,.8,.6,.8,"leafl"); a(-.6,8.8,9.6,1.2,1.4,.8,"tapird")
x.use("*FrontLeg"); x.c("genoux et sabots"); m(2.2,3,-7.2,3.4,1.2,3.4,"tapir")
for X in(2.4,3.3,4.2): m(X,0,-7.6,.7,.8,.6,"hoof")
x.use("*BackLeg"); x.c("cuisses et sabots"); m(2.1,3.4,4.2,3.6,3,3.8,"tapir")
for X in(2.4,3.3,4.2): m(X,0,4,.7,.8,.6,"hoof")
x.use("Head"); x.c("bordures, crocs gravés, glyphes et oreilles"); m(3.8,6.4,-14.15,.4,7.8,.3,"stonel"); m(1.2,6,-14.2,.8,1,.4,"stonel"); m(2.8,6,-14.2,.8,1,.4,"stonel")
m(1,12.4,-14.3,3.4,.8,.5,"stones"); a(-.9,12.6,-14.4,1.8,1.4,.3,"jade"); a(-.4,13,-14.6,.8,.6,.3,"gold"); m(2.4,7.4,-14.25,1.2,1.2,.2,"jaded")
for X in(-3.4,-2,1.4,2.8): a(X,14.4,-14.2,.6,.6,.3,"stones")
m(2.8,15.2,-11.6,1.6,1.8,1,"tapir"); m(2.7,16.8,-11.6,1.8,.4,1.1,"tapirl"); m(4.3,8,-11.6,.6,1.2,.6,"jade"); m(4.1,11.8,-12.2,.6,.4,2,"gold")
x.use("Crest"); x.c("folioles basses des fougères")
for i in range(4): m(.5,15.4,-12.4+i*2.6,1.6,.4,.8,"leafd")
x.speckle(10,{"tapir"},53); D3=x

# 5. Gorillamide (légendaire) : gorille portant une pyramide et son sanctuaire ---
x=Rig("PyramidGorilla"); a,m=x.a,x.m
x.bone("Body",None,0,20,2); x.c("torse massif"); a(-9,12,-6,18,14,14,"gor"); a(-6,13,-6.6,12,10,.8,"gorc"); a(-8,11,-4,16,1.4,10,"gor")
x.c("pyramide à degrés sur le dos")
STEPS=5; SH=3.2
for i in range(STEPS):
    w=20-3.4*i; d=16-2.6*i; z=-3+1.3*i; y=26+SH*i
    x.bone(f"Step{i+1}","Body" if i==0 else f"Step{i}",0,y,z+d/2)
    a(-w/2,y,z,w,SH,d,("stone","stones")[i%2]); a(-w/2-.1,y+SH-.6,z-.1,w+.2,.6,d+.2,"gold" if i%2 else "stonel")
    a(-1.6,y,z-.5,3.2,SH,.5,"stonel"); i<STEPS-1 and a(-1.4,y+.6,z-.7,2.8,.5,.2,"stones")
x.c("lianes et fleurs sur les marches")
for k,(X,Y,Z,c) in enumerate(((7.4,27,-3.2,"red"),(-8.2,27.4,-3.2,"orange"),(5.2,30.6,-2,"yellow"),(-5.6,33.6,-.6,"red"),(3.2,36.8,.6,"orange"))):
    x.bone(f"Vine{k+1}",f"Step{[1,1,2,3,4][k]}",X+.4,Y+3.4,Z); a(X,Y,Z-.3,.8,3.4,.6,"leafd"); a(X-.4,Y-.4,Z-.7,1.6,1.4,1.4,c)
TOP=26+SH*STEPS
x.bone("Shrine",f"Step{STEPS}",0,TOP,3.4); x.c("sanctuaire au sommet"); a(-3,TOP,1.2,6,5,5.4,"stonel"); a(-3.8,TOP+5,.6,7.6,1.2,6.6,"stone"); a(-2.6,TOP+6.2,1.2,5.2,1.2,5.4,"stones"); a(-.9,TOP+7.4,3,1.8,1.4,1.8,"gold")
a(-2,TOP+.2,.8,4,3.8,.6,"dark")
for i,(X,Y,c) in enumerate(((-1.8,.4,"red"),(.3,.4,"orange"),(-1.8,1.6,"yellow"),(.3,1.6,"red"),(-1.8,2.6,"orange"),(.3,2.6,"yellow"))):
    x.bone(f"Petal{i+1}","Shrine",X+.75,TOP+Y+.6,1.15); a(X,TOP+Y,.85,1.5,1.2,.6,c)  # plus épais qu'une tache (0,45)
x.bone("*Door","Shrine",2.1,TOP+2,.4); x.c("portes de jade"); m(.05,TOP+.2,.4,2.05,3.8,.4,"jaded"); m(.7,TOP+1.6,.2,.8,.8,.2,"gold")
x.bone("*Arm","Body",8.6,24,-1); x.c("bras"); m(8.4,13,-4,5.4,12,6,"gor")
x.bone("*Fern","*Arm",11,24.5,-1); x.c("épaulettes de fougères"); m(8,24,-4.4,6,1,6.8,"leaf"); m(8.6,25,-3.6,4.6,.8,5,"leafl")
x.bone("*Forearm","*Arm",11,13,-1); x.c("avant-bras"); m(9.2,3,-4.6,5.8,10.4,6.6,"gor"); m(14.9,4,-2,.6,8,.8,"leafd")
x.bone("*Vine","*Forearm",15.2,4.4,-1.6); x.c("liane fleurie"); m(14.8,.6,-2.2,1.4,1.4,1.4,"red"); m(15.1,2,-1.9,.8,2.4,.8,"leafd")
x.bone("*Hand","*Forearm",12,3,-1); x.c("poings sur le sol"); m(9,0,-5.4,6.4,3,7.4,"gorc")
for k,X in enumerate((9.4,11,12.6)): x.bone(f"*Knuckle{k+1}","*Hand",X+.6,1.4,-5.4); m(X,1.4,-5.7,1.2,1.2,.3,"face")
x.bone("*Leg","Body",5,12,4); x.c("jambes"); m(2.6,2,1,6,10.4,7,"gor"); m(2.2,0,-.6,6.8,2,8.6,"gorc")
x.bone("Head","Body",0,25,-6); x.c("tête"); a(-5,20,-12,10,10,7,"gor"); a(-4,20.4,-12.4,8,7.4,.6,"face")
x.bone("Crest","Head",0,30,-7.5); x.c("crête"); a(-3,30,-10,6,2,5,"gor"); a(-2,32,-9,4,1,3,"gorc")
x.bone("*Ear","Head",5.2,26,-8); x.c("oreilles"); m(5,25,-9,1,2,2,"face")
x.bone("Jaw","Head",0,21.4,-11.6); x.c("museau"); a(-3.6,18.6,-14,7.2,3.6,3.2,"face"); m(.5,21.2,-14.2,.9,.6,.3,"dark"); a(-2,19.2,-14.2,4,.3,.3,"dark")
x.bone("*Eye","Head",2.85,25.4,-12.4); x.c("yeux"); eye(m,1,23.6,-12.4,"gor",on_brow=lambda:x.bone("*Brow","Head",3,27.4,-13.2))
x.use("Body"); x.c("pectoraux, abdomen, bosse des épaules et touffes"); m(.3,19,-6.9,5,4.6,.6,"gorc"); a(-.2,19,-7,.4,4.6,.6,"face")
for Y in(13.4,15.2,17): a(-3,Y,-6.95,6,.8,.4,"face")
a(-8.6,24.4,-5,17.2,1.6,12,"gor")
for Z in(-4,-1,2,5):
    m(8.9,14.4,Z,.4,1.8,1.8,"gorl"); m(8.9,18.6,Z+.8,.4,1.6,1.6,"gorl")
x.use("*Arm"); x.c("touffes et brassard d'or"); m(9,20,-4.2,5.8,1.2,6.4,"gold"); m(14.5,20.2,-2.4,.4,.8,.8,"jade"); m(13.7,15.4,-3,.6,2,2,"gorl"); m(13.7,17.8,-1.4,.6,1.6,1.6,"gorl"); m(8.2,15,-4.2,.4,1.6,2,"gorl")
x.use("*Forearm"); x.c("touffes et bracelet"); m(9.1,9,-4.7,6,1,6.8,"gold"); m(15,9.2,-2.8,.3,.6,.6,"jade"); m(14.9,5,-4,.5,1.8,1.8,"gorl"); m(9.8,11,-4.9,1.6,1.6,.4,"gorl")
x.use("*Hand"); x.c("pouces"); m(8.4,.4,-5,1,1.4,2,"gorc")
x.use("*Leg"); x.c("orteils et genoux"); m(2.5,9.4,-.4,6.2,2,1.6,"gorl")
for X in(2.6,4.1,5.6): m(X,0,-1,1,.8,.6,"face")
x.use("Head"); x.c("arcade, joues, arête du nez"); a(-4.6,28.2,-12.6,9.2,1,1,"gor"); m(4.6,21,-11.6,1,4,4,"gor"); a(-1.2,21.6,-14.3,2.4,.8,.3,"gorc")
x.use("Jaw"); x.c("lèvres et crocs"); a(-3.4,18.4,-14.3,6.8,.6,.3,"gorc"); m(1.2,18.6,-14.35,.7,1,.3,"white")
x.use("*Ear"); m(5.6,25.4,-9.4,.4,1.2,1.2,"gorc")
for i in range(STEPS):
    w=20-3.4*i; d=16-2.6*i; z=-3+1.3*i; y=26+SH*i
    x.use(f"Step{i+1}"); x.c("glyphes, pierres d'angle et mousse")
    for X in(-w/4,w/4): a(X-.7,y+.8,z-.3,1.4,1.4,.3,"jaded"); a(X-.3,y+1.2,z-.5,.6,.6,.2,"gold")
    m(w/2-1,y,z-.2,1,SH-.6,1,"stoned"); m(w/2-1,y,z+d-.8,1,SH-.6,1,"stoned")
    m(w/2-.15,y+.8,z+d/2-.7,.3,1.4,1.4,"jaded")
    a(w/2-3.4,y+SH,z+.4,2,.5,1.4,"moss"); a(-w/2+1.2,y+SH,z+d-2,1.6,.5,1.2,"moss")
for k,(X,Y,Z,c) in enumerate(((7.4,27,-3.2,"red"),(-8.2,27.4,-3.2,"orange"),(5.2,30.6,-2,"yellow"),(-5.6,33.6,-.6,"red"),(3.2,36.8,.6,"orange"))):
    x.use(f"Vine{k+1}"); a(X+.8,Y+1.6,Z-.5,1,.4,.8,"leaf"); a(X-1,Y+2.6,Z-.5,1,.4,.8,"leafl"); a(X-.2,Y+1.2,Z-1.1,.6,.6,.6,"yellow")
x.use("Shrine"); x.c("colonnes, linteau, toit doré et crête de jade"); m(2.2,TOP,.2,.8,5,.8,"stonel"); a(-2.4,TOP+4.1,.5,4.8,.8,.7,"gold"); a(-3.9,TOP+5,.5,7.8,.4,6.8,"gold"); a(-.5,TOP+8.8,3.4,1,1.2,1,"jade")
for X in(-2.2,-.6,1): a(X,TOP+4.25,.35,.6,.5,.2,"jaded")
x.use("*Vine"); m(15.4,3.2,-2.4,.8,.4,1,"leaf"); m(14.4,1.4,-1.4,.6,.6,.6,"yellow")
x.use("Step1"); x.c("escalier central et têtes de jaguar de pierre aux angles")
for i in range(STEPS):
    y=26+SH*i; z=-3+1.3*i
    for k in range(3): a(-1.4,y+k*SH/3,z-.9+k*.15,2.8,SH/3,.5,("stonel","stone")[k%2]) if i==0 else None
for X in(-8.6,7):
    a(X,29.2,-3.6,1.6,1.6,1.6,"stone"); a(X+.1,29.6,-3.9,1.4,.6,.4,"stoned"); a(X+.2,30.4,-3.8,.4,.4,.3,"jade"); a(X+1,30.4,-3.8,.4,.4,.3,"jade"); a(X+.2,30.8,-3.4,.4,.6,.6,"stones"); a(X+1,30.8,-3.4,.4,.6,.6,"stones")
x.c("lianes qui pendent le long des flancs")
for k,(X,Z,L) in enumerate(((9.4,3.6,4.4),(9.4,7.4,3.4),(-10,4.4,4),(-10,8.4,3))):
    sd=1 if X>0 else -1
    for j in range(int(L/1.1)): a(X,26-j*1.1,Z+(j%2)*.3,.6,1.1,.6,"leafd")
    a(X-.3*sd,26-L,Z-.2,1,1,1,("red","orange","yellow","red")[k]); a(X+.2*sd,25,Z+.6,.8,.4,1,"leaf")
x.use("Body"); x.c("dos argenté et touffes")
for X in(-6,-2,2,6): a(X-1,25.6,8,2,1,2,"gorl"); a(X-.6,24.6,10.4,1.2,1.2,1,"gorc")
for Z in(-3.4,0,3.4): m(5.6,26,Z,1,.8,1.2,"gorl")
x.speckle(24,{"gor"},54); L=x

# 4. Jaguaroi (épique) : roi-jaguar à la coiffe de plumes -----------------------
x=Rig("JaguarKing"); a,m=x.a,x.m
x.bone("Body",None,0,17,0); x.c("corps puissant"); a(-7,12,-11,14,11,24,"jag"); a(-6,11.4,-9,12,.8,20,"jagl")
x.c("rosettes")
for Z in(-8,-3,2,7): m(6.9,15,Z,.3,2,2,"spot"); m(6.9,19,Z+2.4,.3,1.6,1.6,"spot")
for i,Z in enumerate((-9,-5,-1,3,7)):
    x.bone(f"Plate{i+1}","Body",0,23,Z+1.6); x.c("plaques de pierre gravées en créneaux")
    a(-3.6,23,Z,7.2,3.6,3.2,("stone","stonel")[i%2]); a(-3.8,26.6,Z+.2,7.6,.7,2.8,"gold"); a(-1.5,27.3,Z+.6,3,1,2,"jade")
    m(3.6,24,Z+.7,.3,1.8,1.8,"jade"); m(3.9,24.5,Z+1.2,.2,.8,.8,"gold")
x.bone("*Shoulder","Body",6,22,-8); x.c("épaulières de pierre et d'or"); m(5.6,19,-11,3,4.6,5.6,"stone"); m(5.5,23.4,-11.2,3.2,.8,6,"gold"); m(8.4,20.4,-9.4,.4,2,2,"jade")
x.bone("*FrontLeg","Body",4.6,13,-8); x.c("pattes avant et bracelets"); m(2.8,2,-10.4,4.4,11,4.4,"jag"); m(2.6,5,-10.6,4.8,1.4,4.8,"gold"); m(7.4,5.4,-9.2,.4,.7,.7,"jade")
x.bone("*FrontPaw","*FrontLeg",5,2,-8); m(2.5,0,-11.6,4.6,2.4,5.4,"jagl"); m(2.8,0,-11.9,.8,.8,.4,"white"); m(4.4,0,-11.9,.8,.8,.4,"white")
x.bone("*BackLeg","Body",4.6,14,9.5); x.c("pattes arrière"); m(2.8,2,7.4,4.6,12,4.6,"jag"); m(7.35,8,8.4,.3,1.8,1.8,"spot"); m(2.6,4,7.2,5,1.4,5,"gold")
x.bone("*BackPaw","*BackLeg",5,2,9.5); m(2.5,0,6.6,5,2.4,5.6,"jagl")
x.bone("Neck","Body",0,20,-10); x.c("poitrail et collier de jade"); a(-4.6,16,-14.4,9.2,9.6,5,"jag"); a(-5.2,17,-15,10.4,2.6,6,"jade"); a(-5.3,16.4,-15.2,10.6,.8,6.4,"gold")
x.bone("Pendant","Neck",0,16.4,-15.2); a(-1.7,13.4,-15.6,3.4,3.4,.8,"gold"); a(-.9,14.2,-16,1.8,1.8,.5,"jade")
x.bone("Head","Neck",0,24,-15); x.c("tête"); a(-5,20,-22.4,10,8.6,8.4,"jag"); a(-.6,28.6,-20,1.2,.3,1.2,"spot"); m(1.6,28.6,-18.6,1,.3,1,"spot")
x.bone("Snout","Head",0,21.6,-22.4); x.c("museau"); a(-3,20.2,-25.2,6,3.4,3,"jagl"); a(-1.2,22.9,-25.4,2.4,1,1,"nose"); a(-.2,21.4,-25.3,.4,1.6,.2,"spot")
x.bone("Jaw","Head",0,20.2,-20.6); x.c("mâchoire et crocs"); a(-2.8,18.6,-24.6,5.6,1.6,5,"jagl"); m(.8,18,-24.7,.6,.9,.6,"white")
x.bone("*Ear","Head",3.6,28.4,-17.6); x.c("oreilles et boucles d'or"); m(3,30.2,-17.6,2.2,2.2,1.6,"jag"); m(3.4,30.5,-17.8,1.4,1.3,.3,"jagl"); m(3.6,32.4,-17.4,1,.8,1,"spot"); m(5.05,25,-18.6,.6,1.6,.6,"gold")
x.bone("*Eye","Head",2.85,25.2,-22.4); x.c("yeux"); eye(m,1.2,23.2,-22.4,"jag",on_brow=lambda:x.bone("*Brow","Head",3,27.2,-23.2))
x.bone("Crown","Head",0,29,-18.6); x.c("bandeau d'or et médaillon"); a(-5.4,28.6,-22.6,10.8,2,6.4,"gold"); a(-1.7,28.8,-23.2,3.4,3.4,.6,"jade"); a(-.8,29.6,-23.4,1.6,1.6,.3,"jadel")
x.c("coiffe de plumes en éventail")
FEATHERS=((-6,7,"green"),(-4,9.5,"red"),(-2,11.5,"blue"),(0,13,"green"),(2,11.5,"blue"),(4,9.5,"red"),(6,7,"green"))
for i,(X,H,c) in enumerate(FEATHERS):
    x.bone(f"Plume{i+1}","Crown",X*.4,30.6,-18.6)
    for s in range(3):
        cx=X*(.4+.3*s); a(cx-.8,30.6+H*s/3,-19.2,1.6,H/3+.2,1.2,c)
    cx=X*1.3; a(cx-.9,30.6+H,-19.3,1.8,1.4,1.4,"yellow" if c!="red" else "orange")
x.c("queue et fleur d'héliconia")
N=6
for i in range(N):
    X,Y,Z=bez((0,19,11.5),(0,17,18),(0,14,22),(0,20,27),i/(N-1)); w=3.2-1.2*i/(N-1)
    x.bone(f"Tail{i+1}","Body" if i==0 else f"Tail{i}",0,Y,Z)
    a(-w/2,Y-w/2,Z-w/2,w,w,w,("jag","jagl")[i%2]); i in(1,3) and a(-w/2-.05,Y+w/2-.4,Z-.5,w+.1,.4,1,"spot")
x.bone("Flower","Tail6",0,21.6,27)
for j in range(6):
    sd=(-1,1)[j%2]; a(sd*1.4-1.2,21.4+j*1.8,26.2,2.4,1.6,2,"red"); a(sd*3-.6,22.6+j*1.8,26.5,1.2,.7,1.4,"yellow")
a(-.6,21,26.6,1.2,11.4,1.2,"leafd"); a(-1.4,31.6,26.2,2.8,1.6,2,"orange")
x.use("Body"); x.c("rosettes complètes, ombre des flancs, poitrail")
def rosette(X,Y,Z,s=1):
    m(X,Y,Z,.3,.6*s,1.8*s,"spot"); m(X,Y+1.2*s,Z,.3,.6*s,1.8*s,"spot"); m(X,Y+.6*s,Z-.4*s,.3,.6*s,.5*s,"spot"); m(X+.05,Y+.6*s,Z+.4*s,.25,.6*s,1*s,"jagd")
for Y,Z in((13.4,-5.6),(13.4,.6),(13.4,6.4),(17.6,-8.6),(17.6,-2.4),(17.6,4),(20.4,-5),(20.4,1.6)): rosette(6.9,Y,Z)
m(6.9,12,-10,.3,1,22,"jagd"); a(-3.6,13.6,-14.6,7.2,2.8,1,"jagl")
for k,X in enumerate(range(-4,5,2)): a(X-.4,15.9,-15.5,.8,.8,.8,("gold","jade")[k%2])
x.use("*FrontLeg"); x.c("taches des pattes avant"); m(7.15,7.4,-9.6,.3,1.2,1.2,"spot"); m(7.15,9.6,-8.4,.3,1,1,"spot"); m(7.15,11.4,-9.8,.3,1.2,1.2,"spot")
x.use("*FrontPaw"); x.c("doigts"); m(3.6,0,-11.75,.25,1.6,.3,"jagd"); m(5.2,0,-11.75,.25,1.6,.3,"jagd")
x.use("*BackLeg"); x.c("cuisses tachetées"); m(7.35,10.6,9.6,.3,1.4,1.4,"spot"); m(7.35,12.4,7.8,.3,1.2,1.2,"spot"); m(2.4,9,6.8,5.2,5,5.4,"jag")
x.use("*BackPaw"); m(3.7,0,6.45,.25,1.6,.3,"jagd"); m(5.4,0,6.45,.25,1.6,.3,"jagd")
x.use("*Shoulder"); x.c("glyphes des épaulières"); m(8.65,21,-10.6,.3,1,1,"gold"); m(8.65,21,-7.6,.3,1,1,"gold"); m(8.65,19.4,-9.2,.3,.8,3.2,"stoned")
x.use("Head"); x.c("joues, menton et moustaches"); m(4.6,20.2,-22.6,1.2,2.6,2.8,"jagl"); m(3,21.4,-25.3,2.2,.2,.2,"white"); m(3,22,-25.1,2,.2,.2,"white"); m(.6,27.2,-22.7,1.2,.3,.3,"spot"); m(2.2,27.6,-22.7,.8,.3,.3,"spot")
x.use("Jaw"); a(-2,17.8,-23.8,4,.8,3,"jagl")
x.use("Crown"); x.c("pierres du bandeau"); m(3,29.1,-22.85,1,1,.3,"red"); m(4.6,29.3,-22.75,.6,.6,.2,"jade")
for i,(X,H,c) in enumerate(FEATHERS):
    x.use(f"Plume{i+1}"); cx=X*1.0; a(cx-.25,30.6+H*.55,-19.45,.5,H*.3,.3,"white" if c!="blue" else "yellow")
x.use("Flower"); x.c("tiges et bractées")
for j in range(6): sd=(-1,1)[j%2]; a(sd*.8-.3,21.2+j*1.8,26.4,.6,.6,1.6,"leaf")
x.speckle(16,{"jag"},55); E=x

open(__file__.replace(".py",".out.luau"),"w",encoding="utf-8",newline="\n").write("-- Jungle antique (art/creatures/ancient_jungle_creatures.py) : feuillages, fleurs tropicales, pierre de temple, jade et or ; rien ne brille.\n\n"+"\n".join(c.out() for c in(A,B,D3,E,L)))
open(__file__.replace(".py",".bones.luau"),"w",encoding="utf-8",newline="\n").write("\n\n".join(bones_lua(c,l) for c,l in((A,"Capybrome"),(B,"Toucanjade"),(D3,"Masquapir"),(E,"Jaguaroi"),(L,"Gorillamide")))+"\n")
