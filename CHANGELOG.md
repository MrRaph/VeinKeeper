# Changelog

## Unreleased

**New**
- Fishing pools: fishing in a pool saves it as a spot. All of WoW Forever's pools are known (from Zephras' WoW Forever database): the Oily Blackmouth, Firefin Snapper, Sagefish, Greater Sagefish and Deviate Fish Schools, Stonescale Eel Swarms, Patches of Elemental Water, Floating Wreckage and Debris, and Forever's Rubble. On by default: *Fishing pools* in the settings window, or `/vk fish`.
  - On Forever a catch's loot always comes from the bobber, so a pool is told by its name: hover it as you cast or while the bobber is out. Casts landing by the pool you just fished count for it without hovering. In another client language, a pool's name is learned once a hovered name comes with that pool's own fish.
  - A pool is saved where your bobber lands (15 yd ahead of you), averaged over your catches, and its catches count in `/vk yield`.
  - Pools get their own drawn icons, respawn times, spawn groups and `/vk pool` verdict. `/vk only fish` and `/vk zones fish` work as for herbs.

**New**
- Herbs: gathering an herb saves it as a spot, like a vein. Every WoW Forever herb is known by its object ID (from Zephras' WoW Forever database), from Peacebloom to Black Lotus, plus Forever's own Wilted Peacebloom, Stunted Silverleaf, Demonsage and Marefoil, so this works in any client language. On by default: *Herbs* in the settings window, or `/vk herbs`.
  - With Find Herbs on, hovering an herb's minimap dot saves it or marks it up, and herb spots in view become hollow rings.
  - Herb spots are dimmed above your Herbalism skill (veins stay against Mining) and have their own drawn icons for when the game's icons are off.
  - Herbs get their own respawn times, spawn groups and `/vk pool` verdict. An herb and a vein are never one spot or one group.
  - `/vk only herbs` shows every herb, `/vk only <herb>` one of them, and `/vk zones herbs` ranks zones for herbs (`/vk zones` alone does too when you have no veins).
  - Tooltips say *Last gathered* and *Needs Herbalism*. The settings window's *Dim spots above my skill* covers both.

**Changed**
- The fight advice and the respawn window are one window. The advice is its first line, and the spawn groups and spots near you follow when the list is on (`/vk panel`). With the list off, the window shows just the advice, as the old line under the minimap did. A window never dragged opens where that line was dragged.

**New**
- Respawn window (`/vk panel`, or *Respawn window* in the settings window): a small movable box listing the spawn groups and lone spots within 300 yd (`/vk panel <50-1000>`), with their distance. Worth-going rows come first, nearest first; the rest follow by how soon they're back.
  - A shared group shows its best chance of a vein, or its next respawn.
  - A group not known yet shows how many of its spots are up by their own timers, or the soonest back.
  - A lone spot shows *up*, or when it's back.
- Journal (off until `/vk log on`): one line per thing that happens at a saved spot (mined, with the node's spawn ID; seen on the minimap; found empty; a visit with or without a vein), kept in the SavedVariables file for looking into how a zone's veins come and go. The latest 5000 lines are kept. `/vk log` shows its state, `/vk log off` stops it, `/vk log clear` empties it. The line format is described at the top of `Log.lua`. It can also be turned on and off with *Journal for analysis* in the settings window.

**Changed (spawn groups)**
- Groups are drawn on the minimap as soon as there are 2 linked spots, in faint grey until your visits tell whether they share their veins; then in the group's colour. Groups whose visits say every spot keeps its own vein aren't drawn.
- A group takes veins of every ore (a zone's spawn points often take turns between ores); chests still have their own groups. `/vk pools` names the ores in each group, and its respawn is the quickest learned among them.
- Spots link within 100 yd (was 75), set with *Spawn group link distance* in the settings window or `/vk links <30-300>`.

**New**
- Treasure chests (off until you turn them on: *Treasure chests* in the settings window, or `/vk chests`). Opening a world chest saves it as a spot: Battered, Solid and Dented Chests, Large Battered, Solid, Iron Bound and Mithril Bound Chests, Battered, Waterlogged, Dented, Mossy and Scarlet Footlockers, and Buccaneer's Strongboxes. Object IDs come from Zephras' WoW Forever database, so this works in any client language.
  - Chest pins have their own drawn icons and freshness ring, plus a respawn time learned per chest type. Tooltips say when a chest was last opened and the Lockpicking it needs.
  - Chest loot counts in `/vk yield`. Chests join farm routes, `/vk next`, the pass alert and export.
  - A chest and a vein are never merged into one spot. The ore filter groups every chest under *Chests* (`/vk only chests`), and `/vk zones chests` ranks zones for them.
  - `/vk pool` gives chests their own verdict, since chests may come back across a camp's spawn points.
- Fight advice: while you wait near saved spots, a line under the minimap says whether a fight would end before the next vein within 150 yd is back. It shows *Mine first* when one is likely back now, *Fight OK* when the next is back later than one of your fights plus 10 s, and *Hold* otherwise.
  - How long your fights take is learned from your own: the upper quartile of the last 20, from entering combat to leaving it.
  - Targeting an attackable monster when it says *Mine first* or *Hold* warns you once in chat (at most every 15 s, never in combat).
  - The line can be dragged. `/vk fight` prints the advice; `/vk fight on | off` or *Fight advice near spots* in the settings window turns it on or off.
- Spawn groups: nearby spots of one kind can share their veins, with a mined vein coming back at a random free spot of the group. Spots of one respawn group linked by chains of spots within 75 yd form a group; chests have their own groups.
  - A group counts as shared when your visits show that a spot's timer hardly changes the odds of finding a vein: first the visits to the group's own spots (5 each way), until then those to every spot of its types (`/vk pool`). Otherwise every spot keeps its own timer, as before.
  - In a shared group, VeinKeeper works out how many veins it holds at once (at least), which veins are waiting to respawn, and which spots are known empty (mined or found empty since the last respawn) or up (dot seen). The veins left over are spread over the other spots: that is each one's chance.
  - Pins go from yellow to green by that chance; tooltips show the group's size, the veins at once, the chance here and the group's next respawn. A spot without a chance waits for the group's next respawn rather than its own timer.
  - The pass alert only fires for a 50% chance or more. `/vk next` weighs distance by chance. The fight advice counts on the group's next respawn when a spot only might have a vein.
  - Walking past a spot without finding a vein, or `/vk next` at an empty spot, now marks it empty for its group, and the last 8 mining times of each spot are kept.
  - Shared groups are drawn on the minimap: a line between neighbouring spots (the shortest links joining the group), cut at the minimap's edge, in the group's colour: green when a vein is likely in it, yellow when unlikely, red fading to yellow while it waits for its next respawn. *Show groups on the minimap* in the settings window or `/vk links` turns the lines off.
  - A group's pins and lines always agree: a spot found empty or a vein respawning in the group restyles every pin at once, on the minimap and the world map, and waiting pins of a group fade on the group's respawn time.
  - `/vk pools` lists the groups near you: their size, whether they're shared and why, the veins at once and the likeliest spot. `/vk pools on | off` or *Spawn group predictions* in the settings window turns the predictions off.
- Where to farm: `/vk zones [ore]` ranks the zones you have spots in for an ore (or the ore filter's, or all), best first: spots you can mine there, the lap time of a farm loop through them (riding at 11 yd/s, plus 6 s a stop), veins an hour (each spot gives a vein every lap, or every respawn if the lap is quicker) and, once the vein types have yield counts, ore an hour. The zone you're in is highlighted.
- Pass alert: when you come within 100 yd of a spot likely back, a chat line names it with its distance and direction, with a sound. Only spots you've mined or seen, that you can mine and that pass the ore filter; not stops of a running farm route, not in combat, on a flight path or while dead. A spot alerts once until it's mined again or a respawn has passed, and there's at most one alert every 10 s (the nearest, and how many more are near). Settings window: *Alert when passing a spot likely back*, *With a sound*, *Alert distance*; or `/vk alert`, `/vk alert <30-300>`, `/vk sound`.

**Changed**
- Finding the spots near you over more than 80 yd uses the spatial index instead of looking at every saved spot.
- French translation of the new text; the other languages show it in English until translated.

## 1.2.19

**Changed**
- New icon in the addon list and the addon compartment: a map pin holding an ore nugget, drawn as an SVG (`tools/logo.svg`).

## 1.2.18

**New**
- Choose which maps show pins: settings has separate toggles under World map pins for the World map, continent maps and zone maps (zone maps include dungeon and sub-zone maps). All are on by default. World map pins stays the switch for all three.

## 1.2.17

**Changed**
- Hovering a game ore dot on the minimap no longer adds a VeinKeeper tooltip under it; you can already see the vein's name. Rings over veins that are down still show their own tooltip.
- VeinKeeper no longer prints a notice that the game hides minimap dot names from addons.

## 1.2.16

**New**
- `/vk probe`: a diagnostic of what the game lets addons read. It prints the client build and secret-restriction state, then reports every way of reading a hovered minimap dot's tooltip (its lines, its tooltip data, and what the game passed to it), then what a mined vein's cast, soft target and loot source show. Nothing is saved.

**Fixed**
- Since WoW Forever's 12 November client (build 70938), the game hides minimap dot names from addons everywhere, so a hovered dot can't say which vein it is. VeinKeeper used to fail silently. Now a hovered dot on a saved spot (exactly one in reach) marks that spot's vein as up, and counts as a respawn sample when the spot's ores share one timer. Hovers never save or move spots any more while names are hidden; new veins are saved when you mine them. VeinKeeper says this once per session, and `/vk debug` shows what each hover did.
- `/vk debug` could stop printing hovers when one dot's tooltip looked the same as the last.

## 1.2.15

**New**
- Do veins come back where they were? Nothing documents whether WoW Forever respawns a mined vein at the same spot or somewhere else in a zone-wide pool, so VeinKeeper now measures it. Each time you come within 12 yd of a saved spot it notes whether the spot was likely back, and whether you then mined a vein there. `/vk pool` shows, per vein type, how often likely-back and not-back-yet spots had a vein, and what that says: spot timers can be trusted, veins come back across a shared pool, or something in between. Visits in combat or on a flight path aren't counted. `/vk pool reset` starts over.
- Pin tooltips show the measured chance a vein is there now ("Chance it's up: ~40% (23 visits)") once its type has 10 visits in that state.

## 1.2.14

**Changed**
- Respawn times are learned faster for vein types that share spawn points, such as Tin and Silver or Mithril and Truesilver: their samples are pooled, since a spawn point has one timer whatever spawns there. Types count as sharing once you've seen them together at two or more spots. `/vk respawn` lists each group on one line.

## 1.2.13

**New**
- Translations: VeinKeeper's own text (chat messages, tooltips, the settings and sharing windows, key binding names) now shows in German, French, Italian, Spanish (Spain and Latin America), Brazilian Portuguese, Russian, Korean and Chinese (simplified and traditional). These are first drafts; corrections from native speakers are very welcome (see *Translating* in the README). Text not yet translated stays English, and a translation with the wrong placeholders is ignored instead of causing an error.
- Vein names in tooltips and messages show as your game client names them once you've mined that kind of vein, and `/vk ignore` and `/vk only` accept those names too.

## 1.2.12

**New**
- Yield tracking: the loot of every vein you mine is counted per vein type (every tap of a multi-tap vein is one visit). Pin tooltips show the average ore a visit, such as "4.5 Thorium Ore a visit (14 visits)", once a type has 3 visits. `/vk yield` lists each type's ore, stone and gems (an amount a visit for what nearly always drops, a chance for the rest) and this session's haul with ore an hour. `/vk yield reset` starts the counts over.

## 1.2.11

**Performance**
- Much faster with many saved spots: finding the spots near a vein (when mining, hovering a minimap dot, importing, and tidying duplicates at login) only looks at the saved spots in the surrounding 240 yd square instead of every one. With 6,000 spots, the login tidy-up takes about 1/45th of the time and importing 3,000 spots about 1/40th. Results are exactly as before.

## 1.2.10

**New**
- Share spots: `/vk export` (or Export in the settings window) shows your spots as a text string to copy; `/vk export zone` only this zone's. It follows the ore filter and ignore list. `/vk import` (or Import) merges someone's string into your spots. Only positions and ores travel: your own spots, mining times and learned respawns stay as they are, and a vein you already have just gains any ore it lacked. New spots show as blue rings, "Imported" in their tooltip, until you mine or see them.
- `/vk clear imported`: delete imported spots you haven't mined or seen.

## 1.2.9

**New**
- Farm route: `/vk route` (or a key binding, or the world map button's menu) builds a short loop through every spot in your zone you can mine and draws it on the world map, with the leg to the next stop brighter. The waypoint moves on when you mine a stop, reach one that isn't back yet, or walk on from one that was empty. Veins you find while it runs join the loop; `/vk next` skips a stop, `/vk route off` ends it. With the ore filter set, the route only visits that ore.
- Pin tooltips show a spot's place on the route.

## 1.2.8

**Fixed**
- Pins in the sea on the World map: it shows each continent at its own scale, so each pin is now placed on its own continent there.

## 1.2.7

**Fixed**
- A Lua error when mining or hovering the minimap in a dungeon, where the game hides cast targets and some tooltip text. Spots still aren't saved inside instances (they have no map position).

## 1.2.6

**Fixed**
- Neighbouring veins hovered on the minimap no longer merge into one spot, or merge again on login: a hover only joins a spot within the error of both positions (about 8 px on the minimap at any zoom), instead of up to 60 yd. Repeat hovers of one vein still join it.

## 1.2.5

**New**
- Respawn times are learned per ore from your own play: mining a vein again, or first seeing its dot after mining, shows it was back by then. The estimate (the lower quartile of the last 24) replaces the respawn setting once an ore has 3 samples. Tooltips show it, and `/vk respawn` lists them.

**Performance**
- Minimap pins are only moved when they'd move by a pixel or more, and update at a third of the rate on a flight path.

**Changed**
- The "Likely back after" setting is now "Respawn until learned".

## 1.2.4

**Changed**
- A spot's position keeps improving: it combines the average of where you stood on every visit with the average of your Find Minerals hovers, weighted by how much each has seen.
- A hover is placed at the average cursor position while you rest on the vein's dot, not the middle of the area the cursor covered.
- A hover must last at least a second to count, so passing sweeps no longer save spots.

**Fixed**
- A vein that respawned quickly was saved as a second spot; duplicates already saved within 6 yd merge on login.
- Full sweeps across a dot indoors were discarded as too spread out.

## 1.2.3

**New**
- Pins too close to hover one by one: a pin's tooltip lists the spots overlapping it under "Also here:", with each one's state.
- Minimap tooltips with Find Minerals on: a ring shows its own tooltip, and a vein's yellow dot gets a VeinKeeper box under the game's tooltip.
- Sweeping the cursor across a mined vein's yellow dot (zoomed in) moves the spot from where you stood onto the vein.

**Fixed**
- Neighbouring veins mined on the same trip no longer merge into one spot: each node is told apart by its ID from the loot window, so a multi-tap vein still counts as one visit.
- Phantom "seen" spots from minimap hovers: a hover is dropped if the minimap zooms during it or the cursor strays too far, and mining a vein absorbs rough "seen" spots of it nearby.

## 1.2.2

**Performance**
- Much lower CPU use: checking the minimap's indoor / outdoor zoom no longer changes the zoom, which could make the check repeat every frame. The minimap now updates on a 10-per-second timer instead of checking every frame.

**New**
- `/vk cpu`: measures VeinKeeper's CPU use for 30 seconds.

**Changed**
- VeinKeeper has its own icon in the addon list and the addon compartment.

## 1.2.1

**Fixed**
- Installing and updating through WowUp on a WoW Forever installation.

## 1.2.0

**Changed**
- Mined veins are identified by their object ID (read from the loot window, or from the soft interact target when the game's SoftTargetInteract setting is on), so mining records correctly in every client language. The node's name is still the fallback.
- On non-English clients, the local name of each vein you mine is learned, so minimap hover recording recognizes it from then on.

## 1.1.0

**New**
- `/vk next`, or a key under Key Bindings > AddOns: waypoint to the nearest spot that has likely respawned. Asking again at an empty spot skips it.
- Ore filter: show one ore only, all its vein types together. Right-click the world map button, use the settings window, or `/vk only thorium`.
- Minimap hover recording: with Find Minerals on, hovering a vein's dot on the minimap saves it (blue ring) or marks a known spot as up. Sweep the cursor across the dot for the best position; repeated hovers refine the same spot.
- Minimap rim pins only point at spots likely back, within 500 yd by default (both adjustable).
- `/vk prune [days]`: delete spots visited only once and not seen for 30 days.
- `/vk clear seen`: delete spots only ever seen on the minimap.
- Key bindings: next spot, show / hide pins, settings.
- Icon size sliders for the world map and minimap.
- Addon compartment entry (also shown by EllesmereUI).

**Changed**
- Two-column settings window with tooltips.
- Slash commands confirm with one line instead of repeating the help.
- Right-clicking a world map pin zooms the map out again; shift + right-click still forgets the spot.

**Performance**
- The minimap does no work while you stand still; saved spots are only searched again after moving 100 yd, and pins are only restyled when something changes.
- The world map does nothing while closed.
- One event frame for the whole addon; the skill check no longer expands the skill list on every weapon skill-up.

**Fixed**
- `ADDON_ACTION_BLOCKED` from world map pins.
- Minimap button not being collected by EllesmereUI.

## 1.0.0

- First release: records mined veins and shows them on the world map and minimap with game ore icons, freshness rings and respawn timers.
