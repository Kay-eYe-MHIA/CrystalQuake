-- The Quake-Pad: the in-game device for crystals, Entities, expeditions and upgrades.
-- The same panel doubles as the shop window when opened at the shop.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Entities = require(Shared.Config.Entities)
local World = require(Shared.Config.World)
local Format = require(Shared.Format)
local Logic = require(Shared.Logic)
local Ui = require(script.Parent.Ui)

local Theme = Ui.Theme
local TABS = { "Crystals", "Entities", "Expeditions", "Upgrades" }

local Device = {}

local action: RemoteEvent
local data = nil
local activeTab = "Crystals"
local selected = {} -- uids picked for the next expedition, in order
local panel: Frame
local list: ScrollingFrame
local title: TextLabel
local tabButtons = {}

local function send(name: string, ...)
	action:FireServer(name, ...)
end

local function clearList()
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local order = 0
local function nextOrder(): number
	order += 1
	return order
end

local function note(text: string)
	Ui.label({
		Text = text,
		TextColor3 = Theme.subtle,
		TextWrapped = true,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = nextOrder(),
		Parent = list,
	})
end

-- A row with text on the left and buttons on the right.
local function row(text: string, buttons: { { text: string, color: Color3?, width: number?, onClick: (() -> ())? } })
	-- Rows with many buttons put them on their own line so they fit on phones.
	local stacked = #buttons > 2
	local buttonArea = Ui.create("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = if stacked then Vector2.new(0, 1) else Vector2.new(1, 0.5),
		Position = if stacked then UDim2.new(0, 10, 1, -8) else UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.new(0, 0, 0, 30),
		AutomaticSize = Enum.AutomaticSize.X,
	}, {
		Ui.create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = if stacked then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Right,
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local buttonsWidth = 8
	for index, spec in ipairs(buttons) do
		local width = spec.width or 78
		buttonsWidth += width + 6
		Ui.button({
			Text = spec.text,
			Size = UDim2.fromOffset(width, 30),
			BackgroundColor3 = spec.color or Theme.button,
			Active = spec.onClick ~= nil,
			AutoButtonColor = spec.onClick ~= nil,
			TextTransparency = if spec.onClick then 0 else 0.45,
			LayoutOrder = index,
			Parent = buttonArea,
		}, spec.onClick)
	end
	return Ui.create("Frame", {
		BackgroundColor3 = Theme.row,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, if stacked then 90 else 52),
		LayoutOrder = nextOrder(),
		Parent = list,
	}, {
		Ui.corner(8),
		Ui.label({
			Text = text,
			Position = UDim2.fromOffset(10, if stacked then 6 else 0),
			Size = if stacked then UDim2.new(1, -20, 0, 40) else UDim2.new(1, -(buttonsWidth + 14), 1, 0),
			TextWrapped = true,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}),
		buttonArea,
	})
end

local function costText(cost): string
	local parts = { Format.number(cost.shards or 0) .. " shards" }
	for materialId, amount in pairs(cost.materials or {}) do
		table.insert(parts, amount .. " " .. World.Materials[materialId])
	end
	return table.concat(parts, " + ")
end

---------------------------------------------------------------------------
-- Tabs
---------------------------------------------------------------------------

local function renderCrystals()
	local any = false
	for _, crystal in ipairs(World.Crystals) do
		local count = data.crystals[crystal.id] or 0
		if count > 0 then
			any = true
			row(
				string.format(
					'<font color="%s"><b>%s</b></font>  x%d\n<font color="%s">%d%% Entity chance</font>',
					Ui.hex(crystal.color),
					crystal.name,
					count,
					Ui.hex(Theme.subtle),
					math.floor(crystal.entityChance * 100)
				),
				{
					{
						text = "Open",
						color = Theme.accent,
						onClick = function()
							send("OpenCrystal", crystal.id, false)
						end,
					},
					{
						text = "Open All",
						onClick = function()
							send("OpenCrystal", crystal.id, true)
						end,
					},
				}
			)
		end
	end
	if not any then
		note("No crystals yet. Train on a machine, then stomp in the arena and walk into the crystals that surface.")
	end

	local materials = {}
	for materialId, name in pairs(World.Materials) do
		local amount = data.materials[materialId] or 0
		if amount > 0 then
			table.insert(materials, name .. " x" .. amount)
		end
	end
	if #materials > 0 then
		table.sort(materials)
		note("<b>Materials:</b> " .. table.concat(materials, "  ·  "))
	end
end

local function sortedEntities()
	local uids = {}
	for uid in pairs(data.entities) do
		table.insert(uids, uid)
	end
	table.sort(uids, function(a, b)
		local powerA, powerB = Logic.entityPower(data.entities[a]), Logic.entityPower(data.entities[b])
		if powerA ~= powerB then
			return powerA > powerB
		end
		return tonumber(a) < tonumber(b)
	end)
	return uids
end

local function renderEntities()
	local bonuses = Logic.teamBonuses(data)
	local synergy = "none"
	if bonuses.synergy then
		synergy = string.format(
			"%s (+%d%%)",
			bonuses.synergy,
			math.floor((Entities.Synergies[bonuses.synergy].bonus - 1) * 100 + 0.5)
		)
	end
	note(
		string.format(
			"<b>Team %d/%d</b>  ·  Stomp x%.2f  ·  Training x%.2f  ·  Luck x%.2f  ·  Synergy: %s\nSelected for expedition: %d/%d  ·  Owned: %d/%d",
			#data.team,
			Logic.teamSize(data),
			bonuses.stomp,
			bonuses.train,
			bonuses.luck,
			synergy,
			#selected,
			World.ExpeditionPartySize,
			Logic.entityCount(data),
			Entities.MaxOwned
		)
	)

	local uids = sortedEntities()
	if #uids == 0 then
		note("No Entities yet. Open crystals to discover them.")
	end
	for _, uid in ipairs(uids) do
		local entity = data.entities[uid]
		local species = Entities.Species[entity.species]
		local busy = Logic.entityBusy(data, uid)
		local traits = { species.rarity, species.element }
		if entity.mutation then
			table.insert(traits, "<b>" .. entity.mutation .. "</b>")
		end
		table.insert(traits, Logic.sizeLabel(entity.size))
		table.insert(traits, entity.personality)
		local status = ""
		if busy == "team" then
			status = string.format('  <font color="%s">[TEAM]</font>', Ui.hex(Theme.good))
		elseif busy == "expedition" then
			status = string.format('  <font color="%s">[AWAY]</font>', Ui.hex(Theme.gold))
		end
		local text = string.format(
			'<font color="%s"><b>%s</b></font>  Lv.%d  ·  Power %s%s\n<font color="%s">%s</font>',
			Ui.hex(Entities.Rarities[species.rarity].color),
			species.name,
			entity.level,
			Format.number(Logic.rolePower(entity)),
			status,
			Ui.hex(Theme.subtle),
			table.concat(traits, " · ")
		)

		local away = busy == "expedition"
		local selectedIndex = table.find(selected, uid)
		local nextRole = Entities.RoleOrder[(table.find(Entities.RoleOrder, entity.role) or 0) % #Entities.RoleOrder + 1]
		local maxed = entity.level >= Entities.MaxLevel
		row(text, {
			{
				text = entity.role,
				width = 84,
				color = if species.affinity == entity.role then Theme.accent else Theme.button,
				onClick = if away
					then nil
					else function()
						send("SetRole", uid, nextRole)
					end,
			},
			{
				text = if busy == "team" then "Unteam" else "Team",
				width = 64,
				onClick = if away
					then nil
					else function()
						-- An Entity cannot be on the team and queued for an expedition.
						local index = table.find(selected, uid)
						if index then
							table.remove(selected, index)
						end
						send("ToggleTeam", uid)
					end,
			},
			{
				text = if maxed then "MAX" else "Lv+ " .. Format.number(Logic.levelUpCost(entity)),
				width = 84,
				onClick = if maxed
					then nil
					else function()
						send("LevelUp", uid)
					end,
			},
			{
				text = if selectedIndex then "Picked" else "Pick",
				width = 60,
				color = if selectedIndex then Theme.gold else Theme.button,
				onClick = if busy
					then nil
					else function()
						local index = table.find(selected, uid)
						if index then
							table.remove(selected, index)
						elseif #selected < World.ExpeditionPartySize then
							table.insert(selected, uid)
						end
						Device.render()
					end,
			},
		})
	end
end

local function renderExpeditions()
	local now = Workspace:GetServerTimeNow()
	note(string.format("<b>Expedition slots %d/%d</b>", #data.expeditions, Logic.expeditionSlots(data)))
	for index, active in ipairs(data.expeditions) do
		local expedition = World.ExpeditionById[active.id]
		local remaining = active.endsAt - now
		local names = {}
		for _, uid in ipairs(active.party) do
			local entity = data.entities[uid]
			if entity then
				table.insert(names, Entities.Species[entity.species].name)
			end
		end
		row(
			string.format(
				'<b>%s</b>  ·  %s\n<font color="%s">%s</font>',
				if expedition then expedition.name else active.id,
				if remaining > 0 then Format.duration(remaining) .. " left" else "Ready!",
				Ui.hex(Theme.subtle),
				table.concat(names, ", ")
			),
			{
				{
					text = "Claim",
					color = Theme.good,
					onClick = if remaining > 0
						then nil
						else function()
							send("ClaimExpedition", index)
						end,
				},
			}
		)
	end

	local partyPower = Logic.expeditionPower(data, selected)
	note(
		string.format(
			"Pick up to %d Entities in the Entities tab, then send them out. Selected: %d (power %s). Explorers count for 50%% more.",
			World.ExpeditionPartySize,
			#selected,
			Format.number(partyPower)
		)
	)
	for _, expedition in ipairs(World.Expeditions) do
		local unlocked = data.strength >= expedition.minStrength
		local detail
		if unlocked then
			detail = string.format(
				"%s  ·  Recommended power %s  ·  %s, %s",
				Format.duration(expedition.duration),
				Format.number(expedition.recommendedPower),
				World.Materials[expedition.material],
				World.CrystalById[expedition.crystal].name .. "s"
			)
			if #selected > 0 then
				detail ..= string.format("  ·  Rewards x%.2f", Logic.expeditionMult(expedition.id, partyPower))
			end
		else
			detail = "Requires " .. Format.number(expedition.minStrength) .. " strength"
		end
		local canSend = unlocked and #selected > 0 and #data.expeditions < Logic.expeditionSlots(data)
		row(string.format('<b>%s</b>\n<font color="%s">%s</font>', expedition.name, Ui.hex(Theme.subtle), detail), {
			{
				text = "Send",
				color = Theme.accent,
				onClick = if canSend
					then function()
						send("StartExpedition", expedition.id, table.clone(selected))
						table.clear(selected)
					end
					else nil,
			},
		})
	end
end

local function renderUpgrades()
	local nextMachine = World.Machines[data.machineTier + 1]
	local current = World.Machines[data.machineTier]
	if nextMachine then
		local affordable = data.shards >= nextMachine.cost
		row(
			string.format(
				'<b>%s</b>  (training machine %d/%d)\n<font color="%s">+%s strength/s, up from +%s  ·  %s shards</font>',
				nextMachine.name,
				data.machineTier + 1,
				#World.Machines,
				Ui.hex(Theme.subtle),
				Format.number(nextMachine.rate),
				Format.number(current.rate),
				Format.number(nextMachine.cost)
			),
			{
				{
					text = "Unlock",
					color = if affordable then Theme.good else Theme.button,
					onClick = function()
						send("BuyMachine")
					end,
				},
			}
		)
	else
		note("All training machines unlocked.")
	end

	for _, upgrade in ipairs(World.Upgrades) do
		local level = Logic.upgradeLevel(data, upgrade.id)
		local maxed = level >= upgrade.max
		local cost = if maxed then nil else Logic.upgradeCost(upgrade.id, level)
		row(
			string.format(
				'<b>%s</b>  Lv.%d/%d\n<font color="%s">%s%s</font>',
				upgrade.name,
				level,
				upgrade.max,
				Ui.hex(Theme.subtle),
				upgrade.desc,
				if cost then "  ·  " .. costText(cost) else ""
			),
			{
				{
					text = if maxed then "MAX" else "Upgrade",
					color = if cost and Logic.canAfford(data, cost) then Theme.good else Theme.button,
					onClick = if maxed
						then nil
						else function()
							send("BuyUpgrade", upgrade.id)
						end,
				},
			}
		)
	end
end

-- Only reachable through the shop's prompt in the hub, not from the tab bar.
local function renderShop()
	local now = Workspace:GetServerTimeNow()
	note("<b>Crystals</b>  ·  bought with shards. You can buy any tier your shockwave can already reach.")
	for _, crystal in ipairs(World.Crystals) do
		local price = World.Shop.crystalPrices[crystal.id]
		local available = Logic.canBuyCrystal(data, crystal.id)
		row(
			string.format(
				'<font color="%s"><b>%s</b></font>\n<font color="%s">%s</font>',
				Ui.hex(crystal.color),
				crystal.name,
				Ui.hex(Theme.subtle),
				if available
					then Format.number(price) .. " shards each"
					else "Needs " .. Format.number(crystal.minPower) .. " shockwave power"
			),
			{
				{
					text = "Buy 1",
					color = if available and data.shards >= price then Theme.good else Theme.button,
					onClick = if available
						then function()
							send("BuyCrystals", crystal.id, 1)
						end
						else nil,
				},
				{
					text = "Buy 10",
					color = if available and data.shards >= price * 10 then Theme.good else Theme.button,
					onClick = if available
						then function()
							send("BuyCrystals", crystal.id, 10)
						end
						else nil,
				},
			}
		)
	end

	note("<b>Boosts</b>  ·  bought with materials. Buying again adds more time.")
	for _, boost in ipairs(World.Boosts) do
		local owned = data.materials[boost.material.id] or 0
		local remaining = (data.boosts[boost.id] or 0) - now
		local status = string.format(
			"%s for %s  ·  %d %s (you have %d)",
			boost.desc,
			Format.duration(boost.duration),
			boost.material.amount,
			World.Materials[boost.material.id],
			owned
		)
		if remaining > 0 then
			status ..= string.format('  ·  <font color="%s">%s left</font>', Ui.hex(Theme.good), Format.duration(remaining))
		end
		row(string.format('<b>%s</b>\n<font color="%s">%s</font>', boost.name, Ui.hex(Theme.subtle), status), {
			{
				text = "Buy",
				color = if owned >= boost.material.amount then Theme.good else Theme.button,
				onClick = function()
					send("BuyBoost", boost.id)
				end,
			},
		})
	end

	note("<b>Sell materials</b>")
	local any = false
	for _, crystal in ipairs(World.Crystals) do
		local materialId = crystal.material
		local owned = data.materials[materialId] or 0
		if owned > 0 then
			any = true
			row(
				string.format(
					'<b>%s</b>  x%d\n<font color="%s">%s shards each</font>',
					World.Materials[materialId],
					owned,
					Ui.hex(Theme.subtle),
					Format.number(World.Shop.materialValues[materialId])
				),
				{
					{
						text = "Sell 1",
						onClick = function()
							send("SellMaterial", materialId, 1)
						end,
					},
					{
						text = "Sell 10",
						onClick = function()
							send("SellMaterial", materialId, 10)
						end,
					},
				}
			)
		end
	end
	if not any then
		note("You have no materials to sell. They come from crystals and expeditions.")
	end
end

-- Only reachable through the research lab's prompt in the hub.
local function renderResearch()
	local now = Workspace:GetServerTimeNow()
	local active = data.research.active
	if active then
		local tech = World.TechById[active.id]
		local remaining = active.endsAt - now
		note(
			string.format(
				'<b>Researching:</b> %s level %d  ·  <font color="%s">%s</font>',
				if tech then tech.name else active.id,
				Logic.techLevel(data, active.id) + 1,
				Ui.hex(Theme.good),
				if remaining > 0 then Format.duration(remaining) .. " left" else "finishing..."
			)
		)
	else
		note("The lab is idle. Pick a project: research is permanent and keeps running while you are offline.")
	end

	for _, tech in ipairs(World.Research.techs) do
		local level = Logic.techLevel(data, tech.id)
		local maxed = level >= tech.max
		local detail = tech.desc
		local cost = nil
		if not maxed then
			cost = Logic.researchCost(tech.id, level)
			detail ..= "  ·  " .. costText(cost) .. "  ·  " .. Format.duration(Logic.researchTime(tech.id, level))
		end
		local running = active ~= nil and active.id == tech.id
		row(
			string.format(
				'<b>%s</b>  Lv.%d/%d\n<font color="%s">%s</font>',
				tech.name,
				level,
				tech.max,
				Ui.hex(Theme.subtle),
				detail
			),
			{
				{
					text = if maxed then "MAX" elseif running then "Running" else "Research",
					width = 86,
					color = if cost and not active and Logic.canAfford(data, cost) then Theme.good else Theme.button,
					onClick = if maxed or active
						then nil
						else function()
							send("StartResearch", tech.id)
						end,
				},
			}
		)
	end
end

local HUB_PANELS = { Shop = "SHOP", Research = "RESEARCH LAB" }

local renderers = {
	Research = renderResearch,
	Shop = renderShop,
	Crystals = renderCrystals,
	Entities = renderEntities,
	Expeditions = renderExpeditions,
	Upgrades = renderUpgrades,
}

---------------------------------------------------------------------------
-- Public
---------------------------------------------------------------------------

function Device.render()
	if not panel.Visible or not data then
		return
	end
	-- Drop selections that are no longer valid (sent out, added to team, ...).
	for index = #selected, 1, -1 do
		local uid = selected[index]
		if not data.entities[uid] or Logic.entityBusy(data, uid) then
			table.remove(selected, index)
		end
	end
	for name, button in pairs(tabButtons) do
		button.BackgroundColor3 = if name == activeTab then Theme.accent else Theme.button
		button.TextColor3 = if name == activeTab then Theme.panel else Theme.text
	end
	clearList()
	order = 0
	renderers[activeTab]()
end

function Device.setData(newData)
	data = newData
	Device.render()
end

function Device.toggle()
	panel.Visible = not panel.Visible
	if panel.Visible and HUB_PANELS[activeTab] then
		activeTab = "Crystals"
	end
	title.Text = "<b>QUAKE-PAD</b>"
	Device.render()
end

-- Opens a hub building's panel ("Shop" or "Research").
function Device.openPanel(name: string)
	if not HUB_PANELS[name] then
		return
	end
	activeTab = name
	title.Text = "<b>" .. HUB_PANELS[name] .. "</b>"
	panel.Visible = true
	list.CanvasPosition = Vector2.zero
	Device.render()
end

function Device.init(gui: ScreenGui, actionRemote: RemoteEvent)
	action = actionRemote

	list = Ui.create("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(12, 88),
		Size = UDim2.new(1, -24, 1, -100),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, {
		Ui.create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	})

	local tabs = Ui.create("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(12, 48),
		Size = UDim2.new(1, -24, 0, 32),
	}, {
		Ui.create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	for index, name in ipairs(TABS) do
		tabButtons[name] = Ui.button({
			Text = name,
			Size = UDim2.new(1 / #TABS, -5, 1, 0),
			LayoutOrder = index,
			Parent = tabs,
		}, function()
			activeTab = name
			title.Text = "<b>QUAKE-PAD</b>"
			list.CanvasPosition = Vector2.zero
			Device.render()
		end)
	end

	title = Ui.label({
		Text = "<b>QUAKE-PAD</b>",
		TextSize = 18,
		TextColor3 = Theme.accent,
		Position = UDim2.fromOffset(14, 8),
		Size = UDim2.new(1, -60, 0, 32),
	})

	panel = Ui.create("Frame", {
		Name = "QuakePad",
		Visible = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.92, 0.8),
		BackgroundColor3 = Theme.panel,
		BorderSizePixel = 0,
		Parent = gui,
	}, {
		Ui.corner(12),
		Ui.create("UISizeConstraint", { MaxSize = Vector2.new(680, 460) }),
		Ui.create("UIStroke", { Color = Theme.accent, Thickness = 2, Transparency = 0.4 }),
		title,
		Ui.button({
			Text = "X",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -10, 0, 10),
			Size = UDim2.fromOffset(30, 30),
			BackgroundColor3 = Theme.bad,
		}, Device.toggle),
		tabs,
		list,
	})

	-- Keep expedition countdowns ticking while that tab is open.
	task.spawn(function()
		while true do
			task.wait(1)
			if panel.Visible and (activeTab == "Expeditions" or HUB_PANELS[activeTab]) then
				Device.render()
			end
		end
	end)
end

return Device
