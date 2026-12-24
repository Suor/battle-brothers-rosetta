// Commonly used in mods or forgotten in translation
local def = ::Rosetta;
local rosetta = {
    mod = {id = def.ID, version = def.Version}
    author = "hackflow"
    lang = "ru"
}
local pairs = [
    {
        mode = "pattern"
        en = "<actor:str_tag> has hit <victim:str_tag>'s shield for <damage:int> damage"
        ru = "<actor> нанёс щиту <victim> <damage> урона"
    }
    {
        mode = "pattern"
        en = "Wiederganger <name:str>"
        ru = "Восставший <name>"
    }
    {
        mode = "pattern"
        en = "<actor:str_tag> heals <target:str_tag> for <hp:int> HP."
        ru = "<actor> лечит <target> на <hp:int> ОЗ."
    }
    {
        mode = "pattern"
        en = "<bonus:val_tag> Hitpoints"
        ru = "<bonus> к очкам здоровья"
    }
    {
        // text = "[color=" + this.Const.UI.Color.NegativeValue + "]-5%[/color] Max Fatigue"
        mode = "pattern"
        en = "<bonus:val_tag> Max Fatigue"
        ru = "<bonus> к выносливости"
    }
    {
        mode = "pattern"
        en = "<val:int_tag> Maximum Fatigue"
        ru = "<val> к выносливости"
    }
    {
        mode = "pattern"
        en = "<bonus:val_tag> Fatigue"
        ru = "<bonus> к выносливости"
    }
    {
        en = "Further mutations will cause a longer period of sickness"
        ru = "Последующие изменения вызовут более длительное недомогание"
    }
    {
        mode = "pattern"
        en = "<bonus:val_tag> Resolve"
        ru = "<bonus> к решимости"
    }
    {
        mode = "pattern"
        en = "<bonus:val_tag> Initiative"
        ru = "<bonus> к инициативе"
    }
    {
        mode = "pattern"
        en = "<bonus:val_tag> Melee Skill"
        ru = "<bonus> к навыку ближнего боя"
    }
    {
        mode = "pattern"
        en = "<bonus:val_tag> Ranged Skill"
        ru = "<bonus> к навыку дальнего боя"
    }
    {
        mode = "pattern"
        en = "<bonus:val_tag> Melee Defense"
        ru = "<bonus> к защите в ближнем бою"
    }
    {
        mode = "pattern"
        en = "<bonus:val_tag> Ranged Defense"
        ru = "<bonus> к защите в дальнем бою"
    }
    {
        mode = "pattern"
        en = "<bonus:val_tag> Melee and Ranged Skill"
        ru = "<bonus> к навыку ближнего и дальнего боя"
    }
    {
        mode = "pattern"
        en = "<bonus:val_tag> Melee and Ranged Defense"
        ru = "<bonus> к защите в ближнем и дальнем бою"
    }
    {
        // text = "[color=" + this.Const.UI.Color.NegativeValue + "]-1[/color] Vision"
        mode = "pattern"
        en = "<bonus:val_tag> Vision"
        ru = "<bonus> к обзору"
    }
    {
        mode = "pattern"
        en = "<val:int_tag> Durability"
        ru = "<val> к прочности"
    }
    {
        mode = "pattern"
        en = "<bonus:val_tag> Daily wage"
        ru = "<bonus> к плате в день"
    }
    {
        en = "Is always content with being in reserve"
        ru = "Не ухудшается настроение от пребывания в резерве"
    }
    {
        // text = "[color=" + this.Const.UI.Color.NegativeValue + "]-3[/color] Fatigue Recovery per turn"
        mode = "pattern"
        en = "<bonus:val_tag> Fatigue Recovery per turn"
        ru = "<bonus> к восстановлению выносливости за ход"
    }
    {
        // text = "[color=" + this.Const.UI.Color.NegativeValue + "]3[/color] Additional fatigue for each tile travelled"
        mode = "pattern"
        en = "Builds up <bonus:val_tag> more Fatigue for each tile travelled"
        ru = "Получает на <bonus> единицы усталости больше за каждую пройденную клетку"
    }
    {
        mode = "pattern"
        en = "Reduces the Resolve of any opponent engaged in melee by <val:val_tag>"
        ru = "Уменьшает решимость любого противника в ближнем бою на <val>"
    }
    {
        // text = "[color=" + this.Const.UI.Color.NegativeValue + "]Is empty and useless[/color]"
        mode = "pattern"
        en = "<open:tag>Is empty and useless<close:tag>"
        ru = "<open>Пуст и бесполезен<close>"
    }
    {
        // text = "[color=" + this.Const.UI.Color.NegativeValue + "]Must be reloaded before firing again[/color]"
        mode = "pattern"
        en = "<open:tag>Must be reloaded before firing again<close:tag>"
        ru = "<open>Необходима перезарядка перед следующим выстрелом<close>"
    }
    // Const.Strings.PerkName/PerkDescription.DevastatingStrikes, enemy-only perk, so untranslated
    {
        en = "Devastating Strikes"
        ru = "Сокрушительные удары"
    }
    {
        mode = "pattern"
        en = "All damage inflicted is increased by <bonus:val_tag> for any weapon used. What could stand before you now?"
        ru = "Весь наносимый урон увеличивается на <bonus> для любого оружия. Кто теперь устоит перед тобой?"
    }
    // Const.Strings.EngageEnemyNumbers, the русификатор glues them to a group's plural.
    // A mod gives its enemies' plurals ns = "+vanilla" and fgen = "железных стражей"
    {
        mode = "pattern"
        ns = "vanilla"
        en = "Несколько <name:str>"
        ru = "Несколько <name:fgen>"
    }
    {
        mode = "pattern"
        ns = "vanilla"
        en = "Немного <name:str>"
        ru = "Немного <name:fgen>"
    }
    {
        mode = "pattern"
        ns = "vanilla"
        en = "Много <name:str>"
        ru = "Много <name:fgen>"
    }
    {
        mode = "pattern"
        ns = "vanilla"
        en = "Очень много <name:str>"
        ru = "Очень много <name:fgen>"
    }
    {
        mode = "pattern"
        ns = "vanilla"
        en = "Орда <name:str>"
        ru = "Орда <name:fgen>"
    }
]
def.add(rosetta, pairs);
