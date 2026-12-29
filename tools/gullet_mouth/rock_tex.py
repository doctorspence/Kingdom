# The Gullet's rock: a mask for stains, laid over the Poly Haven rock in game/world/mouth/rock.gdshader.
import sys
sys.path.insert(0, "F:/Kingdom-GulletMouth/tools/keep")
from surface import *
# R ochre patches, G dark water runs (long downwards), B broad patches (pale rock, moss, dust)
m = 512
ochre = cloud((m, m), 40, 2.2, 2, 60)
runs = cloud((m, m), 41, 1.7, 3, 90, stretch=(5.0, 1.0))
moss = cloud((m, m), 42, 1.6, 4, 150)
save_png("res://assets/quarry_mouth/rock/stains.png", np.dstack([ochre, runs, moss]))
