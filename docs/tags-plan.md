# Hook Tags

An idea for the future: narrow where a rule applies by tagging the hooks a string comes through.

## Requests

- "We can try fixing such stuff by narrowing where we apply the replace, i.e. tag our hooks and in a pairs say tag = "name" or "item-tooltip" or somthing, but this is more and idea for the future"

## Facts

- Double origin: "X's <part> is hit for N damage" is built by vanilla both with a body part (English, needs `:t`) and with an armor/helmet name (already translated via `getName`, `:t` kills the rule). Load-time dedup keeps one rule per `en`, so the two can't get different rules. ([#10](https://github.com/Suor/battle-brothers-rosetta/issues/10))
- Loosely anchored rules bleed onto unrelated lines: `<cause> by <killer>` turned "A caravan escorted by mercenaries heads north." into "A caravan escorted por mercenaries heads north." ([#11 comments](https://github.com/Suor/battle-brothers-rosetta/pull/11))

## Idea

Our hooks tag strings by where they come from ("name", "item-tooltip", "combat-log", ...), and a pair may say `tag = "..."` to apply only there. This gives the double origin two rules with the same `en`, and keeps a loose rule off lines from other places.

## Open questions

- Q1. Dedup must key on `en` + tag, not `en` alone.
- Q2. Generic hooks (tooltips, combat log) only give coarse tags; is that narrow enough?
- Q3. The extractor (`-c`, `-r`) must understand tags, or it will treat rules differing only by tag as duplicates.
