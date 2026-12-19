#!/bin/bash
set -eu
root="${1:-${ANDROID_PRODUCT_OUT:?Pass product output directory}}/recovery/root"
bin="$root/system/bin/fox_audio"
[[ -x "$bin" ]] || bin="$root/sbin/fox_audio"
[[ -x "$bin" ]] || { echo "Missing fox_audio under $root"; exit 1; }
LC_ALL=C readelf -h "$bin" | grep -E 'Machine:.*AArch64'
src=$(dirname "$0")/../recovery/root/system/etc/fox_audio
cmp "$src/probe.sh" "$root/system/etc/fox_audio/probe.sh"
cmp "$src/ping.wav" "$root/system/etc/fox_audio/ping.wav"
echo "fox_audio: ARM64 ELF, probe and WAV present in staged ramdisk"
