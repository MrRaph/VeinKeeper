-- The respawn window (/vk panel): a small movable box listing the spawn
-- groups and lone spots around you, nearest likely-up first, then by how
-- soon they're likely back.
--
-- A row per spawn group drawn on the minimap (shared, or not known yet),
-- else per spot:
--   shared group  - the best chance of a vein in it, or its next respawn
--   unsure group  - by each spot's own timer: how many are likely up, or
--                   the soonest back
--   spot          - likely up, or back in
--
-- The fight advice (Fight.lua) takes the first line while it has something
-- to say; with the list off, the window shows just that line.
--
-- Cost: a once-a-second update while the window or the fight advice is on.
local _, ns = ...
local L = ns.L

local floor, max, min, sort = math.floor, math.max, math.min, table.sort

local TICK = 1
local MAX_ROWS = 10
local ROW_H, PAD, WIDTH = 14, 6, 270

local function Hex(r, g, b)
	return ("|cff%02x%02x%02x"):format(floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5))
end

-- The ore most of a group's spots last had.
local function MainOre(spots)
	local n, best = {}, nil
	for _, s in ipairs(spots) do
		n[s.lastOre] = (n[s.lastOre] or 0) + 1
		if not best or n[s.lastOre] > n[best] then best = s.lastOre end
	end
	return best
end

-- Rows for spots within r yards of a world position: { label, state,
-- r, g, b, d (yd), wait (s, 0 when worth going now), n (spots) }, sorted.
function ns:PanelRows(wx, wy, inst, r)
	local rows, done = {}, {}
	local function Dist(s) return ((s.wx - wx) ^ 2 + (s.wy - wy) ^ 2) ^ 0.5 end
	for _, spot in ipairs(self:SpotsNear(wx, wy, inst, r)) do
		local g = self:SpawnGroup(spot)
		local cr, cg, cb
		if g then cr, cg, cb = self:GroupDraw(g) end
		if cr then
			if not done[g] then
				done[g] = true
				local row = { n = #g.spots, d = math.huge }
				local spots = {}
				for _, s in ipairs(g.spots) do
					if self:IsShown(s) then spots[#spots + 1] = s end
				end
				for _, s in ipairs(spots) do row.d = min(row.d, Dist(s)) end
				row.label = ("%s (%d)"):format(self:NodeLabel(MainOre(spots)), #spots)
				local _, atOnce, nextBack = self:PoolInfo(spot)
				if atOnce then
					-- shared: the best chance, or the group's next respawn
					local best = 0
					for _, s in ipairs(spots) do best = max(best, self:Chance(s) or 0) end
					if best > 0 then
						row.wait = 0
						row.state = best >= 1 and L["up"] or L["%d%% chance"]:format(floor(best * 100 + 0.5))
					else
						row.wait = nextBack or 60
						row.state = L["in %s"]:format(self:FormatTime(row.wait))
					end
					row.r, row.g, row.b = cr, cg, cb
				else
					-- not known yet: each spot by its own timer
					local up, soon, soonSpot = 0, nil, nil
					for _, s in ipairs(spots) do
						local w = self:WaitChecked(s)
						if w <= 0 then
							up = up + 1
						elseif not soon or w < soon then
							soon, soonSpot = w, s
						end
					end
					if up > 0 then
						row.wait, row.state = 0, L["%d of %d up"]:format(up, #spots)
						row.r, row.g, row.b = 0.2, 1, 0.2
					else
						row.wait, row.state = soon or 0, L["in %s"]:format(self:FormatTime(soon or 0))
						row.r, row.g, row.b = self:Freshness(soonSpot or spots[1])
					end
				end
				rows[#rows + 1] = row
			end
		else
			local w = self:WaitChecked(spot)
			local row = { n = 1, d = Dist(spot), label = self:NodeLabel(self:DisplayOre(spot)) }
			row.r, row.g, row.b = self:Freshness(spot)
			if w <= 0 then
				row.wait, row.state = 0, L["up"]
			else
				row.wait, row.state = w, L["in %s"]:format(self:FormatTime(w))
			end
			rows[#rows + 1] = row
		end
	end
	sort(rows, function(a, b)
		if (a.wait <= 0) ~= (b.wait <= 0) then return a.wait <= 0 end
		if a.wait <= 0 then return a.d < b.d end
		if a.wait ~= b.wait then return a.wait < b.wait end
		return a.d < b.d
	end)
	return rows
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------
local frame

local function Place()
	frame:ClearAllPoints()
	-- where it was dragged; else where the fight advice line was (it's
	-- shown here now)
	local p = ns.db.settings.panelPos
	if type(p) ~= "table" then p = ns.db.settings.fightPos end
	if type(p) == "table" then
		frame:SetPoint(p[1], UIParent, p[2], p[3], p[4])
	else
		frame:SetPoint("TOPRIGHT", Minimap, "BOTTOMRIGHT", 0, -60)
	end
end

local function Line(i)
	local row = frame.lines[i]
	if row then return row end
	row = {}
	row.left = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	row.left:SetPoint("TOPLEFT", PAD, -PAD - i * ROW_H)
	row.left:SetJustifyH("LEFT")
	row.right = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	row.right:SetPoint("TOPRIGHT", -PAD, -PAD - i * ROW_H)
	row.right:SetJustifyH("RIGHT")
	frame.lines[i] = row
	return row
end

local function Frame()
	if frame then return frame end
	frame = CreateFrame("Frame", "VeinKeeperPanel", UIParent)
	frame:SetSize(WIDTH, ROW_H * 2 + PAD * 2)
	frame:SetFrameStrata("LOW")
	frame:SetMovable(true)
	frame:SetClampedToScreen(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local point, _, rel, x, y = self:GetPoint()
		if point then ns.db.settings.panelPos = { point, rel, x, y } end
	end)
	local bg = frame:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(0, 0, 0, 0.6)
	frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	frame.title:SetPoint("TOPLEFT", PAD, -PAD)
	frame.lines = {}
	Place()
	frame:Hide()
	return frame
end

-- testing hook: the window's text, line by line
function ns:PanelText()
	if not (frame and frame.vkShown) then return end
	local out = {}
	for _, row in ipairs(frame.lines) do
		if row.shown then out[#out + 1] = row.leftText .. " | " .. row.rightText end
	end
	return out
end

local function SetLine(i, left, right)
	local row = Line(i)
	row.left:SetText(left)
	row.right:SetText(right)
	row.leftText, row.rightText, row.shown = left, right, true
	row.left:Show()
	row.right:Show()
end

-- Shown while the window is on, or the fight advice is and has something
-- to say: the advice first, then the rows.
function ns:UpdatePanel()
	local s = self.db.settings
	local fightText = s.fightAdvice and self:FightText()
	if not (s.panel or fightText) then
		if frame then
			frame:Hide()
			frame.vkShown = false
		end
		return
	end
	local f = Frame()
	local mapID = self:PlayerMapPos()
	local info = mapID and C_Map.GetMapInfo(mapID)
	f.title:SetText("VeinKeeper" .. (info and info.name and (": " .. info.name) or ""))
	local n, width = 0, WIDTH
	if fightText then
		n = 1
		SetLine(1, fightText, "")
		local w = f.lines[1].left.GetStringWidth and f.lines[1].left:GetStringWidth()
		if type(w) == "number" and w > 0 then width = max(width, w + PAD * 2) end
	end
	if s.panel then
		local wx, wy, inst = self:PlayerWorld()
		local listed = 0
		if wx then
			for _, row in ipairs(self:PanelRows(wx, wy, inst, s.panelYards)) do
				if listed >= MAX_ROWS then break end
				listed, n = listed + 1, n + 1
				SetLine(n, ("%s |cffa0a0a0%s|r"):format(row.label, L["%d yd"]:format(floor(row.d))),
					Hex(row.r, row.g, row.b) .. row.state .. "|r")
			end
		end
		if listed == 0 then
			n = n + 1
			SetLine(n, "|cffa0a0a0" .. L["no saved spots within %d yd"]:format(s.panelYards) .. "|r", "")
		end
	end
	for i = n + 1, #f.lines do
		local row = f.lines[i]
		row.left:Hide()
		row.right:Hide()
		row.shown = false
	end
	f:SetSize(width, ROW_H * (n + 1) + PAD * 2)
	f:Show()
	f.vkShown = true
end

ns:On("PLAYER_LOGIN", function()
	C_Timer.NewTicker(TICK, function()
		local st = ns.db.settings
		if not (st.panel or st.fightAdvice) then
			if frame and frame.vkShown then
				frame:Hide()
				frame.vkShown = false
			end
			return
		end
		if ns.cpu then ns:Timed("respawn window (every 1 s)", ns.UpdatePanel, ns) else ns:UpdatePanel() end
	end)
end)
