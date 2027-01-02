// Strings going to the screens' js, in overhauls replacing the functions which send them
// mode: campaign seed=bbtest-battle fresh=1
// matrix: vanilla, reforged, hardened, legends-19, legends-20
// mods: mod_rosetta@dev stdlib@dev mod_rosetta_time_pairs
//       reforged: mod_reforged
//       hardened: mod_hardened[default]
//       19: mod_legends~=19.4
//       20: mod_legends
// langs: en
// needs: worldgen

local function translate(_strs) {
    ::Rosetta.add({mod = {id = "stdlib", version = "2.7"}, author = "tale", lang = "ru"},
        _strs.map(@(s) {en = s, ru = "ru " + s}));
}
local screens = "scripts/ui/screens/";

test("time of day", function (t) {
    local bar = ::new(screens + "world/modules/topbar/world_screen_topbar_datasource_module");
    local sent = [];
    bar.m.JSHandle = {asyncCall = function (_name, _data) { sent.push(_data.time); }};
    bar.m.LastTimeInformationUpdate = -100;
    bar.updateTimeInformation();
    bar.m.JSHandle = null;
    t.eq(sent.map(@(s) s.slice(0, 3)), ["ru "]);
});

test("paused and encamped", function (t) {
    translate(["PAUSED" "(Press Spacebar)" "ENCAMPED"]);
    local bar = ::new(screens + "world/modules/topbar/world_screen_topbar_daytime_module");
    local sent = [];
    bar.m.JSHandle = {asyncCall = function (_name, _data) { sent.push(_data); }};
    bar.showMessage("PAUSED", "(Press Spacebar)");
    bar.showMessage("ENCAMPED", "");
    bar.m.JSHandle = null;
    // Its js takes a list of lines
    local legends = ::Hooks.hasMod("mod_legends"), hint = "ru (Press Spacebar)";
    t.eq(sent, [
        {Header = "ru PAUSED", Subheader = legends ? [hint] : hint}
        {Header = "ru ENCAMPED", Subheader = legends ? [] : ""}
    ]);
});

test("factions", function (t) {
    local screen = ::World.State.m.RelationsScreen;
    local keys = ["Name" "Motto" "Description" "Relation"], assets = ::World.Assets;
    local strs = [assets.getBusinessReputationAsText(), assets.getMoralReputationAsText()];
    local expected = {};
    foreach (f in ::World.FactionManager.getFactions()) {
        if (f == null) continue;
        local texts = [f.getName(), f.getMotto(), f.getDescription(), f.getPlayerRelationAsText()];
        expected[f.getID()] <- texts.map(@(s) s == "" ? "" : "ru " + s);
        strs.extend(texts.filter(@(_, s) s != ""));
    }
    translate(strs);
    local data = screen.convertFactionsToUIData();
    t.eq([data.BusinessReputation, data.MoralReputation], ["ru " + strs[0], "ru " + strs[1]]);
    // Hardened adds the undiscovered ones
    local shown = data.Factions.filter(
        @(_, f) ::World.FactionManager.getFaction(f.ID).isDiscovered());
    t.ok(shown.len() > 3, "has factions");
    foreach (f in shown) t.eq(keys.map(@(k) f[k]), expected[f.ID]);
});

test("injuries in the temple", function (t) {
    local bro = t.roster()[0];
    foreach (name in ["pierced_hand", "injured_shoulder"])
        bro.getSkills().add(::new("scripts/skills/injury/" + name + "_injury"));
    translate(["Pierced Hand", "Injured Shoulder"]);
    local temple = ::new(screens + "world/modules/world_town_screen/town_temple_dialog_module");
    temple.m.Parent = {queryAssetsInformation = @() null};
    // Sets the prices
    ::World.State.m.LastEnteredTown = ::WeakTableRef(::Tales.townWith("building.temple"));
    local names = @(e) e.Injuries.map(@(i) i.name);
    local roster = temple.queryRosterInformation().Roster;
    t.eq(roster.map(names), [["ru Injured Shoulder", "ru Pierced Hand"]]);
    local id = roster[0].Injuries[0].id;
    t.eq(names(temple.onTreatInjury([bro.getID(), id]).Entity), ["ru Pierced Hand"]);
    ::World.State.m.LastEnteredTown = null;
});

// Glued of a cause and a killer, then saved
test("obituary", function (t) {
    local pattern = @(en, ru) {mode = "pattern", en = en, ru = ru};
    ::Rosetta.add({mod = {id = "stdlib", version = "2.7"}, author = "tale", lang = "ru"}, [
        {en = "Crushed", ru = "Сокрушён"}
        {en = "Direwolf", ru = "Лютоволк", fins = "лютоволком"}
        {en = "Hewed", ru = "Разрублен"}
        pattern("Crushed by a <killer:str>", "Сокрушён <killer:fins>")
        pattern("Crushed by <killer:str>", "Сокрушил <killer>")
    ]);
    local bro = t.roster()[0], killer = t.roster()[1];
    local skill = ::new("scripts/skills/actives/bash");
    skill.m.KilledString = "Crushed";
    local stats = ::World.Statistics, none = ::Const.FatalityType.None;
    killer.m.Title = "";
    killer.m.Name = "Direwolf";
    killer.m.IsGeneratingKillName = true;
    stats.addFallen(bro.getObituaryInfo(skill, killer, none));
    killer.m.Name = "Hoggart";
    killer.m.IsGeneratingKillName = false;
    stats.addFallen(bro.getObituaryInfo(skill, killer, none));
    // No pattern for the line, glued by the game and by its Russian translation
    local info = bro.getObituaryInfo(skill, killer, none);
    foreach (line in ["Hewed by Hoggart", "Hewed / Торкел", "Lost by mistake"])
        stats.addFallen(::std.Table.extend(clone info, {KilledBy = line}));
    local causes = @(list) list.map(@(f) f.KilledBy);
    local shown = ::World.State.m.ObituaryScreen.convertFallenToUIData().Fallen;
    local saved = causes(stats.getFallen()), all = causes(shown);
    saved.sort();
    all.sort();
    t.eq(all, ["Lost by mistake", "Разрублен / Торкел", "Разрублен by Hoggart"
        "Сокрушил Hoggart", "Сокрушён лютоволком"]);
    t.eq(saved, ["Crushed by Hoggart", "Crushed by a Direwolf", "Hewed / Торкел"
        "Hewed by Hoggart", "Lost by mistake"]);
});

test("ambition with a counter", function (t) {
    local ambition = ::new("scripts/ambitions/ambitions/defeat_goblin_location_ambition");
    local text = ambition.m.UIText;
    translate([text]);
    t.eq([ambition.getUIText(), ambition.m.UIText], ["ru " + text + " (0/4)", text]);
});

// Reforged and Hardened add to these
test("tooltips mods add to", function (t) {
    local texts = function () {
        return ["character-stats.MeleeDefense", "assets.BusinessReputation"].map(@(id)
            ::TooltipEvents.onQueryUIElementTooltipData(null, id, null)[1].text);
    }
    local first = @(s) s.find("\n") == null ? s : s.slice(0, s.find("\n"));
    local strs = texts().map(first);
    translate(strs);
    t.eq(texts().map(first), strs.map(@(s) "ru " + s));
});

// The game glues it as here, brothers' endings are built by then
test("the end of a campaign", function (t) {
    local assets = ::World.Assets, bro = t.roster()[0];
    bro.getBackground().m.GoodEnding = "%name% retired.";
    translate(["{It was good.}" "%name% retired." "\n\n{Now you are old.}"]);
    local finish = function (_bros) {
        return assets.buildGameFinishText("{It was good.}"
            + assets.addBrotherEnding(_bros, [], true) + assets.addBrotherEnding(_bros, [], true)
            + "\n\n{Now you are old.}" + "\n\n");
    }
    local end = "ru \n\nNow you are old.";
    t.eq(finish([bro]), "ru It was good.\n\nru " + bro.getNameOnly() + " retired." + end);
    t.eq(finish([]), "ru It was good." + end, "no brothers to tell of");
    t.eq(assets.buildGameFinishText("{It was good.}\n\n"), "ru It was good.", "all died");
});

test("morale and burning tiles", function (t) {
    translate(::Const.MoraleStateName);
    translate(["Fire rages here, melting armor and flesh alike"
        "Fire rages here, melting armor and flesh alike."
        "Miasma lingers here, harmful to any living being"]);
    yield t.battle({entities = ::Tales.thugs(1), player = ::Tales.scripted([function (t) {
        local bro = t.roster()[0], data = {}, seen = t.state;
        local state = ::Tactical.State;
        ::UIDataHelper.addStatsToUIData(bro, data);
        local bar = ::Tactical.TurnSequenceBar.convertEntityToUIData(bro);
        local name = "ru " + ::Const.MoraleStateName[bro.getMoraleState()];
        // Reforged shows reach there
        if (::Hooks.hasMod("mod_reforged")) bar.moraleLabel = name;
        seen.morale <- [data.moraleLabel, bar.moraleLabel];
        seen.expected <- [name, name];

        local tile = ::Tales.freeNear(bro);
        seen.effects <- [];
        foreach (spawn in ["spawnFireOnTile" "spawnMiasmaOnTile"]) {
            state[spawn](tile);
            state.m.LastTileHovered = tile;
            foreach (item in ::TooltipEvents.onQueryTileTooltipData())
                if (item.id == 100) seen.effects.push(item.text.slice(item.text.find("]") + 1, -8));
        }
        ::Tactical.Entities.removeTileEffect(tile);
    }], @(t) t.roster()[0])});
    local seen = t.state;
    t.eq(seen.morale, seen.expected);
    t.eq(seen.effects.map(@(s) s.slice(0, s.find(" here"))),
        ["ru Fire rages", "ru Miasma lingers"]);
});
