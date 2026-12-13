#!/bin/bash
# Swap2-Turnip-pvw (rel + 0007 + 0008) against Swap2-Turnip-rel in Castle Town (save copy user1127) and Hyrule Field (user1117), A B A B in each,
# on the aw12 APK already installed. Test app only, save copies.
export MSYS_NO_PATHCONV=1 ANDROID_SERIAL=${ANDROID_SERIAL:?set ANDROID_SERIAL}
S=/d/Projetos/Jogos/Android/turnip-swap2/scripts; O=/d/Projetos/Jogos/Android/turnip-swap2/out
adb shell "grep -c DM_SAVE= /sdcard/Android/data/com.swap2native.test/files/env-0400486024DEC000.txt" | grep -q '^0' || { echo "STOP: the test app's env file forces a save"; exit 1; }
if [ -z "${SKIP_BURGO:-}" ]; then for i in 1 2; do for d in pvw rel; do
  DRV=Swap2-Turnip-$d AREA=burgo RUNS="pa$d$i:DM_VK_MESH_LOG=1" bash $S/phone-aw2-area.sh 2>&1 | grep -E "^####"
done; done; fi
[ -n "${BURGO_REL2:-}" ] && DRV=Swap2-Turnip-rel AREA=burgo RUNS="parel2:DM_VK_MESH_LOG=1" bash $S/phone-aw2-area.sh 2>&1 | grep -E "^####"
for i in 1 2; do for d in pvw rel; do
  DRV=Swap2-Turnip-$d RUNS="pa$d$i:DM_VK_MESH_LOG=1" bash $S/phone-aw2.sh 2>&1 | grep -E "^####"
done; done
adb shell am force-stop com.swap2native.test; adb shell input keyevent KEYCODE_HOME
cd $O/zelda
for d in $(ls -d live-*-aw2-burgo-pa* live-*-aw2-pa* 2>/dev/null); do
  L=$(ls $d/run/*/log.txt 2>/dev/null | head -1); [ -z "$L" ] && { echo "$d no log"; continue; }
  echo "$d | $(grep -a -o 'fps: [0-9.]*' $L | tail -1) | faults $(grep -a -c 'GPU page fault (KGSL): context' $L) stall $(grep -a -c 'GPU hang: gates' $L) lost $(grep -a -ci 'device lost' $L) crash $(grep -a -c 'CRASH sig' $L) | pvtmem max $(grep -a "the driver's own memory bound" $L | grep -o '+[0-9]* KiB' | tr -d '+' | sort -n | tail -1) | GPU $(grep -a -o 'GPU [0-9.]* ms (busy' $L | tail -3 | grep -o '[0-9.]* ms' | tr '\n' ' ')"
done
echo "== pvw areas end $(date +%T)"
