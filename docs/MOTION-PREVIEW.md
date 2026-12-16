# Motion preview

Open `project.godot` in Godot 4.8 (GL Compatibility). Run **F6** with the main scene open, or **F5** for the normal black Godot splash, Ak Games intro and animated Home. This local build does not change the public v1.0.0 release.

- Home uses independent pearl, shadow, three paint surfaces, trail and clipped logo reflection. Store purchases apply to the tray and gameplay. The reflection counts visible Home time only.
- Arrow keys or a drag move the pearl; **Z** undoes a swipe. The pearl's visible surface turns according to the traveled distance, including reversals. A blocked direction does not turn it.
- The chapter card appears once per newly entered chapter. Tap, Space or Enter skips it. Reduced motion is under Settings.
- The original 24 boards are preserved. Levels 25–100 extend the campaign using the supplied layouts. A legacy v1 save keeps its valid scores and settings and receives its one-time coin credit from existing completed levels. Wins and store transactions are committed to the local save before confirmation.
- The wallet is earned game currency only. No payment or account connection is used.

For a clean source preview without touching an existing desktop save, set a separate `XDG_DATA_HOME` on Linux. Native QA recording modes are in-memory and don't save over normal progress.
