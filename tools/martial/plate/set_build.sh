# set_build.sh <knight|mail> : shape, shadows, paint, into the game
S=C:/Users/reals/AppData/Local/Temp/claude/s/186614025791/scratchpad; cd $S/work
if [ $1 = knight ]; then export SETDIR=plate SHEET=2048 SHEETNAME=knightplate PYF=knight; else export SETDIR=mailset SHEET=2048 SHEETNAME=normanmail PYF=mail; fi
(../venv/Scripts/python plate/$PYF.py 0 && ../venv/Scripts/python plate/pack.py && bash bl.sh plate/ao.py | grep "mean\|rror" && ../venv/Scripts/python plate/paint.py) 2>&1 | grep -v "hem\|boot" | tail -6
[ $1 = mail ] && find mailset/ktex -name "knightmail_*" -delete
cd ..; b(){ bash gd.sh --headless --script res://tools/build_knight_plate.gd -- $S/work/$SETDIR $1 2>&1 | grep "triangles\|NEXT\|NOT SAVED\|ERROR"; }
b $1; bash gd.sh --headless --import > imp.log 2>&1; b $1; bash gd.sh --headless --import > imp.log 2>&1; echo "import errors $(grep -c ERROR imp.log)"
