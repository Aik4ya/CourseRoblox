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
        assert len(cs)<=240,(x.n,name,len(cs)//3,"blocs : trop pour un appel Luau (255 registres)")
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

# Carpastre (zone 6) : carpe koï céleste qui a remonté la cascade et devient dragon ; écailles de nacre à taches
# d'émeraude et de turquoise, nageoires-voiles de cristal, barbillons d'or, perle sous le menton, anneau d'eau ----------
PAL.update({k:(h(v),t) for k,v,t in(
 ("em6","22a45c","émeraude"),("emd6","147a4c","émeraude sombre"),("eml6","56cc72","émeraude clair"),("cry6","52c8e6","cristal"),("cryl6","b4f2fc","cristal clair"),
 ("cy6","28dcff","lueur cyan"),("wat6","28b4d2","eau"),("watl6","64d2e6","eau claire"),("foam6","e4faff","écume"),("cloud","f4f8ff","nuage"),
 ("bark6","7a5a46","écorce"),("pearl","f6f2ea","nacre"),("pearl2","dcd6cc","nacre ombrée"),("rock6","82948e","roche"),("rockd6","62746e","roche sombre"),("moss6","4cae4e","mousse"),("mossl6","7cd060","mousse claire"),
 ("fur6","eef6f0","pelage clair"),("fur26","c4dcd4","pelage ombré"),("pink6","f48cc0","rose"),("yel6","f8d850","jaune"))})
GLOW|={"cy6"}
x=Rig("SkyKoi"); a,m=x.a,x.m
CY=(30.4,29,27.6,26.6,26.2,26.6,27.8,29.6,32); HH=(7.6,7.4,7,6.4,5.8,5,4.2,3.6,3); WW=(6.8,6.6,6.2,5.6,5,4.4,3.8,3.2,2.6)
SL=[(-18+5*k,CY[k],HH[k],WW[k]) for k in range(9)]
# taches de koï continues d'une tranche à l'autre : (couleur, largeur sur le dessus, décalage, côté qui descend : -1, 1, 0 = les deux)
PATCH={0:("em6",.7,-.35,-1),1:("em6",.9,-.2,-1),2:("em6",.55,-.4,-1),4:("tq",.85,.1,0),5:("tq",1,0,0),6:("tq",.6,.25,1),8:("em6",1,0,0)}
BONE=("Body","Body","Seg1","Seg1","Seg2","Seg2","Seg3","Seg3","Seg4")
for k,(z0,cy,hh,ww) in enumerate(SL):
    if k==0: x.bone("Body",None,0,cy,-13); x.c("corps de nacre en S, grandes taches de koï émeraude et turquoise, écailles scintillantes")
    elif BONE[k]!=BONE[k-1]: x.bone(BONE[k],BONE[k-2],0,cy,z0)
    a(-ww,cy-hh,z0,2*ww,2*hh,5.4,"pearl"); a(-ww-.6,cy-hh+1,z0+.3,2*ww+1.2,2*hh-2,4.8,"pearl")
    a(-ww+1,cy+hh,z0+.3,2*ww-2,.8,4.8,"pearl"); a(-ww+1,cy-hh-.8,z0+.3,2*ww-2,.8,4.8,"pearl2")
    if k in PATCH:
        c,rw,off,side=PATCH[k]; pw=min(2*ww-1,2*ww*rw); px=max(-ww+.5,min(ww-.5-pw,off*ww-pw/2))
        a(px,cy+hh+.5,z0,pw,.7,5.4,c)
        for sd in ((-1,1) if side==0 else (side,)):
            a(ww+.6 if sd>0 else -ww-1.3,cy-hh*.15,z0,.7,hh*1.1,5.4,c)
        if k%2==0: m(ww+1.3,cy+hh*.3,z0+2,.4,1,1.2,"cryl6")
x.c("ligne d'écailles d'or le long des flancs")
for k,(z0,cy,hh,ww) in enumerate(SL[:8]):
    x.use(BONE[k]); m(ww+.7,cy-hh*.35,z0+.8,.5,1,1.6,"gold"); m(ww+.7,cy-hh*.35-.4,z0+3.2,.5,1,1.6,"gold")
x.use("Body"); x.c("médaillon de cristal turquoise au poitrail")
a(-2.4,23.4,-18.9,4.8,4.8,.8,"rock6"); a(-1.6,24.2,-19.4,3.2,3.2,.6,"tq"); a(-.8,25,-19.8,1.6,1.6,.5,"tql")
x.c("crête dorsale : lames de cristal reliées par des voiles d'eau")
for k,(z0,cy,hh,ww) in enumerate(SL[:7]):
    x.use(BONE[k]); H=(7,7.6,8,7.4,6.6,5.6,4.6)[k]
    a(-.6,cy+hh+.8,z0+1,1.2,H,2,"cry6"); a(-.4,cy+hh+.8+H,z0+1.4,.8,1.4,1.2,"tql"); a(-.3,cy+hh+.8,z0+3,.6,H*.7,3,"watl6")
x.bone("Head","Body",0,32,-18); x.c("tête de nacre relevée, tache de koï sur le crâne, petite bouche ronde")
a(-6,26,-30,12,13,12,"pearl"); a(-6.6,27,-29,13.2,11,10,"pearl"); a(-5.4,39,-29.4,10.8,.7,10,"em6"); a(-4.4,37,-30.6,8.8,2.6,.7,"em6"); a(-2.6,36.4,-30.7,5.2,.8,.6,"em6"); a(-2,39.6,-27,4,.5,4,"eml6")
a(-4.4,26,-33,8.8,7,3,"pearl"); a(-3.6,33,-32,7.2,.8,2,"pearl2"); a(-1.8,27.8,-33.8,3.6,2.4,1,"pink6"); a(-1,28.4,-34.2,2,1.2,.6,"dark")
m(4.4,29.4,-30.4,1.4,1.2,.6,"pink6"); m(6.6,30,-25,.6,4,5,"em6"); m(6.8,31.4,-24,.5,1.4,2,"cryl6")
x.bone("*Eye","Head",3.4,35.4,-30); x.c("yeux à iris turquoise"); eye(m,1.6,33.6,-30,"em6")
x.bone("Jaw","Head",0,27,-31); x.c("lèvre du bas"); a(-1.8,25.8,-33.6,3.6,1.6,3.6,"pink6"); a(-2,25.2,-32.6,4,1,2.6,"pearl2")
x.bone("*Whisker","Head",3,28.6,-33.6); x.c("longs barbillons d'or, comme un dragon")
m(2.6,28.4,-34,4.4,.8,.8,"gold"); m(6.6,27.8,-33.8,3,.8,.8,"gold")
x.bone("*Whisker2","*Whisker",9.4,28,-33.4); m(9.4,27.4,-33.6,.8,.8,3,"gold"); m(9.4,26,-30.8,.8,1.8,.8,"gold"); m(9.4,24.4,-30.6,.8,1.8,.8,"gold"); m(9.3,23.4,-30.7,1,1,1,"tql")
x.bone("*Horn","Head",2.6,39.6,-25); x.c("petites cornes de cristal : la carpe devient dragon")
m(1.8,39.6,-26,2,3,2,"cry6"); m(2.4,42.4,-25,1.6,2.8,1.6,"cry6"); m(2.9,45,-24,1.2,1.4,1.2,"tql"); m(2,40.2,-26.3,.5,2.4,.5,"cryl6")
x.bone("Crest","Head",0,40,-19); x.c("crinière de petites voiles derrière la tête")
for q,(Z,H) in enumerate(((-21,4),(-19,5),(-17,4.4))): a(-.8,39.6,Z,1.6,H,1.6,("watl6","cryl6","watl6")[q]); a(-.5,39.6+H,Z+.3,1,1,1,"tql")
celestial_sign(x,"Head",7.2,33,-27,47.4)
x.bone("Pearl","Head",0,22,-31); x.c("perle de dragon qui flotte sous le menton")
a(-1.8,19.6,-33,3.6,3.6,3.6,"tq"); a(-1.2,20.2,-33.4,2.4,2.4,.6,"tql"); a(-.6,22.4,-33.6,.8,.8,.4,"white"); a(-2.2,21,-32.6,.6,.8,2.8,"gold"); a(1.6,21,-32.6,.6,.8,2.8,"gold")
x.c("nageoires pectorales : grands voiles de cristal")
x.bone("*PecFin","Body",7.4,25,-14); m(7.4,23.6,-16,5,1,6,"watl6"); m(7.6,24.4,-16.2,4,.6,1,"tq")
x.bone("*PecFin2","*PecFin",12.4,23.6,-13); m(12.2,22.6,-15,5,1,8,"cryl6"); m(16.8,21.8,-13.4,3.4,1,7,"watl6"); m(19.8,21.2,-12,1.6,1,4,"tql"); m(12.4,23.2,-15.2,8,.4,.8,"cry6"); m(12.4,23.2,-9,6,.4,.8,"cry6")
x.c("nageoires ventrales")
x.bone("*Fin2","Seg1",5,20.6,0); m(4.4,18.6,-2,4,1,4.6,"watl6"); m(7.6,17.6,-1,3,1,4,"cryl6"); m(10,17,0,1.4,1,2,"tql")
x.c("grande queue-voile qui remonte vers le ciel")
x.bone("TailFin","Seg4",0,33,27)
a(-1.2,33.0,26.6,2.4,6,5,"watl6"); a(-1,38.0,29.6,2,6,5,"cryl6"); a(-.9,43.0,32.6,1.8,5.4,4.6,"watl6"); a(-.8,47.8,35.4,1.6,4,3.6,"cryl6"); a(-.6,51.4,37.4,1.2,2.4,2.4,"tql")
a(-.4,35.0,27.6,.8,9,.8,"cry6"); a(-.4,41.4,31,.8,7,.8,"cry6"); a(-.4,47.4,34.6,.8,4,.8,"cry6")
x.bone("TailFin2","Seg4",0,30.4,27)
a(-1.2,25.4,26.8,2.4,5,5,"watl6"); a(-1,22.0,30,2,5,5,"cryl6"); a(-.9,19.4,33.6,1.8,4,4,"watl6"); a(-.6,18.6,37.2,1.2,2,2.4,"tql"); a(-.4,23.0,28,.8,6,.8,"cry6")
L6=x

# Bouquetastre (zone 7) : bouquetin des cimes enneigées ; énormes cornes en spirale de glace, toison de neige et de
# nuages, barbe de stalactites, sabots sur de petits nuages ------------------------------------------------------------
PAL.update({k:(h(v),t) for k,v,t in(
 ("ibx","e8dcc8","pelage crème"),("ibx2","b49a7c","pelage brun"),("ibx3","8a7058","pelage brun sombre"),("snow","f4f8ff","neige"),("snow2","d6e4f4","neige ombrée"),
 ("ice7","a8dcf4","glace"),("icew","eef8ff","glace claire"),("nb","26346e","bleu nuit"),("cloud7","f8fbff","nuage"))})
import math
x=Rig("SkyIbex"); a,m=x.a,x.m
x.bone("Body",None,0,29,0); x.c("corps trapu crème, selle brune, toison de neige sur le dos")
a(-8.4,21,-13,16.8,15,26,"ibx"); a(-7.8,20,-15.4,15.6,14.6,5,"ibx"); a(-7.8,22,12,15.6,12,4,"ibx"); a(-6.8,23,15.6,13.6,8,1.4,"ibx2")
a(-7.2,19.8,-11,14.4,1.4,22,"snow2"); m(8.2,27,-10,.8,8,20,"ibx2"); a(-8,35.6,-11,16,1.2,23,"ibx2")
x.c("toison de neige et de nuages")
for X,Z,w,hh in((-6,-10,5.4,2.6),(1,-9,6,3),(-3,-2,6.4,2.8),(3.4,2,5.6,2.4),(-5.4,6,5,2.2),(.6,9,5.4,2.6)): a(X,36.4,Z,w,hh,w*.9,"snow"); a(X+.6,36.4+hh,Z+.6,w-1.2,.8,w*.9-1.2,"cloud7")
m(8.4,30,-13,1.4,3,6,"snow"); m(8.4,29,8,1.2,2.6,5,"snow")
x.c("cristaux turquoise sur les épaules"); m(6.4,38.6,-12,1.8,3.8,1.8,"tq"); m(6.7,42.2,-11.7,1.2,1.2,1.2,"tql"); m(7.4,38.4,-7.6,1.2,2.4,1.2,"tq")
x.c("médaillon de cristal turquoise sur le poitrail"); a(-2.8,27,-16.4,5.6,5.6,.8,"ice7"); a(-2,27.8,-16.9,4,4,.6,"tq"); a(-1,28.8,-17.3,2,2,.5,"tql")
x.bone("Neck","Body",0,35,-14); x.c("cou épais, collier de nuages")
a(-5,31,-21,10,11,9,"ibx"); a(-4,30,-21.6,8,9,1.6,"ibx2"); a(-6,38.6,-21.4,12,2.6,10,"cloud7"); a(-5.2,41,-20.6,10.4,1,8.4,"snow")
x.bone("Head","Neck",0,45,-22); x.c("tête, museau court, front brun")
a(-5.8,41,-30,11.6,11,10,"ibx"); a(-5.2,51.6,-29,10.4,1.4,8,"ibx2"); a(-6,42,-28,12,3,6,"ibx")
a(-4.2,40.4,-34,8.4,6.4,4.4,"ibx"); a(-3.2,40.6,-35.6,6.4,4.8,1.8,"snow2"); a(-3,46.4,-34,6,1.2,4.6,"ibx2")
a(-1.8,43.6,-36,3.6,1.6,.7,"dark"); m(.3,44.4,-36.2,.6,.6,.3,"white"); a(-2,41.6,-35.8,4,.5,.4,"dark"); m(4.2,42,-30.4,1.4,1.2,.6,"pink6")
x.bone("*Eye","Head",3.2,48.2,-30); x.c("yeux à iris turquoise"); eye(m,1.4,46.4,-30,"ibx3")
x.bone("*Ear","Head",6,49,-25); x.c("oreilles"); m(5.8,48,-26,3.4,1.6,2.6,"ibx"); m(8.8,47.6,-25.8,1.4,1.2,2,"ibx2")
x.bone("Jaw","Head",0,41,-30); x.c("mâchoire"); a(-3.6,38.6,-34.8,7.2,1.8,5.6,"snow2")
x.bone("Beard","Jaw",0,38.6,-32); x.c("barbe de neige et de stalactites")
a(-2,34.6,-33.6,4,4,3,"snow"); a(-1.4,32,-33.2,2.8,2.6,2.2,"snow2")
for X,H in((-1.6,3.4),(-.4,5),(.8,4)): a(X,32-H,-33,.8,H,.8,"ice7"); a(X+.15,32-H-.8,-32.85,.5,.8,.5,"tql")
x.c("énormes cornes en spirale de glace qui balaient vers l'arrière")
N=20
for half,name,par in((0,"*Horn","Head"),(1,"*Horn2","*Horn")):
    for i in range(N//2):
        k=half*N//2+i; t=k/(N-1)
        X=2.8+8*t; Y=51+13*math.sin(math.pi*t*.92); Z=-26+20*t; sz=4.6-3*t
        if i==0: x.bone(name,par,X,Y,Z)
        m(X-sz/2,Y-sz/2,Z-sz/2,sz,sz,sz*1.3,"ice7" if k%4<2 else "icew")
        if k%2==0: m(X-sz/2-.15,Y-sz/2+sz*.55,Z-sz/2+.2,sz+.3,sz*.28,.5,"tq" if k%6==0 else "icew")
m(10.3,53.4,-6,1.2,1.2,1.2,"tql"); m(10.6,52.4,-5,.6,.6,.6,"white")
celestial_sign(x,"Head",5.8,47,-28,67)
x.c("pattes trapues, sabots sombres sur des nuages")
x.c("écharpe d'aurore boréale qui flotte derrière le cou")
PAL.update({k:(h(v),t) for k,v,t in(("aug","2ed886","aurore verte"),("auv","8a52e8","aurore violette"),("aup","e65cc4","aurore rose"),("augl","8cffc8","lueur d'aurore"))})
GLOW|={"augl"}
x.bone("Scarf","Neck",0,42,-16); a(-6.2,41.6,-22.2,12.4,1.8,1.4,"aug"); m(5.2,41.6,-22.2,1.4,1.8,10.4,"aug"); a(-6.2,41.6,-13.2,12.4,1.8,1.4,"aug"); a(-5.8,43.4,-22,11.6,.5,1,"augl")
x.bone("Scarf2","Scarf",0,42,-12); a(-3.4,41.6,-12,6.8,1.6,6,"aug"); a(-3.6,41.8,-6,7.2,1.4,6,"auv"); a(-3.2,42.4,0,6.4,1.2,5,"aup"); a(-.4,43.2,-10,.8,.4,14,"augl")
x.bone("Scarf3","Scarf2",0,42.6,5); a(-2.8,42.6,5,5.6,1.2,5,"auv"); a(-2.2,43.2,10,4.4,1,4,"aup"); a(-.4,43.8,14,.8,.8,.8,"augl")
x.use("Body"); x.c("franges de neige sous le ventre")
for X,Z in((-6,-12),(-2,-9),(2,-12),(5.2,-8),(-5,-1),(-1,2),(3.4,0),(-4.4,8),(1,10)): a(X,18.6,Z,2.8,1.8,2.8,"snow"); a(X+.6,17.8,Z+.6,1.6,.8,1.6,"snow2")
x.bone("*Arm","Body",5.2,26,-9); m(3,15,-11.6,4.6,11,4.8,"ibx2"); m(2.8,22,-11.8,5,3,5.2,"ibx")
x.bone("*Forearm","*Arm",5.2,15,-9); m(3.4,4.4,-11,3.6,10.6,3.6,"ibx3"); m(3.2,12,-11.2,4,1.4,4,"snow")
x.bone("*Hoof","*Forearm",5.2,4.4,-9); m(3.1,0,-11.6,4.2,3.2,4.6,"nb"); m(2.2,2.8,-12.2,6,1.8,5.8,"cloud7"); m(7,3.2,-11,1.6,1.4,1.8,"cloud7"); m(1.6,3.4,-9.8,1.4,1.2,1.4,"cloud7")
x.bone("*Thigh","Body",5.2,27,8); m(2.6,15,4,5.2,12,8.6,"ibx2"); m(2.4,22,3.8,5.6,3,9,"ibx")
x.bone("*Shin","*Thigh",5.2,15,9.6); m(3.4,4.4,8.4,3.6,10.6,3.6,"ibx3"); m(3.2,12,8.2,4,1.4,4,"snow")
x.bone("*HindHoof","*Shin",5.2,4.4,10.2); m(3.1,0,8,4.2,3.2,4.6,"nb"); m(2.2,2.8,7.4,6,1.8,5.8,"cloud7"); m(7,3.2,8.6,1.6,1.4,1.8,"cloud7"); m(1.6,3.4,10.6,1.4,1.2,1.4,"cloud7")
x.bone("Tail","Body",0,33,16); x.c("petite queue de neige"); a(-2,30.6,16.6,4,4.4,2.6,"ibx3"); a(-1.6,33.6,17.4,3.2,2,2.4,"snow")
L7=x

# Médusastre (zone 8) : méduse du palais de glace ; cloche de glace givrée, horloge dorée sur le front, couronne de
# cristaux, tentacules de stalactites et rubans de magie du temps --------------------------------------------------
PAL.update({k:(h(v),t) for k,v,t in(
 ("ice8","8fd0f0","glace"),("icel8","d6f2ff","glace claire"),("iced8","3f86c8","glace sombre"),("cyan8","5fe6f4","cristal lumineux"),
 ("deep8","1e3a7a","bleu profond"),("royal8","2f5aa8","bleu royal"),("marble8","f4f7fc","marbre"),("gold8","ffc42e","or"),
 ("tv8","9a5cf0","magie du temps"),("tvl8","c9a6ff","sable du temps"))})
GLOW|={"cyan8","tvl8"}
x=Rig("SkyJelly"); a,m=x.a,x.m
x.bone("Body",None,0,38,0); x.c("cloche de glace givrée en dôme, bandes claires, filigrane d'or")
BELL=((30,4,22,"ice8"),(34,4,21,"icel8"),(38,3,19,"ice8"),(41,3,16,"icel8"),(44,2,12,"ice8"),(46,2,7,"icel8"))
for y0,hh,w,c in BELL: a(-w/2,y0,-w/2,w,hh,w,c)
a(-9.6,37.6,-9.6,19.2,.6,19.2,"gold8"); a(-11.2,30.6,-11.2,22.4,.6,22.4,"royal8")
for s_ in(-1,1):
    for t in(-6,0,6): a(t-.4,34.2,s_*10.5-.4,.8,3.6,.8,"iced8"); a(s_*10.5-.4,34.2,t-.4,.8,3.6,.8,"iced8")
x.c("bord festonné")
for k in range(12):
    ang=k/12*2*math.pi; X,Z=math.cos(ang)*10.4,math.sin(ang)*10.4
    a(X-1.1,28.4,Z-1.1,2.2,1.8,2.2,("icel8","royal8")[k%2])
x.bone("*Eye","Body",3.4,35,-11); x.c("yeux à iris turquoise"); eye(m,1.6,33,-11,"deep8")
x.use("Body"); x.c("sourire et joues"); a(-1.2,31.4,-11.3,2.4,.5,.4,"dark"); m(4.6,31.6,-11.2,1.4,1,.5,"pink6")
x.bone("Clock","Body",0,42,-10); x.c("horloge dorée sur le front de la cloche")
a(-3.4,38.8,-10.6,6.8,6.8,2.8,"marble8"); a(-2.6,38.2,-10.6,5.2,8,2.8,"marble8"); a(-4,39.4,-10.6,8,5.6,2.8,"marble8")
a(-3.4,45.6,-10.8,6.8,.6,.6,"gold8"); a(-3.4,38.6,-10.8,6.8,.6,.6,"gold8"); a(-4,39.2,-10.8,.6,5.8,.6,"gold8"); a(3.4,39.2,-10.8,.6,5.8,.6,"gold8")
for X,Y in((-.3,44.4),(-.3,39.6),(-3,42),(2.4,42)): a(X,Y,-10.9,.6,.6,.4,"deep8")
x.bone("Hand","Clock",0,42.2,-11); x.c("grande aiguille"); a(-.25,42,-11.2,.5,3,.4,"gold8")
x.bone("Hand2","Clock",0,42.2,-11); x.c("petite aiguille"); a(-.1,41.95,-11.3,2,.5,.4,"deep8"); a(-.45,41.75,-11.5,.9,.9,.4,"gold8")
x.bone("Crown","Body",0,48,0); x.c("couronne d'or et de cristaux")
a(-4,48,-4,8,1.4,8,"gold8")
for X,Z in((-3.4,-3.4),(2.6,-3.4),(-3.4,2.6),(2.6,2.6)): a(X,49.4,Z,.8,2,.8,"gold8"); a(X-.1,51.4,Z-.1,1,1,1,"cyan8")
a(-1.2,49.4,-1.2,2.4,4,2.4,"cyan8"); a(-.8,53.4,-.8,1.6,1.6,1.6,"icel8"); a(-1.6,49.4,-4.4,3.2,1.6,.6,"tv8")
celestial_sign(x,"Body",9.8,38.6,-4,56)
x.c("tentacules de stalactites")
for k in range(8):
    ang=(k+.5)/8*2*math.pi; X,Z=math.cos(ang)*8.4,math.sin(ang)*8.4
    dx,dz=math.cos(ang+1.2)*.7,math.sin(ang+1.2)*.7 # ondulation
    x.bone(f"Tent{k+1}","Body",X,29,Z); a(X-.8,24,Z-.8,1.6,4.6,1.6,"icel8"); a(X+dx-.7,19.6,Z+dz-.7,1.4,4.6,1.4,"ice8"); a(X-.6,15.4,Z-.6,1.2,4.4,1.2,"icel8"); a(X-.9,23.4,Z-.9,1.8,.6,1.8,"royal8")
    x.bone(f"Tent{k+1}b",f"Tent{k+1}",X,15.4,Z); a(X-dx-.5,11,Z-dz-.5,1,4.6,1,"ice8"); a(X-.45,6.8,Z-.45,.9,4.4,.9,"icel8"); a(X-dx-.55,5.2,Z-dz-.55,1.1,1.6,1.1,"cyan8")
x.use("Body"); x.c("rideau de petits voiles sous le bord, glaçons")
for k in range(16):
    ang=(k+.25)/16*2*math.pi; X,Z=math.cos(ang)*9.6,math.sin(ang)*9.6
    L=3.6 if k%2 else 5
    a(X-.9,28.6-L,Z-.9,1.8,L,1.8,("royal8","icel8")[k%2]); a(X-.5,28.6-L-.8,Z-.5,1,.8,1,"cyan8" if k%4==0 else "icel8")
x.c("points lumineux sur le dôme")
for X,Y,Z in((-7,40,-8.2),(6.4,42.4,-7.2),(-5.2,44.6,-5.2),(8.2,39.6,4),(-8.2,40.2,3),(4,45.2,5.2),(-3,46.8,3),(0,39.8,9.6)):
    a(X-.4,Y,Z-.4,.8,.8,.8,"cyan8")
x.c("rubans de magie du temps, au centre")
x.bone("Ribbon","Body",0,30,0); a(-3,19,-.4,6,11,.8,"deep8"); a(-.4,19,-3,.8,11,6,"tv8"); a(-2.2,24,-2.2,4.4,.6,4.4,"gold8")
x.bone("Ribbon2","Ribbon",0,19,0); a(-2.2,10,-.35,4.4,9,.7,"royal8"); a(-.35,10,-2.2,.7,9,4.4,"tv8"); a(-.7,8.4,-.7,1.4,1.6,1.4,"tvl8")
for Y in(12,15,18): a(-.4,Y,-3.4,.8,.8,.8,"tvl8")
L8=x

# Papillastre (zone 9) : grand papillon des ruines ; ailes en mosaïque de fresque antique (bord de bronze vert-de-gris,
# frise ocre, tesselles de tuile et de pierre claire, ocelle de cristal turquoise), corps de bronze, mousse et fleurs --
PAL.update({k:(h(v),t) for k,v,t in(
 ("stone9","c8bea8","pierre ancienne"),("stonel9","e4dcc8","pierre claire"),("stoned9","7d7364","joint de pierre"),
 ("ochre9","d0913c","frise ocre"),("ochrel9","e8b45c","ocre clair"),("terra9","b8643a","tuile"),("terral9","d27a4a","tuile claire"),
 ("patina9","6fae98","bronze vert-de-gris"),("patinad9","4e8a76","bronze sombre"),("bronze9","a8743a","bronze"),
 ("moss9","6e9a3c","mousse"),("mossl9","94bc54","herbe"),("flower9","f2d25a","fleur"),("glow9","ffd24a","or des ruines"))})
GLOW|={"glow9"}
x=Rig("SkyMoth"); a,m=x.a,x.m
x.bone("Body",None,0,30,0); x.c("thorax de bronze, mousse et fleurs sur le dos")
a(-3.6,26,-4,7.2,8,8,"patina9"); a(-3,33.6,-3.4,6,1.2,6.8,"moss9"); a(-2.2,34.6,-2.6,4.4,.8,5,"mossl9")
for X,Z in((-2.4,-2.6),(1.2,-.6),(-1.6,1.6)): a(X,35.2,Z,1.2,1,1.2,"flower9"); a(X+.3,36.2,Z+.3,.6,.6,.6,"white")
a(-4,25.4,-4.4,8,1,8.8,"bronze9")
x.c("cristaux turquoise sur le thorax"); a(-.9,35,.6,1.8,3.6,1.8,"tq"); a(-.5,38.6,1,1,1,1,"tql"); m(2.2,34.4,1.6,1.2,2.2,1.2,"tq")
x.bone("Abdomen","Body",0,29,4); x.c("abdomen annelé de bronze")
for k,(w,c) in enumerate(((6,"patina9"),(5.6,"bronze9"),(5.2,"patina9"),(4.6,"bronze9"))): a(-w/2,29-w/2,4+k*2.6,w,w,2.4,c)
x.bone("Abdomen2","Abdomen",0,28.6,14.4)
for k,(w,c) in enumerate(((4,"patina9"),(3.2,"bronze9"),(2.2,"patinad9"))): a(-w/2,28.6-w/2,14.4+k*2.4,w,w,2.2,c)
a(-.6,28.2,21.6,1.2,1.2,1.2,"glow9")
x.bone("Head","Body",0,31,-4); x.c("tête ronde de pierre claire, calotte de bronze")
a(-6.5,26,-11.4,13,11,7.4,"stonel9"); a(-7,36.6,-11.6,14,1.8,8,"patina9"); a(-4.6,38.4,-10.4,9.2,1,5,"patinad9")
x.c("diadème de fronton doré, gemme turquoise")
a(-5,38.4,-12,10,1.2,1,"bronze9"); a(-3.6,39.6,-12,7.2,1.2,1,"ochre9"); a(-2.2,40.8,-12,4.4,1.2,1,"bronze9"); a(-1,40,-12.3,2,2,.6,"tq")
a(-1.4,27.6,-11.8,2.8,.5,.4,"dark"); m(4.4,28.2,-11.7,1.6,1.1,.5,"pink6")
x.bone("*Eye","Head",3,32,-11.4); x.c("yeux à iris turquoise"); eye(m,1.2,30.4,-11.4,"patinad9")
x.bone("*Antenna","Head",1.6,39.4,-9); x.c("antennes en volutes de bronze")
m(1.4,39.4,-9.4,.8,3.6,.8,"bronze9"); m(1.8,42.6,-10.2,.8,3,.8,"bronze9")
x.bone("*Antenna2","*Antenna",2.6,45.2,-11)
m(2.4,45.2,-11.4,.8,2.4,.8,"bronze9"); m(3,47.2,-12.2,2,.8,.8,"bronze9"); m(4.6,46,-12.2,.8,1.6,.8,"bronze9"); m(3.4,45.2,-12.2,1.6,.8,.8,"glow9")
celestial_sign(x,"Head",6.5,30.6,-9.4,51)
x.c("pattes de bronze")
for n,(z,ln) in enumerate(((-2.6,5),(0,5.6),(2.6,5)),1):
    x.bone(f"*Leg{n}","Body",3,26,z); m(3,23,z-.4,.8,3.4,.8,"bronze9"); m(3.6,26-ln,z-.4,.8,ln-3.2,.8,"patinad9")
def mosaic(bin_,btip,rows,y0,dy,split,eye_rc):
    """Aile en mosaïque en V : rows = (début, fin) de chaque rangée ; motif de carrés emboîtés (emblème des ruines)
    autour de l'ocelle, joints de pierre sombre (une plaque par rangée et par os)."""
    n=len(rows)
    for r,(lo,outer) in enumerate(rows):
        y=y0+dy*r; yb=min(y,y+dy) if dy<0 else y
        cols=max(1,round((outer-lo)/3)); z=-.6
        end=lo+cols*3
        for a0,b0,bn in((lo,min(end,split),bin_),(max(lo,split),end,btip)):
            if b0>a0: x.use(bn); m(a0,yb,z+.3,b0-a0,3,.6,"stoned9")
        for c in range(cols):
            X=lo+c*3; x.use(bin_ if X+1.5<split else btip)
            last=c==cols-1 or r==n-1
            d=max(abs(r-eye_rc[0]),abs(c-eye_rc[1]))
            if last: col="patina9"
            elif d==0: col="tq"
            elif d==1: col="glow9"
            elif d==2: col="terra9"
            elif d==3: col="ochrel9"
            elif d==4: col=("ochre9","terral9")[(r+c)%2]
            else: col="stone9"
            m(X+.1,yb+.1,z,2.8,2.8,1.2,col)
            if last and (r+c)%2==0: m(X+.8,yb+.8,z-.4,1.4,1.4,.4,"glow9")
x.bone("*Wing","Body",3,30,0); x.bone("*WingTip","*Wing",17,42,0)
x.c("ailes avant en mosaïque de fresque")
mosaic("*Wing","*WingTip",((3,15),(3,19),(3,23),(3,26),(3,29),(4,31),(5,33),(7,33),(10,31),(14,27)),27,3,17,(5,4))
x.bone("*HindWing","Body",3,25,0); x.bone("*HindTip","*HindWing",12,12,0)
x.c("ailes arrière en mosaïque"); mosaic("*HindWing","*HindTip",((3,21),(3,22),(3,21),(3,19),(4,17),(5,14)),24,-3,12,(2,2))
x.c("longues queues d'hirondelle, gemmes d'or au bout")
for k,(X,Y) in enumerate(((11,5),(12,2),(13,-1),(14,-4))):
    m(X,Y,-.6,2.6,3,1.2,("patina9","ochre9")[k%2])
m(14.2,-6.4,-.6,2.2,2.2,1.2,"glow9"); m(14.7,-7.6,-.7,1.2,1.2,1.4,"tql")
x.use("Body"); x.c("collerette duveteuse de pierre claire")
for X,Z,w in((-4.6,-5.2,9.2),(-5.2,-3.6,10.4),(-4.8,-1.6,9.6)): a(X,29+abs(X)*.2,Z,w,4.4-abs(Z)*.4,1.8,"stonel9")
m(6.2,25.4,-4.6,2.4,6,3.6,"stonel9"); m(7.2,26.4,-3.8,1.4,4,2.2,"white")
x.bone("Ruins","Body",0,4,0); x.c("fragments de ruines en orbite sous lui")
for k in range(4):
    ang=k/4*2*math.pi+.4; X,Z=math.cos(ang)*19,math.sin(ang)*19
    if k%2==0: a(X-1.6,0.0,Z-1.6,3.2,5,3.2,"stone9"); a(X-2,5.0,Z-2,4,1,4,"stonel9"); a(X-1.8,-1.0,Z-1.8,3.6,1,3.6,"stone9"); a(X-1.2,6.0,Z-1.2,2.4,.8,2.4,"moss9"); a(X-.4,6.8,Z-.4,.8,.8,.8,"flower9")
    else: a(X-2.4,2.0,Z-1.2,4.8,2.4,2.4,"terra9"); a(X-2.4,4.4,Z-1.2,4.8,.6,2.4,"ochre9"); a(X-.6,1.2,Z-.6,1.2,.8,1.2,"glow9")
L9=x

# Paresseux-idole (zone 10) : grand paresseux suspendu à une poutre de temple flottante, masque d'idole en or et jade,
# fourrure moussue fleurie, longues griffes de jade, grand soleil sculpté derrière lui, lianes fleuries -----------------
PAL.update({k:(h(v),t) for k,v,t in(
 ("leaf10","3fae3a","feuille"),("leafl10","7fd64a","feuille claire"),("leafd10","1f7a3a","feuille sombre"),
 ("red10","e8402e","fleur rouge"),("orange10","f28a2a","fleur orange"),("yellow10","ffd23a","fleur jaune"),
 ("stone10","a9a58c","pierre de temple"),("stonel10","c9c4a6","pierre claire"),("stones10","8c8a72","pierre ombrée"),
 ("jade10","3fbf8f","jade"),("jadel10","7ee0b4","jade clair"),("jaded10","2a8c68","jade sombre"),("gold10","ffc42e","or"),("goldd10","d89a1a","or ombré"),
 ("sloth10","9c7a58","pelage de paresseux"),("slothl10","e2d0aa","visage crème"),("slothd10","5a4030","taches sombres"),("moss10","5a8a3a","mousse"))})
x=Rig("SkySloth"); a,m=x.a,x.m
x.bone("Body",None,0,40,0); x.c("poutre de temple flottante, chapiteaux d'or, incrustations de jade")
a(-22,48,-2.6,44,4,5.2,"stone10"); a(-22,52,-2.6,44,.8,5.2,"gold10"); a(-22,47.4,-2.6,44,.6,5.2,"goldd10")
for X in(-18,-11,-4,3,10,17): a(X-.2,49,-2.9,2.4,2,.4,"jade10"); a(X+.5,49.6,-3.1,1,.8,.3,"jadel10")
for sx in(-1,1):
    X=sx*24-3; a(X,46,-3.4,6,8,6.8,"gold10"); a(X+.6,45,-2.8,4.8,1,5.6,"goldd10"); a(X+.6,54,-2.8,4.8,1,5.6,"goldd10")
    a(X+1.6,48.6,-3.7,2.8,2.8,.4,"jade10"); a(X+1.9,55,-.8,2.2,4.4,2.2,"tq"); a(X+2.4,59.4,-.3,1.2,1.2,1.2,"tql")
x.c("feuillage et fleurs sur la poutre")
for X,Z,c in((-19,-1,"leaf10"),(-13,0,"leafl10"),(-6,-1.4,"leaf10"),(5,.2,"leafd10"),(12,-1,"leaf10"),(18,0,"leafl10")):
    a(X,52.8,Z-1.6,4.4,1.8,4.4,c); a(X+1,54.4,Z-1,2.4,1,2.6,"leafl10")
for X,c in((-16,"red10"),(-3,"yellow10"),(8,"orange10"),(15,"red10")): a(X,54.2,-2.4,1.4,1.4,1.4,c); a(X+.4,55.4,-2,.6,.6,.6,"yellow10")
x.bone("Sun","Body",0,30,7.6); x.c("grand soleil de temple sculpté derrière lui")
def disk(r,z,dz,c,step=2):
    y=-r
    while y<r:
        yc=y+step/2; w=2*math.sqrt(max(0,r*r-yc*yc))
        if w>1: a(-w/2,30+y,z,w,step,dz,c)
        y+=step
disk(22,8.4,1,"goldd10"); disk(20,7.8,1,"gold10")
x.bone("SunCore","Sun",0,30,7.6) # un os ne doit pas dépasser ~80 blocs (limite de 255 registres de Luau)
disk(16.4,7.4,1,"stonel10"); disk(13.4,7,1,"gold10"); disk(10,6.7,1,"jade10"); disk(6,6.4,1,"jadel10",1)
x.bone("SunRays","Sun",0,30,7.6)
for k in range(12):
    ang=k/12*2*math.pi; cx,cy=math.cos(ang),math.sin(ang)
    a(cx*23.6-1.8,30+cy*23.6-1.8,8.4,3.6,3.6,1,"gold10"); a(cx*26.6-1,30+cy*26.6-1,8.4,2,2,1,"goldd10")
x.use("SunCore")
for k in range(8):
    ang=(k+.5)/8*2*math.pi; a(math.cos(ang)*18.2-.8,30+math.sin(ang)*18.2-.8,7.2,1.6,1.6,.6,"jaded10")
x.bone("Sloth","Body",0,48,-1); x.c("corps de paresseux suspendu, ventre clair, mousse et fleurs sur le dos")
a(-7,22,-5,14,18,11,"sloth10"); a(-5,24,-5.6,10,13,1,"slothl10"); a(-7.4,26,-4,14.8,12,9,"sloth10")
a(-6,39,-3,12,2,8,"moss10"); a(-7.6,33,2,15.2,6,4,"moss10"); a(-5,30,5.6,10,6,1.2,"moss10")
for X,Y,Z,c in((-4,41,-1,"red10"),(2,41,1,"yellow10"),(-6.8,37,4,"orange10"),(5.6,35,4.4,"red10"),(0,33,6.6,"yellow10")):
    a(X,Y,Z,1.4,1.4,1.4,c); a(X+.4,Y+1.2,Z+.4,.6,.6,.6,"white")
x.c("cristaux turquoise dans la mousse"); m(3.6,40.6,1.6,1.4,3,1.4,"tq"); a(-.7,40.8,2.4,1.4,4,1.4,"tq"); a(-.4,44.6,2.7,.8,.8,.8,"tql")
x.bone("Tail","Sloth",0,24,6); a(-1.8,22,5.6,3.6,3.6,2.4,"sloth10"); a(-1.2,22.6,7.6,2.4,2.4,1,"moss10")
x.bone("Head","Sloth",0,32,-6); x.c("grosse tête ronde, visage crème")
a(-7.4,26.6,-12,14.8,12.4,8.4,"sloth10"); a(-6.2,27.4,-12.3,12.4,9.6,.6,"slothl10")
for sx in(-1,1): a(-1.6+sx*3.6-1.4,29.4,-12.5,4.4,4.6,.4,"slothd10") # taches sombres des yeux, qui tombent
a(-1.4,30.4,-12.8,2.8,1.6,.8,"dark"); a(-1.6,28.4,-12.6,3.2,.5,.4,"dark"); m(4.8,28.6,-12.5,1.6,1.1,.5,"pink6")
x.c("masque d'idole en or et jade")
a(-8,38.6,-12.8,16,2,1.4,"gold10"); a(-8,26.2,-12.8,16,1.2,1.4,"gold10"); m(6.8,27.4,-12.8,1.2,11.2,1.4,"gold10")
a(-5.4,40.6,-12.6,10.8,1.6,1.2,"goldd10"); a(-3.6,42.2,-12.4,7.2,1.6,1,"gold10"); a(-1.8,43.8,-12.2,3.6,1.2,.8,"goldd10")
a(-1.4,38.8,-13.4,2.8,2.8,.6,"jade10"); a(-.7,39.5,-13.8,1.4,1.4,.4,"jadel10")
m(7.6,30,-12.2,1.6,4,1.6,"jade10"); m(7.8,27.4,-12,1.2,2.6,1.2,"gold10"); m(7.9,26.2,-11.9,1,1.2,1,"jadel10")
x.bone("*Eye","Head",3,32,-12); x.c("yeux à iris turquoise"); eye(m,1.4,30.8,-12,"slothd10")
celestial_sign(x,"Head",8,31,-10,47)
x.c("bras qui s'accrochent à la poutre, longues griffes de jade")
x.bone("*Arm","Sloth",7,31,-1)
m(6.6,27,-3.4,4.6,10,4.8,"sloth10"); m(8.4,36,-3.6,4.6,12.6,5,"sloth10"); m(8.8,40,-4,3.8,4,1,"moss10")
m(8,48.4,-3.8,5.6,4.4,1.4,"slothd10"); m(8,52,-3.4,5.6,1.6,6.4,"slothd10")
for k in range(3): m(8.4+k*1.7,45-k*.3,-4.2,.9,3.8,.9,"jade10"); m(8.5+k*1.7,44-k*.3,-4.6,.7,1.2,.7,"jadel10")
x.c("jambes pendantes, pieds griffus")
x.bone("*Leg","Sloth",4.6,23,-1)
m(2.6,13.6,-3.4,4.6,10,5,"sloth10"); m(2.4,11,-4,5,2.8,5.8,"slothd10")
for k in range(3): m(2.8+k*1.6,9.2,-4.6,.9,2.2,.9,"jade10")
x.c("lianes fleuries qui pendent de la poutre")
for n,(X,L) in enumerate(((-19,16),(-14,11),(14,12),(19,17)),1):
    x.bone(f"Vine{n}","Body",X,47.4,0); a(X-.4,47.4-L/2,-.4,.8,L/2,.8,"leafd10"); a(X-1.4,47.4-L/2+2,-1.4,2.2,1.6,2.2,"leaf10")
    x.bone(f"Vine{n}b",f"Vine{n}",X,47.4-L/2,0); a(X-.4,47.4-L,-.4,.8,L/2,.8,"leafd10"); a(X+.2,47.4-L*.75,-1.2,2,1.4,2,"leafl10")
    a(X-.9,47.4-L-1.6,-.9,1.8,1.8,1.8,("red10","orange10","yellow10","red10")[n-1]); a(X-.4,47.4-L-2.4,-.4,.8,.8,.8,"yellow10")
SH={"Sloth","Tail","Head","*Eye","*HeadWing","Halo","*Leg"} # le corps pend plus bas que la poutre
for b in x.b:
    if b[8] in SH: b[1]=round(b[1]-6,2)
for bn in x.bones:
    if bn[0] in SH and bn[0]!="Sloth": bn[2][1]-=6
L10=x

open(__file__.replace(".py",".out.luau"),"w",encoding="utf-8",newline="\n").write("-- Célestes (art/creatures/celestial_creatures.py) : petites ailes blanches sur la tête, auréole dorée, cristaux turquoise ; matières de leur zone.\n\n"+"\n".join(c.out() for c in(L5,L6,L7,L8,L9,L10)))
open(__file__.replace(".py",".bones.luau"),"w",encoding="utf-8",newline="\n").write("\n\n".join(bones_lua(c,l) for c,l in((L5,"Aiglastre"),(L6,"Carpastre"),(L7,"Bouquetastre"),(L8,"Médusastre"),(L9,"Papillastre"),(L10,"Paresseastre")))+"\n")
