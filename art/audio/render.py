# Mixage des partitions de GREEDRUSH : place les notes rendues par sf2synth, ajoute une réverbération de salle,
# fait des boucles sans couture (la queue de réverbération revient au début) et écrit des WAV 48 kHz 16 bits stéréo.
import wave, os
import numpy as np
from sf2synth import Bank, SR

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
_bank = None

def bank():
    global _bank
    if _bank is None:
        _bank = Bank()
    return _bank

class Mix:
    def __init__(self, bpm, beats, tail=4.0):
        self.bpm, self.beats = bpm, beats
        self.length = int(beats * 60 / bpm * SR)
        self.buses = {}                                     # nom -> (tampon, part de réverbération)
        self.tail = int(tail * SR)

    def sec(self, beat):
        return beat * 60 / self.bpm

    def bus(self, name, wet=.25):
        if name not in self.buses:
            self.buses[name] = [np.zeros((self.length + self.tail, 2), np.float32), wet]
        return self.buses[name][0]

    def add(self, name, program, key, beat, length, vel=96, gain=1.0, pan=0.0, bank_=0, wet=.25, tune=0.0):
        buf = self.bus(name, wet)
        note = bank().note(program, int(key), int(max(1, min(127, vel))), self.sec(length), bank_, tune)
        if pan:
            note = note * np.array([min(1, 1 - pan), min(1, 1 + pan)], np.float32)
        i = int(self.sec(beat) * SR)
        if i >= len(buf):
            return
        n = min(len(note), len(buf) - i)
        buf[i:i + n] += note[:n] * gain

    def render(self, loop=True, reverb_seconds=2.2, master=0.89):
        dry = np.zeros_like(next(iter(self.buses.values()))[0])
        send = np.zeros_like(dry)
        for buf, wet in self.buses.values():
            dry += buf
            send += buf * wet
        out = dry + reverb(send, reverb_seconds)
        if loop:                                             # la fin (queue) se superpose au début : boucle sans couture
            body = out[:self.length].copy()
            tail = out[self.length:]
            body[:len(tail)] += tail
            out = body
        peak = np.max(np.abs(out)) or 1
        return out * (master / peak)

def reverb(x, seconds=2.2, seed=7):
    rng = np.random.default_rng(seed)
    n = int(seconds * SR)
    t = np.arange(n) / SR
    ir = rng.standard_normal((n, 2)).astype(np.float32) * np.exp(-t * 6.9 / seconds)[:, None]
    ir[: int(.012 * SR)] = 0                                 # pré-délai
    ir /= np.sqrt(np.sum(ir ** 2, axis=0)) * 1.4
    size = 1 << int(np.ceil(np.log2(len(x) + n)))
    y = np.fft.irfft(np.fft.rfft(x, size, axis=0) * np.fft.rfft(ir, size, axis=0), size, axis=0)[:len(x)]
    return y.astype(np.float32)

def write(name, data):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + ".wav")
    pcm = (np.clip(data, -1, 1) * 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())
    return path

def stats(data):
    rms = np.sqrt(np.mean(data ** 2))
    return {"durée_s": round(len(data) / SR, 2), "crête": round(float(np.max(np.abs(data))), 3), "rms_dBFS": round(20 * np.log10(rms + 1e-9), 1),
            "couture": round(float(np.max(np.abs(data[0] - data[-1]))), 3)}
