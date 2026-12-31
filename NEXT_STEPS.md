# Next steps: Grand Radar

Ordered. The item being worked on is under "Next" in `AGENTS.md`; when it is done, move the first one here up.

- **Fix overlay scanline flicker (`Radar.lua` / `ThemeKit.lua`):** inspect `frame.scanFrame` and `maskScanlines()` for overlapping scanline passes or interaction with `ThemeKit` scanline drift, and ensure overlay scanlines use physical-pixel snapping and Compass-matched scroll speed (or smooth non-aliasing drift) with zero shimmer/strobe over terrain.
- **Split `Radar.lua`:** split `Radar.lua` (1,932 lines) along its existing parts, with no change in behavior.

## To test in game (maintainer)

- 1.0.3: faster layout and routes, Overall Opacity over the whole radar, setup tour, route provider choice, lighter defaults, hotkey button, per-character backtick binding, popout staying open with the settings window closed.
- Themes and "Match All Grand Addons".
- Translated labels fit; every font shows Russian, Korean and Chinese letters.
