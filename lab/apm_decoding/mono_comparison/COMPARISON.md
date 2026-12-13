# Mono `.apm` files: tonictac before and after the channel-count fix

Each of the 21 mono `.apm` files, decoded twice:

- `current/`: tonictac as committed. The WAV header takes its channel count from the
  `.apm` file, so these are labelled mono.
- `corrected/`: the same, except the WAV header always says 2 channels.

The audio bytes in each pair are identical. Only the header differs.

## Why the fix is right

The decoder DLL does not output audio in the source file's format. When it starts up,
before any file is loaded, it asks its host for one output buffer, and the format it
asks for is fixed: 2 channels, 16 bits, 22050 Hz. Everything it decodes is mixed into
that. (Seen by printing the arguments of the DLL's `_SND_fn_lCreateNewBufferExSxd`
call: the format words are `0x00020010` and `0x5622`.)

So a mono file comes back as stereo. Labelled mono, it plays at half speed for twice as
long. Labelled stereo, its length matches the `.apm` header exactly, in every file.

The two channels of a decoded mono file carry the same signal; the right is louder than
the left by a constant 64/63 (1.0159), to within rounding. That most likely comes from the pan value
tonictac passes in (`0x40` on a scale that tops out at `0x7F`, one step right of centre).

## Results

| File | Length per `.apm` header | `current/` | `corrected/` | Right ÷ left level |
|---|---|---|---|---|
| `AmbSilen.apm` | 1.00 s | 2.00 s (mono) | 1.00 s (stereo) | silent |
| `Argxx2c.apm` | 4.02 s | 8.04 s (mono) | 4.02 s (stereo) | 1.0159 |
| `Arxxxx1.apm` | 7.90 s | 15.79 s (mono) | 7.90 s (stereo) | 1.0159 |
| `Chxxxx1c.apm` | 2.98 s | 5.95 s (mono) | 2.98 s (stereo) | 1.0159 |
| `Chxxxx2c.apm` | 2.98 s | 5.95 s (mono) | 2.98 s (stereo) | 1.0159 |
| `Enxxxx1c.apm` | 1.44 s | 2.88 s (mono) | 1.44 s (stereo) | 1.0159 |
| `fyxxxx1c.apm` | 8.50 s | 17.00 s (mono) | 8.50 s (stereo) | 1.0159 |
| `fyxxxx2c.apm` | 9.57 s | 19.13 s (mono) | 9.57 s (stereo) | 1.0159 |
| `Glouac3.apm` | 5.04 s | 10.09 s (mono) | 5.04 s (stereo) | 1.0159 |
| `mexxxx2.apm` | 3.45 s | 6.89 s (mono) | 3.45 s (stereo) | 1.0159 |
| `pfxxxx1c.apm` | 1.23 s | 2.46 s (mono) | 1.23 s (stereo) | 1.0159 |
| `Portetro.apm` | 4.71 s | 9.42 s (mono) | 4.71 s (stereo) | 1.0159 |
| `Rien.apm` | 0.15 s | 0.30 s (mono) | 0.15 s (stereo) | silent |
| `sa21ex1c.apm` | 3.31 s | 6.62 s (mono) | 3.31 s (stereo) | 1.0159 |
| `TicTac5.apm` | 5.07 s | 10.15 s (mono) | 5.07 s (stereo) | 1.0159 |
| `TicTac55.apm` | 5.53 s | 11.05 s (mono) | 5.53 s (stereo) | 1.0159 |
| `Xxfrxx5c.apm` | 1.67 s | 3.35 s (mono) | 1.67 s (stereo) | 1.0159 |
| `Xxougm1.apm` | 4.40 s | 8.80 s (mono) | 4.40 s (stereo) | 1.0159 |
| `XXOUGM2c.apm` | 1.65 s | 3.31 s (mono) | 1.65 s (stereo) | 1.0159 |
| `XXOUGM2d.apm` | 1.46 s | 2.92 s (mono) | 1.46 s (stereo) | 1.0159 |
| `XXOUGM2f.apm` | 1.28 s | 2.57 s (mono) | 1.28 s (stereo) | 1.0159 |
