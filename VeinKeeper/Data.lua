local _, ns = ...

-- node name -> { skill = required Mining skill, item = ore item whose game icon the pin uses
--   (verified against Wowhead Forever loot data), tex = drawn fallback icon in Icons\, color = tooltip colour }
-- Unknown node names are still recorded; they just get a "?" icon.
local C = {
	copper   = { 0.85, 0.50, 0.30 },
	tin      = { 0.70, 0.75, 0.75 },
	silver   = { 0.85, 0.90, 1.00 },
	iron     = { 0.65, 0.45, 0.40 },
	gold     = { 1.00, 0.82, 0.20 },
	mithril  = { 0.40, 0.80, 0.65 },
	truesil  = { 0.75, 0.60, 1.00 },
	darkiron = { 0.70, 0.20, 0.20 },
	thorium  = { 0.30, 0.90, 0.55 },
	fire     = { 1.00, 0.45, 0.20 },
	blood    = { 0.90, 0.20, 0.30 },
	indurium = { 0.55, 0.55, 0.85 },
	obsidian = { 0.45, 0.30, 0.65 },
	amber    = { 1.00, 0.65, 0.15 },
	heavy    = { 0.20, 0.75, 0.45 },
	coldiron = { 0.60, 0.80, 0.95 },
	moon     = { 0.75, 0.85, 1.00 },
	chest    = { 0.95, 0.75, 0.40 },
	locked   = { 0.80, 0.80, 0.90 },
}

-- Every mining node in WoW Forever (1.60.1), taken from Wowhead's Forever
-- object database (wowhead.com/forever/objects/mineral-veins, 46 objects,
-- checked 2026-11-08). Names must match the in-game object name exactly.
-- Forever is Classic-based: there are no TBC ores. ids = Wowhead object IDs, which
-- identify a mined node in any client language (from the loot window's GUID).
ns.NODES = {
	-- new in Forever
	["Poor Copper Vein"]                = { skill = 1,   item = 2770, tex = "copper_poor",      color = C.copper, ids = { 562111 } },   -- starter zones
	["Chunk of Amber"]                  = { skill = 1,   item = 2770, tex = "amber",            color = C.amber, ids = { 656332 } },    -- Teldrassil
	["Large Chunk of Amber"]            = { skill = 1,   item = 2770, tex = "amber_large",      color = C.amber, ids = { 656333 } },    -- Teldrassil
	["Heavy Thorium Vein"]              = { skill = 300, item = 248815, tex = "thorium_heavy",    color = C.heavy, ids = { 566779 } },    -- no location on Wowhead yet

	-- Classic nodes
	["Copper Vein"]                     = { skill = 1,   item = 2770, tex = "copper",           color = C.copper, ids = { 1731, 103713, 3763, 2055 } },
	["Tin Vein"]                        = { skill = 65,  item = 2771, tex = "tin",              color = C.tin, ids = { 1732, 2054, 3764, 103711 } },
	["Incendicite Mineral Vein"]        = { skill = 65,  item = 3340, tex = "incendicite",      color = C.fire, ids = { 1610, 1667 } },  -- Wetlands
	["Silver Vein"]                     = { skill = 75,  item = 2775, tex = "silver",           color = C.silver, ids = { 1733, 105569 } },
	["Ooze Covered Silver Vein"]        = { skill = 75,  item = 2775, tex = "ooze_silver",      color = C.silver, ids = { 73940 } },
	["Lesser Bloodstone Deposit"]       = { skill = 75,  item = 4278, tex = "bloodstone",       color = C.blood, ids = { 2653 } },    -- Arathi Highlands
	["Iron Deposit"]                    = { skill = 125, item = 2772, tex = "iron",             color = C.iron, ids = { 1735 } },
	["Indurium Mineral Vein"]           = { skill = 150, item = 5833, tex = "indurium",         color = C.indurium, ids = { 19903 } }, -- Uldaman
	["Gold Vein"]                       = { skill = 155, item = 2776, tex = "gold",             color = C.gold, ids = { 1734, 150080, 181109 } },
	["Ooze Covered Gold Vein"]          = { skill = 155, item = 2776, tex = "ooze_gold",        color = C.gold, ids = { 73941 } },
	["Mithril Deposit"]                 = { skill = 175, item = 3858, tex = "mithril",          color = C.mithril, ids = { 2040, 150079, 176645 } },
	["Ooze Covered Mithril Deposit"]    = { skill = 175, item = 3858, tex = "ooze_mithril",     color = C.mithril, ids = { 123310 } },
	["Truesilver Deposit"]              = { skill = 230, item = 7911, tex = "truesilver",       color = C.truesil, ids = { 2047, 150081, 181108 } },
	["Ooze Covered Truesilver Deposit"] = { skill = 230, item = 7911, tex = "ooze_truesilver",  color = C.truesil, ids = { 123309 } },
	["Dark Iron Deposit"]               = { skill = 230, item = 11370, tex = "darkiron",         color = C.darkiron, ids = { 165658 } },
	["Small Thorium Vein"]              = { skill = 245, item = 10620, tex = "thorium_small",    color = C.thorium, ids = { 324, 150082, 176643 } },
	["Ooze Covered Thorium Vein"]       = { skill = 245, item = 10620, tex = "ooze_thorium_small", color = C.thorium, ids = { 123848 } },
	["Rich Thorium Vein"]               = { skill = 275, item = 10620, tex = "thorium_rich",     color = C.thorium, ids = { 175404 } },
	["Ooze Covered Rich Thorium Vein"]  = { skill = 275, item = 10620, tex = "ooze_thorium_rich", color = C.thorium, ids = { 177388 } },
	["Hakkari Thorium Vein"]            = { skill = 275, item = 10620, tex = "thorium_hakkari",  color = C.thorium, ids = { 180215 } },  -- Zul'Gurub
	["Small Obsidian Chunk"]            = { skill = 305, item = 22202, tex = "obsidian",         color = C.obsidian, ids = { 181068 } }, -- Silithus / AQ
	["Large Obsidian Chunk"]            = { skill = 305, item = 22203, tex = "obsidian_large",   color = C.obsidian, ids = { 181069 } }, -- Silithus / AQ

	-- Season of Discovery quest nodes still in Forever's data (need a quest key item to mine)
	["Cold Iron Deposit"]               = { skill = 125, tex = "coldiron",         color = C.coldiron, ids = { 439558 } }, -- Duskwood
	["Fool's Gold Vein"]                = { skill = 175, tex = "foolsgold",        color = C.gold, ids = { 439628 } },     -- Ashenvale
	["Starsilver Vein"]                 = { skill = 245, tex = "starsilver",       color = C.silver, ids = { 439778 } },   -- The Hinterlands
	["Greater Moonstone Formation"]     = { skill = 245, tex = "moonstone",        color = C.moon, ids = { 439815 } },     -- Feralas
}

-- Treasure chests (the chest category, off until you turn it on): world loot
-- chests that respawn, from Zephras' WoW Forever object database
-- (zephras.com/forever/enUS/object, group "Chests", checked 2026-12-08),
-- leaving out quest objects, keyed chests and food or water barrels.
-- chest = true marks them; lock = the lowest Lockpicking any of the IDs needs
-- (the same chest needs more in higher zones). Skill 0: no Mining needed.
local CHESTS = {
	["Battered Chest"]            = { tex = "chest",       color = C.chest, ids = { 2843, 2849, 106318, 106319 } },
	["Solid Chest"]               = { tex = "chest",       color = C.chest, ids = { 2850, 2852, 2855, 2857, 4149, 153451, 153453, 153454 } },
	["Dented Chest"]              = { tex = "chest",       color = C.chest, ids = { 626718, 626752 } },  -- new in Forever
	["Large Battered Chest"]      = { tex = "chest_large", color = C.chest, ids = { 75293 } },
	["Large Solid Chest"]         = { tex = "chest_large", color = C.chest, ids = { 74448, 75298, 75299, 75300, 153463, 153464 } },
	["Large Iron Bound Chest"]    = { tex = "chest_large", color = C.locked, ids = { 74447, 75295, 75296 }, lock = 1 },
	["Large Mithril Bound Chest"] = { tex = "chest_large", color = C.locked, ids = { 131978, 153465, 153469 }, lock = 175 },
	["Buccaneer's Strongbox"]     = { tex = "footlocker",  color = C.locked, ids = { 123330, 123331, 123332, 123333 }, lock = 1 },
	["Battered Footlocker"]       = { tex = "footlocker",  color = C.locked, ids = { 179486, 179488, 179490 }, lock = 70 },
	["Waterlogged Footlocker"]    = { tex = "footlocker",  color = C.locked, ids = { 179487, 179489, 179491 }, lock = 70 },
	["Dented Footlocker"]         = { tex = "footlocker",  color = C.locked, ids = { 179492, 179494, 179496 }, lock = 175 },
	["Mossy Footlocker"]          = { tex = "footlocker",  color = C.locked, ids = { 179493, 179497 }, lock = 175 },
	["Scarlet Footlocker"]        = { tex = "footlocker",  color = C.locked, ids = { 179498 }, lock = 250 },
}
for name, info in pairs(CHESTS) do
	info.skill, info.chest = 0, true
	ns.NODES[name] = info
end

-- Herbs (gathered with Herbalism), from Zephras' WoW Forever object database
-- (zephras.com/forever/enUS/object, group "Herbs", checked 2026-12-10).
-- herb = true marks them; skill = the Herbalism they need; item = the herb
-- they're gathered for. Demonsage and Marefoil are new in Forever and have
-- no known item yet; the starter zones' wilted and stunted herbs are taken to
-- give the plain herb.
local H = {
	green  = { 0.45, 0.85, 0.35 },
	silver = { 0.80, 0.90, 0.85 },
	root   = { 0.70, 0.55, 0.35 },
	purple = { 0.75, 0.50, 0.95 },
	red    = { 0.95, 0.35, 0.35 },
	gold   = { 1.00, 0.85, 0.30 },
	blue   = { 0.50, 0.75, 1.00 },
	pale   = { 0.85, 0.85, 0.75 },
	dark   = { 0.45, 0.35, 0.55 },
}
local HERBS = {
	["Wilted Peacebloom"]   = { skill = 1,   item = 2447,  tex = "herb_bloom",    color = H.pale, ids = { 656160 } },  -- new in Forever
	["Stunted Silverleaf"]  = { skill = 1,   item = 765,   tex = "herb",          color = H.silver, ids = { 656161 } }, -- new in Forever
	["Peacebloom"]          = { skill = 1,   item = 2447,  tex = "herb_bloom",    color = H.pale, ids = { 1618, 3724 } },
	["Silverleaf"]          = { skill = 1,   item = 765,   tex = "herb",          color = H.silver, ids = { 1617, 3725 } },
	["Earthroot"]           = { skill = 15,  item = 2449,  tex = "herb_root",     color = H.root, ids = { 1619, 3726 } },
	["Mageroyal"]           = { skill = 50,  item = 785,   tex = "herb_bloom",    color = H.gold, ids = { 1620, 3727 } },
	["Briarthorn"]          = { skill = 70,  item = 2450,  tex = "herb_bloom",    color = H.red, ids = { 1621, 3729 } },
	["Stranglekelp"]        = { skill = 85,  item = 3820,  tex = "herb",          color = H.green, ids = { 2045 } },
	["Bruiseweed"]          = { skill = 100, item = 2453,  tex = "herb_bloom",    color = H.purple, ids = { 1622, 3730 } },
	["Wild Steelbloom"]     = { skill = 115, item = 3355,  tex = "herb_bloom",    color = H.silver, ids = { 1623 } },
	["Grave Moss"]          = { skill = 120, item = 3369,  tex = "herb",          color = H.dark, ids = { 1628 } },
	["Kingsblood"]          = { skill = 125, item = 3356,  tex = "herb_bloom",    color = H.red, ids = { 1624 } },
	["Liferoot"]            = { skill = 150, item = 3357,  tex = "herb_root",     color = H.green, ids = { 2041 } },
	["Fadeleaf"]            = { skill = 160, item = 3818,  tex = "herb",          color = H.pale, ids = { 2042 } },
	["Goldthorn"]           = { skill = 170, item = 3821,  tex = "herb_bloom",    color = H.gold, ids = { 2046 } },
	["Khadgar's Whisker"]   = { skill = 185, item = 3358,  tex = "herb",          color = H.green, ids = { 2043 } },
	["Wintersbite"]         = { skill = 195, item = 3819,  tex = "herb",          color = H.blue, ids = { 2044 } },
	["Firebloom"]           = { skill = 205, item = 4625,  tex = "herb_bloom",    color = H.red, ids = { 2866 } },
	["Purple Lotus"]        = { skill = 210, item = 8831,  tex = "herb_lotus",    color = H.purple, ids = { 142140 } },
	["Arthas' Tears"]       = { skill = 220, item = 8836,  tex = "herb_bloom",    color = H.blue, ids = { 142141, 176642 } },
	["Sungrass"]            = { skill = 230, item = 8838,  tex = "herb",          color = H.gold, ids = { 142142, 176636 } },
	["Blindweed"]           = { skill = 235, item = 8839,  tex = "herb",          color = H.dark, ids = { 142143 } },
	["Ghost Mushroom"]      = { skill = 245, item = 8845,  tex = "herb_mushroom", color = H.pale, ids = { 142144 } },
	["Gromsblood"]          = { skill = 250, item = 8846,  tex = "herb_bloom",    color = H.red, ids = { 142145, 176637 } },
	["Golden Sansam"]       = { skill = 260, item = 13464, tex = "herb_bloom",    color = H.gold, ids = { 176583, 176638 } },
	["Dreamfoil"]           = { skill = 270, item = 13463, tex = "herb",          color = H.green, ids = { 176584, 176639 } },
	["Mountain Silversage"] = { skill = 280, item = 13465, tex = "herb",          color = H.silver, ids = { 176586, 176640 } },
	["Plaguebloom"]         = { skill = 285, item = 13466, tex = "herb_bloom",    color = H.purple, ids = { 176587, 176641 } },
	["Icecap"]              = { skill = 290, item = 13467, tex = "herb_mushroom", color = H.blue, ids = { 176588 } },
	["Black Lotus"]         = { skill = 300, item = 13468, tex = "herb_lotus",    color = H.dark, ids = { 176589 } },
	["Demonsage"]           = { skill = 300, tex = "herb",          color = H.dark, ids = { 566786 } },  -- new in Forever
	["Marefoil"]            = { skill = 300, tex = "herb_bloom",    color = H.blue, ids = { 566788 } },  -- new in Forever
}
for name, info in pairs(HERBS) do
	info.herb = true
	ns.NODES[name] = info
end

-- Fishing pools, from Zephras' WoW Forever object database (group "Fishing
-- pools", checked 2026-12-11). fish = true marks them; item = the catch that
-- only that pool gives in quantity (the pin's icon, and how a pool's name in
-- another client language is learned: see Fishing.lua). No skill: any
-- Fishing can fish a pool. Wreckage, debris and Forever's Rubble give mixed loot.
local F = {
	water = { 0.40, 0.70, 1.00 },
	fire  = { 1.00, 0.55, 0.30 },
	sage  = { 0.55, 0.85, 0.70 },
	eel   = { 0.60, 0.75, 0.55 },
	odd   = { 0.80, 0.50, 0.95 },
	wreck = { 0.75, 0.65, 0.50 },
}
local POOLS = {
	["Oily Blackmouth School"]   = { item = 6358,  tex = "fish_school", color = F.water, ids = { 180582, 180664, 180682, 180750, 180900 } },
	["Firefin Snapper School"]   = { item = 6359,  tex = "fish_school", color = F.fire, ids = { 180657, 180683, 180752, 180902 } },
	["Sagefish School"]          = { item = 21071, tex = "fish_school", color = F.sage, ids = { 180656, 180663 } },
	["Greater Sagefish School"]  = { item = 21153, tex = "fish_school", color = F.sage, ids = { 180684 } },
	["School of Deviate Fish"]   = { item = 6522,  tex = "fish_school", color = F.odd, ids = { 180658 } },
	["Stonescale Eel Swarm"]     = { item = 13422, tex = "fish_school", color = F.eel, ids = { 180712 } },
	["Patch of Elemental Water"] = { item = 7070,  tex = "fish_water",  color = F.water, ids = { 180753 } },
	["Floating Wreckage"]        = { tex = "fish_wreckage", color = F.wreck, ids = { 180662, 180685, 180751, 180901 } },
	["Floating Debris"]          = { tex = "fish_wreckage", color = F.wreck, ids = { 180655 } },
	["Rubble"]                   = { tex = "fish_wreckage", color = F.wreck, ids = { 414658 } },  -- new in Forever
}
for name, info in pairs(POOLS) do
	info.skill, info.fish = 0, true
	ns.NODES[name] = info
end

local GENERIC = { skill = 0, tex = "unknown", color = { 0.8, 0.8, 0.8 } }
local PATH = "Interface\\AddOns\\VeinKeeper\\Icons\\"

-- object ID -> node name
ns.OBJECTS = {}
for name, info in pairs(ns.NODES) do
	for _, id in ipairs(info.ids) do ns.OBJECTS[id] = name end
end

function ns:NodeInfo(name)
	return name and self.NODES[name] or GENERIC
end

-- A treasure chest rather than a vein.
function ns:IsChest(name)
	local n = name and self.NODES[name]
	return n and n.chest or false
end

-- A spot of chests (its ores are all chests: a spot never mixes the two).
function ns:IsChestSpot(spot)
	return self:IsChest(spot.lastOre)
end

-- A fishing pool.
function ns:IsFish(name)
	local n = name and self.NODES[name]
	return n and n.fish or false
end

-- An herb rather than a vein.
function ns:IsHerb(name)
	local n = name and self.NODES[name]
	return n and n.herb or false
end

-- What a node is: "veins", "herbs" (ns.HERB_KEY), "fish" (ns.FISH_KEY, fishing
-- pools) or "chests" (ns.CHEST_KEY). A spot never mixes kinds, so a spot's
-- kind is its last node's.
ns.CHEST_KEY, ns.HERB_KEY, ns.FISH_KEY = "chests", "herbs", "fish"
function ns:Kind(name)
	local n = name and self.NODES[name]
	if n and n.chest then return self.CHEST_KEY end
	if n and n.herb then return self.HERB_KEY end
	if n and n.fish then return self.FISH_KEY end
	return "veins"
end

function ns:SpotKind(spot)
	return self:Kind(spot.lastOre)
end

-- The node name for a name as the game shows it: the English names directly,
-- other client languages through names learned when mining (the loot
-- window's object ID gives the node, the cast its local name). nil if unknown.
function ns:NodeName(shown)
	if not shown then return nil end
	if self.NODES[shown] then return shown end
	return self.db and self.db.names[shown]
end

-- The object ID in a "GameObject-0-...-<id>-<spawn>" GUID. Only that field
-- is read: the server and spawn fields around it may be obfuscated.
function ns:ObjectID(guid)
	if type(guid) ~= "string" or (issecretvalue and issecretvalue(guid)) then return nil end
	return tonumber(guid:match("^GameObject%-[^-]*%-[^-]*%-[^-]*%-[^-]*%-(%d+)%-"))
end

-- A node's name as this client shows it: the local name learned when mining
-- it (VeinKeeperDB.names), else the English name it's saved under.
function ns:NodeLabel(name)
	if name and self.db then
		for shown, english in pairs(self.db.names) do
			if english == name then return shown end
		end
	end
	return name
end

-- The game's own ore item icon when there is one (and /vk icons is on),
-- otherwise the drawn icon. Season of Discovery quest nodes have no ore item.
local itemIcons = {}
function ns:NodeIcon(name)
	local info = self:NodeInfo(name)
	if info.item and (not self.db or self.db.settings.gameIcons) then
		local icon = itemIcons[info.item]
		if not icon then
			icon = (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(info.item))
				or (GetItemIcon and GetItemIcon(info.item))
			itemIcons[info.item] = icon
		end
		if icon then return icon, true end
	end
	return PATH .. info.tex, false
end

ns.RING = PATH .. "ring"
