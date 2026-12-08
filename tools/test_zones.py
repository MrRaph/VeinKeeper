"""Tests /vk zones (VeinKeeper/Zones.lua): zones ranked by the veins and ore
an hour a loop through their spots would give.

    pip install lupa
    python tools/test_zones.py
"""
import re

import sandbox

FILES = sandbox.addon_files()

# map 2 is a second zone, laid over the same test square
BEFORE = """
C_Map.GetMapInfo = function(id) if id == 999 then return nil end
  return { name = id == 2 and "Farzone" or "Testzone", mapType = 3 } end
"""


def main():
    check = sandbox.Checks()
    lua = sandbox.load(FILES, before=BEFORE)
    G = lua.globals()

    def mine(x, y, node="Copper Vein"):
        G.player.x, G.player.y = x / 1000, y / 1000
        lua.execute("ns:Record(%r)" % node)

    def out():
        text = "\n".join(str(G.printed[i]) for i in range(1, len(G.printed) + 1))
        lua.execute("wipe(printed)")
        return text

    lua.execute("ns:PrintZones('')")
    check("no zone has saved spots" in out(), "no spots: says so")

    # Testzone: four copper spots on a 100 yd square
    for x, y in ((100, 100), (200, 100), (200, 200), (100, 200)):
        mine(x, y)
    # Farzone: two copper spots 800 yd apart
    mine(100, 900)
    mine(900, 900)
    lua.execute("for i = 5, 6 do ns.db.spots[i].map = 2 end")

    zones = lua.eval("ns:RankZones(nil)")
    first, second = zones[1], zones[2]
    check(len(zones) == 2 and first.name == "Testzone" and second.name == "Farzone",
          "the close-together spots rank first")
    check(first.n == 4 and second.n == 2, "spots counted per zone")
    # Testzone: lap 400 yd / 11 + 4 x 6 s = 60 s, quicker than the 10 min
    # respawn: 4 veins every 600 s = 24 an hour
    check(abs(first.lap - (400 / 11 + 24)) < 0.01, "lap: loop length ridden plus mining (%.1f s)" % first.lap)
    check(abs(first.veins - 24) < 0.01, "lap quicker than respawn: veins come at the respawn rate (%.2f)" % first.veins)
    # Farzone: lap 1600 / 11 + 12 = 157 s, so 2 veins every 600 s
    lap2 = 1600 / 11 + 12
    check(abs(second.lap - lap2) < 0.01, "a two-spot loop goes there and back")
    check(abs(second.veins - 12) < 0.01, "fewer spots, fewer veins (%.2f)" % second.veins)
    check(first.ore is None, "no yield counts: no ore an hour")

    # once Farzone's veins are known to come back after 130 s, quicker than
    # its lap, it gives a vein a lap at each spot and ranks first
    lua.execute("for i = 5, 6 do ns.db.spots[i].minGap = 130 end")
    zones = lua.eval("ns:RankZones(nil)")
    check(zones[1].name == "Farzone" and abs(zones[1].veins - 2 * 3600 / lap2) < 0.01,
          "lap slower than respawn: a vein a lap (%.2f)" % zones[1].veins)
    lua.execute("for i = 5, 6 do ns.db.spots[i].minGap = nil end")

    # with yield counts: 2 ore a visit, so 48 ore an hour in Testzone
    lua.execute("ns.db.yield['Copper Vein'] = { v = 4, t = 4, i = { [2770] = { 8, 4 } } }")
    zones = lua.eval("ns:RankZones(2770)")
    check(abs(zones[1].ore - 48) < 0.01 and not zones[1].guessed, "ore an hour from ore a visit (%.1f)" % zones[1].ore)

    lua.execute("ns:PrintZones('copper')")
    text = out()
    check("1. " in text and "Testzone" in text and "Farzone" in text, "/vk zones copper lists both zones")
    check("~24 veins an hour" in text and "~48 " in text, "it shows veins and ore an hour:\n" + text)
    check(re.search(r"\|cff40ff40Testzone\|r", text) is not None, "the zone you're in is highlighted")

    lua.execute("ns:PrintZones('mithril')")
    check("no saved spots for" in out(), "an ore without spots: says so")

    # a vein type without counts gets the average of the others for that ore
    mine(150, 150, "Poor Copper Vein")
    zones = lua.eval("ns:RankZones(2770)")
    check(zones[1].n == 5 and zones[1].guessed, "a type without counts is guessed from the others")

    # spots above your skill don't count
    lua.execute("""
      ns.SkillRank = function() return 1 end
      ns.CanMine = function(_, s) return ns:MinSkill(s) <= 1 end
    """)
    mine(300, 300, "Mithril Deposit")
    zones = lua.eval("ns:RankZones(nil)")
    check(zones[1].n == 5, "spots you can't mine yet are left out")

    check.finish()


main()
