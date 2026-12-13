<img src="logo/logo-400.png" width="96" align="right" alt="SkySpit logo">

# SkySpit

A World of Warcraft: Forever addon that spits at Skyborne players when they come into view.

## What it does

- Does `/spit` at a Skyborne player when their nameplate appears, or when you mouse over or target them.
- Order Skyborne and Windshaper Skyborne both count. NPCs don't.
- No spam: each player at most once every 5 minutes, and anyone at most once every 10 seconds.

## Commands

- `/skyspit on` / `/skyspit off` (remembered between sessions)
- `/skyspit check` shows your target's race and whether it counts as Skyborne
- `/skyspit test` treats every player as Skyborne until you run it again
- `/skyspit cooldown <seconds>` sets how often the same player gets spat at (default 300)
- `/skyspit` on its own shows help

For Skyborne on your own faction, turn on friendly nameplates (Shift+V).

## Install

Copy the `SkySpit` folder into `World of Warcraft/_forever_/Interface/AddOns/` and restart the game.

From a clone on macOS: `./install.sh` (set `WOW_ADDONS` if your AddOns folder is elsewhere).

## Tests

The tests run the addon against a stubbed WoW API, no game needed:

```
luajit tests/run.lua   # Lua 5.1, like the game
luacheck SkySpit
```

## License

MIT
