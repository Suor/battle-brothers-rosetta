// mode: menu
// mods: mod_rosetta@dev stdlib@dev mod_reforged[default]==0.10.0
// langs: ru

// MSU gets a weapon's types from its categories, looking for English words there
local types = ::Const.Items.WeaponType;
local function weapon(_name) {
    return ::new("scripts/items/weapons/" + _name);
}

test("types of a weapon are found in its Russian categories", function (t) {
    t.eq(weapon("arming_sword").m.WeaponType, types.Sword);
    t.eq(weapon("named/named_warscythe").m.WeaponType, types.Polearm);
    t.eq(weapon("oriental/swordlance").m.WeaponType, types.Polearm);
    t.eq(weapon("greenskins/goblin_notched_blade").m.WeaponType, types.Sword | types.Dagger);
    t.eq(weapon("goedendag").m.WeaponType, types.Spear | types.Mace);
    t.eq(weapon("barbarians/axehammer").m.WeaponType, types.Hammer | types.Axe);
    t.eq(weapon("javelin").m.WeaponType, types.Throwing);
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
