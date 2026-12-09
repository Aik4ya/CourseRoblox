# Génère les cinq créatures des Montagnes enneigées au format CreatureProps. Couleurs de art/blender/snow_mountains_props.py.
# Fil commun : neige sur le dos, sapins, glace bleue, gris tempête ; l'aurore est réservée à la légendaire (décision du 2026-12-09).
import math
from creature_kit import C, PAL, GLOW
h=lambda s:tuple(int(s[i:i+2],16) for i in(0,2,4))
PAL.update({k:(h(v),t) for k,v,t in(
 ("snow","f2f8ff","neige"),("snows","d8e6f6","neige ombrée"),("snowd","c4d8ee","congère"),
 ("ice","86c6ec","glace"),("icel","cdebfa","glace claire"),("iced","4a90c8","glace sombre"),("fr","7ce8ff","givre vivant"),
 ("pine","1f7058","sapin"),("pined","14504a","sapin sombre"),("pinel","318c68","sapin clair"),
 ("bark","66504a","écorce"),("barkd","493a3c","écorce sombre"),("cone","a0663c","pomme de pin"),("coned","7a4a2c","pomme de pin sombre"),
 ("rock","66768c","roche"),("rockd","46546c","roche sombre"),("rockl","8e9eb2","roche claire"),
 ("navy","2c3e6a","pelage bleu nuit"),("navyl","46609a","pelage bleu"),("wood","c08a50","bois de luge"),("woodd","8e6234","bois sombre"),
 ("storm","9aa6bc","gris tempête"),("stormd","6e7a92","tempête sombre"),("beak","f0a040","bec"),
 ("hide","6b4a3a","robe d'élan"),("hided","4c3428","robe sombre"),("hidel","8a6450","robe claire"),
 ("fur","f6f9ff","pelage de lynx"),("furs","d4deec","pelage ombré"),("spot","8e9cb4","taches de lynx"),
 ("aurg","2ee88a","aurore verte"),("aurt","1fc8d8","aurore turquoise"),("aurv","9a6cf0","aurore violette"),("aurp","e050d8","aurore rose"),
 ("pink","f48cc0","rose"),("white","ffffff","blanc"),("dark","221b20","sombre"),("gold","ffc42e","iris doré"))})
GLOW|={"fr","aurt"}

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
    o=[f"do -- {label} (os écrits par art/creatures/snow_mountains_creatures.py : modifier les deux ensemble)",f'\tlocal b = skeleton("{x.n}")']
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
def fir(a,x,y,z,s=1,snow=True,split=None):
    """Sapin enneigé : tronc, trois étages carrés, chape de neige sur chaque étage, pointe blanche."""
    a(x-.6*s,y,z-.6*s,1.2*s,1.6*s,1.2*s,"bark")
    for i,(w,c) in enumerate(((6,"pined"),(4.4,"pine"),(2.8,"pinel"))):
        i==1 and split and split()
        Y=y+(1.4+2.2*i)*s; a(x-w*s/2,Y,z-w*s/2,w*s,2.2*s,w*s,c)
        snow and a(x-(w-1)*s/2,Y+2.2*s,z-(w-1)*s/2,(w-1)*s,.5*s,(w-1)*s,"snow")
    a(x-.5*s,y+8*s,z-.5*s,1*s,1.2*s,1*s,"snow")
def icicles(a,x0,x1,y,z,d=.7,step=1.4,lens=(2.4,1.4,3,1.8,1.2),c=("icel","ice")):
    """Rangée de glaçons pendus sous y, de x0 à x1."""
    k=0; x=x0
    while x+d<=x1+.01:
        L=lens[k%len(lens)]; a(x,y-L,z,d,L,d,c[k%len(c)]); x+=step; k+=1

# 1. Sapinot ---------------------------------------------------------------
x=Rig("FirHare"); a,m=x.a,x.m
x.bone("Body",None,0,6,1)
x.bone("*BackLeg","Body",6.5,5,4); x.c("pattes arrière"); m(4.4,0,1,4.2,2.6,8.4,"snow"); m(4.8,2.4,2,3.4,4,5.4,"snow"); m(4.6,0,-.2,1.2,.9,1.4,"pink"); m(6.6,0,-.2,1.2,.9,1.4,"pink")
x.use("Body"); x.c("corps"); a(-6.6,2,-6,13.2,10.6,13.4,"snow"); a(-7.6,3.4,-4.6,15.2,7.8,10.6,"snow"); a(-5.4,1.2,-4.8,10.8,12.4,10.8,"snow"); a(-4.4,3,-6.6,8.8,6.4,1,"snows")
x.bone("*FrontLeg","Body",3.4,5,-6.4); x.c("pattes avant"); m(2,0,-8,2.8,2.6,3.6,"snow"); m(2.2,2.4,-7.4,2.4,3.4,2.8,"snows")
x.bone("Head","Body",0,9.5,-5); x.c("tête"); a(-5.8,8.6,-11.4,11.6,8.6,8.8,"snow"); a(-6.6,9.6,-10.6,13.2,6.4,7.2,"snow"); a(-4.6,16.8,-10.4,9.2,1,6.4,"snows")
x.c("museau"); a(-2.2,9.4,-12.2,4.4,2.6,1.2,"snows"); a(-.8,11.2,-12.6,1.6,1.2,.8,"pink"); a(-1.4,9.8,-12.5,2.8,.5,.5,"dark"); a(-.4,9.2,-12.5,.8,.8,.4,"white")
x.c("joues"); m(3.6,10.2,-11.8,1.8,1.2,.5,"pink")
x.c("yeux"); simple_eye(m,1.6,12,-11.4)
x.bone("*Ear","Head",3,17,-6.8); x.c("oreilles"); m(1.6,17,-8,2.8,9.4,2.4,"snow"); m(2.2,17.6,-8.3,1.6,7.6,.5,"pink"); m(1.6,26.2,-8,2.8,1.4,2.4,"rockl")
x.bone("Tree","Body",0,12.4,3.4); x.c("sapin du dos"); fir(a,0,12.2,3.4,1.6)
x.use("Body"); x.c("neige tombée"); a(-4.2,12.6,-2.6,2.4,.8,2,"snowd"); a(2.6,12.6,5.6,2,.7,2,"snowd")
x.bone("Tail","Body",0,5.6,8.2); x.c("queue pomme de pin"); a(-1.8,3.6,7.6,3.6,4.2,2.8,"cone"); a(-1.4,4.2,10.2,2.8,3,1.2,"coned"); a(-2,5.6,8.4,4,.8,2.4,"coned"); a(-1.2,7.6,8.2,2.4,.9,2,"snow")
x.speckle(10,{"snow"},21); A=x

# 2. Luglutre --------------------------------------------------------------
x=Rig("SledOtter"); a,m=x.a,x.m
x.bone("Sled",None,0,1.4,0); x.c("luge"); a(-5,1.4,-11,10,1.2,22,"wood")
for z in(-8,-4,0,4,8): a(-5.1,1.5,z,10.2,1.2,.5,"woodd")
m(3.8,0,-11,1,1.4,22,"iced"); m(3.8,0,-13,1,1.4,2,"iced"); m(3.8,1.4,-13.8,1,2.6,1,"iced"); m(3.8,3.6,-13.8,1,1,1.8,"icel"); a(-4.8,3.4,-13.8,9.6,1,1,"woodd")
for z in(-6,2,8): m(3.9,1,z,.8,.5,1,"woodd")
x.bone("Body","Sled",0,3,2); x.c("bas du corps"); a(-4.6,2.6,-3.4,9.2,5.6,11.4,"navy"); a(-3.6,2.6,7.8,7.2,4.6,2,"navy"); a(-3.8,8,-1,7.6,.6,7,"navyl")
x.c("pattes arrière"); m(4.4,2.6,5.6,2.2,2.4,4.2,"navy"); m(4.6,2.6,9.2,1.6,1,1.4,"icel")
x.c("buste"); a(-4,2.6,-8.6,8,10,7.4,"navy"); a(-2.8,3.4,-9.2,5.6,8.2,1,"navyl")
x.bone("*Arm","Body",4.7,11,-8.8); x.c("bras"); m(3.6,7.2,-10,2.2,4.2,2.4,"navy"); m(3.4,3.8,-12.6,2.6,2.4,2.8,"navyl"); m(3.6,3.4,-13.4,.6,.6,.6,"icel"); m(4.6,3.4,-13.4,.6,.6,.6,"icel")
x.bone("Head","Body",0,12,-6.4); x.c("tête"); a(-4.6,12,-10.4,9.2,6.6,8,"navy"); a(-3.8,18.6,-9.6,7.6,.6,6.4,"navyl"); a(-3,18.8,-8.6,6,.8,4.2,"snow")
x.c("museau"); a(-2.8,12.2,-12,5.6,3.2,1.8,"snow"); a(-1,14.6,-12.5,2,1.1,.8,"dark"); a(-1,13,-12.2,2,.4,.4,"dark")
x.c("moustaches de glace"); m(2.6,13.8,-12.1,3.6,.4,.4,"icel"); m(2.6,12.9,-12.1,3.1,.4,.4,"icel"); m(5.6,12.9,-12.1,.4,.9,.4,"ice"); m(4.8,12.2,-12.1,.4,.7,.4,"ice")
x.c("joues"); m(3.2,15.1,-10.7,1.4,1,.4,"pink")
x.c("yeux"); simple_eye(m,1.2,15.2,-10.4,2.2,2.8)
x.c("oreilles"); m(3.4,18.2,-7.4,1.8,1.4,1.8,"navyl")
x.use("Body"); x.c("taches de givre"); a(-2.8,8.6,1.6,1.6,.4,1.6,"icel"); a(1.2,8.6,4.2,1.4,.4,1.4,"icel"); a(-.6,8.6,-.2,1,.4,1,"icel"); m(4.62,9,-6,.4,1.4,1.4,"icel")
x.bone("Tail1","Body",0,4.8,9.6); x.c("queue"); a(-1.8,3.6,9.6,3.6,2.4,5,"navy"); x.bone("Tail2","Tail1",0,4.4,14.4); a(-1.4,3.4,14.4,2.8,2,4,"navyl"); a(-1,3.2,18.2,2,1.6,2.2,"icel")
x.speckle(10,{"navy"},22); B=x

# 3. Chouragan -------------------------------------------------------------
x=Rig("StormOwl"); a,m=x.a,x.m
x.bone("Body",None,0,3,0)
x.bone("*Foot","Body",3,2.5,-4); x.c("serres"); m(1.4,0,-6,3.2,1.4,3.4,"beak"); m(1.8,1.2,-5,2.4,2.4,2.4,"beak"); m(1.5,0,-6.8,.7,.8,.8,"dark"); m(3.4,0,-6.8,.7,.8,.8,"dark")
x.use("Body"); x.c("corps"); a(-6,3,-5,12,13.6,10,"snow"); a(-7,5,-4,14,9,8,"snow"); a(-5,3.4,-5.6,10,11,1,"snows")
x.c("chevrons de tempête")
for r,y in enumerate((5,7.6,10.2,12.8)):
    for i in range(3 if r%2 else 2): X=(i-(1 if r%2 else .5))*2.8; a(X-.9,y,-6,1.8,1,.6,"storm"); a(X-1.3,y-.6,-6,.6,1,.6,"stormd"); a(X+.7,y-.6,-6,.6,1,.6,"stormd")
x.bone("*Wing","Body",7,14,-0.5); x.c("ailes"); m(6,5,-3.4,2,11,8,"storm"); m(6.4,5.4,-3.8,1.4,9.6,1,"snowd"); m(6.2,15.4,-3,1.6,1.2,7,"snows")
x.c("tourbillons de neige")
m(8,9.6,-3,3.4,5.4,6,"storm"); m(10.4,10.6,-2.6,1.6,3.6,5,"stormd"); m(8,14.4,-2.6,3,1,5.2,"snows")
X0,Z0,k=11.4,-2.8,1.2
x.bone("*Swirl","*Wing",15,10.3,-1)
m(X0,6*1,Z0,6*k,1.4*k,3.6,"storm"); m(X0+4.6*k,6+1.4*k,Z0,1.4*k,5*k,3.6,"stormd"); m(X0+1.4*k,6+5*k,Z0,4.6*k,1.4*k,3.6,"storm"); m(X0+1.4*k,6+2.6*k,Z0,1.4*k,2.4*k,3.6,"stormd"); m(X0+2.8*k,6+2.6*k,Z0+.4,1.8*k,1.4*k,2.6,"fr")
m(X0,6+1.4*k,Z0+.4,1.4,3.2,2.8,"stormd")
m(X0+6.6*k,6+6.6*k,Z0+.8,1.2,1.2,1.2,"icel"); m(X0+7.2*k,6+3.4*k,Z0+1,1,1,1,"snow"); m(X0+6.8*k,6-1.2,Z0+.8,1,1,1,"icel"); m(X0+3*k,6+7.2*k,Z0+1,.9,.9,.9,"snow")
x.bone("Head","Body",0,15.6,-0.5); x.c("tête"); a(-6.6,15.6,-6,13.2,9,11,"snow"); a(-5.6,16.4,-6.6,11.2,7,1,"snows"); a(-6,24.6,-5,12,.8,9,"snows")
x.c("yeux"); simple_eye(m,1.2,19,-6.6)
x.c("bec"); a(-1,17.4,-7.8,2,2,1.4,"beak"); a(-.6,16.6,-7.6,1.2,1,1,"beak")
x.c("aigrettes de congère"); m(3.4,24.4,-4.4,3.2,2.4,4.4,"snow"); m(4.6,26.6,-3.6,2,1.8,2.8,"snowd"); m(5.4,28.2,-3.2,1.2,1.4,1.6,"icel")
x.bone("Tail","Body",0,5,5); x.c("traîne de flocons"); a(-2.6,3.4,5,5.2,3.6,4,"storm"); a(-1.8,2.6,8.6,3.6,2.4,2.4,"stormd"); a(-1,2,10.8,2,1.6,1.2,"icel"); a(.8,1.2,12.4,1.4,1.4,.8,"snow"); a(-1.8,.6,13.8,1,1,.6,"icel"); a(.2,.4,15,.8,.8,.5,"fr")
x.speckle(12,{"snow","storm"},23); D3=x

# 4. Givrélan --------------------------------------------------------------
x=Rig("FrostMoose"); a,m=x.a,x.m
x.bone("Body",None,0,20,0)
for z,nm,L in((-12,"pattes avant","Front"),(8,"pattes arrière","Back")):
    x.c(nm); x.bone(f"*{L}Leg","Body",5.6,16.4,z+2.2); m(3.4,10,z-.2,4.4,6.4,4.8,"hide"); x.bone(f"*{L}Shin",f"*{L}Leg",5.6,10,z+2); m(3.8,2.6,z,3.6,7.6,4,"hided")
    x.bone(f"*{L}Hoof",f"*{L}Shin",5.6,2.8,z+2); m(3.6,2.2,z-.3,4.2,1.4,4.6,"snow"); m(3.6,0,z-.3,4.2,2.2,4.6,"iced"); m(5,0,z-.8,1.2,1.4,.6,"icel")
x.use("Body")
x.c("corps"); a(-7,15,-14,14,12,28,"hide"); a(-8,17,-12,16,8,24,"hide"); a(-6,14.2,-12,12,1.6,24,"hided"); a(-7,26,-15,14,4,11,"hide")
x.c("manteau de neige"); a(-7.4,27,-14.6,14.8,1.2,28.6,"snow"); m(7,23.6,-14,1,3.4,28,"snows"); x.bone("*SideIcicle1","Body",7.5,24,-12); m(7.2,22.8,-13,.6,1.2,2,"icel"); x.bone("*SideIcicle2","Body",7.5,24,-3); m(7.2,22.4,-4,.6,1.6,2,"icel"); x.bone("*SideIcicle3","Body",7.5,24,7); m(7.2,23,6,.6,1,2,"icel")
x.bone("Mane","Body",0,29,-15); x.c("crinière de neige"); a(-6.2,17,-17.6,12.4,13,5,"snow"); a(-5,13.4,-18.2,10,5,3.4,"snows"); a(-6.6,29,-17,13.2,3,7,"snow")
for k,L in enumerate((1.6,2.6,1.2,2,1.4,2.4)): X=-4.6+1.6*k; x.bone(f"Icicle{k+1}","Mane",X+.4,13.4,-18); a(X,13.4-L,-18.4,.8,L,.8,("icel","ice")[k%2])
x.bone("Neck","Body",0,25,-17); x.c("cou"); a(-4.6,24,-21,9.2,9,8,"hide")
x.bone("Head","Neck",0,30,-22); x.c("tête"); a(-5,28,-27,10,9.4,9,"hide"); a(-4.6,37.2,-26,9.2,1,7,"hidel")
x.bone("Snout","Head",0,30,-27); x.c("museau"); a(-4.2,26.6,-34,8.4,5.6,7.4,"hidel"); a(-3.6,32,-33.2,7.2,1.2,6,"hide"); m(1.4,30.4,-34.4,1.6,1.2,.6,"dark"); a(-2.6,27.4,-34.3,5.2,.5,.5,"dark")
x.bone("Beard1","Head",0,27,-28.5); x.c("barbe de glace"); a(-1.6,21.6,-30,3.2,5.4,3,"snow"); x.bone("Beard2","Beard1",0,21.6,-28.6); a(-1,19.4,-29.6,2,2.4,2,"icel"); x.bone("Beard3","Beard2",0,19.4,-28.8); a(-.4,17.8,-29.2,.8,1.8,.8,"ice")
x.bone("*Eye","Head",2.85,34.2,-27); x.c("yeux"); eye(m,1.2,32.4,-27,"snow",on_brow=lambda:x.bone("*Brow","Head",2.8,36,-27.4))
x.bone("*Ear","Head",5,36,-22.5); x.c("oreilles"); m(4.6,35,-23.6,3.4,2,2.2,"hide"); m(7.6,35.6,-23.4,1.4,1.2,1.6,"hidel")
x.c("bois en cascade gelée")
x.bone("*AntlerBase","Head",3.7,37.6,-23.7); m(2.6,37.6,-24.8,2.2,3.2,2.2,"iced")
x.bone("*Palm","*AntlerBase",5,40.5,-23.5); m(4.4,40,-27,11,2,7,"ice"); m(4.8,41.8,-26.2,9.6,.8,5.4,"icel"); m(14.6,38,-27,1.6,4.6,7,"ice")
for i,(X,H,c) in enumerate(((5.2,5,"icel"),(8,7.4,"ice"),(10.8,6.2,"icel"),(13.4,4.4,"ice"))):
    x.bone(f"*Tine{i+1}","*Palm",X+.8,42,-24.2); m(X,42,-25,1.6,H,1.6,c); x.bone(f"*TineTip{i+1}",f"*Tine{i+1}",X+.8,42+H,-24.2); m(X+.2,42+H,-24.8,1.2,1.2,1.2,"fr")
for i,(X,H,c) in enumerate(((6.4,4.2,"icel"),(9.6,5.4,"ice"),(12.4,3.4,"icel"))): x.bone(f"*FrontTine{i+1}","*Palm",X+.7,42,-26.9); m(X,42,-27.6,1.4,H,1.4,c)
x.c("rideau de glaçons")
for i,(X,L) in enumerate(((4.8,3.2),(6.4,5.4),(8,4),(9.6,6.8),(11.2,5),(12.8,7.6),(14.6,9.4),(16.2,6.6))):
    x.bone(f"*Drip{i+1}","*Palm",X+.45,40,-26.95); m(X,40-L,-27.4,.9,L,.9,"icel" if X%3.2 else "ice"); m(X,40-L-.8,-27.4,.9,.8,.9,"fr")
x.bone("*SideDrip","*Palm",15.9,39,-25.5); m(15.4,31,-26,1,8,1,"icel"); m(15.4,30.2,-26,1,.8,1,"fr")
x.c("crête de sapins")
for i,(X,Z,S) in enumerate(((0,-8,.85),(-3.8,-1,.7),(3.8,1.6,.66),(0,6.4,.78),(-3.6,11,.6),(3.6,12.6,.56))):
    x.bone(f"Tree{i+1}","Body",X,28.2,Z); fir(a,X,28.2,Z,S,split=lambda i=i,X=X,Z=Z,S=S:x.bone(f"TreeTop{i+1}",f"Tree{i+1}",X,28.2+3.6*S,Z))
x.bone("Tail","Body",0,26.5,15); x.c("queue"); a(-1.6,22,14,3.2,4.6,2.4,"hided"); a(-1.4,21,15.6,2.8,1.8,1.6,"snow")
x.speckle(18,{"hide"},24); E=x

# 5. Aurorynx --------------------------------------------------------------
x=Rig("AuroraLynx"); a,m=x.a,x.m
x.bone("Body",None,0,21,0)
for z,nm,thigh,L in((-15,"pattes avant",False,"Front"),(10,"pattes arrière",True,"Back")):
    x.c(nm); x.bone(f"*{L}Leg","Body",6.8,20,z+1)
    if thigh: m(4.4,12,z-2,5.6,10,9,"fur"); m(9.9,15,z,.6,4,4,"spot")
    else: m(4,12,z-1,5.2,8,6,"fur")
    x.bone(f"*{L}Shin",f"*{L}Leg",6.6,12,z+1.9); m(4.4,3,z-.6,4.4,9.4,5,"fur"); x.bone(f"*{L}Paw",f"*{L}Shin",6.6,3,z+1.5); m(3.8,0,z-2.4,5.6,3.4,7,"fur")
    for i,X in enumerate((4.2,6.2,8.2)): x.bone(f"*{L}Toe{i+1}",f"*{L}Paw",X+.5,1,z-2.4); m(X,0,z-3,1,1,1,"icel")
    x.c("nuage de tempête")
    for i,(bx,by,bz,sx,sy,sz,c) in enumerate(((3,2.4,z-3.6,7.4,2.6,2.2,"storm"),(9.2,3.2,z-2,1.8,2.6,5,"stormd"),(3.2,2.8,z+3.6,6.6,2.2,1.8,"storm"),(9.6,5.4,z-1,1,1,1,"icel"),(2.2,1.6,z-4.6,1,1,1,"snow"))):
        x.bone(f"*{L}Cloud{i+1}",f"*{L}Paw",bx+sx/2,by+sy/2,bz+sz/2); m(bx,by,bz,sx,sy,sz,c)
x.use("Body")
x.c("corps"); a(-8,14,-18,16,14,34,"fur"); a(-9,16,-15,18,10,28,"fur"); a(-7,13,-15,14,2,28,"furs"); a(-7,14,-20,14,12,3,"fur")
x.c("taches")
for X,Y,Z,w in((9,22,-10,1.6),(9,18.4,-4,2),(9,23,2,1.8),(9,19,8,1.4),(9,24.4,-14,1.2),(9,17,-12,1.2),(9,25,-5,1.4),(9,20.6,-15.6,1.6),(9,24.6,8.6,1.6),(9,16.4,2.6,1.4),(9,21.4,13.6,1.2)): m(X,Y,Z,.6,w,w,"spot")
for X,Z,w in((-6,-16,1.6),(4,-15,1.4),(-2,12,1.8),(5,13,1.4),(-5.4,9,1.2)): a(X,27.9,Z,w,.4,w,"spot")
x.c("sommet du dos"); x.bone("Peak1","Body",0,28,1.5); a(-7,28,-7,14,6,17,"rock"); x.bone("Peak2","Peak1",0,34,2); a(-5,34,-4,10,6,12,"rockl"); x.bone("Peak3","Peak2",0,40,2); a(-3,40,-2,6,5,8,"rock"); x.use("Peak1"); m(5.4,28.6,-4,2,3,6,"rockd")
a(-7.4,33.4,-7.4,14.8,1.2,17.8,"snow"); x.use("Peak2"); a(-5.4,39.4,-4.4,10.8,1.4,12.8,"snow"); x.use("Peak3"); a(-3.4,44.6,-2.4,6.8,2,8.8,"snow"); a(-2,46.4,-1.4,4,1.2,6,"snow")
x.use("Peak1"); m(5.6,31.6,-6,1.6,2,4,"snow"); x.use("Peak2"); m(4,37.4,-3.8,1.2,2,3,"snows")
x.bone("Wisp1","Peak3",0,47,5.6); a(-1,46.6,5.6,2,1,4,"snows"); x.bone("Wisp2","Wisp1",0,47.6,9.4); a(-.6,47.2,9.4,1.4,.8,3,"snow"); x.bone("Wisp3","Wisp2",0,48,12.4); a(-.4,47.8,12.4,.8,.6,2,"snows")
for i,(X,Z,S) in enumerate(((-6,-5.4,.4),(6.2,6.4,.42))):
    x.bone(f"Tree{i+1}","Peak1",X,34.6,Z); fir(a,X,34.6,Z,S,split=lambda i=i,X=X,Z=Z,S=S:x.bone(f"TreeTop{i+1}",f"Tree{i+1}",X,34.6+3.6*S,Z))
x.bone("Neck","Body",0,26,-17); x.c("cou"); a(-6,24,-23,12,12,10,"fur"); a(-5,22,-24.2,10,6,2,"furs")
HEAD=len(x.b); HB=len(x.bones); x.bone("Head","Neck",0,32,-23); x.c("tête"); a(-7.6,32,-31,15.2,11,11,"fur"); a(-6.6,43,-29.6,13.2,1,8,"furs")
x.c("collerette"); x.bone("*Ruff1","Head",7.5,31,-26); m(7,27.6,-29,4,8,6,"fur"); x.bone("*Ruff2","*Ruff1",11,30,-26); m(10.6,26.6,-28,2.6,5.4,4,"furs"); x.bone("*Ruff3","*Ruff2",12.8,28.5,-26); m(12.8,26,-27.4,1.6,3,3,"furs"); x.bone("Ruff","Head",0,31,-27.4); a(-6,27.4,-29.4,12,4.6,4,"furs")
x.bone("Snout","Head",0,33,-31); x.c("museau"); a(-3.6,31.4,-33.6,7.2,5,3,"fur"); a(-1.4,35.4,-34.2,2.8,1.6,1,"pink"); a(-2.6,32.8,-34,5.2,.5,.6,"dark"); a(-.25,33.1,-34,.5,2.4,.6,"dark"); x.bone("Jaw","Head",0,32.4,-30.6); m(1.2,31.6,-34.1,.8,1.4,.5,"white")
x.bone("*Eye","Head",3.25,38.8,-31); x.c("yeux"); eye(m,1.6,37,-31,"furs",on_brow=lambda:x.bone("*Brow","Head",3.2,40.8,-31.4))
x.bone("Mark","Head",0,40.4,-31); x.c("marque d'aurore"); a(-.8,40.4,-31.4,1.6,2.4,.6,"aurt"); a(-.5,42.8,-31.3,1,.8,.5,"aurg")
x.bone("*Ear","Head",5.4,44,-25.5); x.c("oreilles"); m(3.4,44,-27,4,5,3,"fur"); m(4.2,44.6,-27.4,2.4,3.6,.5,"pink"); x.bone("*EarTuft","*Ear",5.5,49,-25.7); m(4.8,49,-26.4,1.4,2.6,1.4,"dark"); m(4.8,51.6,-26.4,1.4,1.2,1.4,"aurv")
for b in x.b[HEAD:]: b[1]-=2
for bo in x.bones[HB:]: bo[2][1]-=2
x.c("crinière d'aurore")
AUR=("aurg","aurg","aurg","aurt","aurt","aurt","aurv","aurv","aurp","aurp","aurp")
for k in range(13):
    t=(k-6)/6; bx=t*19; bz=-20.4+abs(t)*4; base=27-abs(t)*5; n=11-int(abs(t)*4); ph=k*1.3
    for i in range(n):
        X=bx+math.sin(i*.8+ph)*1.6; Y=base+i*2.7; c=AUR[i+(11-n)]
        i%2==0 and x.bone(f"Aurora{k+1}_{i//2+1}","Neck" if i==0 else f"Aurora{k+1}_{i//2}",X,Y,bz+i*.6+.6)
        a(X-1.3,Y,bz+i*.6,2.6,2.9,1.2,c)
x.c("queue d'aurore")
def bez(p0,p1,p2,p3,t): u=1-t; return [u**3*p0[k]+3*u*u*t*p1[k]+3*u*t*t*p2[k]+t**3*p3[k] for k in range(3)]
N=13
for i in range(N):
    t=i/(N-1); X,Y,Z=bez((0,24,16),(0,30,26),(0,48,26),(0,50,40),t); w=7.4-4*t; X+=math.sin(i*1.1)*1.6
    c=("fur","fur","fur","aurg","aurg","aurt","aurt","aurt","aurv","aurv","aurp","aurp","aurp")[i]
    x.bone(f"Tail{i+1}","Body" if i==0 else f"Tail{i}",X,Y,Z-w/2)
    a(X-w/2,Y-w/2,Z-w/2,w,w,w*.9,c); i>=3 and a(X-w/2-1.6,Y-.4,Z-w*.3,w+3.2,.9,w*.55,("aurt","aurv","aurg")[i%3])
x.speckle(10,{"fur"},25)
x.use("Jaw"); x.c("mâchoire (rugissement)"); a(-3,28,-33.2,6,1.6,2.8,"furs"); a(-2.4,29.5,-33.25,4.8,.5,.5,"dark"); L=x

open(__file__.replace(".py",".out.luau"),"w",encoding="utf-8",newline="\n").write("-- Montagnes enneigées (art/creatures/snow_mountains_creatures.py) : la vallée sous la tempête. Neige, sapins, glace bleue et gris tempête ; l'aurore pour la légendaire.\n\n"+"\n".join(c.out() for c in(A,B,D3,E,L)))
open(__file__.replace(".py",".bones.luau"),"w",encoding="utf-8",newline="\n").write("\n\n".join(bones_lua(c,l) for c,l in((A,"Sapinot"),(B,"Luglutre"),(D3,"Chouragan"),(E,"Givrélan"),(L,"Aurorynx")))+"\n")
