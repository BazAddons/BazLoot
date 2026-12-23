-- SPDX-License-Identifier: MIT
local host = BazLoot

host:RegisterUserGuide(host.name, {
    title = "BazLoot",
    intro = "Animated popups for everything you loot: items, money, currencies, and what your group picks up. Plus faster looting, help with full bags, and sparkles on the herbs and ore around you.",
    pages = {
        {
            title = "Getting started",
            blocks = {
                { type = "lead", text = "BazLoot works the moment you log in. Loot something and a popup slides in." },
                { type = "list", items = {
                    "Type **/bl test**, or right-click the minimap button, to see sample popups of every quality.",
                    "Type **/bl unlock** and drag the anchor to where you want the popups. Right-click the anchor, or type **/bl lock**, when you are done.",
                    "Type **/bl**, or click the minimap button, to open settings.",
                } },
                { type = "h3", text = "The settings pages" },
                { type = "table", columns = { "Page", "What is on it" }, rows = {
                    { "General", "On and off, position, timing, combat and the mouse." },
                    { "Appearance", "Style, size, icon, text and the details line." },
                    { "Animation", "How popups arrive and leave, and effects by rarity." },
                    { "Filters", "Which items, money and currencies get a popup." },
                    { "Looting", "The loot window, instant loot, the pickup filter and quest rewards." },
                    { "Bags", "Gear upgrades, the cheapest junk mark and the swap prompt." },
                    { "World", "Sparkles on herbs, ore, quest objects and chests." },
                    { "Sound", "Sounds for the finds worth hearing about." },
                } },
                { type = "note", style = "tip", text = "Tick {setting:pinSamples} at the top of the General, Appearance or Animation page. The samples stay put while you change settings, so you see every change as you make it." },
            },
        },

        {
            title = "Using a popup",
            blocks = {
                { type = "table", columns = { "You do this", "It does this" }, rows = {
                    { "Hover", "Shows the item's tooltip, and the popup waits while your mouse is over it." },
                    { "Shift-click", "Links the item in chat." },
                    { "Ctrl-click", "Previews the item in the dressing room." },
                    { "Right-click", "Dismisses the popup." },
                } },
                { type = "paragraph", text = "Loot more of something that is already showing and its count goes up, with a little bump, instead of a new popup appearing." },
                { type = "h3", text = "Mouse settings" },
                { type = "table", columns = { "Setting", "What it does" }, rows = {
                    { "{setting:showTooltip}", "Turn off to hover without a tooltip." },
                    { "{setting:clickThrough}", "Popups ignore the mouse, so you can click the world behind them." },
                    { "{setting:clickToDismiss}", "A plain click closes it too. Right-click always does." },
                } },
                { type = "note", style = "warning", text = "With {setting:clickThrough} on, tooltips and right-click to dismiss stop working as well." },
            },
        },

        {
            title = "Where popups appear",
            blocks = {
                { type = "paragraph", text = "Popups stack in a column from an anchor. Untick {setting:locked} on the General page (or type **/bl unlock**) to show the anchor, then drag it anywhere. Right-click it to lock it again." },
                { type = "table", columns = { "Setting", "What it does" }, rows = {
                    { "{setting:growth}", "Whether the column grows upward or downward from the anchor." },
                    { "{setting:newestAt}", "Nearest the anchor pushes older popups along. Furthest from the anchor adds each new one to the end." },
                    { "{setting:maxToasts}", "How many fit in the column, from 1 to 12." },
                    { "{setting:overflow}", "Retire the oldest to make room, or have new popups wait for space." },
                    { "{setting:spacing}", "The space between one popup and the next." },
                } },
                { type = "paragraph", text = "{setting:resetPosition}, or **/bl reset**, moves the popups back to their default place on the left of the screen." },
            },
        },

        {
            title = "Timing and combat",
            blocks = {
                { type = "table", columns = { "Setting", "What it does" }, rows = {
                    { "{setting:duration}", "How long a popup stays, from 2 to 20 seconds." },
                    { "{setting:lingerRare}", "Rare items stay one second longer, epics three and legendaries five." },
                    { "{setting:pauseOnHover}", "A hovered popup waits for you." },
                    { "{setting:merge}", "More of the same adds to the count and restarts the timer." },
                } },
                { type = "h3", text = "Combat" },
                { type = "paragraph", text = "{setting:combatMode} decides what happens mid-fight:" },
                { type = "list", items = {
                    "**Show popups**: as normal.",
                    "**Hold until combat ends**: popups wait, combined where they can be, and appear when the fight is over.",
                    "**Skip them**: nothing shows during a fight.",
                } },
            },
        },

        {
            title = "Styles",
            blocks = {
                { type = "paragraph", text = "Pick a look with {setting:style} on the Appearance page. Changes apply to popups already on screen." },
                { type = "table", columns = { "Style", "Look" }, rows = {
                    { "BazSkin", "The game's action-button icon and type with a slim gold metal border. The default." },
                    { "Forever", "The same, in the metal window trim the game's own windows wear." },
                    { "Glass", "A soft gradient with a light top edge." },
                    { "Dark panel", "A flat dark panel." },
                    { "Quality ribbon", "A wash of the item's color fading to clear." },
                    { "Minimal (no background)", "Icon and text only." },
                } },
                { type = "h3", text = "Forever's frames" },
                { type = "paragraph", text = "With the Forever style, {setting:foreverFrame} picks the border. **Copper trim** fits any size, and {setting:trimSize} sets how thick it is (BazSkin uses that slider too). The other frames are the game's own loot alert art: the loot alert, your faction's banner, the Alliance or Horde banner, or the quest reward upgrade frame. Their height follows the popup's width." },
                { type = "h3", text = "Finishing touches" },
                { type = "list", items = {
                    "{setting:bgTint}: warm dark, black, slate, midnight blue, deep forest, wine, or the item's quality color.",
                    "{setting:bgOpacity}: how solid the background is.",
                    "{setting:edgeColor}: the item's quality color, gold, or none.",
                    "{setting:accentBar}, {setting:shadow} and {setting:showTimer}, a thin bar showing how long each popup has left.",
                } },
                { type = "note", style = "info", text = "Some of these only suit certain styles, so they are grayed out when they do not apply. Forever and BazSkin bring their own border and background color, for example." },
            },
        },

        {
            title = "Size, icon and text",
            blocks = {
                { type = "table", columns = { "Setting", "What it does" }, rows = {
                    { "{setting:scale}", "The size of the whole popup." },
                    { "{setting:width}", "How wide each popup is." },
                    { "{setting:iconSize}", "The popup's height follows the icon." },
                    { "{setting:iconSide}", "Icon on the left or the right." },
                    { "{setting:iconBorder}", "The loot frame in the item's quality, a thin quality line, or none." },
                    { "{setting:countStyle}", "Large beside the name, or on the icon like a bag slot." },
                } },
                { type = "h3", text = "Text" },
                { type = "paragraph", text = "Choose a {setting:fontFace}, a {setting:nameSize} and a {setting:detailSize}, plus an {setting:fontOutline} and a {setting:textShadow}. Fonts are checked against your game's language, and any letter a font cannot draw falls back to one that can." },
                { type = "h3", text = "The details line" },
                { type = "paragraph", text = "{setting:showDetail} adds a second line. Choose what goes on it:" },
                { type = "list", items = {
                    "{setting:showItemLevel} and {setting:showItemType}.",
                    "{setting:showBagCount}.",
                    "{setting:showSellValue}.",
                } },
                { type = "paragraph", text = "{setting:showTag} puts a small label in the corner, including how you won a roll. {setting:showOwner} shows the group member who got it, on the details line or before the item name. {setting:colorCurrency} does what it says." },
            },
        },

        {
            title = "Animation",
            blocks = {
                { type = "table", columns = { "Setting", "Choices" }, rows = {
                    { "{setting:enterStyle}", "Slide in from the nearer edge, the left or the right; rise into place; drop and bounce; pop; zoom in; fade; or appear instantly." },
                    { "{setting:motion}", "How slides and rises settle: smooth, springy, elastic or bouncy." },
                    { "{setting:exitStyle}", "Fade, slide away, shrink, float up, or vanish." },
                    { "{setting:animSpeed}", "Faster or slower, from 50% to 200%." },
                } },
                { type = "paragraph", text = "{setting:iconPop} gives the icon its own little entrance, and {setting:mergeBump} nudges a popup when more of the same arrives." },
                { type = "h3", text = "Effects by rarity" },
                { type = "paragraph", text = "Each effect has its own lowest quality, so only the finds that deserve it get the fanfare." },
                { type = "list", items = {
                    "{setting:glowQuality}: a pulsing glow.",
                    "{setting:sheenQuality}, with {setting:sheenRepeat} to keep it going.",
                    "{setting:sparkleQuality} around the popup.",
                    "{setting:entranceFlash}, with {setting:flashQuality} setting which qualities get it.",
                    "{setting:moneyEffects}, off unless you want coins to shine too.",
                } },
                { type = "note", style = "tip", text = "With samples pinned on screen, changing an entrance or motion setting replays their arrival for you. {setting:replaySamples}, or **/bl replay**, plays it again any time." },
            },
        },

        {
            title = "Filters",
            blocks = {
                { type = "paragraph", text = "Filters choose what gets a popup. They never change what you loot." },
                { type = "h3", text = "Your items" },
                { type = "list", items = {
                    "{setting:showItems}, with a {setting:minQuality}.",
                    "{setting:alwaysQuest}, whatever their quality.",
                    "{setting:showReceived}: items handed to you rather than looted.",
                    "{setting:showCreated}.",
                } },
                { type = "paragraph", text = "{setting:ignoreList} and {setting:alwaysList} take item names or IDs separated by commas. {setting:alwaysList} gets past the quality filter." },
                { type = "note", style = "tip", text = "Part of a name is enough. Put \"potion\" in {setting:ignoreList} and every potion stays quiet." },
                { type = "h3", text = "Group, money and currencies" },
                { type = "table", columns = { "Section", "Settings" }, rows = {
                    { "Group loot", "{setting:showGroup}, with its own {setting:groupQuality} (Uncommon to start)." },
                    { "Money", "{setting:showMoney}, the {setting:moneyMin}, and which kinds count: {setting:moneyFromVendor}, {setting:moneyFromMail}, {setting:moneyFromQuest} and {setting:moneyFromTrade}. {setting:showMoneySpent} adds purchases, repairs and flights with a gray icon." },
                    { "Currencies", "{setting:showCurrency}, with a {setting:currencyQuality}, and {setting:showCurrencyTotal} on the details line." },
                } },
            },
        },

        {
            title = "The loot window",
            blocks = {
                { type = "paragraph", text = "The {setting:lootWindow} setting on the Looting page decides when the game's loot window shows." },
                { type = "table", columns = { "Choice", "What happens" }, rows = {
                    { "Show it as normal", "The game's usual loot window." },
                    { "Hide it when auto-looting", "No window flashing open while the game loots for you. Looting by hand still opens it." },
                    { "Hide it and pick up everything", "Every corpse, chest and node is looted for you with no window at all, so the popups are all you see. The default." },
                } },
                { type = "paragraph", text = "{setting:instantLoot}, on by default, takes the loot the moment the game has it ready, instead of waiting for the window. A corpse empties as soon as you click it." },
                { type = "note", style = "info", text = "With **Hide it and pick up everything**, full bags can trigger a swap without opening the game window. To pick up a remaining item by hand, choose **Show it as normal** and loot again." },
            },
        },

        {
            title = "The pickup filter",
            blocks = {
                { type = "paragraph", text = "Tick {setting:pickupFilter} on the Looting page and BazLoot takes only what you want. The rest stays on the corpse. Money and currency are always taken." },
                { type = "h3", text = "When to filter" },
                { type = "paragraph", text = "{setting:pickupWhen} picks when the filter steps in:" },
                { type = "table", columns = { "Choice", "What it does" }, rows = {
                    { "Only when my bags are full", "Everything is taken while you have room. Once your bags are full, anything worth more than your cheapest junk gets the swap prompt, and only what is not worth a swap is left behind. The default." },
                    { "Always, by the rules below", "Your rules decide, every time." },
                } },
                { type = "h3", text = "The rules" },
                { type = "list", items = {
                    "{setting:pickupQuality}.",
                    "{setting:pickupGray}: take them all, take those worth enough ({setting:pickupGrayValue}), or leave them.",
                    "{setting:pickupQuest} and {setting:pickupTradeGoods}.",
                    "{setting:pickupAlways} and {setting:pickupNever} lists: item names or IDs, separated by commas. {setting:pickupNever} beats every other rule, and applies in both modes.",
                } },
                { type = "h3", text = "Knowing what was left" },
                { type = "paragraph", text = "{setting:pickupFloat} floats a small word up when something is left behind. {setting:pickupReport} names each item and why. When the game window is allowed, {setting:pickupLeftover} lets you review filtered items there." },
                { type = "paragraph", text = "With a corpse open, {setting:pickupExplain} (or **/bl pickup**) prints what the filter takes and leaves, and why." },
                { type = "note", style = "warning", text = "While the filter is on, BazLoot does the auto-looting, so the game's own Auto Loot setting is switched off. It comes back when you turn the filter off. Hold **Shift** as you loot to take everything anyway." },
            },
        },

        {
            title = "Quest rewards",
            blocks = {
                { type = "paragraph", text = "When a quest lets you choose a reward, the choice that sells to a vendor for the most gets a gold coin in its corner. Hover it and the tooltip says what it sells for." },
                { type = "paragraph", text = "It is handy when none of the choices is an upgrade and you will just sell it. The coin shows when handing in, in the quest log and on the map." },
                { type = "note", style = "info", text = "The coin is left off when every choice sells for the same. Turn it off with {setting:questRewardMarker} on the Looting page." },
            },
        },

        {
            title = "Bag indicators",
            blocks = {
                { type = "paragraph", text = "Turn on {setting:upgradeArrows} to mark usable gear with a higher item level in Blizzard bags or BazBags. Hover over the green arrow’s item to compare item levels. Check the stats before equipping it." },
                { type = "paragraph", text = "When your bags fill up, BazLoot marks your cheapest junk: the gray item whose whole stack sells for the least. Delete or sell that one first." },
                { type = "paragraph", text = "The mark shows in the game's bags and in Baganator, and the item's tooltip says how little it is worth." },
                { type = "table", columns = { "Setting", "What it does" }, rows = {
                    { "{setting:junkStyle}", "Icon and red glow, icon only, or red glow only." },
                    { "{setting:junkIcon}", "A red X, a skull, a copper coin or a bin." },
                    { "{setting:junkIconSize}", "How big the icon is." },
                    { "{setting:junkPulse}", "Makes the glow throb gently." },
                    { "{setting:junkWhenFree}", "0 marks it all the time. Otherwise the mark appears once you are down to that many free slots." },
                    { "{setting:junkTooltip}", "Adds the line to the item's tooltip." },
                } },
                { type = "note", style = "tip", text = "Type **/bl junk**, or click {setting:junkReport}, to have it named in chat. In Baganator, the icon's corner is set in Baganator's own Icon Corners settings." },
            },
        },

        {
            title = "Full bags: swap junk for loot",
            blocks = {
                { type = "paragraph", text = "When your bags are full and a corpse holds something worth more than your cheapest junk, a copper prompt offers the trade." },
                { type = "list", items = {
                    "Click the prompt, or press the key you bind to it, and the junk is deleted and the loot taken.",
                    "Right-click the prompt to keep the junk.",
                } },
                { type = "paragraph", text = "Set the key under Key Bindings > AddOns > BazLoot, as **Swap junk for loot (bags full)**." },
                { type = "paragraph", text = "Quest items, things on your {setting:pickupAlways} list, and gear with no vendor price always count as worth more than any junk." },
                { type = "table", columns = { "Setting", "What it does" }, rows = {
                    { "{setting:swapEnabled}", "The prompt itself. On by default." },
                    { "{setting:swapConfirm}", "Junk worth at least this much gets a second yes or no first. 0 never asks." },
                    { "{setting:swapSound}", "So you notice it." },
                    { "{setting:swapReport}", "A line in chat for every swap." },
                } },
                { type = "note", style = "info", text = "The game only lets an addon delete an item during your own click or key press, so a swap never happens without you. Only gray items are ever deleted." },
            },
        },

        {
            title = "Sparkles in the world",
            blocks = {
                { type = "paragraph", text = "{setting:worldSparkles}, on the World page, makes herbs, ore veins, quest objects and chests sparkle as you walk up to them, each in its own color." },
                { type = "list", items = {
                    "The sparkle is dim while the object is out of reach.",
                    "It flares when you can gather it.",
                    "It turns gray when your skill is too low.",
                } },
                { type = "paragraph", text = "The game only points addons at one object at a time: the nearest thing your Interact key would use, within about 15 yards. So the closest node lights up, and the next takes over as you move. Sparkles pause during combat." },
                { type = "h3", text = "What sparkles" },
                { type = "table", columns = { "Kind", "Starts", "Color" }, rows = {
                    { "{setting:sparkleOre}", "On", "Copper" },
                    { "{setting:sparkleHerbs}", "On", "Green" },
                    { "{setting:sparkleQuest}", "On", "Gold" },
                    { "{setting:sparkleChests}", "On", "Teal" },
                    { "{setting:sparkleCorpses}", "Off", "White" },
                } },
                { type = "paragraph", text = "**Sparkle look** sets the glint size, number of glints, spread, brightness, twinkle speed, height and a soft glow behind them. **Sparkle states** turns the dim, flare and gray states on or off." },
                { type = "h3", text = "The Interact key" },
                { type = "paragraph", text = "Sparkles rely on the game's Interact key. {setting:sparkleManageCVars} turns it and its helpers on for you, and puts your old values back if you turn sparkles off. A line on the World page says whether the key is on right now." },
                { type = "paragraph", text = "{setting:sparkleHideIcon} removes the icon the game floats over the nearest object, so only the sparkle shows. It also hides that icon on enemy and friendly nameplates, and takes effect after a /reload." },
                { type = "note", style = "tip", text = "Click {setting:previewSparkles}, or type **/bl sparkles**, to see every color and state in the middle of the screen." },
            },
        },

        {
            title = "Sound",
            blocks = {
                { type = "paragraph", text = "Sounds play for the finds worth hearing about. Tick {setting:sound}, then pick the rest." },
                { type = "table", columns = { "Setting", "What it does" }, rows = {
                    { "{setting:soundQuality}", "This quality or better. Epic to start." },
                    { "{setting:soundRare}", "The sound they play." },
                    { "{setting:soundLegendary}", "Legendaries get their own." },
                    { "{setting:soundMoney}", "None to start." },
                    { "{setting:soundCurrency}", "None to start." },
                    { "{setting:soundChannel}", "Which of the game's volume sliders controls them: master, effects, dialog or ambience." },
                } },
                { type = "paragraph", text = "Sounds added by other addons through LibSharedMedia appear in every list. {setting:testSound} lets you hear your choice." },
            },
        },

        {
            title = "Settings and launcher",
            blocks = {
                { type = "paragraph", text = "Open settings with **/bl**, from the minimap button, or from Options > AddOns > BazLoot." },
                { type = "h3", text = "The minimap button" },
                { type = "list", items = {
                    "Click it to open settings.",
                    "Right-click it for sample popups.",
                    "Drag it to move it around the minimap.",
                } },
                { type = "paragraph", text = "{setting:launcherMode} on the General page chooses where that button lives: **Minimap button**, **Addon compartment menu**, or **Off**. Slash commands always work." },
                { type = "h3", text = "On, off and start over" },
                { type = "paragraph", text = "Untick {setting:enabled} to stop every popup. Your settings are kept, and looting, the bag help and sparkles each have their own switches." },
                { type = "paragraph", text = "{setting:resetAll}, at the bottom of the General page, puts every setting back to its default after asking. Your launcher choice is kept." },
            },
        },

        {
            title = "Slash commands",
            blocks = {
                { type = "paragraph", text = "**/bl** and **/bazloot** are the same, and both take every command below." },
                { type = "table", columns = { "Command", "What it does" }, rows = {
                    { "/bl", "Opens settings." },
                    { "/bl test", "Sample popups of every quality. /bl test epic or /bl test legendary shows just one." },
                    { "/bl pin", "Keeps sample popups on screen until you type it again." },
                    { "/bl replay", "Plays the sample popups' entrance again." },
                    { "/bl unlock", "Shows the anchor so you can move the popups." },
                    { "/bl lock", "Hides the anchor." },
                    { "/bl reset", "Moves the popups back to their default place." },
                    { "/bl clear", "Dismisses every popup." },
                    { "/bl pickup", "With a corpse open, says what the pickup filter takes and leaves, and why." },
                    { "/bl junk", "Names the cheapest junk in your bags." },
                    { "/bl sparkles", "Previews the world sparkles. /bl sparkles debug says what the game is pointing at right now." },
                    { "/bl errors", "Shows error reports you can copy and send in." },
                } },
            },
        },
    },
})
