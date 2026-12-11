-- /vk zones [ore]: where to farm. Ranks the zones you have spots in by what a
-- farm loop through them would give an hour, from what VeinKeeper already
-- knows: the spots you can mine there (with the ore filter or the ore asked
-- for), each one's respawn time, and the average ore a visit.
--
-- A lap is the farm route's loop (see Route.lua) ridden at LAP_SPEED, plus
-- MINE_SEC at every stop. Each spot gives a vein every lap, or every respawn
-- if the lap is quicker than that:
--   veins an hour = sum over spots of 3600 / max(lap, respawn)
-- and ore an hour weighs each spot by its vein type's ore a visit. Rough by
-- design (no paths round hills, no other miners): it's for comparing zones.
local _, ns = ...
local L = ns.L

local floor, max, min = math.floor, math.max, math.min

local LAP_SPEED = 11    -- yd/s: riding a 60% mount
local MINE_SEC = 6      -- a stop: getting off the path, mining, looting
local MIN_YIELD = 3     -- visits before a vein type's ore a visit counts
local FULL_PASSES = 80  -- zones with more spots get a quicker, rougher loop
local SHOW = 8

-- Ore a visit of `item` from a node type, from its yield counts; nil until
-- it has MIN_YIELD visits.
local function PerVisit(name, item)
	local y = ns.db.yield[name]
	local e = y and y.v >= MIN_YIELD and item and y.i[item]
	return e and e[1] / y.v or nil
end

-- The node at a spot that counts: one of `key`'s, or the one its pin shows.
-- Chests, herbs and fishing pools only count when asked for (/vk zones
-- chests, /vk zones herbs, /vk zones fish, or one of them).
local function KeyKind(key)
	if key == ns.CHEST_KEY or key == ns.HERB_KEY or key == ns.FISH_KEY then return key end
	for name, info in pairs(ns.NODES) do
		if key and (info.item == key or name == key) then return ns:Kind(name) end
	end
	return "veins"
end

local function NodeAt(spot, key)
	if ns:SpotKind(spot) ~= KeyKind(key) then return end
	if not key or key == ns.HERB_KEY or key == ns.FISH_KEY then return ns:DisplayOre(spot) end
	if ns:OreKey(spot.lastOre) == key and not ns.db.ignore[spot.lastOre] then return spot.lastOre end
	for name in pairs(spot.ores) do
		if ns:OreKey(name) == key and not ns.db.ignore[name] then return name end
	end
end

-- One zone's figures: { map, name, n, lap, veins, ore, guessed }. ore is
-- nil when no vein type there has yield counts for the item.
local function Zone(mapID, list, key)
	local n = #list
	local points = {}
	for i, e in ipairs(list) do points[i] = e.spot end
	local lapYards = 0
	if n > 1 then
		local loop = ns.OrderLoop(points, points[1].wx, points[1].wy, n <= FULL_PASSES and nil or 2)
		lapYards = ns.LoopLength(loop)
	end
	local lap = lapYards / LAP_SPEED + MINE_SEC * n
	-- an item's ore a visit where a vein type has no counts yet: the average
	-- of the types that do
	local item = type(key) == "number" and key or nil
	local known, sum = 0, 0
	if item then
		for _, e in ipairs(list) do
			local q = PerVisit(e.node, item)
			if q then known, sum = known + 1, sum + q end
		end
	end
	local veins, ore, guessed = 0, nil, false
	for _, e in ipairs(list) do
		local rate = 3600 / max(lap, ns:SpotRespawn(e.spot))
		veins = veins + rate
		if known > 0 then
			local q = PerVisit(e.node, item)
			if not q then q, guessed = sum / known, true end
			ore = (ore or 0) + rate * q
		end
	end
	local info = C_Map.GetMapInfo(mapID)
	return { map = mapID, name = info and info.name or ("map " .. mapID), n = n, lap = lap,
		veins = veins, ore = ore, guessed = guessed }
end

-- Every zone with spots you can mine, best first.
function ns:RankZones(key)
	local byMap = {}
	for _, s in ipairs(self.db.spots) do
		if s.wx and s.map and self:IsShown(s) and self:CanMine(s) then
			local node = NodeAt(s, key)
			if node then
				local list = byMap[s.map]
				if not list then
					list = {}
					byMap[s.map] = list
				end
				list[#list + 1] = { spot = s, node = node }
			end
		end
	end
	local zones, anyOre = {}, false
	for mapID, list in pairs(byMap) do
		local z = Zone(mapID, list, key)
		zones[#zones + 1] = z
		if z.ore then anyOre = true end
	end
	table.sort(zones, function(a, b)
		if anyOre and (a.ore or 0) ~= (b.ore or 0) then return (a.ore or 0) > (b.ore or 0) end
		if a.veins ~= b.veins then return a.veins > b.veins end
		return a.name < b.name
	end)
	return zones
end

function ns:PrintZones(arg)
	local key = self.db.settings.only or nil
	if arg and arg ~= "" then
		key = self:ResolveOreKey(arg)
		if not key then return self:Print(L["no saved spots for \"%s\"."], arg) end
	end
	local zones = self:RankZones(key)
	if #zones == 0 and not key and self.db.settings.herbs then
		-- no veins: an herbalist's herbs
		key = self.HERB_KEY
		zones = self:RankZones(key)
	end
	if #zones == 0 then
		return self:Print(L["no zone has saved spots you can mine yet."])
	end
	local label = key and self:OreLabel(key)
	if label then
		self:Print(L["best zones for %s (a loop through the spots you can mine, riding):"], label)
	else
		self:Print(L["best zones (a loop through the spots you can mine, riding):"])
	end
	local here = C_Map.GetBestMapForUnit("player")
	for i = 1, min(SHOW, #zones) do
		local z = zones[i]
		local parts = {
			z.n == 1 and L["1 spot"] or L["%d spots"]:format(z.n),
			L["lap %s"]:format(self:FormatTime(z.lap)),
			(key == self.CHEST_KEY and L["~%d chests an hour"] or KeyKind(key) == self.HERB_KEY and L["~%d herbs an hour"]
				or KeyKind(key) == self.FISH_KEY and L["~%d pools an hour"]
				or L["~%d veins an hour"]):format(floor(z.veins + 0.5)),
		}
		if z.ore then
			parts[#parts + 1] = (z.guessed and L["~%d %s an hour (partly guessed)"] or L["~%d %s an hour"])
				:format(floor(z.ore + 0.5), label)
		end
		local name = z.map == here and ("|cff40ff40" .. z.name .. "|r") or z.name
		print(("  %d. %s: %s"):format(i, name, table.concat(parts, ", ")))
	end
	if #zones > SHOW then print("  " .. L["and %d more zones."]:format(#zones - SHOW)) end
	if key and not zones[1].ore then
		print("  " .. L["mine a few veins of it and ore an hour shows too."])
	end
end
