# APM decoding lab

Experiments in decoding the game's `.apm` (Ubisoft ADPCM) audio. The plan is in
[PLAN.md](PLAN.md).

## Nothing derived from the game is in git

Audio files and the DLL disassembly are produced from the game's own files, so they are
gitignored. Scripts regenerate them.

First, extract the game ISO to `game_files/fr/` at the top of the repo (also gitignored).
You need `wine` and the MinGW cross-compiler (`i686-w64-mingw32-gcc`).

| To get | Run | Produces |
|---|---|---|
| The audio files | `./derive_media.sh` | `tonictac_output/*.wav`, `mono_comparison/current/*.wav`, `mono_comparison/corrected/*.wav` |
| The disassembly | `./dll_investigation/disassemble.sh` | `dll_investigation/decomp/` |

`derive_media.sh` builds tonictac from `tonictac_lib/` twice (with and without the
channel-count fix), then runs each build under Wine against the `.apm` files in
`game_files/fr/Gamedata/World/Sound/`.

## What is here

| Path | What |
|---|---|
| `PLAN.md` | The plan for this lab |
| `tonictac_output/` | A few `.apm` files decoded by tonictac |
| `mono_comparison/` | Every mono `.apm`, decoded before and after the fix; see its `COMPARISON.md` |
| `dll_investigation/` | Notes and tooling for understanding `APMmxBVR.dll` |
