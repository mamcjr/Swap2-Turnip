#!/bin/bash
# The release zip with 0007-0014 (2026-12-13) on the POCO, test app only, save copies: installed as Swap2-Turnip-rel2 (the app's own Swap2-Turnip is left alone),
# the private memory probe and the spill test through its library, a 9-minute idle run at the title (the new build's pipeline cache), then a Kokiri memory run
# and Castle Town. The TU log is streamed to the run folder.
export MSYS_NO_PATHCONV=1 ANDROID_SERIAL=${ANDROID_SERIAL:?set ANDROID_SERIAL}
S=/d/Projetos/Jogos/Android/turnip-swap2/scripts; L=D:/Projetos/Jogos/Android/turnip-swap2/out/rel2-1213; R=D:/Projetos/Jogos/Android/MKWDroid
D=/data/user/0/com.swap2native.test/files/gpu_drivers; P=/data/local/tmp/srtest; N=Swap2-Turnip-rel2
mkdir -p $L/push; : > $L/correctness.txt
wsl -d Ubuntu-26.04 --exec bash -lc 'cd /tmp && rm -rf relz && mkdir relz && cd relz && python3 -c "import zipfile; zipfile.ZipFile(\"/mnt/d/Projetos/Jogos/Android/turnip-swap2/out/Swap2-Turnip-2648b2059f-release.zip\").extractall(\".\")" && sed "s/\"name\": \"Swap2-Turnip\"/\"name\": \"Swap2-Turnip-rel2\"/" meta.json > /mnt/d/Projetos/Jogos/Android/turnip-swap2/out/rel2-1213/push/meta.json && cp libvulkan_freedreno.so /mnt/d/Projetos/Jogos/Android/turnip-swap2/out/rel2-1213/push/'
adb shell "mkdir -p $P/drvrel"
adb push $L/push/meta.json $L/push/libvulkan_freedreno.so $P/drvrel/ >/dev/null
adb shell "chmod 644 $P/drvrel/*; cp $P/drvrel/libvulkan_freedreno.so $P/rel.so; run-as com.swap2native.test sh -c 'mkdir -p files/gpu_drivers/$N && cp $P/drvrel/meta.json $P/drvrel/libvulkan_freedreno.so files/gpu_drivers/$N/ && ls -la files/gpu_drivers/$N'"
adb logcat -c
for w in 384 2176; do for g in 64 4096; do
  out=$(adb shell "cd $P && MESA_SHADER_CACHE_DISABLE=true TU_RUN=1 TU_RUN_GROUPS=$g ./tu_compile ./rel.so probe$w.spv probe$w.layout 2>&1")
  echo "words=$w groups=$g: $(echo "$out" | grep -o 'checked [0-9]* words') $(echo "$out" | grep -o 'result [0-9-]*')"
done; done
for cfg in plain: spill:IR3_SHADER_DEBUG=spillall; do for g in 1 63; do
  e=${cfg#*:}; e=${e//,/ }
  out=$(adb shell "cd $P && env MESA_SHADER_CACHE_DISABLE=true $e TU_RUN=1 TU_RUN_GROUPS=$g ./tu_compile ./rel.so test.spv test.layout 2>&1" | grep -E "^checked" | tr '\n' ' ')
  echo "${cfg%%:*} groups=$g $out" | tee -a $L/correctness.txt
done; done
for g in 1 63; do echo "groups=$g distinct results: $(grep "groups=$g " $L/correctness.txt | grep -o "checked.*word 17: [0-9]*" | sort -u | wc -l) (1 = all equal; sr gave the same)"; grep "groups=$g " D:/Projetos/Jogos/Android/turnip-swap2/out/sr-1213/correctness.txt | grep -o "checked.*word 17: [0-9]*" | sort -u; done
adb logcat -d | grep -a "pvtmem:" | cut -c34-200 | sort | uniq -c
adb logcat -c; adb logcat -s TU:W > $L/tu-logcat.txt 2>/dev/null & LC=$!
python -I $R/dm/tools/android_bench.py --variant "$N:DM_VK_STATS=1,DM_VK_DRIVER=$D/$N" --runs 1 --keys 900:A --start 540 --secs 10 --cool 20 \
  --save-ref /data/local/tmp/s2bench/0400486024DEC000-test1121 --tag rel2-idle --out $L/idle 2>&1 | grep -E "alive" | cut -c1-200
grep -a -E "prewarm: [0-9]+ of" $L/idle/*/log.txt | cut -c1-160
bash $S/phone-kokiri-mem2.sh rel2 $N > $L/kokiri.txt 2>&1
DRV=$N AREA=burgo RUNS="rel2:DM_VK_MESH_LOG=1" bash $S/phone-aw2-area.sh > $L/burgo.txt 2>&1
kill $LC 2>/dev/null
adb shell am force-stop com.swap2native.test; adb shell input keyevent KEYCODE_HOME
echo "== rel2 end $(date +%T)"
