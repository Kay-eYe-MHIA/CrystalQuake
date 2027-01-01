-- What each species looks like, as a list of simple parts.
--
-- Models stand on the ground at y = 0 and face -Z (Roblox "front").
-- Part colours are palette keys, so mutations can recolour a whole model:
--   "body", "accent"  - the species palette
--   "glow"            - accent colour, always Neon
--   "dark", "eye"     - fixed dark tones
-- A Color3 can be used instead of a key for one-off colours.

local V = Vector3.new

local function P(shape: string, size: Vector3, pos: Vector3, color: any?, rot: Vector3?, material: string?)
	return { shape = shape, size = size, pos = pos, color = color or "body", rot = rot, material = material }
end

local function join(...)
	local out = {}
	for _, item in ipairs({ ... }) do
		if item.shape then
			table.insert(out, item)
		else
			for _, part in ipairs(item) do
				table.insert(out, part)
			end
		end
	end
	return out
end

-- Mirrors a part across the YZ plane, so one definition makes a left/right pair.
local function pair(shape: string, size: Vector3, pos: Vector3, color: any?, rot: Vector3?, material: string?)
	local mirrored = if rot then V(rot.X, -rot.Y, -rot.Z) else nil
	return {
		P(shape, size, pos, color, rot, material),
		P(shape, size, V(-pos.X, pos.Y, pos.Z), color, mirrored, material),
	}
end

local function eyes(y: number, z: number, spread: number, size: number?, color: string?)
	local s = size or 0.35
	return pair("Ball", V(s, s, s), V(spread, y, z), color or "eye")
end

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local Models = {}

Models.Pebblit = {
	body = rgb(150, 155, 165),
	accent = rgb(150, 220, 255),
	height = 3.8,
	parts = join(
		P("Ball", V(2.6, 2.6, 2.6), V(0, 1.6, 0)),
		pair("Ball", V(0.9, 0.6, 1.1), V(0.7, 0.3, -0.1), "dark"),
		P("Block", V(0.5, 1.3, 0.5), V(0.2, 3.1, 0.1), "glow", V(10, 30, -15)),
		P("Block", V(0.35, 0.8, 0.35), V(-0.5, 2.85, 0.2), "glow", V(-10, 0, 25)),
		eyes(1.9, -1.2, 0.5)
	),
}

Models.Cindermite = {
	body = rgb(80, 45, 38),
	accent = rgb(255, 120, 40),
	height = 2.8,
	parts = join(
		P("Ball", V(2.0, 1.5, 2.6), V(0, 1.1, 0)),
		P("Ball", V(1.2, 1.2, 1.2), V(0, 1.3, -1.5)),
		P("Ball", V(1.2, 0.5, 1.4), V(0, 1.75, 0.2), "glow"),
		pair("Block", V(0.12, 0.9, 0.12), V(0.3, 2.1, -1.7), "dark", V(-20, 0, -15)),
		pair("Ball", V(0.25, 0.25, 0.25), V(0.42, 2.55, -1.87), "glow"),
		pair("Block", V(0.15, 0.7, 0.15), V(1.0, 0.35, -0.7), "dark", V(0, 0, 25)),
		pair("Block", V(0.15, 0.7, 0.15), V(1.05, 0.35, 0), "dark", V(0, 0, 25)),
		pair("Block", V(0.15, 0.7, 0.15), V(1.0, 0.35, 0.7), "dark", V(0, 0, 25)),
		eyes(1.45, -2.03, 0.3, 0.25, "glow")
	),
}

Models.Dripple = {
	body = rgb(80, 170, 255),
	accent = rgb(200, 240, 255),
	height = 4.1,
	parts = join(
		P("Ball", V(2.4, 2.4, 2.4), V(0, 1.3, 0)),
		P("Ball", V(1.5, 1.5, 1.5), V(0, 2.5, 0)),
		P("Ball", V(0.7, 0.7, 0.7), V(0, 3.3, 0)),
		P("Ball", V(0.35, 0.35, 0.35), V(0, 3.8, 0), "accent"),
		pair("Ball", V(0.8, 0.4, 0.9), V(0.6, 0.2, -0.1), "accent"),
		eyes(1.5, -1.12, 0.45)
	),
}

Models.Wispling = {
	body = rgb(225, 240, 235),
	accent = rgb(150, 255, 210),
	height = 2.3,
	float = 1.5,
	parts = join(
		P("Ball", V(1.8, 1.8, 1.8), V(0, 1, 0)),
		P("Ball", V(1.1, 1.1, 1.1), V(0, 0.8, 1.1)),
		P("Ball", V(0.7, 0.7, 0.7), V(0.15, 0.55, 1.9), "glow"),
		P("Ball", V(0.4, 0.4, 0.4), V(0.35, 0.35, 2.5), "glow"),
		P("Ball", V(0.5, 0.5, 0.5), V(0, 2.0, 0.1), "glow"),
		eyes(1.1, -0.85, 0.35)
	),
}

Models.Geodon = {
	body = rgb(120, 110, 130),
	accent = rgb(190, 120, 255),
	height = 3.8,
	parts = join(
		P("Block", V(2.6, 1.6, 3.2), V(0, 1.5, 0)),
		P("Block", V(1.6, 1.3, 1.2), V(0, 1.5, -2.0)),
		pair("Block", V(0.7, 0.8, 0.7), V(0.9, 0.4, -1.1), "dark"),
		pair("Block", V(0.7, 0.8, 0.7), V(0.9, 0.4, 1.1), "dark"),
		P("Block", V(0.6, 1.6, 0.6), V(0, 2.9, 0.2), "glow", V(8, 20, -6)),
		P("Block", V(0.5, 1.2, 0.5), V(-0.7, 2.6, 0.8), "glow", V(-15, 0, 20)),
		P("Block", V(0.5, 1.1, 0.5), V(0.7, 2.6, -0.4), "glow", V(12, 40, -22)),
		P("Block", V(0.4, 0.9, 0.4), V(0.3, 2.55, 1.1), "glow", V(-20, 10, 10)),
		eyes(1.7, -2.62, 0.45)
	),
}

Models.Flarehop = {
	body = rgb(240, 150, 90),
	accent = rgb(255, 220, 90),
	height = 5.3,
	parts = join(
		P("Ball", V(2.2, 2.2, 2.2), V(0, 1.5, 0)),
		P("Ball", V(1.5, 1.5, 1.5), V(0, 2.7, -0.6)),
		pair("Block", V(0.4, 1.8, 0.25), V(0.4, 4.1, -0.5), "body", V(-8, 0, -8)),
		pair("Ball", V(0.45, 0.45, 0.45), V(0.52, 5.0, -0.38), "glow"),
		pair("Ball", V(0.9, 0.5, 1.5), V(0.7, 0.25, -0.4), "accent"),
		P("Ball", V(0.7, 0.7, 0.7), V(0, 1.2, 1.2), "glow"),
		eyes(2.85, -1.3, 0.35)
	),
}

Models.Brinefin = {
	body = rgb(60, 140, 200),
	accent = rgb(255, 170, 90),
	height = 2.8,
	float = 1.2,
	parts = join(
		P("Ball", V(1.6, 1.9, 3.2), V(0, 1.2, 0)),
		P("Block", V(0.15, 1.3, 0.8), V(0, 1.7, 2.0), "accent", V(35, 0, 0)),
		P("Block", V(0.15, 1.3, 0.8), V(0, 0.7, 2.0), "accent", V(-35, 0, 0)),
		P("Block", V(0.15, 0.8, 1.4), V(0, 2.4, 0), "accent", V(20, 0, 0)),
		pair("Block", V(0.9, 0.1, 0.6), V(1.0, 1.0, -0.3), "accent", V(0, 0, -25)),
		eyes(1.45, -1.3, 0.55)
	),
}

Models.Zephyrat = {
	body = rgb(120, 130, 160),
	accent = rgb(200, 230, 255),
	height = 2.5,
	float = 2,
	parts = join(
		P("Ball", V(1.7, 1.7, 1.7), V(0, 1, 0)),
		pair("Block", V(0.35, 0.9, 0.2), V(0.45, 2.0, -0.1), "body", V(0, 0, -15)),
		pair("Block", V(2.4, 0.1, 1.3), V(1.9, 1.3, 0), "accent", V(0, 0, 20)),
		pair("Block", V(1.3, 0.1, 0.9), V(3.4, 2.05, 0), "accent", V(0, 0, 40)),
		eyes(1.15, -0.8, 0.33)
	),
}

Models.Shardback = {
	body = rgb(95, 110, 130),
	accent = rgb(120, 230, 255),
	height = 4,
	parts = join(
		P("Ball", V(2.6, 2.0, 3.6), V(0, 1.5, 0)),
		P("Ball", V(1.4, 1.4, 1.4), V(0, 1.2, -2.1)),
		pair("Block", V(0.6, 0.7, 0.6), V(0.9, 0.35, -1.0), "dark"),
		pair("Block", V(0.6, 0.7, 0.6), V(0.9, 0.35, 1.0), "dark"),
		P("Block", V(0.45, 1.5, 0.45), V(0, 2.8, -0.9), "glow", V(-20, 0, 0)),
		P("Block", V(0.55, 1.8, 0.55), V(0, 3.0, -0.1), "glow", V(-5, 45, 0)),
		P("Block", V(0.45, 1.5, 0.45), V(0, 2.85, 0.8), "glow", V(15, 0, 0)),
		P("Block", V(0.4, 1.2, 0.4), V(0, 2.45, 1.5), "glow", V(35, 0, 0)),
		pair("Block", V(0.35, 1.0, 0.35), V(0.7, 2.5, 0), "glow", V(0, 0, -30)),
		P("Ball", V(0.7, 0.6, 1.2), V(0, 1.1, 2.2)),
		eyes(1.4, -2.7, 0.35)
	),
}

Models.Magmole = {
	body = rgb(95, 62, 50),
	accent = rgb(255, 140, 40),
	height = 2.6,
	parts = join(
		P("Ball", V(2.4, 2.0, 3.4), V(0, 1.2, 0)),
		P("Ball", V(1.0, 0.9, 1.2), V(0, 1.0, -2.0), "dark"),
		P("Ball", V(0.4, 0.4, 0.4), V(0, 1.05, -2.6), "glow"),
		pair("Block", V(0.9, 0.25, 1.1), V(1.3, 0.35, -1.0), "accent", V(0, -20, 0)),
		P("Ball", V(0.7, 0.3, 0.9), V(0.4, 2.12, -0.3), "glow"),
		P("Ball", V(0.7, 0.3, 0.9), V(-0.5, 2.08, 0.5), "glow"),
		P("Ball", V(0.6, 0.3, 0.8), V(0.2, 2.0, 1.1), "glow"),
		eyes(1.5, -1.5, 0.45, 0.2, "glow")
	),
}

Models.Gloomoth = {
	body = rgb(70, 52, 100),
	accent = rgb(190, 120, 255),
	height = 2.4,
	float = 1.8,
	parts = join(
		P("Ball", V(0.9, 0.9, 2.2), V(0, 1.2, 0)),
		P("Ball", V(0.8, 0.8, 0.8), V(0, 1.3, -1.2)),
		pair("Block", V(2.2, 0.08, 1.6), V(1.5, 1.5, -0.3), "body", V(0, -15, 18)),
		pair("Ball", V(0.6, 0.14, 0.6), V(1.6, 1.62, -0.3), "glow"),
		pair("Block", V(1.5, 0.08, 1.2), V(1.1, 1.25, 0.9), "body", V(0, 20, 10)),
		pair("Block", V(0.08, 0.8, 0.08), V(0.25, 1.95, -1.4), "accent", V(-30, 0, -15)),
		eyes(1.35, -1.55, 0.22, 0.2, "glow")
	),
}

Models.Tidewyrm = {
	body = rgb(40, 120, 170),
	accent = rgb(120, 255, 220),
	height = 3.2,
	float = 1,
	parts = join(
		P("Ball", V(1.6, 1.5, 1.9), V(0, 2.2, -1.6)),
		P("Ball", V(1.4, 1.4, 1.4), V(0.3, 1.9, -0.4)),
		P("Ball", V(1.3, 1.3, 1.3), V(0.6, 1.5, 0.7)),
		P("Ball", V(1.15, 1.15, 1.15), V(0.3, 1.2, 1.7)),
		P("Ball", V(1.0, 1.0, 1.0), V(-0.3, 1.0, 2.6)),
		P("Ball", V(0.8, 0.8, 0.8), V(-0.8, 0.95, 3.3)),
		P("Ball", V(0.5, 0.5, 0.5), V(-1.2, 1.0, 3.9), "glow"),
		pair("Block", V(0.12, 0.9, 0.8), V(0.85, 2.6, -1.3), "glow", V(0, 0, -25)),
		P("Ball", V(0.35, 0.35, 0.35), V(0.3, 2.65, -0.4), "glow"),
		P("Ball", V(0.35, 0.35, 0.35), V(0.6, 2.2, 0.7), "glow"),
		P("Ball", V(0.35, 0.35, 0.35), V(0.3, 1.82, 1.7), "glow"),
		eyes(2.4, -2.42, 0.4)
	),
}

Models.Stormantis = {
	body = rgb(110, 190, 120),
	accent = rgb(255, 250, 140),
	height = 5.1,
	parts = join(
		P("Ball", V(1.1, 1.0, 2.4), V(0, 1.5, 0.9)),
		P("Block", V(0.8, 2.2, 0.8), V(0, 2.6, -0.2), "body", V(20, 0, 0)),
		P("Ball", V(1.1, 0.8, 0.9), V(0, 3.9, -0.7)),
		pair("Ball", V(0.45, 0.45, 0.45), V(0.5, 4.05, -0.95), "glow"),
		pair("Block", V(0.25, 1.3, 0.25), V(0.8, 3.0, -0.9), "body", V(60, 0, 0)),
		pair("Block", V(0.18, 1.6, 0.45), V(0.8, 2.5, -1.8), "glow", V(-20, 0, 0)),
		pair("Block", V(0.15, 1.6, 0.15), V(0.7, 0.8, 0.3), "dark", V(0, 0, 20)),
		pair("Block", V(0.15, 1.6, 0.15), V(0.7, 0.8, 1.3), "dark", V(0, 0, 20)),
		pair("Block", V(0.07, 0.9, 0.07), V(0.25, 4.7, -0.8), "dark", V(-20, 0, -15))
	),
}

do
	local rainbow = {
		rgb(255, 90, 110),
		rgb(255, 170, 70),
		rgb(255, 235, 90),
		rgb(110, 235, 130),
		rgb(90, 220, 255),
		rgb(110, 140, 255),
		rgb(190, 120, 255),
		rgb(255, 120, 220),
	}
	local mane = {}
	for index, color in ipairs(rainbow) do
		local angle = (index - 1) * math.pi * 2 / #rainbow
		table.insert(
			mane,
			P(
				"Block",
				V(0.4, 1.5, 0.4),
				V(math.sin(angle) * 1.25, 2.8 + math.cos(angle) * 1.25, -1.3),
				color,
				V(0, 0, -math.deg(angle)),
				"Neon"
			)
		)
	end
	Models.Prismane = {
		body = rgb(235, 235, 245),
		accent = rgb(255, 120, 220),
		height = 4.6,
		parts = join(
			P("Ball", V(2.2, 2.0, 3.4), V(0, 1.9, 0.3)),
			pair("Block", V(0.6, 1.2, 0.6), V(0.7, 0.6, -0.8)),
			pair("Block", V(0.6, 1.2, 0.6), V(0.7, 0.6, 1.3)),
			mane,
			P("Ball", V(1.7, 1.7, 1.7), V(0, 2.8, -1.7)),
			P("Block", V(0.25, 1.6, 0.25), V(0, 2.4, 2.4), "body", V(-50, 0, 0)),
			P("Ball", V(0.6, 0.6, 0.6), V(0, 3.0, 3.1), "glow"),
			eyes(2.95, -2.46, 0.42)
		),
	}
end

Models.Voidhowl = {
	body = rgb(50, 44, 78),
	accent = rgb(170, 90, 255),
	height = 4.6,
	parts = join(
		P("Ball", V(1.9, 1.9, 3.6), V(0, 2.1, 0.2)),
		pair("Block", V(0.5, 1.5, 0.5), V(0.6, 0.75, -1.0)),
		pair("Block", V(0.5, 1.5, 0.5), V(0.6, 0.75, 1.4)),
		P("Ball", V(1.5, 1.4, 1.6), V(0, 3.0, -1.8)),
		P("Block", V(0.8, 0.7, 1.1), V(0, 2.75, -2.8)),
		P("Ball", V(0.3, 0.3, 0.3), V(0, 2.95, -3.35), "dark"),
		pair("Block", V(0.4, 0.9, 0.25), V(0.5, 4.0, -1.6), "body", V(0, 0, -12)),
		P("Ball", V(0.7, 0.7, 1.8), V(0, 2.7, 2.5), "body", V(35, 0, 0)),
		P("Ball", V(0.6, 0.6, 0.6), V(0, 3.3, 3.3), "glow"),
		P("Block", V(0.3, 0.9, 0.3), V(1.6, 3.6, 0), "glow", V(20, 0, 30)),
		P("Block", V(0.3, 0.9, 0.3), V(-1.7, 3.2, 0.8), "glow", V(-15, 30, -25)),
		P("Block", V(0.3, 0.9, 0.3), V(1.3, 4.3, 1.5), "glow", V(40, 10, 10)),
		eyes(3.2, -2.5, 0.4, 0.28, "glow")
	),
}

Models.Quakelord = {
	body = rgb(74, 68, 84),
	accent = rgb(255, 90, 120),
	height = 6.8,
	parts = join(
		pair("Block", V(1.1, 1.6, 1.2), V(0.9, 0.8, 0)),
		P("Block", V(3.4, 2.6, 2.2), V(0, 2.9, 0)),
		P("Ball", V(1.1, 1.1, 1.1), V(0, 3.0, -1.0), "glow"),
		pair("Ball", V(1.7, 1.7, 1.7), V(2.3, 3.9, 0)),
		pair("Block", V(1.1, 2.2, 1.1), V(2.6, 2.5, -0.2)),
		pair("Block", V(1.5, 1.4, 1.5), V(2.6, 1.0, -0.3), "dark"),
		P("Block", V(1.4, 1.2, 1.3), V(0, 4.8, -0.1)),
		pair("Block", V(0.35, 1.1, 0.35), V(0.5, 5.8, 0), "glow", V(0, 0, -15)),
		P("Block", V(0.4, 1.4, 0.4), V(0, 6.0, 0), "glow"),
		pair("Block", V(0.6, 1.8, 0.6), V(0.9, 4.6, 1.0), "glow", V(-25, 0, -15)),
		pair("Block", V(0.15, 1.2, 0.1), V(1.0, 2.8, -1.12), "glow", V(0, 0, 25)),
		eyes(4.9, -0.78, 0.35, 0.3, "glow")
	),
}

return Models
