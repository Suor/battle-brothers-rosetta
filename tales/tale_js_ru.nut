// mode: menu
// mods: mod_rosetta@dev stdlib@dev mod_msu[default] mod_rosetta_js_pairs
// langs: ru
// needs: ui

local text = @(_js) "(function () { return " + _js + ".text(); })()";

test("strings of screens made at start are translated", function (t) {
    t.eq(t.js("$('.main-menu-module .label').map(function () { return $(this).text(); }).get()"
        + ".filter(function (s) { return /Mod Options|модов/.test(s); })"), ["Настройки модов"]);
    t.eq(t.js(text("Screens.MSUPopup.mTitle")), "Сообщения");
    t.eq(t.js(text("Screens.MSUPopup.mOkButton.findButtonText()")), "Ладно");
});

test("a text is translated in tags and without them, one of several is left", function (t) {
    t.eq(t.js(text("$('<div><b>Ok</b></div>')")), "Ладно");
    t.eq(t.js(text("$('<div/>').text('Ok')")), "Ладно");
    t.eq(t.js(text("$('<div/>').html('<i>Ok</i>')")), "Ладно");
    t.eq(t.js(text("$('<div>Ok<br>Ok</div>')")), "OkOk");
});

test("pairs for another version of the mod are not used", function (t) {
    t.eq(t.js(text("$('<div>Cancel</div>')")), "Cancel");
});
