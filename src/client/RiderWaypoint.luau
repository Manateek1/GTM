local UI = require(script.Parent.RiderUI)

local Waypoint = {}

local function markerPart(parent, name, size, transparency)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = UI.orange
	part.Transparency = transparency
	part.Parent = parent
	return part
end

function Waypoint.new()
	local marker = Instance.new("Model")
	marker.Name = "LocalContractGate"
	local pivot = markerPart(marker, "Center", Vector3.one, 1)
	marker.PrimaryPart = pivot

	-- Broken edge paint leaves the road and moving bikes visible inside the capture radius.
	local radius = 21.5
	for i = 0, 15 do
		local angle = i * math.pi / 8
		local edge = markerPart(marker, "Edge", Vector3.new(5.3, 0.13, 0.6), 0.15)
		edge.CFrame = CFrame.new(math.sin(angle) * radius, 0.20, math.cos(angle) * radius) * CFrame.Angles(0, angle, 0)
	end
	local flag = Instance.new("BillboardGui")
	flag.Name = "GateNumber"
	flag.Adornee = pivot
	flag.Size = UDim2.fromOffset(40, 34)
	flag.StudsOffsetWorldSpace = Vector3.new(0, 9, 0)
	flag.AlwaysOnTop = false
	flag.MaxDistance = 225
	flag.LightInfluence = 0
	flag.Parent = pivot
	local backing = UI.frame(flag, "Marker", UI.deep, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(24, 24))
	backing.AnchorPoint = Vector2.new(0.5, 0.5)
	backing.Rotation = 45
	local edge = Instance.new("UIStroke")
	edge.Color = UI.orange
	edge.Thickness = 2
	edge.Parent = backing
	local index = UI.text(flag, "Index", "", UDim2.new(), UDim2.fromScale(1, 1), UI.bold, 13, UI.cream)
	index.TextXAlignment = Enum.TextXAlignment.Center
	index.ZIndex = 2

	local api = {}
	local previous, previousNumber
	function api.set(checkpoint, number)
		if previous == checkpoint and previousNumber == number then return end
		previous, previousNumber = checkpoint, number
		if checkpoint then
			local position = Vector3.new(checkpoint.x, checkpoint.y or 0, checkpoint.z)
			local pose = CFrame.new(position)
			local city = workspace:FindFirstChild("City")
			if city then
				local probe = RaycastParams.new()
				probe.FilterType = Enum.RaycastFilterType.Include
				probe.FilterDescendantsInstances = {city}
				probe.RespectCanCollide = true
				local hit = workspace:Raycast(position + Vector3.yAxis*7, -Vector3.yAxis*17, probe)
				if hit and hit.Normal.Y > 0.8 then
					local right = hit.Normal:Cross(Vector3.zAxis).Unit
					pose = CFrame.fromMatrix(hit.Position, right, hit.Normal, right:Cross(hit.Normal))
				end
			end
			marker:PivotTo(pose)
			index.Text = tostring(number)
			marker.Parent = workspace
		else
			marker.Parent = nil
		end
	end
	function api.destroy()
		marker:Destroy()
	end
	return api
end

return Waypoint
