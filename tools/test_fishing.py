"""Tests fishing pools (VeinKeeper/Fishing.lua and the pool handling in
Spots.lua, Yield.lua, Pool.lua and Zones.lua) with stubbed casts, tooltips
and loot windows.

    pip install lupa
    python tools/test_fishing.py
"""
import sandbox

FILES = sandbox.addon_files()

BEFORE = """
now = 100
GetTime = function() return now end
C_Spell = { GetSpellName = function(id)
  if id == 2575 then return "Mining" elseif id == 7620 then return "Fishing" end
  return "Other"
end }
facing = 0
GetPlayerFacing = function() return facing end
tipText, tipShown, tipUnit = nil, false, nil
GameTooltipTextLeft1 = { GetText = function() return tipText end }
tipScripts = {}
GameTooltip = setmetatable({
  IsShown = function() return tipShown end,
  GetUnit = function() return tipUnit end,
  HookScript = function(_, what, fn) tipScripts[what] = fn end,
}, { __index = function() return function() end end })
fishing = true
IsFishingLoot = function() return fishing end
loot = {}
GetNumLootItems = function() return #loot end
GetLootSourceInfo = function(i) return loot[i].guid, loot[i].qty end
GetLootSlotLink = function(i) return loot[i].link end
GetLootSlotInfo = function(i) return 'icon', 'name', loot[i].qty end
"""

BOBBER = "GameObject-0-4372-0-17-35591-0000ABCD"


def main():
    check = sandbox.Checks()
    lua = sandbox.load(FILES, before=BEFORE)
    lua.execute("ns:Fire('PLAYER_LOGIN')")  # after the stubs above: the tooltip hook
    G = lua.globals()
    casts = [0]

    def at(x, y, facing=0):
        G.player.x, G.player.y = x / 1000, y / 1000
        G.facing = facing

    def hover(text, unit=None):
        G.tipText, G.tipShown, G.tipUnit = text, text is not None, unit

    def cast():
        casts[0] += 1
        G.now = G.now + 20
        G.clock = G.clock + 20
        lua.execute("ns:Fire('UNIT_SPELLCAST_SENT', 'player', '', 'cast%d', 7620)" % casts[0])

    def catch(items=((6358, 1),), fish=True):
        G.fishing = fish
        source = BOBBER if fish else "Creature-0-1-0-1-299-0000AAAA"
        rows = [lua.table_from({"guid": source, "qty": q,
                                "link": "|cffffffff|Hitem:%d::::::::60:::::|h[x]|h|r" % i}) for i, q in items]
        G.loot = lua.table_from(rows)
        lua.execute("ns:Fire('LOOT_READY')")

    def spots():
        return int(lua.eval("#ns.db.spots"))

    def spot(i):
        return lua.eval("ns.db.spots[%d]" % i)

    # the data
    check(lua.eval("ns.OBJECTS[180682]") == "Oily Blackmouth School", "pool object IDs name their pool")
    check(lua.eval("ns:Kind('Floating Wreckage')") == "fish", "pools are their own kind")
    check(lua.eval("ns.db.settings.fish") is True, "fishing pools are on by default")

    # a catch with the pool hovered as you cast: saved 15 yd ahead (facing north)
    at(500, 500)
    hover("Oily Blackmouth School")
    cast()
    hover(None)
    catch()
    check(spots() == 1 and spot(1).lastOre == "Oily Blackmouth School", "a catch from a hovered pool saves it")
    check(abs(spot(1).wx - 500) < 0.5 and abs(spot(1).wy - 485) < 0.5,
          "the pool is saved where the bobber lands, 15 yd ahead: %.1f, %.1f" % (spot(1).wx, spot(1).wy))

    # the next casts at it, without hovering it: the same pool, the same visit
    cast()
    catch(((6358, 2),))
    cast()
    catch()
    check(spots() == 1 and spot(1).visits == 1 and spot(1).taps == 3, "more catches at the pool: taps of one visit")
    check(lua.eval("ns.db.yield['Oily Blackmouth School'].v") == 1
          and lua.eval("ns.db.yield['Oily Blackmouth School'].i[6358][1]") == 4, "the catches count as its yield")

    # open water further along the shore, nothing hovered: not a pool
    at(700, 500, facing=1.5708)  # facing west
    cast()
    catch(((6358, 1),))
    check(spots() == 1, "a catch in open water, nothing hovered: nothing saved")

    # a pool hovered while the bobber is out
    cast()
    hover("Floating Wreckage")
    lua.execute("tipScripts.OnShow()")
    hover(None)
    catch(((4608, 1),))
    check(spots() == 2 and spot(2).lastOre == "Floating Wreckage" and abs(spot(2).wx - 685) < 0.5,
          "the pool's name shown while the bobber is out counts (facing west: 15 yd west)")

    # another client language: a hovered name whose catch is the pool's own fish is learned
    at(100, 900)
    hover("Banc de vivaneaux à nageoires rouges")
    cast()
    hover(None)
    catch(((6359, 1),))
    check(spots() == 3 and spot(3).lastOre == "Firefin Snapper School"
          and lua.eval("ns.db.names['Banc de vivaneaux à nageoires rouges']") == "Firefin Snapper School",
          "a local pool name is learned from its own fish")
    # a hovered unit, or a catch that isn't a pool's own fish, teaches nothing
    at(100, 300)
    hover("Some Player", unit="mouseover")
    cast()
    catch(((6359, 1),))
    at(300, 300)
    hover("Mailbox")
    cast()
    catch(((6303, 1),))
    check(spots() == 3 and lua.eval("ns.db.names['Some Player']") is None and lua.eval("ns.db.names['Mailbox']") is None,
          "a unit hovered, or common fish: nothing saved or learned")

    # a loot window that isn't a catch (a mob) is left alone
    hover("Oily Blackmouth School")
    cast()
    hover(None)
    catch(fish=False)
    check(spots() == 3, "loot that isn't fishing: nothing saved")

    # off: nothing saved
    lua.execute("ns.db.settings.fish = false")
    at(900, 900)
    hover("Sagefish School")
    cast()
    catch(((21071, 1),))
    check(spots() == 3, "fishing pools off: nothing saved")
    check(not lua.eval("ns:IsShown(ns.db.spots[1])"), "fishing pools off: pool spots hidden")
    lua.execute("ns.db.settings.fish = true")

    # filter, zones, spawn groups, pool verdict
    check(lua.eval("ns:ResolveOreKey('fish')") == "fish", "/vk only fish")
    zones = lua.eval("ns:RankZones('fish')")
    check(len(zones) == 1 and zones[1].n == 3, "/vk zones fish ranks the pool spots")
    zones = lua.eval("ns:RankZones(nil)")
    check(len(zones) == 0, "/vk zones without an ore leaves pools out")
    lua.execute("ns:Record('Copper Vein')")
    check(lua.eval("ns:SpawnGroup(ns.db.spots[1]) == nil or ns:SpawnGroup(ns.db.spots[1]) ~= ns:SpawnGroup(ns.db.spots[%d])" % spots()),
          "pools and veins never share a spawn group")
    lua.execute("""
      ns.db.visits['Copper Vein'] = { 20, 22, 1, 12 }
      ns.db.visits['Oily Blackmouth School'] = { 5, 20, 4, 12 }
      wipe(printed)
      ns:PrintPool()
    """)
    out = "\n".join(str(G.printed[i]) for i in range(1, len(G.printed) + 1))
    check("fishing pools: a spot's timer hardly changes the odds: pools come back" in out,
          "/vk pool: the pools' own verdict:\n" + out)
    check("had a pool" in out, "/vk pool: pools counted as pools")

    check.finish()


main()
