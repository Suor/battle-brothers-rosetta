::Hooks <- {
    Mods = {}
    function register(_id, _version, _name) {
        Mods[_id] <- {getVersion = @() _version};
        return {
            function require(...) {}
            function queue(...) {}
        }
    }
    function hasMod(_id) {return _id in Mods}
    function getMod(_id) {return Mods[_id]}
    QueueBucket = {
        First = 0
        Late = 4
        Last = 6
    }
    SQClass = {
        ModVersion = function (_version) {
            return ::std.Str.split(".", _version).reduce(@(a, b) a.tointeger() * 1000 + b.tointeger())
        }
    }
}

::Const.Strings <- {}
::Const.Strings.EntityName <- [
    "Некромант"
]
::Const.Items <- {}
::Const.Items.WeaponType <- {}

::std.Debug.DEFAULTS.html = false;

// The game's assert() takes a single parameter, newer Squirrel also allows a message
local nativeAssert = ::assert;
::assert <- @(_cond) nativeAssert(_cond);
