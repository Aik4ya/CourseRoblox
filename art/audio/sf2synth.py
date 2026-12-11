# Petit lecteur de banques de sons SoundFont 2 (.sf2), en Python pur avec numpy, pour composer la musique de GREEDRUSH.
# Il lit les presets General MIDI d'une banque (GeneralUser GS, licence libre d'usage commercial, rangée hors du dépôt
# dans ~/AudioTools) et rend des notes en stéréo 48 kHz. Simplifié : enveloppe de volume, boucles, accord, panoramique,
# atténuation ; pas de filtres ni de modulateurs. Une réverbération simple est ajoutée au mixage (render.reverb).
import struct, math, os
import numpy as np

SR = 48000
SF2_PATH = os.path.expanduser("~/AudioTools/GeneralUser-GS.sf2")

def _chunks(data, start, end):
    i = start
    while i < end:
        cid = data[i:i + 4].decode("latin-1"); size = struct.unpack_from("<I", data, i + 4)[0]
        yield cid, i + 8, size
        i += 8 + size + (size & 1)

def _tc(v):  # timecents -> secondes
    return 2 ** (v / 1200) if v > -12000 else 0.0

class Bank:
    def __init__(self, path=SF2_PATH):
        data = open(path, "rb").read()
        assert data[:4] == b"RIFF" and data[8:12] == b"sfbk"
        self.smpl, pd = None, {}
        for cid, off, size in _chunks(data, 12, len(data)):
            if cid != "LIST":
                continue
            kind = data[off:off + 4].decode()
            for sid, soff, ssize in _chunks(data, off + 4, off + size):
                if kind == "sdta" and sid == "smpl":
                    self.smpl = np.frombuffer(data, dtype="<i2", count=ssize // 2, offset=soff).astype(np.float32) / 32768
                elif kind == "pdta":
                    pd[sid] = data[soff:soff + ssize]
        rec = lambda name, fmt: [struct.unpack_from(fmt, pd[name], i) for i in range(0, len(pd[name]), struct.calcsize(fmt))]
        self.phdr = rec("phdr", "<20sHHHIII"); self.pbag = rec("pbag", "<HH"); self.pgen = rec("pgen", "<Hh")
        self.inst = rec("inst", "<20sH"); self.ibag = rec("ibag", "<HH"); self.igen = rec("igen", "<Hh")
        self.shdr = rec("shdr", "<20sIIIIIBbHH")
        self.cache = {}

    def _zones(self, bags, gens, first, last):
        out = []
        for b in range(first, last):
            g = {}
            for k in range(bags[b][0], bags[b + 1][0]):
                op, amount = gens[k]
                g[op] = amount
            out.append(g)
        return out

    def preset(self, program, bank=0):
        key = (bank, program)
        if key in self.cache:
            return self.cache[key]
        idx = next(i for i, p in enumerate(self.phdr[:-1]) if p[1] == program and p[2] == bank)
        pz = self._zones(self.pbag, self.pgen, self.phdr[idx][3], self.phdr[idx + 1][3])
        pglob = pz[0] if pz and 41 not in pz[0] else {}
        regions = []
        for z in pz:
            if 41 not in z:
                continue
            pzone = {**pglob, **z}
            ii = z[41]
            iz = self._zones(self.ibag, self.igen, self.inst[ii][1], self.inst[ii + 1][1])
            iglob = iz[0] if iz and 53 not in iz[0] else {}
            for zz in iz:
                if 53 not in zz:
                    continue
                g = {**iglob, **zz}
                for op in (8, 17, 34, 36, 38, 48, 51, 52):     # valeurs du preset : s'ajoutent
                    if op in pzone and op not in (43, 44):
                        g[op] = g.get(op, 0) + pzone[op]
                kr = g.get(43, 127 << 8); vr = g.get(44, 127 << 8)
                pkr = pzone.get(43, 127 << 8)
                lo, hi = max(kr & 0xFF, pkr & 0xFF), min((kr >> 8) & 0xFF, (pkr >> 8) & 0xFF)
                regions.append(dict(g=g, lo=lo, hi=hi, vlo=vr & 0xFF, vhi=(vr >> 8) & 0xFF, s=self.shdr[g[53]]))
        self.cache[key] = regions
        return regions

    def note(self, program, key, vel, dur, bank=0, tune=0.0):
        """Rend une note : tableau (n, 2) stéréo, durée tenue `dur` secondes plus le relâchement."""
        out = None
        for r in self.preset(program, bank):
            if not (r["lo"] <= key <= r["hi"] and r["vlo"] <= vel <= r["vhi"]):
                continue
            g, s = r["g"], r["s"]
            _, start, end, sl, el, rate, orig, corr, _, stype = s
            root = g.get(58, -1); root = orig if root < 0 else root
            semis = key - root + g.get(51, 0) + (g.get(52, 0) + corr) / 100 + tune
            step = 2 ** (semis / 12) * rate / SR
            attack, decay, release = _tc(g.get(34, -12000)), _tc(g.get(36, -12000)), max(.03, _tc(g.get(38, -12000)))
            sustain = 10 ** (-min(1440, max(0, g.get(37, 0))) / 200)
            release = min(release, 2.5)
            n = int((dur + release) * SR)
            pos = np.arange(n) * step
            loop = g.get(54, 0) in (1, 3) and el > sl + 8
            length = end - start
            if loop:
                ls, le = sl - start, el - start
                over = pos >= le
                pos[over] = ls + np.mod(pos[over] - ls, le - ls)
            else:
                pos = np.minimum(pos, length - 2)
            i0 = pos.astype(np.int64); fr = (pos - i0).astype(np.float32)
            raw = self.smpl[start:end]
            wav = raw[np.minimum(i0, length - 1)] * (1 - fr) + raw[np.minimum(i0 + 1, length - 1)] * fr
            if not loop:
                wav[pos >= length - 2] = 0
            t = np.arange(n) / SR
            env = np.ones(n, np.float32)
            if attack > 0:
                env = np.minimum(env, t / attack)
            dpart = np.clip((t - attack) / max(decay, 1e-3), 0, 1)
            env *= np.where(t < attack, 1, 1 - (1 - sustain) * dpart)
            hold = int(dur * SR)
            if hold < n:
                level = env[max(hold - 1, 0)]
                env[hold:] = level * np.exp(-np.arange(n - hold) / SR * 6.9 / release)
            amp = 10 ** (-g.get(48, 0) * .4 / 200) * (vel / 127) ** 2
            pan = max(-500, min(500, g.get(17, 0))) / 500
            if stype == 2: pan = max(pan, .5) if pan else .5     # échantillon droit
            if stype == 4: pan = min(pan, -.5) if pan else -.5   # échantillon gauche
            l, rr = math.cos((pan + 1) * math.pi / 4), math.sin((pan + 1) * math.pi / 4)
            mono = wav * env * amp
            st = np.stack([mono * l, mono * rr], axis=1)
            out = st if out is None else (np.pad(out, ((0, max(0, len(st) - len(out))), (0, 0))) + np.pad(st, ((0, max(0, len(out) - len(st))), (0, 0))))
        return out if out is not None else np.zeros((1, 2), np.float32)
