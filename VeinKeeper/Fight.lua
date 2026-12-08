-- Fight advice: while you wait near saved spots for veins to come back, is
-- there time to kill something first, or would the fight still be going
-- when a vein respawns (and someone else could take it)?
--
-- VeinKeeper times your fights (from entering combat to leaving it; the last
-- FIGHTS_KEEP, VeinKeeperDB.fights) and takes a long one, the upper quartile,
-- so most fights are shorter. Then, for the spots you can mine within
-- NEAR_YARDS:
--   "up"   one is likely back now: mine it before you pull anything;
--   "ok"   the soonest is back later than a fight plus MARGIN: go ahead;
--   "hold" the soonest is back sooner: wait for it, or the fight overlaps.
-- A small movable line under the minimap shows it while there are spots
-- around you (drag to move it), and targeting a monster you could attack
-- when it says "up" or "hold" warns you once in chat. /vk fight prints it;
-- /vk fight on | off turns it all on or off.
--
-- Cost: a once-a-second check of the spots around you while it's on.
local _, ns = ...
local L = ns.L

local floor, max, min = math.floor, math.max, math.min

local NEAR_YARDS = 150
local MARGIN = 10        -- s between the end of a fight and a respawn
local HORIZON = 600      -- s: a vein further off than this is never a reason to wait
local FIGHTS_KEEP, FIGHTS_MIN = 20, 3
local DEFAULT_FIGHT = 30 -- s until FIGHTS_MIN fights are timed
local SHORTEST, LONGEST = 3, 600 -- s: shorter or longer "fights" aren't kept
local WARN_GAP = 15      -- s between two warnings on targeting
local TICK = 1

local function Now() return GetTime and GetTime() or time() end

local function Secret(v) return issecretvalue and issecretvalue(v) end

---------------------------------------------------------------------------
-- Fight times
---------------------------------------------------------------------------
local fightStart

ns:On("VK_LOADED", function()
	ns.db.fights = ns.db.fights or {}
end)

ns:On("PLAYER_REGEN_DISABLED", function() fightStart = Now() end)

ns:On("PLAYER_REGEN_ENABLED", function()
	if not fightStart then return end
	local sec = Now() - fightStart
	fightStart = nil
	if sec < SHORTEST or sec > LONGEST or (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")) then return end
	local list = ns.db.fights
	list[#list + 1] = floor(sec + 0.5)
	if #list > FIGHTS_KEEP then table.remove(list, 1) end
end)

-- Seconds a fight of yours takes (a long one: the upper quartile of the
-- recent ones), and how many fights it's from (0: the default).
function ns:FightTime()
	local list = self.db.fights
	if #list < FIGHTS_MIN then return DEFAULT_FIGHT, 0 end
	local sorted = {}
	for i, v in ipairs(list) do sorted[i] = v end
	table.sort(sorted)
	return sorted[min(#sorted, floor(#sorted * 3 / 4) + 1)], #sorted
end

---------------------------------------------------------------------------
-- The advice
---------------------------------------------------------------------------
-- state ("up", "ok" or "hold"; nil with no spots around), the spot it's
-- about, seconds until that spot is back (0 when up), its distance, the
-- fight time used.
function ns:FightAdvice()
	local wx, wy, inst = self:PlayerWorld()
	if not wx then return end
	local fight = self:FightTime()
	local upSpot, upD, soonSpot, soonWait, soonD
	for _, spot in ipairs(self:SpotsNear(wx, wy, inst, NEAR_YARDS)) do
		if (spot.last or spot.seenAt) and self:CanMine(spot) then
			local d = ((spot.wx - wx) ^ 2 + (spot.wy - wy) ^ 2) ^ 0.5
			local wait = self:WaitChecked(spot)
			-- a pooled spot that only might have a vein: count on its group's
			-- next respawn instead (none due: every vein is accounted for)
			local chance = self:Chance(spot)
			if wait <= 0 and chance and chance < 0.5 then
				wait = select(3, self:PoolInfo(spot)) or HORIZON + 1
			end
			if wait <= 0 then
				if not upD or d < upD then upSpot, upD = spot, d end
			elseif not soonWait or wait < soonWait then
				soonSpot, soonWait, soonD = spot, wait, d
			end
		end
	end
	if upSpot then return "up", upSpot, 0, upD, fight end
	if not soonSpot then return end
	if soonWait > min(HORIZON, fight + MARGIN) then return "ok", soonSpot, soonWait, soonD, fight end
	return "hold", soonSpot, soonWait, soonD, fight
end

local COLORS = { up = "|cff40ff40", ok = "|cff40ff40", hold = "|cffffa020" }

-- The advice as one line of text, or nil.
function ns:FightText()
	local state, spot, wait, d, fight = self:FightAdvice()
	if not state then return end
	local ore = self:NodeLabel(self:DisplayOre(spot))
	local text
	if state == "up" then
		text = L["Mine first: %s likely back, %d yd"]:format(ore, floor(d))
	elseif state == "ok" then
		text = L["Fight OK: next %s in %s (a fight ~%s)"]:format(ore, self:FormatTime(wait), self:FormatTime(fight))
	else
		text = L["Hold: %s back in %s (a fight ~%s)"]:format(ore, self:FormatTime(wait), self:FormatTime(fight))
	end
	return COLORS[state] .. text .. "|r", state
end

function ns:PrintFight()
	local text = self:FightText()
	if text then
		self:Print(text)
	else
		self:Print(L["no saved spot you can mine within %d yd: nothing to wait for."], NEAR_YARDS)
	end
	local sec, n = self:FightTime()
	if n > 0 then
		print("  " .. L["your fights: ~%s or less, 3 times in 4 (%d timed)"]:format(self:FormatTime(sec), n))
	else
		print("  " .. L["your fights: ~%s until %d are timed"]:format(self:FormatTime(sec), FIGHTS_MIN))
	end
end

---------------------------------------------------------------------------
-- Warning when you target a monster at the wrong moment
---------------------------------------------------------------------------
local lastWarn

local function Attackable()
	if not (UnitExists and UnitCanAttack) then return false end
	local ok, exists = pcall(UnitExists, "target")
	if not ok or Secret(exists) or not exists then return false end
	local ok2, can = pcall(UnitCanAttack, "player", "target")
	if not ok2 or Secret(can) or not can then return false end
	if UnitIsDead then
		local ok3, dead = pcall(UnitIsDead, "target")
		if ok3 and not Secret(dead) and dead then return false end
	end
	return true
end

local function InCombat()
	return UnitAffectingCombat and UnitAffectingCombat("player")
end

ns:On("PLAYER_TARGET_CHANGED", function()
	if not (ns.db and ns.db.settings.fightAdvice) or InCombat() or not Attackable() then return end
	local now = Now()
	if lastWarn and now - lastWarn < WARN_GAP then return end
	local state, spot, wait, d, fight = ns:FightAdvice()
	if state ~= "up" and state ~= "hold" then return end
	lastWarn = now
	local ore = ns:NodeLabel(ns:DisplayOre(spot))
	if state == "up" then
		ns:Print(L["careful: %s is likely back %d yd away; mine it before this fight."], ore, floor(d))
	else
		ns:Print(L["careful: %s is back in %s, %d yd away, and a fight takes you ~%s."], ore, ns:FormatTime(wait),
			floor(d), ns:FormatTime(fight))
	end
end)

---------------------------------------------------------------------------
-- The line under the minimap
---------------------------------------------------------------------------
local frame

local function Place()
	frame:ClearAllPoints()
	local p = ns.db.settings.fightPos
	if type(p) == "table" then
		frame:SetPoint(p[1], UIParent, p[2], p[3], p[4])
	else
		frame:SetPoint("TOP", Minimap, "BOTTOM", 0, -28)
	end
end

local function Frame()
	if frame then return frame end
	frame = CreateFrame("Frame", "VeinKeeperFightAdvice", UIParent)
	frame:SetSize(240, 20)
	frame:SetFrameStrata("LOW")
	frame:SetMovable(true)
	frame:SetClampedToScreen(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local point, _, rel, x, y = self:GetPoint()
		if point then ns.db.settings.fightPos = { point, rel, x, y } end
	end)
	local bg = frame:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(0, 0, 0, 0.45)
	frame.text = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	frame.text:SetPoint("CENTER")
	Place()
	frame:Hide()
	return frame
end

local function Tick()
	if not ns.db.settings.fightAdvice then
		if frame then frame:Hide() end
		return
	end
	local text = ns:FightText()
	if not text then
		if frame then frame:Hide() end
		return
	end
	local f = Frame()
	f.text:SetText(text)
	local w = f.text.GetStringWidth and f.text:GetStringWidth()
	if type(w) == "number" and w > 0 then f:SetWidth(max(120, w + 16)) end
	f:Show()
end

ns:On("PLAYER_LOGIN", function()
	C_Timer.NewTicker(TICK, function()
		if ns.cpu then ns:Timed("fight advice (every 1 s)", Tick) else Tick() end
	end)
end)
