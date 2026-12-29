#!/bin/bash
# rebuild.sh: export -> new pictures imported -> martial_face.res
cd /f/Kingdom-Martial-source/human_dec29; ../venv/Scripts/python export_head.py >/dev/null || exit 1
B="./gd.sh --headless --script res://tools/build_martial_head.gd -- F:/Kingdom-Martial-source/human_dec29/game"
if $B 2>&1 | tee r.log | grep -q NEXT; then ./gd.sh --headless --import >imp.log 2>&1; $B > r.log 2>&1; if grep -q NEXT r.log; then ./gd.sh --headless --import >imp.log 2>&1; $B > r.log 2>&1; fi; fi; grep -i "error\|NEXT" r.log
