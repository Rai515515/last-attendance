#!/usr/bin/env bash
# Copies the matching ambientCG (CC0) NormalGL + Roughness maps into assets/textures as
# <name>_n.jpg / <name>_r.jpg at the same size as the colour map in prepare_textures.sh.
# They feed shaders/baked.gdshader (relief + sheen) and ship with the CC0 colour maps.
set -euo pipefail
cd "$(dirname "$0")/.."
A=_downloads/acg
conv() {  # pack, out name, size
  ffmpeg -y -loglevel error -i "$A/$1/$1_1K-JPG_NormalGL.jpg" -vf "scale=$3:$3" -q:v 4 "assets/textures/$2_n.jpg"
  ffmpeg -y -loglevel error -i "$A/$1/$1_1K-JPG_Roughness.jpg" -vf "scale=$3:$3" -q:v 4 "assets/textures/$2_r.jpg"
}
conv Terrazzo005 terrazzo 1024
conv Plaster001 plaster 512
conv PaintedPlaster010 plaster_old_green 512
conv PaintedPlaster016 plaster_damp 512
conv Wood066 wood_dark 512
conv Wood049 wood_light 512
conv Concrete034 concrete 512
conv Tiles107 tiles_white 512
conv Cork002 cork 256
conv Metal009 steel 256
ls -la assets/textures/*_n.jpg assets/textures/*_r.jpg
