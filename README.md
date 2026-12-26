# CraftWarn

CraftWarn helps you place crafting orders. It warns you when an item doesn't suit your spec or class, and reopens your last recipe when you come back.

![The options window of CraftWarn.](https://raw.githubusercontent.com/creed-us/CraftWarn/main/Media/craftwarn_options.png)

## Features

- Warns you on the order form if an item's primary stat doesn't suit your spec, its armor type doesn't suit your class, or your class can't use the weapon.
- Counts your embellished items: how many you would have equipped with the new one, and how many are in your bags.
- Reopens your last recipe with your reagents, commission and note.
- A button next to the search bar goes back to the last recipe at any time.
- Optionally confirms that the stat and armor type are suitable, or shows that an item has none.

Point at a warning to see what it means.

## How to Use

Type **/cwarn** or **/craftwarn**, or press **Esc** and go to **Options → AddOns → CraftWarn**.

The options window has a preview for your character. The gear in it has the size and position of the window, and the startup message.

## Installation

Install it with the CurseForge app or another addon manager, or download the [latest release](https://github.com/creed-us/CraftWarn/releases/latest) and extract it to your AddOns folder. No other addons are needed.

## FAQ

### Why wasn't my last recipe reopened?

CraftWarn opens the list instead if:

- you don't have the chosen reagents any more
- the item for a recraft is gone or has changed, or its order was placed
- the last thing you opened was an order that you had already placed
- you logged out or reloaded in between

You can also turn it off after going back or after placing an order.

### What does "Stat Proc" mean?

The item has no primary stat of its own, but an effect gives one. Many trinkets are like that. Read the tooltip to see if the effect suits your spec.

### Which weapons does CraftWarn warn about?

Weapons that your class can't use at all, and weapons with a primary stat that doesn't suit your spec. It doesn't know which of the usable weapon types is best for your spec.

## License

CraftWarn is released under the [MIT License](https://github.com/creed-us/CraftWarn/blob/main/LICENSE).
