#!/bin/sh
# Cross-compiles tonictac on Linux into a 32-bit Windows .exe (run it with Wine).
# Needs the MinGW cross-compiler (i686-w64-mingw32-gcc).
#
# Usage: ./build.sh <output.exe> [extra gcc flags...]
#   e.g. ./build.sh /tmp/tonictac.exe
#        ./build.sh /tmp/tonictac_legacy.exe -DTONICTAC_LEGACY_APM_CHANNELS
set -eu

[ $# -ge 1 ] || { echo "usage: $0 <output.exe> [extra gcc flags...]" >&2; exit 2; }
out=$1; shift

here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# Import libraries for the two game DLLs, generated from their export lists.
i686-w64-mingw32-dlltool -d "$here/APMmxBVR.def" -l "$tmp/APMmxBVR.a"
i686-w64-mingw32-dlltool -d "$here/MPGMXBVR.def" -l "$tmp/MPGMXBVR.a"

# The source is 1990s-style C. -std=gnu89 -fpermissive lets a current gcc accept it.
i686-w64-mingw32-gcc -s -Os -std=gnu89 -fpermissive -w "$@" \
	"$here/tonictac_lib.c" "$here/_snd_dll_link.c" \
	-o "$out" "$tmp/APMmxBVR.a" "$tmp/MPGMXBVR.a" -lkernel32 -luser32
