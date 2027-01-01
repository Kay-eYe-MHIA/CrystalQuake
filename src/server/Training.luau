-- Standing on an unlocked machine pad trains strength automatically.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage").Shared
local World = require(Shared.Config.World)
local Logic = require(Shared.Logic)
local DataService = require(script.Parent.DataService)
local Hub = require(script.Parent.Hub)

local TICK = 1

local Training = {}

local function tick(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	local rate = 0
	local locked = false
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and humanoid and humanoid.Health > 0 then
		local tier = Hub.machineAt((root :: BasePart).Position)
		if tier then
			if tier <= data.machineTier then
				rate = World.Machines[tier].rate
					* Logic.teamBonuses(data).train
					* Logic.techMult(data, "Kinetics")
					* Logic.boostMult(data, "Training", Workspace:GetServerTimeNow())
			else
				locked = true
			end
		end
	end
	player:SetAttribute("TrainRate", rate)
	player:SetAttribute("MachineLocked", locked)
	if rate > 0 then
		data.strength += rate * TICK
		DataService.pushStats(player)
	end
end

function Training.start()
	task.spawn(function()
		while true do
			task.wait(TICK)
			for _, player in ipairs(Players:GetPlayers()) do
				tick(player)
			end
		end
	end)
end

return Training
