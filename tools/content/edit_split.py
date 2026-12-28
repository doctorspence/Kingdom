"""Cuts an "Opus 5.5 vs 5.6" split-screen Short (1080x1920, 30 fps): the old version of the game on top, the new
one below, the same camera circling the same spot in both. Films come from make_short.ps1 -Mode sweep -Height 960
-Label old55 / new56 with a list of "orbit" lines (tests/content_short.gd). Also makes the thumbnail in the
channel's style: red tag, white word over the old half, yellow word over the new half. Nothing is posted.

"Opus 5.5" must be a build with no Opus 5.6 work in it (eb6a6ef, 20 Dec 2026, is the last one).

  uv run --no-project --with pillow python tools/content/edit_split.py camp|gate [--thumb-only] [--work F:/KingdomCapture/siege_work] [--out <folder>]
"""
import argparse, os, subprocess, sys
from PIL import Image, ImageDraw, ImageEnhance, ImageFont

BEAT = 60.0 / 174.95      # "Epic Boss Battle", Juhani Junkala, CC0; first beat 0.279 s in
MUSIC_START = 0.279
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MUSIC = os.path.join(ROOT, "assets/audio/music/Juhani_Junkala_-_Epic_Boss_Battle_Seamlessly_Looping.wav")
IMPACT = "C:/Windows/Fonts/impact.ttf"
YELLOW = (255, 225, 0)
GRADE = "eq=gamma=1.35:contrast=1.04:saturation=1.15,unsharp=5:5:0.3"  # the same on both halves

# shots: name of the circle, start (s) in the film, length in beats
# thumb: circle, second to take the picture from, zoom, red tag, word on the old half, word on the new half
EDITS = {
    "camp": {"name": "KINGDOM_SiegeCamp_Opus55_vs_56",
             "shots": [("camp_treb", 0, 16), ("camp_line", 0, 14), ("camp_bal", 0, 14), ("camp_east", 0, 14), ("camp_wide", 0, 20)],
             "thumb": ("camp_treb", 2.4, 1.15, "SAME CAMP?", "TOY.", "WAR.")},
    "gate": {"name": "KINGDOM_OutpostGate_Opus55_vs_56",
             "shots": [("gate_wide", 0, 22), ("gate_close", 0, 16), ("gate_ring", 0, 30)],
             "thumb": ("gate_wide", 3.0, 1.0, "SAME GATE?", "STICKS.", "FORTRESS.")},
}


def word(text, size, fill, stroke=(0, 0, 0), width=0, box=None, pad=(26, 12), slant=0.0, border=None):
    """Text as its own picture, with an optional box behind it and a slant."""
    font = ImageFont.truetype(IMPACT, size)
    b = ImageDraw.Draw(Image.new("L", (1, 1))).textbbox((0, 0), text, font=font, stroke_width=width)
    w, h = b[2] - b[0] + 2 * pad[0], b[3] - b[1] + 2 * pad[1]
    im = Image.new("RGBA", (w, h), box or (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    if border:
        d.rectangle((0, 0, w - 1, h - 1), outline=border, width=6)
    d.text((pad[0] - b[0], pad[1] - b[1]), text, font=font, fill=fill, stroke_width=width, stroke_fill=stroke)
    if slant:
        extra = int(h * slant)
        im = im.transform((w + extra, h), Image.AFFINE, (1, slant, -extra, 0, 1, 0), Image.BICUBIC)
    return im


def tags(path):
    """The writing that stays on for the whole film."""
    im = Image.new("RGBA", (1080, 1920), (0, 0, 0, 0))
    ImageDraw.Draw(im).rectangle((0, 955, 1079, 964), fill=YELLOW)
    old = word("OPUS 5.5", 104, "white", box=(0, 0, 0, 235), border="white")
    new = word("OPUS 5.6", 104, "black", box=YELLOW + (255,), border="black")
    im.alpha_composite(old, ((1080 - old.width) // 2, 150))  # clear of the app's own buttons at the very top
    im.alpha_composite(new, ((1080 - new.width) // 2, 1000))
    im.save(path)


def film(work, side, shot):
    f = os.path.join(work, f"{side}_sweep_{shot}.mp4")
    if not os.path.exists(f):
        sys.exit(f"Missing footage: {f} (record it with make_short.ps1 -Mode sweep -Height 960)")
    return f


def ffmpeg(*args, cwd=None):
    subprocess.run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", *args], cwd=cwd, check=True)


def thumb(e, work, out):
    shot, at, zoom, tag, w_old, w_new = e["thumb"]
    im = Image.new("RGBA", (1080, 1920))
    for i, side in enumerate(("old55", "new56")):
        still = os.path.join(work, f"thumb_{side}_{shot}.png")
        ffmpeg("-ss", str(at), "-i", film(work, side, shot), "-frames:v", "1", "-vf", GRADE, still)
        p = Image.open(still).convert("RGB")
        cw, ch = int(1080 / zoom), int(960 / zoom)
        p = p.crop(((1080 - cw) // 2, (960 - ch) // 2, (1080 + cw) // 2, (960 + ch) // 2)).resize((1080, 960), Image.LANCZOS)
        p = ImageEnhance.Contrast(ImageEnhance.Brightness(p).enhance(1.25)).enhance(1.15)  # small and on a phone: brighter
        if side == "new56":
            p = ImageEnhance.Color(p).enhance(1.25)
        im.paste(p, (0, 960 * i))
    ImageDraw.Draw(im).rectangle((0, 952, 1079, 967), fill=YELLOW)
    red = word(tag, 130, "white", box=(214, 20, 28, 255), border="white", slant=0.12).rotate(4, expand=True, resample=Image.BICUBIC)
    im.alpha_composite(red, ((1080 - red.width) // 2, 70))
    a = word("OPUS 5.5", 92, "white", box=(0, 0, 0, 235), border="white")
    b = word("OPUS 5.6", 92, "black", box=YELLOW + (255,), border="black")
    im.alpha_composite(a, (50, 380))
    im.alpha_composite(b, (50, 1690))
    for text, fill, y0, y1 in ((w_old, "white", 540, 930), (w_new, YELLOW, 975, 1375)):
        size = 330
        while True:
            t = word(text, size, fill, width=22, slant=0.14)
            if t.width <= 1040:
                break
            size -= 10
        im.alpha_composite(t, ((1080 - t.width) // 2, y1 - t.height if fill == "white" else y0))
    im.convert("RGB").save(out, quality=93)
    print(out)


def main():
    p = argparse.ArgumentParser()
    p.add_argument("edit", choices=EDITS)
    p.add_argument("--thumb-only", action="store_true")
    p.add_argument("--work", default="F:/KingdomCapture/siege_work")
    p.add_argument("--out", default=os.path.join(os.path.expanduser("~"), "Videos", "Kingdom content"))
    a = p.parse_args()
    e = EDITS[a.edit]
    os.makedirs(a.out, exist_ok=True)
    thumb(e, a.work, os.path.join(a.out, e["name"] + "_thumb.jpg"))
    if a.thumb_only:
        return
    over = os.path.join(a.work, f"split_tags_{a.edit}.png")
    tags(over)
    inputs, graph, t = [], [], 0.0
    for k, (shot, start, beats) in enumerate(e["shots"]):
        d = round(beats * BEAT * 30) / 30
        for side in ("old55", "new56"):
            inputs += ["-ss", f"{start:.3f}", "-t", f"{d + 0.2:.3f}", "-i", film(a.work, side, shot)]
        for j, side in enumerate("ab"):
            graph.append(f"[{2 * k + j}:v]fps=30,tpad=stop_mode=clone:stop_duration=1,trim=duration={d:.4f},setpts=PTS-STARTPTS,format=yuv420p[{side}{k}]")
        graph.append(f"[a{k}][b{k}]vstack[v{k}]")
        t += d
    n = len(e["shots"])
    graph.append("".join(f"[v{k}]" for k in range(n)) + f"concat=n={n}:v=1:a=0,{GRADE}[vc]")
    graph.append(f"[vc][{2 * n}:v]overlay=0:0:format=auto,format=yuv420p[vout]")
    graph.append(f"[{2 * n + 1}:a]aresample=48000,aformat=channel_layouts=stereo,afade=t=out:st={t - 1.2:.3f}:d=1.2,"
                 "loudnorm=I=-14:TP=-1.5:LRA=11,aresample=48000[aout]")
    inputs += ["-i", over, "-ss", str(MUSIC_START), "-t", f"{t + 0.5:.3f}", "-i", MUSIC]
    out = os.path.join(a.out, e["name"] + "_9x16.mp4")
    ffmpeg(*inputs, "-filter_complex", ";".join(graph), "-map", "[vout]", "-map", "[aout]", "-t", f"{t:.3f}",
           "-c:v", "libx264", "-preset", "medium", "-crf", "18", "-profile:v", "high", "-pix_fmt", "yuv420p", "-r", "30",
           "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", out)
    print(f"{out}  {t:.1f} s, {os.path.getsize(out) / 1e6:.1f} MB")


main()
