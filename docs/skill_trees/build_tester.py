"""Puts the game's metalwork (assets/ui/skills/relief) and the empty hall (hall.jpg) into template.html -> skill_tree_tester.html.
Run: python build_tester.py. A new hall.jpg: tests/visual_skill_tree.gd saves tree_hall.png; cut off
its top 71 rows (the menu tabs) and save the rest here as a JPEG."""
import base64, json, pathlib, re
here = pathlib.Path(__file__).parent; ui = here.parents[1] / "assets/ui"
src = (here / "template.html").read_text(encoding="utf8")
def data(path, kind="png"): return f"data:image/{kind};base64," + base64.b64encode(path.read_bytes()).decode()
relief = ui / "skills/relief"
names = sorted(set(re.findall(r'^\["\w+","[^"]+","(\w+)"', src, re.M)))
out = src.replace("/*ICONS*/", json.dumps({n: data(relief / f"{n}.png") for n in names}))
out = out.replace("</style>", f":root{{--rim:url({data(relief / 'medal_rim.png')});--field:url({data(relief / 'medal_field.png')})}}</style>")
out = out.replace("url(/*RIM*/)", "var(--rim)").replace("url(/*FIELD*/)", "var(--field)").replace("/*HALL*/", data(here / "hall.jpg", "jpeg"))
(here / "skill_tree_tester.html").write_text(out, encoding="utf8"); print(len(names), "icons", len(out), "bytes")
