"use strict";

// Only for strings written in JS, those from Squirrel are translated there
(function () {
    var pairs = {}, has = Object.prototype.hasOwnProperty;
    // A sole text and the tags around it
    var wrapped = /^((?:<[^<>]*>)+)([^<>]+)((?:<\/[^<>]*>)+)$/;

    Screens.ModernHooksConnection.setRosettaPairs = function (data) {
        pairs = data;
    };

    function translate(str) {
        if (has.call(pairs, str)) return pairs[str];
        // Most of what comes is a tag with no text, a regexp for each would be dear
        if (str.charAt(0) !== "<" || str.indexOf(">") === str.length - 1) return str;
        var m = wrapped.exec(str);
        return m !== null && has.call(pairs, m[2]) ? m[1] + pairs[m[2]] + m[3] : str;
    }
    window.Rosetta = {translate: translate};

    var init = $.fn.init;
    $.fn.init = function (selector, context) {
        if (typeof selector === "string" && selector.charAt(0) === "<")
            selector = translate(selector);
        return new init(selector, context);
    };
    $.fn.init.prototype = $.fn;

    ["html", "text", "createTextButton"].forEach(function (name) {
        var original = $.fn[name];
        $.fn[name] = function (value) {
            if (typeof value === "string") arguments[0] = translate(value);
            return original.apply(this, arguments);
        };
    });
})();
