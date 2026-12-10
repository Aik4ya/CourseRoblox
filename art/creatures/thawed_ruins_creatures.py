# Génère les cinq créatures des Ruines dégelées au format CreatureProps, avec leurs squelettes (CreatureBones).
# Fil commun (décor d'Aik4ya, IMP-154) : pierre claire ancienne, frises ocre, tuiles terre cuite, bronze vert-de-gris,
# mousse et fleurs jaunes dans les fissures, emblème en carrés emboîtés. Aucune glace. Seul l'emblème du Serpanthéon
# brille, en or discret (décision du 2026-12-10). Le Serpanthéon flotte.
import math
from creature_kit import C, PAL, GLOW
h=lambda s:tuple(int(s[i:i+2],16) for i in(0,2,4))
PAL.update({k:(h(v),t) for k,v,t in(
 ("stone","c8bea8","pierre ancienne"),("stones","b2a892","pierre ombrée"),("stoned","9c917e","pierre sombre"),("stonel","e4dcc8","pierre claire"),
 ("ochre","d0913c","frise ocre"),("ochrel","e8b45c","ocre clair"),("rust","9e5430","rouille"),("terra","b8643a","tuile"),("terral","d27a4a","tuile claire"),
 ("patina","6fae98","bronze vert-de-gris"),("patinad","4e8a76","bronze sombre"),("bronze","a8743a","bronze"),
 ("moss","6e9a3c","mousse"),("mossl","94bc54","herbe"),("flower","f2d25a","fleur"),
 ("skin","8eaa62","peau de tortue"),("skinl","b3c98a","peau claire"),("pskin","e2c29a","peau de pangolin"),("pskinl","f0dcbc","ventre clair"),
 ("pink","f48cc0","rose"),("white","ffffff","blanc"),("dark","221b20","sombre"),("gold","ffc42e","iris doré"),("glow","ffd24a","emblème doré"))})
GLOW|={"glow"}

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
    o=[f"do -- {label} (os écrits par art/creatures/thawed_ruins_creatures.py : modifier les deux ensemble)",f'\tlocal b = skeleton("{x.n}")']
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

def eye(d,x,y,z,brow,mood="fier",on_brow=None):
    """Œil des épiques et légendaires (même dessin qu'en zone 6), posé sur la face avant z ; d = bloc en miroir, x = bord intérieur, y = bas."""
    low=mood=="doux"; H=2.4 if low else 3.6
    d(x-.3,y,z-.5,3.9,H,.8,"dark"); d(x,y+.3,z-.75,3.3,H-.6,.5,"gold"); d(x+.5,y+.3,z-.95,1.5,min(2,H-.6),.4,"dark"); low or d(x+.6,y+1.5,z-1.1,.7,.7,.3,"white")
    on_brow and on_brow()
    if low: d(x-.5,y+H-.1,z-1.1,4.4,2,1.6,brow)
    else: d(x-.6,y+H-.5,z-1.3,2.2,1.1,1.8,brow); d(x+1.4,y+H+.1,z-1.3,2.8,1.1,1.8,brow)
def simple_eye(m,x,y,z,w=2.6,H=3.2):
    """Œil des communes, peu communes et rares : bloc sombre, reflet blanc et petit second reflet."""
    m(x,y,z-.6,w,H,.6,"dark"); m(x+w*.3,y+H*.55,z-.8,w*.38,w*.38,.4,"white"); m(x+w*.72,y+H*.2,z-.8,w*.18,w*.18,.4,"white")
def emblem(a,cx,y,z,s,inner="stonel",core="ochre"):
    """Emblème des ruines : carrés emboîtés posés sur la face avant z (centre cx, bas y, côté s)."""
    a(cx-s/2,y,z-.4,s,s,.4,"ochre"); a(cx-s*.3,y+s*.2,z-.7,s*.6,s*.6,.3,inner); a(cx-s*.12,y+s*.38,z-.9,s*.24,s*.24,.2,core)
def bez(p0,p1,p2,p3,t): u=1-t; return [u**3*p0[k]+3*u*u*t*p1[k]+3*u*t*t*p2[k]+t**3*p3[k] for k in range(3)]

# 1. Pavortue : tortue à carapace de pavé ------------------------------------
x=Rig("CobbleTortoise",1.8); a,m=x.a,x.m
x.bone("Body",None,0,6,0)
x.bone("*FrontLeg","Body",5.5,4,-4.5); x.c("pattes avant"); m(4,0,-6,3,4.4,3,"skin"); m(4,0,-6.6,3,1,.8,"skinl")
x.bone("*BackLeg","Body",5.5,4,4.5); x.c("pattes arrière"); m(4,0,3,3,4.4,3,"skin"); m(4,0,5.8,3,1,.8,"skinl")
x.use("Body"); x.c("carapace : pavés sur des joints sombres"); a(-8,3.4,-7.6,16,1.2,15.2,"stoned"); a(-7.4,4.6,-6.9,14.8,6,13.8,"stoned"); a(-6,10.6,-5.5,12,1.8,11,"stoned"); a(-6.5,3,-6.5,13,.8,13,"stonel")
TONES=("stone","stonel","stones")
for i,X in enumerate((-5.8,-1.8,2.2)):
    for j,Z in enumerate((-5.3,-1.6,2.1)): a(X,12.2,Z,3.6,1.2,3.4,TONES[(i+j)%3])
for r,Y in enumerate((4.9,7.9)):
    for j,Z in enumerate((-6.6,-3,.6,4.2)): m(7.2,Y,Z+(r*1.6 if j<3 else 0),.6,2.7,3.2 if j<3 or r==0 else 2.2,TONES[(r+j)%3])
    for j,X in enumerate((-7,-3.5,0,3.5)): a(X+r*1.4 if j<3 else X,Y,6.7,3.1,2.7,.6,TONES[(r+j+1)%3])
    for X in(-7,3.8): a(X,Y,-7.2,3.2,2.7,.6,TONES[r])
x.c("mousse dans les joints"); a(-2.2,12.3,-1.9,.5,.6,3.6,"moss"); a(1.8,12.3,1.4,.5,.6,3.4,"moss"); m(7.5,7.6,-3.4,.4,.6,3,"moss"); a(-3.6,7.6,6.9,3.4,.6,.4,"moss")
x.c("herbe et fleur jaune"); a(1.5,12.6,1.5,1,1.6,1,"mossl"); a(2.6,12.6,2.2,.8,1.1,.8,"moss"); a(3,12.6,-4,.8,1,.8,"mossl")
a(-3.2,12.6,-3.2,.4,2,.4,"moss"); a(-3.7,14.6,-3.7,1.4,.6,1.4,"flower"); a(-3.3,15.2,-3.3,.6,.3,.6,"ochre"); a(-2.8,13,-3.1,.9,.3,.4,"mossl")
x.bone("Tail","Body",0,4,7); x.c("queue"); a(-1,3,7,2,1.6,2.4,"skin")
x.bone("Head","Body",0,6,-7.5); x.c("cou et tête"); a(-2,4.4,-8.4,4,3.6,1.8,"skin"); a(-3,4,-12.5,6,5.2,4.6,"skin"); a(-2.6,9.2,-12,5.2,.6,3.8,"skinl")
x.c("bouche"); a(-1.2,4.8,-12.7,2.4,.3,.3,"dark")
x.c("joues"); m(2.2,5.4,-12.7,.8,.6,.3,"pink")
x.c("yeux"); simple_eye(m,.8,6.8,-12.5,1.3,1.7)
x.speckle(10,{"stone"},41); A=x

# 2. Tuilangolin : pangolin couvert de tuiles --------------------------------
x=Rig("TilePangolin",2.1); a,m=x.a,x.m
x.bone("Body",None,0,7,0); x.c("corps"); a(-4.5,3,-7,9,6.4,14,"pskin"); a(-3.6,2.6,-6,7.2,.6,12,"pskinl")
x.c("rangées de tuiles")
for i,(Z,top) in enumerate(((-7.4,10.6),(-3.8,11.6),(-.2,11.8),(3.4,11))):
    a(-5.4,5.2,Z,10.8,top-5.2,4.2,("terra","terral")[i%2]); a(-5.5,top-.5,Z+3.6,11,.7,.8,"rust"); m(5.3,5.2,Z+3.6,.3,top-5.6,.7,"rust")
x.bone("*FrontLeg","Body",4.2,5,-4.5); x.c("pattes avant"); m(3,0,-6,2.6,5,2.8,"pskin"); m(3,0,-7,2.6,.8,1.2,"dark")
x.bone("*BackLeg","Body",4.2,5,4.5); x.c("pattes arrière"); m(3,0,3.2,3,5,3,"pskin"); m(3,0,2.4,3,.8,1,"dark")
x.bone("Head","Body",0,7,-7); x.c("tête"); a(-3.6,4.4,-11,7.2,5.6,4.4,"pskin"); a(-3.8,10,-10.8,7.6,1.4,4,"terra"); a(-3.9,10.6,-7.3,7.8,.6,.6,"rust")
x.c("museau"); a(-2,4.4,-14.4,4,2.8,3.6,"pskin"); a(-1.8,7.2,-14,3.6,.8,3,"terral"); a(-1,5.6,-15,2,1.2,.8,"dark")
x.c("oreilles"); m(3.2,8.8,-8.8,1,1.2,1,"pskin")
x.c("joues"); m(2.4,6,-11.3,.9,.6,.3,"pink")
x.c("yeux"); simple_eye(m,1.3,7.4,-11,1.8,2.2)
x.c("queue de tuiles")
N=5
for i in range(N):
    t=i/(N-1); X,Y,Z=bez((0,7,7),(0,8.5,10.5),(0,6,13.5),(0,2.2,15),t); w=7.6-4*t
    x.bone(f"Tail{i+1}","Body" if i==0 else f"Tail{i}",0,Y,Z-1.6)
    a(-w/2,Y-w*.35,Z-1.6,w,w*.7,3.6,("terral","terra")[i%2]); a(-w/2-.1,Y+w*.35-.4,Z+1.6,w+.2,.6,.6,"rust")
x.speckle(8,{"terra"},42); B=x

# 3. Anneléon : caméléon de pierre à la crête en anneau ----------------------
x=Rig("RingChameleon",1.45); a,m=x.a,x.m
x.bone("Body",None,0,10,0); x.c("corps"); a(-3.5,6,-8,7,8,16,"stone"); a(-3,14,-6,6,1.4,12,"stonel"); a(-3,5.4,-7,6,.8,14,"stones")
x.c("frise ocre des flancs"); m(3.45,9,-7,.3,1.2,14,"ochre")
for Z in(-5,-1,3): m(3.5,10.6,Z,.3,1.4,1.4,"ochrel"); m(3.55,11,Z+.4,.3,.6,.6,"stonel")
x.c("mousse du dos"); a(-1.4,15.4,1,2.8,.6,3,"moss"); a(-.6,16,2,1,.8,1,"mossl")
x.bone("*FrontLeg","Body",4.2,8,-5); x.c("pattes avant"); m(3.4,3,-6.4,2.2,4.4,2.4,"stone"); m(3.2,0,-7,3,3,3.4,"stones"); m(3,0,-7.6,3.4,1,.8,"patina")
x.bone("*BackLeg","Body",4.2,8,4.5); x.c("pattes arrière"); m(3.4,3,3.4,2.2,4.4,2.4,"stone"); m(3.2,0,3,3,3,3.4,"stones"); m(3,0,2.4,3.4,1,.8,"patina")
x.bone("Crest","Body",0,15,0); x.c("crête en anneau de pierre")
R=5.6  # anneau complet : son bas entre dans le dos
for k in range(14):
    th=2*math.pi*k/14
    X,Y=R*math.cos(th),20.8+R*math.sin(th)
    a(X-1.2,Y-1.2,-.8,2.4,2.4,1.8,("stonel","stone")[k%2])
a(-1,25.8,-1.1,2,1,.6,"moss"); a(-1.2,15,-.6,2.4,1.8,1.4,"stones")
emblem(a,0,19.4,-.8,2.6)
x.bone("Head","Body",0,12,-8); x.c("tête"); a(-3.4,8,-14,6.8,7,6.4,"stone"); a(-2.4,15,-12,4.8,1.6,4,"stones"); a(-3,9.4,-14.2,6,.3,.3,"dark")
emblem(a,0,12.4,-14,2.4)
x.c("joues"); m(2.2,10,-14.2,.9,.6,.3,"pink")
x.bone("*Eye","Head",3.9,11.8,-11); x.c("yeux en tourelles"); m(3,9.6,-12.6,2.6,4.2,3.2,"stones"); m(2.9,13.6,-12.7,2.8,.5,3.4,"ochre")
simple_eye(m,3.3,10.6,-12.6,1.9,2.4)
x.c("queue en spirale de bronze")
N=10; cy,cz,R0=5.2,12,4.5
for i in range(N):
    t=i/(N-1); th=math.radians(90-390*t); r=R0*(1-.72*t); w=3.2-2*t
    Y,Z=cy+r*math.sin(th),cz+r*math.cos(th)
    if i==0: Y,Z=9.4,8.6
    x.bone(f"Tail{i+1}","Body" if i==0 else f"Tail{i}",0,Y,Z)
    a(-w/2,Y-w/2,Z-w/2,w,w,w,"stone" if i<2 else ("patina","patinad")[i%2])
x.speckle(10,{"stone"},43); D3=x

# 4. Héronnade : héron-monument aux pattes de colonnes et aux ailes de stèles ----
x=Rig("ColonnadeHeron"); a,m=x.a,x.m
x.bone("Body",None,0,28,2)
x.bone("*Leg","Body",3.8,23,2); x.c("cuisses"); m(1.8,17.6,-1,4.4,6.4,6,"stone")
x.bone("*Shin","*Leg",3.8,17.6,2); x.c("pattes en colonnes cannelées"); m(2.6,4.2,.9,2.4,12.6,2.2,"stonel"); m(2.5,4.2,1.5,.4,12.6,1,"stones"); m(4.9,4.2,1.5,.4,12.6,1,"stones"); m(3.6,4.2,.7,.4,12.6,.4,"stones")
m(2,16.4,.3,3.6,1.6,3.4,"stones"); m(1.95,17.1,.25,3.7,.5,3.5,"ochre"); m(2,3,.3,3.6,1.2,3.4,"stones"); m(1.95,3.4,.25,3.7,.4,3.5,"ochre")
x.bone("*Foot","*Shin",3.8,3,2); x.c("pieds de bronze"); m(2.4,0,-3.4,2.8,1,5.6,"patina"); m(2.6,0,-4,2.4,.8,.6,"patinad"); m(3.2,0,3.2,1.2,1,2.4,"patina"); m(2.2,1,-.2,3.2,2,3.6,"patinad")
x.use("Body"); x.c("corps"); a(-7,21,-9,14,11,21,"stone"); a(-8,23,-7,16,7,17,"stone"); a(-6,21.6,-11.4,12,8.6,3,"stonel"); a(-6,20.4,-7,12,1,15,"stones")
x.c("mousse et fleurs du dos"); a(-3.4,32,-2,6.8,.8,8,"moss"); a(-1.6,32.8,-1,1,1,1,"mossl"); a(1.2,32.8,2.6,.8,1.4,.8,"mossl"); a(.4,32.8,-.6,.4,1.6,.4,"moss"); a(0,34.4,-1,1.2,.5,1.2,"flower"); a(-2.6,32.8,3,.4,1.2,.4,"moss"); a(-3,34,2.6,1.2,.5,1.2,"flower")
x.c("collier ocre et emblème"); a(-6.2,28.6,-11.8,12.4,1.6,3.6,"ochre"); emblem(a,0,23.6,-11.4,3.6)
x.c("ailes en stèles dressées")
x.bone("*Wing","Body",8.2,22,-1)
m(7.4,21,-8,2.8,16,15,"stones"); m(7.1,37,-8.4,3.4,1.4,15.8,"ochre"); m(7.4,38.4,-8,2.8,1,15,"stonel")
m(10.15,23,-7.4,.4,1.4,13.8,"ochre"); m(10.15,34,-7.4,.4,1.2,13.8,"ochre")
for Z in(-5.2,.6): m(10.15,26.6,Z,.4,4.4,4.4,"ochre"); m(10.45,27.5,Z+.9,.3,2.6,2.6,"stonel"); m(10.65,28.3,Z+1.7,.2,1,1,"ochre")
m(7.2,37.4,-9,1,2.6,1,"stonel"); m(9.4,37.4,-9,1,2.6,1,"stonel"); m(7.3,40,-9,3.2,.8,1.2,"ochre")
x.bone("*WingTip","*Wing",8.6,26,7); m(7.4,19,7,2.4,13,6,"stone"); m(9.75,21,7.4,.3,1,5.2,"ochre"); m(9.75,30,7.4,.3,1,5.2,"ochre")
for i,(Y,Z,L) in enumerate(((19.4,13,7),(21.6,13.4,8.4),(24,13.8,9.2),(26.4,14,8),(28.6,13.6,6.4))):
    x.bone(f"*Feather{i+1}","*WingTip",8.6,Y+.7,Z); m(7.6,Y,Z,2,1.6,L,("stonel","stone")[i%2]); m(7.7,Y-.2,Z+L-1,1.8,1.6,1,"ochre" if i%2 else "stones")
x.bone("Tail","Body",0,25,12); x.c("queue"); a(-4.4,22.6,12,8.8,4.6,3,"stone")
for i,X in enumerate((-3,-1,1,3)):
    x.bone(f"TailFeather{i+1}","Tail",X,24,15); a(X-.9,22.6-abs(X)*.3,15,1.8,1.6,7.4-abs(X)*.5,("stonel","stone")[i%2]); a(X-.8,22.4-abs(X)*.3,21.6-abs(X)*.5,1.6,1.4,1,"ochre")
x.c("cou en S")
NECK=[bez((0,31,-9),(0,41,-18),(0,45,-1),(0,52,-10),t/7) for t in range(8)]
for i,(_,Y,Z) in enumerate(NECK):
    x.bone(f"Neck{i+1}","Body" if i==0 else f"Neck{i}",0,Y,Z); a(-2.6,Y-2.6,Z-2.6,5.2,5.2,5.2,("stone","stonel")[i%2])
    i in(2,5) and a(-2.8,Y-.6,Z-2.8,5.6,1.2,5.6,"ochre")
x.bone("Head","Neck8",0,53,-10); x.c("tête"); a(-5,50.4,-15,10,7,8.4,"stone"); a(-4.4,57.4,-14,8.8,.6,6.4,"stonel"); a(-5.2,50.4,-8.4,10.4,4,2,"stones")
x.bone("Beak","Head",0,52.2,-15); x.c("long bec de bronze"); a(-1.4,51,-27,2.8,2,12,"patina"); a(-1.1,51.2,-27.8,2.2,1.4,.8,"patinad"); a(-1.5,52.6,-16.6,3,.6,1.6,"patinad"); a(-1.45,51.8,-22,2.9,.4,.6,"ochre")
x.bone("Jaw","Head",0,51,-15); x.c("bec inférieur"); a(-1.1,50,-26,2.2,1,11,"patinad")
x.bone("*Eye","Head",2.95,55.2,-15); x.c("yeux"); eye(m,1.3,53.4,-15,"stones",on_brow=lambda:x.bone("*Brow","Head",3.1,56.8,-15.6))
x.bone("Crest","Head",0,57.8,-12); x.c("aigrette de bronze en éventail"); a(-3,58,-14,6,1.2,3.4,"patinad"); emblem(a,0,57.7,-14.2,2.4)
for i,(X,H) in enumerate(((-3.6,5),(-1.8,7.4),(0,9),(1.8,7.4),(3.6,5))):
    x.bone(f"CrestFeather{i+1}","Crest",X,59.2,-11.6); a(X-.45,59.2,-12.4,.9,H,1.4,("patina","patinad")[i%2]); a(X-.6,59.2+H,-12.5,1.2,1.2,1.6,"ochrel"); a(X-.4,59.2+H*.45,-11,.8,.8,3,("patinad","patina")[i%2])
x.speckle(16,{"stone"},44); E=x

# 5. Serpanthéon : serpent-dragon en anneaux de pierre, couronné de tours, qui flotte ---
x=Rig("PantheonSerpent"); a,m=x.a,x.m
PTS=[(0,40,-9),(2,35,-8),(4.5,30,-6),(6,25,-3),(5.5,20,0),(3,16,3),(0,13,6.5),(-3.5,11,10),(-7,10,13.5),(-9,10,17.5),(-9,11,21.5),(-7,13,25),(-4,16,28),(-1,20,30),(1,24,31),(2,28,31.5)]
ROOT=6
names={ROOT:"Body"}
for i in range(ROOT-1,-1,-1): names[i]=f"Neck{ROOT-i}"
for i in range(ROOT+1,len(PTS)): names[i]=f"Tail{i-ROOT}"
order=[ROOT]+list(range(ROOT-1,-1,-1))+list(range(ROOT+1,len(PTS)))
x.c("corps en anneaux de pierre sculptés")
for i in order:
    X,Y,Z=PTS[i]; par=None if i==ROOT else names[i+1 if i<ROOT else i-1]
    x.bone(names[i],par,X,Y,Z)
    w=9.6 if i<=ROOT else 9.6-6*(i-ROOT)/(len(PTS)-1-ROOT)
    a(X-w/2,Y-w/2,Z-w/2,w,w,w,("stone","stones")[i%2])
    if i%2==0:
        p,q=PTS[max(0,i-1)],PTS[min(len(PTS)-1,i+1)]
        W=w+1.8; t=1.3; c="stonel"
        if abs(q[1]-p[1])>abs(q[2]-p[2]):  # anneau couché : le corps monte ou descend
            a(X-W/2,Y-t/2,Z-W/2,W,t,1.2,c); a(X-W/2,Y-t/2,Z+W/2-1.2,W,t,1.2,c); a(X-W/2,Y-t/2,Z-W/2,1.2,t,W,c); a(X+W/2-1.2,Y-t/2,Z-W/2,1.2,t,W,c)
            a(X-1,Y-t/2-.1,Z-W/2-.2,2,t+.2,.4,"ochre")
        else:  # anneau debout : le corps avance
            a(X-W/2,Y-W/2,Z-t/2,W,1.2,t,c); a(X-W/2,Y+W/2-1.2,Z-t/2,W,1.2,t,c); a(X-W/2,Y-W/2,Z-t/2,1.2,W,t,c); a(X+W/2-1.2,Y-W/2,Z-t/2,1.2,W,t,c)
            a(X-1,Y+W/2-1.3,Z-t/2-.2,2,1.4,.4,"ochre")
    else:
        m(X+w/2-.1,Y-.6,Z-1.6,.3,1.2,3.2,"ochre") if X==0 else (a(X+w/2-.1,Y-.6,Z-1.6,.3,1.2,3.2,"ochre"),a(X-w/2-.2,Y-.6,Z-1.6,.3,1.2,3.2,"ochre"))
    if 0<i<ROOT:  # nageoires de bronze le long du cou
        a(X+w/2,Y-1.2,Z-1,3.4,2.4,2,"patina"); a(X+w/2+3.4,Y-.6,Z-.6,1.4,1.4,1.2,"patinad")
        a(X-w/2-3.4,Y-1.2,Z-1,3.4,2.4,2,"patina"); a(X-w/2-4.8,Y-.6,Z-.6,1.4,1.4,1.2,"patinad")
x.use("Tail9"); x.c("bout de queue de bronze"); a(.4,30,30.8,3.2,3,1.6,"patina"); a(1,33,31,2,2,1.2,"patinad"); a(1.4,35,31.2,1.2,1.4,.8,"ochre")
x.bone("Head","Neck6",0,44,-11); x.c("tête"); a(-7,40,-20,14,9.4,12,"stone"); a(-6.4,49.4,-19,12.8,.6,10,"stonel"); a(-7.2,40.6,-14,14.4,1.2,4,"ochre")
x.bone("Snout","Head",0,42,-20); x.c("museau"); a(-5,39.6,-26.4,10,4.6,6.4,"stone"); a(-4.6,44.2,-25.8,9.2,.6,5.4,"stonel"); m(1.6,42.4,-26.7,1.4,1,.4,"dark")
x.bone("Jaw","Head",0,39.6,-18); x.c("mâchoire"); a(-4.6,37,-25.4,9.2,2.6,9.4,"stones"); m(3,39.6,-25,.9,.9,.9,"stonel"); m(1,39.6,-25.6,.9,.7,.9,"stonel")
x.bone("Beard1","Jaw",0,37,-19.4); x.c("barbe de mousse"); a(-3.4,34.4,-21.4,6.8,2.6,4.4,"moss"); a(-2.4,33.4,-21,4.8,1,3.2,"mossl")
x.bone("Beard2","Beard1",0,33.4,-20); a(-1.6,30.6,-20.8,3.2,2.8,2.6,"moss"); a(-.8,29.8,-20.4,1.6,.8,1.6,"flower")
x.bone("*Eye","Head",3.85,46.2,-20); x.c("yeux"); eye(m,2.2,44.4,-20,"stones",on_brow=lambda:x.bone("*Brow","Head",4,47.8,-20.6))
x.bone("Emblem","Head",0,46.4,-20.4); x.c("emblème doré du front"); a(-1.5,44.6,-20.4,3,3.2,.4,"ochre"); a(-1,45.2,-20.7,2,2,.4,"glow"); a(-.35,45.85,-21,.7,.7,.3,"stonel")
x.c("cornes de bronze")
for i,(X,Y,Z,s) in enumerate(((7,46,-15,2.8),(8.8,48.4,-12,2.4),(10,51.2,-9.4,2),(10.6,54.2,-7.6,1.6),(10.6,57,-6.6,1.2))):
    x.bone(f"*Horn{i+1}","Head" if i==0 else f"*Horn{i}",X+s/2,Y+s/2,Z+s/2); m(X,Y,Z,s,s,s*1.4,("patina","patinad")[i%2])
x.bone("Crown","Head",0,49.6,-14); x.c("couronne de tours qui s'élargissent vers le haut"); a(-6,49.6,-19,12,1,10,"ochre")
for i,(X,Z,H) in enumerate(((0,-17.6,4.4),(-3.8,-16.8,3.2),(3.8,-16.8,3.2),(-4.2,-12,2.4),(4.2,-12,2.4))):
    x.bone(f"CrownTower{i+1}","Crown",X,50.6,Z)
    a(X-.8,50.6,Z-.8,1.6,H,1.6,"stone"); a(X-1.1,50.6+H,Z-1.1,2.2,1.6,2.2,"stonel"); a(X-1.5,52.2+H,Z-1.5,3,1,3,"ochre")
    for dx,dz in((-1.5,-1.5),(.7,-1.5),(-1.5,.7),(.7,.7)): a(X+dx,53.2+H,Z+dz,.8,.8,.8,"stonel")
    a(X-.7,53.2+H,Z-.7,1.4,1.2,1.4,"patina")
x.bone("Halo","Head",0,47,-8); x.c("grand anneau de pierre derrière la tête, avec ses tourelles")
R=14
for k in range(28):
    th=2*math.pi*k/28; X,Y=R*math.cos(th),47+R*math.sin(th)
    if Y<38: continue
    a(X-1.6,Y-1.6,-8.6,3.2,3.2,2.2,("stonel","stone")[k%2]); k%2 or a(X-.5,Y-.5,-8.9,1,1,.4,"ochre")
for k in range(0,28,4):
    th=2*math.pi*k/28+math.pi/28*2; X,Y=(R+2.6)*math.cos(th),47+(R+2.6)*math.sin(th)
    if Y<40: continue
    a(X-.9,Y-1.4,-8.4,1.8,2.4,1.8,"stone"); a(X-1.3,Y+1,-8.8,2.6,1,2.6,"ochre"); a(X-.6,Y+2,-8.1,1.2,1,1.2,"patina")
x.speckle(20,{"stone"},45); L=x

open(__file__.replace(".py",".out.luau"),"w",encoding="utf-8",newline="\n").write("-- Ruines dégelées (art/creatures/thawed_ruins_creatures.py) : la cité oubliée. Pierre claire, frises ocre, tuiles, bronze vert-de-gris, mousse ; seul l'emblème du Serpanthéon brille.\n\n"+"\n".join(c.out() for c in(A,B,D3,E,L)))
open(__file__.replace(".py",".bones.luau"),"w",encoding="utf-8",newline="\n").write("\n\n".join(bones_lua(c,l) for c,l in((A,"Pavortue"),(B,"Tuilangolin"),(D3,"Anneléon"),(E,"Héronnade"),(L,"Serpanthéon")))+"\n")
