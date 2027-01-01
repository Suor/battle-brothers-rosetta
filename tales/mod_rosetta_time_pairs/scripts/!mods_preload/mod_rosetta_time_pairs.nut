// Test-only: an active language at the game's start, a tale starts too late for that
local pairs = ::Const.Strings.World.TimeOfDay.map(@(s) {en = s, ru = "ru " + s});
::Rosetta.add({mod = {id = "stdlib", version = "2.7"}, author = "tale", lang = "ru"}, pairs);
::Rosetta.activate("ru");
