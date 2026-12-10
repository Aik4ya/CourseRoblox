# Génère les cinq créatures du Royaume de glace au format CreatureProps, avec leurs squelettes (CreatureBones).
# Fil commun : glace bleu glacier, marbre blanc de palais, ornements bleu profond ; le violet est réservé à la magie
# du temps (sable, aiguilles, gouttes et anneaux figés), discret (décision du 2026-12-10). La Chronocorne flotte.
import math
from creature_kit import C, PAL, GLOW
h=lambda s:tuple(int(s[i:i+2],16) for i in(0,2,4))
PAL.update({k:(h(v),t) for k,v,t in(
 ("ice","8fd0f0","glace"),("icel","d6f2ff","glace claire"),("iced","3f86c8","glace sombre"),("cyan","5fe6f4","cristal lumineux"),
 ("deep","1e3a7a","bleu profond"),("deepl","2f5aa8","bleu royal"),("marble","f4f7fc","marbre"),("marbles","d9e2f0","marbre ombré"),
 ("seal","9ab4d2","peau de morse"),("seald","7290b8","peau sombre"),("sealL","bfd2e8","peau claire"),
 ("fur","f6f9ff","pelage d'hermine"),("furs","d6e0ee","pelage ombré"),
 ("tv","9a5cf0","magie du temps"),("tvl","c9a6ff","sable du temps"),
 ("beak","f2b060","bec"),("beakd","c88a40","bec sombre"),
 ("pink","f48cc0","rose"),("white","ffffff","blanc"),("dark","221b20","sombre"),("gold","ffc42e","iris doré"))})
GLOW|={"cyan","tv"}

class Rig(C):
    """Créature dont chaque bloc porte le nom de son os : le squelette de CreatureBones est écrit d'après les blocs (bones_lua)."""
    def __init__(s,n): C.__init__(s,n); s.cur=None; s.bones=[]; s.mir=False
    def bone(s,name,parent,px,py,pz): s.bones.append([name,parent,[px,py,pz]]); s.cur=name
    def use(s,name): s.cur=name
    def a(s,*v): C.a(s,*v); s.b[-1]+=[s.cur,s.mir]
    def m(s,x,y,z,sx,sy,sz,c): s.a(x,y,z,sx,sy,sz,c); s.mir=True; s.a(-x-sx,y,z,sx,sy,sz,c); s.mir=False
    def speckle(s,*v): s.cur=None; C.speckle(s,*v)
def bones_lua(x,label):
    """Squelette au format CreatureBones : un os = un pivot et le centre de chacun de ses blocs (côté droit pour les paires « * »)."""
    f=lambda v:("%.2f"%v).rstrip("0").rstrip(".").replace("-0","0") if abs(v)<.005 else ("%.2f"%v).rstrip("0").rstrip(".")
    q=lambda v:float("%.2f"%v)
    o=[f"do -- {label} (os écrits par art/creatures/ice_kingdom_creatures.py : modifier les deux ensemble)",f'\tlocal b = skeleton("{x.n}")']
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
def bez(p0,p1,p2,p3,t): u=1-t; return [u**3*p0[k]+3*u*u*t*p1[k]+3*u*t*t*p2[k]+t**3*p3[k] for k in range(3)]

# 1. Sablingouin : pingouin au ventre-sablier ---------------------------------
x=Rig("HourglassPenguin"); a,m=x.a,x.m
x.bone("Body",None,0,8,0)
x.bone("*Foot","Body",2.9,1,-2.5); x.c("pattes"); m(1.2,0,-5,3.4,1.2,4.6,"beak"); m(1.6,1,-2,2.4,1.4,2.4,"beakd")
x.use("Body"); x.c("corps en sablier"); a(-6,1.6,-5,12,6.6,10,"deep"); a(-3.6,8,-3.6,7.2,2.6,7.2,"deep"); a(-5.6,10.4,-4.8,11.2,6.6,9.6,"deep"); a(-5,1,-4.4,10,1,8.8,"deepl")
x.c("sablier du ventre"); a(-5,1,-6.4,10,1.2,1.6,"iced"); a(-5,16.4,-6.4,10,1.2,1.6,"iced"); m(4,2.2,-6.4,1,14.2,1.4,"iced")
a(-3.6,2.2,-5.9,7.2,5.4,.9,"icel"); a(-3,2.2,-6.2,6,2,.4,"tvl"); a(-1.8,4.2,-6.2,3.6,1.2,.4,"tvl")
a(-1.6,7.6,-5.4,3.2,2.8,1.8,"marbles"); a(-1,7.6,-6,2,2.8,.6,"icel"); a(-.3,7.2,-6.3,.6,3.6,.4,"tv")
a(-3.6,10.4,-5.9,7.2,6,.9,"icel"); a(-3,13.6,-6.2,6,2.4,.4,"tvl"); a(-1.4,12.8,-6.2,2.8,.8,.4,"tvl")
x.c("queue"); a(-2,1.4,4.8,4,2,2.4,"deep")
x.bone("*Flipper","Body",6,15.6,0); x.c("nageoires"); m(5.6,6.4,-2.6,1.6,9.2,5,"deep"); m(5.8,5.6,-2,1.2,1,3.6,"deepl")
x.bone("Head","Body",0,17,-.5); x.c("tête"); a(-5,17,-5,10,7.6,9,"deep"); a(-4,17.6,-5.6,8,5.4,1,"marble"); a(-4,24.6,-4,8,.8,7,"deepl")
x.c("bec"); a(-1.2,18.4,-7.6,2.4,1.6,2,"beak"); a(-.8,18,-7.2,1.6,.6,1.4,"beakd")
x.c("joues"); m(2.6,18.6,-5.8,1.4,.9,.4,"pink")
x.c("yeux"); simple_eye(m,1,20,-5.6,2.2,2.8)
x.c("petite couronne de glace"); a(-2.4,25.4,-3.2,4.8,1,4.8,"icel"); m(1.4,26.4,-3.2,1,1.4,1,"ice"); a(-.5,26.4,-3.2,1,2,1,"ice"); a(-.3,28.4,-3,.6,.6,.6,"cyan")
x.speckle(8,{"deep"},31); A=x

# 2. Tourmorse : morse qui porte une tourelle --------------------------------
x=Rig("TowerWalrus"); a,m=x.a,x.m
x.bone("Body",None,0,6,0); x.c("corps"); a(-7,0,-7,14,10,15,"seal"); a(-8,1,-5,16,7.4,11,"seal"); a(-6,0,-7.6,12,6.4,1,"sealL"); a(-5,0,8,10,7,6,"seal")
x.c("tapis de selle"); a(-7.4,9.6,-4,14.8,.8,10,"deep"); m(7.1,4,-4,.6,5.6,10,"deep"); m(7.15,4,-4,.6,.8,10,"cyan")
x.bone("Tail","Body",0,2,14); x.c("nageoires arrière"); m(.6,0,14,4.4,1.4,5,"seald"); m(4,0,18.2,1.4,1,1.6,"seal")
x.bone("*Flipper","Body",7.6,3,-4); x.c("nageoires avant"); m(7.4,0,-6.4,3.8,1.4,4.8,"seald"); m(7.2,1.2,-5.4,1.6,3,3,"seal")
x.bone("Head","Body",0,8,-7); x.c("tête"); a(-5.4,6,-14,10.8,8,8,"seal"); a(-4.4,14,-13,8.8,.8,6,"sealL")
x.c("museau"); m(.1,5.6,-15.8,3.8,3.8,2,"sealL"); a(-1,9.2,-15.6,2,1.2,1.2,"dark")
for X,Y in((1.2,7.8),(2.6,8.2),(1.8,6.6),(3.2,6.8)): m(X,Y,-15.9,.5,.5,.3,"seald")
x.c("défenses en glaçons"); m(1.4,1.4,-15.6,1,4.6,1,"icel"); m(1.5,.6,-15.5,.8,.8,.8,"ice")
x.c("joues"); m(3.9,9.2,-14.2,1.4,.9,.4,"pink")
x.c("yeux"); simple_eye(m,1.4,10.4,-14,2.2,2.6)
x.bone("Tower","Body",0,10,1); x.c("tourelle")
a(-4.4,10,-3.4,8.8,1,8.8,"marbles"); a(-3.6,11,-2.6,7.2,8,7.2,"marble"); a(-3.9,15.4,-2.9,7.8,.8,7.8,"iced"); a(-4.2,19,-3.2,8.4,1.4,8.4,"marbles")
for X in(-4.2,-.8,2.6):
    for Z in(-3.2,3.6): a(X,20.4,Z,1.6,1.6,1.6,"marble")
m(2.6,20.4,.2,1.6,1.6,1.6,"marble")
x.c("fenêtre"); a(-1,12.4,-2.9,2,3,.4,"deep"); a(-.6,15.4,-2.9,1.2,.6,.4,"deep"); a(-.6,12.8,-3,1.2,1.2,.3,"tv")
x.c("flèche de glace"); a(-2.4,20.4,-1.6,4.8,2.2,4.8,"ice"); a(-1.6,22.6,-.8,3.2,2,3.2,"icel"); a(-.7,24.6,.1,1.4,1.6,1.4,"ice"); a(-.4,26.2,.4,.8,.8,.8,"cyan")
x.speckle(10,{"seal"},32); B=x

# 3. Herminute : hermine à la queue d'horloge --------------------------------
x=Rig("ClockErmine"); a,m=x.a,x.m
x.bone("Body",None,0,8,2); x.c("corps"); a(-4.6,5,-10,9.2,8,20,"fur"); a(-5.2,6,-8,10.4,6,16,"fur"); a(-3.6,4.6,-9,7.2,1,18,"furs")
x.c("collier royal"); a(-5,11,-11.4,10,2,3.4,"deep"); m(5,11.2,-11,.4,1.6,2.6,"deepl"); a(-.8,10.2,-11.9,1.6,1.6,.8,"cyan")
x.bone("*FrontLeg","Body",3.2,6,-7.5); x.c("pattes avant"); m(2,.8,-9,2.6,5.4,3,"fur"); m(1.8,0,-10,3,1.4,3.4,"furs")
x.bone("*BackLeg","Body",3.6,7,6); x.c("pattes arrière"); m(2.2,2,4,3.6,6,5,"fur"); m(2,0,3,3.6,2,4.6,"furs")
x.bone("Neck","Body",0,11,-9); x.c("cou"); a(-3.2,11,-13,6.4,7,5,"fur")
x.bone("Head","Neck",0,17,-12); x.c("tête"); a(-4.4,16,-18,8.8,7,8,"fur"); a(-3.8,23,-17,7.6,.6,6,"furs")
x.c("museau"); a(-2.4,16.4,-20.4,4.8,3.2,2.6,"furs"); a(-.8,18.8,-20.8,1.6,1,.6,"pink"); a(-1.2,16.8,-20.7,2.4,.4,.3,"dark")
x.c("joues"); m(3,17.6,-18.2,1.2,.8,.4,"pink")
x.c("yeux"); simple_eye(m,1,19,-18,2.4,2.8)
x.c("oreilles"); m(2.6,23,-15,2.4,2.4,1.6,"fur"); m(3,23.4,-15.3,1.6,1.6,.4,"pink")
x.c("queue d'horloge")
N=8
for i in range(N):
    t=i/(N-1); X,Y,Z=bez((0,9,10),(0,14,22),(0,28,24),(0,31,15),t); w=4.6-1.6*t
    x.bone(f"Tail{i+1}","Body" if i==0 else f"Tail{i}",0,Y,Z)
    a(-w/2,Y-w/2,Z-w/2,w,w,w,("iced","icel")[i%2])
    m(w/2,Y-.3,Z-.3,.3,.6,.6,"marble")
x.bone("Hand","Tail8",0,31,13.6); x.c("aiguille d'horloge"); a(-.4,30.6,9.2,.8,.8,4.4,"tv"); a(-1.2,30.4,7.8,2.4,1.2,1.4,"tv"); a(-.6,30.5,7,1.2,1,.8,"tvl")
x.speckle(10,{"fur"},33); D3=x

# 4. Cygnelustre : cygne aux ailes de lustre -----------------------------------
x=Rig("ChandelierSwan"); a,m=x.a,x.m
x.bone("Body",None,0,14,2)
x.bone("*Leg","Body",3.7,8,.1); x.c("pattes"); m(3,1,-.6,1.4,7,1.4,"deep"); x.bone("*Foot","*Leg",3.7,1,0); m(2,0,-4,3.4,1,4.4,"deep"); m(2.2,0,-4.6,.8,.6,.6,"deepl"); m(4.4,0,-4.6,.8,.6,.6,"deepl")
x.use("Body"); x.c("corps"); a(-8,8,-10,16,10,24,"marble"); a(-9,10,-8,18,6,20,"marble"); a(-6,7,-8,12,1.6,20,"marbles"); a(-7,18,-6,14,2,16,"marbles"); a(-6.6,9,-12,13.2,8,3,"marble")
x.c("collier de palais"); a(-6.8,15,-12.6,13.6,1.2,4,"deep"); a(-.9,13.6,-12.9,1.8,1.8,.8,"cyan")
x.bone("Tail1","Body",0,13,12); x.c("queue"); a(-5,12,13,10,4,4,"marble"); x.bone("Tail2","Tail1",0,15,16); a(-3.6,14,16,7.2,4,3,"icel")
for i,X in enumerate((-2.4,0,2.4)): x.bone(f"TailFeather{i+1}","Tail2",X,17,17.8); a(X-.8,17,17,1.6,6-abs(X)*.6,1.6,"ice"); a(X-.5,23-abs(X)*.6,17.3,1,.8,1,"icel")
x.c("cou")
NECK=((17,-11),(21,-13),(25,-14),(29,-13),(33,-11.5),(37,-11),(40.5,-12),(43,-14))
for i,(Y,Z) in enumerate(NECK):
    x.bone(f"Neck{i+1}","Body" if i==0 else f"Neck{i}",0,Y,Z); a(-2.2,Y-2,Z-2.2,4.4,4.4,4.4,("marble","marbles")[i%2] if i else "marble")
x.use("Neck1"); a(-2.6,17.4,-13.6,5.2,1,5.2,"icel")
x.bone("Head","Neck8",0,44,-14); x.c("tête"); a(-6,42.6,-19,12,7,8,"marble"); a(-5.4,49.2,-18,10.8,.4,6,"marbles")
x.bone("Beak","Head",0,44,-19); x.c("bec"); a(-1.6,42.6,-24,3.2,2,5,"beak"); a(-1.2,44.4,-20,2.4,1,1.2,"dark")
x.bone("Jaw","Head",0,43,-19); x.c("bec inférieur"); a(-1.3,41.9,-23.4,2.6,.7,4.4,"beakd")
x.bone("*Eye","Head",3.65,46.8,-19); x.c("yeux"); eye(m,2,45,-19,"marbles",on_brow=lambda:x.bone("*Brow","Head",3.8,48.4,-19.6))
x.bone("Crown","Head",0,49.6,-15); x.c("couronne de flèches"); a(-4.6,49.6,-18.4,9.2,1.4,6.4,"icel"); a(-4.8,49.6,-18.6,9.6,.6,.6,"deep")
for i,(X,Z,H) in enumerate(((0,-17.6,6.4),(2.8,-17.2,4.4),(-2.8,-17.2,4.4),(3.6,-13,3.2),(-3.6,-13,3.2),(0,-12.8,4.4))):
    x.bone(f"CrownSpire{i+1}","Crown",X,51,Z); a(X-.7,51,Z-.7,1.4,H,1.4,"ice"); a(X-.4,51+H,Z-.4,.8,1,.8,"cyan")
x.c("ailes de lustre")
x.bone("*Wing","Body",9,17,0); m(8,14,-6,4,6,12,"marble")
x.bone("*WingArm","*Wing",12,20,-1); m(12,18,-6,10,4.4,10,"marble"); m(12,22.4,-5,9,1,8,"marbles"); m(12.4,17.2,-6.6,9.8,.8,11.2,"iced"); m(13,16.4,-6.8,1,.8,11.6,"deep")
k=0
for X in(13.6,16.2,18.8,21.2):
    for j,Z in enumerate((-5.2,-1.2,2.8)):
        L=(3,5.2,3.8,4.6,6,3.4,4.2,5.6,3.6,3.2,4.8,4)[k]; k+=1
        x.bone(f"*Pendant{k}","*WingArm",X+.4,17.2,Z+.4); m(X,17.2-L,Z,.8,L,.8,"icel"); m(X-.3,17.2-L-1.4,Z-.3,1.4,1.4,1.4,"cyan" if k%2 else "ice")
x.bone("*WingTip","*WingArm",20.5,22.4,-1); m(19,22.4,-5,3.4,9,8,"marbles"); m(19.4,23,-5.4,2.6,7.6,.5,"marble"); m(22.4,29,-5.4,1.2,.8,8.8,"iced")
for i,Z in enumerate((-4.6,-2.2,.2,2.6)):
    x.bone(f"*Feather{i+1}","*WingTip",20.6,31.4,Z+.8); m(19.6,31.4,Z,2,6.4-abs(Z+1)*.6,1.6,("icel","marble")[i%2]); m(19.9,37.8-abs(Z+1)*.6,Z+.3,1.4,.8,1,"ice")
for i,(Z,L) in enumerate(((-5,2.4),(-2.6,3.6),(-.2,2.8),(2.2,3.2))):
    x.bone(f"*TipPendant{i+1}","*WingTip",23.2,29,Z+.4); m(22.8,29-L,Z,.8,L,.8,"icel"); m(22.5,29-L-1.2,Z-.2,1.2,1.2,1.2,"ice" if i%2 else "cyan")
x.c("gouttes figées")
for i,(X,Y,Z) in enumerate(((12,6,-14),(-13,9,-10),(11,32,8),(-10,35,5),(0,38,10),(14,10,10),(-24,13,-9))):
    x.bone(f"Drop{i+1}","Body",X,Y,Z); a(X-.7,Y-.9,Z-.7,1.4,1.8,1.4,"tv"); a(X-.4,Y+.9,Z-.4,.8,.8,.8,"tvl")
x.speckle(14,{"marble"},34); E=x

# 5. Chronocorne : destrier du roi, figé dans le temps, qui flotte ------------
x=Rig("ChronoUnicorn"); a,m=x.a,x.m
x.bone("Body",None,0,24,0)
for z,nm,L in((-14,"pattes avant","Front"),(12,"pattes arrière","Back")):
    x.c(nm); x.bone(f"*{L}Leg","Body",5.2,20,z+2.4)
    if L=="Back": m(3,12,z-4,5,10,8,"marble")
    else: m(2.6,13,z-.8,5.2,8,5.6,"marble")
    x.bone(f"*{L}Shin",f"*{L}Leg",5.2,13,z+2); m(3,6,z-.2,4.4,7.4,4.6,"marble"); m(2.6,5.4,z-.6,5.2,1.6,5.4,"icel")
    x.bone(f"*{L}Hoof",f"*{L}Shin",5.2,6,z+2); m(3,3,z-.4,4,3,4.8,"iced"); m(3,5.6,z-.4,4,1,4.8,"icel")
    x.bone(f"*{L}Ripple",f"*{L}Hoof",5,1.8,z+2); m(2.6,1.6,z-.8,4.8,.4,5.6,"tv")
x.use("Body"); x.c("corps"); a(-7.5,17,-17,15,12,34,"marble"); a(-8.5,19,-15,17,8,30,"marble"); a(-6.5,16,-15,13,1.6,30,"marbles"); a(-7,18,-19,14,10,3,"marble")
x.c("caparaçon"); a(-8.8,27,-10,17.6,1.2,20,"deep"); a(-8.9,26.6,-10,17.8,.6,20,"cyan")
for i,Z in enumerate((-8,-2.6,2.8,8.2)):
    x.bone(f"*Drape{i+1}","Body",9,27,Z+2.6); m(8.6,19,Z,.8,8,5.2,"deep"); m(8.6,18.2,Z,1,.8,5.2,"cyan")
    i in(1,2) and (m(9.3,24.2,Z+(1.4 if i==1 else .2),.4,.8,3.6,"marble"), m(9.3,20.2,Z+(1.4 if i==1 else .2),.4,.8,3.6,"marble"), m(9.3,21,Z+(2.8 if i==1 else 1.6),.4,3.2,.8,"marble"))
x.use("Body"); x.c("plastron et sablier"); a(-6,19,-20.6,12,8,1.6,"ice"); a(-6.4,26.6,-20.8,12.8,1,1.8,"iced")
x.bone("Hourglass","Body",0,23,-21.2); a(-2.6,18.6,-21.6,5.2,1,1,"iced"); a(-2.6,26.4,-21.6,5.2,1,1,"iced")
a(-2,19.6,-21.4,4,3,.8,"icel"); a(-1.6,19.8,-21.7,3.2,1.4,.4,"tvl"); a(-.4,22.6,-21.5,.8,1,.7,"tv"); a(-2,23.6,-21.4,4,2.8,.8,"icel"); a(-1.6,24.6,-21.7,3.2,1.6,.4,"tvl")
x.bone("Neck1","Body",0,27,-17); x.c("cou"); a(-5,25,-23,10,10,8,"marble"); a(-3.8,26,-23.8,7.6,6,1,"ice")
x.bone("Neck2","Neck1",0,34,-21); a(-4.4,33,-27,8.8,9,7,"marble"); a(-3.4,34,-27.6,6.8,4,.8,"ice")
x.bone("Head","Neck2",0,41,-25); x.c("tête"); a(-5,40,-32,10,8,9,"marble"); a(-4.4,48,-31,8.8,.8,7,"marbles")
x.bone("Snout","Head",0,42,-32); x.c("museau"); a(-3.6,38,-39,7.2,6,7.4,"marble"); m(1.2,41.6,-39.4,1.4,1,.6,"dark"); a(-2.4,38.8,-39.3,4.8,.5,.4,"dark"); a(-2.4,44,-38,4.8,.8,6,"ice")
x.bone("Jaw","Head",0,38.5,-33); x.c("mâchoire"); a(-3,36.6,-38.4,6,1.6,5,"marbles")
x.bone("*Eye","Head",3,45.4,-32); x.c("yeux"); eye(m,1.2,43.6,-32,"marbles",on_brow=lambda:x.bone("*Brow","Head",3,47,-32.6))
x.bone("*Ear","Head",4,48,-27.5); x.c("oreilles"); m(2.8,48,-28.6,2.4,4,2,"marble"); m(3.3,48.6,-28.9,1.4,2.6,.4,"pink")
x.c("corne en flèche de palais")
x.bone("Horn1","Head",0,48.8,-30); a(-1.6,48.8,-31.6,3.2,3,3.2,"icel"); a(-1,49.4,-31.9,2,2,.4,"tv")
x.bone("Horn2","Horn1",0,51.8,-30.4); a(-1.2,51.8,-31.6,2.4,4,2.4,"ice"); a(-1.4,53.6,-31.8,2.8,.6,2.8,"iced")
x.bone("Horn3","Horn2",0,55.8,-30.8); a(-.8,55.8,-31.6,1.6,3.2,1.6,"icel"); a(-.5,59,-31.3,1,1.8,1,"cyan")
x.c("crinière figée dans le vent")
MANE=((48.6,-25.5,"Head"),(45,-23,"Neck2"),(42,-21,"Neck2"),(39,-19,"Neck1"),(36,-17,"Neck1"),(33,-15.5,"Neck1"),(30,-14,"Neck1"))
for k,(Y,Z,P) in enumerate(MANE):
    X=(-1,1)[k%2]*.6
    for i in range(3):
        c=("marble","icel","tvl" if k in(1,4) else "ice")[i]
        i<2 and x.bone(f"Mane{k+1}_{i+1}",P if i==0 else f"Mane{k+1}_1",X,Y+i*1.4,Z+i*3)
        a(X-1.2,Y+i*1.4,Z+i*3,2.4,2.6,3.4,c)
x.c("queue figée")
N=11
for i in range(N):
    t=i/(N-1); X,Y,Z=bez((0,26,17),(0,30,26),(0,44,30),(0,48,42),t); w=5-3*t; X+=math.sin(i*1.1)*1.2
    c=("marble","marble","marble","marble","icel","icel","icel","ice","ice","tvl","tv")[i]
    x.bone(f"Tail{i+1}","Body" if i==0 else f"Tail{i}",X,Y,Z-w/2)
    a(X-w/2,Y-w/2,Z-w/2,w,w,w*.9,c); i>=4 and i<10 and a(X-w/2-1.2,Y-.4,Z-w*.3,w+2.4,.8,w*.5,("icel","ice")[i%2])
x.c("anneau d'horloge autour des jambes"); x.bone("Ring1","Body",0,12,0)
for k in range(24):
    th=2*math.pi*k/24; X,Z=20*math.sin(th),20*math.cos(th)
    if k%6==0: a(X-1.3,10.6,Z-1.3,2.6,3.4,2.6,"tv")
    else: a(X-1.5,11.4,Z-1.5,3,1.6,3,("iced","deep")[k%2]); k%2 and a(X-.4,13,Z-.4,.8,.6,.8,"marble")
x.c("cadran flottant au-dessus du dos"); x.bone("Ring2","Body",0,40,8)
for k in range(16):
    th=2*math.pi*k/16; X,Y=9*math.sin(th),40+9*math.cos(th)
    a(X-1.1,Y-1.1,7.4,2.2,2.2,1.2,"tv" if k%4==0 else ("iced","icel")[k%2])
a(-.8,39.2,7.2,1.6,1.6,1.6,"marble")
x.bone("HandLong","Ring2",0,40,7.6); a(-.3,40.6,7.4,.6,6,.5,"tv")
x.bone("HandShort","Ring2",0,40,7.8); a(.6,39.7,7.6,4.4,.6,.5,"tvl")
x.speckle(18,{"marble"},35); L=x

open(__file__.replace(".py",".out.luau"),"w",encoding="utf-8",newline="\n").write("-- Royaume de glace (art/creatures/ice_kingdom_creatures.py) : le palais figé dans le temps. Glace bleu glacier, marbre blanc, bleu profond ; violet discret pour la magie du temps.\n\n"+"\n".join(c.out() for c in(A,B,D3,E,L)))
open(__file__.replace(".py",".bones.luau"),"w",encoding="utf-8",newline="\n").write("\n\n".join(bones_lua(c,l) for c,l in((A,"Sablingouin"),(B,"Tourmorse"),(D3,"Herminute"),(E,"Cygnelustre"),(L,"Chronocorne")))+"\n")
