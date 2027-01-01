-- Draws every player's team following them around. The server only publishes
-- a small "TeamDisplay" attribute; the models and movement are local.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EntityModel = require(Shared.EntityModel)
local Models = require(Shared.Config.EntityModels)

local FOLLOW_DISTANCE = 6
local SPACING = 5
local CATCH_UP = 6 -- higher = snappier
local TELEPORT_DISTANCE = 80

local Followers = {}

local folder: Folder
local teams = {} -- [Player] = { { model, position: Vector3?, yaw: number, phase: number, hops: boolean } }

local function clear(player: Player)
	for _, follower in ipairs(teams[player] or {}) do
		follower.model:Destroy()
	end
	teams[player] = nil
end

local function rebuild(player: Player)
	clear(player)
	local text = player:GetAttribute("TeamDisplay")
	if type(text) ~= "string" or text == "" then
		return
	end
	local list = {}
	for index, entry in ipairs(string.split(text, ";")) do
		local fields = string.split(entry, ":")
		local species = fields[1]
		local size = tonumber(fields[3])
		if Models[species] and size then
			local model = EntityModel.build({
				species = species,
				mutation = if fields[2] ~= "" then fields[2] else nil,
				size = size,
			})
			model.Parent = folder
			table.insert(list, {
				model = model,
				position = nil,
				yaw = 0,
				phase = index * 1.7,
				hops = Models[species].float == nil,
			})
		end
	end
	teams[player] = list
end

local function update(dt: number)
	local alpha = 1 - math.exp(-CATCH_UP * dt)
	local now = os.clock()
	for player, list in pairs(teams) do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid then
			local groundY = root.Position.Y - humanoid.HipHeight - root.Size.Y / 2
			for index, follower in ipairs(list) do
				local side = (index - (#list + 1) / 2) * SPACING
				local target = (root.CFrame * CFrame.new(side, 0, FOLLOW_DISTANCE)).Position
				target = Vector3.new(target.X, groundY, target.Z)

				local position = follower.position
				if not position or (position - target).Magnitude > TELEPORT_DISTANCE then
					position = target
				end
				local nextPosition = position:Lerp(target, alpha)
				local step = Vector3.new(nextPosition.X - position.X, 0, nextPosition.Z - position.Z)
				local moving = step.Magnitude > 0.02
				if moving then
					follower.yaw = math.atan2(-step.X, -step.Z)
				end
				follower.position = nextPosition

				-- Walkers hop while moving; floaters always drift gently.
				local bob = 0
				if not follower.hops then
					bob = math.sin(now * 2 + follower.phase) * 0.35
				elseif moving then
					bob = math.abs(math.sin(now * 9 + follower.phase)) * 0.8
				end
				follower.model:PivotTo(CFrame.new(nextPosition + Vector3.new(0, bob, 0)) * CFrame.Angles(0, follower.yaw, 0))
			end
		end
	end
end

local function watch(player: Player)
	player:GetAttributeChangedSignal("TeamDisplay"):Connect(function()
		rebuild(player)
	end)
	rebuild(player)
end

function Followers.start()
	folder = Instance.new("Folder")
	folder.Name = "Followers"
	folder.Parent = Workspace

	Players.PlayerAdded:Connect(watch)
	for _, player in ipairs(Players:GetPlayers()) do
		watch(player)
	end
	Players.PlayerRemoving:Connect(clear)
	RunService.RenderStepped:Connect(update)
end

return Followers
