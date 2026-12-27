// mode: menu
// mods: mod_rosetta@dev stdlib@dev mod_msu
// langs: ru
// needs: ui

test("a setting's choices are shown translated, their values stay", function (t) {
    ::Rosetta.add({mod = {id = "mod_msu", version = "1.9.0"}, author = "tale", lang = "ru"},
        [{en = "Taleish", ru = "Сказочно"}]);
    local page = ::Rosetta.msu.ModSettings.addPage("Tale");
    local setting = page.addEnumSetting("Tale", "Taleish", ["Taleish", "Plain"]);
    ::MSU.SettingsScreen.show(::MSU.SettingsFlags.Main);
    local screen = "Screens.ModSettingsScreen";
    yield t.untilJs(screen + ".mOrderedPanels.length > 0");
    t.js("(function (s) { var p = s.getPanel('mod_rosetta'); s.switchToPanel(p);"
        + " s.switchToFirstPage(p); window.taleSetting = s.mActiveSettings[0]; })(" + screen + ")");

    local shown = "[taleSetting.button.text(), taleSetting.data.value]";
    t.eq(t.js(shown), ["Сказочно", "Taleish"]);
    t.js("taleSetting.cycle(true)");
    t.eq(t.js(shown), ["Plain", "Plain"]);
    t.js("taleSetting.cycle(false)");
    t.eq(t.js(shown), ["Сказочно", "Taleish"]);
    t.js("taleSetting.updateValue()");
    t.eq(t.js(shown), ["Сказочно", "Taleish"]);
    t.eq(setting.getValue(), "Taleish");
});
