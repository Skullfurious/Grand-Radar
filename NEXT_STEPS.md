# Next steps: Grand Radar

Ordered. The item being worked on is under "Next" in `AGENTS.md`; when it is done, move the first one here up.

1. Decide whether 1.0.1 and "Unreleased" ship as one version, then publish with `..\publish.ps1 GrandRadar <Version>` (which updates `CHANGELOG.txt`, `RELEASE_NOTES.md`, and versions together).
2. After creating the CurseForge project: add `## X-Curse-Project-ID` to `GrandRadar.toc` and run `..\publish.ps1 -SetCurseToken`.
3. Split `Radar.lua` (1,939 lines) along its existing parts, with no change in behavior.

## To test in game (maintainer)

- 1.0.1: faster layout and routes, Overall Opacity over the whole radar, setup tour, route provider choice, lighter defaults, hotkey button, per-character backtick binding, popout staying open with the settings window closed.
- Themes and "Match All Grand Addons".
- Translated labels fit; every font shows Russian, Korean and Chinese letters.
