"""Tests herbs (the herb nodes in Data.lua and their handling in Spots.lua,
Pool.lua, Pools.lua and Zones.lua) with stubbed casts and loot windows.

    pip install lupa
    python tools/test_herbs.py
"""
import sandbox

FILES = sandbox.addon_files()

BEFORE = """
now = 100
GetTime = function() return now end
C_Spell = { GetSpellName = function(id)
  if id == 2575 then return "Mining" elseif id == 2366 then return "Herb Gathering" end
  return "Other"
end }
skills = {}
GetNumSkillLines = function() return #skills end
GetSkillLineInfo = function(i) local s = skills[i] return s[1], false, true, s[2] end
UnitGUID = function() return nil end
loot = {}
GetNumLootItems = function() return #loot end
GetLootSourceInfo = function(i) return loot[i].guid, loot[i].qty end
GetLootSlotLink = function(i) return loot[i].link end
GetLootSlotInfo = function(i) return 'icon', 'name', loot[i].qty end
"""


# object IDs: Peacebloom 1618, Silverleaf 1617, Mageroyal 1620, Copper Vein 1731
def guid(obj, spawn):
    return "GameObject-0-4372-0-17-%d-%08X" % (obj, spawn)


def main():
    check = sandbox.Checks()
    lua = sandbox.load(FILES, before=BEFORE)
    G = lua.globals()
    casts = [0]

    def at(x, y):
        G.player.x, G.player.y = x / 1000, y / 1000

    def gather(spell, target, source, item=2447):
        """A cast of `spell` at `target`, then the loot window from `source`."""
        casts[0] += 1
        cast = "cast%d" % casts[0]
        lua.execute("ns:Fire('UNIT_SPELLCAST_SENT', 'player', %r, %r, %d)" % (target, cast, spell))
        lua.execute("ns:Fire('UNIT_SPELLCAST_SUCCEEDED', 'player', %r)" % cast)
        rows = [lua.table_from({"guid": source, "qty": 1,
                                "link": "|cffffffff|Hitem:%d::::::::60:::::|h[x]|h|r" % item})]
        G.loot = lua.table_from(rows)
        lua.execute("ns:Fire('LOOT_READY')")

    def spots():
        return int(lua.eval("#ns.db.spots"))

    def spot(i):
        return lua.eval("ns.db.spots[%d]" % i)

    # the data
    check(lua.eval("ns.OBJECTS[1618]") == "Peacebloom" and lua.eval("ns.OBJECTS[3724]") == "Peacebloom",
          "herb object IDs name their herb")
    check(lua.eval("ns:Kind('Black Lotus')") == "herbs" and lua.eval("ns:Kind('Copper Vein')") == "veins"
          and lua.eval("ns:Kind('Solid Chest')") == "chests", "every node has a kind")
    check(lua.eval("ns:NodeInfo('Icecap').skill") == 290, "herbs need their Herbalism skill")
    check(lua.eval("ns.db.settings.herbs") is True, "herbs are on by default")

    # gathering an herb saves it
    at(100, 100)
    gather(2366, "Peacebloom", guid(1618, 1))
    check(spots() == 1 and spot(1).lastOre == "Peacebloom" and spot(1).visits == 1,
          "Herb Gathering an herb saves a spot")
    check(lua.eval("ns.db.yield['Peacebloom'].v") == 1, "its loot is counted (yield)")

    # in another client language: the object ID names it, the cast's name is learned
    at(300, 100)
    gather(2366, "Pacifique", guid(1618, 2))
    check(spots() == 2 and spot(2).lastOre == "Peacebloom" and lua.eval("ns.db.names['Pacifique']") == "Peacebloom",
          "a local herb name is learned from the object ID")

    # an herb a few yards from a vein: two spots
    at(105, 100)
    gather(2575, "Copper Vein", guid(1731, 3), item=2770)
    check(spots() == 3 and spot(3).lastOre == "Copper Vein", "a vein next to an herb is a separate spot")
    # half an hour later another herb grew at the herb's spot
    G.clock = G.clock + 1800
    at(102, 100)
    gather(2366, "Silverleaf", guid(1617, 4), item=765)
    check(spots() == 3 and spot(1).ores["Silverleaf"] is not None and spot(1).visits == 2,
          "another herb at the herb's spawn point joins the herb spot, not the vein's")
    check(lua.eval("ns.db.respawn['Silverleaf'][1]") == 1800, "gathered again later: a respawn sample")

    # skill: herbs against Herbalism, veins against Mining
    G.skills = lua.table_from([lua.table_from(["Mining", 300]), lua.table_from(["Herbalism", 40])])
    lua.execute("ns:Fire('SPELLS_CHANGED')")
    check(lua.eval("ns:SkillRank(ns.db.spots[1])") == 40 and lua.eval("ns:SkillRank(ns.db.spots[3])") == 300,
          "herb spots use the Herbalism rank, veins the Mining rank")
    at(500, 500)
    gather(2366, "Mageroyal", guid(1620, 5), item=785)
    check(not lua.eval("ns:CanMine(ns.db.spots[4])") and lua.eval("ns:CanMine(ns.db.spots[1])"),
          "Mageroyal (50) is dimmed at Herbalism 40, Peacebloom isn't")
    G.skills = lua.table_from([lua.table_from(["Mining", 300]), lua.table_from(["Herboristerie", 60])])
    lua.execute("ns:Fire('SPELLS_CHANGED')")
    check(lua.eval("ns:CanMine(ns.db.spots[4])"), "the French skill line name counts too")

    # /vk only herbs, /vk only <herb>
    check(lua.eval("ns:ResolveOreKey('herbs')") == "herbs", "/vk only herbs")
    lua.execute("ns.db.settings.only = 'herbs'")
    check(lua.eval("ns:IsShown(ns.db.spots[1])") and not lua.eval("ns:IsShown(ns.db.spots[3])"),
          "showing herbs only: herb spots shown, veins hidden")
    lua.execute("ns.db.settings.only = ns:ResolveOreKey('Mageroyal')")
    check(lua.eval("ns:IsShown(ns.db.spots[4])") and not lua.eval("ns:IsShown(ns.db.spots[1])"),
          "showing one herb only")
    lua.execute("ns.db.settings.only = false")

    # turned off: hidden, not recorded
    lua.execute("ns.db.settings.herbs = false")
    check(not lua.eval("ns:IsShown(ns.db.spots[1])") and lua.eval("ns:IsShown(ns.db.spots[3])"),
          "herbs off: herb spots hidden, veins still shown")
    at(800, 800)
    lua.execute("ns:RecordSeen('Peacebloom', 800, 800, 0, 1, 0.8, 0.8, 5, 5)")
    check(spots() == 4, "herbs off: a hovered herb isn't saved")
    lua.execute("ns.db.settings.herbs = true")
    lua.execute("ns:RecordSeen('Peacebloom', 800, 800, 0, 1, 0.8, 0.8, 5, 5)")
    check(spots() == 5 and spot(5).seenAt is not None, "herbs on: a hovered herb is saved")

    # a hover whose name the game hides only marks a spot of the tracked kind
    G.clock = G.clock + 3600
    seen = spot(3).seenAt
    what = lua.eval("ns:RecordSeenAt(105, 100, 0, 3, 'herbs')")
    check(spot(3).seenAt == seen and spot(1).seenAt is not None,
          "Find Herbs on: a nameless dot marks the herb spot, not the vein: " + str(what))

    # spawn groups: herbs and veins apart
    check(lua.eval("ns:SpawnGroup(ns.db.spots[1]) ~= ns:SpawnGroup(ns.db.spots[3])"),
          "herbs and veins never share a spawn group")

    # /vk zones: herbs when asked for, or when there are no veins
    zones = lua.eval("ns:RankZones(nil)")
    check(len(zones) == 1 and zones[1].n == 1, "/vk zones without an ore: veins only")
    zones = lua.eval("ns:RankZones('herbs')")
    check(len(zones) == 1 and zones[1].n == 4, "/vk zones herbs ranks the herb spots")

    # /vk pool: a separate verdict for herbs
    lua.execute("""
      ns.db.visits['Copper Vein'] = { 20, 22, 1, 12 }
      ns.db.visits['Peacebloom'] = { 5, 20, 4, 12 }
      wipe(printed)
      ns:PrintPool()
    """)
    out = "\n".join(str(G.printed[i]) for i in range(1, len(G.printed) + 1))
    check("veins: veins mostly come back where they were" in out, "/vk pool: the veins' own verdict:\n" + out)
    check("herbs: a spot's timer hardly changes the odds: herbs come back" in out, "/vk pool: the herbs' own verdict")
    check("had an herb" in out, "/vk pool: herbs counted as herbs")

    check.finish()


main()
