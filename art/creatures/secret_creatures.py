# Génère les créatures Secrètes (rareté obtenue seulement par le portail trou noir, décision du propriétaire du
# 2026-12-11) au format CreatureProps, avec leurs squelettes (CreatureBones). Une par zone à partir de la zone 10.
# Fil commun : un être venu de l'espace, ciel violet profond semé d'étoiles qui brillent, nébuleuse rose, violette et
# cyan ; il garde un rappel de sa zone (zone 10 : or et jade des temples).
import math, random
from creature_kit import C, PAL, GLOW
h=lambda s:tuple(int(s[i:i+2],16) for i in(0,2,4))
PAL.update({k:(h(v),t) for k,v,t in(
 ("space","2a1d66","ciel profond"),("spaced","170f3e","ciel sombre"),("spacel","4a35a8","ciel clair"),
 ("nebp","b24cff","nébuleuse violette"),("nebk","ff5ac8","nébuleuse rose"),("nebc","3ad8ff","nébuleuse cyan"),("nebb","5a6cff","nébuleuse bleue"),
 ("gold","ffc42e","or"),("goldd","d8901a","or sombre"),("jade","3fbf8f","jade"),("jadel","7ee0b4","jade clair"),
 ("scute","f2cf5a","écailles du ventre"),("dark","1a1430","sombre"),("white","f4f0ff","blanc"),
 ("iris","7ff8ff","iris de supernova"),("star","ffffff","étoile"),("starc","aef4ff","étoile cyan"),("stark","ffb8f0","étoile rose"),
 ("tipc","8ff0ff","pointe lumineuse cyan"),("tipk","ff9ae0","pointe lumineuse rose"))})
GLOW|={"iris","star","starc","stark","tipc","tipk"}

class Rig(C):
    """Créature dont chaque bloc porte le nom de son os (même outil que les autres générateurs)."""
    def __init__(s,n,k=1): C.__init__(s,n); s.cur=None; s.bones=[]; s.mir=False; s.k=k
    def bone(s,name,parent,px,py,pz): s.bones.append([name,parent,[round(px*s.k,2),round(py*s.k,2),round(pz*s.k,2)]]); s.cur=name
    def use(s,name): s.cur=name
    def a(s,*v): C.a(s,*[round(t*s.k,2) for t in v[:6]],v[6]); s.b[-1]+=[s.cur,s.mir]
    def m(s,x,y,z,sx,sy,sz,c): s.a(x,y,z,sx,sy,sz,c); s.mir=True; s.a(-x-sx,y,z,sx,sy,sz,c); s.mir=False
def bones_lua(x,label):
    """Squelette au format CreatureBones : un os = un pivot et le centre de chacun de ses blocs (côté droit pour les paires « * »)."""
    f=lambda v:("%.2f"%v).rstrip("0").rstrip(".").replace("-0","0") if abs(v)<.005 else ("%.2f"%v).rstrip("0").rstrip(".")
    q=lambda v:float("%.2f"%v)
    o=[f"do -- {label} (os écrits par art/creatures/secret_creatures.py : modifier les deux ensemble)",f'\tlocal b = skeleton("{x.n}")']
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
    """Œil des épiques et légendaires (même dessin que les autres zones), iris lumineux ; d = bloc en miroir."""
    H=3.6
    d(x-.3,y,z-.5,3.9,H,.8,"dark"); d(x,y+.3,z-.75,3.3,H-.6,.5,"iris"); d(x+.5,y+.3,z-.95,1.5,2,.4,"dark"); d(x+.6,y+1.5,z-1.1,.7,.7,.3,"white")
    on_brow and on_brow()
    d(x-.6,y+H-.5,z-1.3,2.2,1.1,1.8,brow); d(x+1.4,y+H+.1,z-1.3,2.8,1.1,1.8,brow)

# Quetzastral (zone 10) : serpent à plumes géant venu des étoiles, qui flotte ---------------------------------
x=Rig("StarQuetzal"); a,m=x.a,x.m
R=random.Random(1010)
PTS=[(0,40,-9),(2,35,-8),(4.5,30,-6),(6,25,-3),(5.5,20,0),(3,16,3),(0,13,6.5),(-3.5,11,10),(-7,10,13.5),(-9,10,17.5),(-9,11,21.5),(-7,13,25),(-4,16,28),(-1,20,30),(1,24,31),(2,28,31.5)]
ROOT=6
names={ROOT:"Body"}
for i in range(ROOT-1,-1,-1): names[i]=f"Neck{ROOT-i}"
for i in range(ROOT+1,len(PTS)): names[i]=f"Tail{i-ROOT}"
order=[ROOT]+list(range(ROOT-1,-1,-1))+list(range(ROOT+1,len(PTS)))
width=lambda i:9.6 if i<=ROOT else 9.6-5.6*(i-ROOT)/(len(PTS)-1-ROOT)
x.c("corps de ciel profond, écailles d'or sur le ventre, crête de plumes le long du dos")
for i in order:
    X,Y,Z=PTS[i]; par=None if i==ROOT else names[i+1 if i<ROOT else i-1]
    x.bone(names[i],par,X,Y,Z)
    w=width(i)
    a(X-w/2,Y-w/2,Z-w/2,w,w,w,("space","spacel")[i%2])
    p,q=PTS[max(0,i-1)],PTS[min(len(PTS)-1,i+1)]
    up=abs(q[1]-p[1])>abs(q[2]-p[2])
    if up:  # le corps monte : ventre vers l'avant (-Z), crête vers l'arrière (+Z)
        a(X-w/2+1,Y-w/2+.4,Z-w/2-.4,w-2,w-.8,.5,"scute")
        for k in range(2): a(X-w/2+1.4,Y-w/2+1.4+k*3.6,Z-w/2-.6,w-2.8,.6,.3,"goldd")
        a(X-1,Y-1.6,Z+w/2,2,3.2,2.2,("nebp","nebk")[i%2]); a(X-.6,Y-1,Z+w/2+2.2,1.2,2,1.2,("tipk","tipc")[i%2])
    else:  # le corps avance : ventre dessous, crête dessus
        a(X-w/2+1,Y-w/2-.4,Z-w/2+.6,w-2,.5,w-1.2,"scute")
        a(X-1,Y+w/2,Z-1,2,2.2,2.4,("nebp","nebk")[i%2]); a(X-.6,Y+w/2+2.2,Z-.6,1.2,1.4,1.4,("tipk","tipc")[i%2])
    x.c("étoiles qui brillent dans le corps")
    for _ in range(3 if i<=ROOT else 2):
        side=R.choice((-1,1)); s=R.choice((.6,.8,1)); yy=Y+R.uniform(-w/2+.6,w/2-1.6); zz=Z+R.uniform(-w/2+.6,w/2-1.6)
        a(X+side*w/2-(.3 if side>0 else 0)+(0 if side>0 else -.0),yy,zz,.3,s,s,R.choice(("star","starc","stark")))
    i%3==0 and a(X-w/2+R.uniform(1,w-2.5),Y+R.uniform(-w/2+1,w/2-2),Z-w/2-.25,1.2,1.2,.3,"nebb")
x.c("bout de queue : grand éventail de plumes")
TX,TY,TZ=PTS[-1]
for j,(dx,dz,L,c1,c2) in enumerate(((-4.4,0,9,"nebp","tipc"),(0,1,12,"nebk","tipk"),(4.4,0,9,"nebc","tipc"),(-2.2,1.6,10.5,"nebb","tipk"),(2.2,1.6,10.5,"nebp","tipc"))):
    x.bone(f"TailFan{j+1}","Tail9",TX+dx*.3,TY+1.5,TZ+dz)
    a(TX+dx-1.1,TY+1.5,TZ+dz-.8,2.2,L*.6,1.6,c1); a(TX+dx*1.25-1,TY+1.5+L*.6,TZ+dz+.4,2,L*.4,1.4,c1); a(TX+dx*1.35-.7,TY+1.5+L,TZ+dz+.6,1.4,1.4,1.2,c2)

x.bone("Head","Neck6",0,44,-11); x.c("tête de serpent couverte d'écailles de ciel")
a(-6.4,40,-20,12.8,8.8,12,"space"); a(-5.8,48.8,-19,11.6,.6,10,"spacel"); a(-6.6,40.6,-14,13.2,1.2,4,"gold")
for X,Y in((-4.2,46),(3.4,44.2),(-1.2,47.6)): a(X,Y,-20.2,.8,.8,.3,"star")
x.bone("Snout","Head",0,42,-20); x.c("museau en bec, pointe d'or")
a(-4.4,39.8,-26.4,8.8,4.4,6.4,"space"); a(-4,44.2,-25.8,8,.6,5.4,"spacel"); a(-2.6,40.2,-29.2,5.2,3.6,2.8,"gold"); a(-1.6,40.6,-30.4,3.2,2.4,1.2,"goldd")
m(1.4,42.6,-26.7,1.4,.9,.4,"dark")
x.bone("Jaw","Head",0,39.6,-18); x.c("mâchoire et crocs")
a(-4.2,37.2,-27.6,8.4,2.6,11.6,"spaced"); a(-3.8,37,-27.8,7.6,.6,10,"scute"); m(2.4,39.6,-27,.9,1.2,.9,"white"); m(.8,39.6,-27.4,.8,.9,.8,"white")
x.bone("*Eye","Head",3.85,46,-20); x.c("yeux de supernova"); eye(m,2.2,44.2,-20,"spacel",on_brow=lambda:x.bone("*Brow","Head",4,47.6,-20.6))
x.bone("Crown","Head",0,49.4,-14); x.c("couronne de temple en or, gemme de jade, petite pyramide")
a(-5.4,49.4,-19.2,10.8,1.4,10,"gold"); a(-5.6,49.2,-19.4,11.2,.4,10.4,"goldd")
for X in(-4,-1.6,.8,3.2): a(X,50.8,-19.5,.8,1.2,.4,"gold")
a(-3.4,50.8,-17.4,6.8,1.6,6.6,"gold"); a(-2.2,52.4,-16.4,4.4,1.4,4.6,"goldd"); a(-1.1,53.8,-15.4,2.2,1.2,2.6,"gold")
x.bone("Gem","Crown",0,52.6,-19.6); a(-1.5,51,-19.9,3,3,.6,"jade"); a(-.8,51.7,-20.2,1.6,1.6,.4,"jadel"); a(-.35,52.15,-20.4,.7,.7,.3,"star")
x.c("collerette de plumes en éventail derrière la tête : lames continues, du violet vers la pointe lumineuse")
RUFF=9
for k in range(RUFF):
    th=math.pi*(k+.5)/RUFF-math.pi/2  # de la droite à la gauche, en passant par le haut
    dx,dy=math.sin(th),math.cos(th); L=10+4*math.cos(th)
    cols=(("nebp","nebk","tipk"),("nebk","nebp","tipc"),("nebc","nebb","tipc"))[k%3]
    bx,by=dx*5,45+dy*4
    x.bone(f"Plume{k+1}","Head",bx,by,-8.6)
    n=int(L/1.1)
    for s2 in range(n):
        t=s2/n; cx,cy=bx+dx*L*t,by+dy*L*t; sz=3.2-1.4*t
        a(cx-sz/2,cy-sz/2,-9.4,sz,sz,1.6,cols[0] if t<.5 else cols[1])
    a(bx+dx*L-.8,by+dy*L-.8,-9.6,1.6,1.6,1.4,cols[2])

x.c("grandes ailes de nébuleuse : trois segments, rémiges qui pendent, pointes lumineuses")
WING=((5,28,-4),(14,33,-4.5),(23,37.5,-5),(30.5,40,-5.5))
for s in range(3):
    (x0,y0,z0),(x1,y1,z1)=WING[s],WING[s+1]
    name="*Wing" if s==0 else f"*Wing{s+1}"
    x.bone(name,"Neck2" if s==0 else ("*Wing" if s==1 else "*Wing2"),x0,y0,z0)
    n=4
    for k in range(n):
        t=k/n; cx,cy,cz=x0+(x1-x0)*t,y0+(y1-y0)*t,z0+(z1-z0)*t
        m(cx,cy-1.2,cz-1.2,(x1-x0)/n+.4,2.4,2.4,("spacel","space")[k%2])
        m(cx+.4,cy+1.1,cz-1.3,(x1-x0)/n-.4,.4,2.6,"gold") if s==0 else None
    for k in range(3):
        t=(k+.5)/3; fx,fy,fz=x0+(x1-x0)*t,y0+(y1-y0)*t,z0+(z1-z0)*t
        L=7+s*3.4+k*1.2
        fname=f"*Feather{s*3+k+1}"
        x.bone(fname,name,fx,fy-1.2,fz)
        m(fx-1.3,fy-1.2-L*.45,fz-1.1+.6,2.6,L*.45,1.8,"nebp")
        m(fx-1.1+.3,fy-1.2-L*.8,fz-.9+1,2.2,L*.35,1.6,("nebk","nebb","nebk")[s])
        m(fx-.8+.6,fy-1.2-L,fz-.6+1.3,1.6,L*.2,1.2,("nebc","nebc","nebk")[s])
        m(fx-.5+.8,fy-1.6-L,fz-.4+1.5,1,.8,.8,("tipc","tipk")[(s+k)%2])
    if s==2:
        x.c("plume de pointe de l'aile")
        m(x1-1,y1-1,z1-1,4,2,2,"nebk"); m(x1+3,y1-.6,z1-.8,3,1.4,1.6,"nebc"); m(x1+6,y1-.4,z1-.6,1.4,1.2,1.2,"tipc")
x.use("*Wing"); x.c("étoiles sur les ailes")
for (fx,fy) in((8,29.2),(17,34),(11,30.8)): m(fx,fy-.4,-5.9+.4,.8,.8,.3,"star")
x.use("Body"); x.c("anneau d'or au milieu du corps")
X,Y,Z=PTS[ROOT]; a(X-5.4,Y-5.4,Z-.8,10.8,10.8,1.6,"gold"); a(X-1.2,Y+4.6,Z-1,2.4,1.4,2,"jade")
L=x

open(__file__.replace(".py",".out.luau"),"w",encoding="utf-8",newline="\n").write("-- Secrètes (art/creatures/secret_creatures.py) : êtres venus de l'espace ; ciel profond, étoiles qui brillent, nébuleuse.\n\n"+"\n".join(c.out() for c in(L,)))
open(__file__.replace(".py",".bones.luau"),"w",encoding="utf-8",newline="\n").write("\n\n".join(bones_lua(c,l) for c,l in((L,"Quetzastral"),))+"\n")
