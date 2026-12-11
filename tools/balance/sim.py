"""Simulateur d'équilibrage de GREEDRUSH (P-004). Ne touche pas au jeu : recopie ses règles et fait jouer des joueurs virtuels.

Usage : python sim.py
Hypothèses à remplacer par des mesures réelles : SKILLS (chocs par minute) et HUB (temps passé au hub).
"""
import bisect, functools, math, random

ZONES = 20
LEN = [1000]*5 + [1500]*5 + [2000]*5 + [2500]*5
SPEED = [30+z for z in range(ZONES)]
T = [LEN[z]*3/SPEED[z] for z in range(ZONES)]            # s de course par zone
MULT = [1,1.5,2.25,3.4,5,7.5,11,16,23,33,47,67,95,135,190,270,380,530,740,1000]
RARE = [10,25,50,100,200]
SIZE = 0.3*1.1+0.55+0.15*1.2
SKILLS = {"débutant": 2.6, "moyen": 1.6, "bon": 0.8}     # chocs par minute en zone 1 ; +3 % par zone
HUB, CHECK, OPEN = 45, 6, 2.5                            # s : départ et retour, checkpoint, ouverture d'un bloc
GOLD100 = 8                                              # pièces ramassées par 100 m
DAY, NIGHT = 3*3600, 21*3600
STEPS = 5                                                # niveaux de Vitesse par zone
BONUS, MAXBONUS, LEVELS = 1.0, 5, 120
DRIFT_ONE, DRIFT_SLOPE = 3.0, 2.5                        # Endurance.luau (réglage du 2026-12-11 après test)
LATE_HOLD = 4                                            # s de dernière chance à partir de 2 zones de retard (sinon jusqu'au choc suivant)
BAG0 = 5                                                 # places du sac au niveau 1
START_BACK = 5                                           # départ au choix : au plus 5 zones avant la meilleure ; None = toujours en zone 1
TARGET_H = [0,.25,.7,1.3,2,4,6.5,9,12,15,17.2,19.5,22,24.5,27,29.6,32.2,34.8,37.4,40]  # arrivée en zone 1…20

def drift(d, zone):
    """studs/s gagnés par le gardien ; d : zones de retard de la Vitesse. Le joueur en regagne 2 sans choc."""
    if d <= 0: return BONUS*max(d, -MAXBONUS)          # Vitesse d'avance : le joueur regagne plus vite
    if d <= 1: return DRIFT_ONE*d
    return DRIFT_ONE + (d-1)*(DRIFT_SLOPE + 70/T[zone])

@functools.lru_cache(None)
def survive(rate, zone, dq, n=400):
    """Part des joueurs qui finissent la zone, et chocs subis (règles de GuardianPursuit)."""
    rng = random.Random(zone*1000+dq*7+int(rate*100)); ok = hits = 0
    g = drift(dq/STEPS, zone); lam = rate*(1+0.03*zone)/60; dt = .5
    surge = 6 + 6*zone/19
    for _ in range(n):
        gap, clean, charge, hold, t, caught = 90., 0., True, 0., 0., False
        start = 8                                          # le gardien se montre, puis se laisse distancer
        while t < T[zone]:
            t += dt; clean += dt
            hit = rng.random() < lam*dt
            if hit:
                hits += 1
            if t < start: continue
            if hit:
                gap -= 12 + SPEED[zone]*0.55 + surge       # recul, arrêt, accélération du gardien
                if zone >= 2 and clean >= 20: gap = min(gap, max(gap-113, 12))
                clean = 0
                if hold: caught = True; break
            if g > 0: gap -= g*dt
            if clean > 2:
                cap = 120-50*min(1, t/100)
                gap += max(-2*dt, min((2-min(g, 0))*dt, cap-gap))
            if gap <= 3:
                if charge: charge, hold = False, (LATE_HOLD if dq >= 2*STEPS else 1e9)
                gap = 3
            if hold:
                hold = max(0, hold-dt)
                if hold == 0 and gap <= 3: caught = True; break
                if gap > 8 and hold > LATE_HOLD: hold = 0
            elif not charge and gap <= 3: caught = True; break
        ok += not caught
    return ok/n, hits/n

def rarity(luck): return [55-2*luck, 25+.3*luck, 10+.7*luck, 7+.6*luck, 3+.4*luck]
VARS = [(1,.94624),(1.5,.04),(2,.01),(3,.0025),(5,.001),(10,.0002),(20,.00005),(50,.00001)]

class Player:
    def __init__(s, skill, cfg, seed):
        s.rate, s.cfg, s.rng = SKILLS[skill], cfg, random.Random(seed)
        s.coins = 0.; s.pen = []; s.bag = s.penl = 1; s.luck = s.gold = s.vit = 0
        s.t = s.reach = 0; s.arrive = {0: 0.}; s.runs = s.lost = 0; s.day = 0; s.offline = s.online = 0.; s.log = []
    def cap(s): return 10+5*(s.penl-1)
    def income(s): return sum(s.pen)
    def creature(s, zone, sky=False):
        r = s.rng.choices(range(5), [0,0,0,75,25] if sky else rarity(s.luck))[0]
        v = s.rng.choices([x[0] for x in VARS], [x[1] for x in VARS])[0]
        return RARE[r]*MULT[zone]*SIZE*v
    def risk(s, zone):
        return max(-MAXBONUS*STEPS, zone*STEPS - s.vit)
    def starts(s):
        if START_BACK is None: return [0]
        return list(range(0, max(0, s.reach-START_BACK)+1))
    def target(s):
        """(départ, zone visée) : ce qui rapporte le plus par minute ; une zone jamais vue attire toujours si elle est jouable."""
        best, score = (0, 0), -1
        for st in s.starts():
            p = 1.; tm = HUB
            for z in range(st, min(ZONES, s.reach+2)):
                d = s.risk(z)
                if d > 3*STEPS: break
                ok, hits = survive(s.rate, z, d)
                p *= ok; tm += T[z]+CHECK
                per = T[z]/22+1
                k = max(1, math.ceil((BAG0+2*(s.bag-1))/per))
                val = p*sum(MULT[x]*per for x in range(max(st, z-k+1), z+1))/(tm+25)
                if z == s.reach+1: val *= 1.6                    # attrait d'une nouvelle zone
                if val > score: best, score = (st, z), val
        return best
    def run(s):
        start, goal = s.target(); cap = BAG0+2*(s.bag-1)
        first, left = goal, cap
        while first > start and left > T[first]/22+1: left -= T[first]/22+1; first -= 1
        bag, gold, t = [], 0., HUB
        for z in range(start, goal+1):
            ok, hits = survive(s.rate, z, s.risk(z))
            at = s.t + t
            if z not in s.arrive: s.arrive[z] = at; s.reach = max(s.reach, z)
            t += T[z] + CHECK
            alive = s.rng.random() < ok
            if not alive: t -= T[z]*s.rng.random()
            if z >= first:
                n = T[z]/22+1; n = int(n)+(s.rng.random() < n%1)
                got = [s.creature(z) for _ in range(n)]
                if z >= 1 and s.rng.random() < .25 and s.rng.random() < .5: got.append(s.creature(z, True))
                bag = (bag+got)[:cap]
                h = int(hits)+(s.rng.random() < hits%1)
                for _ in range(min(h, len(bag))): bag.pop(s.rng.randrange(len(bag)))
            gold += LEN[z]/100*GOLD100*MULT[z]*(1+.075*s.gold)
            if not alive:
                bag = []; s.lost += 1; break
        s.runs += 1
        t += OPEN*len(bag)
        s.earn(t, True); s.coins += gold if alive else gold*s.cfg.get("goldlost", 1)
        s.pen = sorted(s.pen+bag, reverse=True)[:s.cap()]; s.stock = []
        s.buy()
    def earn(s, sec, online):
        g = s.income()*sec/60; s.coins += g
        if online: s.t += sec; s.online += g
        else: s.offline += g
    def buy(s):
        c = s.cfg
        while True:
            opts = []
            if s.vit < LEVELS: opts.append((c["vit"][s.vit], "vit"))
            if s.penl < 20 and len(s.pen) >= s.cap(): opts.append((c["pen"][s.penl-1]*c.get("w", 1), "penl"))
            if s.bag < 20: opts.append((c["bag"][s.bag-1]*1.5, "bag"))
            if s.luck < 10: opts.append((c["luck"][s.luck]*1.5, "luck"))
            if s.gold < 20: opts.append((c["gold"][s.gold]*3, "gold"))
            opts.sort()
            if not opts: return
            for _, k in opts[:1]:
                price = {"vit":lambda:c["vit"][s.vit],"penl":lambda:c["pen"][s.penl-1],"bag":lambda:c["bag"][s.bag-1],"luck":lambda:c["luck"][s.luck],"gold":lambda:c["gold"][s.gold]}[k]()
                if s.coins >= price: s.coins -= price; setattr(s, k, getattr(s, k)+1); s.log.append((s.t, k))
                else: return
    def play(s, hours):
        while s.t < hours*3600:
            if s.t//DAY > s.day:
                s.day += 1; s.earn(NIGHT, False); s.buy()
            s.run()
        return s

def curve(first, last, n): return [first*(last/first)**(i/(n-1)) for i in range(n)]
def nice(x):
    u = 10**(math.floor(math.log10(x))-1); return round(x/u)*u
LUCK = [600,1900,5800,18000,56000,170000,530000,1700000,5100000,16000000]
GOLD = [100,170,280,470,790,1300,2200,3700,6300,11000,18000,30000,50000,84000,140000,240000,390000,660000,1100000,1900000]
def old(c): return [c[l-1] if l <= len(c) else nice(c[-1]*2.2**(l-len(c))) for l in range(1, 20)]
BAG, PEN = old([500,1500,4000,9000,18000]), old([1000,3000,7500,15000,30000])

def median(xs): xs = sorted(xs); return xs[len(xs)//2] if xs else float("nan")
def h(sec): return f"{int(sec//3600)}h{int(sec%3600//60):02d}"
def report(cfg, hours=48, n=12):
    out = {}
    for sk in SKILLS:
        ps = [Player(sk, cfg, 100+i).play(hours) for i in range(n)]
        row = [median([p.arrive.get(z, 1e9) for p in ps]) for z in range(ZONES)]
        out[sk] = row, ps
    return out
