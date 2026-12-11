-- Slash commands: /vk, /veinkeeper.
local _, ns = ...
local L = ns.L

local floor, sqrt, min, max, time = math.floor, math.sqrt, math.min, math.max, time

local ON, OFF = "|cff40ff40" .. L["on"] .. "|r", "|cffff4040" .. L["off"] .. "|r"

-- /vk <word> toggles a setting
local TOGGLES = {
	map     = { "worldPins", L["World map pins"] },
	minimap = { "minimapPins", L["Minimap pins"] },
	icons   = { "gameIcons", L["Game ore icons"] },
	skill   = { "skillDim", L["Dimming spots above your skill"] },
	seen    = { "recordSeen", L["Saving veins hovered on the minimap"] },
	button  = { "button", L["Minimap button"], function() ns:UpdateMinimapButton() end },
	alert   = { "alert", L["Alert when passing a spot likely back"] },
	sound   = { "alertSound", L["Alert sound"] },
	chests  = { "chests", L["Chests"] },
	herbs   = { "herbs", L["Herbs"] },
	fish    = { "fish", L["Fishing pools"] },
	links   = { "poolLinks", L["Show groups on the minimap"] },
	panel   = { "panel", L["Respawn window"], function() ns:UpdatePanel() end },
}

-- /vk <word> <number> sets a number
local NUMBERS = {
	ready = { "readyMin", 1, 1440, L["Respawn until learned: %d min"] },
	edge  = { "edgeCount", 0, 10, L["Far spots on the minimap rim: %d"] },
	alert = { "alertYards", 30, 300, L["Alert for spots within %d yd"] },
	links = { "poolLink", 30, 300, L["Spawn groups link spots within %d yd"] },
	panel = { "panelYards", 50, 1000, L["Respawn window: spots within %d yd"] },
}

local function Help()
	ns:Print(L["%d spots saved. Commands:"], #ns.db.spots)
	-- the commands stay English in every language; what they do is translated
	for _, line in ipairs({
		{ "/vk", L["settings window"] },
		{ "/vk next", L["waypoint to the nearest spot likely back (also a key binding)"] },
		{ "/vk route | route off", L["farm route: a loop through this zone's spots, the waypoint moving on as you mine"] },
		{ "/vk export [zone]", L["your spots (shown ones, or this zone's) as text to share"] },
		{ "/vk import", L["merge someone's export into your spots"] },
		{ "/vk zones [ore]", L["where to farm: zones ranked by veins and ore an hour"] },
		{ "/vk near", L["list the closest spots"] },
		{ "/vk only <ore>", L["show one ore only (/vk only all to reset)"] },
		{ "/vk ignore <node> | unignore <node>", L["stop / resume recording a node type"] },
		{ "/vk map | minimap | icons | skill | seen | button", L["toggle a setting"] },
		{ "/vk ready <minutes> | edge <0-10>", L["respawn until learned, rim pin count"] },
		{ "/vk alert [yards] | sound", L["pass alert on / off, or its distance; its sound on / off"] },
		{ "/vk chests", L["save and show treasure chests you open on / off"] },
		{ "/vk herbs", L["save and show herbs you gather on / off"] },
		{ "/vk fish", L["save and show fishing pools you fish on / off"] },
		{ "/vk fight | fight on | fight off", L["is there time to fight before the next vein near you is back?"] },
		{ "/vk respawn", L["learned respawn times per ore"] },
		{ "/vk panel | panel <yards>", L["respawn window: spawn groups and spots near you, and when they're back"] },
		{ "/vk log | log on | log off | log clear", L["journal of what happens at your spots, saved for analysis"] },
		{ "/vk pool | pool reset", L["what you find at saved spots: do veins come back where they were?"] },
		{ "/vk pools | pools on | pools off", L["spawn groups near you: nearby spots sharing veins, and where one likely is"] },
		{ "/vk links", L["spawn group lines on the minimap on / off"] },
		{ "/vk links <30-300>", L["how close spots must be (yd) to join a spawn group"] },
		{ "/vk yield | yield reset", L["average loot a visit per vein type, and this session's"] },
		{ "/vk inrange ring | hide | icon", L["spots in view with Find Minerals on"] },
		{ "/vk prune [days]", L["delete single-visit spots older than [30] days"] },
		{ "/vk clear zone | seen | imported | all", L["delete spots (seen: never mined; imported: not visited since)"] },
		{ "/vk cpu", L["measure VeinKeeper's CPU use for 30 seconds"] },
	}) do
		print("  " .. line[1] .. "  " .. line[2])
	end
end

local function Respawns()
	local ores = {}
	for ore in pairs(ns.db.respawn) do ores[#ores + 1] = ore end
	if #ores == 0 then
		return ns:Print(L["no respawns learned yet; using %d min. Mining a vein again or seeing its dot teaches it."],
			ns.db.settings.readyMin)
	end
	table.sort(ores)
	ns:Print(L["learned respawn times (until 3 samples, %d min):"], ns.db.settings.readyMin)
	-- one line per group of types sharing spawn points (their samples are pooled)
	local listed = {}
	for _, ore in ipairs(ores) do
		local group = ns:RespawnGroup(ore)
		if not listed[group[1]] then
			listed[group[1]] = true
			local labels = {}
			for i, name in ipairs(group) do labels[i] = ns:NodeLabel(name) end
			local sec, n = ns:Respawn(ore)
			print(("  %s: ~%s (%s)"):format(table.concat(labels, " / "), ns:FormatTime(sec),
				n > 0 and L["%d samples"]:format(n) or L["%d sample(s) so far, using the setting"]:format(ns:RespawnSamples(ore))))
		end
	end
end

local function Near()
	local wx, wy, inst = ns:PlayerWorld()
	if not wx then return ns:Print(L["no position here."]) end
	local list = {}
	for _, s in ipairs(ns.db.spots) do
		if s.wx and s.inst == inst and ns:IsShown(s) then
			local dx, dy = s.wx - wx, s.wy - wy
			list[#list + 1] = { spot = s, d = sqrt(dx * dx + dy * dy) }
		end
	end
	if #list == 0 then return ns:Print(L["no saved spots nearby."]) end
	table.sort(list, function(a, b) return a.d < b.d end)
	ns:Print(L["closest spots:"])
	for i = 1, min(5, #list) do
		local s = list[i].spot
		local state
		local chance = ns:Chance(s)
		if ns:Wait(s) <= 0 then
			state = "|cff40ff40" .. L["likely up"] .. "|r"
			if chance and chance < 1 then state = L["%d%% chance"]:format(floor(chance * 100 + 0.5)) end
		elseif s.last then
			state = L["mined %s ago"]:format(ns:FormatTime(time() - s.last))
		else
			state = L["back in %s"]:format(ns:FormatTime(ns:Wait(s)))
		end
		print(("  %s - %s - %s"):format(ns:NodeLabel(ns:DisplayOre(s)), L["%d yd"]:format(list[i].d), state))
	end
end

-- The ore filter key for an ore or node name the user typed, or part of one.
function ns:ResolveOreKey(arg)
	local lower = arg:lower()
	if lower == "herbs" or lower == L["Herbs"]:lower() then return self.HERB_KEY end
	if lower == "fish" or lower == "pools" or lower == L["Fishing pools"]:lower() then return self.FISH_KEY end
	local name = self:ResolveNodeName(arg)
	local key = name and self:OreKey(name)
	if key then return key end
	for _, c in ipairs(self:FilterChoices()) do
		if c.label:lower():find(lower, 1, true) then return c.key end
	end
end

local function Only(arg)
	local s = ns.db.settings
	if arg:lower() == "all" then
		s.only = false
	else
		local key = ns:ResolveOreKey(arg)
		if not key then return ns:Print(L["no saved spots for \"%s\"."], arg) end
		s.only = key
	end
	ns:Print(L["showing %s."], s.only and ns:OreLabel(s.only) or L["all ores"])
	ns:Changed()
end

local function Ignore(cmd, arg)
	if arg == "" then
		local names = {}
		for k in pairs(ns.db.ignore) do names[#names + 1] = ns:NodeLabel(k) end
		table.sort(names)
		return ns:Print(L["ignored: %s"], #names > 0 and table.concat(names, ", ") or L["none"])
	end
	-- ignoring is a filter: nothing is deleted, so unignore brings the pins back
	local name = ns:ResolveNodeName(arg)
	if not name then
		return ns:Print(L["unknown node \"%s\". Use its full name, in English or as your game names it, e.g. /vk ignore Copper Vein"], arg)
	end
	ns.db.ignore[name] = (cmd == "ignore") or nil
	ns:Print(cmd == "ignore" and L["ignoring %s: not recorded, pins hidden."] or L["showing and recording %s again."],
		ns:NodeLabel(name))
	ns:Changed()
end

local function Clear(arg)
	if arg == "all" then return StaticPopup_Show("VEINKEEPER_CLEAR_ALL") end
	if arg == "seen" then
		return ns:Print(L["removed %d never-mined spots."], ns:RemoveSpots(function(s) return not s.last end))
	end
	if arg == "imported" then
		return ns:Print(L["removed %d imported spots you haven't mined or seen."],
			ns:RemoveSpots(function(s) return s.imported and not s.last and not s.seenAt end))
	end
	if arg ~= "zone" then return Help() end
	local mapID = C_Map.GetBestMapForUnit("player")
	ns:Print(L["removed %d spots in this zone."], ns:RemoveSpots(function(s) return s.map == mapID end))
end

StaticPopupDialogs.VEINKEEPER_CLEAR_ALL = {
	text = L["Delete all saved VeinKeeper spots?"],
	button1 = YES, button2 = NO,
	OnAccept = function() ns:Print(L["deleted %d spots."], ns:RemoveSpots(function() return true end)) end,
	timeout = 0, whileDead = true, hideOnEscape = true,
}

local INRANGE = { ring = "Hollow ring", hide = "Hidden", icon = "Full icon" }

SLASH_VEINKEEPER1, SLASH_VEINKEEPER2 = "/vk", "/veinkeeper"
SlashCmdList.VEINKEEPER = function(msg)
	local cmd, arg = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
	cmd = cmd:lower()
	local s = ns.db.settings
	local toggle, number = TOGGLES[cmd], NUMBERS[cmd]

	if cmd == "" then
		ns:ToggleSettings()
	elseif number and tonumber(arg) then
		local key, lo, hi, fmt = number[1], number[2], number[3], number[4]
		s[key] = max(lo, min(hi, floor(tonumber(arg))))
		ns:Print(fmt, s[key])
		ns:Changed()
	elseif toggle then
		local key, label, after = toggle[1], toggle[2], toggle[3]
		s[key] = not s[key]
		if after then after() end
		ns:Print("%s %s.", label, s[key] and ON or OFF)
		ns:Changed()
	elseif cmd == "inrange" and (arg == "ring" or arg == "hide" or arg == "icon") then
		s.inRange = arg
		ns:Print(L["spots in view with Find Minerals: %s."], L[INRANGE[arg]])
		ns:Changed()
	elseif cmd == "debug" then
		ns:ToggleHoverDebug()
	elseif cmd == "probe" then
		ns:Probe()
	elseif cmd == "cpu" then
		ns:MeasureCPU()
	elseif cmd == "next" then
		ns:Next()
	elseif cmd == "route" then
		if arg == "off" or arg == "stop" then ns:StopRoute() else ns:StartRoute() end
	elseif cmd == "export" then
		ns:ShowExport(arg == "zone")
	elseif cmd == "import" then
		ns:ShowImport()
	elseif cmd == "near" then
		Near()
	elseif cmd == "fight" then
		if arg == "on" or arg == "off" then
			s.fightAdvice = arg == "on"
			ns:Print("%s %s.", L["Fight advice near spots"], s.fightAdvice and ON or OFF)
		else
			ns:PrintFight()
		end
	elseif cmd == "zones" or cmd == "zone" then
		ns:PrintZones(arg)
	elseif cmd == "yield" then
		if arg == "reset" then StaticPopup_Show("VEINKEEPER_YIELD_RESET") else ns:PrintYield() end
	elseif cmd == "log" then
		ns:LogCommand(arg)
	elseif cmd == "pools" or cmd == "groups" then
		if arg == "on" or arg == "off" then
			s.pools = arg == "on"
			ns:Print("%s %s.", L["Spawn group predictions"], s.pools and ON or OFF)
			ns:Changed()
		else
			ns:PrintPools()
		end
	elseif cmd == "pool" then
		if arg == "reset" then StaticPopup_Show("VEINKEEPER_POOL_RESET") else ns:PrintPool() end
	elseif cmd == "respawn" then
		Respawns()
	elseif cmd == "only" and arg ~= "" then
		Only(arg)
	elseif cmd == "ignore" or cmd == "unignore" then
		Ignore(cmd, arg)
	elseif cmd == "prune" then
		ns:Prune(max(1, floor(tonumber(arg) or 30)))
	elseif cmd == "clear" then
		Clear(arg)
	else
		Help()
	end
end
