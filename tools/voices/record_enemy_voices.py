"""Record every enemy line in data/voice/enemy_lines.json with the local Kokoro voice model.

usage (from the project folder):
  F:/ai/kokoro/venv/Scripts/python.exe -I tools/voices/record_enemy_voices.py F:/ai/kokoro/models . [voice ...]

One file per voice and line: assets/audio/voices/<voice>/<line id>.ogg. A line already recorded with the
same words is skipped (assets/audio/voices/recorded.<voice>.json remembers the words), so after editing
lines only the new ones are made. Name one or more voices to record just those (voices can run side by side).
"""
import json
import sys
from pathlib import Path

import numpy as np
import onnxruntime as ort
import soundfile as sf
from kokoro_onnx import Kokoro

models, project = Path(sys.argv[1]), Path(sys.argv[2])
only = sys.argv[3:]
data = json.loads((project / "data/voice/enemy_lines.json").read_text(encoding="utf-8"))
OUT = project / "assets/audio/voices"
SR = 24000

# Each voice: a blend of the model's voices, moved up or down (semitones), its pace and its rasp.
VOICES = {
    "rogue_a": ({"bm_lewis": 0.7, "am_fenrir": 0.3}, -1.5, 1.08, 0.16),
    "rogue_b": ({"bm_daniel": 0.6, "am_puck": 0.4}, 1.0, 1.16, 0.10),
    "rogue_c": ({"bm_george": 0.5, "am_onyx": 0.5}, -3.0, 1.0, 0.22),
    "rogue_d": ({"bm_fable": 0.7, "am_adam": 0.3}, 0.0, 1.10, 0.14),
    "knight_a": ({"bm_george": 0.8, "bm_lewis": 0.2}, -1.0, 1.0, 0.05),
    "knight_b": ({"bm_daniel": 0.8, "bm_george": 0.2}, -0.5, 1.02, 0.05),
    "knight_c": ({"bm_lewis": 0.5, "am_michael": 0.5}, -2.5, 0.96, 0.10),
}
# How loud it is said: (faster, higher in semitones, drive, peak dB)
LOUD = {"talk": (1.0, 0.0, 0.0, -7.0), "call": (1.08, 0.9, 1.2, -3.0), "shout": (1.14, 2.2, 2.6, -1.0)}

opts = ort.SessionOptions()
opts.intra_op_num_threads = 2
tts = Kokoro.from_session(ort.InferenceSession(str(models / "kokoro-v1.0.onnx"), opts, providers=["CPUExecutionProvider"]),
                          str(models / "voices-v1.0.bin"))


def resample(x, factor):
    m = int(round(len(x) / factor))
    spec = np.fft.rfft(x)
    new = np.zeros(m // 2 + 1, dtype=complex)
    k = min(len(spec), len(new))
    new[:k] = spec[:k]
    return np.fft.irfft(new, m) * (m / len(x))


def eq(x, points):
    n = len(x) + SR // 4
    hz = np.fft.rfftfreq(n, 1 / SR)
    db = np.interp(np.log10(np.maximum(hz, 10.0)), [np.log10(p[0]) for p in points], [p[1] for p in points])
    return np.fft.irfft(np.fft.rfft(x, n) * 10 ** (db / 20), n)[: len(x)]


def rasp(x, amount, rng):
    spec = np.fft.rfft(rng.standard_normal(len(x)))
    hz = np.fft.rfftfreq(len(x), 1 / SR)
    spec[(hz < 25) | (hz > 80)] = 0
    flick = np.fft.irfft(spec, len(x))
    return x * (1.0 + amount * np.clip(flick / (np.std(flick) + 1e-9), -2, 2))


def say(text, name, loud, rng):
    mix, semis, pace, grit = VOICES[name]
    faster, higher, drive, peak = LOUD[loud]
    style = sum(tts.get_voice_style(v) * w for v, w in mix.items()).astype(np.float32)
    factor = 2 ** ((semis + higher) / 12)
    y, sr = tts.create(text, voice=style, speed=float(np.clip(pace * faster / factor, 0.5, 2.0)), lang="en-gb", trim=True)
    assert sr == SR
    y = resample(np.asarray(y, dtype=np.float64), factor)
    if loud == "talk":
        y = eq(y, [(70, -12), (140, 0), (3000, 1), (9000, -3)])
    else:  # a raised voice: thinner below, hard in the middle
        y = eq(y, [(90, -18), (220, -4), (900, 2), (2600, 6 if loud == "shout" else 3), (6000, 1), (10000, -4)])
    y = rasp(y, grit * (1.6 if loud == "shout" else 1.0), rng)
    y /= np.max(np.abs(y)) + 1e-9
    if drive:  # squeezed: every syllable pushed, as when shouting
        y = np.tanh(y * (1.0 + drive)) / np.tanh(1.0 + drive)
    fade = int(SR * 0.01)
    y[:fade] *= np.linspace(0, 1, fade)
    y[-fade:] *= np.linspace(1, 0, fade)
    return y * 10 ** (peak / 20)


def loudness(topic):
    for k, topics in data["loud"].items():
        if topic in topics:
            return k
    return "talk"


def script(style):
    """(line id, words, loudness) for everything this style says."""
    for topic, lines in data["lines"][style].items():
        if topic == "name":
            for i, n in enumerate(data["names"][style]):
                yield f"name_{i}", n + "!", "shout"
                yield f"hail_{i}", n + ".", "talk"
            continue
        for i, text in enumerate(lines):
            yield f"{topic}_{i}", text, loudness(topic)
    for t, talk in enumerate(data["talks"][style]):
        for i, (_who, text) in enumerate(talk):
            yield f"talk{t}_{i}", text, "talk"


for style, names in data["voices"].items():
    for name in names:
        if only and name not in only:
            continue
        folder = OUT / name
        folder.mkdir(parents=True, exist_ok=True)
        note = OUT / f"recorded.{name}.json"
        done = json.loads(note.read_text(encoding="utf-8")) if note.exists() else {}
        made, wanted = 0, {}
        for line_id, text, loud in script(style):
            key = f"{loud}|{text}"
            wanted[line_id] = key
            path = folder / f"{line_id}.ogg"
            if done.get(line_id) == key and path.exists():
                continue
            rng = np.random.default_rng(sum(map(ord, name + line_id)))
            y = say(text, name, loud, rng).astype(np.float32)
            with sf.SoundFile(path, "w", SR, 1, format="OGG", subtype="VORBIS") as f:
                for a in range(0, len(y), 4096):
                    f.write(y[a:a + 4096])
            made += 1
        for old in folder.glob("*.ogg"):
            if old.stem not in wanted:
                print("no longer in the script:", old)
        note.write_text(json.dumps(wanted, indent=0, ensure_ascii=False), encoding="utf-8")
        print(name, "recorded", made, "of", len(wanted), flush=True)
