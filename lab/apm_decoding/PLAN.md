# APM decoding

Goal: turn the game's `.apm` (Ubisoft ADPCM) files into WAVs that sound right, first by
driving the game's own decoder DLL, then by understanding the codec well enough to not
need the DLL at all.

`.apm` is the starting point because it is the simplest case: one file, one sound, a
fixed header, no bank table in the way.

## Part 1: APM to WAV using the game's DLL

Outcome: a binary that takes an APM file, the DLL location, and an output path, and
writes a `.wav` that sounds right.

```
<tool> <input.apm> <path/to/APMmxBVR.dll> <output.wav>
```

tonictac is not used here. The point is to learn how to build this myself. Its source
stays in `tonictac_lib/` as a reference for when I get stuck.

Steps:

1. **Run the DLL under Wine and see what it gives back.** Work out how to load
   `APMmxBVR.dll`, how to call it, and what form its output takes.
2. **Identify the output format.** Once the output is something documented (expected:
   raw PCM), work out what, if anything, has to happen to it before it can go in a WAV.
3. **Write the WAV.** Hook up whatever encoding step is needed and write the file.
4. **Check it by ear** on a few files of different shapes (mono, stereo, 22 kHz, 44 kHz).

## Part 2: Reverse engineer the ADPCM codec

1. **Find minimal cases.** Run the Part 1 tool over the `.apm` files and pick out a few
   really simple tracks, so there is as little going on as possible while working
   towards the solution.
2. **Reassess if there are none.** If the `.apm` files have no particularly simple
   cases, decide whether to do this now or later: there is probably simpler ADPCM audio
   inside the `.bnm` banks.
3. **The rest is undefined for now.** Decide the approach on arrival.

## What is already known

Collected while getting oriented. Anything marked *unverified* comes from reading
tonictac's source rather than from running something.

**Files**

- Game files are in `game_files/fr/` (gitignored).
- Decoder: `game_files/fr/dll/APMmxBVR.dll`.
- Inputs: 39 `.apm` files in `game_files/fr/Gamedata/World/Sound/`, about 5.3 minutes
  in total.

**The `.apm` header** (100 bytes, little-endian; full layout is `apm_head` in
`tonictac_lib/tonictac_lib.h`)

| Offset | Size | Field |
|---|---|---|
| 2 | 2 | Channels |
| 4 | 4 | Sample rate |
| 20 | 4 | The tag `vs12` |
| 24 | 4 | Size of the whole file |
| 28 | 4 | Sample count |
| 44 | 24 | Per-channel decoder starting values (three per channel) |
| 96 | 4 | The tag `DATA`, followed by the compressed stream |

All 39 files carry both tags, and the file-size field matches the real size in every
one.

The data is about 4 bits per sample per channel: for mono files the sample count is
roughly twice the byte count, for stereo roughly equal to it.

**The DLL** (*unverified*)

- It is 32-bit, so whatever loads it must be a 32-bit Windows program. On Linux that
  means cross-compiling with MinGW and running under Wine.
- It is not a plain "bytes in, bytes out" function. It is a plugin for the game's sound
  engine and expects its host to supply functions for file access, memory allocation
  and creating a sound buffer. It looks these up by name through `GetProcAddress`.
- The decoded audio comes out through a callback the DLL hands to the host when it asks
  for a sound buffer. The host calls it to pull samples.
- tonictac treats the result as 16-bit PCM and puts a plain WAV header in front of it.

**The DLL's output format** (verified; see `mono_comparison/COMPARISON.md`)

- The DLL is a mixer. Its output is always 16-bit stereo at 22050 Hz, whatever the
  source file is. Those three values are hardcoded in its startup code.
- A mono source comes back as two channels carrying the same signal, each scaled by the
  volume and pan the host passes in. The output is therefore not the raw decoder
  output.
- A source at another sample rate (one `.apm` is 44100 Hz) appears to be resampled to
  22050 Hz. Not yet traced.
- The exported functions are listed in `tonictac_lib/APMmxBVR.def`.

**Candidates for minimal cases in Part 2**

| File | Channels | Rate | Length | Why |
|---|---|---|---|---|
| `Rien.apm` | 1 | 22050 | 0.2 s | Shortest file; "rien" is French for "nothing" |
| `AmbSilen.apm` | 1 | 22050 | 1.0 s | Exactly one second; the name suggests silence |
| `Achat.apm` | 2 | 22050 | 1.4 s | Shortest stereo file |

Whether these are actually simple is not known until they are decoded.

## Tooling needed

Neither is installed on this machine yet:

- Wine, to run 32-bit Windows programs.
- A 32-bit MinGW cross-compiler, to build them.
