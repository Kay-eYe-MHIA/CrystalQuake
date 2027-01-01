-- Stomps: shockwave, shards, and crystals that surface in the arena.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage").Shared
local World = require(Shared.Config.World)
local Logic = require(Shared.Logic)
local DataService = require(script.Parent.DataService)
local Hub = require(script.Parent.Hub)
local Remotes = require(script.Parent.Remotes)

local Stomping = {}

local rng = Random.new()
local lastStomp = {} -- [Player] = os.clock()
local liveCrystals = {} -- [Player] = count of uncollected crystals
local lastFullWarning = {} -- [Player] = os.clock()

local function shockwaveRadius(power: number): number
	return math.clamp(10 + math.log10(power + 1) * 6, 10, World.Hub.arenaRadius)
end

local function spawnCrystal(player: Player, origin: Vector3, radius: number, crystalId: string)
	local crystal = World.CrystalById[crystalId]
	local angle = rng:NextNumber() * math.pi * 2
	local distance = 5 + rng:NextNumber() * (radius - 5)
	local ground = Hub.clampToArena(origin + Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance))
	local size = 2 + crystal.index * 0.6

	local part = Instance.new("Part")
	part.Name = crystal.id .. "Crystal"
	part.Anchored = true
	part.CanCollide = false
	part.Size = Vector3.new(size * 0.7, size * 1.5, size * 0.7)
	part.Color = crystal.color
	part.Material = Enum.Material.Neon
	part.Transparency = 0.15
	part:SetAttribute("OwnerId", player.UserId)
	local tilt = CFrame.Angles(math.rad(rng:NextInteger(-20, 20)), rng:NextNumber() * math.pi, math.rad(rng:NextInteger(-20, 20)))
	local resting = CFrame.new(ground + Vector3.new(0, size * 0.6, 0)) * tilt
	part.CFrame = resting - Vector3.new(0, size * 1.6, 0)

	local light = Instance.new("PointLight")
	light.Color = crystal.color
	light.Range = 10
	light.Parent = part

	part.Parent = Hub.crystalFolder
	TweenService:Create(part, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = resting }):Play()

	liveCrystals[player] = (liveCrystals[player] or 0) + 1
	local finished = false
	local function finish()
		if finished then
			return
		end
		finished = true
		if liveCrystals[player] then
			liveCrystals[player] -= 1
		end
		part:Destroy()
	end

	part.Touched:Connect(function(hit)
		if finished then
			return
		end
		local character = player.Character
		if not character or not hit:IsDescendantOf(character) then
			return
		end
		local data = DataService.get(player)
		if not data then
			return
		end
		if Logic.storedCrystals(data) >= World.MaxStoredCrystals then
			local now = os.clock()
			if now - (lastFullWarning[player] or 0) > 4 then
				lastFullWarning[player] = now
				Remotes.Notify:FireClient(player, "Crystal storage is full. Open some on your Quake-Pad!", "error")
			end
			return
		end
		data.crystals[crystalId] = (data.crystals[crystalId] or 0) + 1
		finish()
		DataService.pushState(player)
	end)

	task.delay(World.Stomp.crystalLifetime, finish)
end

function Stomping.stomp(player: Player)
	local data = DataService.get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not data or not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	if not Hub.inArena(root.Position) then
		return
	end
	local now = os.clock()
	-- Small tolerance so a client that fires right as its cooldown ends is not dropped.
	if now - (lastStomp[player] or 0) < Logic.stompCooldown(data) - 0.15 then
		return
	end
	lastStomp[player] = now

	local power = Logic.stompPower(data)
	local radius = shockwaveRadius(power)
	data.shards += Logic.stompShards(power) * Logic.boostMult(data, "Shards", Workspace:GetServerTimeNow())

	local ground = Hub.clampToArena(root.Position)
	Remotes.Shockwave:FireAllClients(ground, radius)

	local count = Logic.rollCrystalCount(rng, data)
	local room = World.Stomp.maxLiveCrystals - (liveCrystals[player] or 0)
	for _ = 1, math.min(count, room) do
		spawnCrystal(player, root.Position, radius, Logic.rollCrystalTier(rng, power))
	end

	DataService.pushStats(player)
end

function Stomping.start()
	Players.PlayerRemoving:Connect(function(player)
		lastStomp[player] = nil
		liveCrystals[player] = nil
		lastFullWarning[player] = nil
		for _, crystal in ipairs(Hub.crystalFolder:GetChildren()) do
			if crystal:GetAttribute("OwnerId") == player.UserId then
				crystal:Destroy()
			end
		end
	end)
end

return Stomping
