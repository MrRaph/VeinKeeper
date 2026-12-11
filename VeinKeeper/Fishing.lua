-- Fishing pools (Oily Blackmouth School, Floating Wreckage...; the list is in
-- Data.lua). On until you turn them off (/vk fish or the settings window).
--
-- On WoW Forever a catch's loot always comes from the bobber, a pool's too,
-- and pools can't be soft-targeted: the only sign of a pool is its name in the
-- tooltip you hover. So a catch is saved as a pool when the pool's name was
-- under the cursor as you cast, or while the bobber was out. In another client
-- language the name is learned: a name hovered as you cast, on a world object
-- (not a unit), whose catch was a pool's own fish (Oily Blackmouth for an
-- Oily Blackmouth School...), is that pool's name from then on.
--
-- A pool gives several catches, and you don't hover it before each cast: a
-- cast with no pool named, landing within STAY_YARDS of the pool you caught
-- from in the last STAY_SEC, is at that pool.
--
-- A pool is out on the water, not where you stand: its position is taken
-- CAST_YARDS ahead of you as you cast, and averaged over your catches.
local _, ns = ...

local CAST_YARDS = 15 -- about how far ahead the bobber lands
local CATCH_WAIT = 30 -- seconds: a cast's catch comes within this (the bobber's life)
local STAY_YARDS = 25  -- a nameless cast this close to the last pool is at it
local STAY_SEC = 120  -- if that pool's last catch is this recent
local FISHING_SPELL = 7620
local BOBBER = 35591  -- the bobber's object ID: the source of every catch
local sin, cos, sqrt = math.sin, math.cos, math.sqrt

local FISHING
local cast -- the cast in progress: { at, name = pool, shown = other text hovered, map, x, y }
local last -- the last pool caught from: { spot, name, at = GetTime() }

-- pool's own catch (item ID) -> pool name
local POOL_OF = {}
for name, info in pairs(ns.NODES) do
	if info.fish and info.item then POOL_OF[info.item] = name end
end

-- The text under the cursor, if it's a world object's tooltip.
local function Hovered()
	if not (GameTooltip:IsShown() and GameTooltipTextLeft1) or GameTooltip:GetUnit() then return end
	local t = GameTooltipTextLeft1:GetText()
	if not t or (issecretvalue and issecretvalue(t)) or t == "" then return end
	return t
end

-- The pool a hovered text names, if any.
local function PoolNamed(text)
	local name = ns:NodeName(text)
	return name and ns:IsFish(name) and name or nil
end

-- Where the bobber lands: CAST_YARDS ahead of you.
local function Ahead()
	local mapID, x, y = ns:PlayerMapPos()
	if not mapID then return end
	local b = ns:Basis(mapID)
	local facing = GetPlayerFacing and GetPlayerFacing()
	if not (b and facing) then return mapID, x, y end
	local wx, wy = ns:MapToWorld(mapID, x, y)
	-- facing: radians anticlockwise from north
	wx, wy = ns:Offset(b, wx, wy, -sin(facing) * CAST_YARDS, -cos(facing) * CAST_YARDS)
	local px, py = ns:WorldToMap(b, wx, wy)
	if px < 0 or px > 1 or py < 0 or py > 1 then return mapID, x, y end -- off this map: where you stand
	return mapID, px, py
end

ns:On("PLAYER_LOGIN", function() FISHING = ns:SpellName(FISHING_SPELL) or "Fishing" end)

ns:On("UNIT_SPELLCAST_SENT", function(_, _, _, spellID)
	if not spellID or ns:SpellName(spellID) ~= FISHING then return end
	local mapID, x, y = Ahead()
	if not (mapID and ns.db.settings.fish) then
		cast = nil
		return
	end
	local text = Hovered()
	cast = { at = GetTime(), name = text and PoolNamed(text), map = mapID, x = x, y = y }
	if not cast.name then cast.shown = text end
end, "player")

-- The pool hovered while the bobber is out (only known names: the bobber's
-- own tooltip shows then too).
local hooked
ns:On("PLAYER_LOGIN", function()
	if hooked or not GameTooltip.HookScript then return end
	hooked = true
	GameTooltip:HookScript("OnShow", function()
		if not cast or cast.name or GetTime() - cast.at > CATCH_WAIT then return end
		local text = Hovered()
		cast.name = text and PoolNamed(text)
	end)
end)

-- The items in the loot window, and whether it's a catch.
local function Catch()
	local fishing = IsFishingLoot and IsFishingLoot()
	local items = {}
	for i = 1, GetNumLootItems() do
		if not fishing and GetLootSourceInfo then
			fishing = ns:ObjectID(GetLootSourceInfo(i)) == BOBBER
		end
		local link = GetLootSlotLink and GetLootSlotLink(i)
		local _, _, qty = GetLootSlotInfo(i)
		local item = link and not (issecretvalue and issecretvalue(link)) and tonumber(link:match("item:(%d+)"))
		if item and type(qty) == "number" and qty > 0 then items[item] = (items[item] or 0) + qty end
	end
	return fishing, items
end

ns:On("LOOT_READY", function()
	local c = cast
	if not c or GetTime() - c.at > CATCH_WAIT or not GetNumLootItems then return end
	local fishing, items = Catch()
	if not fishing then return end
	cast = nil -- one catch a cast
	local name = c.name
	if not name and last and GetTime() - last.at <= STAY_SEC and last.spot.wx then
		-- no name: the pool you're fishing, if the cast landed by it
		local wx, wy, inst = ns:MapToWorld(c.map, c.x, c.y)
		local s = last.spot
		if wx and inst == s.inst and sqrt((wx - s.wx) ^ 2 + (wy - s.wy) ^ 2) <= STAY_YARDS then name = last.name end
	end
	if not name and c.shown then
		-- an unknown name hovered as you cast, and a pool's own fish: that pool
		for item in pairs(items) do
			local pool = POOL_OF[item]
			if pool and not ns.NODES[c.shown] and not ns.db.names[c.shown] then
				ns.db.names[c.shown] = pool
				name = pool
				break
			end
		end
	end
	if not name or not ns.db.settings.fish then return end
	local spot = ns:Record(name, nil, c.map, c.x, c.y)
	if spot then
		last = { spot = spot, name = name, at = GetTime() } ns:AddYield(name, tostring(spot) .. ":" .. spot.visits, items) end
end)
