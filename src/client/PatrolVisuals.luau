local RunService = game:GetService("RunService")

local PatrolVisuals = {}
local rgb = Color3.fromRGB
local navy = rgb(27, 50, 59)
local ivory = rgb(226, 216, 183)
local dark = rgb(31, 34, 34)
local trim = rgb(118, 132, 128)
local glass = rgb(50, 80, 85)
local gold = rgb(232, 159, 66)
local aqua = rgb(75, 205, 219)
local grey = Enum.Material.SmoothPlastic
local steel = Enum.Material.Metal
local neon = Enum.Material.Neon

local function cruiser(marker, parent)
	local model = Instance.new("Model")
	model.Name = "Vial " .. marker.Name
	local pivot = Instance.new("Part")
	pivot.Name = "Chassis"
	pivot.Size = Vector3.one
	pivot.Transparency = 1
	pivot.Anchored = true
	pivot.CanCollide = false
	pivot.CanQuery = false
	pivot.CanTouch = false
	pivot.CastShadow = false
	pivot.Parent = model
	model.PrimaryPart = pivot

	local function part(name, size, pose, color, material, shape)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = pose
		p.Color = color
		p.Material = material
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CastShadow = size.Magnitude > 4
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if shape then p.Shape = shape end
		p.Parent = model
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = pivot
		weld.Part1 = p
		weld.Parent = p
		return p
	end
	local function box(name, x, y, z, w, h, d, color, material)
		return part(name, Vector3.new(w, h, d), CFrame.new(x, y, z), color, material or grey)
	end
	local function slope(name, ax, ay, az, bx, by, bz, width, height, color, material)
		local a = Vector3.new(ax, ay, az)
		local b = Vector3.new(bx, by, bz)
		part(name, Vector3.new(width, height, (a-b).Magnitude), CFrame.lookAt((a+b)*0.5, b), color, material)
	end

	box("Sills", 0, 1.03, 0.12, 5.42, 0.49, 10.75, dark)
	box("Body", 0, 1.57, 0, 5.59, 0.90, 11.16, navy, steel)
	box("Bonnet", 0, 2.04, -3.72, 5.42, 0.28, 3.54, navy, steel)
	box("Boot", 0, 2.03, 4.18, 5.42, 0.24, 2.55, navy, steel)
	box("Cabin glass", 0, 2.72, 0.17, 4.99, 1.28, 3.1, glass)
	box("Roof", 0, 3.42, 0.17, 5.03, 0.20, 3.0, ivory)
	slope("Windshield", 0, 2.14, -2.84, 0, 3.38, -1.31, 4.86, 0.13, glass, Enum.Material.Glass)
	slope("Rear glass", 0, 3.38, 1.64, 0, 2.08, 3.19, 4.88, 0.13, glass, Enum.Material.Glass)
	box("Front bumper", 0, 1.19, -5.67, 5.65, 0.34, 0.29, dark)
	box("Rear bumper", 0, 1.19, 5.65, 5.65, 0.34, 0.28, dark)
	box("Grille", 0, 1.84, -5.61, 2.67, 0.36, 0.08, dark)
	box("Front trim", 0, 1.82, -5.67, 2.32, 0.07, 0.05, trim, steel)
	box("Light bar mount", 0, 3.59, 0.08, 3.76, 0.15, 0.70, dark)
	local lampA = box("Amber beacon", -0.93, 3.74, 0.08, 1.68, 0.25, 0.66, gold, neon)
	local lampB = box("Blue beacon", 0.93, 3.74, 0.08, 1.68, 0.25, 0.66, aqua, neon)

	for _, side in {-1, 1} do
		local door = box("Ivory doors", side * 2.80, 1.72, 0.14, 0.07, 0.77, 4.83, ivory)
		local face = Instance.new("SurfaceGui")
		face.Face = if side == -1 then Enum.NormalId.Left else Enum.NormalId.Right
		face.CanvasSize = Vector2.new(348, 66)
		face.LightInfluence = 0.5
		face.MaxDistance = 100
		face.Parent = door
		local insignia = Instance.new("TextLabel")
		insignia.Size = UDim2.fromScale(1, 1)
		insignia.Font = Enum.Font.GothamBlack
		insignia.TextScaled = true
		insignia.BackgroundTransparency = 1
		insignia.TextColor3 = navy
		insignia.Text = "LUMBRE  VIAL"
		insignia.Parent = face
		box("Belt stripe", side * 2.83, 2.03, 0.15, 0.06, 0.11, 5.01, gold)
		box("Window pillar", side * 2.515, 2.73, 0.21, 0.09, 1.25, 0.15, navy)
		box("Mirror", side * 2.89, 2.46, -1.64, 0.48, 0.25, 0.48, navy)
		slope("A pillar", side * 2.48, 2.1, -2.83, side * 2.44, 3.4, -1.3, 0.15, 0.18, ivory, grey)
		slope("C pillar", side * 2.43, 3.40, 1.66, side * 2.50, 2.1, 3.17, 0.28, 0.20, ivory, grey)
		box("Headlight", side * 2.05, 1.83, -5.61, 1.12, 0.30, 0.09, rgb(243, 219, 166), neon)
		box("Tail light", side * 2.11, 1.78, 5.61, 1.05, 0.31, 0.10, rgb(224, 76, 53), neon)
		for _, axle in {-3.45, 3.57} do
			part("Tire", Vector3.new(0.65, 1.96, 1.96), CFrame.new(side * 2.62, 0.99, axle), dark, Enum.Material.Rubber, Enum.PartType.Cylinder)
			part("Rim", Vector3.new(0.10, 1.13, 1.13), CFrame.new(side * 2.98, 0.99, axle), trim, steel, Enum.PartType.Cylinder)
			part("Hub", Vector3.new(0.10, 0.64, 0.64), CFrame.new(side * 3.04, 0.99, axle), navy, steel, Enum.PartType.Cylinder)
		end
	end
	model:PivotTo(marker.CFrame)
	model.Parent = parent
	return {model = model, pivot = pivot, amber = lampA, blue = lampB}
end

function PatrolVisuals.start()
	local scene = Instance.new("Folder")
	scene.Name = "LocalPatrolCruisers"
	scene.Parent = workspace
	local cars = {}
	local connections = {}
	local function listen(signal, callback)
		table.insert(connections, signal:Connect(callback))
	end
	local function add(marker)
		if marker:IsA("BasePart") and not cars[marker] then
			cars[marker] = cruiser(marker, scene)
		end
	end
	local function bind(folder)
		if folder.Name ~= "GTMPatrols" then return end
		listen(folder.ChildAdded, add)
		listen(folder.ChildRemoved, function(marker)
			local car = cars[marker]
			if car then
				car.model:Destroy()
				cars[marker] = nil
			end
		end)
		for _, marker in folder:GetChildren() do add(marker) end
	end
	listen(workspace.ChildAdded, bind)
	local folder = workspace:FindFirstChild("GTMPatrols")
	if folder then bind(folder) end

	local elapsed = 0
	listen(RunService.Heartbeat, function(dt)
		if not next(cars) then return end
		elapsed += dt
		if elapsed < 1/30 then return end
		local alpha = 1 - math.exp(-elapsed * 19)
		elapsed = 0
		local amberOn = math.floor(os.clock() * 3) % 2 == 0
		for marker, car in cars do
			car.pivot.CFrame = car.pivot.CFrame:Lerp(marker.CFrame, alpha)
			if car.amberOn ~= amberOn then
				car.amberOn = amberOn
				car.amber.Material = if amberOn then neon else grey
				car.blue.Material = if amberOn then grey else neon
			end
		end
	end)
	return function()
		for _, conn in connections do conn:Disconnect() end
		scene:Destroy()
	end
end

return PatrolVisuals
