-- Small helpers and the shared look for all client UI.

local Ui = {}

Ui.Theme = {
	panel = Color3.fromRGB(24, 27, 38),
	row = Color3.fromRGB(36, 40, 56),
	button = Color3.fromRGB(58, 66, 94),
	accent = Color3.fromRGB(80, 200, 255),
	good = Color3.fromRGB(90, 210, 130),
	bad = Color3.fromRGB(240, 100, 100),
	gold = Color3.fromRGB(255, 205, 90),
	text = Color3.fromRGB(240, 244, 255),
	subtle = Color3.fromRGB(160, 170, 195),
}

-- Ui.create("Frame", { Size = ... }, { child, child }) -> Frame
function Ui.create(className: string, props: { [string]: any }?, children: { Instance }?): any
	local instance = Instance.new(className)
	for name, value in pairs(props or {}) do
		if name ~= "Parent" then
			(instance :: any)[name] = value
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = instance
	end
	if props and props.Parent then
		instance.Parent = props.Parent
	end
	return instance
end

function Ui.corner(radius: number?): UICorner
	return Ui.create("UICorner", { CornerRadius = UDim.new(0, radius or 8) })
end

function Ui.label(props: { [string]: any }): TextLabel
	local merged = {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextColor3 = Ui.Theme.text,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		RichText = true,
	}
	for name, value in pairs(props) do
		merged[name] = value
	end
	return Ui.create("TextLabel", merged)
end

function Ui.button(props: { [string]: any }, onClick: (() -> ())?): TextButton
	local merged = {
		BackgroundColor3 = Ui.Theme.button,
		AutoButtonColor = true,
		Font = Enum.Font.GothamBold,
		TextColor3 = Ui.Theme.text,
		TextSize = 13,
		BorderSizePixel = 0,
	}
	for name, value in pairs(props) do
		merged[name] = value
	end
	local button = Ui.create("TextButton", merged, { Ui.corner(6) })
	if onClick then
		button.Activated:Connect(onClick)
	end
	return button
end

function Ui.hex(color: Color3): string
	return "#" .. color:ToHex()
end

return Ui
