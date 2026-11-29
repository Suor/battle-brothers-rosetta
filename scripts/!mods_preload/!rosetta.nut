local def = ::Rosetta <- {
    ID = "mod_rosetta"
    Name = "Rosetta Translations"
    Version = "0.5.1"
    Updates = {
        nexus = "https://www.nexusmods.com/battlebrothers/mods/802"
        github = "https://github.com/Suor/battle-brothers-rosetta"
    }
}
local mod = def.mh <- ::Hooks.register(def.ID, def.Version, def.Name);
mod.require("mod_msu >= 1.6.0", "stdlib >= 2.5");

::include("rosetta/core");
::include("rosetta/lang");
::include("rosetta/hooks");
::include("rosetta/pack_ru");
