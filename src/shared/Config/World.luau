-- Crystals, machines, expeditions and upgrades.

local World = {}

World.Stomp = {
	baseCooldown = 1.5,
	uncoverChance = 0.6, -- chance a stomp uncovers at least one crystal
	bonusCrystalChance = 0.15,
	maxLiveCrystals = 15, -- uncollected crystals per player in the arena
	crystalLifetime = 45,
}

World.MaxStoredCrystals = 500
World.OpenAllLimit = 50

World.Materials = {
	QuartzDust = "Quartz Dust",
	EmberCore = "Ember Core",
	TidePearl = "Tide Pearl",
	VoidShard = "Void Shard",
}

-- Ordered weakest to strongest. `minPower` is the shockwave power needed to
-- start uncovering the tier. `rarities` are weights for the Entity inside.
World.Crystals = {
	{
		id = "Rough",
		name = "Rough Crystal",
		minPower = 0,
		color = Color3.fromRGB(170, 200, 215),
		shards = { 5, 20 },
		material = "QuartzDust",
		entityChance = 0.35,
		rarities = { Common = 700, Uncommon = 250, Rare = 45, Epic = 5 },
	},
	{
		id = "Polished",
		name = "Polished Crystal",
		minPower = 500,
		color = Color3.fromRGB(90, 220, 170),
		shards = { 60, 220 },
		material = "EmberCore",
		entityChance = 0.4,
		rarities = { Common = 450, Uncommon = 350, Rare = 150, Epic = 45, Legendary = 5 },
	},
	{
		id = "Radiant",
		name = "Radiant Crystal",
		minPower = 15000,
		color = Color3.fromRGB(90, 140, 255),
		shards = { 1200, 4500 },
		material = "TidePearl",
		entityChance = 0.45,
		rarities = { Common = 200, Uncommon = 350, Rare = 280, Epic = 130, Legendary = 38, Mythic = 2 },
	},
	{
		id = "Prismatic",
		name = "Prismatic Crystal",
		minPower = 400000,
		color = Color3.fromRGB(230, 110, 255),
		shards = { 25000, 90000 },
		material = "VoidShard",
		entityChance = 0.5,
		rarities = { Uncommon = 200, Rare = 350, Epic = 300, Legendary = 130, Mythic = 20 },
	},
}

World.CrystalById = {}
for index, crystal in ipairs(World.Crystals) do
	crystal.index = index
	World.CrystalById[crystal.id] = crystal
end

-- Training machines. `rate` is strength per second while standing on the pad.
World.Machines = {
	{ name = "Spring Pad", rate = 1, cost = 0 },
	{ name = "Piston Press", rate = 6, cost = 300 },
	{ name = "Hydraulic Hammer", rate = 45, cost = 6000 },
	{ name = "Seismic Rig", rate = 400, cost = 150000 },
	{ name = "Tectonic Core", rate = 5000, cost = 4000000 },
}

World.Expeditions = {
	{
		id = "GlimmerCaves",
		name = "Glimmer Caves",
		duration = 5 * 60,
		recommendedPower = 30,
		minStrength = 0,
		shards = 150,
		material = "QuartzDust",
		materialAmount = { 3, 6 },
		xp = 15,
		crystal = "Rough",
	},
	{
		id = "EmberRift",
		name = "Ember Rift",
		duration = 15 * 60,
		recommendedPower = 200,
		minStrength = 1000,
		shards = 1500,
		material = "EmberCore",
		materialAmount = { 3, 6 },
		xp = 60,
		crystal = "Polished",
	},
	{
		id = "SunkenHollow",
		name = "Sunken Hollow",
		duration = 60 * 60,
		recommendedPower = 1500,
		minStrength = 50000,
		shards = 40000,
		material = "TidePearl",
		materialAmount = { 3, 6 },
		xp = 300,
		crystal = "Radiant",
	},
	{
		id = "Voidreach",
		name = "Voidreach",
		duration = 4 * 60 * 60,
		recommendedPower = 12000,
		minStrength = 2000000,
		shards = 1000000,
		material = "VoidShard",
		materialAmount = { 3, 6 },
		xp = 1500,
		crystal = "Prismatic",
	},
}
World.ExpeditionById = {}
for _, expedition in ipairs(World.Expeditions) do
	World.ExpeditionById[expedition.id] = expedition
end
World.ExpeditionPartySize = 3
World.ExpeditionMinMult = 0.25
World.ExpeditionMaxMult = 3

World.BaseTeamSize = 3
World.BaseExpeditionSlots = 1

-- Cost at a given level: shards = base * growth ^ level,
-- material amount = amount * (level + 1).
World.Upgrades = {
	{
		id = "QuickStomp",
		name = "Quick Stomp",
		desc = "-8% stomp cooldown per level",
		max = 5,
		shards = { base = 500, growth = 4 },
	},
	{
		id = "CrystalSense",
		name = "Crystal Sense",
		desc = "+20% bonus crystal chance per level",
		max = 5,
		shards = { base = 300, growth = 3.5 },
		material = { id = "QuartzDust", amount = 4 },
	},
	{
		id = "ExpeditionBay",
		name = "Expedition Bay",
		desc = "+1 expedition slot per level",
		max = 2,
		shards = { base = 2000, growth = 15 },
		material = { id = "QuartzDust", amount = 15 },
	},
	{
		id = "TeamSlot",
		name = "Bond Resonator",
		desc = "+1 team slot per level",
		max = 2,
		shards = { base = 5000, growth = 20 },
		material = { id = "EmberCore", amount = 10 },
	},
}
World.UpgradeById = {}
for _, upgrade in ipairs(World.Upgrades) do
	World.UpgradeById[upgrade.id] = upgrade
end

-- The shop sells crystals for shards, boosts for materials, and buys materials.
World.Shop = {
	position = Vector3.new(-58, 0, 12),
	range = 32, -- how close you must be to trade
	crystalPrices = { Rough = 150, Polished = 2500, Radiant = 60000, Prismatic = 1500000 },
	materialValues = { QuartzDust = 20, EmberCore = 300, TidePearl = 6000, VoidShard = 120000 },
	maxPerPurchase = 10,
}

-- Timed boosts. Buying one that is already running adds to its time.
World.Boosts = {
	{
		id = "Training",
		name = "Training Tonic",
		desc = "x2 training gains",
		mult = 2,
		duration = 10 * 60,
		material = { id = "QuartzDust", amount = 5 },
	},
	{
		id = "Shards",
		name = "Shard Magnet",
		desc = "x2 shards from stomping",
		mult = 2,
		duration = 10 * 60,
		material = { id = "EmberCore", amount = 5 },
	},
	{
		id = "Luck",
		name = "Lucky Charm",
		desc = "x1.5 crystal luck",
		mult = 1.5,
		duration = 10 * 60,
		material = { id = "TidePearl", amount = 3 },
	},
}
World.BoostById = {}
for _, boost in ipairs(World.Boosts) do
	World.BoostById[boost.id] = boost
end
World.MaxBoostTime = 60 * 60

-- The research lab. One project runs at a time and keeps going while offline.
-- Each level gives `perLevel` (a fraction) to the stat named in `desc`.
-- Cost: shards = base * growth ^ level, material amount = amount * (level + 1).
-- Time in seconds: base * growth ^ level.
World.Research = {
	position = Vector3.new(58, 0, 12),
	range = 32,
	techs = {
		{
			id = "Seismology",
			name = "Seismology",
			desc = "+10% shockwave power per level",
			perLevel = 0.1,
			max = 10,
			shards = { base = 400, growth = 3 },
			material = { id = "QuartzDust", amount = 3 },
			time = { base = 60, growth = 1.7 },
		},
		{
			id = "Kinetics",
			name = "Kinetics",
			desc = "+10% training gains per level",
			perLevel = 0.1,
			max = 10,
			shards = { base = 400, growth = 3 },
			material = { id = "QuartzDust", amount = 3 },
			time = { base = 60, growth = 1.7 },
		},
		{
			id = "Resonance",
			name = "Geode Resonance",
			desc = "+15% plot geode income per level",
			perLevel = 0.15,
			max = 10,
			shards = { base = 800, growth = 3 },
			material = { id = "QuartzDust", amount = 5 },
			time = { base = 90, growth = 1.7 },
		},
		{
			id = "Crystallography",
			name = "Crystallography",
			desc = "+5% crystal luck per level",
			perLevel = 0.05,
			max = 10,
			shards = { base = 1500, growth = 3.2 },
			material = { id = "EmberCore", amount = 3 },
			time = { base = 120, growth = 1.7 },
		},
		{
			id = "Cartography",
			name = "Cartography",
			desc = "-8% expedition time per level",
			perLevel = -0.08,
			max = 5,
			shards = { base = 5000, growth = 5 },
			material = { id = "EmberCore", amount = 6 },
			time = { base = 300, growth = 2 },
		},
	},
}
World.TechById = {}
for _, tech in ipairs(World.Research.techs) do
	World.TechById[tech.id] = tech
end

-- Player plots. Entities that are not on the team or an expedition rest at the
-- plot and mine its geode: every 100 idle power earns one stomp's worth of
-- shards per minute, stored up to `geodeCapSeconds` (also while offline).
World.Plot = {
	count = 12,
	size = 36,
	sideX = 112,
	firstZ = -110,
	spacingZ = 44,
	geodeCapSeconds = 4 * 60 * 60,
	idlePowerPerStomp = 100,
}

-- Hub layout, shared so the client can show hints that match the server checks.
World.Hub = {
	arenaCenter = Vector3.new(0, 0, -90),
	arenaRadius = 45,
	machineRowZ = 75,
	machineSpacing = 28,
	machinePadSize = 16,
}

return World
