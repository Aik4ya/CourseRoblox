# Génère les créatures Célestes (rareté obtenue seulement au bout d'une voie céleste, décision du propriétaire du
# 2026-12-12) au format CreatureProps, avec leurs squelettes (CreatureBones). Une par zone à partir de la zone 5.
# Signe commun de toutes les Célestes : petites ailes blanches de chaque côté de la tête, auréole dorée au-dessus,
# cristaux turquoise. Le reste reprend les matières de leur zone. Taille : 12 (légendaire 10, Secrète 15).
import random
from creature_kit import C, PAL, GLOW
h=lambda s:tuple(int(s[i:i+2],16) for i in(0,2,4))
PAL.update({k:(h(v),t) for k,v,t in(
 # signe céleste
 ("wing","fafcff","aile céleste"),("wingt","cedeF0".lower(),"bout d'aile céleste"),("halo","ffd046","auréole"),("tq","46e6c8","cristal turquoise"),("tql","a6ffec","cristal turquoise clair"),
 # Hautes terres rocheuses (mêmes teintes que highlands_creatures.py)
 ("gr","968e86","roche"),("gr2","6c6562","roche sombre"),("gr3","d0cac2","roche claire"),("br","b28c68","pierre brune"),("br2","80624c","pierre brune sombre"),
 ("bei","e2ceaa","pierre beige"),("och","d87e42","strate ocre"),("moss","8cb04a","mousse"),("brz","d68a38","bronze"),("brz2","985c2c","bronze sombre"),
 ("gold","ffc830","or"),("red","e24234","tissu rouge"),("cloth","fcf6ea","tissu blanc"),("yel","ffcc42","tissu jaune"),("blu","3e82e8","tissu bleu"),
 ("grn","4ebe5c","tissu vert"),("rope","cea868","corde"),("dark","221b20","sombre"),("white","ffffff","blanc"),("iris","46e6c8","iris turquoise"))})
GLOW|={"halo","tq","tql"}
FLAGS=("red","yel","blu","grn","cloth")

class Rig(C):
    """Créature dont chaque bloc porte le nom de son os (même outil que secret_creatures.py)."""
    def __init__(s,n): C.__init__(s,n); s.cur=None; s.bones=[]; s.mir=False
    def bone(s,name,parent,px,py,pz): s.bones.append([name,parent,[px,py,pz]]); s.cur=name
    def use(s,name): s.cur=name
    def a(s,*v): C.a(s,*[round(t,2) for t in v[:6]],v[6]); s.b[-1]+=[s.cur,s.mir]
    def m(s,x,y,z,sx,sy,sz,c): s.a(x,y,z,sx,sy,sz,c); s.mir=True; s.a(-x-sx,y,z,sx,sy,sz,c); s.mir=False
def bones_lua(x,label):
    """Squelette au format CreatureBones : un os = un pivot et le centre de chacun de ses blocs (côté droit pour les paires « * »)."""
    f=lambda v:("%.2f"%v).rstrip("0").rstrip(".").replace("-0","0") if abs(v)<.005 else ("%.2f"%v).rstrip("0").rstrip(".")
    q=lambda v:float("%.2f"%v)
    o=[f"do -- {label} (os écrits par art/creatures/celestial_creatures.py : modifier les deux ensemble)",f'\tlocal b = skeleton("{x.n}")']
    names={n for n,_,_ in x.bones}
    for k,(name,parent,pv) in enumerate(x.bones):
        assert parent is None or parent in names,(x.n,parent)
        cs=[]
        for b in x.b:
            if b[8]!=name or (name[0]=="*" and b[9]): continue
            c=[q(b[i])+q(b[3+i])/2 for i in range(3)]
            assert name[0]!="*" or c[0]>0,(x.n,name,c)
            cs+=c
        assert k==0 or cs,(x.n,"os vide",name)
        par="nil" if parent is None else f'"{parent}"'
        o.append(f'\tb("{name}", {par}, {", ".join(f(v) for v in pv)}'+(", centers("+", ".join(f(v) for v in cs)+")" if cs and k>0 else "")+")")
    o.append("end")
    print("--",x.n,len(x.bones)+sum(1 for n,_,_ in x.bones if n[0]=="*"),"os")
    return "\n".join(o)
def eye(d,x,y,z,brow):
    """Œil des épiques et légendaires (même dessin que les autres zones), iris turquoise ; d = bloc en miroir."""
    H=3.6
    d(x-.3,y,z-.5,3.9,H,.8,"dark"); d(x,y+.3,z-.75,3.3,H-.6,.5,"iris"); d(x+.5,y+.3,z-.95,1.5,2,.4,"dark"); d(x+.6,y+1.5,z-1.1,.7,.7,.3,"white")
    d(x-.6,y+H-.5,z-1.3,2.2,1.1,1.8,brow); d(x+1.4,y+H+.1,z-1.3,2.8,1.1,1.8,brow)
def celestial_sign(x,head,hx,hy,hz,halo_y):
    """Signe commun : petites ailes blanches sur les côtés de la tête (os *HeadWing), auréole dorée (os Halo).
    hx : demi-largeur de la tête ; hy, hz : hauteur et profondeur de l'attache des ailes."""
    x.bone("*HeadWing",head,hx,hy,hz)
    for i,(dx,dy,dz,sy,sz) in enumerate(((0,0,0,4.2,5.6),(1.2,2.2,1,5.2,4.4),(2.4,5,2,5.4,3.4),(3.4,8.2,3,4.2,2.4))):
        x.m(hx+dx,hy+dy,hz+dz,1.4,sy,sz,"wing" if i<3 else "wingt")
    x.m(hx+.5,hy-1.4,hz+4.2,1.2,3.2,3,"wing"); x.m(hx+1.4,hy-.4,hz+5.8,1.2,2.8,2.4,"wingt"); x.m(hx+2.2,hy+.6,hz+7.2,1,2,1.8,"wingt")
    x.bone("Halo",head,0,halo_y,hz)
    r,t=5.2,1.1
    x.a(-r,halo_y,hz-r,2*r,.8,t,"halo"); x.a(-r,halo_y,hz+r-t,2*r,.8,t,"halo")
    x.a(-r,halo_y,hz-r+t,t,.8,2*r-2*t,"halo"); x.a(r-t,halo_y,hz-r+t,t,.8,2*r-2*t,"halo")

# Aiglastre (zone 5) : aigle des sommets en roche à strates, plumes en drapeaux de prière, sommet flottant -------
x=Rig("PeakEagle"); a,m=x.a,x.m
R=random.Random(505)
x.bone("Body",None,0,27,2); x.c("corps de roche à strates ocre, poitrail de plumes claires, médaillon de bronze au cristal turquoise")
a(-7,15.2,-4.6,14,4,13.4,"bei"); a(-8.6,18.6,-6.4,17.2,15.6,18,"gr"); a(-7.6,34,-5.6,15.2,2.6,16.4,"gr3")
a(-8.9,23,-6.7,17.8,1.4,18.6,"och"); a(-8.9,29.4,-6.7,17.8,1.6,18.6,"och")
a(-7,19,-8.4,14,14.6,2,"bei"); a(-5.6,17.6,-7.6,11.2,1.6,1.4,"bei")
x.c("plumes du poitrail en écailles")
for r,Y in enumerate((31.2,28.4,25.6,22.8,20)):
    for X in ((-6,-3,0,3) if r%2==0 else (-4.5,-1.5,1.5,4.5)):
        if r in(1,2) and abs(X)<3: continue
        a(X-1.3,Y,-8.9,2.6,1.8,.6,("gr3","br")[(r+int(X))%2==0])
x.c("médaillon de bronze"); a(-3,24.4,-9.2,6,6,.6,"brz"); a(-2.2,25.2,-9.6,4.4,4.4,.5,"brz2"); a(-1.6,25.8,-9.9,3.2,3.2,.5,"tq"); a(-.8,26.6,-10.2,1.6,1.6,.4,"tql")
x.c("épaules de roche claire, cristaux turquoise"); m(7.4,28.6,-5.8,3.4,6.4,12.6,"gr3"); m(7.2,32,-6,3.8,1.2,13,"och"); m(8.2,35,-2.6,1.6,3.4,1.6,"tq"); m(8.5,38.4,-2.3,1,1.2,1,"tql"); m(8.4,34.6,2,1.2,2.4,1.2,"tq")
x.bone("Neck","Body",0,35,-4); x.c("cou de pierre claire, collerette de plumes")
a(-6,34.6,-9.6,12,5.4,10,"gr3"); a(-6.8,34,-10.2,13.6,1.6,11.4,"och")
for i,X in enumerate((-6,-3,0,3)): a(X,32.4,-10.6,3,2.4,1,FLAGS[i])
x.bone("Head","Neck",0,40,-8); x.c("tête de pierre beige, arcades en surplomb")
a(-6.4,38.6,-14.4,12.8,10.6,12.6,"bei"); a(-6.6,48.4,-13.6,13.2,1.4,11,"gr3"); a(-6.8,38.2,-2.4,13.6,8,1.6,"gr3")
for X,Y in((-5.2,46.4),(4.4,41.4),(-4.8,40.4)): a(X,Y,-14.7,1.2,1.2,.4,"gr3")
x.bone("*Eye","Head",3.85,44.2,-14.4); x.c("yeux à iris turquoise"); eye(m,2.2,42.6,-14.4,"br2")
x.bone("Beak","Head",0,43,-14.4); x.c("bec crochu d'or et de bronze")
a(-3.2,41.4,-19.6,6.4,4.4,5.4,"gold"); a(-3.4,44.8,-17.4,6.8,1.2,3.2,"brz"); a(-2.2,38.4,-21.4,4.4,4.4,2.2,"gold"); a(-1.4,37.6,-22.2,2.8,2,1.4,"brz2")
m(1.2,43.4,-19.9,1,.8,.4,"dark")
x.bone("Jaw","Head",0,40.6,-14.4); x.c("bec inférieur"); a(-2.8,39.2,-18.8,5.6,2.2,4.6,"brz2"); a(-2.4,39,-19,4.8,.6,3,"brz")
x.bone("Crest","Head",0,48,-4); x.c("huppe de petites plumes-drapeaux à l'arrière de la tête")
for i,(X,Y,Z) in enumerate(((-3.6,47.8,-3.4),(-1.2,48.6,-2.6),(1.2,48.6,-2.6),(3.6,47.8,-3.4))): a(X-1,Y,Z,2,4.6-abs(X)*.4,3,FLAGS[(i+2)%5]); a(X-.7,Y+4.4-abs(X)*.4,Z+1.2,1.4,1.2,1.6,"cloth")
celestial_sign(x,"Head",6.4,44,-9,55.4)

x.c("pattes emplumées d'ocre, serres d'or")
x.bone("*Thigh","Body",4.6,18,1.4); m(2.6,10.4,-1.4,4.8,8.6,5.6,"och"); m(2.4,11,-1.8,5.2,2,6.4,"br")
x.bone("*Shin","*Thigh",4.8,11,1.2); m(3.4,3.6,-.2,2.8,7.4,2.8,"brz")
x.bone("*Foot","*Shin",4.8,3.2,1.2); m(2.6,0,-3.8,5.2,2,6.4,"gold"); m(2.4,0,-5.6,1.4,1.6,2.4,"brz2"); m(4.2,0,-5.6,1.4,1.6,2.4,"brz2"); m(6.2,0,-4.6,1.2,1.4,2,"brz2"); m(3.6,0,2.4,1.6,1.4,2.2,"brz2")
x.c("perchoir : petit cairn sous les serres"); x.use("Body")

x.c("grandes ailes : bras de roche à strates, rémiges en drapeaux de prière tendus sur des cordes")
WING=((9,33,2),(18.5,40.5,3.4),(28,45.5,5),(37,44,6.6))
for s in range(3):
    (x0,y0,z0),(x1,y1,z1)=WING[s],WING[s+1]
    name=("*Wing","*Wing2","*Wing3")[s]
    x.bone(name,("Body","*Wing","*Wing2")[s],x0,y0,z0)
    n=4
    for k in range(n):
        t=k/n; cx,cy,cz=x0+(x1-x0)*t,y0+(y1-y0)*t,z0+(z1-z0)*t
        m(cx,cy-1.4,cz-1.6,(x1-x0)/n+.5,2.8,3.2,("gr","gr3")[k%2])
        m(cx,cy+1.2,cz-1.4,(x1-x0)/n+.5,.6,2.8,"och")
        m(cx,cy-1.8,cz-2,(x1-x0)/n+.5,.5,.6,"rope")
    for k in range(3):
        t=(k+.5)/3; fx,fy,fz=x0+(x1-x0)*t,y0+(y1-y0)*t,z0+(z1-z0)*t
        L=8+s*3+k*1.4
        x.bone(f"*Feather{s*3+k+1}",name,fx,fy-1.8,fz)
        col=FLAGS[(s*3+k)%5]
        m(fx-1.4,fy-1.8-L*.62,fz-1.4,2.8,L*.62,1.2,col)
        m(fx-1.2,fy-1.8-L*.9,fz-1.2,2.4,L*.28,1,col)
        m(fx-.9,fy-1.8-L-.6,fz-1,1.8,.9,.8,"cloth")
        m(fx-1.5,fy-1.8-L*.35,fz-1.6,3,.5,.4,"brz")
    if s==2:
        x.c("pointe de l'aile : cristal turquoise"); m(x1-1,y1-1.4,z1-1.4,3,2.8,2.8,"gr3"); m(x1+1.6,y1-.6,z1-.8,2.4,2,1.6,"tq"); m(x1+3.6,y1-.2,z1-.4,1.2,1.2,.8,"tql")

x.bone("Tail","Body",0,20,13); x.c("queue en éventail de drapeaux, qui retombe")
a(-5,16,11.6,10,6.4,6,"gr"); a(-5.2,19,11.4,10.4,1.2,6.4,"och"); a(-4,15.4,17.4,8,3,2.6,"gr3")
for j,(dx,k) in enumerate(((-6,.8),(-3,1),(0,1.15),(3,1),(6,.8))):
    x.bone(f"TailFan{j+1}","Tail",dx*.6,16.6,18)
    c=FLAGS[j]; a(dx-1.5,15.4,18.6,3,1.6,7*k,c); a(dx*1.15-1.3,13.6,18.6+7*k,2.6,1.6,6*k,c); a(dx*1.25-1.1,12.2,18.6+13*k,2.2,1.4,1.8,"cloth"); a(dx-1.6,16.8,19.4,3.2,.5,.5,"brz")
x.bone("Peak","Body",0,42,10); x.c("sommet flottant au-dessus du dos : stupa de bronze, cristaux turquoise")
a(-4.6,40,6,9.2,3,8.6,"br2"); a(-3,38,7.4,6,2,5.8,"gr2"); a(-1.4,36.6,8.6,2.8,1.4,3.2,"gr2"); a(-4.8,43,5.8,9.6,.8,9,"moss")
a(-2.2,43.8,8.2,4.4,1.8,4.2,"cloth"); a(-1.8,45.6,8.6,3.6,2.2,3.4,"brz"); a(-1.2,47.8,9.2,2.4,.8,2.2,"brz2"); a(-.5,48.6,9.9,1,2.6,.8,"gold"); a(-.9,51.2,9.7,1.8,1,1.2,"gold")
a(2.6,43.8,6.8,1.6,3.6,1.6,"tq"); a(2.9,47.4,7.1,1,1.2,1,"tql"); a(-4,43.8,11.6,1.4,2.8,1.4,"tq"); a(-3.7,46.6,11.9,.8,1,.8,"tql")
x.c("guirlande de drapeaux du stupa")
for i in range(5): a(-5.6+2.4*i,46.6-abs(i-2)*.5,13.6,2,2.4,.5,FLAGS[i]); a(-5.6+2.4*i,48.8-abs(i-2)*.5,13.6,2.4,.4,.5,"rope")

L5=x # pas de taches : elles prendraient l'os courant

open(__file__.replace(".py",".out.luau"),"w",encoding="utf-8",newline="\n").write("-- Célestes (art/creatures/celestial_creatures.py) : petites ailes blanches sur la tête, auréole dorée, cristaux turquoise ; matières de leur zone.\n\n"+"\n".join(c.out() for c in(L5,)))
open(__file__.replace(".py",".bones.luau"),"w",encoding="utf-8",newline="\n").write("\n\n".join(bones_lua(c,l) for c,l in((L5,"Aiglastre"),))+"\n")
