<div align="center">
  <img src="assets/app-icon.svg" width="110" alt="Color Roll 3D icon: a pearl marble above a raspberry tile">
  <h1>Color Roll 3D</h1>
  <p><strong>Swipe a marble. Paint every tile. Figure out where to stop.</strong></p>
  <p>A portrait 3D puzzle game by Ak Games, built in Godot.</p>
  <p><a href="https://github.com/akhilbehara999/color-roll-3d/releases/download/v1.2.0/Color-Roll-3D-1.2.0-arm64.apk"><strong>Download Android APK · ARM64</strong></a> · <a href="https://github.com/akhilbehara999/color-roll-3d/releases">Release notes</a></p>
</div>

## The game

Swipe up, right, down or left. The pearl marble rolls until a wall, edge or cutout stops it. Turquoise rings are stop pads: the marble stops on them every time it enters, even after that square is painted. Every crossed square takes on your equipped paint, and already painted squares stay open. Paint the whole board to see the golden victory ripple travel from the final tile across the tray.

There are **500 handcrafted puzzles across 84 chapters**. There are no timers, lives, or move limits. Undo and restart are free. Hints search from your current position and painted squares rather than reading a fixed route.

## What’s new in v1.2.0

- **400 new boards.** The original 100 layouts are unchanged. Chapter 18 starts at Level 101, and the campaign finale is now Level 500.
- **Five playable runners.** Equip Kai, Nova, Pip, Bolt or Moss in the Character Store, or keep Pearl. Characters use the same puzzle rules, movement paths and stop positions.
- **999,999 coins for the first Level 500 clear.** The new congratulations screen shows the saved reward. Replays still earn 20 coins.
- **Revised startup.** Godot’s built-in one-second splash leads into the updated Ak Games animation. Home loading starts during the intro’s still hold.
- **Offline saves.** Your levels, scores, in-progress board, coin balance, paints, hints and settings carry over from v1.1.0. No internet, ads or real-money purchases.

<p align="center">
  <img src="docs/screenshots/character-store-v1.2.png" width="215" alt="Character Store showing Pearl and five human, alien, robot and fantasy runners">
  <img src="docs/screenshots/runner-gameplay-v1.2.png" width="215" alt="Bolt on a painted board in Color Roll 3D">
  <img src="docs/screenshots/finale-v1.2.png" width="215" alt="Level 500 congratulations screen showing the 999,999-coin reward">
</p>
<p align="center"><em>Character Store · Playable runner · Level 500 finale. Captured from the game running in Godot.</em></p>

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

1. Download **Color-Roll-3D-1.2.0-arm64.apk** from [Releases](https://github.com/akhilbehara999/color-roll-3d/releases).
2. Open the file on a device running **Android 7.0 or later** with **arm64-v8a** and OpenGL ES 3. If Android asks, allow installation from the app you used to open the APK.
3. Launch **Color Roll 3D** and swipe to play. The game works offline and saves progress on your device. If you installed v1.0.0 or v1.1.0 from this repo, install the update over it rather than uninstalling it first.

This is a sideloadable Android package, not a Google Play listing. It is not for 32-bit ARM or x86 devices. The release contains a SHA-256 checksum for verifying the download.

## Run from source

Open [Godot 4.8](https://godotengine.org/download/archive/4.8-stable/), import `project.godot`, and press **F5**. No game server, account or API key is needed.

| Action | Touch | Desktop |
| --- | --- | --- |
| Roll | Swipe | Arrow keys, WASD or mouse drag |
| Undo | Undo button | **Z** |
| Hint | Hint button | **H** |
| Pause | Pause button | **Esc** |
| Skip celebration or chapter intro | Tap the screen | **Space** or **Esc** |
| Advance after a clear | Next Level | **Enter** |

The game includes separate **Music** and **Sound** switches, plus Vibration, Reduced Motion and High Contrast. Vibration depends on device support. Reduced Motion uses a static Home tray and shorter, simpler transitions.

## How it works

- `main.gd` handles input and UI; `puzzle.gd` holds the swipe rules and hint search, and `save_wallet.gd` handles progress and the offline wallet. `runner_rig.gd` holds the articulated character models.
- `board.gd` builds a live 3D tray with an orthographic camera fitted once per level. Paint is shown on the tiles as the marble crosses them.
- `home_motion.gd`, `intro.gd`, `chapter_intro.gd` and `victory_particles.gd` drive the menus and celebrations.
- `levels.json` holds the campaign geometry and `chapters.json` defines the 84 ranges. The [original 24-level solution key](design/SOLUTION-KEY.txt) is separate from gameplay.
- `export_presets.cfg` contains the ARM64 export preset. Public source does not contain the release signing key.

Verify all board structures and the first 24 reference routes with:

```sh
godot --headless --path . -- --logic
```

The signed Android export is built with the [Godot Android export tools](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_android.html). See [release and build notes](docs/ANDROID.md) and [third-party notices](THIRD_PARTY_NOTICES.md).
