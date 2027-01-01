-- Client entry point: HUD, stomp input, effects and the Quake-Pad.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local World = require(Shared.Config.World)
local Format = require(Shared.Format)
local Logic = require(Shared.Logic)
local Device = require(script.Device)
local Followers = require(script.Followers)
local Ui = require(script.Ui)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Action = Remotes:WaitForChild("Action") :: RemoteEvent
local State = Remotes:WaitForChild("State") :: RemoteEvent
local Notify = Remotes:WaitForChild("Notify") :: RemoteEvent
local Shockwave = Remotes:WaitForChild("Shockwave") :: RemoteEvent
local OpenPanel = Remotes:WaitForChild("OpenPanel") :: RemoteEvent

local Theme = Ui.Theme
local player = Players.LocalPlayer
local data = nil
local nextStompAt = 0

local gui = Ui.create("ScreenGui", {
	Name = "Crystalquake",
	ResetOnSpawn = false,
	IgnoreGuiInset = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

---------------------------------------------------------------------------
-- Toasts
---------------------------------------------------------------------------

local toasts = Ui.create("Frame", {
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 12, 1, -12),
	Size = UDim2.new(0.45, 0, 0.5, 0),
	Parent = gui,
}, {
	Ui.create("UIListLayout", {
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
	Ui.create("UISizeConstraint", { MaxSize = Vector2.new(440, math.huge) }),
})
local toastCount = 0

local function toast(text: string, kind: string?)
	toastCount += 1
	local color = Theme.text
	if kind == "error" then
		color = Theme.bad
	elseif kind == "entity" then
		color = Theme.gold
	end
	local label = Ui.label({
		Text = text,
		TextColor3 = color,
		TextWrapped = true,
		BackgroundTransparency = 0.2,
		BackgroundColor3 = Theme.panel,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = toastCount,
		Parent = toasts,
	})
	Ui.corner(6).Parent = label
	Ui.create("UIPadding", {
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
		PaddingTop = UDim.new(0, 6),
		PaddingBottom = UDim.new(0, 6),
		Parent = label,
	})
	task.delay(5, function()
		local fade = TweenService:Create(label, TweenInfo.new(0.4), { TextTransparency = 1, BackgroundTransparency = 1 })
		fade:Play()
		fade.Completed:Wait()
		label:Destroy()
	end)
end

---------------------------------------------------------------------------
-- HUD
---------------------------------------------------------------------------

local function statChip(title: string, order: number): TextLabel
	local value = Ui.label({
		Text = "0",
		TextSize = 20,
		Font = Enum.Font.GothamBold,
		Position = UDim2.fromOffset(12, 20),
		Size = UDim2.new(1, -24, 0, 24),
	})
	Ui.create("Frame", {
		BackgroundColor3 = Theme.panel,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(12, 12 + (order - 1) * 56),
		Size = UDim2.fromOffset(170, 50),
		Parent = gui,
	}, {
		Ui.corner(8),
		Ui.label({
			Text = title,
			TextSize = 11,
			TextColor3 = Theme.subtle,
			Position = UDim2.fromOffset(12, 4),
			Size = UDim2.new(1, -24, 0, 16),
		}),
		value,
	})
	return value
end

local strengthLabel = statChip("STRENGTH", 1)
local shardsLabel = statChip("SHARDS", 2)
local hintLabel = Ui.label({
	Text = "",
	TextSize = 13,
	TextStrokeTransparency = 0.5,
	Position = UDim2.fromOffset(14, 126),
	Size = UDim2.fromOffset(320, 20),
	Parent = gui,
})

local boostLabel = Ui.label({
	Text = "",
	TextSize = 13,
	TextColor3 = Theme.gold,
	TextStrokeTransparency = 0.5,
	TextYAlignment = Enum.TextYAlignment.Top,
	Position = UDim2.fromOffset(14, 148),
	Size = UDim2.fromOffset(320, 60),
	Parent = gui,
})

local function refreshBoosts()
	local lines = {}
	if data then
		local now = Workspace:GetServerTimeNow()
		for _, boost in ipairs(World.Boosts) do
			local remaining = (data.boosts[boost.id] or 0) - now
			if remaining > 0 then
				table.insert(lines, boost.name .. "  " .. Format.duration(remaining))
			end
		end
	end
	boostLabel.Text = table.concat(lines, "\n")
end

local function refreshStats()
	local strength = player:GetAttribute("Strength") or 0
	local shards = player:GetAttribute("Shards") or 0
	strengthLabel.Text = Format.number(strength)
	shardsLabel.Text = Format.number(shards)
	-- Keep the local copy current so cost previews in the Quake-Pad stay honest.
	if data then
		data.strength = strength
		data.shards = shards
	end

	local rate = player:GetAttribute("TrainRate") or 0
	if rate > 0 then
		hintLabel.Text = string.format('<font color="%s">Training: +%s/s</font>', Ui.hex(Theme.good), Format.number(rate))
	elseif player:GetAttribute("MachineLocked") then
		hintLabel.Text = string.format('<font color="%s">Machine locked. Unlock it on your Quake-Pad.</font>', Ui.hex(Theme.bad))
	else
		hintLabel.Text = ""
	end
end

for _, attribute in ipairs({ "Strength", "Shards", "TrainRate", "MachineLocked" }) do
	player:GetAttributeChangedSignal(attribute):Connect(refreshStats)
end

---------------------------------------------------------------------------
-- Stomping
---------------------------------------------------------------------------

local function inArena(): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return false
	end
	local hub = World.Hub
	local offset = Vector3.new(root.Position.X - hub.arenaCenter.X, 0, root.Position.Z - hub.arenaCenter.Z)
	return offset.Magnitude <= hub.arenaRadius
end

local stompButton: TextButton
local lastArenaHint = 0

local function stomp()
	if not data then
		return
	end
	local now = os.clock()
	if now < nextStompAt then
		return
	end
	if not inArena() then
		if now - lastArenaHint > 3 then
			lastArenaHint = now
			toast("Head to the Stomp Arena to stomp.", "error")
		end
		return
	end
	local cooldown = Logic.stompCooldown(data)
	nextStompAt = now + cooldown
	Action:FireServer("Stomp")

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Jump = true
	end

	stompButton.BackgroundColor3 = Theme.button
	task.delay(cooldown, function()
		if os.clock() >= nextStompAt then
			stompButton.BackgroundColor3 = Theme.accent
		end
	end)
end

stompButton = Ui.button({
	Name = "Stomp",
	Text = "STOMP  [F]",
	TextSize = 20,
	TextColor3 = Theme.panel,
	BackgroundColor3 = Theme.accent,
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -18),
	Size = UDim2.fromOffset(200, 56),
	Parent = gui,
}, stomp)

Ui.button({
	Name = "OpenDevice",
	Text = "QUAKE-PAD  [G]",
	TextSize = 14,
	-- Mid-right, clear of the mobile jump button.
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -14, 0.5, 0),
	Size = UDim2.fromOffset(150, 44),
	Parent = gui,
}, Device.toggle)

Ui.button({
	Name = "GoHome",
	Text = "MY PLOT",
	TextSize = 14,
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -14, 0.5, 52),
	Size = UDim2.fromOffset(150, 44),
	Parent = gui,
}, function()
	Action:FireServer("GoHome")
end)

ContextActionService:BindAction("CrystalquakeStomp", function(_, inputState)
	if inputState == Enum.UserInputState.Begin then
		stomp()
	end
	return Enum.ContextActionResult.Pass
end, false, Enum.KeyCode.F, Enum.KeyCode.ButtonX)

ContextActionService:BindAction("CrystalquakeDevice", function(_, inputState)
	if inputState == Enum.UserInputState.Begin then
		Device.toggle()
	end
	return Enum.ContextActionResult.Pass
end, false, Enum.KeyCode.G, Enum.KeyCode.ButtonY)

Shockwave.OnClientEvent:Connect(function(position: Vector3, radius: number)
	local ring = Instance.new("Part")
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Shape = Enum.PartType.Cylinder
	ring.Material = Enum.Material.Neon
	ring.Color = Theme.accent
	ring.Transparency = 0.3
	ring.Size = Vector3.new(0.3, 2, 2)
	ring.CFrame = CFrame.new(position + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = Workspace
	local tween = TweenService:Create(ring, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.3, radius * 2, radius * 2),
		Transparency = 1,
	})
	tween:Play()
	tween.Completed:Connect(function()
		ring:Destroy()
	end)
end)

---------------------------------------------------------------------------
-- Wiring
---------------------------------------------------------------------------

Device.init(gui, Action)
Followers.start()

State.OnClientEvent:Connect(function(newData)
	data = newData
	Device.setData(newData)
	refreshStats()
end)

Notify.OnClientEvent:Connect(toast)
OpenPanel.OnClientEvent:Connect(Device.openPanel)

task.spawn(function()
	while true do
		refreshBoosts()
		task.wait(1)
	end
end)

refreshStats()
Action:FireServer("RequestState")
