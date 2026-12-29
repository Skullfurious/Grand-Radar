# Next steps: Grand Radar

Ordered. The item being worked on is under "Next" in `AGENTS.md`; when it is done, move the first one here up.

1. Publish `1.0.1` with `..\publish.ps1 GrandRadar -Bump patch` (promotes `CHANGELOG.txt`, regenerates `RELEASE_NOTES.md`, tags `v1.0.1`, and releases to GitHub + CurseForge; set `CF_API_TOKEN` first via `..\publish.ps1 -SetCurseToken`).
2. Split `Radar.lua` (1,939 lines) along its existing parts, with no change in behavior.

## To test in game (maintainer)

- 1.0.1: faster layout and routes, Overall Opacity over the whole radar, setup tour, route provider choice, lighter defaults, hotkey button, per-character backtick binding, popout staying open with the settings window closed.
- Themes and "Match All Grand Addons".
- Translated labels fit; every font shows Russian, Korean and Chinese letters.
