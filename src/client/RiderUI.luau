local UI = {}

UI.ink = Color3.fromRGB(21, 32, 35)
UI.deep = Color3.fromRGB(12, 23, 26)
UI.cream = Color3.fromRGB(253, 239, 210)
UI.sand = Color3.fromRGB(203, 197, 178)
UI.teal = Color3.fromRGB(105, 225, 206)
UI.orange = Color3.fromRGB(255, 117, 75)
UI.line = Color3.fromRGB(76, 95, 92)
UI.body = Enum.Font.GothamMedium
UI.bold = Enum.Font.GothamBold
UI.heavy = Enum.Font.GothamBlack
UI.mono = Enum.Font.RobotoMono

function UI.frame(parent, name, color, position, size)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = color
	frame.Position = position
	frame.Size = size
	frame.Parent = parent
	return frame
end

function UI.text(parent, name, value, position, size, font, textSize, color)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Position = position
	label.Size = size
	label.Font = font
	label.TextSize = textSize
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Text = value
	label.Parent = parent
	return label
end

function UI.panel(parent, name)
	local panel = UI.frame(parent, name, UI.ink, UDim2.new(), UDim2.new())
	panel.BackgroundTransparency = 0.07
	local stroke = Instance.new("UIStroke")
	stroke.Color = UI.line
	stroke.Transparency = 0.25
	stroke.Parent = panel
	return panel
end

function UI.button(parent, name, color, textColor)
	local button = Instance.new("TextButton")
	button.Name = name
	button.AutoButtonColor = true
	button.Selectable = false
	button.BackgroundColor3 = color
	button.BorderSizePixel = 0
	button.TextColor3 = textColor
	button.TextSize = 12
	button.Font = UI.bold
	button.Text = ""
	button.Parent = parent
	return button
end

return UI
