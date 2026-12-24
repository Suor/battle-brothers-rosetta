# Lax `:t` and Scoping

Ideas for the future, nothing decided: a lax `:t` and scoping lookups to the mod. Narrowing where rules apply is in `tags-plan.md`.

## Requests

- "I didn't like te t_raw syntax, so this was never implemented."
- ":t:lax is exsessive, ... it's just :lax."
- "maybe we don't support lax for forms, for now. :lax is only to leave as is, different issue"
- "maybe we should limit forms inside mod? maybe even and :t should be limited inside mod by default?"
- "base level is also mod in this case, maybe we should say, which mods we are "friends with", and then :t works for those. But not sure. Does other spanish mods even use rosetta?"
- "maybe <label:t?> heh, like TypeScript and other modern langs. Not sure"
- "maybe only some sort of warn from rosetta -c"

## Facts

- `:t` translates the capture; if there is no translation and the capture looks interesting, the whole rule fails and the string stays in English. "Already translated by another hook" and "pair translates to itself" look the same as "no pair". ([#10](https://github.com/Suor/battle-brothers-rosetta/issues/10))
- Double origin: "X's <part> is hit for N damage" is built by vanilla both with a body part (English, needs `:t`) and with an armor/helmet name (already translated via `getName`, `:t` kills the rule). Load-time dedup keeps one rule per `en`, so the two can't get different rules. ([#10](https://github.com/Suor/battle-brothers-rosetta/issues/10))
- PR [#11](https://github.com/Suor/battle-brothers-rosetta/pull/11) implements the lax variant as `:t_raw`; left open, the name was not liked.
- Loosely anchored rules bleed without the `:t` guard: `<cause> by <killer>` turned "A caravan escorted by mercenaries heads north." into "A caravan escorted por mercenaries heads north." ([#11 comments](https://github.com/Suor/battle-brothers-rosetta/pull/11)). Plain captures bleed the same way, not only a lax `:t`.
- Forms (`<adj:fn>`) are already seen only within their own mod (commit `f3875f7`). No lax for forms: a missing form fails the rule.
- In the Spanish pack vanilla is translated by Rosetta pairs (`base_es`), so a mod's `<item:t>` there depends on another mod's pairs; in Russian vanilla comes pre-translated by the rusifier.

## Decisions

- Lax is a separate flag, not a modifier of `:t`: `<x:lax>` or maybe `<x:t?>`. Meaning: translate if possible, otherwise keep the capture as is.
- Forms stay strict and local to a namespace, so that no language needs a global list of forms to
  manage; lax doesn't apply to them.
- `:t` looks in its pattern's namespaces first, then in all the pairs: strict would turn lines that
  other packs rely on back to English. A namespace is the mod's id or `ns`. Lax should do the same.

## Open questions

- Q1. Syntax: `:lax` or `:t?`. With `?`, `<x:fn?>` either is an error or needs a meaning (base translation or raw capture).
- Q3. Loosely anchored rules: maybe just a `rosetta -c` warning. A candidate condition: the literal part of `en` without captures is a single short word or nothing, and no capture uses strict `:t`. Needs a threshold and a way to silence it per rule. Overlaps with [#13](https://github.com/Suor/battle-brothers-rosetta/issues/13).
