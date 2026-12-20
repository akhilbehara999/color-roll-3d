<div align="center">
  <img src="assets/app-icon.svg" width="110" alt="Color Roll 3D icon: a pearl marble above a raspberry tile">
  <h1>Color Roll 3D</h1>
  <p><strong>Swipe a marble. Paint every tile. Figure out where to stop.</strong></p>
  <p>An offline 3D puzzle game by Ak Games for Android and Windows.</p>
  <p><a href="https://github.com/akhilbehara999/color-roll-3d/releases/download/v1.4.1/Color-Roll-3D-1.4.1-Android-arm64.apk"><strong>Download Android APK · ARM64</strong></a> · <a href="https://github.com/akhilbehara999/color-roll-3d/releases/download/v1.4.1/Color-Roll-3D-1.4.1-Windows-x64.exe"><strong>Download Windows · x64</strong></a> · <a href="https://github.com/akhilbehara999/color-roll-3d/releases">Release notes</a></p>
</div>

## The game

Swipe up, right, down or left. The pearl marble rolls until a wall, edge or cutout stops it. Turquoise rings are stop pads: the marble stops on them every time it enters, even after that square is painted. Every crossed square takes on your equipped paint, and already painted squares stay open. Paint the whole board to see the golden victory ripple travel from the final tile across the tray.

There are **500 puzzles across 84 chapters**. Each attempt has three hearts and no timer or swipe limit. On a blocked swipe you get a warning; repeating that same blocked direction loses a heart. A successful move resets the warning. Restart is free.

## What's new in v1.4.1

- Closing the Windows game now asks whether to keep playing or exit.
- On Android, Back asks whether to keep playing or exit. The new APK installs alongside v1.4.0 with a fresh save.

## What's new in v1.4.0

- **Windows desktop edition.** A resizable landscape window gives the board more space without distorting tiles. Each board fits to the available space, with themed scenery and **F11** fullscreen.
- **More responsive Character Store.** The preview panel opens before the 3D work, and the portrait and test lane reuse their scenes when you switch characters. Android keeps its portrait layout.
- **Same campaign and wallet.** All 500 puzzles, 84 chapters, progress, characters, and purchases stay intact.

![Landscape Level 100 with the Ocean theme, larger puzzle board, hearts, and Hint](docs/screenshots/windows-level-100-v1.4.png)

*Desktop layout captured in Godot at 1280 × 720.*

## Highlights from v1.3.0

- **Six backgrounds.** Classic is free. Jungle, Space, Ocean, Rainbow, and India each cost 400 coins once. Preview the world with your equipped paint and character, then tap **Listen** to hear its original music and ambience.
- **More ways to plan a route.** Level 48 introduces portals. Level 96 adds keys, paint switches, and locked paths. Level 144 adds turn-based traps with visible warnings.
- **Tougher puzzles from Level 51.** Levels 51–500 have larger or more involved routes, while Levels 1–50 keep their layouts. No levels were added or removed.
- **Three-heart HUD and free retries.** An ordinary stop at a wall costs nothing. If you lose all three hearts, choose Retry or return to Levels.
- **Offline progress.** Existing unlocks, coins, paints, characters, and completed levels carry over. An in-progress attempt on a redesigned board restarts; previous records don't count as best move counts for the new layout. A first Level 500 clear still awards 999,999 coins.

<p align="center">
  <img src="docs/screenshots/backgrounds-store-v1.3.png" width="218" alt="Backgrounds Store with all six world skins and the live coin balance">
  <img src="docs/screenshots/india-preview-v1.3.png" width="218" alt="Live India theme preview with a running sample board and Listen control">
  <img src="docs/screenshots/ocean-victory-v1.3.png" width="218" alt="Ocean Level 1 victory with a painted board and 20-coin reward">
</p>
<p align="center"><em>Backgrounds Store · India live preview · Ocean victory. Captured from Godot.</em></p>

<p align="center"><a href="docs/screenshots/backgrounds-level-100-v1.3.png">Compare all six themes on the same Level 100 board</a> · <a href="docs/BACKGROUNDS-LOCAL-QA.md">Local QA and audio notes</a></p>

<details>
<summary>More screenshots</summary>
<br>
<p align="center">
  <img src="docs/screenshots/chapter-18-v1.2.png" width="180" alt="Chapter 18 Beyond the Gate, Levels 101–106">
  <img src="docs/screenshots/level-353-v1.2.png" width="180" alt="The largest board, Level 353, in a compact portrait viewport">
  <img src="docs/screenshots/level-24.png" width="180" alt="Level 24 preview on a compact portrait viewport">
  <img src="docs/screenshots/settings.png" width="180" alt="Settings with separate Sound and Music toggles">
  <img src="docs/screenshots/native-godot-v1.2.png" width="180" alt="The default Godot boot splash">
</p>
</details>

## Install on Android

1. Download **Color-Roll-3D-1.4.1-Android-arm64.apk** from [Releases](https://github.com/akhilbehara999/color-roll-3d/releases).
2. Open the file on a device running **Android 7.0 or later** with **arm64-v8a** and OpenGL ES 3. If Android asks, allow installation from the app you used to open the APK.
3. Launch **Color Roll 3D New** and swipe to play. This version installs separately and starts with a fresh save. If you have v1.4.0 or earlier, keep it installed to retain access to your old progress. Both apps save locally.

This is a sideloadable Android package, not a Google Play listing. It is not for 32-bit ARM or x86 devices. The release contains a SHA-256 checksum for verifying the download.

## Run on Windows

1. Download **Color-Roll-3D-1.4.1-Windows-x64.exe** from [Releases](https://github.com/akhilbehara999/color-roll-3d/releases). The 64-bit Windows EXE includes the game data. No installer or separate PCK file is required.
2. Use arrow keys, WASD or a mouse drag to roll. **H** opens a hint, **Esc** pauses, and **F11** toggles fullscreen.
3. The EXE is unsigned and Windows may identify it as an unrecognized app. You can compare your download with the SHA-256 checksum published alongside it. Saves are local and are not synced with Android.

## Run from source

Open [Godot 4.8](https://godotengine.org/download/archive/4.8-stable/), import `project.godot`, and press **F5**. No game server, account or API key is needed.

| Action | Touch | Desktop |
| --- | --- | --- |
| Roll | Swipe | Arrow keys, WASD or mouse drag |
| Restart | Pause → Restart | **Esc** → Restart |
| Hint | Hint button | **H** |
| Pause | Pause button | **Esc** |
| Skip celebration or chapter intro | Tap the screen | **Space** or **Esc** |
| Advance after a clear | Next Level | **Enter** |

The game includes separate **Music**, **Ambience** and **Sound** switches, plus Vibration, Reduced Motion and High Contrast. Vibration depends on device support. Reduced Motion uses a static Home tray and shorter, simpler transitions.

## How it works

- `main.gd` handles input and UI; `puzzle.gd` holds the swipe rules and hint search, and `save_wallet.gd` handles progress and the offline wallet. `runner_rig.gd` holds the articulated character models.
- `board.gd` builds a live 3D tray with an orthographic camera fitted to the level and, on Windows, the window. Paint is shown on the tiles as the marble crosses them.
- `home_motion.gd`, `intro.gd`, `chapter_intro.gd` and `victory_particles.gd` drive the menus and celebrations.
- `levels.json` holds the base campaign geometry. `hard_campaign.json` and `mechanics_levels.json` provide the updated boards and rules data. `chapters.json` defines all 84 ranges. The [original 24-level solution key](design/SOLUTION-KEY.txt) is separate from gameplay.
- `background_shop.gd`, `background_scene.gd` and `background_audio.gd` handle previews, scenery, and offline audio.
- `export_presets.cfg` contains Android ARM64 and Windows x64 export presets. Public source does not contain the release signing key.

Verify all 500 board layouts and reference routes with:

```sh
godot --headless --path . -- --logic
```

The signed Android export is built with the [Godot Android export tools](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_android.html). See [release and build notes](docs/ANDROID.md) and [third-party notices](THIRD_PARTY_NOTICES.md).
