#!/usr/bin/env bash
# Speed + peak RAM on a real phone. Uses the generic whisper-small int8 pack the app already
# downloads: same architecture as the Kurdish fine-tune, so size/speed/RAM are a close proxy.
# Usage: ./android_bench.sh <arm64 sherpa-onnx-offline> <folder with .so> <whisper-small folder> [testset]
set -euo pipefail
BIN=$1 LIBS=$2 MODEL=$3 TS=${4:-testset} D=/data/local/tmp/ckbbench
adb shell "rm -rf $D; mkdir -p $D/lib $D/m $D/wav"
adb push "$BIN" $D/sherpa >/dev/null
for f in "$LIBS"/*.so; do adb push "$f" $D/lib/ >/dev/null; done
for f in small-encoder.int8.onnx small-decoder.int8.onnx small-tokens.txt; do adb push "$MODEL/$f" $D/m/ >/dev/null; done
for f in $(cut -f1 "$TS/manifest.tsv" | head -10); do adb push "$TS/$f" $D/wav/ >/dev/null; done
adb shell "chmod 755 $D/sherpa; cd $D
LD_LIBRARY_PATH=$D/lib ./sherpa --num-threads=4 --whisper-encoder=m/small-encoder.int8.onnx \
  --whisper-decoder=m/small-decoder.int8.onnx --tokens=m/small-tokens.txt \
  --whisper-language=en wav/*.wav >log.txt 2>&1 &
P=\$!; peak=0
while kill -0 \$P 2>/dev/null; do
  v=\$(grep VmHWM /proc/\$P/status 2>/dev/null | tr -dc 0-9); [ \${v:-0} -gt \$peak ] && peak=\$v; sleep 0.2
done
wait \$P || { echo FAILED; tail -20 log.txt; exit 1; }
echo peak_RAM_MB=\$((peak/1024)); grep -E 'RTF|Elapsed' log.txt; du -ch m/* | tail -1
getprop ro.product.model"
