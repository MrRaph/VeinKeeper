-- The journal: when on (/vk log on), one line per thing that happens at a
-- saved spot, kept in VeinKeeperDB.log (the SavedVariables file) for looking
-- into how a zone's veins come and go: which spawn points take turns, how
-- many veins are up at once, how long a respawn takes.
--
-- A line: time;event;spot;map;x;y;ore;node;detail
--   time   - time() in seconds
--   event  - mine, seen, empty or visit
--   spot   - the spot's journal number (kept on the spot as spot.lid)
--   map    - uiMapID; x, y - the spot's position in % of that map
--   ore    - the node's name (English), if known
--   node   - object ID and spawn ID from the node's GUID, as id:spawn (mine)
--   detail - mine: new (a new spot), visit (a new vein), tap (another tap
--            of the same vein); seen: new, hover (minimap dot hovered), ring
--            (dot seen in a pin's ring); empty: checked (found empty by
--            /vk next or a route); visit: up+ / up- / early+ / early-
--            (likely back or not by its timer, then a vein or none)
--
-- Only the latest MAX lines are kept.
local _, ns = ...
local L = ns.L

local MAX = 5000
local SLACK = 500 -- trimmed in one go once this far over MAX

local function Node(guid)
	if not guid then return "" end
	local id, spawn = guid:match("^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)%-(%x+)$")
	return id and (id .. ":" .. spawn) or ""
end

-- Note `event` at `spot`; a no-op while the journal is off.
function ns:Log(event, spot, ore, guid, detail)
	local db = self.db
	if not (db and db.settings.log) then return end
	if not spot.lid then
		db.logSeq = (db.logSeq or 0) + 1
		spot.lid = db.logSeq
	end
	local log = db.log
	log[#log + 1] = ("%d;%s;%d;%s;%.2f;%.2f;%s;%s;%s"):format(time(), event, spot.lid, spot.map or "",
		(spot.x or 0) * 100, (spot.y or 0) * 100, ore or spot.lastOre or "", Node(guid), detail or "")
	if #log > MAX + SLACK then
		local keep = {}
		for i = #log - MAX + 1, #log do keep[#keep + 1] = log[i] end
		db.log = keep
	end
end

function ns:LogCommand(arg)
	local s, db = self.db.settings, self.db
	if arg == "on" or arg == "off" then
		s.log = arg == "on"
		self:Print(s.log and L["journal on: what happens at your spots is saved in VeinKeeper.lua (SavedVariables) at logout or /reload."]
			or L["journal off (its %d lines are kept; /vk log clear deletes them)."], #db.log)
	elseif arg == "clear" then
		wipe(db.log)
		self:Print(L["journal cleared."])
	else
		local first = db.log[1] and tonumber(db.log[1]:match("^(%d+)"))
		self:Print(L["journal %s: %d lines%s. /vk log on | off | clear"], s.log and L["on"] or L["off"], #db.log,
			first and L[", the oldest %s ago"]:format(self:FormatTime(time() - first)) or "")
	end
end
