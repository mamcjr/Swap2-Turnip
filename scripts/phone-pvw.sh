#!/bin/bash
# Swap2-Turnip-pvw (rel + patch 0008: A830 per-wave private memory twice per SP) on the aw12 APK already installed: 6 Kokiri runs, as aw11/aw12. Test app only, save copies.
export MSYS_NO_PATHCONV=1 ANDROID_SERIAL=${ANDROID_SERIAL:?set ANDROID_SERIAL}
S=/d/Projetos/Jogos/Android/turnip-swap2/scripts; O=/d/Projetos/Jogos/Android/turnip-swap2/out
apk=D:/Projetos/Jogos/Android/turnip-swap2/out/swap2-native-test-pvw.apk
adb shell am force-stop com.swap2native.test
DRV=Swap2-Turnip-pvw AREA=kokiri ST_OVR=170 KS_OVR="100:A*6/4" RUNS="pvwa:DM_VK_MESH_LOG=1 pvwb:DM_VK_MESH_LOG=1 pvwc:DM_VK_MESH_LOG=1 pvwd:DM_VK_MESH_LOG=1 pvwe:DM_VK_MESH_LOG=1 pvwf:DM_VK_MESH_LOG=1" bash $S/phone-aw2-area.sh 2>&1 | grep -E "^####"
adb shell am force-stop com.swap2native.test
cd $O/zelda
for d in $(ls -d live-*-aw2-kokiri-pvw? 2>/dev/null); do
  L=$(ls $d/run/*/log.txt 2>/dev/null | head -1); [ -z "$L" ] && { echo "$d no log"; continue; }
  echo "$d | $(grep -a -o 'fps: [0-9.]*' $L | tail -1) | $(grep -a -o 'recording [0-9.]* ms' $L | tail -1) | faults $(grep -a -c 'GPU page fault (KGSL): context' $L) stall $(grep -a -c 'GPU hang: gates' $L) lost $(grep -a -ci 'device lost' $L) crash $(grep -a -c 'CRASH sig' $L) | RED $(grep -a '\[RED\]' $L | grep -avc 'not yet on Android')"
done
for d in $(ls -d live-*-aw2-kokiri-pvw? 2>/dev/null); do L=$(ls $d/run/*/log.txt 2>/dev/null | head -1); [ -z "$L" ] && continue
  echo "== $d"; grep -a "the driver's ranges\|the kernel:\|held submissions:\|reset status\|of the traced GPU waits" $L | head -14 | cut -c1-1200
  echo "-- the driver's large BOs: $(grep -a -c "the driver's own memory bound" $L) bound, $(grep -a -c "the driver's own memory unbound" $L) let go; the last 12 before the fault:"
  F=$(grep -a -n 'GPU page fault (KGSL): context' $L | head -1 | cut -d: -f1); [ -n "$F" ] && head -n $F $L | grep -a "the driver's own memory" | tail -12 | cut -c1-200; done
