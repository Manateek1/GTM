local UI = require(script.Parent.RiderUI)
local Coast = require(game:GetService("ReplicatedStorage").GTM.Shared.CoastRoad)
local RiderMap = {}

local CITY = {left=-350, top=-318, width=750, depth=640}
local COUNTY = {left=-1190, top=-960, width=1600, depth=1280}
local road = Color3.fromRGB(161, 171, 143)
local avenue = Color3.fromRGB(207, 184, 134)
local function inCity(x, z)
	return x >= -340 and x <= 390 and z >= -310 and z <= 310
end

function RiderMap.new(parent)
	local panel = UI.panel(parent, "Chart")
	local title = UI.text(panel, "Wordmark", "GTM", UDim2.fromOffset(7, 2), UDim2.fromOffset(46, 24), UI.heavy, 22, UI.cream)
	title.FontFace = Font.new(title.FontFace.Family, Enum.FontWeight.Heavy, Enum.FontStyle.Italic)
	local city = UI.text(panel, "Area", "PUERTO LUMBRE", UDim2.fromOffset(58, 4), UDim2.new(1, -65, 0, 20), UI.bold, 10, UI.sand)
	city.TextXAlignment = Enum.TextXAlignment.Right
	local canvas = UI.frame(panel, "Streets", Color3.fromRGB(51, 65, 58), UDim2.fromOffset(5, 28), UDim2.new(1, -10, 1, -33))
	canvas.ClipsDescendants = true
	local terrain = UI.frame(canvas, "Atlas", Color3.fromRGB(51, 65, 58), UDim2.new(), UDim2.fromScale(1,1))
	terrain.BackgroundTransparency = 1
	local bounds, lastRoot, target, stamps, stampMask = CITY, nil, nil, nil, 0
	local forcedCounty = false

	local function position(x, z)
		return UDim2.fromScale((x - bounds.left) / bounds.width, (z - bounds.top) / bounds.depth)
	end
	local function rect(name, x, z, w, d, color)
		UI.frame(terrain, name, color, position(x,z), UDim2.fromScale(w / bounds.width, d / bounds.depth))
	end
	local function roadLine(a, b, color, thickness)
		local size = canvas.AbsoluteSize
		local dx = (b.x - a.x) * size.X / bounds.width
		local dz = (b.z - a.z) * size.Y / bounds.depth
		local line = UI.frame(terrain, "Highway", color, position((a.x + b.x)/2, (a.z + b.z)/2),
			UDim2.fromOffset(math.sqrt(dx * dx + dz * dz) + 1, thickness))
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Rotation = math.deg(math.atan2(dz, dx))
	end

	local function paint()
		terrain:ClearAllChildren()
		rect("Sea", 310, -1100, 300, 1600, Color3.fromRGB(44, 102, 109))
		rect("Boardwalk", 295, -970, 13, 1280, Color3.fromRGB(113, 139, 117))
		rect("Pier", 298, -94, 57, 15, road)
		for _, x in {-240, 0} do
			for _, z in {-240, 0} do
				rect("Block", x + 18, z + 18, 204, 204, Color3.fromRGB(65, 80, 69))
			end
		end
		for _, n in {-240, 0, 240} do
			rect("NorthSouth", n - 6, -245, 12, 490, road)
			rect("EastWest", -245, n - 6, 490, 12, road)
		end
		local prev = Coast.samples[1]
		for i = 3, #Coast.samples + 2, 3 do
			local pt = Coast.samples[math.min(i, #Coast.samples)]
			local function intersectsCity()
				return (inCity(prev.x, prev.z) or inCity(pt.x, pt.z))
			end
			if bounds == COUNTY or intersectsCity() then
				roadLine(prev, pt, avenue, if bounds == CITY then 3 else 2)
			end
			prev = pt
		end
		if stamps then
			for i, pt in stamps do
				if bit32.band(stampMask, bit32.lshift(1,i-1)) == 0 then
					local pin = UI.frame(terrain, "Stamp", UI.teal, position(pt.x,pt.z), UDim2.fromOffset(5,5))
					pin.AnchorPoint = Vector2.new(0.5,0.5)
					pin.Rotation = 45
				end
			end
		end
		city.Text = if bounds == COUNTY then "SIERRA BRAVA" else "PUERTO LUMBRE"
	end
	local north = UI.text(canvas, "North", "N", UDim2.fromOffset(3, 0), UDim2.fromOffset(15, 14), UI.bold, 10, UI.cream)
	north.ZIndex = 2
	local pointer = UI.text(canvas, "Rider", "▲", UDim2.new(), UDim2.fromOffset(21, 22), UI.heavy, 18, UI.cream)
	pointer.TextXAlignment = Enum.TextXAlignment.Center
	pointer.AnchorPoint = Vector2.new(0.5, 0.5)
	pointer.TextStrokeTransparency = 0.25
	pointer.TextStrokeColor3 = UI.deep
	pointer.ZIndex = 5

	local function symbol(name, dimension, color)
		local node = UI.frame(canvas, name, color, UDim2.new(), UDim2.fromOffset(dimension, dimension))
		node.AnchorPoint = Vector2.new(0.5,0.5)
		node.Visible = false
		node.ZIndex = 3
		return node
	end
	local gate = symbol("Destination", 8, UI.orange)
	gate.Rotation = 45
	gate.ZIndex = 4
	local outline = Instance.new("UIStroke")
	outline.Color = UI.deep
	outline.Thickness = 1.5
	outline.Parent = gate
	local patrol = symbol("Patrol", 7, UI.orange)
	UI.frame(patrol, "Bar", UI.deep, UDim2.new(0, 0, 0.5, -1), UDim2.new(1, 0, 0, 2))

	local function locate()
		local county = forcedCounty or stamps or (lastRoot and not inCity(lastRoot.Position.X, lastRoot.Position.Z))
			or (target and not inCity(target.x, target.z))
		local chosen = if county then COUNTY else CITY
		if bounds ~= chosen then
			bounds = chosen
			paint()
		end
		gate.Visible = target ~= nil
		if target then gate.Position = position(target.x, target.z) end
	end
	local tap = UI.button(panel, "SwitchChart", UI.deep, UI.sand)
	tap.BackgroundTransparency = 1
	tap.Text = ""
	tap.Size = UDim2.fromScale(1,1)
	tap.ZIndex = 6
	tap.Activated:Connect(function()
		forcedCounty = not forcedCounty
		locate()
	end)
	canvas:GetPropertyChangedSignal("AbsoluteSize"):Connect(paint)
	local peers = {}
	local api = {}

	function api.layout(compact, touch)
		local pad = if compact then 7 else 18
		panel.Size = if compact then UDim2.fromOffset(114, 95) else UDim2.fromOffset(178, 149)
		panel.AnchorPoint = Vector2.new(0, if touch or compact then 0 else 1)
		panel.Position = UDim2.new(0, pad, if touch or compact then 0 else 1, if touch or compact then pad else -pad)
		title.TextSize = if compact then 17 else 22
		title.Size = UDim2.fromOffset(if compact then 37 else 46, if compact then 18 else 24)
		city.Position = UDim2.fromOffset(if compact then 40 else 52, if compact then 2 else 4)
		city.Size = UDim2.new(1, if compact then -44 else -56, 0, if compact then 18 else 20)
		city.TextSize = if compact then 8 else 10
		local head = if compact then 21 else 28
		canvas.Position = UDim2.fromOffset(5, head)
		canvas.Size = UDim2.new(1, -10, 1, -(head + 5))
		paint()
	end
	function api.move(root)
		lastRoot = root
		locate()
		pointer.Visible = root ~= nil
		if root then
			pointer.Position = position(root.Position.X, root.Position.Z)
			local look = root.CFrame.LookVector
			pointer.Rotation = math.deg(math.atan2(look.X, -look.Z))
		end
	end
	function api.destination(checkpoint)
		target = checkpoint
		locate()
	end
	function api.stamps(points, mask)
		if points ~= stamps or mask ~= stampMask then
			stamps, stampMask = points, mask
			locate()
			paint()
		end
	end
	function api.patrol(marker)
		patrol.Visible = marker ~= nil
		if marker then patrol.Position = position(marker.Position.X, marker.Position.Z) end
	end
	function api.peer(id, primary)
		local dot = peers[id]
		if primary == nil then
			if dot then dot:Destroy(); peers[id] = nil end
			return
		end
		if not dot then
			dot = symbol("Crew", 5, UI.teal)
			dot.Rotation = 45
			dot.Visible = true
			peers[id] = dot
		end
		dot.Position = position(primary.Position.X, primary.Position.Z)
	end
	return api
end
return RiderMap
