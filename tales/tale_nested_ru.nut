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
