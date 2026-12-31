-- Example: saves Coins and Level. Put this Script and the SaveManager ModuleScript in ServerScriptService.
local Players = game:GetService("Players")
local SaveManager = require(script.Parent.SaveManager)

local saves = SaveManager.new("PlayerData_v1")
local DEFAULT = {Coins = 0, Level = 1}

local function join(player)
	local ok, data = saves:Load(player)
	if not player.Parent then return end
	data = data or {}
	for key, value in DEFAULT do
		player:SetAttribute(key, if data[key] ~= nil then data[key] else value)
	end
	if not ok then
		-- Nothing will be saved this visit, so the real progress stays safe. Tell the player to join again.
		warn(player.Name .. "'s data did not load")
	end
end

saves:Start(function(player) -- what to save
	local data = {}
	for key in DEFAULT do data[key] = player:GetAttribute(key) end
	return data
end)

Players.PlayerAdded:Connect(join)
for _, player in Players:GetPlayers() do task.spawn(join, player) end
