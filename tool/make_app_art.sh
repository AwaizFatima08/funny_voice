#!/usr/bin/env bash
# Builds the app's character art from the registered homidev cut-outs (assets/characters/, see
# assets/ASSET-REGISTER.md): trim the transparent margin, centre on a square with a little air, 384 px WebP.
# The 1024 px originals stay in the repo as the source and are not bundled (Homi, 27 Nov 2026), so
# release-check.sh reports them as "not declared"; that is expected for this app.
# Run from the project root after approving new art:  bash tool/make_app_art.sh
set -euo pipefail
SRC=assets/characters; OUT=assets/app; mkdir -p "$OUT"
art() { # <name> <job-id>
  convert "$SRC/$2_cutout.png" -trim +repage -background none -gravity center \
    -resize 344x344 -extent 384x384 -quality 88 -define webp:alpha-quality=95 "$OUT/$1.webp"
}
art chipmunk   20261126-1445-funny-voice-encoder-icon-01
art helium     20261126-1445-funny-voice-encoder-icon-02
art giant      20261126-1445-funny-voice-encoder-icon-03
art monster    20261126-1445-funny-voice-encoder-icon-04
art robot      20261126-1445-funny-voice-encoder-icon-05
art alien      20261126-1506-funny-voice-encoder-icon-01
art cave       20261126-1452-funny-voice-encoder-icon-01
art underwater 20261126-1452-funny-voice-encoder-icon-02
art radio      20261126-1452-funny-voice-encoder-icon-03
art ghost      20261126-1452-funny-voice-encoder-icon-04
art fast       20261126-1458-funny-voice-encoder-icon-01
art slow       20261126-1459-funny-voice-encoder-icon-01
art reverse    20261126-1459-funny-voice-encoder-icon-02
art mascot     20261126-1459-funny-voice-encoder-icon-03
ls -la "$OUT"
