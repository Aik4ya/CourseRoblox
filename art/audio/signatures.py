# Signature (5 notes) de GREEDRUSH (PR-009, étape 1), quatrième essai : la basse et le son pincé du troisième essai,
# réunis. Trois versions qui changent chacune une seule chose : la mélodie, l'énergie ou l'ampleur.
# Usage : python signatures.py
import numpy as np
from render import Mix, write, stats, SR

NOTES = [64, 67, 64, 69, 72]
RHYTHM = [.75, .75, .5, .75, 1.25]
ROOTS = [33, 33, 29, 31]                                     # la, la, fa, sol
LEVELS = {"lead": -18, "lead basse": -19, "echo": -27, "nappe": -25, "basse": -20, "grosse caisse": -15, "clap": -23, "charleston": -33}

def tone(key, seconds, harmonics, decay, bright, hold):
    """Son simple : quelques harmoniques, les aigus s'éteignent plus vite que le grave."""
    t = np.arange(int((seconds + .08) * SR)) / SR
    f = 440 * 2 ** ((key - 69) / 12)
    y = sum(a * np.sin(2 * np.pi * f * n * t) * np.exp(-t * (decay + bright * (n - 1))) for n, a in harmonics)
    env = np.minimum(1, t / .004) * np.clip((seconds + .08 - t) / .08, 0, 1)
    y = np.tanh(y * 1.2) * env if hold else y * env
    return np.repeat(y[:, None], 2, axis=1).astype(np.float32)

BASS_H = [(1, 1), (2, .5), (3, .25), (4, .12)]
SOFT_H = [(1, 1), (2, .45), (3, .3), (4, .15), (5, .1), (6, .06)]

def put(m, bus, data, beat, gain=1.0, wet=.0):
    buf = m.bus(bus, wet)
    i = int(m.sec(beat) * SR); n = min(len(data), len(buf) - i)
    buf[i:i + n] += data[:n] * gain

def kick(base=48):
    t = np.arange(int(.22 * SR)) / SR
    y = np.sin(2 * np.pi * (base * t + 3.2 * (1 - np.exp(-t * 32)))) * np.exp(-t * 16)
    return np.repeat(y[:, None], 2, axis=1).astype(np.float32)

OTHER = ([64, 69, 72, 71, 67], [.75, .75, .5, .5, 1.5])      # l'autre mélodie : monte puis retombe en suspens
CHORDS = [(57, 60, 64), (57, 60, 64), (57, 60, 65), (55, 59, 62)]

def lead(m, style, at):
    notes, lengths = OTHER if style == "melodie" else (NOTES, RHYTHM)
    for n, length in zip(notes, lengths):
        put(m, "lead", tone(n - 12, m.sec(length), SOFT_H, 3.5, 3, False), at, 1, .25)
        if style == "ampleur":                               # écho à la croche pointée
            for e in (1, 2, 3):
                put(m, "echo", tone(n, m.sec(length), SOFT_H, 4, 4, False), at + .75 * e, .6 ** e, .4)
        put(m, "lead basse", tone(n - 24, m.sec(length * .85), BASS_H, 1.5, 1.2, True), at, 1, .05)
        at += length

def rhythm(m, style):
    fast = style == "energie"
    for bar in range(8):
        b = bar * 4
        root = ROOTS[bar // 2 % 4]
        for at in ((0, 1, 2, 2.75, 3, 3.5) if fast else (0, 1, 2, 3)):
            put(m, "grosse caisse", kick(), b + at)
        for at in (1, 3):
            m.add("clap", 0, 39, b + at, .25, 108, bank_=128, wet=.15)
        for j in range(16 if fast else 4):
            at = j / 4 if fast else j + .5
            m.add("charleston", 0, 42, b + at, .1, 92 if j % 4 == 2 else 60, bank_=128)
        if fast and bar % 4 == 3:
            for j in range(8):
                m.add("clap", 0, 38, b + 2 + j / 4, .2, 70 + j * 5, bank_=128, wet=.1)
        if style == "ampleur":
            for n in CHORDS[bar // 2 % 4]:
                for detune in (-.06, .06):
                    put(m, "nappe", pad(n + detune, m.sec(4)), b, 1, .4)
        if bar % 2 == 0:
            continue                                         # la basse joue déjà la signature
        if fast:
            for j in range(16):
                put(m, "basse", tone(root + (12 if j % 4 == 2 else 0), m.sec(.2), BASS_H, 2, 2, True), b + j / 4)
        else:
            for at, up in ((0, 0), (.75, 12), (1.5, 0), (2, 0), (2.75, 12), (3.5, 7)):
                put(m, "basse", tone(root + up, m.sec(.4), BASS_H, 2, 2, True), b + at)

def pad(key, seconds):
    """Nappe douce qui gonfle entre les coups de grosse caisse."""
    t = np.arange(int(seconds * SR)) / SR
    f = 440 * 2 ** ((key - 69) / 12)
    y = sum(np.sin(2 * np.pi * f * n * t) / n ** 1.6 for n in range(1, 7))
    pump = (t * 140 / 60 % 1) ** .6
    y = y * pump * np.minimum(1, np.minimum(t, seconds - t) / .05)
    return np.repeat(y[:, None], 2, axis=1).astype(np.float32)

def finish(m):
    for name, (buf, _) in m.buses.items():                   # niveau visé, mesuré là où l'instrument joue
        active = buf[np.abs(buf).max(axis=1) > np.abs(buf).max() * .03]
        buf *= 10 ** (LEVELS[name] / 20) / np.sqrt(np.mean(active ** 2))
    y = m.render(loop=False, reverb_seconds=.9)
    return y * min(.89 / np.max(np.abs(y)), 10 ** (-17 / 20) / np.sqrt(np.mean(y ** 2)))

if __name__ == "__main__":
    for i, style in enumerate(("melodie", "energie", "ampleur"), 1):
        song = Mix(150 if style == "energie" else 140, 32, tail=1.5)
        rhythm(song, style)
        for bar in (0, 2, 4, 6):
            lead(song, style, bar * 4)
        data = finish(song)
        print(write(f"signature_{i}_{style}", data), stats(data))
