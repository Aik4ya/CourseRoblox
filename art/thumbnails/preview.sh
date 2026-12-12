#!/bin/bash
# Aperçus rapides : preview.sh <échelle> <échantillons> scène:forme ...
B="/c/Program Files/Blender Foundation/Blender 5.3/blender.exe"; s=$1; n=$2; shift 2
for t in "$@"; do "$B" -b --factory-startup --python art/thumbnails/scenes.py -- ${t%:*} ${t#*:} $s $n 2>&1 | grep "Error\|Traceback\|scenes.py\|thumbkit.py"; done; true
