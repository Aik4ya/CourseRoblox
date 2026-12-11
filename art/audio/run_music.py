# Musique de course de GREEDRUSH : musique de poursuite, oppressante, en ré mineur. Un seul thème, joué sombre (cors
# graves, cordes), sur un moteur de course : batterie qui pousse, basse et cordes graves en doubles croches qui frottent
# ré / mi bémol, coups de cuivres graves, nappe aiguë dissonante. Elle s'enrichit de groupe en groupe (zones 1-5, 6-10,
# 11-15, 16-20) : tempo plus rapide, nouvelles couches. La mélodie ne change jamais.
# Boucle de 32 mesures : A (la traque démarre) / B (thème aux cors graves) / C (thème aux cordes, cors derrière) /
# D (montée chromatique, coups de cuivres, roulement qui relance la boucle). Usage : python run_music.py 1
import sys, random
from render import Mix, write, stats

# Accords (fondamentale MIDI, notes)
CH = {"Dm": (38, (62, 65, 69)), "Bb": (34, (62, 65, 70)), "C": (36, (60, 64, 67)), "A": (33, (61, 64, 69)),
      "Gm": (31, (62, 67, 70)), "Eb": (39, (63, 67, 70))}
PROG = ["Dm", "Gm", "Bb", "A", "Dm", "Gm", "C", "Dm"] * 3 + ["Dm", "Eb", "Dm", "Eb", "Bb", "A", "Bb", "A"]
# Thème (hauteur MIDI, durée en temps), 8 mesures de 4 temps.
THEME = [(69, 1.5), (74, .5), (74, 1), (76, .5), (77, .5),
         (77, 1.5), (76, .5), (74, 1), (72, 1),
         (72, 1.5), (69, .5), (72, 1), (77, 1),
         (76, 3), (67, .5), (69, .5),
         (69, 1.5), (74, .5), (74, 1), (76, .5), (77, .5),
         (79, 1.5), (77, .5), (76, 1), (74, 1),
         (76, 1), (77, .5), (79, .5), (76, 1), (72, 1),
         (74, 4)]

GROUPS = {  # tempo et couches ajoutées
    1: dict(bpm=145, layers=set()),
    2: dict(bpm=150, layers={"guitar"}),
    3: dict(bpm=155, layers={"guitar", "toms"}),
    4: dict(bpm=160, layers={"guitar", "toms", "dark"}),
}
KIT, KICK, SNARE, HAT, CRASH, TOMS = 16, 36, 38, 42, 49, (50, 48, 47, 45, 43, 41)

def build(group):
    cfg = GROUPS[group]; L = cfg["layers"]
    rnd = random.Random(group)
    hv = lambda v: v + rnd.randint(-5, 5)
    m = Mix(cfg["bpm"], len(PROG) * 4, tail=2.5)
    drum = lambda key, at, v, g=1.0: m.add("batterie", KIT, key, at, .25, hv(v), gain=g, bank_=128, wet=.12)
    for bar, name in enumerate(PROG):
        b0 = bar * 4; sec = bar // 8; last = bar % 8 == 7
        root, notes = CH[name]
        pedal = name in ("Dm", "Eb") or sec == 3
        # Batterie : grosse caisse qui talonne, caisse claire sèche sur 2 et 4, charleston serré
        for st in (0, 3, 6, 8, 10, 11, 14):
            drum(KICK, b0 + st / 4, 120 if st % 8 == 0 else 100, 1.0)
        if last and sec == 3:
            for j in range(16):
                drum(SNARE, b0 + j / 4, 64 + j * 3, .8)
        else:
            drum(SNARE, b0 + 1, 112, .8); drum(SNARE, b0 + 3, 116, .8)
            if last:
                for j in range(4):
                    drum(TOMS[j] if "toms" in L else SNARE, b0 + 3 + j / 4, 90 + j * 6, .7)
            for j in range(16):
                drum(HAT, b0 + j / 4, 90 if j % 4 == 0 else (74 if j % 2 == 0 else 58), .4)
        if bar == 0:
            drum(CRASH, b0, 110, .5)
        if "toms" in L and bar % 2 == 1:
            for j, k in enumerate(TOMS[3:]):
                drum(k, b0 + 2 + j * .5, 104, .6)
        # Taiko : battement lourd, comme des pas derrière soi
        for at in (0, .75, 2, 2.75):
            m.add("taiko", 116, 43, b0 + at, .5, hv(108), gain=.1, wet=.3)
        # Basse et cordes graves : doubles croches, avec le frottement d'un demi-ton (ré / mi bémol) sur la pédale
        base = 38 if pedal else root
        for j in range(16):
            k = base + (1 if pedal and j in (3, 11) else 0) + (12 if j in (7, 15) else 0)
            m.add("basse", 38, k, b0 + j / 4, .22, hv(108 if j % 4 == 0 else 90), gain=.95, wet=.05)
            m.add("cordes", 48, k + 12, b0 + j / 4, .2, hv(86 if j % 4 == 0 else 70), gain=1.0, pan=-.3, wet=.15)
        # Nappe grave de l'accord
        for k in notes:
            m.add("nappe", 49, k - 24, b0, 4, hv(70), gain=.35, wet=.35)
        # Coups de cuivres graves (cuivres + tuba) : un toutes les deux mesures, chaque mesure dans D
        if sec in (0, 3) and (bar % 2 == 0 or sec == 3):
            for k in (root + 12, root + 19, root + 24):
                m.add("coups", 57, k, b0, 1.6, hv(118), gain=.9, wet=.3)
            m.add("coups", 58, root, b0, 1.6, hv(118), gain=.8, wet=.3)
        # Nappe aiguë dissonante (ré / mi bémol en trémolo) : la menace en A et D
        if sec in (0, 3):
            for j in range(16):
                for k in (86, 87):
                    m.add("menace", 48, k, b0 + j / 4, .2, hv(52), gain=1.6, pan=.3, wet=.5)
        # Montée chromatique des cordes dans D
        if sec == 3:
            k0 = 62 + (bar - 24)
            for j in range(8):
                m.add("violons", 48, k0 + (j % 2) * 12, b0 + j / 2, .45, hv(96), gain=.9, pan=-.15, wet=.25)
        if "guitar" in L:
            for j in range(16):
                m.add("guitare", 30, base + 12 + (1 if pedal and j in (3, 11) else 0), b0 + j / 4, .2, hv(96), gain=.3, pan=.4, wet=.08)
        if bar % 4 == 0:
            m.add("timbales", 47, root + 12 if root < 36 else root, b0, 1, hv(120), gain=.8, wet=.3)
    def line(notes, start, prog_, octave, vel, gain, bus, pan=0.0):
        t = start
        for k, d in notes:
            m.add(bus, prog_, k + octave, t, d * .92, hv(vel), gain=gain, pan=pan, wet=.25)
            t += d
    line(THEME, 32, 60, -12, 112, 1.8, "thème")             # B : cors graves
    line(THEME, 32, 57, -24, 100, .9, "thème")              #     doublés aux trombones
    line(THEME, 64, 48, 0, 104, 1.5, "violons", -.15)       # C : cordes à l'octave
    line(THEME, 64, 48, -12, 100, 1.2, "violons", .15)
    line(THEME, 64, 60, -12, 100, 1.0, "thème")
    return m

if __name__ == "__main__":
    g = int(sys.argv[1]) if len(sys.argv) > 1 else 1
    m = build(g)
    import numpy as np
    for n, (b, w) in m.buses.items():
        print(f"{n:9s} {20 * np.log10(np.sqrt(np.mean(b ** 2)) + 1e-9):6.1f} dB")
    data = m.render(loop=True)
    q = len(data) // 4
    print("sections A B C D :", [round(float(20 * np.log10(np.sqrt(np.mean(data[i * q:(i + 1) * q] ** 2)))), 1) for i in range(4)])
    print(write(f"run_group{g}", data), stats(data))
