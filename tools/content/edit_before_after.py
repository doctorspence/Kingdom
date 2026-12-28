"""Cuts a before/after Short (1080x1920, 30 fps) from two matched recordings (make_short.ps1 -Mode sweep
-Label before / after). Each shot starts on the old version; on the beat a bright line wipes to the new one
while the camera keeps moving, because both were filmed with the same camera move, frame for frame.
Look: gold header, BEFORE / AFTER tag, big captions (like the "Day 3: Before and After" Short), a CC0 track
at -14 LUFS, the KINGDOM title at the end. The edit is the table in EDITS. Nothing is posted.

  python tools/content/edit_before_after.py camp|gate [--work F:/KingdomCapture/siege_work] [--out <folder>]
"""
import argparse, os, subprocess, sys

BEAT = 60.0 / 174.95      # "Epic Boss Battle", Juhani Junkala, CC0; first beat 0.279 s in
MUSIC_START = 0.279
WIPE = 0.24
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MUSIC = os.path.join(ROOT, "assets/audio/music/Juhani_Junkala_-_Epic_Boss_Battle_Seamlessly_Looping.wav")

# shot, start (s) in the recording, beats of BEFORE, beats of AFTER, caption over BEFORE, caption over AFTER
EDITS = {
    "camp": {"name": "KINGDOM_SiegeCamp_BeforeAfter", "header": "BEFORE / AFTER", "sub": "the siege camp", "end": "WOULD YOU WALK IN?", "shots": [
        ("camp_line", 0.2, 6, 9, "THE WAR CAMP\nWAS A FIELD.", "NOW AN ARMY\nLIVES HERE."),
        ("camp_treb", 0.2, 5, 8, "IT FACED ITS\nOWN CASTLE.", "NOW IT FACES\nYOU."),
        ("camp_ballista", 0.2, 4, 8, "THE BALLISTA.", "NOW IT LOOKS\nLIKE ONE."),
        ("camp_tower", 0.2, 4, 8, "NO WATCHTOWERS.", "NOW THEY SEE\nYOU COMING."),
        ("camp_east", 0.2, 4, 8, "EMPTY GRASS.", "TENTS AND FIRES."),
        ("camp_night", 0.2, 5, 15, "AND AT NIGHT?", "THEY'RE HOME."),
    ]},
    "gate": {"name": "KINGDOM_Outpost_BeforeAfter", "header": "BEFORE / AFTER", "sub": "the outpost gate", "end": "WOULD YOU GO THROUGH?", "shots": [
        ("gate_road", 0.2, 6, 8, "THE LAST GATE\nBEFORE THE CASTLE.", "WE REBUILT IT."),
        ("gate_west", 0.2, 4, 9, "PLAIN BEAMS.", "BOARDS, BRACES,\nSHIELDS."),
        ("gate_up", 0.2, 4, 9, "A LOOSE ROOF.", "A REAL TOWER."),
        ("gate_night", 0.2, 5, 14, "AND AT NIGHT?", "THE LANTERNS\nARE LIT."),
    ]},
}

W = "C\\:/Windows/Fonts/"
STYLE = {
    "header": f"fontfile='{W}palab.ttf':fontsize=88:fontcolor=0xD9A441:borderw=8:bordercolor=black@0.95:shadowy=5:shadowcolor=black@0.6:y=h*0.085",
    "sub": f"fontfile='{W}georgiab.ttf':fontsize=44:fontcolor=white:borderw=5:bordercolor=black@0.92:y=h*0.085+104",
    "big": f"fontfile='{W}georgiab.ttf':fontsize=69:fontcolor=white:borderw=8:bordercolor=black@0.92:shadowy=5:shadowcolor=black@0.5:line_spacing=10:y=h*0.2",
    "tag": f"fontfile='{W}palab.ttf':fontsize=78:fontcolor=0xD9A441:box=1:boxcolor=black@0.72:boxborderw=22:y=h*0.72",
    "title": f"fontfile='{W}palab.ttf':fontsize=146:fontcolor=0xEBE0C7:borderw=9:bordercolor=black@0.95:shadowy=7:shadowcolor=black@0.6:y=h*0.17",
    "small": f"fontfile='{W}georgiab.ttf':fontsize=50:fontcolor=0xEBE0C7:borderw=5:bordercolor=black@0.92:y=h*0.17+190",
}


def main():
    p = argparse.ArgumentParser()
    p.add_argument("edit", choices=EDITS)
    p.add_argument("--work", default="F:/KingdomCapture/siege_work")
    p.add_argument("--out", default=os.path.join(os.path.expanduser("~"), "Videos", "Kingdom content"))
    a = p.parse_args()
    e = EDITS[a.edit]
    inputs, graph, caps, t = [], [], [], 0.0
    n = len(e["shots"])
    for k, (shot, start, b1, b2, old, new) in enumerate(e["shots"]):
        d1, d2 = b1 * BEAT, b2 * BEAT
        for side in ("before", "after"):
            f = os.path.join(a.work, f"{side}_sweep_{shot}.mp4")
            if not os.path.exists(f):
                sys.exit(f"Missing footage: {f} (record it with make_short.ps1 -Mode sweep)")
            inputs += ["-ss", f"{start:.3f}", "-t", f"{d1 + d2 + 0.3:.3f}", "-i", f]
        fix = f"trim=duration={d1 + d2:.4f},setpts=PTS-STARTPTS,fps=30,format=yuv420p,settb=1/30"
        # The new version slides in from the left behind a thin gold line.
        x = f"clip((t-{d1:.4f})/{WIPE},0,1)"
        graph.append(f"[{2*k}:v]{fix}[b{k}];[{2*k+1}:v]{fix}[a{k}];color=0xD9A441:s=10x1920:r=30:d={d1 + d2:.4f}[l{k}];"
                     f"[b{k}][a{k}]overlay=x='-W+W*{x}':y=0:eval=frame:shortest=1[m{k}];"
                     f"[m{k}][l{k}]overlay=x='-10+(W+20)*{x}':y=0:eval=frame:shortest=1,trim=duration={d1 + d2:.4f}[v{k}]")
        end = t + d1 + d2
        last = k == n - 1
        said = end - 8 * BEAT if last else end
        caps += [("big", old, t, t + d1), ("big", new, t + d1 + WIPE / 2, said), ("tag", "BEFORE", t, t + d1), ("tag", "AFTER", t + d1 + WIPE / 2, said)]
        if last:
            caps += [("title", "KINGDOM", said, end), ("small", e["end"], said + 0.4, end)]
            caps += [("header", e["header"], 0, said), ("sub", e["sub"], 0, said)]
        t = end
    graph.append("".join(f"[v{k}]" for k in range(n)) + f"concat=n={n}:v=1:a=0[vc]")
    draw = "eq=gamma=1.44:contrast=1.01:saturation=1.2,unsharp=5:5:0.35"  # the same grade on both sides
    for i, (style, text, s, f) in enumerate(caps):
        name = f"ba_{a.edit}_{i}.txt"
        with open(os.path.join(a.work, name), "w", encoding="utf-8", newline="\n") as fh:
            fh.write(text)
        fade = 0.4 if style == "title" else 0.1
        alpha = "1" if s == 0 else f"min(1,(t-{s:.3f})/{fade})"
        draw += f",drawtext=textfile={name}:expansion=none:text_align=C:x=(w-text_w)/2:{STYLE[style]}:enable='between(t,{s:.3f},{f - 0.001:.3f})':alpha='{alpha}'"
    graph.append(f"[vc]{draw}[vout]")
    inputs += ["-ss", str(MUSIC_START), "-t", f"{t + 0.5:.3f}", "-i", MUSIC]
    graph.append(f"[{2*n}:a]aresample=48000,aformat=channel_layouts=stereo,afade=t=out:st={t - 1.6:.3f}:d=1.6,"
                 "loudnorm=I=-14:TP=-1.5:LRA=11,aresample=48000[aout]")
    with open(os.path.join(a.work, f"ba_{a.edit}_graph.txt"), "w", encoding="utf-8") as fh:
        fh.write(";\n".join(graph))
    os.makedirs(a.out, exist_ok=True)
    out = os.path.join(a.out, e["name"] + "_9x16.mp4")
    subprocess.run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", *inputs, "-/filter_complex", f"ba_{a.edit}_graph.txt",
                    "-map", "[vout]", "-map", "[aout]", "-t", f"{t:.3f}", "-c:v", "libx264", "-preset", "medium", "-crf", "18",
                    "-profile:v", "high", "-pix_fmt", "yuv420p", "-r", "30", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", out],
                   cwd=a.work, check=True)
    cover = out.replace("_9x16.mp4", "_cover.jpg")
    first = e["shots"][0]
    subprocess.run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-ss", f"{(first[2] + 3) * BEAT:.3f}", "-i", out,
                    "-frames:v", "1", "-q:v", "2", cover], check=True)
    print(f"{out}  {t:.1f} s, {os.path.getsize(out) / 1e6:.1f} MB")


main()
