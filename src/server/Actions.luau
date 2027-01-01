-- Handles everything the player does from the Quake-Pad (and the stomp button).
-- Every handler validates its arguments: never trust the client.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage").Shared
local Entities = require(Shared.Config.Entities)
local World = require(Shared.Config.World)
local Format = require(Shared.Format)
local Logic = require(Shared.Logic)
local DataService = require(script.Parent.DataService)
local Remotes = require(script.Parent.Remotes)
local Plots = require(script.Parent.Plots)
local Stomping = require(script.Parent.Stomping)

local MAX_ACTIONS_PER_SECOND = 20

local Actions = {}

local rng = Random.new()
local handlers = {}
local budget = {} -- [Player] = { windowStart, count }

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind)
end

local function describeEntity(entity): string
	local species = Entities.Species[entity.species]
	local parts = { species.rarity }
	if entity.mutation then
		table.insert(parts, entity.mutation)
	end
	table.insert(parts, Logic.sizeLabel(entity.size))
	table.insert(parts, entity.personality)
	return species.name .. " (" .. table.concat(parts, ", ") .. ")"
end

function handlers.RequestState(player)
	DataService.pushState(player)
end

function handlers.Stomp(player)
	Stomping.stomp(player)
end

function handlers.OpenCrystal(player, data, crystalId, openAll)
	if type(crystalId) ~= "string" or not World.CrystalById[crystalId] then
		return
	end
	local crystal = World.CrystalById[crystalId]
	local limit = if openAll == true then World.OpenAllLimit else 1
	local opened, shards, found = 0, 0, {}
	local best, bestRank = nil, 0
	for _ = 1, limit do
		local result = Logic.openCrystal(rng, data, crystalId, Workspace:GetServerTimeNow())
		if not result then
			break
		end
		opened += 1
		shards += result.shards
		if result.entity then
			table.insert(found, result.entity)
			local rank = table.find(Entities.RarityOrder, Entities.Species[result.entity.species].rarity) or 0
			if result.entity.mutation then
				rank += 0.5
			end
			if rank > bestRank then
				best, bestRank = result.entity, rank
			end
		end
	end
	if opened == 0 then
		return
	end

	if opened == 1 then
		local text = crystal.name .. ": +" .. Format.number(shards) .. " shards"
		if best then
			text ..= ". Found " .. describeEntity(best) .. "!"
		end
		notify(player, text, if best then "entity" else nil)
	else
		local text = string.format("Opened %d %ss: +%s shards", opened, crystal.name, Format.number(shards))
		if best then
			text ..= string.format(". %d Entities, best: %s", #found, describeEntity(best))
		end
		notify(player, text, if best then "entity" else nil)
	end
	DataService.pushState(player)
end

function handlers.ToggleTeam(player, data, uid)
	if type(uid) ~= "string" or not data.entities[uid] then
		return
	end
	local index = table.find(data.team, uid)
	if index then
		table.remove(data.team, index)
	else
		if Logic.entityBusy(data, uid) then
			notify(player, "That Entity is away on an expedition.", "error")
			return
		end
		if #data.team >= Logic.teamSize(data) then
			notify(player, "Your team is full.", "error")
			return
		end
		table.insert(data.team, uid)
	end
	DataService.pushState(player)
end

function handlers.SetRole(player, data, uid, role)
	if type(uid) ~= "string" or type(role) ~= "string" then
		return
	end
	local entity = data.entities[uid]
	if not entity or not Entities.Roles[role] then
		return
	end
	if Logic.entityBusy(data, uid) == "expedition" then
		notify(player, "Roles cannot change during an expedition.", "error")
		return
	end
	entity.role = role
	DataService.pushState(player)
end

function handlers.LevelUp(player, data, uid)
	if type(uid) ~= "string" then
		return
	end
	local entity = data.entities[uid]
	if not entity or entity.level >= Entities.MaxLevel then
		return
	end
	if not Logic.pay(data, { shards = Logic.levelUpCost(entity) }) then
		notify(player, "Not enough shards.", "error")
		return
	end
	entity.level += 1
	entity.xp = 0
	DataService.pushState(player)
end

function handlers.StartExpedition(player, data, expeditionId, party)
	if type(expeditionId) ~= "string" or type(party) ~= "table" then
		return
	end
	-- Rebuild the party as a clean array of at most the allowed size.
	local clean = {}
	for index = 1, World.ExpeditionPartySize + 1 do
		local uid = party[index]
		if uid == nil then
			break
		end
		table.insert(clean, uid)
	end
	local ok, reason = Logic.startExpedition(data, expeditionId, clean, Workspace:GetServerTimeNow())
	if not ok then
		notify(player, reason or "Could not start expedition.", "error")
		return
	end
	notify(player, "Expedition to " .. World.ExpeditionById[expeditionId].name .. " is under way.")
	DataService.pushState(player)
end

function handlers.ClaimExpedition(player, data, index)
	if type(index) ~= "number" or index % 1 ~= 0 then
		return
	end
	local rewards = Logic.claimExpedition(rng, data, index, Workspace:GetServerTimeNow())
	if not rewards then
		return
	end
	local text = string.format("%s complete: +%s shards", rewards.name, Format.number(rewards.shards))
	if rewards.material then
		text ..= string.format(", +%d %s", rewards.materialAmount, World.Materials[rewards.material])
	end
	if rewards.crystals > 0 then
		text ..= string.format(", +%d %s", rewards.crystals, World.CrystalById[rewards.crystal].name)
	end
	notify(player, text, "entity")
	DataService.pushState(player)
end

function handlers.BuyUpgrade(player, data, upgradeId)
	if type(upgradeId) ~= "string" then
		return
	end
	local upgrade = World.UpgradeById[upgradeId]
	if not upgrade then
		return
	end
	local level = Logic.upgradeLevel(data, upgradeId)
	if level >= upgrade.max then
		return
	end
	if not Logic.pay(data, Logic.upgradeCost(upgradeId, level)) then
		notify(player, "You cannot afford that yet.", "error")
		return
	end
	data.upgrades[upgradeId] = level + 1
	notify(player, upgrade.name .. " upgraded to level " .. (level + 1) .. ".")
	DataService.pushState(player)
end

function handlers.BuyMachine(player, data)
	local machine = World.Machines[data.machineTier + 1]
	if not machine then
		return
	end
	if not Logic.pay(data, { shards = machine.cost }) then
		notify(player, "Not enough shards.", "error")
		return
	end
	data.machineTier += 1
	notify(player, machine.name .. " unlocked!")
	DataService.pushState(player)
end

-- Hub buildings only trade while you are standing at them.
local function near(player: Player, place, message: string): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root and (root.Position - place.position).Magnitude <= place.range then
		return true
	end
	notify(player, message, "error")
	return false
end

local function atShop(player: Player): boolean
	return near(player, World.Shop, "Visit the shop in the hub to trade.")
end

function handlers.StartResearch(player, data, techId)
	if type(techId) ~= "string" or not near(player, World.Research, "Visit the research lab in the hub.") then
		return
	end
	local ok, reason = Logic.startResearch(data, techId, Workspace:GetServerTimeNow())
	if not ok then
		notify(player, reason or "Could not start that project.", "error")
		return
	end
	notify(player, "Research started: " .. World.TechById[techId].name .. ".")
	DataService.pushState(player)
end

function handlers.BuyCrystals(player, data, crystalId, amount)
	if type(crystalId) ~= "string" or type(amount) ~= "number" or not atShop(player) then
		return
	end
	local ok, reason = Logic.buyCrystals(data, crystalId, amount)
	if not ok then
		notify(player, reason or "Could not buy that.", "error")
		return
	end
	notify(player, string.format("Bought %d %s.", amount, World.CrystalById[crystalId].name))
	DataService.pushState(player)
end

function handlers.BuyBoost(player, data, boostId)
	if type(boostId) ~= "string" or not atShop(player) then
		return
	end
	local ok, reason = Logic.buyBoost(data, boostId, Workspace:GetServerTimeNow())
	if not ok then
		notify(player, reason or "Could not buy that.", "error")
		return
	end
	notify(player, World.BoostById[boostId].name .. " active!")
	DataService.pushState(player)
end

function handlers.SellMaterial(player, data, materialId, amount)
	if type(materialId) ~= "string" or type(amount) ~= "number" or not atShop(player) then
		return
	end
	local sold, shards = Logic.sellMaterial(data, materialId, amount)
	if sold < 1 then
		return
	end
	notify(player, string.format("Sold %d %s for %s shards.", sold, World.Materials[materialId], Format.number(shards)))
	DataService.pushState(player)
end

function handlers.GoHome(player)
	Plots.teleport(player)
end

local function allowed(player: Player): boolean
	local now = os.clock()
	local entry = budget[player]
	if not entry or now - entry.windowStart >= 1 then
		budget[player] = { windowStart = now, count = 1 }
		return true
	end
	entry.count += 1
	return entry.count <= MAX_ACTIONS_PER_SECOND
end

function Actions.start()
	Remotes.Action.OnServerEvent:Connect(function(player, action, ...)
		if type(action) ~= "string" or not allowed(player) then
			return
		end
		local handler = handlers[action]
		if not handler then
			return
		end
		if action == "RequestState" or action == "Stomp" or action == "GoHome" then
			handler(player)
			return
		end
		local data = DataService.get(player)
		if data then
			handler(player, data, ...)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		budget[player] = nil
	end)

	-- Finished research is applied here, including projects that ended offline.
	task.spawn(function()
		while true do
			task.wait(1)
			local now = Workspace:GetServerTimeNow()
			for _, player in ipairs(Players:GetPlayers()) do
				local data = DataService.get(player)
				local techId = data and Logic.finishResearch(data, now)
				if techId then
					notify(
						player,
						string.format("Research complete: %s level %d!", World.TechById[techId].name, Logic.techLevel(data, techId)),
						"entity"
					)
					DataService.pushState(player)
				end
			end
		end
	end)
end

return Actions
