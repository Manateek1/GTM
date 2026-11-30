local Art = {}
local rgb = Color3.fromRGB
local cream, ink, coral, aqua, gold =
	rgb(239, 225, 191), rgb(29, 48, 56), rgb(247, 103, 72), rgb(84, 213, 207), rgb(243, 184, 76)
local rubber, glass, steel = rgb(35, 37, 38), rgb(58, 93, 107), rgb(146, 159, 157)
local smooth, metal, neon = Enum.Material.SmoothPlastic, Enum.Material.Metal, Enum.Material.Neon

local function builder(kind, name)
	local model = Instance.new("Model")
	model.Name = name
	model:SetAttribute("UnitKind", kind)
	local root = Instance.new("Part")
	root.Name = "Tracker"
	root.Size = Vector3.one
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = false
	root.Transparency = 1
	root.Parent = model
	model.PrimaryPart = root
	local function part(name, w, h, d, x, y, z, color, material, shape, rotation)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = Vector3.new(w, h, d)
		p.CFrame = CFrame.new(x, y, z) * (rotation or CFrame.identity)
		p.Color = color
		p.Material = material or smooth
		p.Massless = true
		p.CanCollide = false
		p.CanTouch = false
		p.CastShadow = w + h + d > 5
		if shape then
			p.Shape = shape
		end
		p.Parent = model
		if name == "RotorA" or name == "RotorB" then
			local motor = Instance.new("Motor6D")
			motor.Name = "Rotor"
			motor.C0 = p.CFrame
			motor.Part0 = root
			motor.Part1 = p
			motor.Parent = p
		else
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = root
			weld.Part1 = p
			weld.Parent = p
		end
		return p
	end
	return model, part
end

local function doorText(part, text, color, side)
	local face = Instance.new("SurfaceGui")
	face.Face = if side < 0 then Enum.NormalId.Left else Enum.NormalId.Right
	face.CanvasSize = Vector2.new(340, 86)
	face.MaxDistance = 115
	face.LightInfluence = 0.5
	face.Parent = part
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.TextColor3 = color
	t.Text = text
	t.Parent = face
end

local function humanoid(kind, part, variant)
	local rival = kind == "rival"
	local vest = if rival
		then ({ coral, aqua, gold })[variant % 3 + 1]
		elseif kind == "swat" then rgb(55, 72, 82)
		else cream
	local skin = ({ rgb(142, 93, 64), rgb(190, 139, 98), rgb(213, 165, 121) })[variant % 3 + 1]
	part("Left boot", 0.72, 1.55, 0.86, -0.47, 0.8, 0, ink)
	part("Right boot", 0.72, 1.54, 0.86, 0.47, 0.8, 0.15, ink)
	part("Vest", 1.95, 1.68, 1.12, 0, 2.32, 0, vest)
	part("Shoulders", 2.12, 0.45, 1.15, 0, 2.98, 0, vest)
	part("Tag target", 0.88, 0.58, 0.12, 0, 2.58, -0.59, if rival then cream else gold, neon)
	part("Belt", 1.95, 0.18, 1.15, 0, 1.63, 0, ink)
	part("Head", 1.16, 1.23, 1.13, 0, 3.85, 0, skin, smooth, Enum.PartType.Ball)
	part("Cap", 1.25, 0.54, 1.2, 0, 4.35, 0, if rival then vest else ink, smooth, Enum.PartType.Ball)
	part("Brim", 1.03, 0.11, 0.54, 0, 4.2, -0.54, ink)
	part("Visor", 0.90, 0.22, 0.10, 0, 3.95, -0.51, ink)
	for _, s in { -1, 1 } do
		part("Sleeve", 0.58, 0.64, 0.65, s * 1.17, 2.72, -0.16, vest)
		part("Arm", 0.52, 0.72, 0.52, s * 1.18, 2.12, -0.38, skin)
	end
	if rival then
		part("Paint canister", 0.52, 0.67, 1.1, 1.16, 1.95, -0.9, aqua, metal)
	else
		part("Radio", 0.34, 0.45, 0.19, -0.64, 2.88, -0.63, ink)
	end
end

local function patrolCar(kind, part)
	local van = kind == "response"
	local width = if van then 7 else 5.9
	local length = if van then 14.6 else 12
	local roof = if van then 5.7 else 3.7
	part("Floor", width - 0.28, 0.58, length, 0, 1.18, 0, ink, metal)
	part("Body", width, 1.18, length, 0, 1.97, 0, if van then ink else cream, metal)
	if van then
		part("Response box", width - 0.17, 3.15, 8.0, 0, 4.09, 2.56, rgb(53, 74, 79), metal)
		part("Cab", width - 0.42, 2.16, 3.25, 0, 3.58, -2.91, glass)
		part("Cab visor", width - 0.25, 0.25, 3.4, 0, 4.75, -2.93, ink)
		part("Bonnet", width - 0.21, 0.36, 2.86, 0, 2.64, -5.64, ink)
	else
		part("Glasshouse", width - 0.76, 1.38, 5.25, 0, 2.94, 0.27, glass)
		part("Roof", width - 0.95, 0.23, 3.54, 0, 3.7, 0.47, ink)
		part("Bonnet", width - 0.26, 0.22, 4.1, 0, 2.64, -3.63, ink, metal)
	end
	part("Light bridge", 3.8, 0.17, 0.72, 0, roof + 0.16, 0, ink)
	part("BeaconAmber", 1.68, 0.27, 0.69, -0.90, roof + 0.35, 0, gold, neon)
	part("BeaconAqua", 1.68, 0.27, 0.69, 0.90, roof + 0.35, 0, aqua, neon)
	for _, s in { -1, 1 } do
		local marked = part(
			"Livery",
			0.09,
			if van then 1.3 else 0.76,
			4.8,
			s * (width / 2 + 0.015),
			if van then 3.72 else 2.12,
			1.1,
			if van then cream else ink
		)
		doorText(marked, if van then "GULF  •  SRT" else "GULF  PATROL", if van then ink else cream, s)
		part("Lamp", 1.22, 0.38, 0.12, s * (width / 2 - 1), 2.1, -length / 2 - 0.04, cream, neon)
		part("Tail", 0.96, 0.30, 0.12, s * (width / 2 - 0.68), 2.1, length / 2 + 0.04, coral, neon)
		for _, z in { -length * 0.31, length * 0.31 } do
			part(
				"Tire",
				0.68,
				2.34,
				2.34,
				s * (width / 2 - 0.07),
				1.18,
				z,
				rubber,
				Enum.Material.Rubber,
				Enum.PartType.Cylinder
			)
			part("Rim", 0.10, 1.19, 1.19, s * (width / 2 + 0.3), 1.18, z, steel, metal, Enum.PartType.Cylinder)
		end
	end
end

local function rescueBoat(part)
	part("Keel", 5.7, 1.45, 17, 0, 0.52, 0, ink)
	part("Hull", 6.8, 1.2, 15.1, 0, 1.4, 0.65, cream)
	part("Bow", 4.8, 1.2, 4.2, 0, 1.45, -7.05, cream)
	part("Bow tip", 2.8, 1.12, 2.9, 0, 1.41, -8.9, cream)
	part("Wheelhouse", 4.27, 2.43, 5.14, 0, 3.08, 0.37, glass)
	part("Roof", 4.82, 0.27, 5.46, 0, 4.43, 0.37, cream)
	part("Mast", 0.22, 2.9, 0.25, -0.42, 5.83, 0.66, ink)
	part("BeaconAqua", 0.91, 0.43, 0.78, 0, 4.78, -1.45, aqua, neon)
	for _, s in { -1, 1 } do
		local stripe = part("Hull stripe", 0.096, 0.65, 11.8, s * 3.41, 1.52, 0.8, coral)
		doorText(stripe, "COAST  •  07", cream, s)
	end
	part("Outboard", 2.1, 2.41, 1.4, 0, 1.94, 8.87, ink)
end

local function helicopter(part)
	part("Cabin", 5.1, 3.8, 7.7, 0, 2.9, 0, cream, metal, Enum.PartType.Ball)
	part("Cockpit", 4.68, 3.19, 5.7, 0, 3.03, -2.27, glass, smooth, Enum.PartType.Ball)
	part("Engine", 2.7, 1.4, 4.6, 0, 4.48, 1.37, ink, metal)
	part("Tail boom", 1.15, 1.02, 8.4, 0, 3.4, 6.24, cream)
	part("Tailplane", 4.8, 0.18, 1.1, 0, 3.64, 8.94, coral, metal)
	part("Fin", 0.24, 2.6, 1.42, 0, 4.54, 9.79, coral)
	part("Mast", 0.28, 1.1, 0.32, 0, 5.42, 0.29, steel, metal)
	part("RotorA", 17, 0.11, 0.42, 0, 6.05, 0.29, ink, metal)
	part("RotorB", 0.42, 0.11, 17, 0, 6.05, 0.29, ink, metal)
	part("BeaconAqua", 0.62, 0.27, 0.38, 0, 4.89, 1.97, aqua, neon)
	for _, s in { -1, 1 } do
		part("Skid", 0.22, 0.21, 7.1, s * 2.33, 0.35, 0.11, ink)
		for _, z in { -1.63, 2.08 } do
			part("Strut", 0.20, 1.21, 0.24, s * 2.18, 1.02, z, steel)
		end
	end
	local light = part("Searchlight", 0.85, 0.66, 0.85, 0.74, 1.02, -1.45, cream, neon)
	local beam = Instance.new("SpotLight")
	beam.Face = Enum.NormalId.Bottom
	beam.Range = 54
	beam.Angle = 44
	beam.Brightness = 2.3
	beam.Color = cream
	beam.Shadows = false
	beam.Parent = light
end
function Art.new(kind, name, position, variant)
	local model, part = builder(kind, name)
	if kind == "cruiser" or kind == "response" then
		patrolCar(kind, part)
	elseif kind == "marine" then
		rescueBoat(part)
	elseif kind == "heli" then
		helicopter(part)
	else
		humanoid(kind, part, variant or 1)
	end
	model:PivotTo(CFrame.new(position))
	return model
end
return Art
