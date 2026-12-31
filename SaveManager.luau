-- SaveManager: a small, safe way to save player data in Roblox.
-- 1. When a data store request fails, it tries again.
-- 2. A failed load is never saved, so it cannot overwrite real progress with nothing.
-- 3. One save per player at a time, and an old save never covers a newer one.
-- MIT License

local Players = game:GetService("Players")
local STUDIO = game:GetService("RunService"):IsStudio()

local SaveManager = {}
SaveManager.__index = SaveManager

-- Copies the data, so a save that has to wait still holds everything from one moment
local function copy(value)
	if type(value) ~= "table" then return value end
	local new = {}
	for k, v in value do new[k] = copy(v) end
	return new
end

-- storeName: the name of the data store. options (all optional):
-- Every = seconds between automatic saves, LoadTries, SaveTries, Pause = seconds before the second try,
-- Store = {Read = function(userId), Write = function(userId, data)} to test without real data stores
function SaveManager.new(storeName, options)
	options = options or {}
	local self = setmetatable({}, SaveManager)
	self.Every = options.Every or 120
	self.LoadTries = options.LoadTries or (STUDIO and 1 or 5)
	self.SaveTries = options.SaveTries or 4
	self.Pause = options.Pause or 1
	self._state = {}
	self._open = 0
	local store
	local function real()
		store = store or game:GetService("DataStoreService"):GetDataStore(storeName)
		return store
	end
	self.Store = options.Store or {
		Read = function(userId) return (real():GetAsync("User_" .. userId)) end,
		Write = function(userId, data) real():SetAsync("User_" .. userId, data, {userId}) end,
	}
	return self
end

-- Returns true and the saved data (nil for a new player), or false when loading failed
function SaveManager:Load(player)
	for try = 1, self.LoadTries do
		local ok, data = pcall(self.Store.Read, player.UserId)
		if not player.Parent then return false end
		if ok then
			self._state[player] = {asked = 0, done = 0, open = 0, busy = false, at = os.clock()}
			return true, data
		end
		warn(`[SaveManager] could not load {player.Name}, try {try}: {data}`)
		if try < self.LoadTries then task.wait(self.Pause * try) end
		if not player.Parent then return false end
	end
	return false
end

-- Saves the data. Returns true when it is stored. Does nothing when the player's data never loaded
function SaveManager:Save(player, data)
	local state = self._state[player]
	if not state then return false end
	data = copy(data)
	state.asked += 1
	local mine, worked = state.asked, false
	state.open += 1
	self._open += 1
	for try = 1, self.SaveTries do
		while state.busy do task.wait(0.1) end
		if state.done >= mine then worked = true break end -- a newer save is already stored
		state.busy = true
		local ok, problem = pcall(self.Store.Write, player.UserId, data)
		state.busy = false
		if ok then
			state.done, state.at, worked = mine, os.clock(), true
			break
		end
		warn(`[SaveManager] could not save {player.Name}, try {try}: {problem}`)
		if try < self.SaveTries then task.wait(self.Pause * 1.5 * try) end
	end
	state.open -= 1
	self._open -= 1
	return worked
end

function SaveManager:IsLoaded(player) return self._state[player] ~= nil end
function SaveManager:IsBusy() return self._open > 0 end
function SaveManager:Forget(player) self._state[player] = nil end
function SaveManager:IsDue(player)
	local state = self._state[player]
	return state ~= nil and state.open == 0 and os.clock() - state.at >= self.Every
end

-- Saves by itself: every few minutes, when a player leaves, and when the server closes.
-- collect(player) returns the data to save, or nil to skip. onLeft(player) runs after the last save: clean up there
function SaveManager:Start(collect, onLeft)
	local function save(player)
		if not self:IsLoaded(player) then return false end
		local data = collect(player)
		return data ~= nil and self:Save(player, data)
	end
	task.spawn(function()
		while task.wait(5) do
			for _, player in Players:GetPlayers() do
				if self:IsDue(player) then task.spawn(save, player) end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		save(player)
		self:Forget(player)
		if onLeft then onLeft(player) end
	end)
	game:BindToClose(function()
		local from = os.clock()
		for _, player in Players:GetPlayers() do task.spawn(save, player) end
		while self:IsBusy() and os.clock() - from < 27 do task.wait(0.1) end
	end)
end

return SaveManager
