G=/f/Kingdom-Martial-source/human_dec29/gd.sh; cd /f/Kingdom-Martial-source/classes; cp ctex/*.png /f/Kingdom-Martial-Human/assets/characters/hero/cloth/
$G --headless --import > imp.log 2>&1; $G --headless --script res://tools/build_class_look.gd -- F:/Kingdom-Martial-source/classes 2>&1 | grep -E "ERROR|triangles|NOT"; $G --headless --import >> imp.log 2>&1
