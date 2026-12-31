# Roblox SaveManager

A small module that saves player data in Roblox games without losing it.

## What it does

- **Tries again** when a data store request fails, both for loading and saving.
- **Never overwrites real progress** after a failed load.
- **Saves automatically** every 2 minutes, when a player leaves, and when the server closes.
- **Keeps saves in order**, so an old save that had to retry never covers a newer one.
- **Can be tested without real data stores**, by passing in your own `Store`.

## Install

1. In Roblox Studio, add a **ModuleScript** to `ServerScriptService` and name it `SaveManager`.
2. Paste in the contents of `SaveManager.luau`.
3. Publish your game. Data stores only work in published games.

To test saving in Studio, turn on **Game Settings > Security > Enable Studio Access to API Services**. Studio then uses your game's real data, so use a separate test game.

## Use

```lua
local SaveManager = require(script.Parent.SaveManager)
local saves = SaveManager.new("PlayerData_v1")

-- When a player joins
local ok, data = saves:Load(player)
-- ok = false: loading failed, and nothing will be saved this visit
-- data = nil: a new player

-- Once, when the server starts
saves:Start(function(player)
	return {Coins = player:GetAttribute("Coins")}
end)

-- After something important, like a purchase
local stored = saves:Save(player, {Coins = player:GetAttribute("Coins")})
```

`Example.server.luau` has a complete script.

## Options

Pass these as the second argument of `SaveManager.new`:

| Option | Default | Meaning |
| --- | --- | --- |
| `Every` | 120 | Seconds between automatic saves |
| `LoadTries` | 5 (1 in Studio) | How often to try loading |
| `SaveTries` | 4 | How often to try saving |
| `Pause` | 1 | Seconds before the second try. Later pauses are longer |
| `Store` | Roblox data stores | Your own `Read` and `Write` functions, for tests |

## Limits

- There is no session locking. A player who moves to another server very quickly could load data from just before their last save.
- Save only data that Roblox data stores accept: numbers, text, true/false and tables of those.

## License

MIT. Free to use, change and share.
