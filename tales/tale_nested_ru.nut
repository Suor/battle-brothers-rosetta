// mode: campaign seed=bbtest-battle fresh=1
// mods: mod_rosetta@dev stdlib@dev mod_reforged[default]==0.10.0
// langs: ru

// Reforged parses links into digits as it builds a text, so strings are translated before that.
local function add(_pairs) {
    local mod = {id = "mod_reforged", version = "0.10.0"};
    ::Rosetta.add({mod = mod, author = "tale", lang = "ru"}, _pairs);
}
local parse = @(_s) ::Reforged.Mod.Tooltips.parseString(_s);

test("a string is translated before its links are parsed", function (t) {
    add([{en = "Rosetta tale: gain a [turn|Concept.Turn]",
          ru = "Сказ Rosetta: получает [ход|Concept.Turn]"}]);
    t.eq(parse("Rosetta tale: gain a [turn|Concept.Turn]"),
         parse("Сказ Rosetta: получает [ход|Concept.Turn]"));
});

test("headers of Unified Perk Descriptions are translated", function (t) {
    add([{en = "Passive", ru = "Свойства"}, {en = "Rosetta tale heading", ru = "Заголовок"}]);
    local text = ::UPD.getDescription({Effects = [{
        Type = ::UPD.EffectType.Passive, Name = "Rosetta tale heading", Description = ["1"]
    }]});
    t.eq(text, "\n[color=#4f1800][u]Свойства: Заголовок[/u][/color]\n• 1");
});

test("a text composed before its pairs are added is translated by lines", function (t) {
    local info = @() {Fluff = "Rosetta tale fluff", Requirement = "Rosetta tale hammer", Effects = [{
        Type = ::UPD.EffectType.Active, Description = ["Rosetta tale gives [b]5[/b]"]
    }]};
    local text = ::UPD.getDescription(info());
    add([{en = "Requires", ru = "Нужен"}, {en = "Active", ru = "Приём"},
         {en = "Rosetta tale fluff", ru = "Присказка"}, {en = "Rosetta tale hammer", ru = "Молот"},
         {mode = "pattern", en = "Rosetta tale gives <n:int_tag>", ru = "Даёт <n>"}]);
    t.eq(::Rosetta.translateUPD(text), ::UPD.getDescription(info()));
    t.eq(::Rosetta.translateUPD(text), "[color=" + ::Const.UI.Color.NegativeValue
        + "][u]Нужен:[/u][/color][color=" + ::Const.UI.Color.NegativeValue + "] Молот[/color]\n"
        + "Присказка\n\n[color=#000ec1][u]Приём:[/u][/color]\n• Даёт [b]5[/b]");
    // Without a fluff and a requirement a text starts with an empty line
    t.eq(::Rosetta.translateUPD("\n[color=#000ec1][u]Active:[/u][/color]\n"
            + "• Rosetta tale gives [b]5[/b]"),
        "\n[color=#000ec1][u]Приём:[/u][/color]\n• Даёт [b]5[/b]");
});
