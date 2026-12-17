# Color Roll 3D: original world audio

Every waveform, arrangement and effect here was generated for Color Roll 3D. There are no vocals, prerecorded samples, external music or asset licenses. Ak Games may redistribute these assets alongside the project. Classic continues to use the existing game's music, not a replacement.

| World | Music | Score and lead |
|---|---:|---|
| Jungle | 80.000 s | 96 BPM, 4/4, 32 bars; marimba and wooden-flute call and response |
| Space | 80.000 s | 72 BPM, 4/4, 24 bars; analog pads, glass arpeggio, bass pulse and bells |
| Ocean | 80.000 s | 48 dotted quarters/min, 6/8, 32 bars; felt piano, vibe, string bed and harp |
| Rainbow | 71.111 s | 108 BPM, 4/4, 32 bars; muted ukulele, pizzicato, brushed percussion and glockenspiel |
| India | 91.429 s | 84 BPM, 4/4, 32 bars; synthetic bansuri, tanpura, sitar and two-bar tabla patterns |

Each has stereo music, a quieter 23-second environmental loop, a short ambient accent, and a victory motif based on its opening rising phrase. Musical render uses circular placement to preserve overlapping notes and stereo echoes across the loop point. The synthesis deliberately approximates instruments rather than using live recordings.

Regenerate from the repository root with Python 3, NumPy and FFmpeg:

```sh
python tools/render_background_audio.py
godot --headless --editor --path . --import
godot --headless --path . --script tests/test_background_audio.gd
```

Godot decodes 32 kHz Ogg Vorbis streams on demand. The controller retains at most two theme banks while crossfading (one after), plus short one-shots; the store does not instantiate one player per card. The play(0) default starts a song at its opening; Listen cues to an early phrase. Releasing and resuming focus does not restart the active track. No network access is needed.

## Levels and verification

- Decoded, unweighted stereo RMS after the player gain is about **−34.3 to −34.5 dBFS** for the five themes and **−34.8 dBFS** for the original Classic track. The themed peaks are about **−19 to −22 dBFS**, below the existing click synth’s roughly −17 to −18 dBFS peaks. Ambient tracks sit near **−43 dBFS RMS**. The win cue ducks music 4 dB, then returns it; it does not change the other sound controls.
- All five music and all five ambience streams were FFmpeg-decoded and concatenated for three consecutive passes. Every seam’s adjacent-sample jump was below the same track’s 99th-percentile ordinary adjacent-sample jump. This verifies seam continuity numerically, not a listening-panel assessment.
- The Godot regression exercises representative audition start, seamless equip, previous soundtrack playhead after closing a fully switched preview, 20 fast open/close cycles, voice count, independent mute settings, focus-aware pause/resume, and unknown-theme fallback.
- The Ogg assets add **3,261,214 bytes** before game packaging. Android audio-device behavior has not been independently measured.
