# Color Roll 3D: Backgrounds Store local QA

## Changes

- Store tabs: Paint, Characters, Backgrounds. Six still-image cards in the requested two-column order, a single live preview, and the player's actual character and paint. Listen is opt-in. Buy & Equip is a separate confirmation.
- Classic is free and keeps the original presentation and music. Jungle, Space, Ocean, Rainbow and India cost 400 coins each, once. Existing paint prices, 500-coin hints, and the normal +20 completion reward are unchanged. The save tracks backgrounds independently from paint and characters.
- Scenery uses the supplied baked artwork with localized motion and separate accents. Art feathers away from projected board bounds and stays at the edges of Home, chapter cards and victory. These are visuals only. Reduced Motion pauses decorative movement, ambient effects scale down on sustained slow frames, and lower-memory Android devices can release the old themed audio before loading a new bank.
- The five original instrumental loops, ambience, accents and victory sounds are synthesized for this game. They are not live instrument recordings. Music, Ambience and gameplay Sound are separate controls; closing an audition restores the equipped theme and its playback position. There is no network dependency.
- The Android preset includes the existing mechanics and harder-campaign overlays so a later approved export can use the same local layouts. No APK or release was built.

## Local coverage

- All 500 solution routes passed in Godot, including the three mechanics overlays; the campaign still has 84 chapters.
- Wallet tests covered free Classic, single-charge purchasing, insufficient funds, failed-write rollback, unchanged paint/character ownership, save reload and migration.
- Native Godot checks covered all six backgrounds, every paint, Pearl and Kai, gameplay at Levels 1, 100, 101, 353 and 500, hints, chapter edges, rewards and the Level 500 finale. The 120-tile Level 353 board was used for the largest-board check.
- Five scenic themes were exercised across gameplay, Home, chapter, results and preview at three viewport sizes, including focus and Reduced Motion.
- After 20 native preview cycles, two voices remained (the equipped music and ambience). Godot tracked static memory was 95.62 MB before and 95.60 MB after that run; this is not Android process memory.
- All five music and five ambience streams were decoded and repeated three times. Measured sample discontinuities at the boundaries were below each track's typical louder transitions. See `assets/background_audio/README.md` for score details and the test method.
- Compressed source media: 147,342 bytes of WebP thumbnails plus 3,261,214 bytes of Ogg audio, about **3.4 MB** total before packaging; not an APK download measurement.
- Tested using Godot 4.8 on Linux OpenGL Compatibility with the llvmpipe CPU renderer. No physical Android device or Android frame-rate target was verified.

### Desktop software-render timing sample

Idle frames on the 120-tile level, at 420 × 960, over approximately 2.4 seconds per background after warm-up. CPU software rendering is not representative of Android GPU performance.

| Background | Median frame | 90th percentile |
|---|---:|---:|
| Classic | 224.7 ms | 452.5 ms |
| Jungle | 238.3 ms | 386.9 ms |
| Space | 232.0 ms | 278.0 ms |
| Ocean | 209.2 ms | 230.4 ms |
| Rainbow | 213.6 ms | 434.0 ms |
| India | 218.6 ms | 240.5 ms |

Highest Godot-tracked heap in this profile was **76.7 MiB**. Peak Linux process resident memory, including the software renderer, was **425.3 MiB**. This small desktop sample cannot substantiate a 60 FPS Android claim. Physical-phone profiling and audio-output listening remain pending; the current request deliberately excludes a distribution APK.

Automated checks can be repeated from the project root:

```sh
godot --headless -- --logic
godot --headless --script tests/test_background_wallet.gd
godot --headless --script tests/test_background_scene.gd
godot --headless --script tests/test_background_audio.gd
godot --headless --script tests/test_background_integration.gd
# Run the integration script with a real display to exercise Store taps.
godot --resolution 420x960 --script tests/test_background_integration.gd
godot --resolution 420x960 --script tests/test_background_profile.gd
```
