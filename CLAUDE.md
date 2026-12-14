# AGENTS.md / CLAUDE.md

Rosetta is a translation framework for Battle Brothers mods. It enables runtime string interception and translation without modifying original mods. The project has **two independent sides** that implement overlapping concepts (pattern parsing, `_rule_key`, etc.) but serve different roles — keep them straight:

- **Squirrel runtime** (`rosetta/core.nut` + `rosetta/hooks.nut`) — intercepts strings in-game and applies translations. Tested by `test.nut` (`make test`).
- **Python extractor/checker** (`rosetta.py`) — scans `.nut` source to generate translation boilerplate (`-l`), reference-update a translation (`-r`), and verify coverage (`-c`). Tested by `test_rosetta.py` (`pytest`).

A bug report mentioning `rosetta -c` / `rosetta -r` / `NEW` / `UNMATCHED` is always an **extractor** bug — start in `rosetta.py` and `test_rosetta.py`, not the Squirrel runtime.

Pairs, capture types and the translating workflow: `TRANSLATING.md`. Extractor options: `./rosetta.py -h`.

- Commits to the extractor (`rosetta.py`) are prefixed `ext: `.
- **Stop functions**: Functions like `logInfo`, `require`, `getSetting`, `isKindOf` are ignored because their arguments are internal identifiers, not user-facing text.
- **Expression destruction**: Certain contexts destroy expressions for translation (throw, typeof, case, `!`, comparisons, `&&`/`||`, `if`/`while` conditions, .len()) because the string isn't displayed to users.
