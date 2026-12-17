#!/usr/bin/env python3
"""Render the original Color Roll 3D background soundtrack; Python + NumPy + ffmpeg.
All waveforms, rhythm patterns and score data below are authored here. No samples.
"""
import io
import subprocess
import wave
from pathlib import Path

import numpy as np

RATE = 32000
DEST = Path(__file__).resolve().parents[1] / "assets" / "background_audio"
TAU = 2 * np.pi
STYLE = {
    # bpm, beats per bar, bars, lead instrument, relative scale step sequence
    "jungle": (96, 4, 32, "marimba", [0, 2, 4, 7, 9, 12, 14]),
    "space": (72, 4, 24, "glass", [0, 2, 3, 7, 10, 12, 14]),
    "ocean": (48, 2, 32, "piano", [0, 2, 4, 7, 9, 12, 14]),
    "rainbow": (108, 4, 32, "uke", [0, 2, 4, 7, 9, 12, 14]),
    "india": (84, 4, 32, "flute", [0, 2, 4, 6, 7, 9, 11, 12]),
}
ROOT = dict(jungle=60, space=57, ocean=60, rainbow=65, india=62)


class Mix:
    def __init__(self, seconds, seed):
        self.data = np.zeros((round(seconds * RATE), 2), np.float32)
        self.rng = np.random.default_rng(seed)

    def add(self, x, at, gain, pan=0.0, echo=False):
        left = np.sqrt((1 - pan) * 0.5)
        right = np.sqrt((1 + pan) * 0.5)
        self._paste(x, at, gain * left, gain * right)
        if echo:
            for delay, level in ((0.17, .13), (.29, .08), (.53, .045)):
                self._paste(x, at + delay, gain * level * right, gain * level * left)

    def _paste(self, x, at, left, right):
        start = round(at * RATE) % len(self.data)
        offset = 0
        while offset < len(x):
            n = min(len(x) - offset, len(self.data) - start)
            self.data[start:start+n, 0] += x[offset:offset+n] * left
            self.data[start:start+n, 1] += x[offset:offset+n] * right
            start, offset = 0, offset + n

    def voice(self, kind, midi, at, length, gain, pan=0, echo=False):
        t = np.arange(max(2, round(length * RATE)), dtype=np.float64) / RATE
        f = 440 * 2 ** ((midi - 69) / 12)
        p = TAU * t * f
        a = 0.01
        if kind == "marimba":
            x = np.sin(p)*np.exp(-t*5) + .21*np.sin(4.02*p)*np.exp(-t*16)
        elif kind in ("glass", "vibe", "bell", "glock"):
            ratios = {"glass": (2.01, 3.0), "vibe": (4.0, 5.99), "bell": (2.405, 3.18), "glock": (2.76, 5.4)}
            h, k = ratios[kind]
            x = (np.sin(p) + .25 * np.sin(h*p) * np.exp(-t*3) + .08*np.sin(k*p)*np.exp(-t*8))*np.exp(-t*2.5)
        elif kind in ("uke", "pizz", "harp", "sitar", "tanpura"):
            bright = {"uke": .33, "pizz": .19, "harp": .48, "sitar": .71, "tanpura": .51}[kind]
            bend = -2.0 * np.exp(-t*22) if kind == "sitar" else 0
            x = sum(bright**(h-1)*np.sin(h*p+h*bend)*np.exp(-t*(h*.75)) for h in range(1, 8))
            x *= np.exp(-t*(2 if kind in ("uke","pizz") else .6))
        elif kind == "flute":
            p = p + .12 * np.sin(5.0*TAU*t) * (1-np.exp(-t*5))
            x = np.sin(p) + .16*np.sin(2*p) + .055*np.sin(3*p) + .035*self.rng.uniform(-1,1,len(t))
            a = .08
        elif kind == "piano":
            x = sum(g*np.sin(p*n*(1+.0009*n))*np.exp(-t*(1.9+n*.7)) for n,g in enumerate((1,.40,.13,.05),1))
            x += .09*np.sin(p*1.002)*np.exp(-t*3)
        elif kind in ("pad", "strings"):
            a = .38
            x = sum((np.sin(p*n*.998) + np.sin(p*n*1.002))*g for n,g in enumerate((.48,.16,.06,.025),1))
            x *= .83+.17*np.sin(TAU*.29*t)
        elif kind == "bass":
            x = (.91*np.sin(p) + .09*np.sin(2*p))*np.exp(-t*2)
        elif kind in ("drum", "tabla"):
            p = p + 7*(1-np.exp(-t*29))
            x = (np.sin(p) + (.38 if kind == "tabla" else .16) * np.sin(p*2.4))*np.exp(-t*13)
        else:
            noise = self.rng.uniform(-1,1,len(t))
            x = np.concatenate(([0.0], np.diff(noise))) * np.exp(-t*43)
        x *= np.clip(t/a,0,1) * np.clip((length-t)/min(.24, length*.4),0,1)
        self.add(x, at, gain, pan, echo)

    def encode(self, filename, peak, quality="2", seam_ms=0):
        if seam_ms:
            samples = round(RATE * seam_ms / 1000)
            ramp = np.sin(np.linspace(0, np.pi/2, samples, dtype=np.float32)) ** 2
            self.data[:samples] *= ramp[:, None]
            self.data[-samples:] *= ramp[::-1, None]
            if filename.endswith("-air.ogg"):
                self.data[:64] = 0
                self.data[-64:] = 0
        peak_current = np.max(np.abs(self.data))
        if peak_current == 0:
            raise ValueError(filename)
        blob = io.BytesIO()
        with wave.open(blob, "wb") as wav:
            wav.setparams((2, 2, RATE, 0, "NONE", "not compressed"))
            wav.writeframes(np.rint(self.data * (32767 * peak / peak_current)).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-f", "wav",
                        "-i", "pipe:0", "-c:a", "libvorbis", "-q:a", quality, str(DEST / filename)],
                        input=blob.getvalue(), check=True)


def compose(theme, seed):
    bpm, meter, bars, lead, scale = STYLE[theme]
    beat = 60 / bpm
    span = beat * meter
    mix = Mix(span*bars, seed)
    root = ROOT[theme]
    phrase_roots = [0, -3, 5, 7, 0, 5, -3, 7]  # I / vi / IV / V with a changed B section
    if theme == "space":
        phrase_roots = [0, -2, -4, 3, -2, -4, 3, -2]
    if theme == "india":
        phrase_roots = [0]*8
    motif = [0, 1, 2]
    for b in range(bars):
        phase = b % 4
        period = b // 4
        at = b*span
        base = phrase_roots[period]
        def voice(kind, note, tick, beats, gain, pan=0., echo=True):
            mix.voice(kind, note, at+tick*beat, beats*beat, gain, pan, echo)
        def tune(kind, riff, octave=0):
            for tick, degree, beats, gain in riff:
                voice(kind, root+base+scale[degree]+octave, tick, beats, gain, .10)
        if theme == "jungle":
            voice("bass", root+base-24, 0, 1.65, .17, echo=False)
            voice("bass", root+base-17, 2.5, .78, .095, echo=False)
            for tick in (0, 1.5, 2.75):
                voice("drum", 38+(8 if tick else 0), tick, .49, .091, -.15, False)
            for tick in (.5, 2, 3.5):
                voice("shaker", 70, tick, .22, .023, .35, False)
            if phase == 0:
                tune(lead, [(0, motif[0], .75, .31), (.75, motif[1], .62, .25), (1.5, motif[2], 1.48, .29)])
            elif phase == 1:
                tune(lead, [(0, 4 if period < 4 else 5, .85, .27), (1.75, 2, .69, .25), (2.5, 1, .73, .23)])
            elif phase == 2:
                tune("flute", [(.5, 2, 1.05, .20), (2, 4 if period in (1,4,6) else 3, 1.32, .21)])
            else:
                tune("flute", [(0, 3, .72, .20), (1, 1, .88, .17), (2.1, 0, 1.3, .17)])
        elif theme == "space":
            # Long chord tails cross the boundary using Mix's circular paste.
            if phase % 2 == 0:
                for idx, d in enumerate((0,3,7,10) if period < 3 else (0,3,7,14)):
                    voice("pad", root+base+d-12, 0, 8.65, .068, .28*(idx-1.5))
            for tick in (0, 2):
                voice("bass", root+base-24, tick, 1.45, .115, echo=False)
            notes = [[(1,0), (2,1), (3,2)], [(1.5,3)], [(.5,4),(2.75,5)], [(0,3),(2,1)]][phase]
            tune(lead, [(tick, (degree+1 if phase in (1,2) and period >= 3 else degree), 2.35, .22) for tick,degree in notes], 12)
            if b % 8 == 7:
                voice("bell", root+base+19, 1, 4, .116, -.38)
        elif theme == "ocean":
            # beat == dotted quarter; three eighth-note subdivisions per beat.
            if phase % 2 == 0:
                for d in (0,4,7):
                    voice("strings", root+base+d-12, 0, 4.4, .071, (d-4)*.09)
            for tick, d in ((1/3,0),(2/3,7),(4/3,12),(5/3,16)):
                voice("harp", root+base+d-12, tick, 1.51, .081, -.26)
            if phase == 0:
                tune(lead, [(0,0,.8,.29),(2/3,1,.8,.21),(1,2,.92,.27)])
            else:
                tune("vibe" if phase == 2 else lead, [(0, (phase+1+(period>=4))%6, .98,.23),(1, (3-phase+(period>=4))%5,1.2,.20)])
        elif theme == "rainbow":
            for tick, d, g in ((0,0,.14),(1.5,7,.08),(2.5,12,.116)):
                voice("bass", root+base+d-24, tick, .85, g, echo=False)
            for tick in (.5, 1.5, 2.5, 3.5):
                for i, d in enumerate((0,4,7)):
                    voice("uke", root+base+d-12, tick+i*.021, .58, .075, -.36)
            for tick in (1, 3):
                voice("brush", 65, tick, .28, .024, .34, False)
            patterns = [[(0,0),(.75,1),(1.5,2),(3,3)],[(.25,4),(1.25,3),(2.25,1)],[(0,2),(.5,3),(2,4)],[(0,3),(1.75,2),(2.75,0)]]
            tune("pizz", [(tick, min(5,d+(period>=4 and phase in (1,2))), .83, .20) for tick,d in patterns[phase]])
            if period % 4 == 3 and phase == 3:
                tune("glock", [(2,1,.6,.138),(2.5,2,.7,.12),(3.25,4,.8,.10)], 12)
        else:
            for tick, d in zip((0,1,2,3),(7,0,0,-12)):
                voice("tanpura", root+d-12, tick, 2.4, .137 if tick == 0 else .099, -.21)
            if b >= 2 and b not in (16,17,18,19):
                # 8 beats across two measures; emphasize sama and the contrasting fifth beat.
                pattern = [(0,43,.16),(.75,55,.084),(1.5,48,.103),(2,43,.137),(3,57,.091),(3.5,51,.07)] if b % 2 == 0 else [(0,55,.09),(.5,58,.051),(1.5,51,.107),(2,43,.145),(2.75,54,.066),(3.5,50,.079)]
                for tick, note, gain in pattern:
                    voice("tabla", note, tick, .62, gain, .21, False)
            if b >= 1:
                riffs = [[(0,0,.92,.24),(1,1,.82,.22),(2,2,1.54,.25)],[(0,4,1.55,.25),(1.75,3,.83,.21),(2.75,2,1.04,.21)],[(0,5 if period >= 4 else 4,1.7,.22),(2,3,1.42,.20)],[(.25,2,.86,.18),(1.25,1,.72,.16),(2,0,1.34,.19)]]
                tune("sitar" if phase == 3 else lead, riffs[phase])
    mix.encode(f"{theme}-music.ogg", .54)
    win = Mix(1.55, seed)
    for ix, d in enumerate((0,1,2)):
        win.voice(lead, root+scale[d]+(12 if theme == "space" else 0), .058 + ix*.148, .86, .36, (ix-1)*.24, True)
    win.voice("glass" if theme == "space" else "vibe", root+scale[4], .415, .7, .12, -.3, True)
    win.encode(f"{theme}-win.ogg", .42, "3", 9)


def ambience(theme, seed):
    mix = Mix(23.0, seed)
    n = len(mix.data)
    t = np.arange(n)/RATE
    # FFT bins correspond to whole cycles of the exact three-layer loop.
    hz = np.fft.rfftfreq(n, 1/RATE)
    filters = dict(jungle=(260,1300), space=(42,150), ocean=(82,360), rainbow=(100,460), india=(180,770))
    lower, upper = filters[theme]
    for c in (-.58,.58):
        noise = np.fft.rfft(mix.rng.normal(size=n))
        band = ((hz/lower)**2/(1+(hz/lower)**2))/(1+(hz/upper)**2)
        current = np.fft.irfft(noise*band, n)
        swell = .65+.12*np.sin(TAU*t/23+c)+.18*np.sin(2*TAU*t/23-c)
        x = current*swell
        if theme == "space":
            x += .046*np.sin(TAU*(1080/23)*t+c)*swell
        mix.add(x, 0, .56, c)
    mix.encode(f"{theme}-air.ogg", .40, "1", 8)
    fx = Mix(1.31, seed)
    if theme in ("jungle","india"):
        for start, high in ((.08,1350),(.25,1820),(.43,1530)) if theme == "jungle" else ((.12,1110),(.37,1430)):
            tt=np.arange(round(.16*RATE))/RATE
            env=np.sin(np.pi*tt/.16)**2
            fx.add(env*np.sin(TAU*(high*tt+1050*tt*tt+1.7*np.sin(15*TAU*tt))), start,.56, -.28, True)
    elif theme == "ocean":
        for start, pitch in ((.08,76),(.27,69),(.42,81)):
            fx.voice("drum",pitch,start,.15,.32,-.3+start,False)
    elif theme == "rainbow":
        for start, pitch in ((.06,83),(.24,86)):
            fx.voice("glock",pitch,start,.68,.28,.26,True)
    else:
        tt=np.arange(round(1.1*RATE))/RATE
        hiss=fx.rng.normal(size=len(tt))*.19
        x=(np.sin(TAU*(270*tt-80*tt*tt))*.19+hiss)*np.sin(np.pi*tt/1.1)**3
        fx.add(x[:len(x)//2],.02,.6,-.64)
        cross=x.copy()
        cross[:len(x)//2] *= np.linspace(0,1,len(x)//2)
        fx.add(cross,.02,.52,.64)
    fx.encode(f"{theme}-accent.ogg", .32, "1", 9)


if __name__ == "__main__":
    DEST.mkdir(parents=True, exist_ok=True)
    for i, theme in enumerate(STYLE):
        compose(theme, 907+i)
        ambience(theme, 8530+i)
        print(theme, flush=True)
