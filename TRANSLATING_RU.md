# Translating to Russian

Russian specifics of [TRANSLATING.md](TRANSLATING.md).

## Game translation

The game's translation is the русификатор's `data_014.dat`, the English original is `data_001.dat`: unpack both and look up any term before translating it. Grep the English term in `data_001`'s `scripts/` and `ui/`, then open the same file in `data_014` to see how it was translated.

Never glue endings like `ход(а,ов)`, even though data_014 does: use `plural`.

## Glossary (confirmed EN → RU)

| English          | Russian            | Notes |
|------------------|--------------------|-------|
| Fatigue          | выносливость       | As a stat, capacity or cost: «стоит X выносливости», «восстанавливает выносливость». |
| Fatigue (built up) | усталость        | What accumulates: «накапливает усталость», «меньше усталости от атак». data_014: «общее количество усталости, которую персонаж может накапливать (или выносливости, которую персонаж может потратить)». |
| Max Fatigue      | выносливость       | As a bonus or penalty, without «максимальная»: bonuses always go to the maximum («+1 к выносливости», «штраф к выносливости»). |
| Max Fatigue (in a calculation) | максимальная выносливость | «15% максимальной выносливости» |
| Hitpoints / HP   | ОЗ                 | The abbreviation, as in the game UI — NOT `здоровье`/`здоровья` in stat lines (e.g. `+5 ОЗ`). |
| Perk             | навык              | |
| Perk tree        | дерево навыков     | |
| Background       | предыстория        | A brother's background, as the game's tooltip «Предыстория: Летописец». |
| Origin           | происхождение      | The company's starting scenario («Выбор происхождения»); also noble/lowborn birth in flavor text. |
| Crowns           | кроны              | The currency: «50 крон», NOT монет/монеты. |
| Gilder           | Златоликий         | The southern god. |
| Polearm / Bow / Crossbow Mastery | Мастер древкового оружия / лука / арбалета | |
| Dazed            | Выбит дух          | NOT одурманенный/дезориентированный. |
| Melee / Ranged defense | защита в ближнем / дальнем бою | The preposition is required: NOT «защита ближнего боя». |
| Head armor / body armor | шлем / доспех, броня | Together «броня и шлем», as in Nimble, Battle Forged, Brawny; a bonus «+N к прочности шлема и доспеха». NOT «броня головы и тела». |

## Morale states

Use the exact names from `data_014/scripts/config/character.nut` (`MoraleStateName`):

| English   | Russian        |
|-----------|----------------|
| Fleeing   | Отступает      |
| Breaking  | Сломлен        |
| Wavering  | Нерешителен    |
| Steady    | Уравновешен    |
| Confident | Решителен      |
| Bold      | Непоколебим    |

As an adjective: «нерешительный боевой дух», «сломленный боевой дух», «решительный боевой дух», «уравновешенный боевой дух».
NOT: wavering ≠ «колебание», breaking ≠ «паника», confident ≠ «уверенный», steady ≠ «стойкий».

## Beasts

The game's names where it has them, Legends' from its Russian translation
(`3rdparty/legends_ru/`, its `README.md`).

| English                       | Russian                                   |
|-------------------------------|-------------------------------------------|
| Unhold                        | тролль                                    |
| Schrat                        | леший                                     |
| Direwolf                      | лютоволк                                  |
| Webknecht                     | сетеплёт                                  |
| Nachzehrer / Ghoul            | нахцерер                                  |
| Lindwurm                      | линдвурм                                  |
| Hyena                         | гиена                                     |
| Redback Spider                | Красный паук                              |
| Rock Unhold                   | Каменный тролль                           |
| Skin Ghoul                    | Бледный упырь                             |
| White Direwolf                | Белый лютоволк                            |
| White Wolf                    | белый волк                                |
| Stollwurm                     | Штолльвурм                                |
| Heartwood / Greenwood Schrat  | Могучий леший                             |
| Heartwood / Greenwood Sapling | Могучий отросток                          |
| Basilisk                      | Василиск                                  |
| Basilisk Sentry               | Василиск-страж                            |
| Basilisk Drone                | Василиск-трутень                          |
| Bear                          | Медведь                                   |
| Enraged Hyena                 | Бешеная гиена                             |

## Quotes

Single quotes, as data_014 does: `умения 'Стена щитов'`, `утратил черту 'Пьяница'`. NOT «ёлочки» or double quotes.
A name standing alone (a list item, a label) takes no quotes: `Кузнечное мастерство (Лекарь):`.

## Characters the font lacks

The game's Russian font has no `№`, minus `−`, arrows, `≤`/`≥` or accented Latin: they show as a box, `rosetta -c`
flags them. A number goes bare: `Заметка исследователя 1909`; a minus is the hyphen `-`.

## Event / combat log style

Check `data_014` for tense and color markup before translating log strings. Russian log messages may use **present tense** where English uses past ("has destroyed" → уничтожает), and may **color-format nouns** (e.g. `[color=#333333]щит[/color]`).
