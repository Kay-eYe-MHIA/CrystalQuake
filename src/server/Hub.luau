-- Builds the central hub from code so the place works straight from
-- `rojo build`, and answers "where is this player standing?" for gameplay.

local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage").Shared
local World = require(Shared.Config.World)
local Format = require(Shared.Format)
local Remotes = require(script.Parent.Remotes)

local Hub = {}

local layout = World.Hub
local ARENA_TOP_Y = 1
local PAD_TOP_Y = 1

local MACHINE_COLORS = {
	Color3.fromRGB(120, 200, 120),
	Color3.fromRGB(90, 170, 230),
	Color3.fromRGB(170, 120, 240),
	Color3.fromRGB(240, 170, 70),
	Color3.fromRGB(240, 90, 110),
}

local function part(props): Part
	local instance = Instance.new("Part")
	instance.Anchored = true
	instance.TopSurface = Enum.SurfaceType.Smooth
	instance.BottomSurface = Enum.SurfaceType.Smooth
	for name, value in pairs(props) do
		(instance :: any)[name] = value
	end
	return instance
end

local function sign(parent: BasePart, lines: { string }, offsetY: number)
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(240, 26 * #lines)
	billboard.StudsOffset = Vector3.new(0, offsetY, 0)
	billboard.MaxDistance = 160
	billboard.AlwaysOnTop = false
	for index, text in ipairs(lines) do
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.new(1, 0, 0, 26)
		label.Position = UDim2.fromOffset(0, 26 * (index - 1))
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		label.TextColor3 = if index == 1 then Color3.new(1, 1, 1) else Color3.fromRGB(200, 225, 255)
		label.TextStrokeTransparency = 0.4
		label.Text = text
		label.Parent = billboard
	end
	billboard.Parent = parent
end

Hub.part = part
Hub.sign = sign

local function buildShop(parent: Instance)
	local origin = World.Shop.position
	local wood = Color3.fromRGB(120, 88, 62)
	local shop = Instance.new("Folder")
	shop.Name = "Shop"

	part({
		Name = "Floor",
		Size = Vector3.new(26, 1, 22),
		Position = origin + Vector3.new(0, 0.5, 0),
		Color = Color3.fromRGB(70, 62, 58),
		Material = Enum.Material.WoodPlanks,
		Parent = shop,
	})
	part({
		Name = "BackWall",
		Size = Vector3.new(1, 12, 22),
		Position = origin + Vector3.new(-12.5, 7, 0),
		Color = wood,
		Material = Enum.Material.Wood,
		Parent = shop,
	})
	for _, z in ipairs({ -10.5, 10.5 }) do
		part({
			Name = "Pillar",
			Size = Vector3.new(1, 12, 1),
			Position = origin + Vector3.new(12, 7, z),
			Color = wood,
			Material = Enum.Material.Wood,
			Parent = shop,
		})
	end
	local roof = part({
		Name = "Roof",
		Size = Vector3.new(28, 1, 24),
		Position = origin + Vector3.new(0, 13.5, 0),
		Color = Color3.fromRGB(80, 200, 255),
		Material = Enum.Material.Metal,
		Parent = shop,
	})
	sign(roof, { "SHOP", "Crystals, boosts and trade" }, 4)

	local counter = part({
		Name = "Counter",
		Size = Vector3.new(3, 3.5, 14),
		Position = origin + Vector3.new(-5, 2.75, 0),
		Color = Color3.fromRGB(58, 66, 94),
		Material = Enum.Material.Metal,
		Parent = shop,
	})
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "Shop"
	prompt.ActionText = "Browse"
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = counter
	prompt.Triggered:Connect(function(player)
		Remotes.OpenShop:FireClient(player)
	end)

	shop.Parent = parent
end

function Hub.machinePosition(tier: number): Vector3
	local middle = (#World.Machines + 1) / 2
	return Vector3.new((tier - middle) * layout.machineSpacing, 0, layout.machineRowZ)
end

-- Machine tier whose pad the position is on, or nil.
function Hub.machineAt(position: Vector3): number?
	local half = layout.machinePadSize / 2
	if position.Y < 0 or position.Y > PAD_TOP_Y + 8 then
		return nil
	end
	for tier = 1, #World.Machines do
		local center = Hub.machinePosition(tier)
		if math.abs(position.X - center.X) <= half and math.abs(position.Z - center.Z) <= half then
			return tier
		end
	end
	return nil
end

function Hub.inArena(position: Vector3): boolean
	local offset = Vector3.new(position.X - layout.arenaCenter.X, 0, position.Z - layout.arenaCenter.Z)
	return offset.Magnitude <= layout.arenaRadius and position.Y < ARENA_TOP_Y + 12
end

-- Clamps a point so it sits on the arena floor, a little in from the edge.
function Hub.clampToArena(position: Vector3): Vector3
	local offset = Vector3.new(position.X - layout.arenaCenter.X, 0, position.Z - layout.arenaCenter.Z)
	local limit = layout.arenaRadius - 3
	if offset.Magnitude > limit then
		offset = offset.Unit * limit
	end
	return Vector3.new(layout.arenaCenter.X + offset.X, ARENA_TOP_Y, layout.arenaCenter.Z + offset.Z)
end

function Hub.build()
	local hub = Instance.new("Folder")
	hub.Name = "Hub"

	part({
		Name = "Ground",
		Size = Vector3.new(512, 4, 512),
		Position = Vector3.new(0, -2, 0),
		Color = Color3.fromRGB(70, 95, 85),
		Material = Enum.Material.Grass,
		Parent = hub,
	})

	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(14, 1, 14)
	spawn.Position = Vector3.new(0, 0.5, 0)
	spawn.Color = Color3.fromRGB(60, 65, 80)
	spawn.Material = Enum.Material.Metal
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = hub

	-- Stomp arena (cylinders lie along X, so rotate it flat).
	local arena = part({
		Name = "StompArena",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(ARENA_TOP_Y, layout.arenaRadius * 2, layout.arenaRadius * 2),
		CFrame = CFrame.new(layout.arenaCenter.X, ARENA_TOP_Y / 2, layout.arenaCenter.Z)
			* CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(58, 52, 70),
		Material = Enum.Material.Slate,
		Parent = hub,
	})
	local arenaSign = part({
		Name = "ArenaSign",
		Size = Vector3.new(1, 1, 1),
		Position = Vector3.new(layout.arenaCenter.X, 16, layout.arenaCenter.Z),
		Transparency = 1,
		CanCollide = false,
		Parent = arena,
	})
	sign(arenaSign, { "STOMP ARENA", "Stomp here to uncover crystals" }, 0)

	-- Training machines.
	for tier, machine in ipairs(World.Machines) do
		local color = MACHINE_COLORS[tier] or MACHINE_COLORS[#MACHINE_COLORS]
		local center = Hub.machinePosition(tier)
		local pad = part({
			Name = "Machine" .. tier,
			Size = Vector3.new(layout.machinePadSize, PAD_TOP_Y, layout.machinePadSize),
			Position = center + Vector3.new(0, PAD_TOP_Y / 2, 0),
			Color = color,
			Material = Enum.Material.Metal,
			Parent = hub,
		})
		sign(pad, {
			machine.name,
			"+" .. Format.number(machine.rate) .. " strength/s",
			if tier == 1 then "Free" else "Unlock: " .. Format.number(machine.cost) .. " shards",
		}, 15)

		-- Decorative piston that pumps above the pad.
		local piston = part({
			Name = "Piston",
			Size = Vector3.new(layout.machinePadSize * 0.6, 2, layout.machinePadSize * 0.6),
			Position = center + Vector3.new(0, 11, 0),
			Color = color,
			Material = Enum.Material.Neon,
			Transparency = 0.25,
			CanCollide = false,
			Parent = pad,
		})
		TweenService:Create(
			piston,
			TweenInfo.new(math.max(0.25, 0.9 - tier * 0.12), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Position = center + Vector3.new(0, 8.5, 0) }
		):Play()
	end

	local crystals = Instance.new("Folder")
	crystals.Name = "Crystals"
	crystals.Parent = hub

	buildShop(hub)

	hub.Parent = Workspace
	Hub.crystalFolder = crystals
	Hub.folder = hub
end

return Hub
