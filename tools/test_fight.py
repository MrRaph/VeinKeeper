"""Tests the fight advice (VeinKeeper/Fight.lua): fight times learned from
combat, and whether there's time to fight before the next vein near you.

    pip install lupa
    python tools/test_fight.py
"""
import sandbox

FILES = sandbox.addon_files()

BEFORE = """
now = 100
GetTime = function() return now end
combat = false
UnitAffectingCombat = function() return combat end
target = nil
UnitExists = function() return target ~= nil end
UnitCanAttack = function() return target == 'mob' end
UnitIsDead = function() return false end
"""


def main():
    check = sandbox.Checks()
    lua = sandbox.load(FILES, before=BEFORE)
    G = lua.globals()

    def at(x, y):
        G.player.x, G.player.y = x / 1000, y / 1000

    def mine(x, y, node="Copper Vein"):
        at(x, y)
        lua.execute("ns:Record(%r)" % node)

    def fight(sec):
        lua.execute("combat = true ns:Fire('PLAYER_REGEN_DISABLED')")
        G.now = G.now + sec
        lua.execute("combat = false ns:Fire('PLAYER_REGEN_ENABLED')")

    def advice():
        r = lua.eval("{ ns:FightAdvice() }")
        return r[1], r[3]

    def out():
        text = "\n".join(str(G.printed[i]) for i in range(1, len(G.printed) + 1))
        lua.execute("wipe(printed)")
        return text

    # fight times: the default until 3, then the upper quartile
    check(lua.eval("(ns:FightTime())") == 30, "no fights timed: 30 s")
    for sec in (20, 25, 40, 22, 1):
        fight(sec)
    check(list(lua.eval("ns.db.fights").values()) == [20, 25, 40, 22], "fights timed; a 1 s blip isn't kept")
    check(lua.eval("(ns:FightTime())") == 40, "a long fight: the upper quartile (40 s of 20, 22, 25, 40)")
    lua.execute("ns.db.fights = { 20, 22, 25, 28, 30, 21, 24, 26 }")
    check(lua.eval("(ns:FightTime())") == 28, "8 fights: the 7th shortest (28 s)")

    # no spots around: no advice
    at(500, 500)
    check(advice()[0] is None, "no spots near: no advice")

    # a copper spot mined just now, respawn 10 min: plenty of time to fight
    mine(100, 100)
    at(150, 100)
    state, wait = advice()
    check(state == "ok" and abs(wait - 600) < 1, "vein back in 10 min, fights ~28 s: fight OK")

    # 30 s before it's back: hold
    G.clock = G.clock + 570
    state, wait = advice()
    check(state == "hold" and abs(wait - 30) < 1, "vein back in 30 s, fights ~28 s (+10 s margin): hold")
    lua.execute("ns:PrintFight()")
    text = out()
    check("Hold" in text and "Copper Vein" in text and "30s" in text, "/vk fight says so:\n" + text)

    # back: mine first
    G.clock = G.clock + 60
    check(advice()[0] == "up", "vein likely back: mine first")

    # a spot 300 yd away doesn't count
    at(400, 100)
    check(advice()[0] is None, "spots further than 150 yd don't count")

    # targeting a monster while holding warns once, not in combat, not a friend
    lua.execute("ns.db.settings.fightAdvice = true")
    mine(100, 100)
    G.clock = G.clock + 580
    at(140, 100)
    out()
    G.target = "friend"
    lua.execute("ns:Fire('PLAYER_TARGET_CHANGED')")
    check("careful" not in out(), "targeting a friendly unit: no warning")
    G.target = "mob"
    lua.execute("ns:Fire('PLAYER_TARGET_CHANGED')")
    text = out()
    check("careful" in text and "Copper Vein" in text, "targeting a monster while holding: a warning:\n" + text)
    lua.execute("ns:Fire('PLAYER_TARGET_CHANGED')")
    check("careful" not in out(), "not again within 15 s")
    G.now = G.now + 20
    lua.execute("combat = true ns:Fire('PLAYER_TARGET_CHANGED') combat = false")
    check("careful" not in out(), "already in combat: no warning")
    lua.execute("ns.db.settings.fightAdvice = false ns:Fire('PLAYER_TARGET_CHANGED')")
    check("careful" not in out(), "advice off: no warning")

    # when fight OK, targeting says nothing
    lua.execute("ns.db.settings.fightAdvice = true")
    mine(100, 100)
    G.now = G.now + 20
    lua.execute("ns:Fire('PLAYER_TARGET_CHANGED')")
    check("careful" not in out(), "fight OK: no warning")

    check.finish()


main()
