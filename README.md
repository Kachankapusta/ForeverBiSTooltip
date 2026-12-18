# Forever BiS Tooltip

Browse best-in-slot gear, enchants, and gems for **World of Warcraft: Forever**. Compare alternatives, check item sources, and build a shopping list for the materials you still need.

## Features

- **Gear browser.** Filter recommendations by class, specialization, and phase. Browse Pre-Raid, T1, and other phases as WowTBC adds them. Realistic is available when WowTBC provides a variant for the selected specialization and phase. Resize the window to fit more alternatives in each row.
- **BiS ranks in item tooltips.** Compare ranks for all available phases and Realistic lists in a compact table grouped by class and specialization, with icons and an equipped or in-bags status when applicable. Recommendations appear in a separate tooltip below the item tooltip by default, with an option to display them inline. Show all ranks or limit the display to Top 1, Top 3, or Top 5. You can also filter to the selected specialization or show recommendations only while holding Ctrl.
- **Enchants and gems.** See effects, crafting materials, and quest exchange requirements when available.
- **Per-character Shopping List.** Check owned and required quantities using bag and bank counts, including bound materials and gold needed for exchanges. Use the plus and minus buttons to change how many sets you need. Hover over an item or spell link to see its game tooltip at the cursor.
- **Optional Auctionator integration.** Sync missing materials that can be bought at the auction house to the **Forever BiS Shopping** list in Auctionator.

## Getting started

Download the latest addon from [CurseForge](https://www.curseforge.com/wow/addons/forever-bis-tooltip) or [GitHub Releases](https://github.com/Kachankapusta/ForeverBiSTooltip/releases/latest/download/ForeverBiSTooltip.zip).

Extract the ZIP so that the `ForeverBiSTooltip` folder is inside `Interface/AddOns`. Toggle the gear browser with `/fbt`, `/bistooltip`, or a left-click on the cabbage minimap button.

## Controls

| Where | Action | Result |
| --- | --- | --- |
| Enchant or gem in the gear browser | Left-click | Add one set of materials when available |
| Enchant or gem in the gear browser | Right-click | Remove one set from the Shopping List |
| Enchant or gem in the gear browser | Shift + left-click | Inspect the enchant, recipe, or item |
| **Shopping** in the gear browser or cabbage tab at the auction house | Left-click | Open or close the Shopping List |
| **Shopping** in the gear browser | Right-click | Restore the default size and dock the Shopping List to the gear browser |
| Cabbage minimap button | Right-click | Open or close the same Shopping List, even when the gear browser is closed |
| Cabbage minimap button | Shift + left-click | Open addon settings |

When opened from the gear browser or minimap, drag the Shopping List by its title bar to position it separately or use its bottom-right corner to resize it.

Open settings with the gear icon in the browser or under **Options → AddOns → Forever BiS Tooltip**. Choose whether the Shopping List opens automatically when you add an enchant or gem, closes with the gear browser, or shows only missing reagents. You can also reset the gear browser and Shopping List layouts from settings.

## Versioning

Addon releases use three numbers, for example `0.1.8`. They represent the major version, the release series, and code fixes. Updates that only change BiS data add a fourth number, starting at `01` for each addon release. For example, `0.1.8.02` is the second data-only update for `0.1.8`.

## Credits

Recommendations come from [WowTBC.gg](https://wowtbc.gg/warcraftforever/bis-list/). The gear window shows the date of the bundled data.

Inspired by Hellixoid's [BiS-Tooltip](https://www.curseforge.com/wow/addons/bis-tooltip).

## License

The original addon code is available under the [MIT License](LICENSE). The bundled recommendations are third-party data from WowTBC.gg.
