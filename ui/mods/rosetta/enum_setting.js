"use strict";

// MSU shows a setting's raw value, which mods compare with, so it stays and only its label is put
(function () {
    var proto = EnumSetting.prototype, original = EnumSetting;

    function showLabel(self) {
        var labels = self.data.labels;
        if (labels) self.button.changeButtonText(labels[self.data.array.indexOf(self.data.value)]);
    }
    ["cycle", "updateValue"].forEach(function (name) {
        var method = proto[name];
        proto[name] = function () {
            method.apply(this, arguments);
            showLabel(this);
        };
    });

    window.EnumSetting = function (mod, page, setting, parentDiv) {
        original.call(this, mod, page, setting, parentDiv);
        showLabel(this);
    };
    window.EnumSetting.prototype = proto;
})();
