-- Pure game rules. No Roblox services in here, so the server can trust it and
-- the client can use the same maths to preview costs and bonuses.
-- `rng` is anything with :NextNumber() and :NextInteger(min, max), i.e. a Random.

local Entities = require(script.Parent.Config.Entities)
local World = require(script.Parent.Config.World)

local Logic = {}

Logic.DataVersion = 1

function Logic.newPlayerData()
	return {
		version = Logic.DataVersion,
		strength = 0,
		shards = 0,
		machineTier = 1,
		crystals = {}, -- crystal id -> count waiting to be opened
		materials = {}, -- material id -> count
		upgrades = {}, -- upgrade id -> level
		entities = {}, -- uid (string) -> entity
		nextUid = 1,
		team = {}, -- array of uids
		expeditions = {}, -- array of { id, party = { uids }, endsAt }
		boosts = {}, -- boost id -> time it ends
		geode = { stored = 0, last = 0 }, -- plot geode: shards waiting, last accrual time
		research = { levels = {} }, -- tech id -> level, plus `active = { id, endsAt }` while researching
	}
end

-- Fills in anything missing from saved data so old saves keep working.
function Logic.reconcile(data)
	local template = Logic.newPlayerData()
	for key, value in pairs(template) do
		if data[key] == nil or type(data[key]) ~= type(value) then
			data[key] = value
		end
	end
	if type(data.research.levels) ~= "table" then
		data.research.levels = {}
	end
	return data
end

---------------------------------------------------------------------------
-- Entities
---------------------------------------------------------------------------

local function weightedPick(rng, weights)
	local total = 0
	for _, weight in pairs(weights) do
		total += weight
	end
	local roll = rng:NextNumber() * total
	local last
	for key, weight in pairs(weights) do
		last = key
		roll -= weight
		if roll < 0 then
			return key
		end
	end
	return last
end

function Logic.sizeLabel(size: number): string
	for _, entry in ipairs(Entities.SizeLabels) do
		if size <= entry.max then
			return entry.label
		end
	end
	return "Giant"
end

-- Rolls the Entity inside a crystal. `luck` (>= 1) shifts weight toward
-- higher rarities and makes mutations more likely.
function Logic.rollEntity(rng, crystalId: string, luck: number)
	local crystal = World.CrystalById[crystalId]
	local weights = {}
	for index, rarity in ipairs(Entities.RarityOrder) do
		local weight = crystal.rarities[rarity]
		if weight then
			weights[rarity] = weight * (1 + (luck - 1) * (index - 1) * 0.5)
		end
	end
	local rarity = weightedPick(rng, weights)

	local pool = {}
	for speciesId, species in pairs(Entities.Species) do
		if species.rarity == rarity then
			table.insert(pool, speciesId)
		end
	end
	table.sort(pool)
	local speciesId = pool[rng:NextInteger(1, #pool)]

	local mutation = nil
	local mutationRoll = rng:NextNumber()
	local threshold = 0
	for _, entry in ipairs(Entities.Mutations) do
		threshold += entry.chance * luck
		if mutationRoll < threshold then
			mutation = entry.id
			break
		end
	end

	-- Average of two rolls: most Entities are near normal size, extremes are rare.
	local t = (rng:NextNumber() + rng:NextNumber()) / 2
	local size = Entities.MinSize + (Entities.MaxSize - Entities.MinSize) * t
	size = math.floor(size * 100 + 0.5) / 100

	local personality = Entities.PersonalityOrder[rng:NextInteger(1, #Entities.PersonalityOrder)]
	local species = Entities.Species[speciesId]

	return {
		species = speciesId,
		mutation = mutation,
		size = size,
		personality = personality,
		level = 1,
		xp = 0,
		role = species.affinity,
	}
end

function Logic.entityPower(entity): number
	local species = Entities.Species[entity.species]
	local power = Entities.BasePower * Entities.Rarities[species.rarity].power
	if entity.mutation then
		for _, entry in ipairs(Entities.Mutations) do
			if entry.id == entity.mutation then
				power *= entry.power
			end
		end
	end
	power *= math.sqrt(entity.size)
	power *= 1 + Entities.PowerPerLevel * (entity.level - 1)
	return power
end

-- How good an Entity is at the role it is currently assigned.
function Logic.rolePower(entity): number
	local species = Entities.Species[entity.species]
	local power = Logic.entityPower(entity)
	if species.affinity == entity.role then
		power *= Entities.AffinityBonus
	end
	local personality = Entities.Personalities[entity.personality]
	if personality and (personality.role == nil or personality.role == entity.role) then
		power *= personality.bonus
	end
	return power
end

function Logic.levelUpCost(entity): number
	local species = Entities.Species[entity.species]
	return math.floor(40 * entity.level ^ 1.7 * Entities.Rarities[species.rarity].levelCost)
end

function Logic.xpToNext(level: number): number
	return math.floor(20 * level ^ 1.5)
end

function Logic.addXp(entity, amount: number)
	entity.xp += amount
	while entity.level < Entities.MaxLevel and entity.xp >= Logic.xpToNext(entity.level) do
		entity.xp -= Logic.xpToNext(entity.level)
		entity.level += 1
	end
	if entity.level >= Entities.MaxLevel then
		entity.xp = 0
	end
end

-- "team", "expedition" or nil.
function Logic.entityBusy(data, uid: string): string?
	if table.find(data.team, uid) then
		return "team"
	end
	for _, expedition in ipairs(data.expeditions) do
		if table.find(expedition.party, uid) then
			return "expedition"
		end
	end
	return nil
end

function Logic.entityCount(data): number
	local count = 0
	for _ in pairs(data.entities) do
		count += 1
	end
	return count
end

function Logic.addEntity(data, entity): string
	local uid = tostring(data.nextUid)
	data.nextUid += 1
	data.entities[uid] = entity
	return uid
end

---------------------------------------------------------------------------
-- Team
---------------------------------------------------------------------------

function Logic.upgradeLevel(data, upgradeId: string): number
	return data.upgrades[upgradeId] or 0
end

function Logic.teamSize(data): number
	return World.BaseTeamSize + Logic.upgradeLevel(data, "TeamSlot")
end

function Logic.expeditionSlots(data): number
	return World.BaseExpeditionSlots + Logic.upgradeLevel(data, "ExpeditionBay")
end

-- Returns multipliers from the active team plus the active synergy (if any).
function Logic.teamBonuses(data)
	local sums = { Stomper = 0, Trainer = 0, Prospector = 0 }
	local elements = {}
	local distinct = 0
	local members = 0
	for _, uid in ipairs(data.team) do
		local entity = data.entities[uid]
		if entity then
			members += 1
			local element = Entities.Species[entity.species].element
			if not elements[element] then
				elements[element] = true
				distinct += 1
			end
			if sums[entity.role] then
				sums[entity.role] += Logic.rolePower(entity) / 100
			end
		end
	end

	local synergy = nil
	if members >= 2 and distinct == 1 then
		synergy = "Resonance"
	elseif distinct >= 3 then
		synergy = "Prism"
	end
	local synergyBonus = if synergy then Entities.Synergies[synergy].bonus else 1

	return {
		stomp = 1 + sums.Stomper * synergyBonus,
		train = 1 + sums.Trainer * synergyBonus,
		luck = 1 + sums.Prospector * synergyBonus * 0.5,
		synergy = synergy,
	}
end

---------------------------------------------------------------------------
-- Research
---------------------------------------------------------------------------

function Logic.techLevel(data, techId: string): number
	return data.research.levels[techId] or 0
end

-- Multiplier a technology currently gives (1 at level 0).
function Logic.techMult(data, techId: string): number
	return 1 + World.TechById[techId].perLevel * Logic.techLevel(data, techId)
end

function Logic.researchCost(techId: string, level: number)
	local tech = World.TechById[techId]
	return {
		shards = math.floor(tech.shards.base * tech.shards.growth ^ level),
		materials = { [tech.material.id] = tech.material.amount * (level + 1) },
	}
end

function Logic.researchTime(techId: string, level: number): number
	local tech = World.TechById[techId]
	return math.floor(tech.time.base * tech.time.growth ^ level)
end

function Logic.startResearch(data, techId: string, now: number): (boolean, string?)
	local tech = World.TechById[techId]
	if not tech then
		return false, "Unknown technology."
	end
	if data.research.active then
		return false, "The lab is busy with another project."
	end
	local level = Logic.techLevel(data, techId)
	if level >= tech.max then
		return false, "That technology is fully researched."
	end
	if not Logic.pay(data, Logic.researchCost(techId, level)) then
		return false, "You cannot afford that project yet."
	end
	data.research.active = { id = techId, endsAt = now + Logic.researchTime(techId, level) }
	return true, nil
end

-- Completes the running project if its time is up. Returns the tech id, or nil.
function Logic.finishResearch(data, now: number): string?
	local active = data.research.active
	if type(active) ~= "table" or type(active.endsAt) ~= "number" or now < active.endsAt then
		return nil
	end
	data.research.active = nil
	local tech = World.TechById[active.id]
	if not tech then
		return nil
	end
	data.research.levels[active.id] = math.min(tech.max, Logic.techLevel(data, active.id) + 1)
	return active.id
end

---------------------------------------------------------------------------
-- Stomping and crystals
---------------------------------------------------------------------------

function Logic.stompPower(data): number
	return math.max(1, data.strength) * Logic.teamBonuses(data).stomp * Logic.techMult(data, "Seismology")
end

function Logic.stompCooldown(data): number
	return World.Stomp.baseCooldown * (1 - 0.08 * Logic.upgradeLevel(data, "QuickStomp"))
end

function Logic.stompShards(power: number): number
	return math.floor(power ^ 0.75) + 1
end

-- Best crystal tier a shockwave of this power can reach.
function Logic.bestCrystalIndex(power: number): number
	local best = 1
	for index, crystal in ipairs(World.Crystals) do
		if power >= crystal.minPower then
			best = index
		end
	end
	return best
end

-- Starts at the best reachable tier and has a 60% chance to drop a tier each step.
function Logic.rollCrystalTier(rng, power: number): string
	local index = Logic.bestCrystalIndex(power)
	while index > 1 and rng:NextNumber() < 0.6 do
		index -= 1
	end
	return World.Crystals[index].id
end

-- How many crystals one stomp uncovers (often zero).
function Logic.rollCrystalCount(rng, data): number
	if rng:NextNumber() >= World.Stomp.uncoverChance then
		return 0
	end
	local count = 1
	local bonusChance = World.Stomp.bonusCrystalChance + 0.2 * Logic.upgradeLevel(data, "CrystalSense")
	while bonusChance > 0 do
		if rng:NextNumber() < bonusChance then
			count += 1
		end
		bonusChance -= 1
	end
	return count
end

function Logic.storedCrystals(data): number
	local total = 0
	for _, count in pairs(data.crystals) do
		total += count
	end
	return total
end

-- Opens one stored crystal and applies the rewards. Returns nil if there is
-- none of that tier, otherwise { shards, material?, materialAmount?, entity?, uid? }.
function Logic.openCrystal(rng, data, crystalId: string, now: number?)
	local crystal = World.CrystalById[crystalId]
	if not crystal or (data.crystals[crystalId] or 0) < 1 then
		return nil
	end
	data.crystals[crystalId] -= 1

	local luck = Logic.teamBonuses(data).luck * Logic.techMult(data, "Crystallography")
	if now then
		luck *= Logic.boostMult(data, "Luck", now)
	end
	local result = {
		crystal = crystalId,
		shards = rng:NextInteger(crystal.shards[1], crystal.shards[2]),
	}

	if rng:NextNumber() < 0.5 then
		result.material = crystal.material
		result.materialAmount = rng:NextInteger(1, 3)
		data.materials[crystal.material] = (data.materials[crystal.material] or 0) + result.materialAmount
	end

	if rng:NextNumber() < math.min(0.9, crystal.entityChance * luck) then
		if Logic.entityCount(data) < Entities.MaxOwned then
			local entity = Logic.rollEntity(rng, crystalId, luck)
			result.entity = entity
			result.uid = Logic.addEntity(data, entity)
		else
			-- Collection is full: pay out extra shards instead of losing the roll.
			result.shards += crystal.shards[2]
		end
	end

	data.shards += result.shards
	return result
end

---------------------------------------------------------------------------
-- Costs
---------------------------------------------------------------------------

function Logic.upgradeCost(upgradeId: string, level: number)
	local upgrade = World.UpgradeById[upgradeId]
	local cost = {
		shards = math.floor(upgrade.shards.base * upgrade.shards.growth ^ level),
		materials = {},
	}
	if upgrade.material then
		cost.materials[upgrade.material.id] = upgrade.material.amount * (level + 1)
	end
	return cost
end

function Logic.canAfford(data, cost): boolean
	if data.shards < (cost.shards or 0) then
		return false
	end
	for materialId, amount in pairs(cost.materials or {}) do
		if (data.materials[materialId] or 0) < amount then
			return false
		end
	end
	return true
end

function Logic.pay(data, cost): boolean
	if not Logic.canAfford(data, cost) then
		return false
	end
	data.shards -= cost.shards or 0
	for materialId, amount in pairs(cost.materials or {}) do
		data.materials[materialId] -= amount
	end
	return true
end

---------------------------------------------------------------------------
-- Shop and boosts
---------------------------------------------------------------------------

-- Multiplier from a timed boost (1 when it is not running).
function Logic.boostMult(data, boostId: string, now: number): number
	local endsAt = data.boosts[boostId]
	if type(endsAt) == "number" and endsAt > now then
		return World.BoostById[boostId].mult
	end
	return 1
end

function Logic.buyBoost(data, boostId: string, now: number): (boolean, string?)
	local boost = World.BoostById[boostId]
	if not boost then
		return false, "Unknown boost."
	end
	local current = data.boosts[boostId]
	local startsAt = if type(current) == "number" and current > now then current else now
	if startsAt + boost.duration - now > World.MaxBoostTime then
		return false, "That boost is already stocked up to the limit."
	end
	if not Logic.pay(data, { materials = { [boost.material.id] = boost.material.amount } }) then
		return false, "You need " .. boost.material.amount .. " " .. World.Materials[boost.material.id] .. "."
	end
	data.boosts[boostId] = startsAt + boost.duration
	return true, nil
end

-- You can only buy crystal tiers your own shockwave could already reach.
function Logic.canBuyCrystal(data, crystalId: string): boolean
	local crystal = World.CrystalById[crystalId]
	return crystal ~= nil and Logic.stompPower(data) >= crystal.minPower
end

function Logic.buyCrystals(data, crystalId: string, amount: number): (boolean, string?)
	local price = World.Shop.crystalPrices[crystalId]
	if not price or amount < 1 or amount > World.Shop.maxPerPurchase or amount % 1 ~= 0 then
		return false, "Invalid purchase."
	end
	if not Logic.canBuyCrystal(data, crystalId) then
		return false, "Your shockwave is not strong enough for that crystal yet."
	end
	if Logic.storedCrystals(data) + amount > World.MaxStoredCrystals then
		return false, "Crystal storage is full."
	end
	if not Logic.pay(data, { shards = price * amount }) then
		return false, "Not enough shards."
	end
	data.crystals[crystalId] = (data.crystals[crystalId] or 0) + amount
	return true, nil
end

-- Sells up to `amount` of a material. Returns how many were sold and the shards paid.
function Logic.sellMaterial(data, materialId: string, amount: number): (number, number)
	local value = World.Shop.materialValues[materialId]
	if not value or amount < 1 or amount % 1 ~= 0 then
		return 0, 0
	end
	local sold = math.min(amount, data.materials[materialId] or 0)
	if sold < 1 then
		return 0, 0
	end
	data.materials[materialId] -= sold
	data.shards += sold * value
	return sold, sold * value
end

---------------------------------------------------------------------------
-- Plot geode
---------------------------------------------------------------------------

-- Total power of Entities resting at the plot (not on the team or an expedition).
function Logic.idlePower(data): number
	local busy = {}
	for _, uid in ipairs(data.team) do
		busy[uid] = true
	end
	for _, expedition in ipairs(data.expeditions) do
		for _, uid in ipairs(expedition.party) do
			busy[uid] = true
		end
	end
	local power = 0
	for uid, entity in pairs(data.entities) do
		if not busy[uid] then
			power += Logic.entityPower(entity)
		end
	end
	return power
end

-- Shards per second the geode earns right now.
function Logic.geodeRate(data): number
	local stompsPerMinute = Logic.idlePower(data) / World.Plot.idlePowerPerStomp
	return stompsPerMinute * Logic.stompShards(Logic.stompPower(data)) / 60 * Logic.techMult(data, "Resonance")
end

-- Adds what the geode earned since the last call (uses the current rate for
-- the whole gap, which is also how offline time is paid out).
function Logic.accrueGeode(data, now: number)
	local geode = data.geode
	if type(geode.stored) ~= "number" or type(geode.last) ~= "number" then
		geode.stored, geode.last = 0, 0
	end
	local rate = Logic.geodeRate(data)
	if geode.last > 0 and now > geode.last then
		local elapsed = math.min(now - geode.last, World.Plot.geodeCapSeconds)
		geode.stored = math.min(geode.stored + rate * elapsed, math.max(geode.stored, rate * World.Plot.geodeCapSeconds))
	end
	geode.last = now
end

function Logic.collectGeode(data, now: number): number
	Logic.accrueGeode(data, now)
	local amount = math.floor(data.geode.stored)
	data.geode.stored -= amount
	data.shards += amount
	return amount
end

---------------------------------------------------------------------------
-- Expeditions
---------------------------------------------------------------------------

function Logic.expeditionPower(data, party): number
	local power = 0
	for _, uid in ipairs(party) do
		local entity = data.entities[uid]
		if entity then
			local entityPower = Logic.entityPower(entity)
			if entity.role == "Explorer" then
				entityPower = Logic.rolePower(entity) * Entities.ExplorerExpeditionBonus
			end
			power += entityPower
		end
	end
	return power
end

function Logic.expeditionDuration(data, expeditionId: string): number
	return math.floor(World.ExpeditionById[expeditionId].duration * Logic.techMult(data, "Cartography"))
end

-- Reward multiplier for sending a party of this power to an environment.
function Logic.expeditionMult(expeditionId: string, power: number): number
	local expedition = World.ExpeditionById[expeditionId]
	return math.clamp(power / expedition.recommendedPower, World.ExpeditionMinMult, World.ExpeditionMaxMult)
end

-- Starts an expedition. Returns true, or false and a reason.
function Logic.startExpedition(data, expeditionId: string, party, now: number): (boolean, string?)
	local expedition = World.ExpeditionById[expeditionId]
	if not expedition then
		return false, "Unknown expedition."
	end
	if data.strength < expedition.minStrength then
		return false, "You are not strong enough to reach this environment yet."
	end
	if #data.expeditions >= Logic.expeditionSlots(data) then
		return false, "All expedition slots are in use."
	end
	if #party < 1 or #party > World.ExpeditionPartySize then
		return false, "Select 1 to " .. World.ExpeditionPartySize .. " Entities first."
	end
	local seen = {}
	for _, uid in ipairs(party) do
		if type(uid) ~= "string" or not data.entities[uid] or seen[uid] then
			return false, "Invalid party."
		end
		seen[uid] = true
		local busy = Logic.entityBusy(data, uid)
		if busy == "team" then
			return false, "Remove Entities from your team before sending them out."
		elseif busy then
			return false, "One of those Entities is already on an expedition."
		end
	end
	table.insert(data.expeditions, {
		id = expeditionId,
		party = table.clone(party),
		endsAt = now + Logic.expeditionDuration(data, expeditionId),
	})
	return true, nil
end

-- Claims a finished expedition. Returns the rewards, or nil if not ready.
function Logic.claimExpedition(rng, data, index: number, now: number)
	local active = data.expeditions[index]
	if not active or now < active.endsAt then
		return nil
	end
	local expedition = World.ExpeditionById[active.id]
	table.remove(data.expeditions, index)
	if not expedition then
		return { name = "Unknown", shards = 0, materialAmount = 0, crystals = 0, mult = 0 }
	end

	local mult = Logic.expeditionMult(active.id, Logic.expeditionPower(data, active.party))
	local rewards = {
		name = expedition.name,
		mult = mult,
		shards = math.floor(expedition.shards * mult),
		material = expedition.material,
		materialAmount = math.max(
			1,
			math.floor(rng:NextInteger(expedition.materialAmount[1], expedition.materialAmount[2]) * mult)
		),
		crystal = expedition.crystal,
		crystals = math.max(1, math.floor(mult + rng:NextNumber())),
	}

	data.shards += rewards.shards
	data.materials[rewards.material] = (data.materials[rewards.material] or 0) + rewards.materialAmount
	local room = World.MaxStoredCrystals - Logic.storedCrystals(data)
	rewards.crystals = math.max(0, math.min(rewards.crystals, room))
	data.crystals[rewards.crystal] = (data.crystals[rewards.crystal] or 0) + rewards.crystals

	local xp = math.floor(expedition.xp * mult)
	for _, uid in ipairs(active.party) do
		local entity = data.entities[uid]
		if entity then
			Logic.addXp(entity, xp)
		end
	end
	return rewards
end

return Logic
