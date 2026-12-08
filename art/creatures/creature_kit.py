# Outils communs aux générateurs de créatures : blocs, miroir, taches de couleur, sortie au format CreatureProps.
# Chaque générateur remplit PAL (nom : couleur, libellé) et GLOW (couleurs lumineuses).
import random
PAL={}
GLOW=set()
class C:
    def __init__(s,name): s.n=name; s.b=[]; s.note=None
    def c(s,t): s.note=t
    def a(s,x,y,z,sx,sy,sz,c):
        s.b.append([x,y,z,sx,sy,sz,c,s.note]); s.note=None
    def m(s,x,y,z,sx,sy,sz,c):
        s.a(x,y,z,sx,sy,sz,c); s.a(-x-sx,y,z,sx,sy,sz,c)
    def speckle(s,n,colors,seed):
        r=random.Random(seed); base=list(s.b); s.c("taches"); k=0; t=0
        pool=[b for b in base if b[6] in colors and b[3]*b[4]*b[5]>25]
        while k<n and t<9000:
            t+=1; b=r.choice(pool); ax=r.choice([0,1,2,2]); sd=1 if ax==1 else r.choice([-1,1])
            if ax==2 and r.random()<.6: sd=-1
            o=[i for i in range(3) if i!=ax]; d=[0]*3; p=[0]*3
            ok=True
            for i in o:
                d[i]=r.choice([.8,1.2,1.8])
                if b[3+i]<d[i]+.4: ok=False;break
                p[i]=round(b[i]+.2+r.random()*(b[3+i]-d[i]-.4),2)
            if not ok: continue
            d[ax]=.34; f=b[ax]+(b[3+ax] if sd>0 else 0); p[ax]=round(f-.17,2)
            if p[1]<.1: continue
            q=[(p[i]-.15,p[i]+d[i]+.15) for i in range(3)]
            if any(x is not b and all(x[i]<q[i][1] and x[i]+x[3+i]>q[i][0] for i in range(3)) for x in s.b): continue
            s.a(*p,*d,b[6]+r.choice("-+")); k+=1
    def out(s):
        col=[];
        for b in s.b:
            if b[6] not in col: col.append(b[6])
        col.sort(key=lambda c:c[-1] in "+-")
        def rgb(c):
            if c[-1] in "+-":
                v,_=PAL[c[:-1]]; f=1.2 if c[-1]=="+" else .82
                return tuple(min(255,round(x*f)) for x in v),"nuance"
            return PAL[c]
        sz=[round(max(b[i]+b[3+i] for b in s.b)-(0 if i==1 else min(b[i] for b in s.b)),2) for i in range(3)]
        g=lambda v:("%.2f"%v).rstrip("0").rstrip(".").replace("-0","0") if abs(v)<.005 else ("%.2f"%v).rstrip("0").rstrip(".")
        o=[f"Props.{s.n} = {{",f'\tName = "{s.n}",',f"\tSize = Vector3.new({g(sz[0])}, {g(sz[1])}, {g(sz[2])}),","\tPalette = {"]
        for i,c in enumerate(col): v,t=rgb(c); o.append(f"\t\tColor3.fromRGB({v[0]}, {v[1]}, {v[2]}), -- {i+1} {t}")
        o+=["\t},","\tGlow = { "+", ".join(str(i+1) for i,c in enumerate(col) if c in GLOW)+" },","\tBoxes = {"]
        for b in s.b: o.append("\t\t"+", ".join(g(v) for v in b[:6])+f", {col.index(b[6])+1},"+(f" -- {b[7]}" if b[7] else ""))
        o+=["\t},","}",""]
        print("--",s.n,len(s.b),"blocs",sz)
        return "\n".join(o)
