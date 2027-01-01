from pprint import pprint
import io
import re
from textwrap import dedent, indent

import sys
import pytest
from rosetta import extract, candidates, match_old, load_ref, run_check, check, OPTS, \
    FAILED_FILES, \
    SEEN, REF_PAIRS, REF_RULES, CODE_RULES, REF_BLOCKS, KNOWN_WORDS, _refresh_code, \
    BROKEN, _dup_captures, _bad_pattern_captures, \
    REF_CONDS, REF_ALL_BLOCKS, REF_INFO, OUT_OF_RANGE_BLOCKS, detect_version, version_matches, \
    extract_with_ref, CODE_ENS, STALE_CODE_BLOCKS, _format, main, red

OPTS['context'] = True
OPTS['debug'] = True
OPTS['failfast'] = True


def test_concat():
    code = 'print();\nlocal s = "Hello, " + "there"\nprint()'
    assert list_pairs(code) == [
        {'_code': ['local s = "Hello, " + "there"'], 'en': 'Hello, there', 'ru': '', '_context': 's'}
    ]

def test_concat_2_lines():
    code = '''
local s = "Hello, "
        + "there"
'''
    assert list_pairs(code) == [
        {'_code': ['local s = "Hello, "',
                   '        + "there"'],
        'en': 'Hello, there', 'ru': '', '_context': 's'}
    ]

def test_dangling_paren():
    code = '''
    ::Tactical.EventLog.log(
        ::Const.UI.getColorizedEntityName(actor) + " restores some armor"
    );'''
    assert list_pairs(code) == [
        {
            '_code': [
                '        ::Const.UI.getColorizedEntityName(actor) + " restores some armor"',
            ],
            '_context': '::Tactical.EventLog.log()',
            'en': '<::Const.UI.getColorizedEntityName(actor)> restores some armor',
            'mode': 'pattern',
            'ru': '',
        },
    ]


def test_str_in_array():
    code = '''
    this.m.Rumors = [
        "Word around %settlement% is grim."
    ];'''
    assert list_pairs(code) == [
        {
            '_code': ['        "Word around %settlement% is grim."'],
            '_context': 'm.Rumors',
            'en': 'Word around %settlement% is grim.',
            'mode': 'pattern',
            'ru': '',
        },
    ]


def test_verbatim():
    code = '''
::A <- @"Say ""hi"" to
C:\\ and http://x";
::B <- @"Second
string";
local s = @"Hello, " + name;'''
    assert list_pairs(code) == [
        {'_context': '::A', 'en': 'Say "hi" to\nC:\\ and http://x', 'ru': ''},
        {'_context': '::B', 'en': 'Second\nstring', 'ru': ''},
        {'_code': ['local s = @"Hello, " + name;'], '_context': 's',
         'en': 'Hello, <name>', 'mode': 'pattern', 'ru': ''},
    ]


def test_str_in_array_no_commas():
    code = '''
    this.m.Rumors = [
        "Grim %settlement%."
        "Dire %settlement%."
    ];'''
    assert [(p['_code'], p['en']) for p in list_pairs(code)] == [
        (['        "Grim %settlement%."'], 'Grim %settlement%.'),
        (['        "Dire %settlement%."'], 'Dire %settlement%.'),
    ]


def test_concat_in_func():
    code = '''
        ::MSU.Class.EnumSetting("selectMode",
        "Select which bros become masters:" +
        " none - no new masters"
    );'''
    assert list_en(code) == ["Select which bros become masters: none - no new masters"]

def test_func_with_3_strings():
    code = '::MSU.Class.EnumSetting("selectMode", "hoThere", "no new masters");'
    assert list_en(code) == ["no new masters"]


def test_concat_ref():
    code = 'local s = "Hello, " + name'
    assert list_en(code) == ["Hello, <name>"]

def test_concat_ref_back():
    code = 'local s = name + " heals somewhat";'
    assert list_en(code) == ["<name> heals somewhat"]

def test_concat_paren():
    code = 'local s = "Hello, " + (name + "!")'
    assert list_en(code) == ["Hello, <name>!"]

def test_concat_paren_back():
    code = 'local s = (m.Name + " " + m.Title) + " dies"'
    assert list_en(code) == ["<m.Name> <m.Title> dies"]


def test_func():
    code = 'local s = "Requires " + Text.negative(fat) + " fatigue"'
    assert list_en(code) == ["Requires <Text.negative(fat)> fatigue"]

def test_func_first():
    code = 'Text.positive("is perfect") + ", i.e. "'
    assert list_en(code) == ["<Text.positive(is perfect)>, i.e. "]

def test_unknown_func_first():
    code = 'someFunc("is perfect") + ", i.e. "'
    assert list_en(code) == ["<someFunc(is perfect)>, i.e. "]

def test_func_dot():
    code = '''_entity.getName() + " against " + this.m.getEntity().getName() + "!");'''
    assert list_en(code) == ["<_entity.getName()> against <this.m.getEntity().getName()>!"]


def test_chained_call_arg():
    code = 'this.getFaction(this.m.Faction).addPlayerRelation(Const.RelationCancel, "Broke a contract");'
    assert list_en(code) == ["Broke a contract"]

def test_stop_func_chained():
    code = 'this.getFlags().add("ghoul");\nthis.Tooltip.add("Some real text here");'
    assert list_en(code) == ["Some real text here"]


def test_plural():
    code = 'Text.damage(kills) + Text.plural(kills, " wolf", " wolves"))'
    assert list_en(code) == ["<Text.damage(kills) + Text.plural(kills,  wolf,  wolves)>"]


def test_failed_to_parse():
    OPTS['failfast'] = False
    code = 'text = "Only receive " + Text.positive((100 ! bonus) + "%") + " of any attack damage"'
    assert list_en(code) == ["Only receive <Text.positive>", " of any attack damage"]
    OPTS['failfast'] = True

def test_complex_expr():
    code = 'text = "Only receive " + Text.positive((100 - bonus) + "%") + " of any attack damage"'
    assert list_en(code) == ["Only receive <Text.positive(100-bonus + %)> of any attack damage"]

def test_ternary_string_var():
    code = '''local x = condition ? "First option" : secondOption'''
    assert list_en(code) == ["First option"]

def test_ternary_var_string():
    code = '''local x = condition ? firstOption : "Second option"'''
    assert list_en(code) == ["Second option"]

def test_tricky_ternary():
    code = '''
        "which " + (bonus == this.m.BonusMax ? Text.positive("is perfect") + ", i.e. " :
                                       bonus > 0 ? Text.negative("is not perfect") + ", i.e. " :
                                       Text.negative("disables Stabilized") + ", get back to ")'''
    assert list_en(code) == [
        "which <Text.positive(is perfect)>, i.e. ",
        "which <Text.negative(is not perfect)>, i.e. ",
        "which <Text.negative(disables Stabilized)>, get back to ",
    ]


def test_value_destroyed():
    code = '''throw "Mod '" + codeName + "' is using an illegal code name"'''
    assert list_en(code) == []

def test_stop_func():
    code = '''::logInfo("mods_hookExactClass " + name);'''
    assert list_en(code) == []

def test_stop_func_string_contains():
    code = '''if (::String.contains(categories, "топор") || this.String.contains(s, "Axe")) {}'''
    assert list_en(code) == []

def test_stop_func_conflict_with():
    code = '''mod.conflictWith("mod_legends < 16.0.0-alpha", "quicker");'''
    assert list_en(code) == []

def test_stop_func_ternary():
    code = ''' logInfo("mod_hooks: " + (cond ? friendlyName : "") + " version."); '''
    assert list_en(code) == []

def test_stop_func_second_arg():
    code = '''mod.require("mod_msu >= 1.6.0", "stdlib is interesting");'''
    assert list_en(code) == []

def test_stop_func_parse_error():
    code = '''logInfo("* " + _entity.getName() + ": Using " + !);'''
    assert list_en(code) == []


def test_flags():
    code = 'Flags.get("my str")'
    assert list_en(code) == []
    code = 'Flags.get("key") + "my str"'
    assert list_en(code) == ["<Flags.get(key)>my str"]
    code = '"a" + Flags.get("key") + "my str"'
    assert list_en(code) == ["a<Flags.get(key)>my str"]
    code = '"there are " + Flags.get("key")'
    assert list_en(code) == ["there are <Flags.get(key)>"]

def test_flags_has():
    code = '_entity.getFlags().has("ghoul")'
    assert list_en(code) == []

def test_long_list():
    names = [f'"Alex {c}"' for c in 'ABCD'] #* 100
    code = f'::Names <- [{", ".join(names)}]'
    assert list_en(code) == ['Alex A', 'Alex B', 'Alex C', 'Alex D']

def test_hyphenated_proper_name():
    # Capitalized hyphenated names are not kebab-case ids and must be extracted,
    # while lowercase kebab ids like "play-music" stay filtered out.
    code = '::Names <- ["Glaive-Guisarme", "Buriza-Do Kyanon", "play-music"]'
    assert list_en(code) == ['Glaive-Guisarme', 'Buriza-Do Kyanon']


def test_format_n_tabs():
    code = '''
        text = format("[color=%s]%s[/color] skill have [color=%s]%s[/color] chance to hit"
\t\t\t\t, NegativeValue, "Knock Back"
\t\t\t\t, PositiveValue, "100%"
\t\t\t\t)'''
    assert list_en(code) == [
        '[color=<NegativeValue>]Knock Back[/color] skill have '
        '[color=<PositiveValue>]100%[/color] chance to hit',
    ]

def test_brackets():
    code = ''' ::Const.UI.getColorized(arr[arr.len() - 1], "#afafaf") + " via " + ::Const.Thing,'''
    assert list_en(code) == ['<::Const.UI.getColorized(arr[arr.len()-1], #afafaf)> via <::Const.Thing>']

def test_tooltip():
    code = '''
        text = "Not enough Action Points to change items ([b][color=" + NegativeValue + "]"
             + _activeEntity.getItems().getActionCost([
            _item
        ]) + "[/color][/b] required)"'''
    assert list_en(code) == [
        'Not enough Action Points to change items '
        '([b][color=<NegativeValue>]<_activeEntity.getItems().getActionCost([_item])>[/color][/b] '
        'required)'
    ]

def test_rewind_dot():
    code = '''"hey: " + _activeEntity.getItems().getActionCost([_item]) + " AP required"'''
    assert list_en(code) == ['hey: <_activeEntity.getItems().getActionCost([_item])> AP required']

def test_rewind_ternary():
    code = 'text += ". " + (fromBros == 1 ? "One" : fromBros) + " of them from a hand of a bro."'
    assert list_en(code) == [
        '. One of them from a hand of a bro.',
        '. <fromBros> of them from a hand of a bro.',
    ]

def test_negative_int():
    code = '''"Has " + (-2 + this.m.AdditionalHitChance) + "% chance to hit"'''
    assert list_en(code) == ['Has <-2 + this.m.AdditionalHitChance>% chance to hit']

def test_concat_ternary():
    code = '"Inflicts additional " + mastery ? 10 : 5 + " bleeding damage over time"'
    assert list_en(code) == ['<5> bleeding damage over time']

def test_index():
    code = '"Captain, it is I, " + bros[2].getName() + ", who commands ..."'
    assert list_en(code) == ['Captain, it is I, <bros[2].getName()>, who commands ...']

def test_index_and_field_not_str():
    code = 'a.T <- M[f("background." + x)].T;'
    assert list_en(code) == ['background.<x>']
    code = 'a.V <- M[f("background." + x)];'
    assert list_en(code) == ['background.<x>']

def test_bool_not_str():
    code = 'local ok = !isBackground(bro, "surgeon") && hasInjury(bro);'
    assert list_en(code) == []
    code = 'local ok = !("str " + x);'
    assert list_en(code) == []

def test_condition_not_str():
    code = 'if (text.find("bleeding damage") != null) foo();'
    assert list_en(code) == []
    code = 'if (x) foo(); else if (hasState("Offer")) bar();'
    assert list_en(code) == []
    code = 'while ("str " + x) foo();'
    assert list_en(code) == []
    code = 'if (x) s += "Some text";'
    assert list_en(code) == ['Some text']

def test_compared_not_str():
    code = 'local i = text.find("needle") != null;'
    assert list_en(code) == []
    code = 'local b = "a " + x == y;'
    assert list_en(code) == []
    code = 'foo(x == 1, "Some text");'
    assert list_en(code) == ['Some text']
    code = 'local t = x == 1 ? "Yes text" : "No text";'
    assert list_en(code) == ['Yes text', 'No text']

def test_kind_of():
    code = 'this.isKindOf(this.getContainer().getActor().get(), "player")'
    assert list_en(code) == []


def test_ternary_destroyed():
    code = '''local text = deaths == 1 ? "Died once"
                    : format("Died %s time%s", red(deaths), Text.plural(deaths));'''
    assert list_en(code) == [
        'Died once',
        'Died <red(deaths)> time<Text.plural(deaths)>',
    ]

def test_curly():
    code = '''if ("FunFacts" in fallen) {
                ::std.Flags.pack(this.m.Flags, "FallenFunFacts." + i, fallen.FunFacts.pack());
            }'''
    assert list_en(code) == []

def test_no_semicolon():
    code = '''::mods_queue(mod.ID, function() {})
              ::mods_queue(mod.ID, ">msu", function () {})'''
    assert list_en(code) == []

def test_string_keys():
    code = 'local names = {"1" : "Hi " + name, "2" : "Bye " + name}'
    assert list_en(code) == ['Hi <name>', 'Bye <name>']

def test_array_without_commas():
    code = 'local names = ["none" 1 2 "Hi " + name f(x) "Bye " + name]'
    assert list_en(code) == ['none', 'Hi <name>', 'Bye <name>']

def test_slash_in_text():
    code = 'local a = "Event/contract chance", b = "ui/icons/money", c = "gfx/" + name + "/big one.png";'
    assert list_en(code) == ['Event/contract chance']

def test_push():
    code = 'spent.push("[img]gfx/fun_facts/ammo.png[/img]" + Util.round(S.Ammo) + "hi");'
    assert list_en(code) == ['[img]gfx/fun_facts/ammo.png[/img]<Util.round(S.Ammo)>hi']

def test_lambda(capsys):
    code = '''{getResult = @(_event) "B", Text = "Hi there"}
              local f = @(_e) "Hi " + _e.Name;'''
    assert list_en(code) == ['B', 'Hi there', 'Hi <_e.Name>']
    assert re.findall('FAILED TO PARSE', capsys.readouterr().err) == []

@pytest.mark.xfail
def test_concat_path():
    code = 'local f = @() "scripts/enemies/" + (c ? "rf_lord" : "vampire");'
    assert list_en(code) == []

def test_in():
    code = 'local tpl = _kill.Fatality in fatalities ? fatalities[_kill.Fatality] : "Killed %s";'
    assert list_en(code) == ['Killed %s']

def test_if():
    code = 'if (::mods_isClass(_skill, "injury")) injuries.push(_skill);'
    assert list_en(code) == []

def test_if_and():
    code = 'if (!Util.isNull(master) && Util.isKindOf(master, "player")) {'
    assert list_en(code) == []

def test_foreach():
    code = 'foreach (w in ["mace" "cleaver" "sword" "dagger" "polearm"])'
    assert list_en(code) == ['mace', 'cleaver', 'sword', 'dagger', 'polearm']

def test_first_arg():
    code = 'ExcludedInjuries.add("Face", ["injury.rf_black_eye"]);'
    assert list_en(code) == ['Face']

def test_rewind_table():
    code = 'text = Text.colorizeValue(x, {sign = true}) + " [Renown|Concept.Reputation]"'
    assert list_en(code) == ['<Text.colorizeValue(x, {sign=true})> [Renown|Concept.Reputation]']

def test_comment():
    code = '''arr = [
        "Bardiche", // There is already a vanilla weapon with this name
        "Voulge"
    ]'''
    assert list_en(code) == ['Bardiche', 'Voulge']

def test_multiline_comment():
    code = '''arr = [
        /* This is a multiline comment
           with "multiple" lines */
        "Bardiche",
        "Voulge" /* inline multiline */
    ]'''
    assert list_en(code) == ['Bardiche', 'Voulge']

def test_broken_format():
    code = '''format("Hi, %s, %s", getName())'''
    assert list_en(code) == ['<format(Hi, %s, %s, getName())>']

def test_special_table():
    code = '''arbalester = {
        "mastery.crossbow": 50
        "bullseye": 20
    }'''
    assert list_en(code) == []

def test_incr_decr():
    code = '''_vars.push([
        "bro" + currentBro++ + "name",
        "second" + --currentBro + "name",
    ])'''
    assert list_en(code) == ['bro<currentBro++>name', 'second<--currentBro>name']


# Reference tests

def test_load_ref(clear_ref):
    load_ref(io.StringIO(dedent('''\
        local pairs = [
            {
                en = "Hello"
                ru = "Привет"
            }
            // en = "Skipped"
        ]
    ''')))
    assert set(REF_PAIRS) == {"Hello", "Skipped"}

def test_load_ref_single_line(clear_ref):
    load_ref(io.StringIO('local pairs = [{en = "Hello" ru = "Привет"} {en = "World" ru = "Мир"}]\n'))
    assert set(REF_PAIRS) == {"Hello", "World"}
    assert list_pairs('text = "Hello"') == ['{en = "Hello" ru = "Привет"}']

def test_load_ref_escaped_quotes(clear_ref):
    """en/ru values with escaped inner quotes (as produced by nutstr()) must round-trip."""
    load_ref(io.StringIO(dedent('''\
        local pairs = [
            {
                en = "He said \\"hi\\" to me"
                ru = "Dijo \\"hola\\" a mi"
            }
        ]
    ''')))
    assert 'He said "hi" to me' in REF_PAIRS

def test_load_ref_braces_in_values(clear_ref):
    """Braces inside strings, chars and comments are not block delimiters."""
    load_ref(io.StringIO(dedent('''\
        local pairs = [
            {en = "Hello" ru = "При{вет}"}
            {en = "World" ru = "Мир }" x = '{'}
            /* {en = "Off" ru = "Выкл"} */
            {en = "Bye" ru = "Пока"}
        ]
    ''')))
    assert set(REF_PAIRS) == {"Hello", "World", "Bye"}

def test_load_ref_commas(clear_ref):
    load_ref(io.StringIO(dedent('''\
        local pairs = [
            {en = "Hello", ru = "Привет"},
            {en = "World", ru = "Мир"},
        ]
    ''')))
    assert set(REF_PAIRS) == {"Hello", "World"}
    assert list_pairs('text = "Hello"') == ['\n    {en = "Hello", ru = "Привет"},']

def test_load_ref_newlines(clear_ref):
    block = dedent('''\
        {
            en = "Iron\\n\\nContinues"
            ru = "Железо"
               + "\\n\\nПродолжает"
        }''')
    load_ref(io.StringIO(f'local pairs = [{block}]'))
    code = """
        Tooltip = "Iron"
                + "\\n\\nContinues"
    """
    expected = dedent('''\
        {
                // Tooltip = "Iron"
                //         + "\\n\\nContinues"
            en = "Iron\\n\\nContinues"
            ru = "Железо"
               + "\\n\\nПродолжает"
        }''')
    assert list_pairs(code) == [expected]

def test_run_check_newlines_not_unmatched(clear_ref):
    """check() should not report UNMATCHED for translated entries with \\n in en"""
    new_blocks, unmatched_blocks, partial_blocks = _check(
        'Tooltip = "Iron" + "\\n\\nContinues"',
        '{en = "Iron\\n\\nContinues" ru = "Железо"}',
    )
    assert new_blocks == []
    assert unmatched_blocks == []
    assert partial_blocks == []

def test_literals_differing_only_in_digits_both_extracted():
    """Digits are normalized only inside <expr> hints: literal variants are distinct
    strings and each needs its own translation."""
    code = '''
        addKeybind("a", "4x World Speed")
        addKeybind("b", "8x World Speed")
    '''
    assert [p["en"] for p in list_pairs(code)] == ["a", "4x World Speed", "b", "8x World Speed"]

def test_hint_digits_still_deduped():
    """Two calls whose only difference is a number inside the expression produce the
    same pattern - keep collapsing those."""
    code = '''
        log("Gained " + Math.floor(hp * 0.1) + " HP")
        log("Gained " + Math.floor(hp * 0.25) + " HP")
    '''
    assert [p["en"] for p in list_pairs(code)] == ["Gained <Math.floor(hp*0.1)> HP"]

def test_dup_captures():
    assert _dup_captures("<open:tag>a<close:tag> and <open:tag>b<close:tag>") == ["open", "close"]
    assert _dup_captures("<o1:tag>a<c1:tag> and <o2:tag>b<c2:tag>") == []
    assert _dup_captures("just <range:int> tiles") == []

def test_load_ref_flags_duplicate_captures(clear_ref):
    """A pattern reusing a capture name collapses to the last match at runtime - flag it."""
    load_ref(io.StringIO(dedent('''\
        local pairs = [
            {
                mode = "pattern"
                en = "<open:tag>+10% Melee Skill<close:tag> and <open:tag>+20% Hitpoints<close:tag>"
                ru = "<open>+10% навык<close> и <open>+20% HP<close>"
            }
        ]
    ''')))
    assert len(BROKEN) == 1

def test_load_ref_unique_captures_not_flagged(clear_ref):
    load_ref(io.StringIO(dedent('''\
        local pairs = [
            {
                mode = "pattern"
                en = "<o1:tag>+10% Melee Skill<c1:tag> and <o2:tag>+20% Hitpoints<c2:tag>"
                ru = "<o1>+10% навык<c1> и <o2>+20% HP<c2>"
            }
        ]
    ''')))
    assert BROKEN == {}


def test_bad_pattern_captures():
    # Runtime accepts only <name:type>; a raw extractor hint degrades to literal text.
    assert _bad_pattern_captures("Switch to <item.getName()>") == ["<item.getName()>"]
    assert _bad_pattern_captures("<this.m.Name> (x<this.m.RageStacks>)") \
        == ["<this.m.Name>", "<this.m.RageStacks>"]
    assert _bad_pattern_captures("Costs [b]<cost:int_tag>[/b] AP to switch.") == []
    assert _bad_pattern_captures("<actor:str_tag> heals <target:str_tag> for <hp:int> HP.") == []
    # :val takes the percent sign itself
    assert _bad_pattern_captures("Garrison: <v:val>%") == ["<v:val>%"]
    assert _bad_pattern_captures("Garrison: <v:int>% of <n:val>") == []


def test_load_ref_flags_raw_hint_pattern(clear_ref):
    """A pattern left as a raw extractor hint never matches at runtime - flag it."""
    load_ref(io.StringIO(dedent('''\
        local pairs = [
            {
                mode = "pattern"
                en = "Switch to <item.getName()>"
                ru = "Сменить на <item.getName()>"
            }
        ]
    ''')))
    assert len(BROKEN) == 1


def test_load_ref_flags_char_missing_from_font(clear_ref):
    """The game's font has no glyph for some chars, they show as a box."""
    block = dedent('''\
        {
            en = "Research Note #42"
            ru = "Заметка исследователя №42"
        }''')
    load_ref(io.StringIO("local pairs = [\n" + block + "\n]\n"))
    assert list(BROKEN.values()) == [["\n" + block]]


def test_load_ref_flags_any_char_missing_from_ru_font(clear_ref):
    """The Russian font has no accented Latin, no minus sign, no arrows."""
    blocks = [dedent('''\
        {
            en = "Café"
            ru = "Кафé"
        }'''), dedent('''\
        {
            en = "-5 Fatigue"
            ru = "−5 к усталости"
        }''')]
    load_ref(io.StringIO("local pairs = [\n" + "\n".join(blocks) + "\n]\n"))
    assert sorted(b for bs in BROKEN.values() for b in bs) == sorted("\n" + b for b in blocks)


def test_load_ref_ru_font_chars_not_flagged(clear_ref):
    load_ref(io.StringIO(dedent('''\
        local pairs = [
            {
                en = "\\"Café\\" - 5 crowns..."
                ru = "«Кафе» — 5 крон… Ёж ½ ±"
            }
        ]
    ''')))
    assert BROKEN == {}


def test_load_ref_misspelled_ns(clear_ref):
    ref = lambda ns: io.StringIO(dedent(f'''\
        local rosetta = {{
            mod = {{id = "mod_example", version = "1.0.0"}}
            ns = "+mod_legends"
        }}
        local pairs = [
            {{en = "Bats", ns = "{ns}", fgen = "мышей"}}
        ]
    '''))
    for ns in ["+vanilla", "mod_example mod_legends", "+mod_reforged"]:
        load_ref(ref(ns))
        assert BROKEN == {}
        REF_BLOCKS.clear()

    load_ref(ref("+vanila mod_legneds"))
    assert list(BROKEN) == ["namespace 'vanila', is it 'vanilla'?",
                            "namespace 'mod_legneds', is it 'mod_legends'?"]

def test_load_ref_other_lang_glyphs_not_checked(clear_ref):
    OPTS["lang"] = "es"
    try:
        load_ref(io.StringIO(dedent('''\
            local pairs = [
                {
                    en = "Year"
                    es = "Año №1"
                }
            ]
        ''')))
    finally:
        OPTS["lang"] = "ru"
    assert BROKEN == {}


def test_load_ref_flags_capture_without_mode(clear_ref):
    """Without mode = "pattern" the runtime takes a capture for literal text, so it never matches."""
    block = dedent('''\
        {
            en = "Brings along: <names:str>"
            ru = "Принесёт с собой: <names>"
        }''')
    load_ref(io.StringIO("local pairs = [\n" + block + "\n]\n"))
    assert list(BROKEN.values()) == [["\n" + block]]


def test_load_ref_capture_with_mode_or_plural_not_flagged(clear_ref):
    load_ref(io.StringIO(dedent('''\
        local pairs = [
            {
                mode = "pattern"
                en = "Brings along: <names:str>"
                ru = "Принесёт с собой: <names>"
            }
            {
                plural = "n"
                en = "Adds <n:int> good traits"
                n1 = "Добавляет <n> хорошую черту"
                n2 = "Добавляет <n> хорошие черты"
                n5 = "Добавляет <n> хороших черт"
            }
        ]
    ''')))
    assert BROKEN == {}


@pytest.mark.parametrize("mode, broken", [
    ('', []),
    ('mode = "pattern"', ["a raw hint, not a <name:type> capture, never matches"]),
])
def test_load_ref_html_is_a_raw_hint_only_in_pattern(clear_ref, mode, broken):
    load_ref(io.StringIO('local pairs = [{\n' + mode + r'''
        en = "<span style=\"color:#8f1e1e\">Unknown</span>"
        ru = "Да"
    }]'''))
    assert list(BROKEN) == broken


def test_check_warns_of_no_word(clear_ref, tmp_path, capsys):
    ens = ["of <town:str>", "<n:int> time<_:str>", "<name:str> (x<n:int>)",
           "<cause:str> by <killer:str>", "<one:str> or <two:str>",
           "Beheaded by <killer:str>", "Орда <name:str>",
           "<v:val_tag> [Reach|Concept.Reach]", "<who:str_tag>Dodge <n:int>", "of course"]
    load_ref(io.StringIO("local pairs = [\n" + "\n".join(
        '{  // noqa: unmatched\nmode = "pattern"\nen = "%s"\nru = "Да"}' % en for en in ens)
        + '\n{  // noqa: unmatched, no-word (glued)\nmode = "pattern"\nen = "at <town:str>"\nru = "Да"}\n]'))
    run_check(tmp_path)
    assert re.findall('^    "(.*)"', capsys.readouterr().err, re.M) == ens[:5]


def test_load_ref_proper_pattern_not_flagged(clear_ref):
    load_ref(io.StringIO(dedent('''\
        local pairs = [
            {
                mode = "pattern"
                en = "Switch to <item:str>"
                ru = "Сменить на <item:t>"
            }
        ]
    ''')))
    assert BROKEN == {}

def test_check_partial_flags_untranslated_concat_literal(clear_ref):
    """Concat 'New ' + getName([list of names]) matches pattern 'New <name:str>' via ref_en,
    but the name literals themselves are untranslated — check() must report PARTIAL."""
    code = 'this.m.Name = "New " + getName(["Hohenfeste", "Wolfenfeste"])'
    ref = dedent('''\
        {
            mode = "pattern"
            en = "New <name:str>"
            ru = "Новый <name>"
        }''')
    new_blocks, unmatched_blocks, partial_blocks = _check(code, ref)
    assert new_blocks == []
    assert unmatched_blocks == []
    assert [leaked for _, leaked in partial_blocks] == [['Hohenfeste', 'Wolfenfeste']]

def test_check_partial_ignores_bbcode_concat_fragments(clear_ref):
    code = 'text = "[color=" + this.Const.UI.Color.NegativeValue + "]Is empty and useless[/color]"'
    ref = dedent('''\
        {
            mode = "pattern"
            en = "<open:tag>Is empty and useless<close:tag>"
            ru = "<open>Пуст и бесполезен<close>"
        }''')
    new_blocks, unmatched_blocks, partial_blocks = _check(code, ref)
    assert new_blocks == []
    assert unmatched_blocks == []
    assert partial_blocks == []

def test_check_partial_ignores_apostrophe_glued_to_capture(clear_ref):
    """Literal \"'s Post\" has word boundaries different from the pattern '<name:str>'s Post'
    (apostrophe glued to the capture in the pattern, standalone in the literal) — word-based
    check must still see 's and Post as covered tokens."""
    code = 'this.m.Name = getName(X) + getName(["\'s Post", "\'s Watch"])'
    ref = dedent('''\
        {
            // this.m.Name = getName(X) + getName(["'s Post", "'s Watch"])
            mode = "pattern"
            en = "<name:str>'s Post"
            ru = "Пост <name:t>"
        }
        {
            // this.m.Name = getName(X) + getName(["'s Post", "'s Watch"])
            mode = "pattern"
            en = "<name:str>'s Watch"
            ru = "Вышка <name:t>"
        }''')
    new_blocks, unmatched_blocks, partial_blocks = _check(code, ref)
    assert new_blocks == []
    assert partial_blocks == []

@pytest.mark.parametrize("flag", ["t", "t?"])
def test_check_translatable_capture_pairs_not_unmatched(clear_ref, flag):
    """Name literals fed into a <name:t> capture are translated through their own pairs.
    Those pairs are used via the capture even though they're never extracted as standalone
    strings, so check() must not report them as UNMATCHED."""
    code = 'this.m.Name = "New " + getName(["Hohenfeste", "Wolfenfeste"])'
    ref = dedent('''\
        {
            // this.m.Name = "New " + getName(["Hohenfeste", "Wolfenfeste"])
            mode = "pattern"
            en = "New <name:str>"
            ru = "Новый <name:FLAG>"
        }
        { en = "Hohenfeste" ru = "Хоэнфесте" }
        { en = "Wolfenfeste" ru = "Вольфенфесте" }''').replace("FLAG", flag)
    new_blocks, unmatched_blocks, partial_blocks = _check(code, ref)
    assert new_blocks == []
    assert unmatched_blocks == []
    assert partial_blocks == []

def test_check_escaped_quote_in_en(clear_ref):
    code = 'text = "Calls it \\"ridiculous\\"."'
    ref = dedent('''\
        {
            en = "Calls it \\"ridiculous\\"."
            ru = "Зовёт это «дурацким»."
        }''')
    assert _check(code, ref) == ([], [], [])

def test_check_stale_code(clear_ref):
    code = 'text = "Recharges in " + negative(n) + " turn" + plural(n)'
    stale = dedent('''\
        {
            // text = "Recharges in " + negative(n) + " turns"
            mode = "pattern"
            en = "Recharges in <n:int_tag> tur<_:word>"
            ru = "Через <n>"
        }''')
    _check(code, stale)
    assert STALE_CODE_BLOCKS == [stale]

def test_check_stale_code_not_reported_for_actual_code(clear_ref):
    code = 'text = "Recharges in " + negative(n) + " turn" + plural(n)'
    ref = dedent('''\
        {
            // text = "Recharges in " + negative(n) + " turn" + plural(n)
            mode = "pattern"
            en = "Recharges in <n:int_tag> tur<_:word>"
            ru = "Через <n>"
        }''')
    new_blocks, unmatched_blocks, _ = _check(code, ref)
    assert (new_blocks, unmatched_blocks, STALE_CODE_BLOCKS) == ([], [], [])

def test_check_new_not_reported_when_keyless_pattern_covers_it(clear_ref):
    """Pattern <name:str>'s <item:str> has no keyword key (None-keyed rule),
    so it can't be found via keyword lookup. Source expressions with different
    variable names should still match via the keyless fallback and not be reported NEW."""
    code = 'this.m.Name = _name + "\'s " + this.m.DefaultName'
    ref = dedent('''\
        {
            // return getName(KnightNames) + "\'s " + rand(NameList);
            mode = "pattern"
            en = "<name:str>'s <item:str>"
            ru = "<item:t> <name>"
        }''')
    new_blocks, unmatched_blocks, partial_blocks = _check(code, ref)
    assert new_blocks == []

def test_check_int_capture_matches_hardcoded_number(clear_ref):
    """A number baked into the source literal is what :int/:val match at runtime,
    so a pattern survives rebalancing of that number."""
    code = 'text = "Gain +2 armor, up to +60. Defense is increased by 75%."'
    ref = dedent('''\
        {
            mode = "pattern"
            en = "Gain <n:int> armor, up to <max:int>. Defense is increased by <pct:val>."
            ru = "<n> к броне, до <max>. Защита увеличена на <pct>."
        }''')
    new_blocks, unmatched_blocks, partial_blocks = _check(code, ref)
    assert new_blocks == []
    assert unmatched_blocks == []
    assert partial_blocks == []

def test_check_partial_ignores_signed_numbers_in_bbcode_fragments(clear_ref):
    """A colorized "-5%" baked into the literal is covered by a :val_tag capture, not a leaked word."""
    code = 'text = "Has [color=" + this.Const.UI.Color.NegativeValue + "]-5%[/color] chance to hit"'
    ref = dedent('''\
        {
            mode = "pattern"
            en = "Has <bonus:val_tag> chance to hit"
            ru = "<bonus> к шансу на попадание"
        }''')
    assert _check(code, ref) == ([], [], [])

def test_check_partial_ignores_bracket_around_capture(clear_ref):
    """A "[+" cut off by a concat has no word in it to translate."""
    code = 'text = "Storage up by " + flat + " per cart [+" + num + "]"'
    ref = dedent('''\
        {
            mode = "pattern"
            en = "Storage up by <flat:int> per cart [+<num:int>]"
            ru = "Запас больше на <flat> за телегу [+<num>]"
        }''')
    assert _check(code, ref) == ([], [], [])

def test_check_partial_ignores_template_braces_glued_to_words(clear_ref):
    """A format() literal put inside "{...}" is covered by the pairs of the texts it makes."""
    code = dedent('''\
        this.Text = "{" + format("The %s gold.", pl(n, "poacher", "poachers")) + "}";''')
    ref = dedent('''\
        {
            // this.Text = "{" + format("The %s gold.", pl(n, "poacher", "poachers")) + "}";
            en = "{The poacher gold.}"
            ru = "{Золото браконьера.}"
        }
        {
            // this.Text = "{" + format("The %s gold.", pl(n, "poacher", "poachers")) + "}";
            en = "{The poachers gold.}"
            ru = "{Золото браконьеров.}"
        }''')
    assert _check(code, ref) == ([], [], [])

def test_check_partial_skips_new_blocks(clear_ref):
    """When source string changes (NEW) and old ref is UNMATCHED, the NEW block
    must not also appear in PARTIAL — it's already covered by the NEW report."""
    code = 'text = format("Short of %s ammo to refill.", ammoReq)'
    ref = dedent('''\
        {
            mode = "pattern"
            en = "Short of <ammoReq> ammo to _refill."
            ru = "Не хватает <ammoReq> боеприпасов."
        }''')
    new_blocks, unmatched_blocks, partial_blocks = _check(code, ref)
    assert len(new_blocks) == 1
    assert len(unmatched_blocks) == 1
    assert partial_blocks == []

def test_check_partial_ignores_format_specifiers(clear_ref):
    """format() expands %s into a capture; the original format string with %s in the comment
    must not be reported as a leaked literal — %s is a placeholder, not a meaningful word."""
    code = 'text = format("Short of %s ammo to refill.", ammoReq)'
    ref = dedent('''\
        {
            mode = "pattern"
            en = "Short of <ammoReq> ammo to refill."
            ru = "Не хватает <ammoReq> боеприпасов."
        }''')
    new_blocks, unmatched_blocks, partial_blocks = _check(code, ref)
    assert new_blocks == []
    assert unmatched_blocks == []
    assert partial_blocks == []


def test_load_ref_slash_in_block(clear_ref):
    """/  in non-en fields (id, ru) must be preserved in stored blocks"""
    block = dedent('''\
        {
            id = "scripts/world/file.Description"
            en = "Hello"
            ru = "Привет/до свидания"
        }''')
    load_ref(io.StringIO(f'local pairs = [{block}]'))
    assert list_pairs('text = "Hello"') == [block]

def test_str_tag_matches_this_prefix(clear_ref):
    """str_tag pattern should match getColorizedEntityName with this. prefix (not just ::)"""
    block = dedent('''\
        {
            mode = "pattern"
            en = "<actor:str_tag> gains rage!"
            ru = "<actor> впадает в ярость!"
        }''')
    load_ref(io.StringIO(f'local pairs = [{block}]'))
    code = 'this.Tactical.EventLog.log(this.Const.UI.getColorizedEntityName(actor) + " gains rage!")'
    assert list_pairs(code) == [_refresh_code(block, [code])]

def test_val_ref(clear_ref):
    block = dedent('''\
        {
            mode = "pattern"
            en = "You gain <amount:val> crowns"
            ru = "Вы получаете <amount> крон"
        }''')
    load_ref(io.StringIO(f'local pairs = [{block}]'))
    assert list_pairs('text = "You gain 5,000 crowns"') == [block]
    # 4 digit num to test that we got the regexp right
    assert list_pairs('text = "You gain 5000 crowns"') == [block]

def test_tag_wrapped_matches_color_concat(clear_ref):
    """<open:tag>TEXT<close:tag> pattern should match extracted '[color=<expr>]TEXT[/color]' form"""
    block = dedent('''\
        {
            mode = "pattern"
            en = "<open:tag>Is empty and useless<close:tag>"
            ru = "<open>Пуст и бесполезен<close>"
        }''')
    load_ref(io.StringIO(f'local pairs = [{block}]'))
    code = 'text = "[color=" + this.Const.UI.Color.NegativeValue + "]Is empty and useless[/color]"'
    assert list_pairs(code) == [_refresh_code(block, [code])]

def test_silent_pack(clear_ref, monkeypatch):
    ref = dedent('''\
        local pairs = [
            {
                en = "Known string"
                ru = "Известная строка"
            }
            {
                mode = "pattern"
                en = "<val:int_tag> Initiative"
                ru = "<val> к инициативе"
            }
        ]
    ''')
    # Verify strings are extractable before silent loading
    assert list_en('text = "Known string"') == ["Known string"]
    assert list_en('text = "[color=" + Color.green + "]+" + this.m.Init + "[/color] Initiative"') \
        == ['[color=<Color.green>]+<this.m.Init>[/color] Initiative']

    load_ref(io.StringIO(ref), silent=True)
    assert list_en('text = "Known string"') == []
    assert list_en('text = "[color=" + Color.green + "]+" + this.m.Init + "[/color] Initiative"') == []


# _refresh_code tests

def test_refresh_code_no_comments():
    block = """\
    {
        en = "Hello"
        ru = ""
    }"""
    result = _refresh_code(block, ['local s = "Hello"'])
    assert result == """\
    {
        // local s = "Hello"
        en = "Hello"
        ru = ""
    }"""

def test_refresh_code_with_comments():
    block = """\
    {
        // old line
        en = "Hello"
        ru = ""
    }"""
    result = _refresh_code(block, ['local s = "Hello"'])
    assert result == """\
    {
        // local s = "Hello"
        en = "Hello"
        ru = ""
    }"""

def test_refresh_code_more_lines():
    block = """\
    {
        // old line
        //     + another line
        en = "Hello there"
        ru = ""
    }"""
    result = _refresh_code(block, ['    local s = "Hello"', '            + " there"'])
    assert result == """\
    {
        // local s = "Hello"
        //         + " there"
        en = "Hello there"
        ru = ""
    }"""


# Context tests

def test_context_simple_assignment():
    code = 'local myVar = "Hello"'
    assert list_context(code) == ["myVar"]

def test_context_object_prop_array():
    code = '''this.m.Titles = [
        "the Keymaster",
        "the Locksmith"
    ]'''
    assert list_context(code) == ["m.Titles", "m.Titles"]

def test_context_table():
    code = '''Titles = {
        a = "the Keymaster",
        b = "the Locksmith"
    }'''
    assert list_context(code) == ["Titles.a", "Titles.b"]

def test_context_array_index():
    code = '''this.m.Titles[2] = "the Keymaster"'''
    assert list_context(code) == ["m.Titles[2]"]

def test_context_function_scope():
    code = '''function create() {
        local x = "Hello"
    }'''
    assert list_context(code) == ["create.x"]

def test_context_nested_functions():
    code = '''function create() {
        function inner() {
            local x = "Hello"
            local y = "Bye"
        }
    }'''
    assert list_context(code) == ["create.inner.x", "create.inner.y"]

def test_context_anonymous_function():
    code = '''create = function() {
        local x = "Hello"
    }'''
    assert list_context(code) == ["create.x"]

def test_context_call():
    code = '''function create() {
        m.Names.push(["Bob"])
    }'''
    assert list_context(code) == ["create.m.Names.push()"]

def test_context_call_then_assign():
    code = '''function create() {
        this.raise_undead.create()
        this.m.Description = "Raises a corpse ..."
    }'''
    assert list_context(code) == ["create.m.Description"]

def test_context_assign_then_call():
    code = '''
    local page = def.msu.ModSettings.addPage("Autopilot");
    page.addElement(::MSU.Class.BooleanSetting("player", true, "Auto Player Characters"));
    '''
    assert list_context(code) == ["page.def.msu.ModSettings.addPage()", "page.addElement().::MSU.Class.BooleanSetting()"]

def test_context_no_context():
    code = 'local x = "Hello"'
    assert list_context(code) == ["x"]

def test_context_inherit_pattern():
    code = '''this.locksmith_background <- this.inherit("...", {
        WRONG = {}
        function create() {
            this.m.Titles = [
                "the Keymaster"
            ]
        }
    })'''
    assert list_context(code) == ["locksmith_background.create.m.Titles"]

def test_context_table_no_commas():
    code = '''some_var = {
        a = "the Keymaster"
        b = "the Locksmith"
    }'''
    assert list_context(code) == ["some_var.a", "some_var.b"]

def test_context_table_function_then_assignment():
    code = '''some_var = {
        function foo() {
            local x = "inside"
        }
        a = "outside"
    }'''
    assert list_context(code) == ["some_var.foo.x", "some_var.a"]

def test_context_function_param_defaults():
    code = '''function foo(x = "default value") {
        local y = "body value"
    }'''
    assert list_context(code) == ["foo.x", "foo.y"]

def test_context_modern_hook():
    code = '''
    mod.queue(mod.ID, function () {
        mod.hook("scripts/skills/actives/possess_undead_skill", function (q) {
            q.create = @(__original) function() {
                __original();
                this.m.Description = "Possess an undead ...";
            }
        })
    })
    '''
    assert list_context(code) == ["possess_undead_skill.q.create.m.Description"]

@pytest.mark.xfail
def test_context_formatted():
    code = '''
        local hi = "Hello, " + Text.positive("Some name");
        local by = Text.positive("Some name") + ", poka-poka!";
    '''
    assert list_context(code) == ["hi", "by"]


# Helpers

def list_en(code):
    return [item["en"] for item in list_pairs(code)]

def list_context(code):
    return [item["_context"] for item in list_pairs(code)]

def list_pairs(code):
    SEEN.clear()
    return list(extract(candidates(code)))

@pytest.fixture(autouse=False)
def clear_ref():
    yield
    REF_PAIRS.clear()
    REF_RULES.clear()
    CODE_RULES.clear()
    REF_BLOCKS.clear()
    KNOWN_WORDS.clear()
    BROKEN.clear()
    REF_CONDS.clear()
    REF_ALL_BLOCKS.clear()
    REF_INFO.update(version=None, text='')
    OUT_OF_RANGE_BLOCKS.clear()
    CODE_ENS.clear()
    STALE_CODE_BLOCKS.clear()
    OPTS['version'] = None
    FAILED_FILES.clear()

def _check(code, ref):
    import tempfile
    from pathlib import Path
    with tempfile.TemporaryDirectory() as tmpdir:
        (Path(tmpdir) / "m.nut").write_text(code)
        load_ref(io.StringIO(f'local pairs = [{ref}]'))
        SEEN.clear()
        return check(Path(tmpdir))


def test_check_colorize_mult_with_text(clear_ref):
    """It gives a colored number and a word: [color=...]25%[/color] more"""
    code = '''q.getTooltip = function () {
        ret.push({text = ::MSU.Text.colorizeMultWithText(this.getMult(), {InvertColor = true}) + " damage"});
        ret.push({text = "Deal " + ::MSU.Text.colorizeMultWithText(this.m.Mult) + " damage"});
    }'''
    ref = '''
        {mode = "pattern" en = "<v:val_tag> <w:word> damage" ru = "<v> <w:t?> урона"}
        {mode = "pattern" en = "Deal <v:val_tag> <w:word> damage" ru = "Наносит на <v> <w:t?> урона"}
    '''
    assert _check(code, ref) == ([], [], [])


def test_check_file_list(clear_ref):
    import tempfile
    from pathlib import Path
    with tempfile.TemporaryDirectory() as tmpdir:
        d = Path(tmpdir)
        (d / "a.nut").write_text('local x = "Fresh one";')
        (d / "b.nut").write_text('local y = "Fresh two";')
        (d / "rosetta_ru.nut").write_text('local z = "Not a source";')
        (d / "unlisted.nut").write_text('local w = "Not listed";')
        load_ref(io.StringIO('local pairs = []'))
        SEEN.clear()
        new_blocks, _, _ = check(d / "a.nut", d / "b.nut", d / "rosetta_ru.nut")
    assert [re.search(r'en = "(.*)"', b).group(1) for b in new_blocks] == ["Fresh one", "Fresh two"]

def test_check_several_dirs(clear_ref):
    import tempfile
    from pathlib import Path
    with tempfile.TemporaryDirectory() as tmpdir:
        d = Path(tmpdir)
        (d / "scripts").mkdir()
        (d / "hooks" / "deep").mkdir(parents=True)
        (d / "scripts" / "a.nut").write_text('local x = "Fresh one";')
        (d / "hooks" / "deep" / "b.nut").write_text('local y = "Fresh two";')
        load_ref(io.StringIO('local pairs = []'))
        SEEN.clear()
        new_blocks, _, _ = check(d / "scripts", d / "hooks")
    assert [re.search(r'en = "(.*)"', b).group(1) for b in new_blocks] == ["Fresh one", "Fresh two"]

def test_check_zip(clear_ref, tmp_path):
    import zipfile
    with zipfile.ZipFile(tmp_path / "mod_x.zip", "w") as z:
        z.writestr("scripts/b.nut", 'local y = "Fresh two";')
        z.writestr("scripts/a.nut", 'local x = "Fresh one";')
        z.writestr("scripts/rosetta_ru.nut", 'local z = "Not a source";')
    load_ref(io.StringIO('local pairs = []'))
    SEEN.clear()
    new_blocks, _, _ = check(tmp_path / "mod_x.zip")
    assert [re.search(r'en = "(.*)"', b).group(1) for b in new_blocks] == ["Fresh one", "Fresh two"]

@pytest.mark.parametrize("tests_dir", ["tales", "tests"])
def test_check_skips_tests(clear_ref, tmp_path, tests_dir):
    (tmp_path / "scripts").mkdir()
    (tmp_path / tests_dir).mkdir()
    (tmp_path / "scripts" / "a.nut").write_text('local x = "Fresh one";')
    (tmp_path / tests_dir / "tale_a.nut").write_text('test("a test name", function (t) {});')
    load_ref(io.StringIO('local pairs = []'))
    SEEN.clear()
    new_blocks, _, _ = check(tmp_path)
    assert [re.search(r'en = "(.*)"', b).group(1) for b in new_blocks] == ["Fresh one"]

def test_check_current_dir(clear_ref, tmp_path, monkeypatch):
    (tmp_path / "tales").mkdir()
    (tmp_path / "a.nut").write_text('local x = "Fresh one";')
    (tmp_path / "tales" / "tale_a.nut").write_text('test("a test name", function (t) {});')

    load_ref(io.StringIO('local pairs = []'))
    SEEN.clear()
    monkeypatch.chdir(tmp_path)
    new_blocks, _, _ = check(".")
    assert [re.search(r'en = "(.*)"', b).group(1) for b in new_blocks] == ["Fresh one"]

def test_check_not_utf8(clear_ref, tmp_path, capsys):
    (tmp_path / "a.nut").write_bytes(b'local x = "Fresh one";\nlocal y = "Bad \x97 two";\n')
    load_ref(io.StringIO('local pairs = []'))
    SEEN.clear()
    new_blocks, _, _ = check(tmp_path)
    assert [re.search(r'en = "(.*)"', b).group(1) for b in new_blocks] == ["Fresh one", "Bad � two"]
    assert re.findall(r'NOT UTF-8: [^\x1b]*', capsys.readouterr().err) == [
        f"NOT UTF-8: {tmp_path}/a.nut:2, the game shows no text there"]

def test_old_fills_by_context(monkeypatch):
    monkeypatch.setitem(OPTS, "context", False)
    en = dedent('''
        function a() {
            this.m.Title = "Hi" + " there";
            this.m.Name = "Same";
        }
        function b() { return ["One", "Two"]; }
        function c() { return ["Cave", "Den"]; }
        function d() { return ["Two", "Three"]; }
    ''')
    old = dedent('''
        function a() {
            this.m.Title = ::pre() + " там";
            this.m.Name = "Same";
        }
        function b() { return ["Один", "Два"]; }
        function c() { return ["Пещера", "Нора", "Логово"]; }
        function d() { return ["Два", "Три"]; }
    ''')
    SEEN.clear()
    cands = candidates(en)
    match_old("a.nut", cands, candidates(old))
    assert "\n".join(map(_format, extract(cands))) == indent(dedent('''\
        // The translated mod has other code here, check this pair
        {
            // this.m.Title = "Hi" + " there";
            en = "Hi there"
            ru = "<::pre()> там"
        }
        {
            en = "Same"
            ru = ""
        }
        {
            en = "One"
            ru = "Один"
        }
        {
            en = "Two"
            ru = "Два"
        }
        {
            en = "Cave"
            ru = ""
        }
        {
            en = "Den"
            ru = ""
        }
        // Strings extracted for this context from the translated version of the mod.
        // Cannot automatically tell which of them correspond to which English phrases above.
        // "Пещера"
        // "Нора"
        // "Логово"
        {
            en = "Three"
            ru = "Три"
        }'''), "    ")

def test_old_needs_same_files(clear_ref, tmp_path, monkeypatch, capsys):
    for mod, name in [("en", "a.nut"), ("ru", "b.nut")]:
        (tmp_path / mod / "scripts").mkdir(parents=True)
        (tmp_path / mod / "scripts" / name).write_text('local x = "Text";')
    monkeypatch.setitem(OPTS, "old", None)
    monkeypatch.setattr(sys, "argv", ["rosetta.py", "--old", str(tmp_path / "ru"), str(tmp_path / "en")])
    with pytest.raises(SystemExit):
        main()
    assert capsys.readouterr().err.splitlines()[-3:] == red(
        "Different .nut files, are these the same mod version?\n  scripts/a.nut\n  scripts/b.nut").splitlines()

def test_check_fails_on_unparsed_files(clear_ref, monkeypatch):
    monkeypatch.setitem(OPTS, 'failfast', False)
    import tempfile
    from pathlib import Path
    with tempfile.TemporaryDirectory() as tmpdir:
        (Path(tmpdir) / "bad.nut").write_bytes(b'local x = "raw\nnewline";')
        load_ref(io.StringIO('local pairs = []'))
        with pytest.raises(SystemExit) as e:
            run_check(tmpdir)
    assert e.value.code == 2

def test_check_fails_on_unparsed_strings(clear_ref, tmp_path, monkeypatch):
    monkeypatch.setitem(OPTS, 'failfast', False)
    (tmp_path / "a.nut").write_text('local x = ["Iron", 2 . "Steel"];')
    load_ref(io.StringIO(
        'local pairs = [{en = "Iron" ru = "Железо"}\n{en = "Steel" ru = "Сталь"}]'))
    SEEN.clear()
    with pytest.raises(SystemExit) as e:
        run_check(tmp_path)
    assert e.value.code == 2

def test_check_noqa_unmatched(clear_ref):
    """A pair for a string glued at runtime is never extracted, `noqa: unmatched` says it's expected"""
    new_blocks, unmatched_blocks, partial_blocks = _check(
        'Tooltip = "Iron"',
        '{en = "Iron" ru = "Железо"}\n'
        '{  // noqa: unmatched (glued)\nen = "Iron\\n<rest:str>" split = "\\n"}',
    )
    assert new_blocks == []
    assert unmatched_blocks == []
    assert partial_blocks == []

def test_noqa_is_not_a_code_comment(clear_ref):
    load_ref(io.StringIO('local pairs = [\n{  // noqa: unmatched (glued)\n'
                         '// text = "Iron"\nen = "Iron"\nru = "Железо"}\n]'))
    assert dict(CODE_ENS) == {'text = "Iron"': ["Iron"]}

def test_versions_are_not_text():
    code = 'local versions = ["0.0.1-alpha-lushken", "1.2.0-rc.1+abc", "1.2.0 is out"]'
    assert [p['en'] for p in list_pairs(code)] == ["1.2.0 is out"]

def test_no_letters_and_css_sizes_are_not_text():
    code = 'local labels = ["off", "1%", "-5", "8rem", "1.5px", "10 rem"]'
    assert [p['en'] for p in list_pairs(code)] == ["off", "10 rem"]

def test_non_latin_letters_are_text():
    code = 'local labels = ["Лютоволки", "1%", "火"]'
    assert [p['en'] for p in list_pairs(code)] == ["Лютоволки", "火"]


# Version conditions

VERSIONED_REF = dedent('''\
    local rosetta = {
        mod = {id = "mod_x", version = "1.2.0"}
        lang = "ru"
    }
    local pairs = [
        {
            en = "Stays"
            ru = "Остаётся"
        }
        {
            en = "Goes away"
            ru = "Уходит"
        }
    ]
    ::Rosetta.add(rosetta, pairs);
    ::Rosetta.add(rosetta, "<1.2.0", [
        {
            en = "Long gone"
            ru = "Давно ушло"
        }
    ]);
''')

def test_load_ref_conditions(clear_ref):
    load_ref(io.StringIO(VERSIONED_REF))
    assert REF_CONDS == {"Stays": None, "Goes away": None, "Long gone": "<1.2.0"}
    assert REF_INFO["version"] == "1.2.0"

def test_version_matches():
    assert [version_matches("1.10.0", c) for c in [">1.2", "<1.3.0", ">=1.10.0, <2", "!=1.10.0"]] \
        == [True, False, True, False]
    assert [version_matches("2.1", c) for c in ["<2.10", "=2.10", ">2"]] == [False, True, True]

def test_detect_version(tmp_path):
    preload = tmp_path / "scripts" / "!mods_preload"
    preload.mkdir(parents=True)
    (preload / "mod_x.nut").write_text('::X <- {\n    ID = "mod_x"\n    Version = "1.3.0"\n}\n')
    assert detect_version([tmp_path]) == "1.3.0"
    (preload / "mod_x.nut").write_text('::mods_registerMod("mod_x", 2.1, "X");\n')
    assert detect_version([tmp_path]) == "2.1"

def _versioned_check(code, version):
    import tempfile
    from pathlib import Path
    with tempfile.TemporaryDirectory() as tmpdir:
        (Path(tmpdir) / "m.nut").write_text(code)
        load_ref(io.StringIO(VERSIONED_REF))
        SEEN.clear()
        OPTS['version'] = version
        return check(Path(tmpdir))

def test_check_skips_blocks_of_other_versions(clear_ref):
    new_blocks, unmatched_blocks, _ = _versioned_check('a = "Stays"; b = "Goes away"', "1.2.0")
    assert (new_blocks, unmatched_blocks, OUT_OF_RANGE_BLOCKS) == ([], [], [])

def test_check_reports_string_out_of_its_range(clear_ref):
    _versioned_check('a = "Stays"; b = "Goes away"; c = "Long gone"', "1.2.0")
    assert [re.search(r'en = "(.*)"', b).group(1) for b in OUT_OF_RANGE_BLOCKS] == ["Long gone"]

def test_ref_new_version_regroups(clear_ref, tmp_path):
    (tmp_path / "m.nut").write_text('a = "Stays"; b = "Fresh"')
    load_ref(io.StringIO(VERSIONED_REF))
    SEEN.clear()
    OPTS['version'] = "1.3.0"
    assert extract_with_ref(tmp_path / "m.nut") == dedent('''\
        local rosetta = {
            mod = {id = "mod_x", version = "1.3.0"}
            lang = "ru"
        }
        local pairs = [
            // FILE: %s
            {
                en = "Stays"
                ru = "Остаётся"
            }
        ]
        ::Rosetta.add(rosetta, pairs);
        ::Rosetta.add(rosetta, ">=1.3.0", [
            // context: b
            {
                en = "Fresh"
                ru = ""
            }
        ]);
        ::Rosetta.add(rosetta, "<1.3.0", [
            {
                en = "Goes away"
                ru = "Уходит"
            }
        ]);
        ::Rosetta.add(rosetta, "<1.2.0", [
            {
                en = "Long gone"
                ru = "Давно ушло"
            }
        ]);
    ''') % (tmp_path / "m.nut")

JS_BLOCK = dedent('''\
    ::Rosetta.add(rosetta, {js = true, versions = "<1.3.0"}, [
        // A screen's button
        {
            en = "Leave [it]"
            ru = "Выйти"
        }
    ]);''')

def test_check_skips_js_pairs(clear_ref, tmp_path):
    (tmp_path / "m.nut").write_text('a = "Stays"; b = "Leave [it]"')
    load_ref(io.StringIO(VERSIONED_REF + JS_BLOCK))
    SEEN.clear()
    OPTS['version'] = "1.2.0"
    new_blocks, unmatched_blocks, _ = check(tmp_path)
    assert [re.search(r'en = "(.*)"', b).group(1) for b in new_blocks] == ["Leave [it]"]
    assert [re.search(r'en = "(.*)"', b).group(1) for b in unmatched_blocks] == ["Goes away"]

@pytest.mark.parametrize("ref", [VERSIONED_REF, 'local pairs = []\n::Rosetta.add(rosetta, pairs);\n'])
def test_ref_keeps_js_pairs(clear_ref, tmp_path, ref):
    (tmp_path / "m.nut").write_text('a = "Stays"')
    load_ref(io.StringIO(ref + JS_BLOCK))
    OPTS['version'] = "1.3.0"
    out = extract_with_ref(tmp_path / "m.nut")
    assert out[out.index("::Rosetta.add(rosetta, {"):] == JS_BLOCK + "\n"
    assert out.count("Leave [it]") == 1
