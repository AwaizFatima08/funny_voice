#!/usr/bin/env bash
# Play feature graphic (1024x500) from the approved cut-outs in assets/characters/. Run from the project root.
set -euo pipefail
C=assets/characters; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
F=/usr/share/fonts/truetype/noto/NotoSans-Bold.ttf; F2=/usr/share/fonts/truetype/noto/NotoSans-Regular.ttf
cut() { convert "$C/$1_cutout.png" -trim +repage -resize "${2}x${2}" "$T/$3.png"; }
cut 20261126-1459-funny-voice-encoder-icon-03 300 mascot
cut 20261126-1445-funny-voice-encoder-icon-01 150 chipmunk
cut 20261126-1445-funny-voice-encoder-icon-05 140 robot
cut 20261126-1506-funny-voice-encoder-icon-01 135 alien
cut 20261126-1452-funny-voice-encoder-icon-04 135 ghost
cut 20261126-1445-funny-voice-encoder-icon-04 130 monster
# Soft glow behind the mascot, drop shadows under every character.
shadow() { convert "$T/$1.png" \( +clone -background '#00000080' -shadow 60x10+0+10 \) +swap -background none -layers merge +repage "$T/$1s.png"; }
for n in mascot chipmunk robot alien ghost monster; do shadow $n; done
convert -size 1024x500 gradient:'#5B2DB8'-'#1A1036' \
  \( -size 440x440 radial-gradient:'#9C7CF4'-'#1A1036' \) -geometry +580+30 -compose Lighten -composite -compose Over \
  "$T/mascots.png" -geometry +655+80 -composite \
  "$T/chipmunks.png" -geometry +545+300 -composite \
  "$T/robots.png" -geometry +880+10 -composite \
  "$T/aliens.png" -geometry +890+330 -composite \
  "$T/ghosts.png" -geometry +560+25 -composite \
  -font "$F" -fill white -pointsize 76 -annotate +50+212 'Giggle Voice' \
  -fill '#FFD43B' -pointsize 36 -annotate +54+272 'Talk. Laugh. Repeat.' \
  -font "$F2" -fill '#E6DCFF' -pointsize 27 -annotate +54+334 '13 funny voices: chipmunk,' -annotate +54+372 'robot, alien, ghost and more' \
  -alpha off store/feature-graphic.png
identify store/feature-graphic.png
