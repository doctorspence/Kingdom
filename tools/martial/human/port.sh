#!/bin/bash
# port.sh <out> <tag> [codes...]: three views of each face in the game, side by side
cd /f/Kingdom-Martial-source/human_dec29; o=$1; t=$2; shift 2; S=appdata/Godot/app_userdata/Kingdom/shots; rm -f $S/portrait_${t}_*.png
./gd.sh --resolution 1280x960 --script res://tests/run.gd -- visual_martial $t portrait "$@" > $t.log 2>&1; grep "ERROR\|SCRIPT" $t.log | sort -u | head -5
../venv/Scripts/python -c "
import glob,sys,re; from PIL import Image; import numpy as np
f=sorted(glob.glob('$S/portrait_${t}_*.png'),key=lambda p:int(re.findall(r'_(\d+)\.png',p)[0])); w=int('${W:-600}'); I=[np.asarray(Image.open(p).convert('RGB').resize((w,w*5//4))) for p in f]; c=int('${C:-3}'); I+=[I[0]*0]*(-len(I)%c); Image.fromarray(np.vstack([np.hstack(I[i:i+c]) for i in range(0,len(I),c)])).save('shots/$o.png')"
