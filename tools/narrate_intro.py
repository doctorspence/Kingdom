"""Record the KINGDOM opening narration with Kokoro and time it to the camera route.

usage: python -I narrate.py <models dir> <intro_route.gd> <out dir>
"""
import re
import sys
from pathlib import Path

import numpy as np
import soundfile as sf
from kokoro_onnx import Kokoro

models, route, out = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3])
out.mkdir(parents=True, exist_ok=True)

# --- the picture: shot windows from the route file -------------------------------------------
shots, name, t = [], None, 0.0
for line in route.read_text(encoding="utf-8").splitlines():
    m = re.search(r'"name": "(\w+)".*?"pre": ([\d.]+)', line)
    if m:
        if name:
            shots.append((name, t))
        name, t = m.group(1), float(m.group(2))
        continue
    k = re.match(r"\t+\[\s*[^,\[\]]+,\s*[^,\[\]]+,\s*[^,\[\]]+,\s*([\d.]+)", line)
    if k and name:
        t += float(k.group(1))
shots.append((name, t))
at = 0.0
for n, d in shots:
    print(f"shot {n:10s} {at:5.1f} - {at + d:5.1f}")
    at += d
TOTAL = at
print(f"picture {TOTAL:.2f} s")

# --- the script: (earliest start s, [(phrase, speed, pause after s, loudness dB)]) -----------
LINES = [
    (2.6,  [("Beneath Highcrown,", 0.84, 0.45, -1.0), ("something is kept.", 0.76, 0.0, -2.0)]),
    (6.7,  [("The Order says it is nothing.", 0.90, 0.40, -1.0), ("The Order guards it well.", 0.80, 0.0, 0.0)]),
    (12.0, [("Every castle has its drains.", 0.86, 0.50, -1.0), ("Not all that lies in them", 0.82, 0.35, -2.0),
            ("is dead.", 0.70, 0.0, -1.0)]),
    (20.4, [("Above, the White Knights keep their vows", 0.88, 0.15, 0.5), ("in clean ivory.", 0.78, 0.0, -0.5)]),
    (29.4, [("They call it order.", 0.76, 0.0, 0.0)]),
    (35.4, [("Order has walls.", 0.86, 0.60, 0.5), ("Order has crossbows.", 0.80, 0.0, 1.0)]),
    (43.0, [("And those who kneel", 0.84, 0.50, -0.5), ("are allowed to live beneath them.", 0.84, 0.0, -1.5)]),
    (50.4, [("You never knelt.", 0.76, 0.70, 1.5), ("No banner will claim you.", 0.84, 0.0, 0.0)]),
    (56.4, [("Only the old shrines", 0.82, 0.20, -1.5), ("will take you back.", 0.76, 0.0, -2.0)]),
    (60.9, [("The road north", 0.78, 0.25, 0.0), ("is waiting.", 0.68, 0.0, -0.5)]),
]

# --- the voices: a blend of Kokoro voices, lowered, aged and put in a stone room -------------
TAKES = {
    "A_old_wizard": {"mix": {"bm_george": 0.55, "bm_lewis": 0.45}, "semitones": -1.5, "grit": 0.08, "room": -29.0},
    "B_deep_gravel": {"mix": {"bm_lewis": 0.65, "am_onyx": 0.35}, "semitones": -2.0, "grit": 0.12, "room": -31.0},
    "C_warm_storyteller": {"mix": {"bm_fable": 0.50, "bm_george": 0.50}, "semitones": -1.8, "grit": 0.06, "room": -25.0, "pace": 1.08},
}
SR = 24000
rng = np.random.default_rng(7)
tts = Kokoro(str(models / "kokoro-v1.0.onnx"), str(models / "voices-v1.0.bin"))


def resample(x, factor):
    """Play x at `factor` times its speed (below 1: lower and longer), band-limited."""
    n = len(x)
    m = int(round(n / factor))
    spec = np.fft.rfft(np.pad(x, (0, 0)))
    new = np.zeros(m // 2 + 1, dtype=complex)
    k = min(len(spec), len(new))
    new[:k] = spec[:k]
    return np.fft.irfft(new, m) * (m / n)


def gain_curve(x, points):
    """Smooth EQ: points = [(hz, dB)], applied in the frequency domain."""
    n = len(x) + SR // 2
    spec = np.fft.rfft(x, n)
    hz = np.fft.rfftfreq(n, 1 / SR)
    lf = np.log10(np.maximum(hz, 10.0))
    db = np.interp(lf, [np.log10(p[0]) for p in points], [p[1] for p in points])
    return np.fft.irfft(spec * 10 ** (db / 20), n)[: len(x)]


def grit(x, amount):
    """A little rasp: the level flickers irregularly, as an old throat does, plus soft drive."""
    n = len(x)
    noise = rng.standard_normal(n)
    spec = np.fft.rfft(noise)
    hz = np.fft.rfftfreq(n, 1 / SR)
    spec[(hz < 25) | (hz > 75)] = 0
    flick = np.fft.irfft(spec, n)
    flick /= np.std(flick) + 1e-9
    y = x * (1.0 + amount * np.clip(flick, -2.0, 2.0))
    peak = np.max(np.abs(y)) + 1e-9
    drive = 1.0 + 3.0 * amount
    return np.tanh(y / peak * drive) / np.tanh(drive) * peak


def room(dry, wet_db):
    """A stone hall: two different decaying tails, left and right."""
    length = int(SR * 1.9)
    t = np.arange(length) / SR
    chans = []
    for ch in range(2):
        ir = rng.standard_normal(length) * np.exp(-t * 6.9 / 1.3)
        ir = gain_curve(ir, [(80, -9), (250, 0), (2000, -3), (5000, -12), (11000, -28)])
        pre = int(SR * (0.028 + 0.009 * ch))
        ir[:pre] = 0
        for delay, level in ((0.017, 0.5), (0.031, 0.35), (0.047, 0.25)):
            ir[int(SR * (delay + 0.004 * ch))] += level * 3
        ir /= np.sqrt(np.sum(ir ** 2))
        n = len(dry) + length
        wet = np.fft.irfft(np.fft.rfft(dry, n) * np.fft.rfft(ir, n), n)[: len(dry)]
        chans.append(dry + wet * 10 ** (wet_db / 20) * 1.6)
    return np.stack(chans, axis=1)


def speak(text, voice, speed, factor):
    # Spoken faster by 1/factor, then lowered by the same, so the pace stays as written.
    y, sr = tts.create(text, voice=voice, speed=float(np.clip(speed / factor, 0.5, 2.0)), lang="en-gb", trim=True)
    assert sr == SR, sr
    y = resample(np.asarray(y, dtype=np.float64), factor)
    fade = int(SR * 0.012)
    y[:fade] *= np.linspace(0, 1, fade)
    y[-fade:] *= np.linspace(1, 0, fade)
    return y


for take, cfg in TAKES.items():
    voice = sum(tts.get_voice_style(v) * w for v, w in cfg["mix"].items()).astype(np.float32)
    factor = 2 ** (cfg["semitones"] / 12)
    track = np.zeros(int(round(TOTAL * SR)) + SR * 8)
    end = 0.0
    print(f"\n== {take}")
    for i, (start, phrases) in enumerate(LINES):
        parts = []
        for text, speed, pause, db in phrases:
            y = speak(text, voice, speed * cfg.get("pace", 1.0), factor)
            y *= 0.085 / (np.sqrt(np.mean(y ** 2)) + 1e-9) * 10 ** (db / 20)
            parts += [y, np.zeros(int(SR * pause))]
        line = np.concatenate(parts)
        begin = max(start, end + 0.55 if i else start)
        a = int(begin * SR)
        track[a:a + len(line)] += line
        end = begin + len(line) / SR
        late = f"  (late by {begin - start:.1f})" if begin > start + 0.05 else ""
        print(f"  {begin:5.1f} - {end:5.1f}  {' '.join(p[0] for p in phrases)}{late}")
    # The file must not run longer than the picture, or the camera slows down to match it.
    length = int((TOTAL - 0.15) * SR)
    spill = max(0.0, end - length / SR)
    print(f"  speech ends {end:.2f}, file {length / SR:.2f}, cut off {spill:.2f} s")
    track = track[:length]
    track = gain_curve(track, [(35, -30), (60, -6), (110, 3.0), (220, 1.5), (600, -1.0), (2500, 1.0), (5000, -1.0), (9000, -4.0)])
    track = grit(track, cfg["grit"])
    stereo = room(track, cfg["room"])
    tail = int(SR * 0.4)
    stereo[-tail:] *= np.linspace(1, 0, tail)[:, None]
    # Soft limit the loudest syllables, then normalise to -1.5 dBFS.
    ref = np.percentile(np.abs(stereo), 99.7)
    stereo = np.tanh(stereo / (ref * 1.6))
    stereo *= 10 ** (-1.5 / 20) / np.max(np.abs(stereo))
    loud = stereo[np.abs(stereo[:, 0]) > 0.02]
    print(f"  peak {20 * np.log10(np.max(np.abs(stereo))):.1f} dBFS, speech rms {20 * np.log10(np.sqrt(np.mean(loud ** 2))):.1f} dBFS")
    sf.write(out / f"{take}.mp3", stereo.astype(np.float32), SR, format="MP3")
    with sf.SoundFile(out / f"{take}.ogg", "w", SR, 2, format="OGG", subtype="VORBIS") as f:
        for a in range(0, len(stereo), 4096):  # in blocks: one huge write can crash libsndfile's Vorbis
            f.write(stereo[a:a + 4096].astype(np.float32))
