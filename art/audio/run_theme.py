# Musique de course de GREEDRUSH (PR-009), boucle de 32 mesures à 150 BPM. Tambours et basse seulement, enregistrés :
# ni synthé, ni xylophone, ni cymbales, ni violons (choix du propriétaire). La signature est jouée par la basse et par
# l'appel des tambours. Quatre parties : A la course part aussitôt / B la poursuite / C appel et réponse /
# D tout ensemble. Usage : python run_theme.py
import random
import numpy as np
from render import Mix, write, stats, SR

BPM, BARS = 150, 32
BASS = 33
KIT, KICK, SNARE, CLAP = 8, 36, 38, 39
LEVELS = {"basse": -20, "grosse caisse": -19, "caisse claire": -23, "mains": -28, "tambours": -20}
RHYTHM = [.75, .75, .5, .75, 1.25]                           # le rythme de la signature
SIGNATURE = [64, 67, 64, 69, 72]
# fondamentale de la basse, mesure par mesure
ROOTS = [45, 45, 45, 45, 41, 41, 40, 40,  45, 45, 41, 43, 45, 45, 41, 40,
         45, 45, 45, 45, 45, 45, 45, 45,  38, 38, 41, 41, 45, 45, 40, 40]
TOMS = (50, 48, 47, 45, 43, 41)
# frappes des tambours : (temps, son, force) ; 41 à 50 toms du grave à l'aigu, 63 et 64 congas
P1 = [(0, 41, 108), (.75, 63, 108), (1.25, 64, 108), (1.5, 43, 108), (2.25, 63, 108), (2.5, 64, 108), (3, 45, 108), (3.5, 63, 108)]
P2 = [(0, 41, 108), (.5, 64, 108), (1, 63, 108), (1.5, 45, 108), (2, 43, 108), (2.75, 64, 108), (3, 48, 108), (3.25, 47, 108), (3.5, 45, 108)]
P3 = [(0, 41, 114), (.5, 63, 92), (.75, 41, 108), (1.25, 64, 92), (1.5, 43, 112), (2, 41, 112), (2.5, 63, 92), (2.75, 45, 108), (3.25, 64, 92), (3.5, 43, 104), (3.75, 43, 96)]
P4 = [(0, 41, 114), (.75, 41, 108), (1, 63, 92), (1.5, 43, 112), (1.75, 64, 88), (2, 41, 112), (2.75, 47, 108), (3, 48, 110), (3.5, 45, 110), (3.75, 43, 104)]
CALL = [(sum(RHYTHM[:i]), key, 118) for i, key in enumerate((43, 47, 43, 48, 50))]   # la signature, aux tambours
REPLY_1 = [(0, 41, 112), (.5, 63, 100), (1, 64, 100), (1.25, 63, 96), (1.5, 41, 110), (2.5, 64, 100), (3, 63, 104), (3.25, 64, 100), (3.5, 63, 108)]
REPLY_2 = [(j / 4, 64 if j % 3 else 41, 88 + j * 2) for j in range(16)]
FILL = [(j / 2, TOMS[j * 6 // 8], 94 + j * 3) for j in range(4)] + [(2 + j / 4, TOMS[j * 6 // 8], 100 + j * 2) for j in range(8)]
DRUMS = ([P1, P2, P1, P2, P1, P2, P1, FILL] + [P3, P1, P3, P4, P3, P1, P4, FILL]
         + [CALL, REPLY_1, CALL, REPLY_2, CALL, REPLY_1, CALL, FILL] + [P4, P3, P4, P2, P4, P3, P4, FILL])

def build():
    rnd = random.Random(4)
    m = Mix(BPM, BARS * 4, tail=2)
    def note(bus, prog, key, at, length, vel, gain=1.0, pan=0.0, wet=.18):
        m.add(bus, prog, key, max(0, at + rnd.uniform(-.015, .015)), length, vel + rnd.randint(-8, 8), gain=gain, pan=pan, wet=wet)
    def drum(bus, key, at, vel, pan=0.0):
        m.add(bus, KIT, key, max(0, at + rnd.uniform(-.01, .01)), .25, vel + rnd.randint(-8, 8), pan=pan, bank_=128, wet=.16)
    for bar in range(BARS):
        b, sec, i = bar * 4, bar // 8, bar % 8
        for at, key, vel in DRUMS[bar]:
            drum("tambours", key, b + at, vel, -.2 if key > 60 else (key - 45) * .05)
        if DRUMS[bar] is CALL:                               # l'appel est doublé, pour sonner comme un groupe
            for at, key, vel in CALL:
                drum("tambours", 41, b + at, vel)
        # Grosse caisse : pleine dès la deuxième mesure, elle marque seulement l'appel en C
        beats = (0, 2) if sec == 2 else (0, 1, 2, 2.75, 3) if sec == 3 else (0, 1, 2, 3)
        for at in beats:
            drum("grosse caisse", KICK, b + at, 112)
        if sec in (1, 3) or sec == 0 and i >= 4:
            for at in (1, 3):
                drum("mains", CLAP, b + at, 92, .2)
        if i >= 6 and sec != 1:                              # roulement qui relance
            for j in range(8):
                drum("caisse claire", SNARE, b + j / 2, 50 + (i - 6) * 25 + j * 3)
        # Basse
        root = ROOTS[bar]
        if sec == 0:
            line = [(j, 0, .6) for j in range(4)] + ([(2.5, 0, .4), (3.5, 7, .4)] if i >= 4 else [])
        elif sec == 1:
            line = [(0, 0, .6), (.75, 0, .5), (1.5, 0, .4), (2, 0, .5), (2.75, 7, .4), (3.5, 0, .4)]
        elif sec == 2:
            line = [(at, 0, .5) for at, _, _ in CALL] if DRUMS[bar] is CALL else []
        else:
            line = [(j / 2, 7 if j in (3, 6) else 0, .4) for j in range(8)]
        for at, up, l in line:
            note("basse", BASS, root + up, b + at, l, 104, wet=.04)
        # La signature, grave, à la basse
        if bar in (8, 12, 16, 20, 24, 28):
            at = b
            for k, l in zip(SIGNATURE, RHYTHM):
                note("basse", BASS, k - 12, at, l * .85, 108, wet=.06)
                at += l
    return m

# Introduction, jouée une fois et calée sur la séquence de départ du jeu (RunConfig, GuardianEntrance) : la préparation
# (0,35 + 1 + 0,67 s), la ligne à 2,0 s, le gardien qui charge et dépasse le joueur à 4,17 s. La boucle part à cet instant.
PICKUP, CHARGE = .9, 5.5                                     # temps avant l'appel, durée de la charge
INTRO = PICKUP + 4 + CHARGE                                  # 10,4 temps = 4,16 s

def intro():
    m = Mix(BPM, INTRO, tail=2)
    def drum(bus, key, at, vel, pan=0.0):
        m.add(bus, KIT, key, at, .25, vel, pan=pan, bank_=128, wet=.16)
    drum("tambours", 41, 0, 80)
    for i, (at, key, vel) in enumerate(CALL):                # préparation : la signature, aux tambours et à la basse
        drum("tambours", key, PICKUP + at, vel)
        drum("tambours", 41, PICKUP + at, vel)
        m.add("basse", BASS, SIGNATURE[i] - 24, PICKUP + at, RHYTHM[i] * .8, 108, wet=.06)
    start, steps = PICKUP + 4, int(CHARGE * 4)               # la ligne est franchie, le gardien charge
    for j in range(steps):
        x = j / (steps - 1)
        drum("tambours", (41, 43, 45, 47, 48)[int(x * 4.99)] if j % 2 else 41, start + j / 4, int(62 + 60 * x), -.5 + .5 * x)
        if j % 4 == 0:
            drum("grosse caisse", KICK, start + j / 4, int(88 + 26 * x))
        if j % 2 == 0:                                       # la basse monte demi-ton par demi-ton jusqu'au la
            m.add("basse", BASS, 40 + int(x * 4.99), start + j / 4, .4, int(84 + 28 * x), wet=.04)
    for key in (41, 43, 45):                                 # il dépasse le joueur : gros coup
        drum("tambours", key, INTRO, 124)
    drum("grosse caisse", KICK, INTRO, 124)
    m.add("basse", BASS, 33, INTRO, 1.5, 118, wet=.1)
    return m

def finish(m, gains=None, loop=True):
    """Équilibre, boucle (ou non) et niveau final. L'introduction reprend les réglages `gains` de la boucle."""
    gains = gains or {}
    for name, (buf, _) in m.buses.items():
        if name not in gains:                                # niveau visé, mesuré là où l'instrument joue
            active = buf[np.abs(buf).max(axis=1) > np.abs(buf).max() * .03]
            gains[name] = 10 ** (LEVELS[name] / 20) / np.sqrt(np.mean(active ** 2))
        buf *= gains[name]
    y = m.render(loop=loop, reverb_seconds=1.1, master=1)    # render ramène la crête à 1
    raw = sum(buf for buf, _ in m.buses.values())
    y *= np.abs(raw).max()                                   # niveau d'origine, pour comparer boucle et introduction
    if "final" not in gains:
        gains["final"] = 10 ** (-15 / 20) / np.sqrt(np.mean(y ** 2))
    return np.clip(np.tanh(y * gains["final"]) * .95, -.89, .89), gains

if __name__ == "__main__":
    y, gains = finish(build())
    start, _ = finish(intro(), gains, loop=False)
    print(write("course_v10", y), stats(y))
    print(write("course_v10_depart", start), stats(start))
    n = int(INTRO * 60 / BPM * SR)
    both = np.zeros((n + len(y), 2), np.float32)
    both[n:] = y
    both[:len(start)] += start
    both = np.clip(both, -.95, .95)
    print(write("course_v10_ecoute", both), "boucle à", round(n / SR, 2), "s")
    for a, b in ((0, .36), (.36, 1.96), (1.96, 3.06), (3.06, 4.16), (4.16, 5.8), (5.8, 10), (10, 17)):
        part = both[int(a * SR):int(b * SR)]
        print(a, b, round(float(20 * np.log10(np.sqrt(np.mean(part ** 2)))), 1), "dB crête", round(float(np.abs(part).max()), 2))
