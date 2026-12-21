-- Everything that defines what an Entity can be.

local Entities = {}

Entities.MaxLevel = 50
Entities.BasePower = 10
Entities.PowerPerLevel = 0.12 -- +12% of base power per level above 1
Entities.MaxOwned = 300

Entities.RarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }

-- `levelCost` grows faster than `power`, so low rarities are cheaper to max out
-- per point of power. A well-developed Common stays competitive late on.
Entities.Rarities = {
	Common = { power = 1, levelCost = 1, color = Color3.fromRGB(190, 190, 190) },
	Uncommon = { power = 1.5, levelCost = 1.6, color = Color3.fromRGB(95, 210, 110) },
	Rare = { power = 2.25, levelCost = 2.6, color = Color3.fromRGB(80, 150, 255) },
	Epic = { power = 3.5, levelCost = 4.5, color = Color3.fromRGB(180, 95, 255) },
	Legendary = { power = 5.5, levelCost = 8, color = Color3.fromRGB(255, 190, 60) },
	Mythic = { power = 9, levelCost = 15, color = Color3.fromRGB(255, 80, 120) },
}

Entities.Roles = {
	Stomper = "Boosts shockwave power while on your team.",
	Trainer = "Boosts training machine gains while on your team.",
	Prospector = "Boosts crystal luck while on your team.",
	Explorer = "Counts for 50% more power on expeditions.",
}
Entities.RoleOrder = { "Stomper", "Trainer", "Prospector", "Explorer" }
Entities.AffinityBonus = 1.3 -- species working in the role they are suited to
Entities.ExplorerExpeditionBonus = 1.5

-- Each species has a natural role (`affinity`) and an element used for synergies.
Entities.Species = {
	Pebblit = { name = "Pebblit", rarity = "Common", element = "Quartz", affinity = "Stomper" },
	Cindermite = { name = "Cindermite", rarity = "Common", element = "Ember", affinity = "Trainer" },
	Dripple = { name = "Dripple", rarity = "Common", element = "Tide", affinity = "Explorer" },
	Wispling = { name = "Wispling", rarity = "Common", element = "Gale", affinity = "Prospector" },
	Geodon = { name = "Geodon", rarity = "Uncommon", element = "Quartz", affinity = "Prospector" },
	Flarehop = { name = "Flarehop", rarity = "Uncommon", element = "Ember", affinity = "Stomper" },
	Brinefin = { name = "Brinefin", rarity = "Uncommon", element = "Tide", affinity = "Trainer" },
	Zephyrat = { name = "Zephyrat", rarity = "Uncommon", element = "Gale", affinity = "Explorer" },
	Shardback = { name = "Shardback", rarity = "Rare", element = "Quartz", affinity = "Stomper" },
	Magmole = { name = "Magmole", rarity = "Rare", element = "Ember", affinity = "Prospector" },
	Gloomoth = { name = "Gloomoth", rarity = "Rare", element = "Umbra", affinity = "Explorer" },
	Tidewyrm = { name = "Tidewyrm", rarity = "Epic", element = "Tide", affinity = "Explorer" },
	Stormantis = { name = "Stormantis", rarity = "Epic", element = "Gale", affinity = "Trainer" },
	Prismane = { name = "Prismane", rarity = "Legendary", element = "Quartz", affinity = "Prospector" },
	Voidhowl = { name = "Voidhowl", rarity = "Legendary", element = "Umbra", affinity = "Stomper" },
	Quakelord = { name = "Quakelord", rarity = "Mythic", element = "Umbra", affinity = "Stomper" },
}

-- Rolled independently of rarity. Checked in order; first hit wins.
Entities.Mutations = {
	{ id = "Shadow", chance = 0.005, power = 3 },
	{ id = "Crystalline", chance = 0.015, power = 2 },
	{ id = "Glowing", chance = 0.04, power = 1.5 },
}

-- Size is a continuous scale; the label is just for display.
Entities.MinSize = 0.6
Entities.MaxSize = 1.6
Entities.SizeLabels = {
	{ max = 0.75, label = "Tiny" },
	{ max = 0.95, label = "Small" },
	{ max = 1.2, label = "Normal" },
	{ max = 1.45, label = "Large" },
	{ max = math.huge, label = "Giant" },
}

-- Personalities make an Entity better at one role (or slightly better at all).
Entities.Personalities = {
	Brave = { role = "Stomper", bonus = 1.2 },
	Diligent = { role = "Trainer", bonus = 1.2 },
	Lucky = { role = "Prospector", bonus = 1.2 },
	Curious = { role = "Explorer", bonus = 1.2 },
	Loyal = { bonus = 1.08 },
}
Entities.PersonalityOrder = { "Brave", "Diligent", "Lucky", "Curious", "Loyal" }

-- Team synergies, based on the elements of the active team (needs 2+ members).
Entities.Synergies = {
	Resonance = { bonus = 1.25, desc = "Whole team shares one element" },
	Prism = { bonus = 1.15, desc = "Three or more different elements" },
}

return Entities
