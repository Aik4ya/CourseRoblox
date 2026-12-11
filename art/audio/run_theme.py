# Musique de course de GREEDRUSH (PR-009), funk (style choisi par le propriétaire), composition originale.
# Règle : quatre instruments au plus (batterie, basse, guitare, cuivres) et UN seul rythme, celui de la signature, joué
# par tous ensemble. 144,2 BPM : dix temps durent 4,16 s, le temps entre l'arrêt devant la ligne et le passage du gardien.
# Départ : deux claquements de mains, batterie, basse. Boucle de 24 mesures : A le riff / B les cuivres / C basse et
# mains / D cuivres. Ni xylophone, ni synthé, ni violons ; charleston très discret. Usage : python run_theme.py
import numpy as np
from render import Mix, write, stats, SR

BPM, BARS, INTRO_BEATS = 10 * 60 / 4.16, 24, 10
FINGER, CLEAN, BRASS = 33, 27, 61
KIT, KICK, SNARE, CLAP, HAT = 8, 36, 38, 39, 42
LEVELS = {"basse": -23, "guitare": -30, "cuivres": -35, "grosse caisse": -18, "caisse claire": -21, "charleston": -38, "mains": -31}
STEPS = [0, 3, 6, 8, 11]                                     # le rythme commun, en doubles croches
LENGTHS = [.6, .6, .4, .6, .8]                               # durée en temps
SIGNATURE = [40, 43, 40, 45, 48]                             # mi sol mi la do
LOOP = [[45, 45, 43, 45, 48], SIGNATURE, [41, 41, 48, 41, 45], [43, 43, 50, 43, 47]]     # basse : la, signature, fa, sol
GUITAR = [(57, 64), (57, 64), (53, 60), (55, 62)]            # fondamentale et quinte : aucun accord ne frotte

def drum(m, bus, key, at, vel, wet=.1):
    m.add(bus, KIT, key, at, .25, vel, bank_=128, wet=wet)

def beat(m, b, fill=False, claps=False):
    for j in range(4):                                       # grosse caisse sur tous les temps : ça court
        drum(m, "grosse caisse", KICK, b + j, 100 if j % 2 == 0 else 84)   # un pas fort, un pas doux
        drum(m, "charleston", HAT, b + j + .5, 76, .02)
    for j in (1, 3):
        drum(m, "caisse claire", SNARE, b + j, 92)
        if claps:
            drum(m, "mains", CLAP, b + j, 104, .15)
    if fill:
        for j in (3.5, 3.75):
            drum(m, "caisse claire", SNARE, b + j, 88)

def riff(m, b, notes, bus="basse", prog=FINGER, up=0, vel=96, count=5):
    for s, l, k in list(zip(STEPS, LENGTHS, notes))[:count]:
        m.add(bus, prog, k + up, b + s / 4, l * .85, vel, wet=.03 if bus == "basse" else .18)

def build():
    m = Mix(BPM, BARS * 4, tail=1.5)
    for bar in range(BARS):
        b, i = bar * 4, bar % 4
        part = "A" if bar < 8 else "B" if bar < 16 else "C" if bar < 20 else "D"
        beat(m, b, fill=i == 3 and bar % 8 == 7 or bar == 19, claps=part == "C")
        riff(m, b, LOOP[i], count=5 if i < 2 else 3)         # deux mesures pleines, deux mesures qui respirent
        if part != "C":                                      # guitare sèche, avec la caisse claire
            for j in (1, 3):
                for k in GUITAR[i]:
                    m.add("guitare", CLEAN, k, b + j, .2, 84, pan=-.2, wet=.08)
        if part in "BD" and i == 1:                       # cuivres, à l'unisson de la basse
            riff(m, b, LOOP[i], "cuivres", BRASS, 12, 84)    # doux et grave
    return m

def intro():
    m = Mix(BPM, INTRO_BEATS, tail=1.5)
    for j in (0, 1):
        drum(m, "mains", CLAP, j, 104, .15)
    beat(m, 2)
    beat(m, 6, fill=True)
    riff(m, 6, SIGNATURE)
    return m

def finish(m, gains=None, loop=True):
    """Équilibre, boucle (ou non) et niveau final. L'introduction reprend les réglages `gains` de la boucle."""
    gains = gains or {}
    for name, (buf, _) in m.buses.items():
        if name not in gains:                                # niveau visé, mesuré là où l'instrument joue
            active = buf[np.abs(buf).max(axis=1) > np.abs(buf).max() * .03]
            gains[name] = 10 ** (LEVELS[name] / 20) / np.sqrt(np.mean(active ** 2))
        buf *= gains[name]
    raw = np.abs(sum(buf for buf, _ in m.buses.values())).max()
    y = m.render(loop=loop, reverb_seconds=.8, master=1) * raw
    if "final" not in gains:
        gains["final"] = 10 ** (-21 / 20) / np.sqrt(np.mean(y ** 2))
    return np.tanh(y * gains["final"]) * .89, gains

if __name__ == "__main__":
    y, gains = finish(build())
    start, _ = finish(intro(), gains, loop=False)
    print(write("funk_v5_boucle", y), stats(y))
    write("funk_v5_depart", start)
    n = int(INTRO_BEATS * 60 / BPM * SR)
    both = np.zeros((n + len(y), 2), np.float32)
    both[n:] = y
    both[:len(start)] += start
    print(write("funk_v5_ecoute", np.clip(both, -.95, .95)), "boucle à", round(n / SR, 2), "s")
    bar = len(y) // BARS
    for name, a, b in (("A", 0, 8), ("B", 8, 16), ("C", 16, 20), ("D", 20, 24)):
        print(name, round(float(20 * np.log10(np.sqrt(np.mean(y[a * bar:b * bar] ** 2)))), 1), "dB, à", round((n + a * bar) / SR, 1), "s")
    F = np.abs(np.fft.rfft(y.mean(axis=1))) ** 2; f = np.fft.rfftfreq(len(y), 1 / SR)
    print([f"{a}-{b}: {100 * F[(f >= a) & (f < b)].sum() / F.sum():.0f}%" for a, b in ((0, 80), (80, 150), (150, 300), (300, 1000), (1000, 5000), (5000, 24000))])
