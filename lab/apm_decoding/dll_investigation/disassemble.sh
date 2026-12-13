#!/bin/sh
# Regenerates decomp/ from the game's ADPCM decoder DLL.
# Usage: ./disassemble.sh [path/to/APMmxBVR.dll]
set -eu

here=$(cd "$(dirname "$0")" && pwd)
dll=${1:-$here/../../../game_files/fr/dll/APMmxBVR.dll}
out=$here/decomp
objdump=i686-w64-mingw32-objdump

mkdir -p "$out"

# File headers: sections, import table, export table.
$objdump -p "$dll" > "$out/headers.txt"
$objdump -h "$dll" > "$out/sections.txt"

image_base=$(awk '/^ImageBase/ {print $2}' "$out/headers.txt")

# Exported name -> address. The name table and the address table are both
# indexed by ordinal, so join them on it.
awk -v base="$image_base" '
	/^Export Address Table/        { mode = "addr"; next }
	/^\[Ordinal\/Name Pointer\]/   { mode = "name"; next }
	/^$/                           { mode = "" }
	mode != "" && /\+base\[/ {
		line = $0
		sub(/^.*\+base\[ */, "", line)      # "<ordinal>] <rest>"
		ord = line; sub(/\].*/, "", ord)
		sub(/^[^\]]*\] */, "", line)
		n = split(line, f, " ")
		if (mode == "addr") addr[ord] = f[1]
		else                name[ord] = f[n]
	}
	END {
		for (o in name)
			printf "%08x %s\n", strtonum("0x" base) + strtonum("0x" addr[o]), name[o]
	}
' "$out/headers.txt" | sort > "$out/exports_by_address.txt"

# Imported function -> address of the slot the DLL calls it through.
awk -v base="$image_base" '
	/DLL Name:/ { lib = $3; next }
	lib != "" && /^\t[0-9a-f]{8} / {
		printf "%08x %s!%s\n", strtonum("0x" base) + strtonum("0x" $1), lib, $NF
	}
	/^$/ { lib = "" }
' "$out/headers.txt" | sort > "$out/imports_by_address.txt"

# The code, with a label wherever an exported function starts and the name of
# the Windows function wherever one is called through the import table.
$objdump -d -M intel "$dll" | awk '
	FILENAME == ARGV[1] { label[$1] = label[$1] "\n" $1 " <" $2 ">:"; next }
	FILENAME == ARGV[2] { slotname["0x" $1] = $2; next }
	{
		a = $1; sub(/:$/, "", a)
		if (a in label) print label[a]
		if (match($0, /ds:0x[0-9a-f]+/)) {
			slot = substr($0, RSTART + 3, RLENGTH - 3)
			if (slot in slotname) $0 = $0 "    ; " slotname[slot]
		}
		print
	}
' "$out/exports_by_address.txt" "$out/imports_by_address.txt" - > "$out/code.asm"

# The data sections as hex + text: constants, strings, tables.
$objdump -s -j .rdata "$dll" > "$out/rdata.hex"
$objdump -s -j .data  "$dll" > "$out/data.hex"

# Every printable string, with its file offset.
strings -n 4 -t x "$dll" > "$out/strings.txt"
