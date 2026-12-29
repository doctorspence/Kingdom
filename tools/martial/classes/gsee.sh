# gsee.sh <script> <tag> <sheet> [ids]: one picture sheet from the game
timeout 150 /f/Kingdom-Martial-source/human_dec29/gd.sh --resolution 1280x720 --script res://tests/run.gd -- "$@" > /f/Kingdom-Martial-source/classes/g_$1_$3.log 2>&1; grep -E "ERROR|png" /f/Kingdom-Martial-source/classes/g_$1_$3.log | sort -u | head -6
