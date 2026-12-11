<p align="center"><img src=".github/icon.png" width="128" alt="VeinKeeper icon"></p>

# VeinKeeper

A lightweight World of Warcraft: Forever addon that remembers every ore vein, herb and fishing pool you find and shows it on your world map and minimap, with respawn timers.

<p align="center"><img src=".previews/world-map.png" width="560" alt="Saved veins on the world map, with a spot's tooltip"></p>

## Install

**WowUp:** on your WoW Forever installation, choose *Get Addons > Install from URL* and paste `https://github.com/Phiir42/VeinKeeper`. WowUp keeps it updated from then on.

**By hand:** download `VeinKeeper-<version>-forever.zip` from [Releases](https://github.com/Phiir42/VeinKeeper/releases) and extract it into `World of Warcraft\_forever_\Interface\AddOns`.

**Latest development build:** every push to `main` builds the addon zip (the *Package* workflow). Open the latest run under *Actions > Package* and download the `VeinKeeper-<version>-<commit>-forever` artifact; it unzips to a `VeinKeeper` folder for `Interface\AddOns`. Artifacts are kept 30 days and need a GitHub login to download.

## Features

**Recording**
- Saves a spot when you finish mining a node. Works in any client language. Shared spawn points (Tin/Silver, Mithril/Truesilver) merge into one spot, re-hitting a multi-tap vein counts as one visit, and the position is averaged over your first visits.
- With Find Minerals on, hovering a vein's yellow dot on the minimap saves it too, to within a few yards. It gets a blue ring until you mine it. Hovering a known spot's dot marks it as up. Since WoW Forever's 12 November 2026 client the game hides those dot names from addons, so only the last part still works: a hovered dot on a saved spot marks it as up, and new veins are saved when you mine them.

**Pins**
- The game's own ore icon for each node, cut round. Season of Discovery quest nodes use VeinKeeper's drawn icons; `/vk icons` uses the drawn set everywhere.
- The ring shows freshness: red when just mined, yellow when soon, green when likely back, blue when seen but never mined.
- World map pins also appear on neighbouring zones and continent maps. Hover for ores seen, time since mined, fastest respawn seen, visits and distance. Click for a waypoint (TomTom if installed); shift + right-click forgets the spot.
- On the minimap, the nearest far spots sit on the rim with their distance, limited to spots likely back within 500 yd by default.
- Pass alert: a chat line and a sound when you come within 100 yd of a spot likely back, with its distance and direction ("likely back nearby: Mithril Deposit, 85 yd north-east."), so you can turn off for it while you're out for something else. Only spots you've mined or seen, that you can mine and that pass the ore filter; stops of a farm route are left to the route. Distance, sound or off in the settings window, or `/vk alert [yards]` and `/vk sound`.
- With Find Minerals on, spots in view become hollow rings so the game's yellow dot shows inside when the vein is up.
- Spots above your Mining skill are dimmed.

**Tools**
- `/vk route`, or a key under Key Bindings > AddOns: a farm route, a short loop through every spot in your zone you can mine, drawn on the world map. The waypoint moves on when you mine a stop, reach one that isn't back yet, or walk past one that was empty; veins you find on the way join the loop. Works with the ore filter.
- `/vk next`, or a key under Key Bindings > AddOns: a waypoint to the nearest spot likely back. Ask again at an empty spot and it skips it.
- Where to farm: `/vk zones [ore]` ranks the zones you have spots in by what a farm loop through them would give: spots you can mine, lap time (riding, plus a few seconds a stop), veins an hour from each spot's respawn, and ore an hour from your yield counts. For comparing zones, not a promise: it knows nothing of hills or other miners.
- Ore filter: show just one ore, all its vein types together. Use the world map button's right-click menu, the settings window, or `/vk only thorium`.
- Share spots: `/vk export` (or Export in the settings window) gives your spots as text to copy into Discord or a forum post; `/vk import` merges someone's text into yours. Only positions and ores travel, never your timers. New spots arrive as blue rings and become yours once you mine them; `/vk clear imported` removes the ones you never visited.
- Yield: the loot of every vein you mine is counted per vein type. Tooltips show the average ore a visit once a type has 3 visits; `/vk yield` lists everything each type gives (stone and gems as a chance a visit) and this session's haul with ore an hour.
- Do veins come back where they were? Each time you pass within 12 yd of a saved spot, VeinKeeper notes whether it was likely back and whether you found a vein. `/vk pool` shows the hit rates and what they say about how the server respawns veins, and tooltips show the measured chance a vein is there now.
- `/vk prune [days]`: delete spots visited only once and not seen for 30 days (or `[days]`).

**Herbs** (on by default: *Herbs* in the settings window, or `/vk herbs`)
- Gathering an herb saves it like a vein: every herb of WoW Forever, from Peacebloom to Black Lotus, plus Forever's Wilted Peacebloom, Stunted Silverleaf, Demonsage and Marefoil (the list is in `Data.lua`, from Zephras' WoW Forever object database). It works in any client language.
- With Find Herbs on, hovering an herb's dot on the minimap saves it or marks it up, as Find Minerals does for veins, and herb spots in view become hollow rings.
- Herb spots are dimmed above your Herbalism skill, and get their own respawn times, spawn groups and `/vk pool` verdict. Herbs and veins are never merged into one spot or one group.
- The ore filter lists each herb (`/vk only peacebloom`), `/vk only herbs` shows every herb, and `/vk zones herbs` ranks zones for them (`/vk zones` alone does too when you have no veins).

**Fishing pools** (on by default: *Fishing pools* in the settings window, or `/vk fish`)
- Fishing in a pool saves it: Oily Blackmouth, Firefin Snapper, Sagefish, Greater Sagefish and Deviate Fish Schools, Stonescale Eel Swarms, Patches of Elemental Water, Floating Wreckage and Debris, and Forever's Rubble (the list is in `Data.lua`, from Zephras' WoW Forever object database).
- On WoW Forever every catch comes from the bobber, pools' too, so a pool is known by its name in the tooltip: hover the pool as you cast, or while the bobber is out. Later casts landing by the same pool count for it without hovering. In another client language, a pool's name is learned the first time a hovered name comes with that pool's own fish.
- A pool is saved where your bobber lands (15 yd ahead of you), averaged over your catches. Its catches are counted in `/vk yield`.
- Pools get their own respawn times, spawn groups (pools move between a shore's spawn points) and `/vk pool` verdict. `/vk only fish` shows them alone and `/vk zones fish` ranks zones for them.

**Chests** (off until you turn them on: *Treasure chests* in the settings window, or `/vk chests`)
- Opening a world treasure chest saves it: Battered, Solid and Dented Chests, the Large chests, footlockers and Buccaneer's Strongboxes (the list is in `Data.lua`, from Zephras' WoW Forever object database). It works in any client language.
- Chests get their own pins and icons, a freshness ring and a learned respawn time per chest type. Their loot is counted in `/vk yield`, and they come with farm routes, `/vk next`, the pass alert and export.
- Chests and veins are never merged into one spot. The ore filter has a single *Chests* entry (`/vk only chests`), and `/vk zones chests` ranks zones for chests.
- Classic-style chests often come back at another spawn point of their camp. `/vk pool` gives chests their own verdict, so you can see how far a chest spot's timer can be trusted.
- Spawn groups: nearby veins of any ore (within 100 yd of each other by default, in chains; chests apart) can share their veins, a mined vein coming back at a random free spot. Once your visits show it, VeinKeeper estimates how many veins the group holds at once, which spots are known empty or up, and gives every other spot its chance of a vein. Pins, tooltips, the pass alert and `/vk next` use that chance, groups are drawn on the minimap as lines: faint grey until your visits tell, then in the group's colour (`/vk links` to hide them, `/vk links <yd>` for the link distance), and `/vk pools` lists the groups near you.

**Fight advice**
- While you wait near saved spots, the first line of the respawn window (shown on its own when the window's list is off) says whether there's time to kill something before the next vein near you (within 150 yd) is back. *Mine first*: one is likely back now. *Fight OK*: the next is back later than one of your fights plus 10 s. *Hold*: it's back sooner, so a fight would still be going.
- How long a fight takes is learned from yours: from entering combat to leaving it, the upper quartile of the last 20 fights (30 s until 3 are timed).
- Targeting a monster when it says *Mine first* or *Hold* warns you once in chat. Drag the line to move it. `/vk fight` prints the advice and your fight time; `/vk fight off` turns it all off (or *Fight advice near spots* in the settings window).

**Light on your game:** no work while you stand still, nothing while the world map is closed, and no libraries.

## Settings and commands

Open settings with `/vk`, the minimap button, the world map button (top right) or the addon compartment. The minimap button works with button collectors such as EllesmereUI.

| Command | What it does |
|---|---|
| `/vk next` | Waypoint to the nearest spot likely back |
| `/vk route` / `route off` | Start / stop a farm route through this zone (`/vk next` skips a stop) |
| `/vk export [zone]` | Your spots (those shown, or this zone's) as text to share |
| `/vk import` | Merge someone's export into your spots |
| `/vk respawn` | Learned respawn times, one line per group of vein types sharing spawn points |
| `/vk pool` / `pool reset` | What you found at saved spots: do veins come back where they were? |
| `/vk pools` / `pools on` / `pools off` | Spawn groups near you: nearby spots sharing veins, and where one likely is |
| `/vk panel` / `panel <50-1000>` | Respawn window: spawn groups and spots near you, and when they're back; how far it looks (yd) |
| `/vk log` / `log on` / `log off` / `log clear` | Journal of what happens at your spots (mined, seen, found empty, visits), saved in `WTF/Account/<account>/SavedVariables/VeinKeeper.lua` for analysis |
| `/vk links` / `links <30-300>` | Spawn group lines on the minimap on / off; how close spots must be to join a group (yd) |
| `/vk yield` / `yield reset` | Average loot a visit per vein type, and this session's |
| `/vk zones [ore]` | Zones ranked by veins and ore an hour (the ore filter's ore if none given) |
| `/vk near` | List the closest spots |
| `/vk only <ore>` | Show one ore only (`/vk only all` to reset) |
| `/vk ignore <node>` / `unignore <node>` | Stop / resume recording a node type |
| `/vk map`, `minimap`, `icons`, `skill`, `seen`, `button` | Toggle a setting |
| `/vk ready <minutes>`, `edge <0-10>` | Respawn timer, rim pin count |
| `/vk alert [yards]`, `sound` | Pass alert on / off or its distance (30-300), its sound on / off |
| `/vk herbs` | Save and show herbs on / off |
| `/vk fish` | Save and show fishing pools on / off |
| `/vk chests` | Save and show treasure chests on / off |
| `/vk fight` / `fight on \| off` | Is there time to fight before the next vein near you? / turn fight advice on or off |
| `/vk inrange ring \| hide \| icon` | How spots in view look with Find Minerals on |
| `/vk prune [days]` | Delete single-visit spots older than 30 days |
| `/vk clear zone \| seen \| imported \| all` | Delete spots |
| `/vk cpu` | Measure VeinKeeper's CPU use for 30 seconds |
| `/vk help` | List all commands |

## Translating

VeinKeeper records veins in any client language, and its own text is translated into German, French, Italian, Spanish (esES, esMX), Brazilian Portuguese, Russian, Korean and Chinese (zhCN, zhTW). These are first drafts: if a line reads wrong in your language, fix it in `VeinKeeper/Locales/<code>.lua` and open a pull request. To add a language:

1. `python tools/locales.py new deDE` (your client's `GetLocale()` code: deDE, frFR, esES, esMX, ruRU, ptBR, itIT, koKR, zhCN, zhTW) makes `VeinKeeper/Locales/deDE.lua` with every English text, one per line, commented out.
2. For each line you translate, remove the `--` and write your text between the quotes. Keep `%s`, `%d`, `%.1f` and `%%` in the same order; a line where they differ isn't used. Lines you leave stay English. Slash commands (`/vk route`...) stay English.
3. `python tools/locales.py` checks your file. Open a pull request with it.

When the English text changes, `python tools/locales.py update` adds the new text to every locale file and keeps the translations. Vein names show in your language once you've mined each kind, as the game names them.

See the [changelog](CHANGELOG.md) for what's new.
