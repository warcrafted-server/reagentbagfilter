# ReagentBagFilter

Choose which profession materials your reagent bag keeps: mining, skinning, cloth, herbs and more, right from the bag menu.

Addon exclusive to **WoW Forever**. Author: WarCrafted. [Versión en español](README.md)

## Requirements

WoW Forever (interface 16001) and an equipped reagent bag. No other addon is needed.

## Installation

Get it from CurseForge, or copy the `ReagentBagFilter` folder from the latest [release](https://github.com/warcrafted-server/reagentbagfilter/releases) into `World of Warcraft/_forever_/Interface/AddOns/`.

## Usage

1. Open your reagent bag and click its portrait (top left of the bag).
2. Under **Materials to keep**, uncheck what you do not want in it. Unchecked materials move to your other bags, and checked ones move into the reagent bag.

After installing, every material is checked and **nothing moves** until you change something or press **Sort now**.

The same menu opens from the minimap button. All settings are under `Esc → Options → AddOns → ReagentBagFilter`:

- **General:** enable the filter, bring materials from your other bags, keep Clean Up Bags away from the reagent bag, minimap button and new version notice.
- **Materials:** one checkbox per material type.

Under **Exceptions** (in the bag menu, or **Open list** in the options) go the items to always or never keep. It is a window that stays open with your bags: drag an item onto the square, or click the square and Shift-click items in your bags. Exceptions win over the material type.

`/rbf`, `/rbf sort` and `/rbf toggle` are shortcuts. Filter settings are saved per character.

## Limits

- The game decides where loot lands; the addon moves it right after.
- Nothing moves in combat: it happens when the fight ends.
- With no free room, it stops and leaves things as they are.

## Languages

enUS, enGB, esES, esMX, deDE, frFR, itIT, ptBR, ruRU, koKR, zhCN and zhTW. Translations other than English and Spanish are AI-made and have not been reviewed by native speakers; if you spot a mistake, please open an issue.

## Changes

See the [CHANGELOG](CHANGELOG.md).

## License

WNCL-1.0 (WarCrafted Non-Commercial License), held by WarCrafted. You may use, study, modify and share it for non-commercial purposes, keeping the credits and the license; you may not sell it or charge for it. See [LICENSE](LICENSE).
