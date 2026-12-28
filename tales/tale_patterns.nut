// mode: campaign seed=bbtest-battle
// mods: mod_rosetta@dev stdlib@dev
// langs: ru

// Patterns on the game's Squirrel 3.0, test.nut runs on a newer one

test("a string goes up to a tag right after it", function (t) {
    local mod = {id = "stdlib", version = "2.7"};
    ::Rosetta.add({mod = mod, author = "tale", lang = "ru"}, [
        {
            mode = "pattern"
            en = "Grants <o:tag><name:str><c:tag> for free"
            ru = "Даёт <o><name><c> даром"
        }
    ]);
    t.eq(::Rosetta.translate("Grants [color=#135213]Dodge[/color] for free"),
        "Даёт [color=#135213]Dodge[/color] даром");
});

test("words of any language make a key, their parts next to a capture don't", function (t) {
    local key = @(s) ::Rosetta._ruleKey(s);
    t.eq([key("Орда <name:str>") key("<name:str>ов было <n:int>") key("Не<name:str>")],
        ["Орда" "было" ""]);
});
