"""Tests treasure chests (VeinKeeper/Chests.lua and the chest handling in
Spots.lua, Pool.lua and Zones.lua) with stubbed loot windows.

    pip install lupa
    python tools/test_chests.py
"""
import sandbox

FILES = sandbox.addon_files()

LOOT = """
now = 100
GetTime = function() return now end
loot = {}
GetNumLootItems = function() return #loot end
GetLootSourceInfo = function(i) return loot[i].guid, loot[i].qty end
GetLootSlotLink = function(i) return loot[i].link end
GetLootSlotInfo = function(i) return 'icon', 'name', loot[i].qty end
"""

# object IDs: Battered Chest 2843, Solid Chest 2850, Battered Footlocker
# 179486, Copper Vein 1731
def guid(obj, spawn):
    return "GameObject-0-4372-0-17-%d-%08X" % (obj, spawn)


def main():
    check = sandbox.Checks()
    lua = sandbox.load(FILES, before=LOOT)
    G = lua.globals()

    def at(x, y):
        G.player.x, G.player.y = x / 1000, y / 1000

    def open_chest(source, items=((4536, 1),)):
        rows = [lua.table_from({"guid": source, "qty": q,
                                "link": "|cffffffff|Hitem:%d::::::::60:::::|h[x]|h|r" % i}) for i, q in items]
        G.loot = lua.table_from(rows)
        lua.execute("ns:Fire('LOOT_READY')")

    def spots():
        return int(lua.eval("#ns.db.spots"))

    def spot(i):
        return lua.eval("ns.db.spots[%d]" % i)

    # off by default: opening a chest saves nothing
    at(100, 100)
    open_chest(guid(2843, 1))
    check(spots() == 0, "chests are off by default: nothing saved")

    lua.execute("ns.db.settings.chests = true")
    open_chest(guid(2843, 1))
    check(spots() == 1 and spot(1).lastOre == "Battered Chest" and spot(1).visits == 1,
          "chests on: opening one saves a spot")
    open_chest(guid(2843, 1))
    check(spot(1).visits == 1, "reopening the same chest's window is the same visit")
    check(lua.eval("ns.db.yield['Battered Chest'].v") == 1, "its loot is counted (yield)")

    # a vein mined 5 yd from the chest is its own spot, and the other way round
    at(105, 100)
    lua.execute("ns:Record('Copper Vein')")
    check(spots() == 2 and spot(2).lastOre == "Copper Vein", "a vein next to a chest is a separate spot")
    # half an hour later another chest type spawned there (a different GUID)
    G.clock = G.clock + 1800
    at(103, 100)
    open_chest(guid(2850, 2))
    check(spots() == 2 and spot(1).ores["Solid Chest"] is not None and spot(1).visits == 2,
          "another chest type at the chest's spawn point joins the chest spot, not the vein's")
    check(lua.eval("ns.db.respawn['Solid Chest'][1]") == 1800, "opened again later: a respawn sample")

    # the filter groups all chests under one key
    check(lua.eval("ns:OreKey('Mossy Footlocker')") == "chests" and lua.eval("ns:OreLabel('chests')") == "Chests",
          "all chests share the 'chests' filter key")
    check(lua.eval("ns:ResolveOreKey('chest')") == "chests", "/vk only chest finds them")

    # turned off: hidden, not recorded
    lua.execute("ns.db.settings.chests = false")
    check(not lua.eval("ns:IsShown(ns.db.spots[1])") and lua.eval("ns:IsShown(ns.db.spots[2])"),
          "chests off: chest spots hidden, veins still shown")
    at(400, 400)
    open_chest(guid(179486, 9))
    check(spots() == 2, "chests off: a new chest isn't saved")
    lua.execute("ns.db.settings.chests = true")

    # loot from a mob, or from several sources, isn't a chest
    at(600, 600)
    G.loot = lua.table_from([lua.table_from({"guid": "Creature-0-1-0-1-299-0000AAAA", "qty": 1, "link": "x"})])
    lua.execute("ns:Fire('LOOT_READY')")
    G.loot = lua.table_from([lua.table_from({"guid": guid(2843, 7), "qty": 1, "link": "x"}),
                             lua.table_from({"guid": guid(2850, 8), "qty": 1, "link": "x"})])
    lua.execute("ns:Fire('LOOT_READY')")
    check(spots() == 2, "a mob's loot or two sources at once: nothing saved")

    # /vk zones: chests only when asked for
    at(150, 100)
    open_chest(guid(2850, 10))
    zones = lua.eval("ns:RankZones(nil)")
    check(len(zones) == 1 and zones[1].n == 1, "/vk zones without an ore leaves chests out")
    zones = lua.eval("ns:RankZones('chests')")
    check(len(zones) == 1 and zones[1].n == 2, "/vk zones chests ranks the chest spots")

    # /vk pool: a separate verdict for chests
    lua.execute("""
      ns.db.visits['Copper Vein'] = { 20, 22, 1, 12 }
      ns.db.visits['Battered Chest'] = { 5, 20, 4, 12 }
      wipe(printed)
      ns:PrintPool()
    """)
    out = "\n".join(str(G.printed[i]) for i in range(1, len(G.printed) + 1))
    check("veins: veins mostly come back where they were" in out, "/vk pool: the veins' own verdict:\n" + out)
    check("chests: a spot's timer hardly changes the odds: chests come back" in out, "/vk pool: the chests' own verdict")

    check.finish()


main()
