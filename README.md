# Fishing Helper

Fishing Helper is a World of Warcraft addon designed to simplify the fishing experience for **World of Warcraft: Forever**, Classic Era, and TBC Classic. It allows you to manage your fishing outfit and lures, provides a single button for equipping gear and casting the fishing spell, and includes quality-of-life features like automatic volume enhancement and auto-loot toggling.

## Features

- **One-Button Fishing**: A single macro button handles everything. Press it to automatically equip your configured fishing gear, apply a lure if needed, and cast the Fishing spell.
- **Outfit Management**: Configure your fishing gear (Fishing Pole, Hat, Gloves, and Boots) via an intuitive graphical interface. Simply drag and drop items into the slots or select them from the popup menu (including items in your bags and gear you are currently wearing).
- **Equip Fishing Pole Toggle**: An optional **Equip Fishing Pole** checkbox (checked by default) lets you disable automatic pole swapping to prevent accidentally equipping your fishing pole.
- **Lure Management**: Assign a specific lure (including classic lures and WoW Forever's *"Secret" Bait*) to auto-apply whenever your currently equipped fishing pole lacks an active lure or its remaining time drops below your configured **Reapply Lure Under** threshold—even if the Pole slot is left empty or **Equip Fishing Pole** is unchecked. The UI displays your current stock of that lure.
- **Fishing Food Support (WoW Forever)**: Assign fishing food to automatically eat before casting when your Well Fed buff is missing, with a bag count overlay and an optional **Fishing Food Only** picker filter.
- **Fishing Skill Breakdown**: Displays a live **Current** vs. **Potential** skill table (Base, Gear, Food, Lure, and Total) in the top-right of the settings panel with a hover tooltip listing any unapplied bonuses.
- **Quality-of-Life Sound**: Automatically increases the game's Master and SFX volume while you are actively channeling the Fishing spell, making it easier to hear the bobber splash. The volume is restored to its original level when you stop casting.
- **Auto-Loot**: Automatically enables the game's Auto Loot feature when your fishing gear is equipped.
- **Restore Previous State**: A convenient "Stop Fishing" button will unequip your fishing outfit, restore your previously equipped gear, and revert your Auto Loot setting.
- **Compact and Advanced Settings** — The compact view keeps fishing actions, equipment, consumables, and skill in one place. Choose **Advanced** for the **Overview**, **Keybindings**, and **Options** tabs. Hover over a control to see what it does.
- **Keybindings** — Under **Advanced → Keybindings**, assign up to two keys each for Cast Fishing and Stop Fishing. Click a slot and press its new key, or press Esc to clear it. You can use modifiers, mouse buttons, and the scroll wheel. Hover over a slot to see its full binding. **WoW Keybindings** opens the game's binding settings.
- **Quick Toggle Macro & Window Controls** — Open Fishing Helper with `/fh`, the minimap button, the Addon Compartment entry, or **Options → AddOns → Fishing Helper**. Click or drag the window shortcut under **Advanced → Options** to add a toggle macro to your action bar. Press Esc to close the window.
- **World Map Fishing Level Display**: Displays the zone's minimum cast skill and never-miss skill (0% getaway chance) on the World Map. On the standard World Map, it renders as a draggable runic title bar above the map that also shows your current vs. maximum potential skill with your configured gear, lures, and food buffs; on Leatrix Maps' simple map frame, it fits inline in the compact header. Includes a rich tooltip with zone notes and a **Map Fishing Bar** toggle in the settings panel.

## Slash Commands

- `/fh` - Toggles the Fishing Helper configuration frame.

## Usage

1. Type `/fh` in chat or open **Options → AddOns → Fishing Helper** and click **Open Fishing Helper**.
2. Drag and drop your fishing pole, fishing hat, gloves, boots, and preferred lure into the corresponding slots on the frame. To clear a slot, right-click it.
3. Drag **Cast Fishing** onto your action bar or assign it a shortcut under **Advanced → Keybindings**. The macro updates its icon and tooltip to show which action it will perform next.
4. Click your action bar button (or press your keybind) to start fishing!
    - **First click**: Equips your configured fishing gear.
    - **Second click**: Applies the configured lure to your fishing pole (if the pole does not currently have a lure or enchant).
    - **Subsequent clicks**: Casts the Fishing spell.
    - To reel in with the same key, enable **Cast and Reel with One Key** under **Advanced → Keybindings** and **Enable Interact Key** in WoW's **Options → Controls**. Press your Cast Fishing key when the bobber splashes, then press it again to start the next cast. The bobber must be in view and within the game's interaction range.
5. When you are finished fishing, open the configuration frame (`/fh`) and click **Stop Fishing**. This will restore the gear you were wearing before you started fishing and revert your auto-loot preference.

## Installation

1. Download the latest release.
2. Extract the `FishingHelper` folder into your World of Warcraft AddOns directory (e.g. `World of Warcraft\_classic_beta_\Interface\AddOns\FishingHelper`).
3. Ensure the addon is enabled in the AddOn selection screen when logging in.
