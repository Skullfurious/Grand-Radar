Grand Radar 1.0.1 adds a setup tour, color themes and more route addons, and does much less work per frame. The default look is lighter than in 1.0.0 and uses your faction's colors. The original colors are the `Radar` theme.

**New**

- Roads and dirt trails are drawn, with their own opacity slider.
- Trees, tents, rocks and other solid objects are drawn, with their own opacity slider (Trees & Objects).
- Height lines are on by default.
- Setup tour on first run, also opened with `/gradar install`.
- Color themes matching Grand Compass HUD's built-in and saved themes, with an option to follow whatever Compass HUD is showing.
- Route addon choice: Grand Navigator, Shortest Path Forever, PathLab or Polestar, with a warning when more than one is active.
- Hotkey button in the settings windows.
- `Default` is now the light preset that was called `Performance`. A new `Balanced` preset keeps a fuller look.
- The map appears sooner, and long routes and quest changes cost much less.
- The line budget is spent on the ground nearest you first.

**Fixed**

- Overall Opacity now covers the whole radar, including icons, labels, your arrow, the vision cone and the backdrop.
- Some quest givers were missing: ones unlocked by a level-up, and several hundred that QuestieDB does not flag as quest givers.
- The default backtick binding was set for only one character.
- The live popout closed when the game's settings window closed.
- Some lines kept their old color after a color change.
