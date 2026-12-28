"""Puts the game's icons and hero pictures into template.html -> skill_tree_tester.html.
Run: python build_tester.py <folder with hero_<path>.jpg>"""
import base64, json, pathlib, re, sys
here = pathlib.Path(__file__).parent; ui = here.parents[1] / "assets/ui"; heroes = pathlib.Path(sys.argv[1])
src = (here / "template.html").read_text(encoding="utf8")
names = set(re.findall(r'^\["\w+","[^"]+","(\w+)"', src, re.M)); icons = {}
for n in sorted(names):
    icons[n] = (ui / ("abilities" if n.startswith("ability_") else "skills") / f"{n}.svg").read_text(encoding="utf8").strip()
hero = {k: "data:image/jpeg;base64," + base64.b64encode((heroes / f"hero_{k}.jpg").read_bytes()).decode() for k in ("knight", "warrior", "ranger", "assassin")}
out = src.replace("/*ICONS*/", json.dumps(icons)).replace("/*HERO*/", json.dumps(hero))
(here / "skill_tree_tester.html").write_text(out, encoding="utf8"); print(len(icons), "icons", len(out), "bytes")
