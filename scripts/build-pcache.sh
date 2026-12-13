#!/bin/bash
# Test build: the release patches (mesa-rel) plus 0007 (pipeline cache initial data borrowed in place), as out/pcache/Swap2-Turnip-pcache-*.zip
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
source "$here/env.sh"
mkdir -p /mnt/d/Projetos/Jogos/Android/turnip-swap2/out/pcache
SRC=$TS/mesa-rel BUILD=$TS/build-android-rel OUT=/mnt/d/Projetos/Jogos/Android/turnip-swap2/out/pcache \
  bash "$here/build-android.sh" Swap2-Turnip-pcache "Turnip built by Swap2-Native, release patches 0001 0002 0004 0005 and 0007 (pipeline cache read in place)"
