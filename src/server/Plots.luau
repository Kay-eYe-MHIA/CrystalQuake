-- Player plots: each player gets a plot in the hub showing their team, plus a
-- geode that their resting Entities fill with shards over time.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage").Shared
local Entities = require(Shared.Config.Entities)
local World = require(Shared.Config.World)
local Format = require(Shared.Format)
local Logic = require(Shared.Logic)
local EntityModel = require(Shared.EntityModel)
local DataService = require(script.Parent.DataService)
local Hub = require(script.Parent.Hub)
local Remotes = require(script.Parent.Remotes)

local GEODE_TICK = 10
local PLOT_TOP_Y = 1
local EMPTY_COLOR = Color3.fromRGB(78, 82, 96)
local OWNED_COLOR = Color3.fromRGB(96, 120, 150)

local Plots = {}

local config = World.Plot
local plots = {} -- array of { index, center, base, owner, ownerLabel, infoLabel, geodeLabel, display, signature }
local plotOf = {} -- [Player] = plot

local function plotCenter(index: number): Vector3
	local perSide = config.count / 2
	local side = if index <= perSide then -1 else 1
	local slot = (index - 1) % perSide
	return Vector3.new(side * config.sideX, 0, config.firstZ + slot * config.spacingZ)
end

-- A billboard with one label per line; returns the labels so text can change.
local function board(parent: BasePart, lines: number, offsetY: number): { TextLabel }
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(220, 24 * lines)
	billboard.StudsOffset = Vector3.new(0, offsetY, 0)
	billboard.MaxDistance = 140
	local labels = {}
	for index = 1, lines do
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.new(1, 0, 0, 24)
		label.Position = UDim2.fromOffset(0, 24 * (index - 1))
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextStrokeTransparency = 0.4
		label.Text = ""
		label.Parent = billboard
		labels[index] = label
	end
	billboard.Parent = parent
	return labels
end

local function updateGeodeLabel(plot, data)
	if data then
		plot.geodeLabel.Text = string.format(
			"%s shards  (+%s/min)",
			Format.number(data.geode.stored),
			Format.number(Logic.geodeRate(data) * 60)
		)
	else
		plot.geodeLabel.Text = ""
	end
end

-- Rebuilds the team display only when the team actually changed.
local function updateDisplay(plot, data)
	local parts = {}
	for _, uid in ipairs(data.team) do
		local entity = data.entities[uid]
		if entity then
			table.insert(parts, table.concat({ uid, entity.level, entity.role, entity.mutation or "" }, ":"))
		end
	end
	local signature = table.concat(parts, "|")
	if signature == plot.signature then
		return
	end
	plot.signature = signature
	plot.display:ClearAllChildren()

	local members = {}
	for _, uid in ipairs(data.team) do
		if data.entities[uid] then
			table.insert(members, data.entities[uid])
		end
	end
	for index, entity in ipairs(members) do
		local species = Entities.Species[entity.species]
		local x = (index - (#members + 1) / 2) * 8
		local model = EntityModel.build(entity)
		-- Face the middle of the hub so visitors see them from the front.
		local facing = if plot.center.X < 0 then -90 else 90
		model:PivotTo(CFrame.new(plot.center + Vector3.new(0, PLOT_TOP_Y, x)) * CFrame.Angles(0, math.rad(facing), 0))
		local labels = board(model.PrimaryPart :: BasePart, 2, EntityModel.height(entity) + 1.5)
		labels[1].Text = species.name
		labels[1].TextColor3 = Entities.Rarities[species.rarity].color
		labels[2].Text = string.format("Lv.%d %s", entity.level, entity.role)
		model.Parent = plot.display
	end
end

-- Other players' clients read this to draw the team following its owner.
local function publishTeam(player: Player, data)
	local entries = {}
	for _, uid in ipairs(data.team) do
		local entity = data.entities[uid]
		if entity then
			table.insert(entries, table.concat({ entity.species, entity.mutation or "", entity.size }, ":"))
		end
	end
	player:SetAttribute("TeamDisplay", table.concat(entries, ";"))
end

local function refresh(player: Player, data)
	local plot = plotOf[player]
	if not plot then
		return
	end
	plot.infoLabel.Text = string.format("%d Entities  ·  Team %d/%d", Logic.entityCount(data), #data.team, Logic.teamSize(data))
	updateDisplay(plot, data)
	updateGeodeLabel(plot, data)
end

local function collect(plot, player: Player)
	if plot.owner ~= player then
		Remotes.Notify:FireClient(player, "This is not your plot.", "error")
		return
	end
	local data = DataService.get(player)
	if not data then
		return
	end
	local amount = Logic.collectGeode(data, Workspace:GetServerTimeNow())
	if amount > 0 then
		Remotes.Notify:FireClient(player, "Geode: +" .. Format.number(amount) .. " shards")
	else
		Remotes.Notify:FireClient(player, "The geode is empty. Entities that are not on your team or an expedition fill it.")
	end
	DataService.pushStats(player)
	updateGeodeLabel(plot, data)
end

local function buildPlot(index: number, parent: Instance)
	local center = plotCenter(index)
	local base = Hub.part({
		Name = "Plot" .. index,
		Size = Vector3.new(config.size, PLOT_TOP_Y, config.size),
		Position = center + Vector3.new(0, PLOT_TOP_Y / 2, 0),
		Color = EMPTY_COLOR,
		Material = Enum.Material.Concrete,
		Parent = parent,
	})
	local labels = board(base, 2, 20)
	labels[1].Text = "Empty plot"

	local geode = Hub.part({
		Name = "Geode",
		Size = Vector3.new(5, 6, 5),
		CFrame = CFrame.new(center + Vector3.new(if center.X < 0 then -12 else 12, PLOT_TOP_Y + 2.6, 13)) * CFrame.Angles(math.rad(12), math.rad(35), math.rad(-8)),
		Color = Color3.fromRGB(150, 110, 240),
		Material = Enum.Material.Glass,
		Transparency = 0.2,
		Parent = base,
	})
	local geodeLabels = board(geode, 1, 5)

	local display = Instance.new("Folder")
	display.Name = "Team"
	display.Parent = base

	local plot = {
		index = index,
		center = center,
		base = base,
		owner = nil,
		ownerLabel = labels[1],
		infoLabel = labels[2],
		geodeLabel = geodeLabels[1],
		display = display,
		signature = nil,
	}

	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "Geode"
	prompt.ActionText = "Collect shards"
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = geode
	prompt.Triggered:Connect(function(player)
		collect(plot, player)
	end)

	plots[index] = plot
end

local function assign(player: Player)
	for _, plot in ipairs(plots) do
		if not plot.owner then
			plot.owner = player
			plotOf[player] = plot
			plot.base.Color = OWNED_COLOR
			plot.ownerLabel.Text = player.DisplayName .. "'s Plot"
			local data = DataService.get(player)
			if data then
				refresh(player, data)
			end
			return
		end
	end
	-- More players than plots: they can still play, just without a plot.
end

local function release(player: Player)
	local plot = plotOf[player]
	if not plot then
		return
	end
	plotOf[player] = nil
	plot.owner = nil
	plot.signature = nil
	plot.base.Color = EMPTY_COLOR
	plot.ownerLabel.Text = "Empty plot"
	plot.infoLabel.Text = ""
	plot.geodeLabel.Text = ""
	plot.display:ClearAllChildren()
end

function Plots.teleport(player: Player)
	local plot = plotOf[player]
	local character = player.Character
	if not plot then
		Remotes.Notify:FireClient(player, "All plots are taken on this server.", "error")
		return
	end
	if character and character.PrimaryPart then
		local inward = if plot.center.X < 0 then 12 else -12
		character:PivotTo(CFrame.new(plot.center + Vector3.new(inward, PLOT_TOP_Y + 4, 0)))
	end
end

function Plots.start()
	local folder = Instance.new("Folder")
	folder.Name = "Plots"
	for index = 1, config.count do
		buildPlot(index, folder)
	end
	folder.Parent = Hub.folder

	DataService.onState(refresh)
	DataService.onState(publishTeam)
	Players.PlayerAdded:Connect(assign)
	for _, player in ipairs(Players:GetPlayers()) do
		assign(player)
	end
	Players.PlayerRemoving:Connect(release)

	-- Geodes fill on a slow tick; the first tick after joining pays offline time.
	task.spawn(function()
		while true do
			task.wait(GEODE_TICK)
			local now = Workspace:GetServerTimeNow()
			for player, plot in pairs(plotOf) do
				local data = DataService.get(player)
				if data then
					Logic.accrueGeode(data, now)
					updateGeodeLabel(plot, data)
				end
			end
		end
	end)
end

return Plots
