-- Treasure chests (Battered Chest, Solid Chest, footlockers...; the list is
-- in Data.lua). Off until you turn it on (/vk chests or the settings window).
--
-- A chest is saved when you open it: the loot window's source is a chest
-- VeinKeeper knows (by its object ID, so in any client language). From then
-- on it's a spot like a vein's: a pin with a freshness ring, a learned
-- respawn time, its loot counted (Yield.lua), its visits counted
-- (Pool.lua), on farm routes and /vk next. Chests and veins are never
-- merged into one spot.
--
-- Classic-style chests often come back at another spawn point of their
-- camp rather than where they were; /vk pool measures how far a chest
-- spot's timer can be trusted.
local _, ns = ...

ns:On("LOOT_READY", function()
	if not (ns.db.settings.chests and GetLootSourceInfo and GetNumLootItems) then return end
	local guid, name
	for i = 1, GetNumLootItems() do
		local source = GetLootSourceInfo(i)
		local id = ns:ObjectID(source)
		local node = id and ns.OBJECTS[id]
		-- only loot from one chest (not a mob, a vein, or several sources)
		if not (node and ns:IsChest(node)) or (guid and source ~= guid) then return end
		guid, name = source, node
	end
	-- the same chest's window again (closed and reopened) is the same visit:
	-- Record tells by the GUID
	if guid then ns:Record(name, guid) end
end)
