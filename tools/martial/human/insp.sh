#!/bin/bash
# insp.sh <tag> <out> <cols> <view...>
cd /f/Kingdom-Martial-source/human_dec29; t=$1; o=$2; c=$3; shift 3; ./gd.sh --resolution 1080x1350 res://tools/character_inspection.tscn -- shots $t "$@" > insp_$t.log 2>&1; grep "ERROR" insp_$t.log | sort -u | head -4
../venv/Scripts/python - $t $o $c "$@" <<'P'
import sys; from PIL import Image; import numpy as np
t,o,c,*v=sys.argv[1:]; c=int(c); w=2000//c; I=[np.asarray(Image.open(f'appdata/Godot/app_userdata/Kingdom/shots/inspect_{t}_{x}.png').resize((w,w*5//4))) for x in v]; I+=[I[0]*0]*(-len(I)%c); Image.fromarray(np.vstack([np.hstack(I[i:i+c]) for i in range(0,len(I),c)])).save(f'shots/{o}.png')
P
