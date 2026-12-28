// Test-only: gives MSU's strings before the page makes its screens, a tale starts too late for that
local rosetta = {mod = {id = "mod_msu", version = "1.9.0"}, author = "tale", lang = "ru"};
::Rosetta.add(rosetta, {js = true}, [
    {en = "Mod Options", ru = "Настройки модов"}
    {en = "Info Popup", ru = "Сообщения"}
    {en = "Ok", ru = "Ладно"}
]);
::Rosetta.add(rosetta, {js = true, versions = "<1.0"}, [{en = "Cancel", ru = "Мимо"}]);
