-- Spawn groups: nearby spots that share their veins. On some servers a
-- mined vein doesn't come back where it was but at a random free spawn
-- point of its group, so a spot's own timer says little. Pool.lua measures
-- whether that happens; this file predicts from it.
--
-- A group: saved veins (of any ore: a zone's spawn points often take turns
-- between ores; chests apart) linked by chains of spots within the link
-- distance (setting poolLink) of each other.
-- It's treated as pooled when your visits there (or, before there are
-- enough, to every spot of its types) show that a spot's timer hardly
-- changes the odds of finding a vein. Otherwise every spot keeps its timer.
--
-- In a pooled group, at any moment:
--  * active: how many veins the group holds at once, at least. The most
--    spots mined within one respawn time after a quiet spell (no mining for
--    a respawn time before it, so none of them was a respawn), or the veins
--    up or waiting to respawn now, whichever is more.
--  * pending: veins mined less than a respawn time ago; each comes back,
--    somewhere in the group, a respawn time after it was mined.
--  * a spot is known empty if mined or found empty since the last respawn
--    in the group, and known up if its dot was seen since it was mined.
--  * the veins not accounted for (active - pending - known up) are spread
--    evenly over the spots not known either way: that's each one's chance.
-- A spot with a chance is worth checking now (wait 0); one without waits
-- for the group's next respawn.
local _, ns = ...
local L = ns.L

local floor, max, min, sort = math.floor, math.max, math.min, table.sort

local LOCAL_N = 5     -- visits each way before a group's own visits decide
local MIN_WAIT = 60   -- a known-empty spot with no respawn due: check again then

local groups      -- spot -> group, rebuilt when spots change
local nextDue     -- the soonest respawn a group's state is waiting for
local stateAt, gen = {}, 0 -- per group: { gen, second, state }

local function Kind(s)
	return ns:IsChest(s.lastOre) and ns.CHEST_KEY or "veins"
end

local builtLink -- the link distance the groups were built with

local function Build()
	groups, builtLink = {}, ns.db.settings.poolLink
	wipe(stateAt)
	local parent = {}
	local function Root(s)
		while parent[s] ~= s do
			parent[s] = parent[parent[s]]
			s = parent[s]
		end
		return s
	end
	local list, order = {}, {}
	for i, s in ipairs(ns.db.spots) do
		if s.wx and s.lastOre then
			parent[s], order[s] = s, i
			list[#list + 1] = s
		end
	end
	-- every pair of linked spots, shortest first: joining them in that
	-- order keeps the links of a minimum spanning tree (drawn on the minimap)
	local pairs_ = {}
	for _, s in ipairs(list) do
		local kind = Kind(s)
		for _, t in ipairs(ns:SpotsAround(s.wx, s.wy, s.inst, ns.db.settings.poolLink)) do
			if order[t] and order[t] > order[s] and Kind(t) == kind then
				pairs_[#pairs_ + 1] = { s, t, (s.wx - t.wx) ^ 2 + (s.wy - t.wy) ^ 2 }
			end
		end
	end
	sort(pairs_, function(a, b) return a[3] < b[3] end)
	local links = {}
	for _, e in ipairs(pairs_) do
		local a, b = Root(e[1]), Root(e[2])
		if a ~= b then
			parent[b] = a
			links[#links + 1] = e
		end
	end
	local byRoot = {}
	for _, s in ipairs(list) do
		local r = Root(s)
		local g = byRoot[r]
		if not g then
			g = { spots = {}, kind = Kind(s), links = {} }
			byRoot[r] = g
		end
		g.spots[#g.spots + 1] = s
		groups[s] = g
	end
	for _, e in ipairs(links) do
		local l = groups[e[1]].links
		l[#l + 1] = e
	end
end

ns:On("VK_DATA", function() groups = nil wipe(stateAt) end)
-- a spot found empty changes its whole group's chances: every pin (minimap
-- and world map alike) is restyled at once, so the group's colours agree
ns:On("VK_EMPTY", function()
	gen = gen + 1
	ns:Restyle()
end)
ns:On("VK_MINED", function() gen = gen + 1 end)
ns:On("VK_LOADED", function() groups = nil end)

function ns:SpawnGroup(spot)
	if not groups or builtLink ~= ns.db.settings.poolLink then Build() end
	return groups[spot]
end

-- Visits to a group's own spots: up hits, up visits, early hits, early visits.
local function LocalCounts(g)
	local t = { 0, 0, 0, 0 }
	for _, s in ipairs(g.spots) do
		if s.pv then
			for i = 1, 4 do t[i] = t[i] + s.pv[i] end
		end
	end
	return t
end

-- "pool", "mixed", "fixed" or nil (not enough visits), and whether it's
-- from the group's own visits.
function ns:GroupMode(g)
	local c = LocalCounts(g)
	local lean = self.PoolLean(c[1], c[2], c[3], c[4], LOCAL_N, LOCAL_N)
	if lean then return lean, true end
	-- every respawn group of types in it, from all your visits
	local sum, seen = { 0, 0, 0, 0 }, {}
	for _, s in ipairs(g.spots) do
		local key = self:RespawnGroup(s.lastOre)[1]
		if not seen[key] then
			seen[key] = true
			local cnt = self:PoolCounts(s.lastOre)
			for i = 1, 4 do sum[i] = sum[i] + cnt[i] end
		end
	end
	return self.PoolLean(sum[1], sum[2], sum[3], sum[4]), false
end

-- Cached until a visit ends or spots change (groups are rebuilt then).
local function Pooled(g)
	if g.pooledGen ~= gen then
		local mode = #g.spots >= 2 and ns.db.settings.pools and ns:GroupMode(g)
		g.pooled, g.pooledGen = mode == "pool" or mode == "mixed", gen
	end
	return g.pooled
end

-- Mining times of a spot: kept ones, or its last for spots saved before.
local function Mined(s)
	if s.mt then return s.mt end
	return s.last and { s.last } or {}
end

-- The group's state now (see the top of the file); cached for a second.
local function State(g)
	local now = time()
	local c = stateAt[g]
	if c and c[1] == gen and c[2] == now then return c[3] end
	-- the group's respawn: the quickest learned among its types (else the
	-- setting's)
	local T
	for _, s in ipairs(g.spots) do
		local sec, n = ns:Respawn(s.lastOre)
		if n > 0 and (not T or sec < T) then T = sec end
	end
	T = T or ns:Respawn(g.spots[1].lastOre)
	local events = {} -- { time, spot }
	for _, s in ipairs(g.spots) do
		for _, t in ipairs(Mined(s)) do events[#events + 1] = { t, s } end
	end
	sort(events, function(a, b) return a[1] < b[1] end)

	-- the most spots mined within T of a quiet start
	local active = 1
	for i, e in ipairs(events) do
		if i == 1 or e[1] - events[i - 1][1] >= T then
			local seen, n = {}, 0
			for j = i, #events do
				local f = events[j]
				if f[1] - e[1] >= T then break end
				if not seen[f[2]] then
					seen[f[2]], n = true, n + 1
				end
			end
			active = max(active, n)
		end
	end

	local pending, nextBack, lastBack = 0, nil, nil
	for _, e in ipairs(events) do
		local back = e[1] + T
		if back > now then
			pending = pending + 1
			nextBack = nextBack and min(nextBack, back) or back
		else
			lastBack = back -- events are in order: the latest respawn so far
		end
	end

	local st = { T = T, pending = pending, nextBack = nextBack, up = {}, empty = {}, chance = {} }
	local nUp, unknown = 0, {}
	for _, s in ipairs(g.spots) do
		if ns:SeenUp(s) then
			st.up[s], nUp = true, nUp + 1
		else
			local obs = max(s.last or 0, s.emptyAt or 0)
			if obs > 0 and not (lastBack and lastBack > obs) then
				st.empty[s] = true
			else
				unknown[#unknown + 1] = s
			end
		end
	end
	active = max(active, nUp + pending)
	st.active = active
	local free = max(0, active - pending - nUp)
	local p = #unknown > 0 and min(1, free / #unknown) or 0
	for _, s in ipairs(unknown) do st.chance[s] = p end
	stateAt[g] = { gen, now, st }
	if nextBack and (not nextDue or nextBack < nextDue) then nextDue = nextBack end
	return st
end

-- Whether a spot's timer gives way to its spawn group's state.
function ns:IsPooled(spot)
	local g = self:SpawnGroup(spot)
	return g ~= nil and Pooled(g)
end

-- The chance (0-1) a pooled spot has a vein now; nil if it isn't pooled.
function ns:Chance(spot)
	local g = self:SpawnGroup(spot)
	if not (g and Pooled(g)) then return end
	local st = State(g)
	if st.up[spot] then return 1 end
	return st.chance[spot] or 0
end

-- Seconds until a pooled spot is worth checking (0: now); nil if it isn't
-- pooled (its own timer decides).
function ns:PoolWait(spot)
	local g = self:SpawnGroup(spot)
	if not (g and Pooled(g)) then return end
	local st = State(g)
	if st.up[spot] or (st.chance[spot] or 0) > 0 then return 0 end
	if st.nextBack then return st.nextBack - time() end
	-- nothing due: every vein is accounted for, so one is up unseen elsewhere
	return MIN_WAIT
end

-- For tooltips: spots in the group, veins at once (at least), the next
-- respawn in seconds (nil: none due); nil if the spot isn't pooled.
function ns:PoolInfo(spot)
	local g = self:SpawnGroup(spot)
	if not (g and Pooled(g)) then return end
	local st = State(g)
	return #g.spots, st.active, st.nextBack and st.nextBack - time()
end

-- When a group's vein respawns, every chance in it changes: restyle then,
-- not at the next 15 s restyle, so pins and links change colour together.
ns:On("PLAYER_LOGIN", function()
	C_Timer.NewTicker(1, function()
		if nextDue and time() >= nextDue then
			nextDue = nil
			ns:Restyle()
		end
	end)
end)

---------------------------------------------------------------------------
-- Drawing groups
---------------------------------------------------------------------------
-- A pooled group's colour, as its pins': the best chance in it, from yellow
-- (unlikely) to green (likely); with no chance anywhere, red fading to
-- yellow as its next respawn nears. nil if it isn't pooled.
function ns:GroupColor(g)
	if not Pooled(g) then return end
	local st = State(g)
	local best = 0
	for _, s in ipairs(g.spots) do
		local p = st.up[s] and 1 or st.chance[s] or 0
		if p > best then best = p end
	end
	if best > 0 then
		return 1 - 0.8 * best, 0.9 + 0.1 * best, 0.15 + 0.05 * best
	end
	local t = st.nextBack and max(0, 1 - (st.nextBack - time()) / st.T) or 0
	return 1, 0.25 + 0.65 * t, 0.15
end

-- How to draw a group's links: r, g, b, a, or nil not to. Shared groups in
-- their colour; groups whose visits don't tell yet in faint grey, so you
-- see them before the evidence is in; groups whose visits say every spot
-- keeps its own vein aren't drawn.
local UNSURE = { 0.85, 0.85, 0.85, 0.45 }
function ns:GroupDraw(g)
	if #g.spots < 2 or not self.db.settings.pools then return end
	local r, gr, b = self:GroupColor(g)
	if r then return r, gr, b, 0.8 end
	if not self:GroupMode(g) then return UNSURE[1], UNSURE[2], UNSURE[3], UNSURE[4] end
end

-- The links between a group's spots: { spotA, spotB } pairs, a spanning
-- tree of the shortest ones.
function ns:GroupLinks(g) return g.links end

-- The part of segment (x0, y0)-(x1, y1) inside a circle of radius r around
-- the origin (a square of half-side r if `square`), or nil if none.
function ns:ClipSegment(x0, y0, x1, y1, r, square)
	local dx, dy = x1 - x0, y1 - y0
	local t0, t1 = 0, 1
	if square then
		-- Liang-Barsky against |x| <= r, |y| <= r
		for _, pq in ipairs({ { -dx, x0 + r }, { dx, r - x0 }, { -dy, y0 + r }, { dy, r - y0 } }) do
			local p, q = pq[1], pq[2]
			if p == 0 then
				if q < 0 then return end
			else
				local t = q / p
				if p < 0 then
					if t > t1 then return end
					if t > t0 then t0 = t end
				else
					if t < t0 then return end
					if t < t1 then t1 = t end
				end
			end
		end
	else
		-- |P0 + t d|^2 = r^2
		local a = dx * dx + dy * dy
		local b = 2 * (x0 * dx + y0 * dy)
		local c = x0 * x0 + y0 * y0 - r * r
		if a == 0 then
			if c > 0 then return end
			return x0, y0, x1, y1
		end
		local disc = b * b - 4 * a * c
		if disc < 0 then return end
		local sq = disc ^ 0.5
		t0, t1 = max(t0, (-b - sq) / (2 * a)), min(t1, (-b + sq) / (2 * a))
		if t0 > t1 then return end
	end
	return x0 + t0 * dx, y0 + t0 * dy, x0 + t1 * dx, y0 + t1 * dy
end

---------------------------------------------------------------------------
-- /vk pools
---------------------------------------------------------------------------
local function Pct(p) return floor(p * 100 + 0.5) end

function ns:PrintPools()
	local wx, wy, inst = self:PlayerWorld()
	if not wx then return self:Print(L["no position here."]) end
	if not groups or builtLink ~= ns.db.settings.poolLink then Build() end
	-- groups with a spot on this continent, nearest first
	local seen, list = {}, {}
	for s, g in pairs(groups) do
		if s.inst == inst and #g.spots >= 2 and self:IsShown(s) then
			local d = ((s.wx - wx) ^ 2 + (s.wy - wy) ^ 2) ^ 0.5
			if not seen[g] then
				seen[g] = { g = g, d = d }
				list[#list + 1] = seen[g]
			elseif d < seen[g].d then
				seen[g].d = d
			end
		end
	end
	if #list == 0 then
		return self:Print(L["no spawn groups here yet: they're saved spots of one kind within %d yd of each other."], self.db.settings.poolLink)
	end
	sort(list, function(a, b) return a.d < b.d end)
	self:Print(L["spawn groups near you (spots within %d yd of each other):"], self.db.settings.poolLink)
	for i = 1, min(8, #list) do
		local g, d = list[i].g, list[i].d
		local label = L["Chests"]
		if g.kind ~= self.CHEST_KEY then
			local names, named = {}, {}
			for _, s in ipairs(g.spots) do
				if not named[s.lastOre] then
					named[s.lastOre] = true
					names[#names + 1] = self:NodeLabel(s.lastOre)
				end
			end
			table.sort(names)
			label = table.concat(names, " / ")
		end
		local mode, own = self:GroupMode(g)
		local how
		if not self.db.settings.pools then
			how = L["predictions off"]
		elseif mode == "pool" or mode == "mixed" then
			how = own and L["shared (its own visits)"] or L["shared (all your visits)"]
		elseif mode == "fixed" then
			how = L["each spot its own timer"]
		else
			how = L["not enough visits to tell"]
		end
		local line = ("  %s: %s, %s - %s"):format(label, L["%d spots"]:format(#g.spots), L["%d yd"]:format(d), how)
		if self.db.settings.pools and (mode == "pool" or mode == "mixed") then
			local st = State(g)
			line = line .. "; " .. L["at least %d at once"]:format(st.active)
			-- the likeliest spots, nearest first among equals
			local best, bestP = nil, 0
			for _, s in ipairs(g.spots) do
				local p = st.up[s] and 1 or st.chance[s] or 0
				if p > bestP then best, bestP = s, p end
			end
			if best then
				line = line .. "; " .. L["best: %d%% at %.1f, %.1f"]:format(Pct(bestP), best.x * 100, best.y * 100)
			elseif st.nextBack then
				line = line .. "; " .. L["next respawn in %s"]:format(self:FormatTime(st.nextBack - time()))
			end
		end
		print(line)
	end
end
