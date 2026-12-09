"""Tests the respawn window (VeinKeeper/Panel.lua): one row per spawn group
or lone spot near you, what it says, and in which order.

    pip install lupa
    python tools/test_panel.py
"""
import sandbox

FILES = sandbox.addon_files()


def main():
    check = sandbox.Checks()
    lua = sandbox.load(FILES)
    G = lua.globals()

    def mine(x, y, node="Copper Vein"):
        G.player.x, G.player.y = x / 1000, y / 1000
        lua.execute("ns:Record(%r)" % node)

    def rows(r=300):
        G.player.x, G.player.y = 0.2, 0.15
        lst = lua.eval("(function() local wx, wy, inst = ns:PlayerWorld() return ns:PanelRows(wx, wy, inst, %d) end)()" % r)
        return [dict(row.items()) for row in lst.values()]

    lua.execute("ns.db.respawn['Copper Vein'] = { 600, 600, 600 } ns.db.respawn['Tin Vein'] = { 900, 900, 900 }")
    # a chain of three copper spots, mined long ago, and two mined lately
    for x in (100, 150, 200):
        mine(x, 100)
    G.clock = G.clock + 5000
    mine(250, 100)
    mine(300, 100)
    # a lone tin spot 250 yd away, just mined
    G.clock = G.clock + 300
    mine(200, 400, "Tin Vein")
    # far away: not listed
    mine(900, 900)
    lua.execute("ns:Changed()")

    r = rows()
    check(len(r) == 2, "a row for the group and one for the lone spot (%s)" % r)
    group, tin = r[0], r[1]
    check(group["label"] == "Copper Vein (5)" and group["state"] == "3 of 5 up" and group["wait"] == 0,
          "the group, not known yet: how many are up by their timers (%s)" % group)
    check(tin["label"] == "Tin Vein" and tin["state"] == "in 15m" and tin["wait"] == 900,
          "the lone spot: back in (%s)" % tin)
    check(int(group["d"]) == 50, "distance to the group's nearest spot (%s)" % group["d"])

    # visits show the group is shared: its best chance
    lua.execute("ns.db.visits['Copper Vein'] = { 10, 20, 5, 10 } ns:Changed()")
    g = rows()[0]
    check(g["label"] == "Copper Vein (5)" and g["state"].endswith("% chance") or g["state"] == "up",
          "a shared group: its best chance (%s)" % g["state"])

    # all up rows come first, nearest first; waiting ones by how soon
    G.clock = G.clock + 1000
    r = rows()
    check([x["wait"] for x in r] == [0, 0], "everything back: all worth going (%s)" % [x["wait"] for x in r])
    check(r[0]["d"] <= r[1]["d"], "nearest first")

    # range
    check(len(rows(60)) == 1, "a smaller range lists less")

    # the window: the fight advice first, then the rows
    def text():
        t = lua.eval("ns:PanelText()")
        return list(t.values()) if t else None
    G.player.x, G.player.y = 0.2, 0.15
    lua.execute("ns.db.settings.panel = true ns.db.settings.fightAdvice = true ns:UpdatePanel()")
    t = text()
    check(t and "Mine first" in t[0] and len(t) == 3, "fight advice on the first line, then the rows (%s)" % t)
    lua.execute("ns.db.settings.fightAdvice = false ns:UpdatePanel()")
    t = text()
    check(t and len(t) == 2 and "Mine first" not in t[0], "fight advice off: just the rows (%s)" % t)
    lua.execute("ns.db.settings.panel = false ns.db.settings.fightAdvice = true ns:UpdatePanel()")
    t = text()
    check(t and len(t) == 1 and "Mine first" in t[0], "list off: the fight advice alone (%s)" % t)
    G.player.x, G.player.y = 0.9, 0.1
    lua.execute("ns:UpdatePanel()")
    check(text() is None, "list off and nothing near: hidden")
    lua.execute("ns.db.settings.panel = true ns:UpdatePanel()")
    t = text()
    check(t and len(t) == 1 and "no saved spots" in t[0], "list on, nothing near: says so (%s)" % t)
    return check.finish()


if __name__ == "__main__":
    raise SystemExit(main())
