-- Loads, caches and saves player data.
--
-- If a load fails, the player gets a fresh session-only profile that is never
-- written back, so a DataStore outage cannot overwrite a real save.
-- NOTE: there is no session locking yet; add it (or swap in ProfileStore)
-- before trading or anything else dupe-sensitive goes in.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Logic = require(game:GetService("ReplicatedStorage").Shared.Logic)
local Remotes = require(script.Parent.Remotes)

local STORE_NAME = "CrystalquakeV1"
local AUTOSAVE_INTERVAL = 120
local LOAD_ATTEMPTS = 3

local DataService = {}

local profiles = {} -- [Player] = { data, canSave }
local listeners = {} -- called with (player, data) whenever full state is pushed
local store = nil

do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	else
		warn("[Data] DataStore unavailable, progress will not be saved:", result)
	end
end

local function key(player: Player): string
	return "player_" .. player.UserId
end

local function load(player: Player)
	if not store then
		return Logic.newPlayerData(), false
	end
	for attempt = 1, LOAD_ATTEMPTS do
		local ok, result = pcall(function()
			return store:GetAsync(key(player))
		end)
		if ok then
			if type(result) == "table" then
				return Logic.reconcile(result), true
			end
			return Logic.newPlayerData(), true
		end
		warn(string.format("[Data] Load failed for %s (attempt %d): %s", player.Name, attempt, tostring(result)))
		task.wait(2 * attempt)
	end
	return Logic.newPlayerData(), false
end

local function save(player: Player)
	local profile = profiles[player]
	if not profile or not profile.canSave or not store then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync(key(player), profile.data, { player.UserId })
	end)
	if not ok then
		warn(string.format("[Data] Save failed for %s: %s", player.Name, tostring(err)))
	end
end

-- Returns the player's data table, or nil while it is still loading.
function DataService.get(player: Player)
	local profile = profiles[player]
	return profile and profile.data
end

-- Cheap, frequently changing numbers go out as attributes + leaderstats.
function DataService.pushStats(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	player:SetAttribute("Strength", data.strength)
	player:SetAttribute("Shards", data.shards)
	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		(leaderstats:FindFirstChild("Strength") :: any).Value = math.floor(data.strength)
	end
end

-- Sends the full data table. Call after anything other than strength/shards changes.
function DataService.pushState(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	DataService.pushStats(player)
	Remotes.State:FireClient(player, data)
	for _, listener in ipairs(listeners) do
		task.spawn(listener, player, data)
	end
end

-- Lets other server modules react to inventory/team changes.
function DataService.onState(listener: (Player, any) -> ())
	table.insert(listeners, listener)
end

local function onPlayerAdded(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local strength = Instance.new("NumberValue")
	strength.Name = "Strength"
	strength.Parent = leaderstats
	leaderstats.Parent = player

	local data, canSave = load(player)
	if not player:IsDescendantOf(Players) then
		return
	end
	profiles[player] = { data = data, canSave = canSave }
	if not canSave and not RunService:IsStudio() then
		Remotes.Notify:FireClient(player, "Could not load your save. Progress this session will not be kept.", "error")
	end
	DataService.pushState(player)
end

function DataService.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(onPlayerAdded, player)
	end

	Players.PlayerRemoving:Connect(function(player)
		save(player)
		profiles[player] = nil
	end)

	game:BindToClose(function()
		local pending = 0
		for player in pairs(profiles) do
			pending += 1
			task.spawn(function()
				save(player)
				pending -= 1
			end)
		end
		local deadline = os.clock() + 25
		while pending > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)

	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_INTERVAL)
			for player in pairs(profiles) do
				task.spawn(save, player)
			end
		end
	end)
end

return DataService
