# Musique de course de GREEDRUSH (PR-009) : développe la signature « énergie » choisie par le propriétaire.
# Boucle de 24 mesures à 150 BPM : A (la course part) / B (réponses et accords) / C (respiration de 4 mesures, montée,
# puis reprise à pleine puissance). Usage : python run_theme.py
import numpy as np
from render import Mix, write, stats, SR
from signatures import NOTES, RHYTHM, ROOTS, CHORDS, BASS_H, SOFT_H, tone, kick, pad, put

BPM, BARS = 150, 24
LEVELS = {"lead": -17, "lead basse": -19, "octave": -25, "reponse": -20, "basse": -19, "accords": -25, "nappe": -26,
          "grosse caisse": -14, "caisse claire": -19, "charleston": -30, "montee": -27, "cymbale": -27}
# réponses des mesures impaires, selon l'accord (la m, la m, fa, sol) : départ, hauteur, durée
ANSWERS = [[(0, 69, .75), (.75, 67, .75), (1.5, 64, 1)], [(0, 72, .75), (.75, 69, .75), (1.5, 67, 1)],
           [(0, 69, .75), (.75, 65, .75), (1.5, 64, 1)], [(0, 62, .5), (.5, 64, .5), (1, 67, .5), (1.5, 71, 1.5)]]

def snare():
    rng = np.random.default_rng(3)
    t = np.arange(int(.2 * SR)) / SR
    noise = np.diff(rng.standard_normal(len(t) + 1)) * np.exp(-t * 24) * .5
    body = np.sin(2 * np.pi * 190 * t) * np.exp(-t * 30)
    return np.repeat((noise + body)[:, None], 2, axis=1).astype(np.float32)

def riser(seconds):
    rng = np.random.default_rng(5)
    n = int(seconds * SR); x = np.linspace(0, 1, n)
    white = rng.standard_normal((n + 1, 2))
    y = (white[1:] * (1 - x[:, None]) * .3 + np.diff(white, axis=0) * x[:, None]) * (x ** 2)[:, None]
    return y.astype(np.float32)

def wide(y):
    """Décale légèrement la droite : un son plus large sans ajouter d'instrument."""
    d = int(.009 * SR)
    out = y.copy(); out[d:, 1] = y[:-d, 1]; out[:d, 1] = 0
    return out

def build():
    m = Mix(BPM, BARS * 4, tail=1.5)
    kicks = []
    K, S = kick(), snare()
    for bar in range(BARS):
        b, sec = bar * 4, bar // 8
        chord = bar // 2 % 4
        calm = 16 <= bar < 20                                # la respiration
        full = sec == 1 or bar >= 20
        root, notes = ROOTS[chord], CHORDS[chord]
        if not calm:
            for at in (0, 1, 2, 2.75, 3, 3.5):
                put(m, "grosse caisse", K, b + at); kicks.append(b + at)
            for at in (1, 3):
                put(m, "caisse claire", S, b + at, 1, .12)
                m.add("caisse claire", 0, 39, b + at, .25, 90, gain=.5, bank_=128, wet=.12)
            if bar % 8 == 7:                                 # roulement qui relance
                for j in range(8):
                    put(m, "caisse claire", S, b + 2 + j / 4, .35 + j * .06, .12)
        else:
            put(m, "grosse caisse", K, b); kicks.append(b)
            if bar >= 18:
                step = 2 if bar == 18 else 4
                for j in range(4 * step):
                    put(m, "caisse claire", S, b + j / step, .12 + ((bar - 18) * 4 + j / step) * .06, .12)
        for j in range(16):
            if not calm or j % 2 == 0:
                m.add("charleston", 0, 46 if j % 4 == 2 and full else 42, b + j / 4, .12, 92 if j % 4 == 2 else 56, pan=.15, bank_=128)
        if bar in (0, 8, 20):
            m.add("cymbale", 0, 49, b, 2, 100, bank_=128, wet=.3)
        # mélodie : la signature, puis sa réponse
        if bar % 2 == 0:
            at = b
            for n, l in zip(NOTES, RHYTHM):
                put(m, "lead", tone(n - 12, m.sec(l), SOFT_H, 3.5, 3, False), at, 1, .22)
                if full:
                    put(m, "octave", tone(n, m.sec(l), SOFT_H, 4, 4, False), at, 1, .3)
                if not calm:
                    put(m, "lead basse", tone(n - 24, m.sec(l * .85), BASS_H, 1.5, 1.2, True), at, 1, .05)
                at += l
        elif full or calm:
            for at, n, l in ANSWERS[chord]:
                put(m, "reponse", tone(n - 12, m.sec(l), SOFT_H, 3.5, 3, False), b + at, 1, .25)
        # basse en doubles croches, accentuée, qui saute à l'octave
        if bar % 2 == 1 and not calm:
            for j in range(16):
                up = 12 if j % 4 == 2 else 7 if j == 15 else 0
                put(m, "basse", tone(root + up, m.sec(.2), BASS_H, 2, 2, True), b + j / 4, 1 if j % 4 == 0 else .75)
        if full:                                             # accords secs, à contretemps
            for at in (.75, 1.5, 2.5, 3.25):
                for n in notes:
                    put(m, "accords", tone(n, m.sec(.3), SOFT_H, 9, 5, False), b + at, 1, .25)
        if calm:
            for n in notes:
                for detune in (-.06, .06):
                    put(m, "nappe", pad(n + detune, m.sec(4)), b, 1, .4)
    put(m, "montee", riser(m.sec(8)), 18 * 4, 1, .2)
    return m, kicks

def finish(m, kicks):
    length = len(next(iter(m.buses.values()))[0])
    duck = np.ones(length, np.float32)                       # la grosse caisse creuse le reste : effet de pompe
    for k in kicks:
        i = int(m.sec(k) * SR); n = min(int(.16 * SR), length - i)
        duck[i:i + n] = np.minimum(duck[i:i + n], .35 + .65 * np.linspace(0, 1, n))
    for name, bus in m.buses.items():
        buf = bus[0]
        active = buf[np.abs(buf).max(axis=1) > np.abs(buf).max() * .03]
        buf *= 10 ** (LEVELS[name] / 20) / np.sqrt(np.mean(active ** 2))
        if name in ("basse", "lead basse", "nappe", "accords"):
            buf *= duck[:, None]
        if name in ("lead", "octave", "reponse", "accords"):
            bus[0] = wide(buf)
    y = m.render(loop=True, reverb_seconds=.9)
    y = np.tanh(y * (10 ** (-13 / 20) / np.sqrt(np.mean(y ** 2))))   # arrondit les crêtes
    return y * min(1, .89 / np.max(np.abs(y)))

if __name__ == "__main__":
    m, kicks = build()
    y = finish(m, kicks)
    print(write("course_v1", y), stats(y))
    bar = len(y) // BARS
    for name, a, b in (("A", 0, 8), ("B", 8, 16), ("C calme", 16, 20), ("C plein", 20, 24)):
        part = y[a * bar:b * bar]
        print(name, round(float(20 * np.log10(np.sqrt(np.mean(part ** 2)))), 1), "dB, départ", round(a * bar / SR, 1))
