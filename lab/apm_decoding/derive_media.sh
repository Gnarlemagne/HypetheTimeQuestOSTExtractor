#!/bin/sh
# Regenerates the audio files in this lab. They are not tracked in git: every
# one is derived from the game files in game_files/ by running tonictac (built
# from tonictac_lib/) under Wine.
#
# Needs: wine, i686-w64-mingw32-gcc, and the game extracted to game_files/fr/.
# Usage: ./derive_media.sh
set -eu

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
game=$repo/game_files/fr
sound=$game/Gamedata/World/Sound

[ -d "$sound" ] || { echo "game files not found at $game" >&2; exit 1; }

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# Two builds of tonictac: with the channel-count fix, and without it.
"$repo/tonictac_lib/build.sh" "$work/tonictac_corrected.exe"
"$repo/tonictac_lib/build.sh" "$work/tonictac_current.exe" -DTONICTAC_LEGACY_APM_CHANNELS

# tonictac finds the game's DLLs and its input beside itself, and writes
# <name>.wav into the directory it is run from.
cp "$game/dll/APMmxBVR.dll" "$game/dll/MPGMXBVR.dll" "$work/"

# decode <build> <file.apm> <output dir>
decode() {
	cp "$sound/$2" "$work/$2"
	(cd "$work" && WINEDEBUG=-all wine "tonictac_$1.exe" a "$2" >/dev/null 2>&1) || true
	rm -f "$work/$2"
	wav=$work/${2%.*}.wav
	[ -f "$wav" ] || { echo "failed to decode $2 with the $1 build" >&2; exit 1; }
	mkdir -p "$3"
	mv "$wav" "$3/"
}

# 1 if the .apm file is mono (channel count is the 16-bit value at offset 2).
channels() { od -An -tu2 -j2 -N2 "$1" | tr -d ' '; }

# tonictac_output/: the first files looked at.
for f in Rien.apm AmbSilen.apm Achat.apm Glouac3.apm; do
	decode corrected "$f" "$here/tonictac_output"
done

# mono_comparison/: every mono .apm, decoded by both builds.
for path in "$sound"/*.apm; do
	f=$(basename "$path")
	[ "$(channels "$path")" = 1 ] || continue
	decode current   "$f" "$here/mono_comparison/current"
	decode corrected "$f" "$here/mono_comparison/corrected"
done

echo "done"
