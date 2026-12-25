local def = ::Rosetta;

def.addLang("ru", {
    name = "Русский"
    function detect() {
        return ::Const.Strings.EntityName[0] == "Некромант";
    }
    plural = {
        forms = [1 2 5]
        fallback = 5
        function choose(n) {
            return n % 10 == 1 && n % 100 != 11 ? 1
                 : n % 10 >= 2 && n % 10 <= 4 && (n % 100 < 12 || n % 100 > 14) ? 2 : 5
        }
    }
})
def.addLang("es", {
    name = "Español"
    function detect() {
        return ::Const.Strings.EntityName[0] == "???";
    }
    plural = {
        forms = [1 2]
        fallback = 2
        function choose(n) {
            return n == 1 ? 1 : 2
        }
    }
})
def.addLang("ja", {
    name = "日本語"
    plural = null // no plurals in japanese
    function detect() {
        // TODO: better detect, this doesn't work
        return ::Const.Strings.EntityName[0] == "ネクロマンサー";
    }
})
def.addLang("zh_CN", {
    name = "简体中文"
    plural = null
    function detect() {
        return ::Const.Strings.EntityName[0] == "死灵法师";
    }
})
def.addLang("de", {
    name = "Deutsch"
    function detect() {
        // "Nekromant" is not unique to German, and translations may choose another word for it
        return ::Const.Strings.EntityName[::Const.EntityType.Knight] == "Ritter";
    }
    plural = {
        forms = [1 2]
        fallback = 2
        function choose(n) {
            return n == 1 ? 1 : 2
        }
    }
})
