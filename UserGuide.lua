-- SPDX-License-Identifier: GPL-2.0-or-later
local host = BazLoot

host:RegisterUserGuide(host.name, {
    title = "BazLoot",
    intro = "Animated popups for the loot you find: items, money and currencies, plus what your group picks up. BazLoot replaces BazLootNotifier.",
    pages = {
        { title = "Getting started", blocks = {
            { type = "list", items = {
                "Type /bl test, or right-click the minimap button, to see sample popups of every quality.",
                "Type /bl unlock and drag the anchor to where you want the popups. Right-click the anchor to lock it again.",
                "Open settings with /bl. General, Appearance, Animation, Filters and Sound each have their own tab.",
            } },
        } },
        { title = "Using a popup", blocks = {
            { type = "list", items = {
                "Hover a popup to see the item's tooltip. The popup waits while your mouse is over it.",
                "Shift-click links the item in chat. Ctrl-click previews it in the dressing room.",
                "Right-click dismisses a popup.",
                "Loot more of something that is already showing and its count goes up instead of a new popup appearing.",
            } },
        } },
        { title = "Looks and motion", blocks = {
            { type = "paragraph", text = "Choose a style in Appearance: Glass, the Baz Suite panel, a Quality ribbon, or Minimal with no background. Width, icon size, scale, border, fonts and every line of detail can be adjusted, and changes apply to popups already on screen." },
            { type = "paragraph", text = "Animation sets how popups arrive (slide, rise, drop, pop, zoom or fade), how they settle (smooth, springy, elastic or bouncy) and how they leave. Effects by rarity decide which finds earn a glow, a sweeping shine, sparkles or a flash." },
        } },
        { title = "Filters", blocks = {
            { type = "paragraph", text = "Filters choose what gets a popup; they never change what you loot. Set a lowest quality for your own items and for your group's separately, and decide which kinds of money count - vendor sales, mail, quest rewards, trades, or spending too." },
            { type = "note", text = "Never show and Always show accept item names or IDs separated by commas. Part of a name is enough, so \"potion\" matches every potion." },
        } },
        { title = "Blizzard's loot window", blocks = {
            { type = "paragraph", text = "General has a Loot window setting. Hide it when auto-looting stops the window flashing open while the game loots for you; looting by hand still opens it. Hide it and pick up everything loots for you with no window at all, so BazLoot's popups are all you see." },
            { type = "note", text = "If anything cannot be picked up - your bags are full, an item is waiting on a group roll, or it needs a confirmation - the window opens so you can deal with it." },
        } },
        { title = "Instant loot and the pickup filter", blocks = {
            { type = "paragraph", text = "Instant loot (on the Looting tab) takes loot the moment the game has it ready, so a corpse empties as soon as you click it." },
            { type = "paragraph", text = "By default the pickup filter only steps in when your bags are full: while there is room everything is taken, because leaving loot with empty bag space is leaving money on the ground. With full bags, anything worth more than your cheapest junk gets the swap prompt, and only what is not worth a swap is left behind - you see \"Filtered\" above your head and a line in chat saying what and why." },
            { type = "paragraph", text = "Set When to filter to Always to filter by rules instead. Pick the lowest quality worth taking, what to do with gray items, and whether quest items and crafting materials are always taken. Always take and Never take lists accept names or IDs. Whatever fails stays on the corpse, or is shown in the loot window if you prefer. Money and currency are always taken." },
            { type = "note", text = "While the filter is on, BazLoot does the auto-looting, so the game's own Auto Loot setting is switched off and comes back when you turn the filter off. Hold Shift as you loot to take everything anyway. With a corpse open, /bl pickup explains each decision." },
        } },
        { title = "Quest rewards", blocks = {
            { type = "paragraph", text = "When a quest lets you choose a reward, the choice that sells to a vendor for the most gets a gold coin in its corner - handy when none of them is an upgrade and you will just sell it. Hover it and the tooltip says what it sells for. It shows when handing in, in the quest log and on the map." },
            { type = "note", text = "The coin is left off when every choice sells for the same. Turn it off on the Looting tab." },
        } },
        { title = "Full bags", blocks = {
            { type = "paragraph", text = "When your bags fill up, BazLoot marks the cheapest piece of junk - the gray item whose whole stack sells for the least - with a red X and a red glow. Delete or sell that one first. It works in Blizzard's bags and in Baganator, and the item's tooltip says how little it is worth." },
            { type = "note", text = "The Bags tab can show the mark only once you are down to a few free slots, change the icon, or turn the glow off. Type /bl junk to have it named in chat. In Baganator, the icon's corner can be changed in Baganator's own Icon Corners settings." },
            { type = "paragraph", text = "When your bags are full and a corpse holds something worth more than that junk, a copper prompt offers the swap. Click it, or press the key you bind under Key Bindings > AddOns > BazLoot, and the junk is deleted and the loot taken. Right-click keeps the junk. Quest items, things on your Always take list, and gear with no vendor price always count as worth more." },
            { type = "note", text = "The game only allows an addon to delete an item during your own click or key press, so the swap never happens without you. Only gray items are ever deleted." },
        } },
        { title = "Sparkles in the world", blocks = {
            { type = "paragraph", text = "The World tab makes herbs, ore veins, quest objects and chests sparkle as you walk up to them, each in its own color. The sparkle is dim while the object is out of reach, flares when you can gather it, and turns grey when your skill is too low." },
            { type = "paragraph", text = "The game only tells addons about one object at a time: the nearest thing your Interact key would use, within about 15 yards. So the closest node lights up, and the next one takes over as you move. Sparkles pause during combat." },
            { type = "note", text = "Sparkles rely on the game's Interact key. BazLoot switches it and the settings it needs on for you, and puts your old values back if you turn sparkles off. Type /bl sparkles to preview every color." },
        } },
        { title = "Commands", blocks = {
            { type = "list", items = {
                "/bl - open settings",
                "/bl test - sample popups (/bl test epic, /bl test legendary for one)",
                "/bl unlock, /bl lock - show or hide the anchor",
                "/bl reset - move the popups back to the default place",
                "/bl clear - dismiss every popup",
                "/bl sparkles - preview the world sparkles",
                "/bl junk - name the cheapest junk in your bags",
                "/bl pickup - explain what the pickup filter takes from the open loot",
            } },
        } },
    },
})
