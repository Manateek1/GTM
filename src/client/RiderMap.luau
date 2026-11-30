local UI = require(script.Parent.RiderUI)

local RiderMap = {}

-- This chart is north-up. Shoreline and roads share the authored world's coordinates.
local function chart(x, z)
	return UDim2.fromScale(math.clamp((x + 350) / 750, 0.02, 0.98), math.clamp((z + 315) / 630, 0.02, 0.98))
end

local function chartRect(parent, name, x, z, width, depth, color)
	return UI.frame(parent, name, color, chart(x, z), UDim2.fromScale(width / 750, depth / 630))
end

function RiderMap.new(parent)
	local panel = UI.panel(parent, "Chart")
	local title = UI.text(panel, "Wordmark", "GTM", UDim2.fromOffset(7, 2), UDim2.fromOffset(46, 24), UI.heavy, 22, UI.cream)
	title.FontFace = Font.new(title.FontFace.Family, Enum.FontWeight.Heavy, Enum.FontStyle.Italic)
	local city = UI.text(panel, "City", "PUERTO LUMBRE", UDim2.fromOffset(58, 4), UDim2.new(1, -65, 0, 20), UI.bold, 10, UI.sand)
	city.TextXAlignment = Enum.TextXAlignment.Right

	local canvas = UI.frame(panel, "Streets", Color3.fromRGB(51, 65, 58), UDim2.fromOffset(5, 28), UDim2.new(1, -10, 1, -33))
	canvas.ClipsDescendants = true
	local road = Color3.fromRGB(146, 157, 133)
	local avenue = Color3.fromRGB(180, 182, 150)
	local block = Color3.fromRGB(65, 80, 69)
	for _, x in {-240, 0} do
		for _, z in {-240, 0} do
			chartRect(canvas, "Block", x + 18, z + 18, 204, 204, block)
		end
	end
	chartRect(canvas, "Sea", 310, -315, 100, 630, Color3.fromRGB(44, 102, 109))
	chartRect(canvas, "Boardwalk", 295, -315, 13, 630, Color3.fromRGB(123, 139, 117))
	chartRect(canvas, "Pier", 298, -94, 57, 15, road)
	for _, coordinate in {-240, 0, 240} do
		chartRect(canvas, "NorthSouth", coordinate - 6, -245, 12, 490, road)
		chartRect(canvas, "EastWest", -245, coordinate - 6, 490, 12, road)
	end
	chartRect(canvas, "Malecon", 234, -246, 12, 492, avenue)
	local north = UI.text(canvas, "North", "N", UDim2.fromOffset(3, 0), UDim2.fromOffset(15, 14), UI.bold, 10, UI.cream)
	north.ZIndex = 2

	local pointer = UI.text(canvas, "Rider", "▲", chart(0, 175), UDim2.fromOffset(21, 22), UI.heavy, 18, UI.cream)
	pointer.TextXAlignment = Enum.TextXAlignment.Center
	pointer.AnchorPoint = Vector2.new(0.5, 0.5)
	pointer.TextStrokeTransparency = 0.25
	pointer.TextStrokeColor3 = UI.deep
	pointer.ZIndex = 5

	local gate = UI.frame(canvas, "Destination", UI.orange, UDim2.new(), UDim2.fromOffset(9, 9))
	gate.AnchorPoint = Vector2.new(0.5, 0.5)
	gate.Rotation = 45
	gate.ZIndex = 4
	gate.Visible = false
	local outline = Instance.new("UIStroke")
	outline.Color = UI.deep
	outline.Thickness = 1.5
	outline.Parent = gate

	local patrol = UI.frame(canvas, "Patrol", UI.orange, UDim2.new(), UDim2.fromOffset(7, 7))
	patrol.Visible = false
	patrol.AnchorPoint = Vector2.new(0.5, 0.5)
	patrol.ZIndex = 3
	UI.frame(patrol, "Bar", UI.deep, UDim2.new(0, 0, 0.5, -1), UDim2.new(1, 0, 0, 2))

	local peers = {}
	local api = { panel = panel }

	function api.layout(compact, touch)
		local pad = if compact then 7 else 18
		panel.Size = if compact then UDim2.fromOffset(114, 94) else UDim2.fromOffset(175, 145)
		panel.AnchorPoint = Vector2.new(0, if touch or compact then 0 else 1)
		panel.Position = UDim2.new(0, pad, if touch or compact then 0 else 1, if touch or compact then pad else -pad)
		title.TextSize = if compact then 17 else 22
		title.Size = UDim2.fromOffset(if compact then 37 else 46, if compact then 18 else 24)
		city.Position = UDim2.fromOffset(if compact then 43 else 58, if compact then 2 else 4)
		city.Size = UDim2.new(1, if compact then -47 else -65, 0, if compact then 18 else 20)
		city.TextSize = if compact then 8 else 10
		local head = if compact then 21 else 28
		canvas.Position = UDim2.fromOffset(5, head)
		canvas.Size = UDim2.new(1, -10, 1, -(head + 5))
	end

	function api.move(root)
		pointer.Visible = root ~= nil
		if root then
			pointer.Position = chart(root.Position.X, root.Position.Z)
			local look = root.CFrame.LookVector
			pointer.Rotation = math.deg(math.atan2(look.X, -look.Z))
		end
	end

	function api.destination(checkpoint)
		gate.Visible = checkpoint ~= nil
		if checkpoint then
			gate.Position = chart(checkpoint.x, checkpoint.z)
		end
	end

	function api.patrol(marker)
		patrol.Visible = marker ~= nil
		if marker then
			patrol.Position = chart(marker.Position.X, marker.Position.Z)
		end
	end

	function api.peer(id, primary)
		local dot = peers[id]
		if primary == nil then
			if dot then
				dot:Destroy()
				peers[id] = nil
			end
			return
		end
		if not dot then
			dot = UI.frame(canvas, "Crew", UI.teal, UDim2.new(), UDim2.fromOffset(5, 5))
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			dot.Rotation = 45
			dot.ZIndex = 3
			peers[id] = dot
		end
		dot.Position = chart(primary.Position.X, primary.Position.Z)
	end

	return api
end

return RiderMap
