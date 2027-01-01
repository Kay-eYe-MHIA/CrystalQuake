-- Builds a physical model for an Entity from the part lists in Config/EntityModels.
-- Works on both server (plots) and client (followers). Every part is anchored;
-- move the whole thing with model:PivotTo(cframe).

local Entities = require(script.Parent.Config.Entities)
local Models = require(script.Parent.Config.EntityModels)

local EntityModel = {}

local DARK = Color3.fromRGB(35, 35, 45)
local EYE = Color3.fromRGB(20, 20, 25)
local SHADOW_BODY = Color3.fromRGB(22, 18, 34)
local SHADOW_GLOW = Color3.fromRGB(170, 80, 255)

-- Resolves the palette for an Entity, taking its mutation into account.
local function look(definition, mutation: string?)
	local style = {
		body = definition.body,
		accent = definition.accent,
		bodyMaterial = Enum.Material.SmoothPlastic,
		accentMaterial = Enum.Material.SmoothPlastic,
		bodyTransparency = 0,
	}
	if mutation == "Glowing" then
		-- The whole body lights up, tinted toward the accent colour.
		style.body = definition.body:Lerp(definition.accent, 0.5)
		style.bodyMaterial = Enum.Material.Neon
		style.accentMaterial = Enum.Material.Neon
	elseif mutation == "Crystalline" then
		style.body = definition.body:Lerp(Color3.new(1, 1, 1), 0.45)
		style.bodyMaterial = Enum.Material.Glass
		style.bodyTransparency = 0.3
	elseif mutation == "Shadow" then
		style.body = SHADOW_BODY
		style.accent = SHADOW_GLOW
		style.accentMaterial = Enum.Material.Neon
	end
	return style
end

-- Total height of the model in studs (including hover), for placing labels.
function EntityModel.height(entity): number
	local definition = Models[entity.species]
	return (definition.height + (definition.float or 0)) * entity.size
end

-- entity needs: species, size, and optionally mutation.
function EntityModel.build(entity): Model
	local definition = Models[entity.species]
	local species = Entities.Species[entity.species]
	local style = look(definition, entity.mutation)
	local scale = entity.size
	local lift = Vector3.new(0, (definition.float or 0) * scale, 0)

	local model = Instance.new("Model")
	model.Name = species.name

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(1, 1, 1)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Parent = model
	model.PrimaryPart = root

	for _, spec in ipairs(definition.parts) do
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Size = spec.size * scale

		local rotation = CFrame.new()
		if spec.rot then
			rotation = CFrame.Angles(math.rad(spec.rot.X), math.rad(spec.rot.Y), math.rad(spec.rot.Z))
		end
		part.CFrame = CFrame.new(spec.pos * scale + lift) * rotation

		if spec.shape == "Ball" then
			if spec.size.X == spec.size.Y and spec.size.Y == spec.size.Z then
				part.Shape = Enum.PartType.Ball
			else
				-- Ball parts must be perfect spheres, so stretched ones use a mesh.
				local mesh = Instance.new("SpecialMesh")
				mesh.MeshType = Enum.MeshType.Sphere
				mesh.Parent = part
			end
		elseif spec.shape == "Cylinder" then
			part.Shape = Enum.PartType.Cylinder
		end

		local color = spec.color
		if color == "body" then
			part.Color = style.body
			part.Material = style.bodyMaterial
			part.Transparency = style.bodyTransparency
		elseif color == "accent" then
			part.Color = style.accent
			part.Material = style.accentMaterial
		elseif color == "glow" then
			part.Color = style.accent
			part.Material = Enum.Material.Neon
		elseif color == "dark" then
			part.Color = DARK
			part.Material = Enum.Material.SmoothPlastic
		elseif color == "eye" then
			part.Color = EYE
			part.Material = Enum.Material.SmoothPlastic
		else
			part.Color = color
			part.Material = Enum.Material.SmoothPlastic
		end
		if spec.material == "Neon" then
			part.Material = Enum.Material.Neon
		end
		part.Parent = model
	end

	if entity.mutation then
		local light = Instance.new("PointLight")
		light.Color = style.accent
		light.Range = 10 * scale
		light.Brightness = 1.5
		light.Parent = root
	end

	return model
end

return EntityModel
