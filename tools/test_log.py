"""Tests the journal (VeinKeeper/Log.lua): what's written, when, and how
much is kept.

    pip install lupa
    python tools/test_log.py
"""
import sandbox

FILES = sandbox.addon_files()
GUID = "GameObject-0-4469-0-12-1731-00001A2B3C"


def main():
    check = sandbox.Checks()
    lua = sandbox.load(FILES)
    G = lua.globals()

    def log():
        return [l for l in lua.eval("ns.db.log").values()]

    def mine(x, y, node="Copper Vein", guid=None):
        G.player.x, G.player.y = x / 1000, y / 1000
        lua.execute("ns:Record(%r%s)" % (node, ", %r" % guid if guid else ""))

    check(lua.eval("ns.db.settings.log") is False, "off by default")
    mine(100, 100)
    check(log() == [], "off: nothing written")

    lua.execute("ns:LogCommand('on')")
    G.clock = G.clock + 10
    mine(300, 100, guid=GUID)
    lines = log()
    check(len(lines) == 1, "on: a line per mining (%s)" % lines)
    f = lines[0].split(";")
    check(len(f) == 9 and f[1] == "mine" and f[6] == "Copper Vein" and f[7] == "1731:00001A2B3C" and f[8] == "new",
          "mine line: event, ore, node id:spawn, new spot (%s)" % lines[0])
    check(int(f[0]) == G.clock and f[2] == "1", "time and the spot's journal number")
    check(lua.eval("ns.db.spots[2].lid") == 1, "the spot keeps its number")

    mine(300, 100, guid=GUID)
    check(log()[-1].endswith(";tap"), "same GUID again: another tap of the vein")
    G.clock = G.clock + 3600
    mine(300, 100, guid=GUID[:-1] + "D")
    check(log()[-1].endswith(";visit") and log()[-1].split(";")[2] == "1", "a new GUID later: a new vein, same spot")

    lua.execute("ns:MarkEmpty(ns.db.spots[1])")
    f = log()[-1].split(";")
    check(f[1] == "empty" and f[2] == "2" and f[8] == "checked", "found empty (%s)" % log()[-1])

    # a visit that finds nothing
    G.clock = G.clock + 7200
    G.player.x, G.player.y = 0.3, 0.3
    for t in list(G.tickers.values()):
        if not t.cancelled:
            t.fn()
    G.player.x, G.player.y = 0.102, 0.100
    for t in list(G.tickers.values()):
        if not t.cancelled:
            t.fn()
    G.player.x, G.player.y = 0.102, 0.200
    for t in list(G.tickers.values()):
        if not t.cancelled:
            t.fn()
    check(log()[-1].split(";")[1] == "visit" and log()[-1].endswith(";up-"), "a visit without a vein (%s)" % log()[-1])

    # only the latest are kept
    n = len(log())
    lua.execute("for i = 1, 5600 do ns:Log('seen', ns.db.spots[1], nil, nil, 'ring') end")
    check(len(log()) <= 5500 and log()[-1].endswith(";ring"), "trimmed to the latest lines (%d)" % len(log()))

    lua.execute("ns:LogCommand('off')")
    k = len(log())
    mine(100, 100)
    check(len(log()) == k, "off again: lines kept, nothing added")
    lua.execute("ns:LogCommand('clear')")
    check(log() == [], "clear empties it")
    return check.finish()


if __name__ == "__main__":
    raise SystemExit(main())
