"""Seamless surfaces for the Great Keep: height first, then colour, all as numpy arrays (h, w) or (h, w, 3), values 0..1.
Run with  python tools/keep/keep.py py <your script.py>.  Draw figures, tracery and patterns with PIL's ImageDraw at 2-4x size and shrink.
    from surface import *
    n = 1024; hgt = ...; save_set("res://assets/castle/keep/k1/flags", colour, hgt, metres=3.0, depth=0.03, rough=...)
makes _c.png (colour, sRGB), _n.png (normals), _r.png (R ambient occlusion, G roughness, B metal) and <name>.tres (StandardMaterial3D, UV in metres / `metres`;
triplanar=True lays it by world position with no UVs)."""
import numpy as np
from numpy.fft import fft2, ifft2, fftfreq
from scipy.ndimage import gaussian_filter, distance_transform_edt, map_coordinates
from scipy.spatial import cKDTree
from PIL import Image, ImageDraw, ImageFilter
import sculpt as _s
save_png = _s.save_png
def rng(seed): return np.random.default_rng(seed)
def lerp(a, b, t): return a + (b - a) * t
def step(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def norm(x): return (x - x.min()) / (np.ptp(x) + 1e-9)
def cloud(shape, seed, slope=1.8, lo=1, hi=1e9, stretch=(1, 1)):   # seamless noise 0..1, mean .5: slope 1 fine and grainy .. 2.5 broad; lo..hi waves per picture
    h, w = shape; fy = fftfreq(h, 1 / h)[:, None] * stretch[0]; fx = fftfreq(w, 1 / w)[None] * stretch[1]; r = np.hypot(fy, fx); a = np.where((r >= lo) & (r <= hi), 1 / np.maximum(r, 1)**slope, 0)
    x = ifft2(fft2(rng(seed).standard_normal(shape)) * a).real; return np.clip(.5 + x / (x.std() * 5 + 1e-9), 0, 1).astype(np.float32)
def warp(img, dx, dy):   # push a picture about by dx, dy pixels, seamlessly
    h, w = img.shape[:2]; y, x = np.mgrid[0:h, 0:w]; c = [y + dy, x + dx]
    return np.stack([map_coordinates(img[..., i], c, order=1, mode="grid-wrap") for i in range(img.shape[2])], -1) if img.ndim == 3 else map_coordinates(img, c, order=1, mode="grid-wrap")
def cells(shape, n, seed, relax=2):   # n seamless stones: (which stone, distance to its edge in pixels)
    h, w = shape; p = rng(seed).random((n, 2)) * (h, w); y, x = np.mgrid[0:h, 0:w]; q = np.c_[y.ravel(), x.ravel()]
    for i in range(relax + 1):
        a = np.concatenate([p + (i_ * h, j * w) for i_ in (-1, 0, 1) for j in (-1, 0, 1)]); d, k = cKDTree(a).query(q, 2); o = k[:, 0] % n
        if i < relax:
            c = q + (p[o] - a[k[:, 0]]); m = np.bincount(o, minlength=n).clip(1); p = np.c_[np.bincount(o, c[:, 0], n) / m, np.bincount(o, c[:, 1], n) / m]
    return o.reshape(shape), ((d[:, 1] - d[:, 0]) * .5).reshape(shape).astype(np.float32)
def courses(shape, rows, per_row, seed, vary=.35):   # squared stones in courses: (which stone, distance to its joint in pixels)
    h, w = shape; r = rng(seed); e = np.cumsum(np.r_[0, 1 + vary * (r.random(rows) - .5)]); e = e / e[-1] * h; idm = np.zeros(shape, int); d = np.zeros(shape, np.float32); y = np.arange(h) + .5; x = np.arange(w) + .5; k = 0
    for i in range(rows):
        s = (y >= e[i]) & (y < e[i + 1]); c = np.cumsum(np.r_[0, 1 + 2 * vary * (r.random(per_row) - .5)]); c = c / c[-1] * w; xs = (x + r.random() * w) % w; j = np.searchsorted(c, xs, "right") - 1
        dx = np.minimum(xs - c[j], c[j + 1] - xs); dy = np.minimum(y[s] - e[i], e[i + 1] - y[s]); d[s] = np.minimum(dx[None], dy[:, None]); idm[s] = k + j; k += per_row
    return idm, d
def per(idm, seed): return rng(seed).random(idm.max() + 1)[idm].astype(np.float32)   # one random number per stone
def normals(h, metres, depth):   # h 0..1 seamless; depth in metres; OpenGL normals like Godot's
    n = h.shape[1]; s = depth * n / metres; dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * .5 * s; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * .5 * s * h.shape[0] / n
    v = np.stack([-dx, dy, np.ones_like(h)], -1); return v / np.linalg.norm(v, axis=-1, keepdims=True)
def hollows(h, px=12):   # ambient occlusion from a height, 0 (deep) .. 1
    a = 0
    for k in (.3, 1, 2.5): a = a + np.clip(gaussian_filter(h, px * k, mode="wrap") - h, 0, 1)
    return np.clip(1 - 2.2 * a, 0, 1)
def rgb(hexa): return np.array([int(hexa.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255
def paint(base, colour, m): return base + (np.asarray(colour, np.float32) - base) * np.asarray(m)[..., None]
def draw(size, scale, fn, bg=0, mode="L"):   # fn(ImageDraw, scale): sharp drawing shrunk to size (w, h); returns 0..1
    im = Image.new(mode, (size[0] * scale, size[1] * scale), bg); fn(ImageDraw.Draw(im), scale); return np.asarray(im.resize(size, Image.LANCZOS), np.float32) / 255
def save_set(name, colour, height, metres=2.0, depth=.02, rough=.9, metal=0.0, triplanar=False, alpha=None, ao=True):
    h = np.asarray(height, np.float32); one = np.ones_like(h); o = hollows(h) if ao else one
    save_png(name + "_c.png", np.dstack([colour, alpha]) if alpha is not None else colour); save_png(name + "_n.png", normals(h, metres, depth) * .5 + .5, normal=True); save_png(name + "_r.png", np.stack([o, one * rough, one * metal], -1))
    ext = "".join(f'[ext_resource type="Texture2D" path="{name}_{k}.png" id="{k}"]\n' for k in "cnr"); u = 1 / metres
    t = f'[gd_resource type="StandardMaterial3D" format=3]\n\n{ext}\n[resource]\nresource_name = "{name.split("/")[-1]}"\nalbedo_texture = ExtResource("c")\nnormal_enabled = true\nnormal_texture = ExtResource("n")\nao_enabled = true\nao_texture = ExtResource("r")\nao_texture_channel = 0\nao_light_affect = 0.4\nroughness_texture = ExtResource("r")\nroughness_texture_channel = 1\nmetallic = {1.0 if np.any(metal) else 0.0}\nmetallic_texture = ExtResource("r")\nmetallic_texture_channel = 2\nmetallic_specular = 0.4\ntexture_filter = 5\nuv1_scale = Vector3({u}, {u}, {u})\n'
    if triplanar: t += "uv1_triplanar = true\nuv1_world_triplanar = true\n"
    if alpha is not None: t += "transparency = 2\nalpha_scissor_threshold = 0.5\n"
    open((name + ".tres").replace("res://", _s.R), "w", newline="\n").write(t); print("made", name, h.shape, flush=True)
