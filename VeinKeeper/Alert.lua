-- Pass alert: a chat line (and a sound) when you come within alertYards of a
-- saved spot that's likely back, so you can turn off for it while you're
-- out for something else. It names the nearest one, its distance and which
-- way it is.
--
-- Only spots you can mine that pass the ore filter, that you've mined or
-- seen yourself (not untouched imports), and that aren't a stop of a farm
-- route (the route already leads there). A spot alerts once until it's mined
-- again or a respawn time has passed; at most one alert every GAP seconds.
--
-- Cost: a once-a-second check that returns at once while you stand still
-- or with alerts off.
local _, ns = ...
local L = ns.L

local floor, max, atan2, pi = math.floor, math.max, math.atan2 or math.atan, math.pi

local TICK = 1
local GAP = 10       -- s between two alerts
local CLOSE = 20     -- yd: already there, no need to say
local MIN_AGAIN = 600 -- s: never alert the same spot again sooner than this

local alertedLast = setmetatable({}, { __mode = "k" }) -- spot -> its `last` when it alerted
local alertedAt = setmetatable({}, { __mode = "k" })   -- spot -> time() it alerted
local lastX, lastY, lastAlert

local function Busy()
	return UnitOnTaxi("player") or (UnitAffectingCombat and UnitAffectingCombat("player"))
		or (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player"))
end

local function Due(spot, now)
	local at = alertedAt[spot]
	if not at then return true end
	if alertedLast[spot] ~= (spot.last or 0) then return true end -- mined since
	return now - at > max(MIN_AGAIN, ns:SpotRespawn(spot))
end

local function Mark(spot, now)
	alertedAt[spot], alertedLast[spot] = now, spot.last or 0
end

local DIRS = { L["north"], L["north-east"], L["east"], L["south-east"], L["south"], L["south-west"], L["west"],
	L["north-west"] }

-- Compass direction from the player to a spot, along the zone map's axes.
local function Direction(b, wx, wy, spot)
	local east, south = ns:Delta(b, wx, wy, spot.wx, spot.wy)
	local angle = atan2(east, -south) -- 0 = north, clockwise
	local i = floor(angle / (pi / 4) + 0.5) % 8
	return DIRS[i + 1]
end

local function Sound()
	if not (ns.db.settings.alertSound and PlaySound and SOUNDKIT) then return end
	local kit = SOUNDKIT.MAP_PING or SOUNDKIT.IG_MINIMAP_OPEN
	if kit then pcall(PlaySound, kit, "Master") end
end

local function Tick()
	local s = ns.db.settings
	if not s.alert then return end
	local wx, wy, inst, b = ns:PlayerWorld()
	if not wx or Busy() then return end
	if wx == lastX and wy == lastY then return end
	lastX, lastY = wx, wy
	local now = time()
	if lastAlert and now - lastAlert < GAP then return end
	local best, bestD
	local due = {}
	for _, spot in ipairs(ns:SpotsNear(wx, wy, inst, s.alertYards)) do
		if (spot.last or spot.seenAt) and ns:CanMine(spot) and not ns:RouteStop(spot)
			and ns:WaitChecked(spot) <= 0 and (ns:Chance(spot) or 1) >= 0.5 and Due(spot, now) then
			local dx, dy = spot.wx - wx, spot.wy - wy
			local d = (dx * dx + dy * dy) ^ 0.5
			if d < CLOSE then
				Mark(spot, now) -- you're at it already
			else
				due[#due + 1] = spot
				if not bestD or d < bestD then best, bestD = spot, d end
			end
		end
	end
	if not best then return end
	for _, spot in ipairs(due) do Mark(spot, now) end
	local more = #due - 1
	lastAlert = now
	local ore = ns:NodeLabel(ns:DisplayOre(best))
	local dir = b and Direction(b, wx, wy, best)
	if dir then
		ns:Print(L["likely back nearby: %s, %d yd %s."], ore, floor(bestD), dir)
	else
		ns:Print(L["likely back nearby: %s, %d yd."], ore, floor(bestD))
	end
	if more == 1 then
		ns:Print(L["and 1 more within %d yd."], s.alertYards)
	elseif more > 1 then
		ns:Print(L["and %d more within %d yd."], more, s.alertYards)
	end
	Sound()
end

ns:On("PLAYER_LOGIN", function()
	C_Timer.NewTicker(TICK, function()
		if ns.cpu then ns:Timed("pass alert (every 1 s)", Tick) else Tick() end
	end)
end)
