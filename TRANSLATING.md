# Rosetta Translation Guide

Step-by-step guide for creating or updating Rosetta translations for Battle Brothers mods. Read `README.md` in this repo for the general overview, this document covers the practical details and pitfalls.

<!-- MarkdownTOC autolink="true" levels="1,2,3" autoanchor="false" start="here" -->

- [Step 1: Generate the Translation File](#step-1-generate-the-translation-file)
- [Step 2: Fill in Metadata](#step-2-fill-in-metadata)
- [Step 3: Translate Literal Pairs](#step-3-translate-literal-pairs)
    - [Translate by id when the same English means two things](#translate-by-id-when-the-same-english-means-two-things)
- [Step 4: Write Patterns — the Tricky Part](#step-4-write-patterns-%E2%80%94-the-tricky-part)
    - [Available capture types \(used in `en` patterns\)](#available-capture-types-used-in-en-patterns)
    - [How to reference captures in `ru`](#how-to-reference-captures-in-ru)
    - [Common scenarios](#common-scenarios)
- [Step 5: Handle Strings That Bypass Rosetta Interception](#step-5-handle-strings-that-bypass-rosetta-interception)
- [Step 6: Handle Strings NOT Worth Translating](#step-6-handle-strings-not-worth-translating)
- [Step 7: Wire It Up](#step-7-wire-it-up)
- [Step 8: Verify the Translation](#step-8-verify-the-translation)
- [Fixing a Translation File](#fixing-a-translation-file)
- [Updating to a New Version of the Mod](#updating-to-a-new-version-of-the-mod)
- [Shared Translation Packs](#shared-translation-packs)
- [Migrating from non-rosetta translations](#migrating-from-non-rosetta-translations)
- [Terminology & Conventions](#terminology--conventions)
    - [Before translating a mod](#before-translating-a-mod)
- [Reference Examples](#reference-examples)

<!-- /MarkdownTOC -->


## Step 1: Generate the Translation File

Run the extractor from the mod directory:

```bash
cd path/to/mod
rosetta -lru . > <mod_name>/rosetta_ru.nut
```

Important: keep the extractor output as the source of truth. Create the file with
the command above, then edit that file in place. This produces a boilerplate with
all extracted strings having empty `ru = ""` values (replace `ru` with your
target language code throughout). The extractor also generates comments showing
the **original code lines** from which each string was extracted — these help
understand context, especially for complex expressions like ternaries or
concatenations.

Do not hand-recreate or reformat translation pairs. The generated `// FILE: ...`
and source-code `// ...` comments are update keys for `rosetta -r` and
`rosetta -c`. The `<...>` placeholders in generated `en` strings are **hints**
derived from the original code (function/variable names) — do NOT copy their
syntax into translated strings, rewrite them using proper capture types (see Step 4).

Allowed edits:
- Fill `ru = "..."` for literal translations.
- Rewrite `en = ...` only when converting extractor hints into valid `mode = "pattern"` entries.
- Add pattern/plural/helper keys when needed, such as `mode`, `plural`, `n1`, `n2`, `n5`, `split`, and `use`.
- Use a standalone `// en = "..."` line to intentionally ignore extracted strings; remove the pair braces and all other keys for ignored entries.


## Step 2: Fill in Metadata

```squirrel
local rosetta = {
    mod = {id = "mod_example", version = "1.0.0"}  // the mod being translated
    author = "your_name"
    lang = "ru"
}
```


## Step 3: Translate Literal Pairs

Simple string-to-string translations:

```squirrel
{
    en = "Finds extra food after combat"
    ru = "Находит дополнительную еду после боя"
}
```

### Translate by id when the same English means two things

A pair with `en` serves every occurrence of that string. But `"Flail"` is both a weapon and the
attack it grants, so Spanish translation might differentiate them with ids:

```squirrel
{
    en = "Flail"  // the weapon and a legendary name
    es = "Mayal"
}
{
    // filename.attr - a special case for a verb/skill name
    id = "scripts/skills/actives/flail_skill.Name"
    es = "Flagelar"
}
```

An id wins over a literal, so a one specific case is handled by it, the rest fall back to en.
Rosetta knows an id for `Name` and `Description` on items, skills and other things, see `rosetta/hooks.nut` for a full list.

The extractor never emits id pairs, write them by hand.


## Step 4: Write Patterns — the Tricky Part

The extractor generates placeholder syntax like `<positive(Greatly)>` or `<this.m.Cost>` as **hints only**. These are NOT valid Rosetta syntax. You must rewrite them using proper capture types.

### Available capture types (used in `en` patterns)

| Type       | Matches                                          | Example           |
|------------|--------------------------------------------------|-------------------|
| `:int`     | `2`, `3000`, `-15`, `+3`                         | `<hp:int>`        |
| `:val`     | `7`, `-15%`, `1.5`, `1,000`                      | `<chance:val>`    |
| `:word`    | `Hans`, `two-handed`, `Lil'smith`                | `<name:word>`     |
| `:str`     | `a rusty sword`, empty string                    | `<tease:str>`     |
| `:line`    | `a rusty sword\n`, `the last line`               | `<entry:line>`    |
| `:tag`     | `[color=#1e468f]`, `[/color]`, `[b]`             | `<open:tag>`      |
| `:img`     | `[img]gfx/ui/icons/money.png[/img]`              | `<icon:img>`      |
| `:int_tag` | `[color=#1e468f]12[/color]`                      | `<hp:int_tag>`    |
| `:val_tag` | `[color=#8f1e1e]-15%[/color]`                    | `<bonus:val_tag>` |
| `:str_tag` | `[color=#1e468f]Hans the Breaker[/color]`        | `<name:str_tag>`  |

`:val` takes the percent sign itself, so `<v:val>%` never matches: write `<v:val>` or `<v:int>%`.

### How to reference captures in `ru`

- **Without type** `<name>` — insert the captured value as-is
- **With `:t`** `<name:t>` — insert the captured value after recursively translating it through Rosetta
- **With `:t?`** `<name:t?>` — the same, but a value without a translation is inserted as-is, while
  `:t` leaves the whole string untranslated then
- **With a form** `<name:fn>` — insert a form of the captured value given by its pair, see Word forms below

### Common scenarios

**Colorized text that needs translation** — use `<open:tag>` / `<close:tag>` to capture the color tags separately, then translate the text between them:

```squirrel
// Code: positive("Greatly") + " increases the chance..."
// Output: [color=#...]Greatly[/color] increases the chance...
{
    mode = "pattern"
    en = "<open:tag>Greatly<close:tag> increases the chance of encountering champions"
    ru = "<open>Значительно<close> увеличивает шанс встретить чемпионов"
}
```

**Text inside a hint** — adjacent calls merge into one hint, string arguments included; pull the text out:

```squirrel
// Code: "Burn for " + colorPositive(n) + parseString(" [turn(s)|Concept.Turn] on a hit")
// Hint: Burn for <colorPositive(n) + parseString( [turn(s)|Concept.Turn] on a hit)>
{
    mode = "pattern"
    en = "Burn for <n:int_tag> <o:tag>turn(s)<c:tag> on a hit"
    ru = "При попадании поджигает на <n> <o>ход(а)<c>"
}
```

**Links of Nested Tooltips** — a string passed to `parseString()` whole is translated before that,
so keep its links as they are in the code, translating the text in them. A name put for `$ $`
is translated by its own pair:

```squirrel
// Code: parseString("Gain " + colorPositive("+10%") + " [Resolve|Concept.Bravery]")
{
    mode = "pattern"
    en = "Gain <v:val_tag> [Resolve|Concept.Bravery]"
    ru = "Даёт <v> к [решимости|Concept.Bravery]"
}
```

**Colorized value that does NOT need translation** (numbers, percentages) — use `_tag` compound types:

```squirrel
// Code: positive("15%") + " chance to fix..."
{
    mode = "pattern"
    en = "Give <chance:val_tag> chance to fix permanent injury on level up"
    ru = "<chance> шанс исцелить увечье при повышении уровня"
}
```

**Zero without a color** — MSU's `colorize...()` functions leave a zero plain, so `:val_tag` and
`:int_tag` don't match it. If the code may show one, add a second pair with the zero as text:

```squirrel
// Code: colorizeMult(mult) + " [Resolve|Concept.Bravery]"
// Output: [color=#...]15%[/color] [Resolve|Concept.Bravery], or 0% [Resolve|Concept.Bravery]
{
    mode = "pattern"
    en = "<v:val_tag> [Resolve|Concept.Bravery]"
    ru = "<v> к [решимости|Concept.Bravery]"
}
{  // noqa: unmatched (rosetta -c doesn't see it in the code)
    en = "0% [Resolve|Concept.Bravery]"
    ru = "0% к [решимости|Concept.Bravery]"
}
```

Don't replace `:val_tag` with `:str` for that: a pattern with no words outside its captures and
links is tried on every string without a translation, and `:str` makes that slow.

**Colorized dynamic value** (variable content) — use `:str_tag`:

```squirrel
// Code: "Unknown " + enemy(faction)  -- faction is a variable
{
    mode = "pattern"
    en = "Unknown <faction:str_tag>"
    ru = "Неизвестные <faction>"
}
```

**Dynamic string that gets translated separately** — use `:str` in `en`, `:t` in `ru`:

```squirrel
// Code: "Promote " + tease + ", costs " + cost + "[img]...[/img]"
// The tease values like "for even more champions" have their own literal pairs
{
    mode = "pattern"
    en = "Promote <tease:str>, costs <cost:int><img:img>"
    ru = "Повысить <tease:t>, стоимость <cost><img>"
}
```

**Image tags** — use `:img` to capture `[img]...[/img]`:

```squirrel
{
    mode = "pattern"
    en = "Hired for <money:img><hire:int>."
    ru = "Нанят за <money><hire>."
}
```

**Capture that may come already translated** — use `:t?`. The game says "is hit" both
of a body part, which is in English, and of an armor, whose name is translated by then, so `:t`
finds nothing for it:

```squirrel
{
    mode = "pattern"
    en = "<actor:str_tag>'s <part:str> is hit for [b]<dmg:int>[/b] damage"
    ru = "<actor>: <part:t?> получает [b]<dmg>[/b] урона"
}
```

Use it only in a pattern with enough words of its own: `<cause:str> by <killer:str>` fits any line
with "by", and `:t` is what keeps it from translating half of that line.

**Pluralization** — use `plural` key pointing to the counter capture. Provide plural form keys specific to the target language (e.g. `n1`/`n2`/`n5` for Russian, `n1`/`n2` for Spanish — see language definitions in `rosetta/lang.nut` or search for `def.addLang(...)`):

```squirrel
{
    plural = "n"
    en = "Killed <n:int_tag> enem<_:word> in a single battle"
    n1 = "Сразил <n> врага в одном бою"
    n2 = "Сразил <n> врагов в одном бою"
    n5 = "Сразил <n> врагов в одном бою"
}
```

**Word forms** — when a captured word must agree with the rest of the translation, give its
pair extra keys starting with `f`, named as you like, and pick one by `<name:f...>` in `ru`:

```squirrel
{en = "Grim", ru = "Мрачный", ff = "Мрачная", fn = "Мрачное"}
{
    mode = "pattern"
    en = "<adj:word> Lair"
    ru = "<adj:fn> логово"
}
```

A pattern sees only the forms of its own mod's pairs, see Namespaces for sharing them. If the
captured word has no such form, the pattern doesn't apply. A pair with forms but no `ru` only
gives forms, the word alone stays untranslated.

Forms are local on purpose: there is no language-wide list of them to agree on and maintain,
name the ones your mod needs. `ru` is seen by all mods, so a translation that fits only inside
your pattern goes in a form, not in `ru`.

**Namespaces** — a pattern looks up what it captured in its own namespaces first. `:t` then
goes on to the pairs of all the mods, forms don't. The namespace is the `mod.id` of the def
unless `ns` says otherwise, for a single pair or, in the def, for all of them:

- `ns = "+vanilla"` adds the pair to one more namespace, several go with spaces: `"+a b"`.
- `ns = "my_pack"` replaces the default one. The same `ns` in several defs makes them share
  their words, as for a pack translating many mods.

Of the pairs for the same word in a namespace the last added wins. One that is not a mod, nor
set as `ns` in some def, gets a warning in the game's log.

The translation of the game itself is `vanilla`, Rosetta's own pairs are there too. This is how
a mod's words get into someone else's pattern, e.g. Rosetta has "Несколько <name:fgen>" for a
group of enemies, and a mod adding some gives it their forms:

```squirrel
{en = "Ironguards", ru = "Железные стражи", ns = "+vanilla", fgen = "железных стражей"}
```

A pattern has namespaces too: with `ns = "+mod_x"` it sees the words of `mod_x`. `ns` matters
only for captures, a whole string is translated by the pair added last, whatever its `ns`.

**Anchor a pattern on a real word** — Rosetta looks a pattern up by a word outside its
captures. One without such a word is tried on every untranslated string and floods the log
with "partial fail"; stop words, markup and bits glued to a capture, like `'s` in
`<name:str>'s <item:str>`, don't count. When the words come from a list, write a pattern
per list item, as for the Lair above:

```squirrel
{
    mode = "pattern"
    en = "<name:str>'s Pelt Mantle"
    ru = "Накидка из шкур <name:t>"
}
```

**Never reword the English source string just to make it easier to translate** — the
English text is the product and stays as the player should read it. Bend the *pattern*
to fit the source, not the source to fit the pattern. In particular, when the source
pluralizes a word, emit the suffix with the `std.Text.plural()` helper so the English
stays a single contiguous word the `<_:word>` capture can consume, rather than branching
on two full words:

```squirrel
// In the mod source — keeps "1 charge" / "2 charges" but stays extractor-friendly:
"Ready - " + ::std.Text.positive(n) + " charge" + ::std.Text.plural(n) + ", another every turn"
// NOT: ... + (n == 1 ? " charge" : " charges") + ...   // two words → no single :word capture
```

`std.Text.plural(n)` returns `""`/`"s"`; `std.Text.plural(n, "enemy", "enemies")` returns the
whole word. The matching entry is then a normal plural block (`<_:word>` + `n1`/`n2`/`n5`).


## Step 5: Handle Strings That Bypass Rosetta Interception

Rosetta intercepts strings at the Squirrel/JS boundary, or sometimes earlier, like `getName()` and `getDescription()`. If a string is passed to a custom method that forwards it to JS itself (not through the standard tooltip/UI pipeline), Rosetta won't intercept it. In such cases, translate it directly using the `_()` helper in the mod code:

```squirrel
local _ = "Rosetta" in getroottable() ? Rosetta._ : @(s) s;

_player.addLevelUpChanges(_("Promoted Surgeon fixes"), [...])
```

Signs that a string bypasses interception:
- Passed to a custom/modded method that stores it and later sends it to JS
- Stored in flags, serialized data, or custom UI data structures

If you can't modify the mod's code, add a hook. Where it goes depends on who shows the string:
- the game or a framework many mods use, like MSU, Modern Hooks or Nested Tooltips: in Rosetta,
  contact its author
- the mod's own screen: in the translation mod, next to the pairs

### Strings written in JS

Labels of buttons, titles and such are often written right in a mod's `.js` files and never come
through Squirrel. These have pairs of their own, in a separate block of the same file:

```squirrel
::Rosetta.add(rosetta, pairs);
::Rosetta.add(rosetta, {js = true}, [
    // The settings screen, settings_screen.js
    {
        en = "Save"        // createTextButton("Save", ...)
        ru = "Сохранить"
    }
    {
        en = "Info Popup"  // $('<div class="title">Info Popup</div>')
        ru = "Сообщения"
    }
]);
::Rosetta.add(rosetta, {js = true, versions = "<1.3.2"}, [ ... ]);  // for some versions only
```

- Write them by hand: the extractor doesn't read `.js`. `-c` doesn't check these blocks, `-r` keeps
  them as they are. Look for `createTextButton`, `changeButtonText`, `createDialog`, `.html(`,
  `.text(` and texts within `$('<div ...>')`.
- Give a text without the tags around it.
- Only whole texts are matched, there are no patterns, plurals nor ids. A text with a number or
  tags inside, like `numMods + " mods checked"`, needs a hook in JS, in the translation mod.
- A pair works in all the mods, so mind short words: "Leave" is translated the same everywhere.
- Never put there a string coming from Squirrel, it's translated by the usual pairs.

## Step 6: Handle Strings NOT Worth Translating

Some extracted strings should be skipped. To tell the extractor to ignore them on future runs, leave a commented-out `en` line:

```squirrel
    // en = "mod_retinue_ups.<follower.ClassName>"
```

Common reasons to skip:
- Internal identifiers (flag names, IDs, class names)


## Step 7: Wire It Up

1. **Include the translation file** in the mod's entry point (`scripts/!mods_preload/mod_<name>.nut`), inside `mod.queue()`:

```squirrel
mod.queue(function () {
    ::include("<mod_name>/rosetta_ru");
    // ... rest of mod code
});
```

2. **Ensure the translation file is included in the mod's distribution** (zip/package). How this is done depends on the mod's build system.


## Step 8: Verify the Translation

To verify a translation is complete and has no stale entries, use `-c`:

```bash
rosetta -c <mod_name>/rosetta_ru.nut .
```

This exits with error and reports blocks such as **NEW**, **UNMATCHED**,
**PARTIAL**, and **DUPS**. Run as a final check before shipping.


## Fixing a Translation File

Start with `-c` and fix the existing file from its report:

```bash
rosetta -c <mod_name>/rosetta_ru.nut .
```

Report handling:

- **NEW**: copy the reported pair into the translation file and handle it using Steps 2-6 above.
- **UNMATCHED**: the entry's `en` was not produced by any extracted string. Remove it as stale. (Pairs whose value is fed to a `<...:t>` capture of another pattern are credited automatically and won't show up here.) A pair for a string glued at runtime, e.g. an MSU setting description with its lock reason, is never extracted: mark its opening brace, `{  // noqa: unmatched (why the string is not in the source)`.
- **PARTIAL**: fix the pattern or add extra pairs with the same code-reference comments when one source expression produces multiple runtime strings.
- **DUPS**: the same `en` appears more than once. Only the first copy is ever used; the rest are dead weight (even if they carry a distinct code-reference comment — that comment is dropped). Remove the duplicates.
- **STALE CODE**: the block's code-reference comment matches no source code: it is out of date or was written by hand. Put back the exact code the extractor gives for this `en` (`-r` output), never a retelling; otherwise the block is matched by `en` alone and checked against a placeholder, not real values.
- **OUT OF RANGE**: the string is back in the sources, but the version condition of its block excludes their version (see below). Move the pair to the block for all versions, `-r` does it by itself.
- **BROKEN**: the pair never works or looks wrong in the game, the reason is in the header. Fix what it names.
- **NO WORD**: a warning, the check still passes. The pattern has no whole word outside its captures, like `of <town:str>`, so it is tried on every string and may translate a wrong one. Write a pair for each value when these are known, or translate it by a hook where it is shown. If it can't take a wrong string anyway, mark it `{  // noqa: no-word (why)`, along with the other one: `noqa: unmatched, no-word`.

Use `-r` only as a merge helper when many entries changed:

```bash
rosetta -r <mod_name>/rosetta_ru.nut . > new_rosetta_ru.nut
# Then diff/merge new_rosetta_ru.nut into the existing file
```


## Updating to a New Version of the Mod

One translation file may serve several versions of a mod: pairs that only some of them
need go into a separate `::Rosetta.add()` with a target mod version conditioned. `-r` makes these blocks itself when the sources are newer than `mod.version`:

```bash
rosetta -r <mod_name>/rosetta_ru.nut -v1.4.0 . > new_rosetta_ru.nut
```

A translation made for 1.2.1 and updated to 1.3.1, after updating to 1.4.0, probably not all calls:

```squirrel
::Rosetta.add(rosetta, pairs);                       // all versions
::Rosetta.add(rosetta, ">=1.4.0", [ ... ]);          // strings new in 1.4.0
::Rosetta.add(rosetta, "<1.4.0", [ ... ]);           // strings gone in 1.4.0
::Rosetta.add(rosetta, ">=1.3.1, <1.4.0", [ ... ]);  // new in 1.3.1, gone in 1.4.0
::Rosetta.add(rosetta, "<1.3.1", [ ... ]);           // strings gone in 1.3.1
```

`mod.version` becomes 1.4.0, the translations are kept. `-v` defaults to the version in
`scripts/!mods_preload`. Translate the new block, replace the file with the result
and check it with `-c`, which checks only the blocks that hold for the sources' version.


## Shared Translation Packs

The extractor auto-loads `rosetta/pack_<lang>.nut` when it exists. Entries there
are matched silently — strings already covered by pack won't appear in the
generated output. Before writing a new pattern, check `pack_ru.nut` — common game
stat patterns (Durability, Maximum Fatigue, Initiative, Resolve, etc.) are likely
already there. If a generic pattern is missing from pack, add it there rather
than in the mod-specific file.


## Migrating from non-rosetta translations

Old "copy and translate strings" mod translations can be converted to rosetta semi-automatically.
Take the original and the translated copy of the same mod version, dirs or zips, and run:

```bash
rosetta -lru --old <translated-mod> <original-mod> > <mod_name>/rosetta_ru.nut
```

Strings are paired by context, so the result is a draft: review every pair.
`// The translated mod has other code here` marks a pair whose code was changed in the copy;
a context with a different number of strings there keeps `ru` empty and lists the copy's strings
in a comment after it.


## Terminology & Conventions

**Always check the established wording before translating any term — do not guess.** Follow:

- the game's translation,
- the bigger mod, i.e. Reforged, Legends (if you submod),
- overall theme and style: Battle Brothers game about sellswords, set in middle age Europe, having some fantasy elements like witches, weidegangers and greenskins. Follow the game setting. Prefer fun and concise translations over literal or formal ones. Dark and crude humour is ok.

Notes for a language — its game translation, glossary and style — are in `TRANSLATING_<LANG>.md`, e.g. [TRANSLATING_RU.md](TRANSLATING_RU.md).

### Before translating a mod

- The extractor reads a mod zip as is; unpack it only to read the code around a string.
- Before labeling a mod "untranslated", search for an existing `rosetta_ru.nut` anywhere inside the mod's own directory tree. Running the extractor counts extractable strings, not translation status.


## Reference Examples

Available in https://github.com/Suor/battle-brothers-mods:

- Simple mod: `necro/necro/rosetta_ru.nut` — basic literals, patterns with `:tag`/`:int`/`:str_tag`, id-based translations
- Complex mod: `fun_facts/fun_facts/rosetta_ru.nut` — plurals, `:t` recursive translation, `:img`, `:val_tag`, `split`, custom `use` functions, `:word` for consuming English plural suffixes
- Rosetta test suite: `rosetta/test.nut` — several examples from common to tricky ones
