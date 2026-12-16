COLOR ROLL 3D — Ak Games
========================
Open project.godot in Godot 4.8 and press F5. This is an editable
Godot project, not an APK or standalone Windows executable.

Startup: half-second Godot logo on black, then the 3-second Ak Games intro.
Play: swipe, drag with the mouse, use arrow keys, or use WASD. Z undoes,
H requests a live Hint, and Esc pauses. Swipe over painted tiles freely.
The marble stops at a wall, an edge or a gap, or on entering a turquoise
stop pad. The starting square is painted. There are no timers or move limits.

Victory: the connected board ripples, then live statistics and Next Level
appear. Tap the board, Space or Esc to skip the reveal. Next Level and
Replay work during the reveal. Enter also advances. The last puzzle
shows “All 24 levels complete” and offers Levels and Replay.

Settings: Music controls the loop “Pearl and Paint” independently of Sound.
Vibration requires compatible hardware. Reduced Motion keeps the brief
static Godot logo but skips the Ak Games animation, celebration and assembly.
High contrast changes the tile finish. Settings, unlocks and records are local.

Campaign: Level 01 is unchanged; Levels 02–24 follow the new design grids.
Old unlocks carry forward. Only the changed boards' unfinished runs and
personal-best counts reset; Level 01's record does not reset.

Designer solutions: design/SOLUTION-KEY.txt. Hints never use this key.
Use `godot --headless --path . -- --logic` to verify all supplied routes.
Independent breadth-first search checked shortest lengths for all 24 boards.
Native input QA exercised both Level 02 openings, Undo, a two-way wall,
a revisited pad, live Hint after an alternate move, Music, and the finale.
Short portrait layout checked at 360×640 in the editor's Linux runtime.
No physical Android device test was performed.

Artwork: supplied Ak Games and Color Roll 3D reference designs.
Godot Engine logo © 2017 Andrea Calabró, CC BY 4.0; see assets/Godot-Logo-License.txt.
Font: Nunito Bold, SIL Open Font License; see assets/Nunito-OFL.txt.
Soundtrack: original synthesized composition “Pearl and Paint.”
