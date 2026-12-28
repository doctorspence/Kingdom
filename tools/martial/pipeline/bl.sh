#!/bin/bash
"/c/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b -Y --factory-startup --python-exit-code 1 --python "$@" 2>&1 | grep -v -E "^$|Blender quit|^Blender 5|Fra:|Saved:|^Sav"
exit ${PIPESTATUS[0]}
