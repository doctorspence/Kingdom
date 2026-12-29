"""The Great Keep's studio, queued: one picture run at a time on this PC, and only when there is memory for it.
  python tools/keep/keep.py shoot <shots.json> <out folder> [only=a,b] [stats] [time=0.8] ...   pictures (tests/keep_studio.gd)
  python tools/keep/keep.py paint res://tools/paint_keep_k1.gd [args]     run a texture painter (headless)
  python tools/keep/keep.py import                                        after new or changed pictures
  python tools/keep/keep.py check res://game/world/keep/k1.gd ...          do these scripts parse
  python tools/keep/keep.py sheet <folder of jpgs> <out.png> [columns] [width]   all pictures of a folder on one sheet
  python tools/keep/keep.py py <script.py> [args]                         a sculpting or surface script (tools/keep/sculpt.py, surface.py)
  python tools/keep/keep.py piece <out.jpg> <mesh res://...obj> [more meshes] [paint_a=#A52F35] ...   carved pieces on a turntable, four sides each
  python tools/keep/keep.py mouth [fast] [tag=x] [only=ref,close] [stats] ...    the Gullet's mouth (tests/visual_gullet_mouth.gd)
  python tools/keep/keep.py run <any arguments for Godot>                 anything else, queued
"""
import sys, os, glob, time, threading, subprocess, ctypes, msvcrt, re
R = os.path.abspath(os.path.dirname(os.path.abspath(__file__)) + "/../..").replace("\\", "/"); Q = "F:/kingdom_keep_queue"
os.makedirs(Q, exist_ok=True)
os.environ["APPDATA"] = (R + "-user").replace("/", "\\")
os.environ.setdefault("KINGDOM_TEST_PORT", "31660")
P = os.environ["LOCALAPPDATA"] + "/Microsoft/WinGet/Packages/"
G = sorted(glob.glob(P + "GodotEngine*/Godot*_console.exe"))[-1]
FF = sorted(glob.glob(P + "Gyan.FFmpeg*/ffmpeg-*/bin/ffmpeg.exe"))[-1]
NOISE = re.compile(r"\x1b\[|^\[|Unreferenced static|string_name\.cpp|leaked at exit|still in use at exit|ObjectDB|Vulkan|at: cleanup|at: clear|^\s*$")

class Mem(ctypes.Structure):
    _fields_ = [("n", ctypes.c_ulong), ("load", ctypes.c_ulong)] + [(k, ctypes.c_ulonglong) for k in ("tot", "free", "a", "b", "c", "d", "e")]
def free():
    m = Mem(); m.n = ctypes.sizeof(m); ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(m)); return m.free // 2**20

def lock(name, mb):
    f = open(f"{Q}/{name}.lock", "a+"); t = time.time(); told = False
    while True:   # Windows lets go of the lock by itself when this program ends, however it ends
        try:
            f.seek(0); msvcrt.locking(f.fileno(), msvcrt.LK_NBLCK, 1); break
        except OSError:
            time.sleep(0.7)
            if time.time() - t > 540: sys.exit("the queue is long (9 minutes): run this again")
    gate = open(Q + "/gate.lock", "a+")   # one start at a time, so two do not count on the same free memory
    while True:
        try:
            gate.seek(0); msvcrt.locking(gate.fileno(), msvcrt.LK_NBLCK, 1); break
        except OSError: time.sleep(0.5)
    while os.path.exists(Q + "/PAUSE") or free() < mb:
        if not told: print(f"waiting: paused, or only {free()} MB free of the {mb} needed", flush=True); told = True
        time.sleep(3)
        if time.time() - t > 560: sys.exit("still no room after 9 minutes: run this again")
    g = threading.Timer(7, gate.close); g.daemon = True; g.start()
    return f

def godot(args, lim, keep):
    try:
        out = subprocess.run([G, "--path", R] + args, capture_output=True, timeout=lim, encoding="utf8", errors="replace")
        lines = (out.stdout + out.stderr).splitlines()
    except subprocess.TimeoutExpired as e:
        lines = ((e.stdout or b"").decode("utf8", "replace")).splitlines() + [f"STOPPED after {lim} s"]
    lines = [l for l in lines if not NOISE.search(l)]
    print("\n".join(lines[-keep:]))

m, a = (sys.argv[1], sys.argv[2:]) if len(sys.argv) > 1 else ("", [])
if m == "shoot":
    l = lock("render", 1900); godot(["--position", "-4000,40", "--script", "res://tests/keep_studio.gd", "--"] + a, 280, 70)
elif m == "paint":
    l = lock("small", 900); godot(["--headless", "--script", a[0], "--"] + a[1:], 280, 25)
elif m == "import":
    l = lock("render", 1500); godot(["--headless", "--import"], 280, 12)
elif m == "check":
    l = lock("small", 700)
    godot(["--headless", "--script", "res://tests/keep_check.gd", "--"] + a, 90, 30)
elif m == "py":
    l = lock("sculpt", 1500); e = dict(os.environ, PYTHONPATH=R + "/tools/keep", PYTHONUTF8="1", NUMBA_CACHE_DIR="F:/kingdom_keep_queue/numba", OMP_NUM_THREADS="6", OPENBLAS_NUM_THREADS="6")
    try:
        o = subprocess.run(["F:/AssetStudio/.venv/Scripts/python.exe", "-B"] + a, capture_output=True, encoding="utf8", errors="replace", env=e, timeout=560); print("\n".join((o.stdout + o.stderr).splitlines()[-40:]))
    except subprocess.TimeoutExpired: print("STOPPED after 560 s")
elif m == "piece":
    l = lock("render", 1500); godot(["--position", "-4000,40", "--script", "res://tests/keep_piece.gd", "--"] + a, 120, 20)
elif m == "sheet":
    fs = sorted(glob.glob(a[0] + "/*.jpg")); c = int(a[2]) if len(a) > 2 else 3; w = a[3] if len(a) > 3 else "800"
    lst = f"{Q}/list_{os.getpid()}.txt"; open(lst, "w").write("".join(f"file '{os.path.abspath(f)}'\n".replace("\\", "/") for f in fs))
    subprocess.run([FF, "-y", "-v", "error", "-f", "concat", "-safe", "0", "-i", lst, "-vf", f"scale={w}:-2,tile={c}x{-(-len(fs)//c)}", "-frames:v", "1", a[1]])
    os.remove(lst); print(" ".join(os.path.basename(f)[:-4] for f in fs))
elif m == "mouth":
    l = lock("render", 2000); godot(["--resolution", "1600x900", "--position", "-4000,40", "--script", "res://tests/run.gd", "--", "visual_gullet_mouth"] + a, 200, 40)
elif m == "run":
    l = lock("render", 2400); godot(a, 580, 40)
else:
    print(__doc__)
