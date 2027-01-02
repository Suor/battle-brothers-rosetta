// Hooking strategies here - names and such intercept close to their origin, because there are code
// out there both in vanilla and mods, which concats and wraps those a lot. The rest are intercepted
// at squirrel - js border mostly.
local def = ::Rosetta, mod = def.mh, _ = def._;
local Table = ::std.Table, Str = ::std.Str, Re = ::std.Re;

local simpleGetter = @(__original) function () {
    return _(__original());
}
// A copy: a slider without labels has its values as them, and those must stay untranslated.
def._translateSettingLabels <- function (_ret) {
    foreach (setting in _ret.settings)
        if ("labels" in setting) setting.labels = setting.labels.map(_);
        else if ("array" in setting) setting.labels <- setting.array.map(_);
}

local function makeGetter(_field) {
    return @(__original) function () {
        local script = IO.scriptFilenameByHash(this.ClassNameHash);
        return _(__original(), script + "." + _field);
    }
}

mod.queue(@() def.addPending(), ::Hooks.QueueBucket.First);
mod.queue(@() def.checkNs(), ::Hooks.QueueBucket.Last);

// Mods add their own to the game's texts here, so these are translated before that too
mod.queue(function () {
    mod.hook("scripts/ui/screens/tooltip/tooltip_events", function (q) {
        q.general_queryUIElementTooltipData = @(__original) function (...) {
            vargv.insert(0, this);
            return def.translateTooltip(__original.acall(vargv));
        }
    })
}, ::Hooks.QueueBucket.First);

// The last file: Modern Hooks waits only for it before creating the screens
mod.queue(function () {
    local connection = ::Hooks.JSConnection, resumeOnInit = connection.resumeOnInit;
    connection.resumeOnInit = function () {
        // By the same channel as the screens are created, a reply to the page may come after them
        this.m.JSHandle.asyncCall("setRosettaPairs",
            Table.get(def.maps, def.active, {js = {}}).js);
        return resumeOnInit.call(this);
    }
    ::Hooks.registerJS("ui/mods/rosetta/rosetta.js");
}, ::Hooks.QueueBucket.Last);

// MSU glues a locked setting's description, a mark and the reasons why into a single string
def._translateLocked <- function (_text) {
    if (typeof _text != "string") return _text;
    local open = "\n\n[color=" + ::Const.UI.Color.NegativeValue + "]", close = "[/color]\n";
    local start = _text.find(open), end = start == null ? null : _text.find(close, start);
    if (end == null) return _text;
    local mark = start + open.len();
    local reasons = Str.split(" +++ ", _text.slice(end + close.len()));
    return _(_text.slice(0, start)) + open + _(_text.slice(mark, end)) + close
        + Str.join(" +++ ", reasons.map(_));
}

mod.queue("<mod_msu", function () {
    // "PAUSED (Press Spacebar)" and "ENCAMPED" on the world map. Here to be inside of the hook
    // of Legends, its js needs the second one as an array
    mod.hook("scripts/ui/screens/world/modules/topbar/world_screen_topbar_daytime_module",
            function (q) {
        q.showMessage = @(__original) function (_primary, _secondary) {
            _secondary = typeof _secondary == "array" ? _secondary.map(_) : _(_secondary);
            return __original(_(_primary), _secondary);
        }
    })
    local settlements = "scripts/entity/world/settlements/";
    mod.hook(settlements + "buildings/building", function (q) { q.getName = simpleGetter; })
    mod.hook(settlements + "situations/situation", function (q) { q.getName = simpleGetter; })
    mod.hook("scripts/items/item", function (q) {
        // q.getName = simpleGetter;
        q.getDescription = makeGetter("Description");
    })
    mod.hook("scripts/skills/skill", function (q) {
        // q.getName = simpleGetter;
        q.getDescription = makeGetter("Description");
    })

    // Need to hook earlier because if Nested Tooltips messing these
    mod.hookTree("scripts/entity/tactical/actor", function (q) {
        q.getNameOnly = makeGetter("Name");
        q.getKilledName = simpleGetter;
        q.getTitle = simpleGetter;
        q.getName = @(__original) function () {
            local ret = __original();
            // Allow translating name and title separately
            local vanilla = m.Title == "" ? m.Name : m.Name + " " + m.Title;
            if (ret == vanilla) return m.Title == "" ? _(m.Name) : _(m.Name) + " " + _(m.Title);
            return _(ret);
        }
    })
})

mod.queue(">mod_msu", function () {
    def.msu <- ::MSU.Class.Mod(def.ID, def.Version, def.Name);

    local msd = ::MSU.System.Registry.ModSourceDomain, upd = def.Updates;
    def.msu.Registry.addModSource(msd.NexusMods, upd.nexus);
    def.msu.Registry.addModSource(msd.GitHub, upd.github);
    def.msu.Registry.setUpdateSource(msd.GitHub);

    // New item types, i.e. Artifact
    local Items_getItemTypeName = ::Const.Items.getItemTypeName;
    ::Const.Items.getItemTypeName = function (_itemType) {
        return _(Items_getItemTypeName(_itemType))
    }

    // Hooks
    mod.hook("scripts/ui/screens/tactical/modules/topbar/tactical_screen_topbar_event_log",
            function (q) {
        q.log = q.logEx = @(__original) function (_text) {
            __original(_(_text))
        }
    })

    // Popup dialogs (single chokepoint for tactical/world/campfire showDialogPopup)
    mod.hook("scripts/ui/screens/dialog_screen", function (q) {
        q.show = @(__original) function (_title, _text, _doneCallback, _okCallback = null, _cancelCallback = null, _isMonologue = false) {
            return __original(_(_title), _(_text), _doneCallback, _okCallback, _cancelCallback, _isMonologue);
        }
    })

    // The dialog before a battle, world_state glues its enemies' names and passes them to js.
    // The русификатор puts a space before a lone enemy, which no pair has
    mod.hook("scripts/ui/screens/world/world_combat_dialog", function (q) {
        q.show = @(__original) function (_entities, _allyBanners, _enemyBanners, _allowDisengage,
                _allowFormationPicking, _text, _image, _disengageText = "Cancel") {
            foreach (e in _entities) e.Name = _(lstrip(e.Name));
            return __original(_entities, _allyBanners, _enemyBanners, _allowDisengage,
                _allowFormationPicking, _(_text), _image, _(_disengageText));
        }
    })

    // The retreat dialogs in a battle, tactical_state passes their texts straight to js
    mod.hook("scripts/ui/screens/tactical/tactical_dialog_screen", function (q) {
        q.show = @(__original) function (_title, _subTitle, _text, _yesButton, _noButton,
                _yesCallback, _noCallback = null) {
            return __original(_(_title), _(_subTitle), _(_text), _(_yesButton), _(_noButton),
                _yesCallback, _noCallback);
        }
    })

    // Combat result screen, its texts are composed in tactical_state and go straight to js
    mod.hook("scripts/ui/screens/tactical/tactical_combat_result_screen", function (q) {
        q.onQueryCombatInformation = @(__original) function () {
            local ret = __original();
            if (ret == null) return ret;
            ret.title = _(ret.title);
            ret.subTitle = _(ret.subTitle);
            return ret;
        }
    })

    // "Quit" or "Quit & Retire" in the battle menu
    mod.hook("scripts/ui/screens/menu/tactical_menu_screen", function (q) {
        q.show = @(__original) function (_isRetreatAllowed, _isQuitAllowed, _quitText) {
            return __original(_isRetreatAllowed, _isQuitAllowed, _(_quitText));
        }
    })

    // The active ambition on the world map and its text in a tooltip, which adds "\n\n" to it
    mod.hook("scripts/ui/screens/world/modules/topbar/world_screen_topbar_ambition_module",
            function (q) {
        q.setText = @(__original) function (_text) { return __original(_(_text)); }
    })
    mod.hookTree("scripts/ambitions/ambition", function (q) {
        q.getTooltipText = simpleGetter;
        // Many glue a counter to it: "Destroy locations controlled by orcs (0/4)"
        q.getUIText = @(__original) function () {
            local text = this.m.UIText;
            this.m.UIText = _(text);
            local ret = __original();
            this.m.UIText = text;
            return ret;
        }
    })

    // Factions and relations
    mod.hook("scripts/ui/screens/world/world_relations_screen", function (q) {
        q.convertFactionsToUIData = @(__original) function () {
            local ret = __original();
            ret.BusinessReputation = _(ret.BusinessReputation);
            ret.MoralReputation = _(ret.MoralReputation);
            foreach (f in ret.Factions)
                foreach (key in ["Name" "Motto" "Description" "Relation"]) f[key] = _(f[key]);
            return ret;
        }
    })

    // Obituary
    local function killedBy(_line) {
        local ret = _(_line);
        if (ret != _line) return ret;
        // Most mods translate only a cause. The game's own Russian glues a killer with a slash
        foreach (glue in [" by ", " / "]) {
            local pos = _line.find(glue);
            if (pos != null) return _(_line.slice(0, pos)) + _line.slice(pos);
        }
        return _line;
    }
    mod.hook("scripts/ui/screens/world/world_obituary_screen", function (q) {
        q.convertFallenToUIData = @(__original) function () {
            local ret = __original();
            // Copies, the originals are saved
            ret.Fallen = ret.Fallen.map(
                @(f) Table.extend(clone f, {KilledBy = killedBy(f.KilledBy)}));
            return ret;
        }
    })

    // Loading screen tips
    mod.hook("scripts/ui/screens/loading/loading_screen", function (q) {
        q.onQueryData = @(__original) function () {
            local ret = __original();
            if (ret != null) ret.text = _(ret.text);
            return ret;
        }
    })

    // Tavern, its texts go straight to js
    local tavernHook = @(__original) function () {
        return Table.mapValues(__original(), @(k, v) _(v));
    }
    mod.hook("scripts/ui/screens/world/modules/world_town_screen/town_tavern_dialog_module", function (q) {
        q.queryData = tavernHook;
        q.onQueryRumor = tavernHook;
        q.onDrink = @(__original) function () {
            local ret = __original();
            if (ret.Drink == null) return ret; // not enough money
            ret.Drink.Intro = _(ret.Drink.Intro);
            foreach (line in ret.Drink.Result) line.Text = _(line.Text);
            return ret;
        }
    })

    // Perks
    mod.hook("scripts/ui/global/data_helper", function (q) {
        q.convertEntityToUIData = @(__original) function (_entity, _activeEntity) {
            local result = __original(_entity, _activeEntity);
            if ("necro_perkTree" in result) {
                result.necro_perkTree = def.translatePerkTree(result.necro_perkTree);
            }
            return result;
        }
    })

    // Morale bars. Not in Const.MoraleStateName, mods glue it into their texts.
    // Legends replaces this in the object itself, past any hooks of its class
    mod.hook("scripts/root_state", function (q) {
        q.onInit = @(__original) function () {
            __original();
            local addStatsToUIData = ::UIDataHelper.addStatsToUIData;
            ::UIDataHelper.addStatsToUIData = function (_entity, _target) {
                addStatsToUIData.call(this, _entity, _target);
                _target.moraleLabel = _(_target.moraleLabel);
            }
        }
    })
    mod.hook("scripts/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar",
            function (q) {
        q.convertEntityToUIData = @(__original) function (_entity, isLastEntity = false) {
            local ret = __original(_entity, isLastEntity);
            ret.moraleLabel = _(ret.moraleLabel);
            return ret;
        }
    })

    // Fire, smoke and such, a tile's tooltip wraps this in a color
    mod.hook("scripts/entity/tactical/tactical_entity_manager", function (q) {
        q.addTileEffect = @(__original) function (_tile, _effect, _particles) {
            if ("Tooltip" in _effect) _effect.Tooltip = _(_effect.Tooltip);
            return __original(_tile, _effect, _particles);
        }
    })

    local Perks_findById = ::Const.Perks.findById;
    ::Const.Perks.findById = function (_id) {
        return def.translatePerk(Perks_findById(_id));
    }

    local tooltipHook = @(__original) function (...) {
        vargv.insert(0, this);
        return def.translateTooltip(__original.acall(vargv));
    }

    // Tooltips
    mod.hook("scripts/ui/screens/tooltip/tooltip_events", function (q) {
        q.onQueryTileTooltipData = tooltipHook;
        q.onQueryEntityTooltipData = tooltipHook;
        q.onQueryRosterEntityTooltipData = tooltipHook;
        q.onQuerySkillTooltipData = tooltipHook;
        q.onQueryStatusEffectTooltipData = tooltipHook;
        q.onQuerySettlementStatusEffectTooltipData = tooltipHook;
        q.onQueryUIElementTooltipData = tooltipHook;
        q.onQueryUIItemTooltipData = tooltipHook;
        q.onQueryUIPerkTooltipData = tooltipHook;
        q.onQueryFollowerTooltipData = tooltipHook;
        if (q.contains("onQueryMSUTooltipData")) q.onQueryMSUTooltipData = @(__original)
            function (...) {
                vargv.insert(0, this);
                local ret = __original.acall(vargv);
                if (ret != null) foreach (item in ret)
                    if ("text" in item) item.text = def._translateLocked(item.text);
                return def.translateTooltip(ret);
            }
    })

    // Background
    mod.hook("scripts/skills/backgrounds/character_background", function (q) {
        q.getName = @(__original) function () {
            local ret = __original();
            local parts = Str.split(": ", ret, 1);
            if (parts.len() != 2) return ret;
            // The name half is the same string getNameOnly() returns, so it takes the same id
            local script = IO.scriptFilenameByHash(this.ClassNameHash);
            return parts[0] + ": " + _(parts[1], script + ".Name");
        }
        q.getNameOnly = makeGetter("Name");
    })
    mod.hookTree("scripts/skills/backgrounds/character_background", function (q) {
        q.onBuildDescription = @(__original) function () {
            local script = IO.scriptFilenameByHash(this.ClassNameHash);
            return _(__original(), script + ".onBuildDescription");
        }
    })

    mod.hookTree("scripts/entity/tactical/entity", function (q) {
        // q.getName = makeGetter("Name"); // not needed?
        q.getDescription = makeGetter("Description");
    })
    // Party labels on the world map: updateStrength() concats getName() with " (4)"
    mod.hook("scripts/entity/world/world_entity", function (q) {
        q.getName = makeGetter("Name");
        // The русификатор lists a lone enemy as " " + its name, which no pair matches
        q.getTroopComposition = @(__original) function () {
            local ret = __original();
            foreach (e in ret) e.text = lstrip(e.text);
            return ret;
        }
    })

    mod.hook("scripts/factions/faction", function (q) {
        q.getUniqueName = @(__original) function (_name) {
            // It looks for a free number by getName(), comparing to English names
            local active = def.active;
            def.active = null;
            local ret = __original(_name);
            def.active = active;
            return ret;
        }
    })
    mod.hookTree("scripts/items/item", function (q) {
        q.getName = makeGetter("Name");
        q.getDescription = makeGetter("Description");
    })
    mod.hookTree("scripts/skills/skill", function (q) {
        q.getName = makeGetter("Name");
        q.getDescription = makeGetter("Description");
    })
    mod.hookTree("scripts/scenarios/world/starting_scenario", function (q) {
        q.getName = makeGetter("Name");
        q.getDescription = makeGetter("Description");
    })

    // Follower cards go straight to js; Effects and Requirements are the follower's own, so copies.
    // hookTree to wrap mods that replace these, as Pandora's Hobby does
    local rosterHook = @(__original) function () {
        local ret = __original();
        foreach (f in ret.Roster) {
            f.Name = _(f.Name);
            f.Description = _(f.Description);
            f.Effects = f.Effects.map(_);
            f.Requirements = f.Requirements.map(@(r) Table.extend(clone r, {Text = _(r.Text)}));
        }
        return ret;
    }
    mod.hookTree("scripts/ui/screens/world/modules/world_campfire_screen/campfire_hire_dialog_module", function (q) {
        q.queryHireInformation = rosterHook;
        if (q.contains("PH_queryUpgradeInformation")) q.PH_queryUpgradeInformation = rosterHook;
    })

    mod.hookTree("scripts/entity/world/settlement", function (q) {
        q.getUIInformation = @(__original) function () {
            local ret = __original();
            ret.SubTitle = _(ret.SubTitle);
            return ret;
        }
    })

    // Titles of the town's dialogs and the retinue screen go straight to js
    local titlesHook = @(__original) function () {
        local ret = __original();
        ret.Title = _(ret.Title);
        ret.SubTitle = _(ret.SubTitle);
        return ret;
    }
    local modules = "scripts/ui/screens/world/modules/";
    mod.hook(modules + "world_town_screen/town_barber_dialog_module", function (q) {
        q.queryRosterInformation = titlesHook;
    })
    // Not in getNameOnly() of an injury, the combat log glues it into its lines
    local function translateInjuries(_entity) {
        foreach (injury in _entity.Injuries) injury.name = _(injury.name);
    }
    mod.hook(modules + "world_town_screen/town_temple_dialog_module", function (q) {
        q.queryRosterInformation = titlesHook;
        q.queryRosterInformation = @(__original) function () {
            local ret = __original();
            foreach (entity in ret.Roster) translateInjuries(entity);
            return ret;
        }
        q.onTreatInjury = @(__original) function (_data) {
            local ret = __original(_data);
            translateInjuries(ret.Entity);
            return ret;
        }
    })
    mod.hook(modules + "world_town_screen/town_training_dialog_module", function (q) {
        q.queryRosterInformation = titlesHook;
    })
    mod.hook(modules + "world_town_screen/town_taxidermist_dialog_module", function (q) {
        q.queryBlueprints = titlesHook;
    })
    mod.hook(modules + "world_town_screen/town_shop_dialog_module", function (q) {
        q.queryShopInformation = titlesHook;
    })
    mod.hook(modules + "world_campfire_screen/campfire_main_dialog_module", function (q) {
        q.queryData = titlesHook;
    })

    mod.hook("scripts/entity/world/settlements/buildings/port_building", function (q) {
        q.getUITravelRoster = @(__original) function () {
            local ret = __original();
            ret.Title = _(ret.Title);
            ret.SubTitle = _(ret.SubTitle);
            // A destination's text is its description and a line about the ship, glued together.
            // The ship's line comes translated by buildTextFromTemplate(), the description doesn't
            foreach (dest in ret.Roster) {
                dest.ListName = _(dest.ListName);
                dest.BackgroundText = Str.join("<br><br>",
                    Str.split("<br><br>", dest.BackgroundText).map(_));
            }
            return ret;
        }
    })

    // We hook this to translate before %vars% are substituted, which makes it:
    //   - easier for translators: translate bare strings with vars instead of using patterns
    //   - more performant
    // This means some translated strings will be saved. Already the case with backgrounds anyway.
    // Changing active language mid-campaign will lead to some strings be still in the old lang.
    local buildTextFromTemplate = ::buildTextFromTemplate;
    ::buildTextFromTemplate = function (_text, _vars) {
        return buildTextFromTemplate(_(_text), _vars.map(@(v) [v[0], def.translateVar(v[1])]));
    }

    // The end of a campaign is glued of templates and brothers' endings, which are built already.
    // These are marked, even the empty ones, to translate the templates around each on its own.
    local MARK = "\x01";
    mod.hook("scripts/states/world/asset_manager", function (q) {
        q.addBrotherEnding = @(__original) function (_brothers, _excluded, _isPositive) {
            return MARK + __original(_brothers, _excluded, _isPositive) + MARK;
        }
        q.buildGameFinishText = @(__original) function (_text) {
            local parts = Str.split(MARK, Str.cutsuffix(_text, "\n\n"));
            foreach (i, part in parts) if (i % 2 == 0) parts[i] = _(part);
            return __original(Str.join("", parts));
        }
    })

    // Screen lists are concatenated in event/contract code, never seeing the template engine
    local listHook = @(__original) function () {
        local ret = __original();
        foreach (list in ret) {
            list.title = _(list.title);
            foreach (item in list.items) item.text = _(item.text);
        }
        return ret;
    }
    mod.hook("scripts/events/event", function (q) {
        q.getUIList = listHook;
        q.getUIButtons = @(__original) function () {
            local ret = __original();
            // Option texts come translated, tooltips are shown verbatim, bypassing tooltip hooks
            foreach (button in ret)
                if ("tooltip" in button) button.tooltip = def.translateTooltip(button.tooltip);
            return ret;
        }
    })
    mod.hook("scripts/contracts/contract", function (q) {
        q.getName = simpleGetter;
        q.getUITitle = simpleGetter;
        q.getUIList = listHook;
        // The active contract panel calls this directly, buildText() has translated the items
        q.getUIBulletpoints = @(__original) function (_objectives = true, _payment = true) {
            local ret = __original(_objectives, _payment);
            foreach (list in ret) list.title = _(list.title);
            return ret;
        }
    })

    // Translate MSU settings: setting labels, page tab names, panel (mod) names, slider labels
    local function hookGetUIData(_cls, _extra = null) {
        local orig = _cls.getUIData;
        _cls.getUIData <- function (_flags = []) {
            local ret = orig.call(this, _flags);
            ret.name = _(ret.name);
            if (_extra != null) _extra(ret);
            return ret;
        }
    }
    hookGetUIData(::MSU.Class.SettingsElement);
    // Direct subclasses of SettingsElement that don't override getUIData snapshot
    // the original method at class-definition time, so the hook above doesn't reach
    // them. AbstractSetting (and its subclasses) overrides getUIData and calls
    // base.getUIData(), which resolves dynamically — those work via the hook above.
    hookGetUIData(::MSU.Class.SettingsTitle);
    // TODO: hook slider directly once it lands into MSU
    hookGetUIData(::MSU.Class.SettingsPage, def._translateSettingLabels);
    hookGetUIData(::MSU.Class.SettingsPanel);
    ::Hooks.registerLateJS("ui/mods/rosetta/enum_setting.js");

}, ::Hooks.QueueBucket.Late)

// MSU gets a weapon's types from its categories, looking for English words there. Many skills
// depend on the types, i.e. Reforged perks.
mod.queue(">mod_msu", ">mod_reforged", function () {
    if (!::Hooks.hasMod("mod_msu") || def.active == null) return;
    local words = Table.get(def.langs[def.active], "weaponWords");
    if (words == null) return;

    // MSU's own way to add words, it writes the last ones, so ours go first
    if ("WeaponTypeCategoriesStrings" in ::Const.Items) {
        local types = ::Const.Items.WeaponTypeCategoriesStrings;
        local hands = ::Const.Items.WeaponHandedCategoriesStrings;
        foreach (key, list in words) {
            local known = key == "One-Handed" ? hands.OneHanded
                        : key == "Two-Handed" ? hands.TwoHanded
                        : types[::Const.Items.WeaponType[key]];
            foreach (word in list) known.insert(0, word);
        }
        return;
    }
    mod.hook("scripts/items/weapons/weapon", function (q) {
        q.buildWeaponTypeFromCategories = @(__original) function () {
            local categories = this.m.Categories;
            foreach (key, list in words)
                foreach (word in list)
                    if (categories.find(word) != null) this.m.Categories += "/" + key;
            __original();
            this.m.Categories = categories;
        }
    })
})

// Nested Tooltips: once parsed, links like "[turn|Concept.Turn]" are unreadable digits, so strings
// are translated before that and pairs have the links as the code does
mod.queue(">mod_nested_tooltips", "<mod_reforged", function () {
    if (!::Hooks.hasMod("mod_nested_tooltips")) return;
    local cls = ::MSU.Class.TooltipsModAddon;

    local parseString = cls.parseString;
    cls.parseString <- function (_string, _prefix = "") {
        return parseString.call(this, _(_string), _prefix);
    }
    // The name put for "$ $" in "[$ $|Skill+taunt]"
    local generateText = cls.__generateNestedTextFromObj;
    cls.__generateNestedTextFromObj <- function (_field, _key, _extraData) {
        return _(generateText.call(this, _field, _key, _extraData));
    }
})

// Unified Perk Descriptions
mod.queue(">mod_upd", "<mod_reforged", function () {
    if (!("UPD" in getroottable())) return

    local UPD_getDescription = ::UPD.getDescription;
    ::UPD.getDescription = function (_info) {
        foreach (key in ["Fluff" "Requirement" "Footer"]) {
            local val = Table.get(_info, key, "");
            if (val != "") _info[key] = _(val);
        }
        if ("Effects" in _info)
            foreach (effect in _info.Effects) {
                effect.Description.apply(_);
                if ("Name" in effect) effect.Name = _(effect.Name);
            }
        return UPD_getDescription(_info);
    }

    local getHeaderString = ::UPD.Strings.getHeaderString;
    ::UPD.Strings.getHeaderString = function (_type) {
        return _(getHeaderString.call(this, _type));
    }
})

// Only the world map's topbar reads these
mod.queue(function () {
    ::Const.Strings.World.TimeOfDay = ::Const.Strings.World.TimeOfDay.map(_);
}, ::Hooks.QueueBucket.Last);

// UPD composes the texts of vanilla perks as it loads, before there are any pairs
local lineRe = regexp(@"([^\n]+)");
def.translateUPD <- function (_text) {
    if (_text.find("[u]") == null) return _text;
    local requirement = "[color=" + ::Const.UI.Color.NegativeValue + "] ", close = "[/color]";
    return Re.replace(_text, lineRe, function (line) {
        if (Str.startswith(line, "• ")) return "• " + _(Str.cutprefix(line, "• "));
        if (line.find("[u]") == null) return _(line);
        foreach (header in ::UPD.Strings.HeaderString) {
            local start = "[u]" + header + ":";
            if (line.find(start) == null) continue;
            line = Str.replace(line, start, "[u]" + _(header) + ":");
            break;
        }
        local pos = line.find(requirement);
        if (pos == null) return line;
        pos += requirement.len();
        return line.slice(0, pos) + _(Str.cutsuffix(line.slice(pos), close)) + close;
    });
}
mod.queue(function () {
    if (!("UPD" in getroottable())) return;
    // A perk's tooltip is mostly its description
    local seen = {};
    local function translate(_text) {
        if (!(_text in seen)) seen[_text] <- def.translateUPD(_text);
        return seen[_text];
    }
    foreach (key, text in ::Const.Strings.PerkDescription)
        ::Const.Strings.PerkDescription[key] = translate(text);
    foreach (perk in ::Const.Perks.LookupMap) perk.Tooltip = translate(perk.Tooltip);
}, ::Hooks.QueueBucket.Last);
