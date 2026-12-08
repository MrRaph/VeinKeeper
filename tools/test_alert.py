"""Tests the pass alert (VeinKeeper/Alert.lua): a chat line and a sound when
you come near a saved spot that's likely back.

    pip install lupa
    python tools/test_alert.py
"""
import sandbox

FILES = sandbox.addon_files()

BEFORE = """
sounds = 0
SOUNDKIT = { MAP_PING = 1 }
PlaySound = function() sounds = sounds + 1 end
"""


def main():
    check = sandbox.Checks()
    lua = sandbox.load(FILES, before=BEFORE)
    G = lua.globals()

    def at(x, y):
        G.player.x, G.player.y = x / 1000, y / 1000
        for t in list(G.tickers.values()):
            if not t.cancelled:
                t.fn()

    def mine(x, y, node="Copper Vein"):
        G.player.x, G.player.y = x / 1000, y / 1000
        lua.execute("ns:Record(%r)" % node)

    def out():
        text = "\n".join(str(G.printed[i]) for i in range(1, len(G.printed) + 1))
        lua.execute("wipe(printed)")
        return text

    def later(sec):
        G.clock = G.clock + sec

    mine(100, 100)
    at(400, 400)
    later(7200)
    out()

    at(300, 100)
    check("likely back nearby" not in out(), "200 yd away: no alert")
    at(180, 100)
    text = out()
    check("likely back nearby" in text and "80 yd" in text and "west" in text,
          "within 100 yd of a spot likely back: alert with distance and direction:\n" + text)
    check(G.sounds == 1, "with a sound")

    later(20)
    at(170, 100)
    check("likely back nearby" not in out(), "the same spot doesn't alert twice")

    # mined again and back later: it alerts again
    mine(100, 100)
    at(400, 400)
    later(7200)
    at(100, 190)
    text = out()
    check("likely back nearby" in text and "north" in text, "mined since: alerts again, to the north:\n" + text)

    # not back yet: no alert
    mine(100, 100)
    at(400, 400)
    later(60)
    at(180, 100)
    check("likely back nearby" not in out(), "a spot not back yet doesn't alert")

    # two spots back at once: the nearest, and a count of the rest
    mine(500, 500)
    mine(540, 500, "Tin Vein")
    at(900, 900)
    later(7200)
    at(590, 500)
    text = out()
    check("Tin" in text and "50 yd" in text and "and 1 more" in text, "the nearest named, the other counted:\n" + text)

    # alerts every GAP seconds at most
    mine(800, 100)
    mine(800, 400)
    at(950, 950)
    later(7200)
    at(800, 180)
    check("likely back nearby" in out(), "the first spot alerts")
    later(5)
    at(800, 320)
    check("likely back nearby" not in out(), "no second alert within 10 s")
    later(6)
    at(800, 321)
    check("likely back nearby" in out(), "after 10 s it can alert again")

    # standing right at it: nothing to say
    mine(300, 700)
    at(950, 950)
    later(7200)
    at(305, 700)
    check("likely back nearby" not in out(), "within 20 yd: no alert")

    # untouched imports don't alert
    mine(700, 700)
    lua.execute("local s = ns.db.spots[#ns.db.spots]; s.last = nil; s.seenAt = nil; s.imported = clock")
    at(950, 950)
    later(7200)
    at(700, 760)
    check("likely back nearby" not in out(), "an imported spot you never visited doesn't alert")

    # alerts off; sound off
    mine(100, 600)
    at(950, 950)
    later(7200)
    lua.execute("ns.db.settings.alert = false")
    at(100, 660)
    check("likely back nearby" not in out(), "alerts off: silent")
    lua.execute("ns.db.settings.alert = true; ns.db.settings.alertSound = false")
    n = G.sounds
    at(100, 661)
    check("likely back nearby" in out() and G.sounds == n, "sound off: the line without the sound")

    # in combat: nothing
    mine(600, 300)
    at(950, 950)
    later(7200)
    lua.execute("UnitAffectingCombat = function() return true end")
    at(600, 360)
    check("likely back nearby" not in out(), "in combat: no alert")

    check.finish()


main()
