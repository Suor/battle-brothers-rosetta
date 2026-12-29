dofile(getenv("STDLIB_DIR") + "load.nut", true);
dofile("mocks.nut", true);
dofile("scripts/!mods_preload/!rosetta.nut", true);

local Util = ::std.Util, Str = ::std.Str, Debug = ::std.Debug;

function assertEq(a, b) {
    if (Util.deepEq(a, b)) return;
    throw "assertEq failed:\na = " + Debug.pp(a) + "b = " + Debug.pp(b);
}
function assertTr(_en, _ru) {
    assertEq(::Rosetta.translate(_en), _ru)
}

local def = ::Rosetta;
local rosetta = {
    mod = {id = "mod_rosetta", version = ::Rosetta.Version}
    lang = "ru"
}
function setup(_pairs) {
    def.maps = {};
    def.add(rosetta, typeof _pairs == "array" ? _pairs : [_pairs]);
}
::Rosetta.activate("ru");

// Pairs for a mod registered after adding them are loaded once all mods are registered,
// pairs for a mod that isn't installed are not
def.maps = {};
def.add({mod = {id = "mod_absent", version = "1.0.0"}, lang = "ru"}, [{en = "never", ru = "никогда"}]);
def.add({mod = {id = "mod_late", version = "1.0.0"}, lang = "ru"}, [{en = "late", ru = "поздно"}]);
assertEq("ru" in def.maps, false);
::Hooks.register("mod_late", "1.0.0", "Late");
def.addPending();
assertEq([def.translate("never"), def.translate("late")], ["never", "поздно"]);

// A block with a version condition is loaded only for a matching installed version
::Hooks.register("mod_t", "1.2.0", "T");
local modT = {mod = {id = "mod_t", version = "1.2.0"}, lang = "ru"};
def.maps = {};
def.add(modT, [{en = "all", ru = "все"}]);
def.add(modT, ">1.1.3", [{en = "new", ru = "новое"}]);
def.add(modT, "<1.2.0", [{en = "gone", ru = "ушло"}]);
def.add(modT, ">1.1.3, <1.3.2", [{en = "mid", ru = "середина"}]);
def.add(modT, ">= 1.10.0", [{en = "later", ru = "позже"}]);
assertEq(["all" "new" "gone" "mid" "later"].map(@(s) def.translate(s)),
         ["все" "новое" "gone" "середина" "later"]);

// Pairs needing a newer Rosetta are refused with an error
local logError = ::logError, errors = [];
::logError = @(_s) errors.push(_s);
local results = [def.checkVersion({mod = {id = "mod_t"}, lang = "ru", min_rosetta = def.Version}),
                 def.checkVersion({mod = {id = "mod_t"}, lang = "ru", min_rosetta = "99.0.0"})];
::logError = logError;
assertEq(results, [true, false]);
assertEq(errors, ["mod_t ru pairs need Rosetta 99.0.0 or newer, " + def.Version + " is installed"]);

// Adam's hooks mods are registered with a float version
::Hooks.Mods["mod_f"] <- {getVersion = @() 2.1};
local modF = {mod = {id = "mod_f", version = 2.1}, lang = "ru"};
def.maps = {};
def.add(modF, "<3", [{en = "old", ru = "старое"}]);
def.add(modF, ">2.1", [{en = "newer", ru = "новее"}]);
assertEq([def.translate("old"), def.translate("newer")], ["старое", "newer"]);

local condErr = null;
try { def.add(modT, "~1.2.0", []) } catch (err) { condErr = err }
assertEq(condErr, "Bad version condition '~1.2.0' for mod_t");

// A slider without labels shares its values array as labels, the values stay untranslated
setup({en = "never", ru = "никогда"});
local values = ["never"];
local page = {settings = [{values = values, labels = values}]};
def._translateSettingLabels(page);
assertEq([values, page.settings[0].labels], [["never"], ["никогда"]]);

// Pattern tests
assertEq(def.parsePattern("Has a range of <range:int>"),
        ["Has a range of ", {name = "range", sub = "int"}]);
assertEq(def.parsePattern("Has a range of <range:int> tiles"),
        ["Has a range of ", {name = "range", sub = "int"}, " tiles"]);
assertEq(def.parsePattern("range <open:tag><range:int><close:tag>"),
        ["range ", {name = "open", sub = "tag"}, {name = "range", sub = "int"}, {name = "close", sub = "tag"}]);
assertEq(def.parsePattern("Has a range of <range:int_tag> tiles"),
        ["Has a range of ", {name = "range", sub = "int_tag"}, " tiles"]);
assertEq(def.parsePattern("<range:int> tiles"),
        [{name = "range", sub = "int"}, " tiles"]);
assertEq(def.parsePattern("1 ... <range:int>"),
        ["1 ... ", {name = "range", sub = "int"}]);


// ...
local s = "[imgtooltip=mod_msu.Perk+perk_brawny]gfx/ui/perks/perk_40.png[/imgtooltip]"
assertEq(!!def._isInteresting(s), false);
assertEq(!!def._isInteresting("MSU Dummy Player Background"), false);


local html = "<div class='rf_tacticalTooltipAttributeList'><span class='rf_tacticalTooltipAttributeEntry'><img src='coui://gfx/ui/icons/melee_skill.png'/> <span class='rf_tacticalTooltipAttributeValue'>55</span><span class='rf_tacticalTooltipAttributeDelta'>([color=#135213]+5[/color])</span></span><span class='rf_tacticalTooltipAttributeEntry'><img src='coui://gfx/ui/icons/ranged_skill.png'/> <span class='rf_tacticalTooltipAttributeValue'>49</span><span class='rf_tacticalTooltipAttributeDelta'>([color=#135213]+4[/color])</span></span><span class='rf_tacticalTooltipAttributeEntry'><img src='coui://gfx/ui/icons/bravery.png'/> <span class='rf_tacticalTooltipAttributeValue'>45</span><span class='rf_tacticalTooltipAttributeDelta'></span></span><span class='rf_tacticalTooltipAttributeEntry'><img src='coui://gfx/ui/icons/melee_defense.png'/> <span class='rf_tacticalTooltipAttributeValue'>28</span><span class='rf_tacticalTooltipAttributeDelta'>([color=#135213]+28[/color])</span></span><span class='rf_tacticalTooltipAttributeEntry'><img src='coui://gfx/ui/icons/ranged_defense.png'/> <span class='rf_tacticalTooltipAttributeValue'>34</span><span class='rf_tacticalTooltipAttributeDelta'>([color=#135213]+34[/color])</span></span><span class='rf_tacticalTooltipAttributeEntry'><img src='coui://gfx/ui/icons/initiative.png'/> <span class='rf_tacticalTooltipAttributeValue'>79</span><span class='rf_tacticalTooltipAttributeDelta'>([color=#8f1e1e]-16[/color])</span></span></div>";
assert(!def._isInteresting(html))
local bbtag = "[105109103116111111108116105112=109111100095109115117046083107105108108043116104114117115116044101110116105116121073100058052056052055057044099115115067108097115115058114102045110101115116101100045115107105108108045105109097103101]gfx/skills/active_04.png[/105109103116111111108116105112][105109103116111111108116105112=109111100095109115117046083107105108108043115112101097114119097108108044101110116105116121073100058052056052055057044099115115067108097115115058114102045110101115116101100045115107105108108045105109097103101]gfx/skills/active_23.png[/105109103116111111108116105112][105109103116111111108116105112=109111100095109115117046083107105108108043116104114111119095100105114116095115107105108108044101110116105116121073100058052056052055057044099115115067108097115115058114102045110101115116101100045115107105108108045105109097103101]gfx/skills/active_215.png[/105109103116111111108116105112][105109103116111111108116105112=109111100095109115117046083107105108108043107110111099107095098097099107044101110116105116121073100058052056052055057044099115115067108097115115058114102045110101115116101100045115107105108108045105109097103101]gfx/skills/active_10.png[/105109103116111111108116105112][105109103116111111108116105112=109111100095109115117046083107105108108043115104105101108100119097108108044101110116105116121073100058052056052055057044099115115067108097115115058114102045110101115116101100045115107105108108045105109097103101]gfx/skills/active_15.png[/105109103116111111108116105112][105109103116111111108116105112=109111100095109115117046083107105108108043114101099111118101114095115107105108108044101110116105116121073100058052056052055057044099115115067108097115115058114102045110101115116101100045115107105108108045105109097103101]gfx/ui/perks/perk_54_active.png[/105109103116111111108116105112]";
assertEq(def._clean(bbtag), "")

::Rosetta.stats.rule_uses = 100; // check logging stats

// Translate via pattern
setup({
    mode = "pattern"
    en = "Has a range of <range:int> tiles"
    ru = "Дальность <range> клеток"
})
assertTr("Has a range of 5 tiles", "Дальность 5 клеток");

local replacementRe = def.replacePartRe;
def.replacePartRe = {capture = function (_str, _pos) {
    local matches = replacementRe.capture(_str, _pos);
    // Squirrel can return a stale, empty range for an unmatched flag.
    if (matches != null && matches.len() == 4 && _pos == 0) matches[3] = {begin = 0, end = 0};
    return matches;
}};
setup({
    mode = "pattern"
    en = "<actor:str_tag> has hit <victim:str_tag>'s shield for <damage:int> damage"
    ru = "<actor> нанёс щиту <victim> <damage> урона"
});
def.replacePartRe = replacementRe;
assertTr("[color=red]Nomad[/color] has hit [color=blue]Khalil[/color]'s shield for 1 damage",
         "[color=red]Nomad[/color] нанёс щиту [color=blue]Khalil[/color] 1 урона");

setup({
    mode = "pattern"
    en = "Has a range of <open:tag><range:int><close:tag> tiles"
    ru = "Дальность <open><range><close> клеток"
})
assertTr("Has a range of [b]5[/b] tiles", "Дальность [b]5[/b] клеток");

setup({
    mode = "pattern"
    en = "Has a range of <range:int_tag> tiles"
    ru = "Дальность <range> клеток"
})
assertTr("Has a range of [b]5[/b] tiles", "Дальность [b]5[/b] клеток");
assertTr("it Has a range of [b]5[/b] tiles", "it Has a range of [b]5[/b] tiles"); // prefix
assertTr("Has a range of [b]5[/b] tiles.", "Has a range of [b]5[/b] tiles."); // suffix

// plurals
setup({
    plural = "range"
    en = "Has a range of <range:int> tiles"
    n1 = "Дальность - <range> клетка"
    n2 = "Дальность - <range> клетки"
    n5 = "Дальность - <range> клеток"
})
assertTr("Has a range of 1 tiles", "Дальность - 1 клетка");
assertTr("Has a range of 31 tiles", "Дальность - 31 клетка");
assertTr("Has a range of 23 tiles", "Дальность - 23 клетки");
assertTr("Has a range of 5 tiles", "Дальность - 5 клеток");
assertTr("Has a range of 14 tiles", "Дальность - 14 клеток");

setup({
    plural = "range"
    en = "Has a range of <range:int_tag> tiles"
    n1 = "Дальность - <range> клетка"
    n2 = "Дальность - <range> клетки"
    n5 = "Дальность - <range> клеток"
})
assertTr("Has a range of [b]4[/b] tiles", "Дальность - [b]4[/b] клетки");

// Reverse labels and no proper contenKey
setup({
    mode = "pattern"
    en = "<x:int> and <y:int>"
    ru = "<y> и <x>"
})
assertTr("11 and 22", "22 и 11");

// This works using "" rule key
setup({
    mode = "pattern"
    en = "Some<x:int>"
    ru = "Типа<x>"
})
assertTr("Some2", "Типа2");

// Label match as a potential contentKey
setup({
    mode = "pattern"
    en = "<name:word> says hello"
    ru = "<name> передаёт привет"
})
assertTr("Yarg says hello", "Yarg передаёт привет");
assertTr("Йарг says hello", "Йарг передаёт привет"); // Check matching non-english words


setup({
    mode = "pattern"
    en = "with <others:str> you only"
    ru = "с <others> вы только"
})
assertTr("with Nimble you only", "с Nimble вы только");
// Multi-word :str -- exposed Squirrel's regexp backtracking bug, motivated matchParts().
assertTr("with Nimble and Battle Forged you only", "с Nimble and Battle Forged вы только");

setup({
    mode = "pattern"
    en = "with <item:str><num:int> item"
    ru = "с предметом <item><num>"
})
assertTr("with Sword+1 item", "с предметом Sword+1");
assertTr("with Battle Axe+1 item", "с предметом Battle Axe+1");

// :line -- like :str but bounded by \n; eats the trailing \n (or end of string)
assertEq(def.parsePattern("Spent <x:line>"),
        ["Spent ", {name = "x", sub = "line"}]);

setup({
    mode = "pattern"
    en = "Spent <x:line>"
    ru = "Потратил <x>"
})
assertTr("Spent foo", "Потратил foo");
// The fix: :line does not cross \n -- with :str the rule would greedy-eat past
// the newline and translate "Spent foo\nrest" as "Потратил foo\nrest".
assertTr("Spent foo\nrest", "Spent foo\nrest"); // didn't match, returned as-is

// :line eats the trailing \n; the literal that follows starts AFTER it.
setup({
    mode = "pattern"
    en = "<x:line>then <y:str>"
    ru = "<x>далее <y>"
})
assertTr("first\nthen rest", "first\nдалее rest");

// :line at the very end matches an empty rest
setup({
    mode = "pattern"
    en = "Buy price: <price:val_tag>%<tail:line>"
    ru = "Цена покупки: <price>%<tail>"
})
assertTr("Buy price: [color=#8f1e1e]120[/color]%", "Цена покупки: [color=#8f1e1e]120[/color]%");
assertTr("Buy price: [color=#8f1e1e]120[/color]% vs 100", "Цена покупки: [color=#8f1e1e]120[/color]% vs 100");

// Limitation: :line is greedy and the engine doesn't backtrack -- same family
// of issues as :str via single regex. Don't place :line before a non-\n anchor;
// it will eat it whole and the rule won't match.
setup({
    mode = "pattern"
    en = "<x:line> tail"
    ru = "<x> хвост"
})
assertTr("abc tail", "abc tail"); // didn't match

// A template var keeps its color tag around the translated text
setup({en = "Direwolves", ru = "Лютоволки"});
assertEq(["Direwolves" "[color=#6f91c9]Direwolves[/color]" 7 "Hans"].map(@(v) def.translateVar(v)),
         ["Лютоволки" "[color=#6f91c9]Лютоволки[/color]" 7 "Hans"]);

// Nested hint lines, as Reforged lists the recipes an item goes into, are translated too
setup({en = "Direwolves", ru = "Лютоволки"});
assertEq(def.translateTooltip([{id = 50, text = "Direwolves", children = [{id = 10, text = "Direwolves"}]}]),
         [{id = 50, text = "Лютоволки", children = [{id = 10, text = "Лютоволки"}]}]);

// A literal color tag glued to a capture is not the rule's key
setup({
    mode = "pattern"
    en = "[color=%negative%]<dmg:int>[/color] Hitpoints"
    ru = "[color=%negative%]<dmg>[/color] здоровья"
})
assertTr("[color=%negative%]5[/color] Hitpoints", "[color=%negative%]5[/color] здоровья");

setup({
    mode = "pattern"
    en = "Use <open:tag><ap:int> AP<close:tag> and <fat:str_tag> less fatigue."
    ru = "Тратит только <open><ap> ОД<close> и на <fat> меньше выносливости."
})
assertTr(
    "Use [color=#135213]4 AP[/color] and [color=#135213]25%[/color] less fatigue.",
    "Тратит только [color=#135213]4 ОД[/color] и на [color=#135213]25%[/color] меньше выносливости."
)


setup({
    mode = "pattern"
    en = "this perk has a <chance:val_tag> chance"
    ru = "По достижении 5 уровня есть <chance> шанс"
})
assertTr(
    "this perk has a [color=#135213]70%[/color] chance",
    "По достижении 5 уровня есть [color=#135213]70%[/color] шанс"
)


setup({
    plural = "cost"
    en = "costs <cost:val> crowns"
    n1 = "стоит <cost> крона"
    n2 = "стоит <cost> кроны"
    n5 = "стоит <cost> крон"
})
assertTr("costs 500 crowns", "стоит 500 крон")
assertTr("costs 2,000 crowns", "стоит 2,000 крон") // n5, not n2: the separator must not truncate
assertTr("costs 1,234,567 crowns", "стоит 1,234,567 крон")
// a lone comma is not a thousands group, so <cost:val> stops at "1" and " crowns" won't match
assertTr("costs 1,00 crowns", "costs 1,00 crowns")

setup({
    mode = "pattern"
    en = "costs <cost:val_tag> crowns"
    ru = "стоит <cost> крон"
})
assertTr("costs [color=#135213]20,000[/color] crowns", "стоит [color=#135213]20,000[/color] крон")
assertTr("costs [color=#135213]-1.5%[/color] crowns", "стоит [color=#135213]-1.5%[/color] крон")
assertTr("costs [color=#135213]1,000.5%[/color] crowns", "стоит [color=#135213]1,000.5%[/color] крон")


// Bad rules
try {
    setup({
        mode = "pattern"
        en = "this perk has a <chance:abc> chance"
        ru = "... <chance> ..."
    })
} catch (err) {
    assert(Str.startswith(err, "Label type 'abc' is not supported"))
}

try {
    setup({
        mode = "pattern"
        en = "this perk has a <chance:val> chance"
        ru = "... <not_found> ..."
    })
} catch (err) {
    assert(Str.startswith(err, "Label 'not_found' is in 'ru' but not in 'en'"))
}

local threw = false;
try {
    setup({
        mode = "pattern"
        en = "<open:tag>+10%<close:tag> and <open:tag>+20%<close:tag>"
        ru = "<open>+10%<close> и <open>+20%<close>"
    })
} catch (err) {
    threw = true;
    assert(Str.startswith(err, "Duplicate capture 'open' in 'en'"))
}
assert(threw);


// Double translation
setup([
    {
        plural = "uses"
        en = "Used nine lives <uses:int> times<end:str>"
        n1 = "Использовал 'Девять жизней' <uses> раз<end:t>"
        n2 = "Использовал 'Девять жизней' <uses> раза<end:t>"
        n5 = "Использовал 'Девять жизней' <uses> раз<end:t>"
    }
    {
        mode = "pattern"
        en = "Used nine lives once<end:str>"
        ru = "Однажды использовал 'Девять жизней'<end:t>"
    }
    {
        en = ", died every time"
        ru = ", помирал каждый раз"
    }
    {
        en = ", died anyway"
        ru = ", всё равно подох"
    }
    {
        plural = "saves"
        en = ", survived <saves:int> times"
        n1 = ", выжил <saves> раз"
        n2 = ", выжил <saves> раза"
        n5 = ", выжил <saves> раз"
    }
    {
        en = ", survived once"
        ru = ", выжил разок"
    }
])
assertTr(
    "Used nine lives 2 times, survived once",
    "Использовал 'Девять жизней' 2 раза, выжил разок"
)
assertTr(
    "Used nine lives 7 times, died every time",
    "Использовал 'Девять жизней' 7 раз, помирал каждый раз"
)
assertTr(
    "Used nine lives 7 times, survived 3 times",
    "Использовал 'Девять жизней' 7 раз, выжил 3 раза"
)
assertTr(
    "Used nine lives once, died anyway",
    "Однажды использовал 'Девять жизней', всё равно подох"
)

// Non-obvious rule keys
setup({
    mode = "pattern"
    en = "<open:tag>is not perfect<close:tag>, i.e. "
    ru = "<open>не идеально<close>, т.е. "
})
assertTr(
    "[b]is not perfect[/b], i.e. ",
    "[b]не идеально[/b], т.е. "
)

setup({
    mode = "pattern"
    en = "<num:int> day<s:str>"
    // en = "<num:int> day<|s>"
    ru = "<num> дней"
})
assertTr("1 day", "1 дней")
assertTr("5 days", "5 дней")

setup({
    plural = "days"
    en = "Light Wounds (<days:int> day<s:str>)"
    n1 = "Лёгкие раны (<days> день)"
    n2 = "Лёгкие раны (<days> дня)"
    n5 = "Лёгкие раны (<days> дней)"
})
assertTr("Light Wounds (1 day)", "Лёгкие раны (1 день)")
assertTr("Light Wounds (2 days)", "Лёгкие раны (2 дня)")

setup({
    mode = "pattern"
    en = "<num:int> day<s:str><img:tag>"
    ru = "<num> дней<img>"
})
assertTr("1 day[img]", "1 дней[img]")
assertTr("5 days[img=123]", "5 дней[img=123]")


::Rosetta.stats.rule_uses = 200; // check logging stats

setup([
    {
        mode = "pattern"
        en = "<title:str> (Failed)"
        ru = "<title:t> (Провал)"
    }
    {
        en = "Something"
        ru = "Что-то"
    }
])
assertTr("Something (Failed)", "Что-то (Провал)")

// Don't allow partial
setup({
    mode = "pattern"
    en = "<title:str> (Failed)"
    ru = "<title:t> (Провал)"
})
assertTr("Something (Failed)", "Something (Failed)")


setup([
    {
        // mode = "pattern"
        en = "Hired for <end:str>"
        split = "\n"
    }
    {
        mode = "pattern"
        en = "Hired for <money:img><hire:int>."
        ru = "Нанят за <money><hire>."
    }
    {
        mode = "pattern"
        en = "Spent <spent:str>"
        ru = "Потратил <spent>"
    }
    // {
    //     mode = "pattern"
    //     en = "<start:str>\nTCO ~ <end:str>"
    //     split = "\n"
    // }
    {
        mode = "pattern"
        en = "TCO ~ <money:img><total:int>"
        ru = "TCO ~ <money><total>"
    }
])
assertTr("Hired for [img]...[/img]171.", "Нанят за [img]...[/img]171.")
assertTr("Hired for [img]...[/img]171.\nSpent 45\nTCO ~ [img]...[/img]267",
         "Нанят за [img]...[/img]171.\nПотратил 45\nTCO ~ [img]...[/img]267")


setup([
    {
        // local text = "Was " + Str.join(", ", desc);
        mode = "pattern"
        en = "Was <middle:str> times"
        function use(_str, _m) {
            return "Был " + ::Rosetta.useSplit(this, ", ", _m.middle + " times")
        }
    }
    {
        // .map(@(n) format("%s %d times", n, effects[n]));
        plural = "n"
        en = "<effect:str> <n:int> times"
        n1 = "<effect:t> <n> раз"
        n2 = "<effect:t> <n> раза"
        n5 = "<effect:t> <n> раз"
    }
    {
        en = "charmed"
        ru = "зачарован"
    }
    {
        en = "swallowed"
        ru = "проглочен"
    }
    {
        en = "netted"
        ru = "спутан"
    }
    {
        en = "stunned"
        ru = "оглушён"
    }
])
assertTr("Was stunned 2 times, swallowed 5 times", "Был оглушён 2 раза, проглочен 5 раз")

// <x:t?> leaves the capture as is when there is no translation, where :t fails the rule
setup([
    {mode = "pattern", en = "<who:str>'s <part:str> is hit", ru = "<part:t?> (<who>): попадание"}
    {mode = "pattern", en = "Lost the <item:str>", ru = "Потерян предмет: <item:t>"}
    {en = "head", ru = "голова"}
])
assertEq(["Bob's head is hit" "Bob's Кольчуга is hit" "Bob's Mail Shirt is hit"
          "Lost the Mail Shirt"].map(@(s) def.translate(s)),
         ["голова (Bob): попадание" "Кольчуга (Bob): попадание" "Mail Shirt (Bob): попадание"
          "Lost the Mail Shirt"]);

// Only :t may be lax
try {
    setup({mode = "pattern", en = "<adj:word> Lair", ru = "<adj:fn?> логово"});
    throw "no error";
} catch (err) {
    assert(Str.startswith(err, "Only :t may have '?', not ':fn?'"));
}

// Forms: <x:fn> picks a pair's fn, a rule sees only the forms of its own mod,
// a pair with forms only doesn't translate the string itself
setup([
    {en = "Grim", ff = "Мрачная", fn = "Мрачное"}
    {mode = "pattern", en = "<adj:word> Lair", ru = "<adj:fn> логово"}
    {mode = "pattern", en = "<adj:word> Cave", ru = "<adj:ff> пещера"}
    {mode = "pattern", en = "<adj:word> Den", ru = "<adj:fm> берлога"}
])
assertEq(["Grim" "Grim Lair" "Grim Cave"].map(@(s) def.translate(s)),
         ["Grim" "Мрачное логово" "Мрачная пещера"]);
assertTr("Grim Den", "Grim Den"); // no such form
assertTr("Dark Lair", "Dark Lair"); // no such pair

def.add(modT, [{mode = "pattern", en = "<adj:word> Hollow", ru = "<adj:fn> дупло"}]);
assertTr("Grim Hollow", "Grim Hollow");
def.add(modT, [{en = "Grim", fn = "Хмурое"}]);
assertEq(["Grim Hollow" "Grim Lair"].map(@(s) def.translate(s)), ["Хмурое дупло" "Мрачное логово"]);

// Namespaces: a rule looks its captures up in its own ones first, :t then goes to all the pairs,
// forms don't
::Hooks.register("mod_u", "1.0.0", "U");
local modU = {mod = {id = "mod_u", version = "1.0.0"}, lang = "ru"};
local function with(_def, _ns) {
    local ret = clone _def;
    ret.ns <- _ns;
    return ret;
}
local caveT = {mode = "pattern", en = "Cave of <who:str>", ru = "Пещера: <who:t>"};
local caveF = {mode = "pattern", en = "Den of <who:str>", ru = "Логово <who:fgen>"};
local all = @(...) vargv.map(@(s) def.translate(s));

// The mod's own translation wins over the one added last
def.maps = {};
def.add(modT, [caveT, {en = "Wurm", ru = "Змей"}]);
def.add(modU, [{en = "Wurm", ru = "Червь"}, {en = "Bear", ru = "Медведь"}]);
assertEq(all("Wurm", "Cave of Wurm", "Cave of Bear"), ["Червь", "Пещера: Змей", "Пещера: Медведь"]);

// Its own pair translating to itself is a translation
def.maps = {};
def.add(modT, [caveT, {en = "Davkul", ru = "Davkul"}]);
assertEq(all("Cave of Davkul", "Cave of Gilder"), ["Пещера: Davkul", "Cave of Gilder"]);

// "+ns" adds a pair to one more namespace, the last added wins in it, as everywhere
def.maps = {};
def.add(modU, [{en = "Wurms", ns = "+mod_t", fgen = "червей"}, {en = "Bears", fgen = "медведей"},
               {en = "Bats", ns = "+mod_t", fgen = "мышей"}]);
def.add(modT, [caveF, {en = "Wurms", fgen = "змеев"}]);
def.add(modU, [{en = "Wurms", ns = "+mod_t", fgen = "червяков"}]);
assertEq(all("Den of Wurms", "Den of Bats", "Den of Bears"),
         ["Логово червяков", "Логово мышей", "Den of Bears"]);

// The pair stays in its own mod too
def.add(modU, [{mode = "pattern", en = "Nest of <who:str>", ru = "Гнездо <who:fgen>"}]);
assertEq(all("Nest of Bats", "Nest of Bears"), ["Гнездо мышей", "Гнездо медведей"]);

// "ns" without a plus replaces the mod's own namespace
def.maps = {};
def.add(modT, [caveF]);
def.add(modU, [{en = "Bats", ns = "mod_t", fgen = "мышей"}
               {mode = "pattern", en = "Nest of <who:str>", ru = "Гнездо <who:fgen>"}]);
assertEq(all("Den of Bats", "Nest of Bats"), ["Логово мышей", "Nest of Bats"]);

// The def's ns goes for all its pairs: a shared one, or an extension working both ways
def.maps = {};
def.add(with(modT, "pack"), [caveF, {en = "Bats", fgen = "мышей"}]);
def.add(with(modU, "pack"), [{en = "Wurms", fgen = "змеев"}
                             {mode = "pattern", en = "Nest of <who:str>", ru = "Гнездо <who:fgen>"}]);
assertEq(all("Den of Wurms", "Nest of Bats"), ["Логово змеев", "Гнездо мышей"]);
def.maps = {};
def.add(modT, [caveF, {en = "Bats", fgen = "мышей"}]);
def.add(with(modU, "+mod_t"), [{en = "Wurms", fgen = "змеев"}
                               {mode = "pattern", en = "Nest of <who:str>", ru = "Гнездо <who:fgen>"}]);
assertEq(all("Den of Wurms", "Nest of Bats"), ["Логово змеев", "Гнездо мышей"]);

// Several at once, a pair's pluses go atop the def's ns
def.maps = {};
def.add(with(modU, "pack"), [{en = "Bats", ns = "+mod_t mod_x", fgen = "мышей"}]);
local bats = {Bats = {fgen = "мышей"}};
assertEq(def.maps.ru.forms, {pack = bats, mod_t = bats, mod_x = bats});

// A namespace that is neither a mod, nor the game, nor declared by a def is warned about once
def.nsKnown = {vanilla = true};
def.nsUsed = {};
def.add(with(modT, "pack"), [{en = "Bats", ns = "+vanila", ru = "мыши"}
                             {en = "Bears", ns = "+vanila vanilla mod_u", ru = "медведи"}]);
def.add(modU, [{en = "Wurms", ns = "+pack", ru = "змеи"}]);
local logWarning = ::logWarning, warnings = [];
::logWarning = @(_s) warnings.push(_s);
def.checkNs();
def.checkNs();
::logWarning = logWarning;
assertEq(warnings, ["rosetta: Unknown namespace vanila in ru pairs for mod_t"]);

// The language's own key is not a form
def.maps = {};
::Rosetta.addLang("fr", {detect = @() false});
def.add({mod = rosetta.mod, lang = "fr"}, [{en = "Grim", fr = "Sinistre", fn = "x"}]);
assertEq(def.maps.fr.forms.mod_rosetta, {Grim = {fn = "x"}});

// Rules failing on the same tail don't retranslate it, so the work grows linearly with "'s"
local pairs = [{en = "Gilder", ru = "Гильдера"}, {en = "eye", ru = "глаз"}];
foreach (n in ["name" "creature" "knight" "leader" "priest" "bro"])
    pairs.push({mode = "pattern", en = "<" + n + ":str>'s <item:str>", ru = "<item:t> <" + n + ":t>"});
setup(pairs);
local matchParts = def.matchParts, calls = 0;
def.matchParts = function (...) {
    if (++calls > 1000) throw "matchParts called too many times";
    local args = [this];
    args.extend(vargv);
    return matchParts.acall(args);
}
local many = "", ok = [];
for (local i = 0; i < 10; i++) {
    many += "Start the Gilder's eye, are we not ";
    ok.push("Gilder's");
}
local res = [def.translate(many), def.translate(Str.join(" ", ok) + " eye")];
def.matchParts = matchParts;
assertEq(res, [many, "глаз" + Str.join("", ok.map(@(_) " Гильдера"))]);


// A changed text falls back to its pieces: lines, template alternatives and speech
setup({
    en = "[img]a.png[/img]{You see a man.%SPEECH_ON%Give me gold!%SPEECH_OFF%He waits. | Nobody is here.}\n\nWhat now, captain?"
    ru = "[img]a.png[/img]{Ты видишь мужика.%SPEECH_ON%Гони золото!%SPEECH_OFF%Он ждёт. | Здесь никого.}\n\nЧто теперь, капитан?"
});
assertTr("[img]a.png[/img]{You see a man.%SPEECH_ON%Give me beer!%SPEECH_OFF%He waits. | Nobody is here.}\n\nWhat now, captain?",
         "[img]a.png[/img]{Ты видишь мужика.%SPEECH_ON%Give me beer!%SPEECH_OFF%Он ждёт. | Здесь никого.}\n\nЧто теперь, капитан?");
// Spaces around a piece are kept, a piece may start or end the text
assertTr("\n  Nobody is here. \nNew line", "\n  Здесь никого. \nNew line");
// Nothing known or nothing to split
assertTr("Some other\ntext here", "Some other\ntext here");
assertTr("Nobody is here.", "Nobody is here.");

// A mod only needs a pair for the piece it changes, such a pair also wins over a derived one
setup([{en = "Old first line\nSame second line", ru = "Старая первая\nТа же вторая"}
       {en = "New first line", ru = "Новая первая"}]);
assertTr("New first line\nSame second line", "Новая первая\nТа же вторая");
def.add(rosetta, [{en = "Same second line", ru = "Своя вторая"}]);
assertTr("New first line\nSame second line", "Новая первая\nСвоя вторая");
assertTr("Old first line\nSame second line", "Старая первая\nТа же вторая");

// Only what lacks a translation is logged
local logInfo = ::logInfo, infos = [];
::logInfo = @(_s) infos.push(_s);
def.translate("New first line\nBrand new second line");
::logInfo = logInfo;
assertEq(infos.filter(@(_, s) s.find("NOT FOUND") != null), ["rosetta: NOT FOUND Brand new second line"]);

// Pieces aren't derived from a translation with other separators, nor from single words
setup([{en = "One two\nthree four", ru = "Раз два три четыре"}
       {en = "Five six\nseven {eight nine}", ru = "Пять {шесть}\nсемь"}
       {en = "Flail\nHits hard", ru = "Кистень\nБьёт больно"}]);
assertEq(def.maps.ru.pieces, {["Hits hard"] = "Бьёт больно"});

// A text stays as is when only little of it is known
setup({en = "You nod.", ru = "Ты киваешь."});
assertTr("You nod.%SPEECH_ON%Fine by me.%SPEECH_OFF%", "Ты киваешь.%SPEECH_ON%Fine by me.%SPEECH_OFF%");
local fresh = "You nod.%SPEECH_ON%That is a completely new story nobody has translated yet.%SPEECH_OFF%";
assertTr(fresh, fresh);

// References are not alternatives, translations may reorder them
setup({en = "Raises [Resolve|Concept.Bravery] and [Hitpoints|Concept.Hitpoints]\nLasts until the next morning"
       ru = "Повышает [Здоровье|Concept.Hitpoints] и [Решимость|Concept.Bravery]\nДлится до утра"});
assertTr("Raises [Resolve|Concept.Bravery]\nLasts until the next morning",
         "Raises [Resolve|Concept.Bravery]\nДлится до утра");

// A pattern goes first, and its :t doesn't take a partial translation
setup([{en = "Good day\nOld news", ru = "Добрый день\nСтарые вести"}
       {mode = "pattern", en = "Herald says: <what:str>", ru = "Глашатай: <what:t>"}]);
assertTr("Herald says: Good day\nOld news", "Глашатай: Добрый день\nСтарые вести");
assertTr("Herald says: Good day\nFresh news", "Herald says: Good day\nFresh news");
assertTr("Herald says: hi\nOld news", "Herald says: hi\nСтарые вести");


// setup({
//     mode = "pattern"
//     en = "Level <lvl:int>, Health <hp:val>%" // val slurps %
//     ru = "Уровень <lvl>, Здоровье <hp>%"
// })
// assertTr("Level 3, Health 100%", "Уровень 3, Здоровье 100%")


print("Tests OK\n");
