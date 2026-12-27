// mode: campaign seed=bbtest-battle fresh=1
// mods: mod_rosetta@dev stdlib@dev mod_reforged[default]==0.10.0
// langs: ru

// MSU gets a weapon's types from its categories, looking for English words there
local types = ::Const.Items.WeaponType;
local function weapon(_name) {
    return ::new("scripts/items/weapons/" + _name);
}

// Of the game's weapons, as they are in the English game with this Reforged
local expected = {
    Axe = "barbarians/crude_axe barbarians/heavy_rusty_axe bardiche fighting_axe greataxe "
        + "greenskins/orc_axe greenskins/orc_axe_2h hand_axe hatchet longaxe named/named_axe "
        + "named/named_bardiche named/named_greataxe named/named_heavy_rusty_axe "
        + "named/named_longaxe named/named_orc_axe woodcutters_axe"
    Bow = "greenskins/goblin_bow greenskins/goblin_heavy_bow hunting_bow masterwork_bow "
        + "named/named_goblin_heavy_bow named/named_warbow oriental/composite_bow short_bow "
        + "war_bow wonky_bow"
    Cleaver = "ancient/crypt_cleaver ancient/falx ancient/khopesh barbarians/antler_cleaver "
        + "barbarians/blunt_cleaver barbarians/rusty_warblade barbarians/thorned_whip "
        + "battle_whip butchers_cleaver greenskins/orc_cleaver military_cleaver "
        + "named/named_battle_whip named/named_cleaver named/named_crypt_cleaver "
        + "named/named_khopesh named/named_orc_cleaver named/named_rusty_warblade "
        + "named/named_two_handed_scimitar oriental/two_handed_saif "
        + "oriental/two_handed_scimitar scramasax"
    Crossbow = "crossbow greenskins/goblin_crossbow heavy_crossbow light_crossbow "
        + "named/named_crossbow"
    Dagger = "dagger knife legendary/obsidian_dagger named/named_dagger named/named_qatal_dagger "
        + "oriental/qatal_dagger rondel_dagger"
    Firearm = "named/named_handgonne oriental/handgonne"
    Flail = "flail greenskins/orc_flail_2h legendary/miasma_flail legendary/miasma_flail_enemy "
        + "named/named_flail named/named_three_headed_flail named/named_two_handed_flail "
        + "reinforced_wooden_flail three_headed_flail two_handed_flail two_handed_wooden_flail "
        + "wooden_flail"
    Hammer = "barbarians/skull_hammer military_pick named/named_polehammer named/named_skullhammer "
        + "named/named_two_handed_hammer named/named_warhammer pickaxe polehammer "
        + "two_handed_hammer two_handed_wooden_hammer warhammer"
    Mace = "barbarians/claw_club barbarians/two_handed_spiked_mace bludgeon "
        + "greenskins/goblin_staff greenskins/orc_metal_club greenskins/orc_wooden_club "
        + "morning_star named/named_mace named/named_polemace named/named_two_handed_mace "
        + "named/named_two_handed_spiked_mace oriental/heavy_southern_mace "
        + "oriental/light_southern_mace oriental/nomad_mace oriental/polemace "
        + "two_handed_flanged_mace two_handed_mace winged_mace wooden_stick"
    Musical = "lute"
    Polearm = "ancient/bladed_pike ancient/broken_bladed_pike ancient/warscythe billhook "
        + "greenskins/goblin_pike hooked_blade named/named_billhook named/named_bladed_pike "
        + "named/named_goblin_pike named/named_pike named/named_poleaxe named/named_swordlance "
        + "named/named_warscythe oriental/swordlance pike pitchfork poleaxe"
    Spear = "ancient/ancient_spear boar_spear fighting_spear greenskins/goblin_spear "
        + "militia_spear named/named_goblin_spear named/named_spear named/named_spetum "
        + "oriental/firelance spetum warfork"
    Sword = "ancient/broken_ancient_sword ancient/rhomphaia arming_sword estoc exesword falchion "
        + "fencing_sword greatsword greenskins/goblin_falchion legendary/lightbringer_sword "
        + "longsword named/named_estoc named/named_exesword named/named_fencing_sword "
        + "named/named_goblin_falchion named/named_greatsword named/named_shamshir "
        + "named/named_sword named/named_warbrand noble_sword oriental/saif scimitar shamshir "
        + "shortsword warbrand"
    Throwing = "barbarians/heavy_javelin barbarians/heavy_throwing_axe "
        + "greenskins/goblin_spiked_balls greenskins/orc_javelin javelin named/named_javelin "
        + "named/named_throwing_axe throwing_axe throwing_spear"
    "Axe Hammer": "barbarians/axehammer"
    "Cleaver Hammer": "golems/golem_cleaver_hammer"
    "Dagger Sword": "ancient/ancient_sword greenskins/goblin_notched_blade"
    "Flail Mace": "golems/golem_mace_flail"
    "Hammer Mace": "golems/golem_mace_hammer"
    "Mace Musical": "barbarians/drum_item"
    "Mace Spear": "goedendag"
    "Sling Throwing": "oriental/nomad_sling staff_sling"
    "Spear Sword": "golems/golem_spear_sword"
};

test("types of the game's weapons are the same as in English", function (t) {
    local wrong = [];
    foreach (names, weapons in expected) {
        local type = split(names, " ").map(@(n) types[n]).reduce(@(a, b) a | b);
        foreach (name in split(weapons, " ")) {
            local item = weapon(name);
            if (item.m.WeaponType != type)
                wrong.push(name + " " + item.m.WeaponType + ", " + item.getCategories());
        }
    }
    t.eq(wrong, []);
});

test("categories rebuilt from the types are Russian", function (t) {
    local rebuilt = function (_name, _types) {
        local item = weapon(_name);
        item.setWeaponType(_types);
        return item.getCategories();
    }
    t.eq(rebuilt("arming_sword", types.Sword), "Меч, одноручное");
    t.eq(rebuilt("greatsword", types.Polearm), "Древковое оружие, двуручное");
    t.eq(rebuilt("light_crossbow", types.Crossbow), "Арбалет, двуручное");
    local both = rebuilt("arming_sword", types.Sword | types.Dagger);
    t.eq([both == "Меч/кинжал, одноручное", both == "Кинжал/меч, одноручное"].find(true) != null,
        true, both);
});

test("Reforged's Long Reach works with a polearm and not with a sword", function (t) {
    local bro = ::World.getPlayerRoster().getAll()[0], items = bro.getItems();
    local perk = ::new("scripts/skills/perks/perk_rf_long_reach");
    bro.getSkills().add(perk);
    local enabledWith = function (_name) {
        foreach (slot in [::Const.ItemSlot.Mainhand, ::Const.ItemSlot.Offhand]) {
            local item = items.getItemAtSlot(slot);
            if (item != null && item != -1) items.unequip(item);
        }
        items.equip(weapon(_name));
        return perk.isEnabled();
    }
    t.eq(["oriental/swordlance", "named/named_swordlance", "billhook", "greatsword"]
        .map(enabledWith), [true, true, true, false]);
});
