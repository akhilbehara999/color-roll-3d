<div align="center">
  <img src="assets/app-icon.svg" width="110" alt="Color Roll 3D icon: a pearl marble above a raspberry tile">
  <h1>Color Roll 3D</h1>
  <p><strong>Swipe a marble. Paint every tile. Figure out where to stop.</strong></p>
  <p>A portrait 3D puzzle game by Ak Games, built in Godot.</p>
  <p><a href="https://github.com/akhilbehara999/color-roll-3d/releases/download/v1.0.0/Color-Roll-3D-1.0.0-arm64.apk"><strong>Download Android APK · ARM64</strong></a> · <a href="https://github.com/akhilbehara999/color-roll-3d/releases">Release notes</a></p>
</div>

## The game

Swipe up, right, down or left. The pearl marble rolls until a wall, edge or cutout stops it. Turquoise rings are stop pads: the marble stops on them every time it enters, even after that square is painted. Every crossed square turns raspberry, and already painted squares stay open. Paint the whole board to see the golden victory ripple travel from the final tile across the tray.

There are **24 handcrafted puzzles** in four chapters: Learn the Roll, Read the Board, Change the Route, and Master the Route. There are no timers, lives, or move limits. Undo is free. Hints search from your current position and painted squares rather than reading a fixed route.

<p align="center">
  <img src="docs/screenshots/home.png" width="215" alt="Home screen with Color Roll 3D logo and Continue, Levels and Settings">
  <img src="docs/screenshots/level-03.png" width="215" alt="Level 03 showing a central marble start and two linked lanes">
  <img src="docs/screenshots/finale.png" width="215" alt="Board Complete screen after clearing all 24 levels">
</p>
<p align="center"><em>Home · The fork in Level 03 · Campaign finale. Captured from the game running in Godot.</em></p>

<details>
<summary>More screenshots</summary>
<br>
<p align="center">
  <img src="docs/screenshots/level-select.png" width="180" alt="Level selection with four chapters">
  <img src="docs/screenshots/level-05-wall.png" width="180" alt="Level 05 introducing an ivory dividing wall">
  <img src="docs/screenshots/level-24.png" width="180" alt="Level 24 preview on a compact portrait viewport">
  <img src="docs/screenshots/settings.png" width="180" alt="Settings with separate Sound and Music toggles">
  <img src="docs/screenshots/godot-startup.png" width="180" alt="Godot logo on the black startup screen">
</p>
</details>

## Install on Android

1. Download **Color-Roll-3D-1.0.0-arm64.apk** from [Releases](https://github.com/akhilbehara999/color-roll-3d/releases).
2. Open the file on a device running **Android 7.0 or later** with **arm64-v8a** and OpenGL ES 3. If Android asks, allow installation from the app you used to open the APK.
3. Launch **Color Roll 3D** and swipe to play. The game works offline and saves progress on your device.

This is a sideloadable Android package, not a Google Play listing. It is not for 32-bit ARM or x86 devices. The release contains a SHA-256 checksum for verifying the download.

## Run from source

Open [Godot 4.8](https://godotengine.org/download/archive/4.8-stable/), import `project.godot`, and press **F5**. No game server, account or API key is needed.

| Action | Touch | Desktop |
| --- | --- | --- |
| Roll | Swipe | Arrow keys, WASD or mouse drag |
| Undo | Undo button | **Z** |
| Hint | Hint button | **H** |
| Pause | Pause button | **Esc** |
| Skip celebration | Tap the board | **Space** or **Esc** |
| Advance after a clear | Next Level | **Enter** |

The game includes separate **Music** and **Sound** switches, plus Vibration, Reduced Motion and High Contrast. Vibration depends on device support. Reduced Motion skips the studio animation and victory motion effects.

## How it works

- `main.gd` handles input, UI, local saves, wall and stop-pad movement, and breadth-first hints.
- `board.gd` builds a live 3D tray with an orthographic camera fitted once per level. Paint is shown on the tiles as the marble crosses them.
- `intro.gd` and `victory_particles.gd` implement the studio intro and celebration.
- `levels.json` holds the campaign geometry. The [designer solution key](design/SOLUTION-KEY.txt) is separate from gameplay.
- `export_presets.cfg` contains the ARM64 export preset. Public source does not contain the release signing key.

Verify the reference routes with:

```sh
godot --headless --path . -- --logic
```

The signed Android export is built with the [Godot Android export tools](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_android.html). See [release and build notes](docs/ANDROID.md) and [third-party notices](THIRD_PARTY_NOTICES.md).
