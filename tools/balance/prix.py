"""Réglage proposé (P-004) : prix croissants et lissés. `python prix.py` : prix, puis résultat de la simulation."""
import sim
from sim import *
from tune import build
sim.BONUS, sim.MAXBONUS = 4, 8
raw = build(1, smooth=[1.5*(.4/1.5)**(max(0, min(1, (z-8)/5))) for z in range(19)])

def nice3(x):
    u = 10**(math.floor(math.log10(x))-2); return round(x/u)*u

def smooth(xs, start, rise, width):
    """Courbe croissante : montée douce au début, puis suit xs."""
    out = [start]
    for x in xs[1:]: out.append(max(out[-1]*1.03, min(x, out[-1]*rise)))
    res = []
    for i in range(len(out)):
        part = out[max(0, i-width):i+width+1]
        res.append(nice3(math.exp(sum(map(math.log, part))/len(part))))
    return res

vit = smooth(raw["vit"], 900, 1.5, 2)
for i in range(1, len(vit)): vit[i] = max(vit[i], nice3(vit[i-1]*1.035))
for i in range(45, 120): vit[i] = nice3(vit[44]*(5.2e8/vit[44])**((i-44)/75))
cfg = dict(vit=vit, pen=smooth(raw["pen"], 1000, 3.5, 0), bag=smooth(raw["bag"], 500, 3.5, 0), luck=LUCK, gold=GOLD)
# Départ au choix (jusqu'à 5 zones avant la meilleure) : les courses raccourcissent, la 2e moitié du jeu coûte jusqu'à 2,5 fois plus.
LATE = 1.5
def late(xs):
    n = len(xs); return [nice3(x*(1 + LATE*max(0, min(1, (i - n*.45)/(n*.35))))) for i, x in enumerate(xs)]
cfg.update(vit=late(cfg["vit"]), pen=late(cfg["pen"]), bag=late(cfg["bag"]))
if __name__ == "__main__":
    for k in ("vit", "pen", "bag"):
        print(k, [f"{x:.3g}" for x in cfg[k]])
        assert all(b > a for a, b in zip(cfg[k], cfg[k][1:])), k
    for sk, (row, ps) in report(cfg, 56, 15).items():
        print(sk, [h(x) if x < 1e8 else "-" for x in row], "courses", median([p.runs for p in ps]), "perdues", median([p.lost for p in ps]), flush=True)
