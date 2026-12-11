import sim, sys
from sim import *
def build(f,fp=.25,fb=.12,smooth=None):
    g=[]
    for z in range(19):
        dt=TARGET_H[z+1]-TARGET_H[z]
        off=1 if TARGET_H[z+1]<=3 else 8
        g.append(dt*60*off*(10+5*z)*32*MULT[z])
    # lissage : jamais deux paliers trop différents
    for i in range(1,19): g[i]=max(g[i],g[i-1]*1.2)
    base=g[:]
    g=[x*f*(smooth[i] if smooth else 1) for i,x in enumerate(g)]
    for i in range(1,19): g[i]=max(g[i],g[i-1]*1.1)
    out=[]
    ext=g+[g[-1]*1.45**(i+1) for i in range(5)]
    for x in ext:
        w=[1.12**i for i in range(5)]; out+=[x*v/sum(w) for v in w]
    return dict(vit=out,pen=[nice(max(300,x*fp)) for x in base],bag=[nice(max(200,x*fb)) for x in base],luck=LUCK,gold=GOLD)
if __name__=="__main__":
    for bonus in (1.0,2.0):
        sim.BONUS=bonus; survive.cache_clear()
        print("BONUS",bonus)
        for sk,r in SKILLS.items():
            for d in (0,-10,-25): print("  ",sk,d//5,[round(survive(r,z,d)[0],2) for z in (0,2,4,6,9,12,15,19)])
        for f in (.25,.6):
            for sk,(row,ps) in report(build(f),48,5).items():
                print("  f",f,sk,[h(x) if x<1e8 else '-' for x in row],'vit',median([p.vit for p in ps]),'pen',median([p.penl for p in ps]),'bag',median([p.bag for p in ps]),'runs',median([p.runs for p in ps]),flush=True)
