"""Tests spawn groups (VeinKeeper/Pools.lua): nearby spots sharing their
veins, the chance of a vein at each, and what waits on it.

    pip install lupa
    python tools/test_pools.py
"""
import sandbox

FILES = sandbox.addon_files()
T = 600


def main():
    check = sandbox.Checks()
    lua = sandbox.load(FILES)
    G = lua.globals()
    printed = []
    G.print = lambda *a: printed.append(" ".join(str(x) for x in a))

    def mine(x, y, node="Copper Vein"):
        G.player.x, G.player.y = x / 1000, y / 1000
        lua.execute("ns:Record(%r)" % node)

    def ev(expr):
        return lua.eval(expr)

    def chance(i):
        return ev("ns:Chance(ns.db.spots[%d])" % i)

    def wait(i):
        return ev("ns:Wait(ns.db.spots[%d])" % i)

    # five copper spots 50 yd apart (one chain), and one far away
    c0 = G.clock + 100000
    G.clock = c0 - 4000
    for x in (100, 150, 200, 250, 300):
        mine(x, 100)
    mine(2000, 100)
    lua.execute("ns.db.respawn['Copper Vein'] = { %d, %d, %d } ns:Changed()" % (T, T, T))
    check(ev("ns:SpawnGroup(ns.db.spots[1]) == ns:SpawnGroup(ns.db.spots[5])"), "spots chained 50 yd apart: one group")
    check(ev("ns:SpawnGroup(ns.db.spots[1]) ~= ns:SpawnGroup(ns.db.spots[6])"), "a spot 1700 yd off: its own group")
    check(ev("#ns.db.spots[1].mt") == 1, "mining keeps its time")

    # no visits yet: every spot keeps its own timer
    check(chance(1) is None and not ev("ns:IsPooled(ns.db.spots[1])"), "no evidence: not pooled")

    # visits say a spot's timer hardly matters: pooled
    lua.execute("ns.db.visits['Copper Vein'] = { 10, 20, 5, 10 } ns:Changed()")
    check(ev("ns:IsPooled(ns.db.spots[1])"), "type-wide visits leaning to a pool: pooled")
    check(not ev("ns:IsPooled(ns.db.spots[6])"), "a lone spot is never pooled")

    # history: C, D, E mined long apart; then A and B mined together
    def history(i, times):
        lua.execute("local s = ns.db.spots[%d] s.mt = { %s } s.last = %d s.seenAt = nil s.emptyAt = nil"
                    % (i, ", ".join(str(t) for t in times), times[-1]))
    history(3, [c0 - 3000])
    history(4, [c0 - 2000])
    history(5, [c0 - 1000])
    history(1, [c0])
    history(2, [c0 + 5])
    G.clock = c0 + 10
    lua.execute("ns:Changed()")
    check(ev("(select(2, ns:PoolInfo(ns.db.spots[1])))") == 2, "two mined within a respawn after a quiet spell: 2 at once")
    check(all(chance(i) == 0 for i in range(1, 6)), "both veins just mined: no chance anywhere (%s)"
          % [chance(i) for i in range(1, 6)])
    check(wait(3) == T - 10, "C waits for the group's next respawn, not its own timer (%s)" % wait(3))
    check(ev("ns:TimerWait(ns.db.spots[3])") <= 0, "by its own timer C would look back")

    # one colour for the group: chance-0 pins on the group's scale (even a
    # spot whose own fastest return is shorter), and the links' colour
    lua.execute("ns.db.spots[4].minGap = 100")
    rgb = lambda i: tuple(ev("{ ns:Freshness(ns.db.spots[%d]) }" % i).values())[:3]
    check(rgb(3) == rgb(4) == rgb(5), "waiting pins of a group share a colour (%s, %s)" % (rgb(3), rgb(4)))
    group = tuple(ev("{ ns:GroupColor(ns:SpawnGroup(ns.db.spots[1])) }").values())
    check(group == rgb(3), "the links have the pins' colour (%s vs %s)" % (group, rgb(3)))
    check(ev("#ns:GroupLinks(ns:SpawnGroup(ns.db.spots[1]))") == 4, "5 spots in a chain: 4 links")
    check(ev("ns:GroupColor(ns:SpawnGroup(ns.db.spots[6]))") is None, "a lone spot: no group colour")

    # the respawn restyles every pin at once, not at the next 15 s restyle
    v = ev("ns.version")
    G.clock = c0 + 600
    for t in list(G.tickers.values()):
        if not t.cancelled and t.interval == 1:
            t.fn()
    check(ev("ns.version") > v, "a group respawn restyles the pins")

    # A's vein respawned somewhere: one vein over five spots
    G.clock = c0 + 603  # B's comes back at +605
    check(all(abs(chance(i) - 0.2) < 1e-9 for i in range(1, 6)), "one vein back, five places: 20%% each (%s)"
          % [chance(i) for i in range(1, 6)])
    check(wait(3) == 0, "a spot with a chance is worth checking now")
    check(ev("select(4, ns:Freshness(ns.db.spots[3]))"), "ready on the map")

    # C, D and E found empty: A and B hold both veins
    G.clock = c0 + 610
    lua.execute("for i = 3, 5 do ns:MarkEmpty(ns.db.spots[i]) end")
    check(chance(3) == 0 and chance(1) == 1 and chance(2) == 1,
          "C, D, E empty after the last respawn: A and B certain (%s)" % [chance(i) for i in range(1, 6)])
    check(ev("ns.db.spots[3].emptyAt") == c0 + 610, "found empty is saved")
    v = ev("ns.version")
    lua.execute("ns:MarkEmpty(ns.db.spots[4])")
    check(ev("ns.version") > v, "found empty restyles the whole group")
    check(ev("ns:WaitChecked(ns.db.spots[1])") == 0, "a marked-empty neighbour doesn't delay A")

    # mine A again: B is the one left
    G.clock = c0 + 620
    mine(100, 100)
    check(ev("#ns.db.spots[1].mt") == 2, "a new visit adds a time")
    check(chance(1) == 0 and chance(2) == 1, "A just mined: B holds the other vein")

    # the alert and /vk next go for likely spots only
    G.clock = c0 + 1300  # everything respawned: 2 veins, 5 unknown spots: 40%
    check(abs(chance(4) - 0.4) < 1e-9, "after every respawn: 40%% each (%s)" % chance(4))
    G.player.x, G.player.y = 0.400, 0.100
    lua.execute("ns.db.settings.alert = true")
    printed.clear()
    lua.execute("ns.SetWaypoint = function(_, s) waypoint = s end ns:Next()")
    check(ev("waypoint == ns.db.spots[5]"), "/vk next: the nearest of equal chances")
    lua.execute("ns.db.spots[1].seenAt = %d" % (c0 + 1300))
    G.clock = c0 + 1301
    check(chance(1) == 1 and abs(chance(4) - 0.25) < 1e-9, "a dot seen at A: A up, 1 vein over 4 others (%s)" % [chance(i) for i in range(1, 6)])

    # /vk pools
    G.player.x, G.player.y = 0.150, 0.100
    printed.clear()
    lua.execute("ns:PrintPools()")
    out = "\n".join(printed)
    check("5 spots" in out and "shared (all your visits)" in out and "at least 2 at once" in out,
          "/vk pools lists the group:\n" + out)

    # the group's own visits say fixed: back to timers
    lua.execute("for i = 1, 5 do ns.db.spots[i].pv = { 2, 2, 0, 2 } end ns:Changed()")
    check(not ev("ns:IsPooled(ns.db.spots[1])") and chance(1) is None, "its own visits say fixed: timers again")
    lua.execute("for i = 1, 5 do ns.db.spots[i].pv = nil end ns:Changed()")
    check(ev("ns:IsPooled(ns.db.spots[1])"), "pooled again")

    # setting off
    lua.execute("ns.db.settings.pools = false ns:Changed()")
    check(not ev("ns:IsPooled(ns.db.spots[1])"), "predictions off: timers")
    check(ev("ns:GroupColor(ns:SpawnGroup(ns.db.spots[1]))") is None, "predictions off: no links")
    lua.execute("ns.db.settings.pools = true ns:Changed()")

    # Pool.lua classifies visits by the timer, and a miss marks the spot empty
    G.clock = c0 + 5000
    lua.execute("ns.db.spots[1].seenAt = nil")
    G.player.x, G.player.y = 0.300, 0.300
    for t in list(G.tickers.values()):
        if not t.cancelled:
            t.fn()
    G.player.x, G.player.y = 0.252, 0.100
    for t in list(G.tickers.values()):
        if not t.cancelled:
            t.fn()
    check(ev("ns:VisitState(ns.db.spots[4])") == "up", "visit by the spot's own timer")
    G.player.x, G.player.y = 0.252, 0.200
    for t in list(G.tickers.values()):
        if not t.cancelled:
            t.fn()
    pv = ev("ns.db.spots[4].pv")
    check(pv and pv[2] == 1 and pv[1] == 0, "the spot keeps its own visit counts")
    check(ev("ns.db.spots[4].emptyAt") == c0 + 5000, "a miss: found empty")
    check(chance(4) == 0, "and no chance there now")

    # any ore: spawn points often take turns between ores
    mine(150, 130, "Tin Vein")
    check(ev("ns:SpawnGroup(ns.db.spots[7]) == ns:SpawnGroup(ns.db.spots[1])"), "a tin vein next to copper: same group")
    printed.clear()
    G.player.x, G.player.y = 0.150, 0.100
    lua.execute("ns:PrintPools()")
    check("Copper Vein / Tin Vein" in "\n".join(printed), "/vk pools names both ores:\n" + "\n".join(printed))

    # the link distance: 50 yd apart links at 100 (default) and 60, not at 40
    check(ev("ns.db.settings.poolLink") == 100, "links spots within 100 yd by default")
    lua.execute("ns.db.settings.poolLink = 40")
    check(ev("ns:SpawnGroup(ns.db.spots[1]) ~= ns:SpawnGroup(ns.db.spots[2])"), "at 40 yd, spots 50 yd apart split")
    lua.execute("ns.db.settings.poolLink = 60")
    check(ev("ns:SpawnGroup(ns.db.spots[1]) == ns:SpawnGroup(ns.db.spots[2])"), "back to 60 yd: rebuilt, joined")
    lua.execute("ns.db.settings.poolLink = 100")

    # clipping links at the minimap's edge
    def clip(*a):
        r = lua.eval("{ ns:ClipSegment(%s) }" % ", ".join(str(x).lower() for x in a))
        return tuple(round(v, 6) for v in r.values())
    check(clip(-5, 0, 5, 0, 10, False) == (-5, 0, 5, 0), "inside: whole")
    check(clip(-20, 0, 20, 0, 10, False) == (-10, 0, 10, 0), "across a round minimap: cut at the rim")
    check(clip(0, 0, 0, 30, 10, False) == (0, 0, 0, 10), "from the centre out: cut once")
    check(clip(-20, 15, 20, 15, 10, False) == (), "passing outside: nothing")
    check(clip(-20, 5, 20, 5, 10, True) == (-10, 5, 10, 5), "square: cut at the sides")
    check(clip(-20, 15, 20, 15, 10, True) == (), "square, outside: nothing")
    minimap(check)
    return check.finish()


MINIMAP_STUBS = """
lines = {}
local function Methods(t) return setmetatable(t or {}, { __index = function(_, k)
  if k:match('^%u') then return function() end end end }) end
local CF = CreateFrame
CreateFrame = function(...)
  if select(3, ...) ~= Minimap then return CF(...) end
  return Methods({
    CreateLine = function()
      local l = setmetatable({}, { __index = function(_, k)
        if k:sub(1, 1) == '_' then return nil end
        return function(self, ...) rawset(self, '_' .. k, { ... }) end
      end })
      lines[#lines + 1] = l
      return l
    end,
    CreateFontString = function() return Methods() end,
  })
end
GetCVar = function() return "0" end
GetMinimapShape = function() return "ROUND" end
Minimap.GetWidth = function() return 140 end
Minimap.GetZoom = function() return 0 end
Minimap.IsVisible = function() return true end
Minimap.GetFrameLevel = function() return 1 end
"""


def minimap(check):
    """Spawn group links drawn on the minimap, in the group's colour."""
    lua = sandbox.load(FILES + ["Minimap.lua"])
    G = lua.globals()
    for x in (100, 150, 200, 250, 300):
        G.player.x, G.player.y = x / 1000, 0.1
        lua.execute("ns:Record('Copper Vein')")
    G.clock = G.clock + 5000
    lua.execute(MINIMAP_STUBS)
    lua.execute("ns.CreatePinTextures = function() end ns.StylePin = function() end")

    def tick():
        for t in list(G.tickers.values()):
            if not t.cancelled:
                t.fn()

    G.player.x, G.player.y = 0.2, 0.11
    tick()
    lines = list(lua.eval("lines").values())
    check(len(lines) == 4 and all(tuple(l._SetColorTexture.values()) == (0.85, 0.85, 0.85, 0.45) for l in lines),
          "no evidence yet: the group drawn in faint grey")
    lua.execute("ns.db.visits['Copper Vein'] = { 10, 20, 5, 10 } ns:Changed()")
    G.player.x, G.player.y = 0.2, 0.111
    tick()
    lines = list(lua.eval("lines").values())
    check(len(lines) == 4, "a shared group of 5: 4 links (%d)" % len(lines))
    colour = tuple(lua.eval("{ ns:GroupColor(ns:SpawnGroup(ns.db.spots[1])) }").values())
    check(all(tuple(l._SetColorTexture.values())[:3] == colour for l in lines), "links in the group's colour")
    # its own visits say every spot keeps its vein: not drawn
    lua.execute("for i = 1, 5 do ns.db.spots[i].pv = { 2, 2, 0, 2 } end ns:Changed()")
    G.player.x, G.player.y = 0.2, 0.1115
    tick()
    check(all(l._Hide is not None for l in lines), "a group of fixed spots: no links")
    lua.execute("for i = 1, 5 do ns.db.spots[i].pv = nil end ns:Changed()")
    lua.execute("ns.db.settings.poolLinks = false ns:Changed()")
    G.player.x, G.player.y = 0.2, 0.112
    tick()
    check(all(l._Hide is not None for l in lines), "/vk links off: hidden")


if __name__ == "__main__":
    raise SystemExit(main())
