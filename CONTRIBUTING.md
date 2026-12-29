# Contributing

One fix or one screen per PR. Say in it what was untranslated and where to see it, before and after
screenshots work great.

## Hooks

These go to `rosetta/hooks.nut`:

- hook where a string leaves squirrel for js, or closer to its origin if mods concat or wrap it,
- `_()` returns anything but a string as is, no need to check for `null` or a missing text,
- use `hookTree()` when descendants override the method,
- use `makeGetter()` only for a text that is always the same, a translation by id replaces it whole.

## Tests

- **Matching, patterns, plurals**, i.e. `rosetta/core.nut`: a test in `test.nut`, run `make test`.
- **Extractor**, i.e. `rosetta.py`: a test in `test_rosetta.py`, run `pytest`.
- **A hook that only wraps strings in `_()`**: no test needed, screenshots are enough.
- **A hook with logic of its own**, i.e. it parses, glues, copies or depends on another mod: a tale
  in `tales/`, run by [bbtales](https://github.com/Suor/bbtales).
- **A bug fix**: a test failing without it, of whichever kind above fits.

If setting up bbtales is too much, just say so in the PR and describe how to reproduce.

## Style

Lines are at most 100 characters. A comment says why, not what.
