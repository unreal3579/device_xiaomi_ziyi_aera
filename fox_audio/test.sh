#!/bin/bash
set -eu
cd "$(dirname "$0")"
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
gcc -Wall -Wextra -Werror fox_audio.c -ldl -o "$t/fox_audio"
gcc -shared -fPIC mock.c -o "$t/libagm.so"
export LD_LIBRARY_PATH="$t"
"$t/fox_audio" --check ../recovery/root/system/etc/fox_audio/ping.wav
head -c 100 ../recovery/root/system/etc/fox_audio/ping.wav > "$t/bad"
if "$t/fox_audio" --check "$t/bad"; then exit 1; fi
"$t/fox_audio" --probe
head -c 16 /dev/zero > "$t/md"
play_test() { "$t/fox_audio" --play ../recovery/root/system/etc/fox_audio/ping.wav "$1" 1 1 16 "$t/md" "$t/md" -; }
play_test test
if play_test mic; then exit 1; fi
if FAIL_WRITE=1 play_test test; then exit 1; fi
echo PASS
