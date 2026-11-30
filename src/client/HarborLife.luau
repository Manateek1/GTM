local RunService = game:GetService("RunService")
local HarborLife = {}

local function buildFerry()
	local ferry = Instance.new("Model")
	ferry.Name = "Línea Bahía • passenger catamaran"
	local navy = Color3.fromRGB(29, 57, 75)
	local white = Color3.fromRGB(239, 231, 205)
	local glass = Color3.fromRGB(61, 114, 132)
	local orange = Color3.fromRGB(233, 95, 53)
	local function make(name, size, position, color, shape)
		local part = Instance.new("Part")
		part.Name, part.Anchored = name, true
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		part.Material = Enum.Material.SmoothPlastic
		part.Color, part.Size, part.Position = color, size, position
		if shape then
			part.Shape = shape
		end
		part.Parent = ferry
		return part
	end
	for _, side in { -1, 1 } do
		make("Displacement hull", Vector3.new(4.5, 4.8, 34), Vector3.new(side * 5.4, 0, 0), navy, Enum.PartType.Ball)
	end
	local deck = make("Passenger deck", Vector3.new(15, 0.75, 26), Vector3.new(0, 1.9, 1), white)
	make("Wheelhouse", Vector3.new(11, 4.2, 17), Vector3.new(0, 4.1, -2.2), white)
	make("Pilothouse glass", Vector3.new(11.12, 2, 17.15), Vector3.new(0, 4.65, -2.2), glass)
	make("Sunroof", Vector3.new(12.2, 0.44, 18.8), Vector3.new(0, 6.38, -2.2), white)
	make("Club stripe", Vector3.new(11.2, 0.42, 17.25), Vector3.new(0, 3.45, -2.2), orange)
	make("Radar dome", Vector3.new(2.4, 1.9, 2.4), Vector3.new(0, 7.25, -6.3), white, Enum.PartType.Ball)
	for _, side in { -1, 1 } do
		for z = -9, 6, 3 do
			make("Window post", Vector3.new(0.22, 2.06, 0.25), Vector3.new(side * 5.56, 4.65, z), white)
		end
		make("Stern rail", Vector3.new(0.2, 0.22, 8), Vector3.new(side * 7, 3.4, 9.5), white)
		for _, z in { 6.8, 12.5 } do
			make("Stanchion", Vector3.new(0.17, 1.5, 0.17), Vector3.new(side * 7, 2.75, z), white)
		end
	end
	ferry.PrimaryPart = deck
	ferry:PivotTo(CFrame.new(625, -4.85, -98))
	ferry.Parent = workspace
	return ferry
end

local function wheelMotion(pier)
	local axle = pier:FindFirstChild("Axle")
	if not axle then
		return function() end
	end
	local center, axis = axle.Position, axle.CFrame.RightVector
	local parts, base, transforms, cabinOffsets = {}, {}, {}, {}
	local joints = {}
	for _, part in pier:GetChildren() do
		if part.Name == "Cross axle" then
			table.insert(joints, part.Position)
		end
	end
	for _, part in pier:GetChildren() do
		local cabin = part.Name:match("^Gondola") ~= nil
		if cabin or part.Name == "Segmented sun rim" or part.Name == "Tension spoke" or part.Name == "Cross axle" then
			local index = #parts + 1
			parts[index], base[index] = part, part.CFrame
			if cabin then
				local closest, distance = nil, math.huge
				for _, joint in joints do
					local d = (part.Position - joint).Magnitude
					if d < distance then
						closest, distance = joint, d
					end
				end
				if closest then
					cabinOffsets[index] = closest - center
				end
			end
		end
	end
	return function(now)
		local spin = CFrame.fromAxisAngle(axis, (now % 110) * 2 * math.pi / 110)
		local motion = CFrame.new(center) * spin * CFrame.new(-center)
		for i, original in base do
			-- All parts below a hinge travel together while the car stays upright.
			local offset = cabinOffsets[i]
			transforms[i] = if offset then original + (spin:VectorToWorldSpace(offset) - offset) else motion * original
		end
		workspace:BulkMoveTo(parts, transforms, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function HarborLife.start()
	local ferryRoute = require(game.ReplicatedStorage.GTM.Shared.FerryRoute)
	local city = workspace:WaitForChild("City")
	local ferry = buildFerry()
	local boats, rotors = {}, {}
	local pier, animate
	local function watch(obj)
		if not obj:IsA("Model") then
			return
		end
		if obj.Name == "Solana Pier" then
			pier, animate = obj, wheelMotion(obj)
		elseif obj.Name == "Turbine rotor" then
			rotors[obj] = obj:GetPivot()
		elseif obj.Name == "Moored lateen" then
			boats[obj] = obj:GetPivot()
		end
	end
	city.DescendantAdded:Connect(function(obj)
		if obj:IsA("Model") then
			task.defer(function()
				if obj.Parent then
					watch(obj)
				end
			end)
		end
	end)
	city.DescendantRemoving:Connect(function(obj)
		if obj == pier then
			pier, animate = nil, nil
		end
		rotors[obj], boats[obj] = nil, nil
	end)
	for _, obj in city:GetDescendants() do
		watch(obj)
	end
	local accumulated = 0
	RunService.Heartbeat:Connect(function(dt)
		accumulated += dt
		if accumulated < 0.05 then
			return
		end
		accumulated = 0
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local now, eye = workspace:GetServerTimeNow(), camera.CFrame.Position
		for rotor, rest in rotors do
			if (rest.Position - eye).Magnitude < 750 then
				rotor:PivotTo(rest * CFrame.Angles(0, 0, (now % 12) * math.pi / 6 + rest.Position.X % 6))
			end
		end
		if (eye - Vector3.new(345, 10, -90)).Magnitude > 850 then
			return
		end
		if animate then
			animate(now)
		end
		ferry:PivotTo(ferryRoute(now))
		for boat, rest in boats do
			local phase = now * 0.76 + rest.Position.X % 6
			boat:PivotTo(
				(rest + Vector3.new(0, 0.2 * math.sin(phase), 0))
					* CFrame.Angles(0.015 * math.sin(phase), 0, 0.034 * math.cos(phase))
			)
		end
	end)
end

return HarborLife
