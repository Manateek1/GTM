-- All vehicle bodies, cockpits, running gear, livery and navigation lights are native geometry.
local Art = {}
local v, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local ink, steel, silver = Color3.fromHex("222C34"), Color3.fromHex("53626B"), Color3.fromHex("B8C7C9")
local glass, cream, rubber = Color3.fromHex("456975"), Color3.fromHex("F2EBD9"), Color3.fromHex("25292C")
local amber, red, green = Color3.fromHex("FFBC57"), Color3.fromHex("F64C4D"), Color3.fromHex("4ED3A5")
local paints = {
	Pickup = "A76045",
	Muscle = "3B8894",
	Speedboat = "E36D47",
	Jetski = "C3D147",
	Yacht = "E2E5DB",
	Cutter = "678196",
	Helicopter = "D88F43",
}
local trims = {
	["Rocker trim"] = true,
	["Racing stripe"] = true,
	["Rub rail"] = true,
	["Nose bib"] = true,
	["Tail plane"] = true,
}

function Art.build(key, spec)
	local model = Instance.new("Model")
	local width, length = spec.width, spec.length
	local root = Instance.new("Part")
	root.Name, root.Size, root.Transparency =
		"Chassis", v(width * 0.86, if spec.mode == "road" then 1.1 else 1.48, length * 0.78), 1
	root.RootPriority, root.CanCollide, root.CanTouch, root.CanQuery = 127, true, false, true
	root.CustomPhysicalProperties = PhysicalProperties.new(0.50, 0.16, 0, 100, 100)
	root.Parent, model.PrimaryPart = model, root
	local paint = Color3.fromHex(paints[key])
	local function piece(name, size, frame, color, material, kind, base)
		local p = Instance.new(if kind == "wedge" then "WedgePart" else "Part")
		p.Name, p.Size, p.CFrame, p.Color, p.Material = name, size, frame, color, material or M.SmoothPlastic
		if kind == "oval" then
			p.Shape = Enum.PartType.Ball
		elseif kind == "round" then
			p.Shape = Enum.PartType.Cylinder
		end
		p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.CastShadow = math.max(size.X, size.Y, size.Z) > 0.65
		if color == paint or trims[name] then
			p:SetAttribute("PaintChannel", if trims[name] then "trim" else "coat")
			p:SetAttribute("FactoryColor", color)
		end
		p.Parent = model
		local joint = Instance.new("WeldConstraint")
		joint.Part0, joint.Part1, joint.Parent = base or root, p, p
		return p
	end
	local function rod(name, a, b, size, color)
		return piece(
			name,
			v((b - a).Magnitude, size, size),
			CFrame.lookAt((a + b) * 0.5, b) * rot(0, math.pi / 2, 0),
			color,
			M.Metal,
			"round"
		)
	end
	local function seat(name, x, y, z)
		local s = Instance.new("Seat")
		s.Name, s.Size, s.CFrame, s.Transparency = name, v(1.5, 0.24, 1.45), cf(x, y, z), 1
		s.CanCollide, s.CanTouch, s.CanQuery, s.Massless = false, false, false, true
		s.Parent = model
		local joint = Instance.new("WeldConstraint")
		joint.Part0, joint.Part1, joint.Parent = root, s, s
		return s
	end
	local function chaise(x, y, z)
		piece("Seat bolster", v(1.5, 0.35, 1.45), cf(x, y, z), ink, M.Leather, "oval")
		piece("Seat back", v(1.48, 1.35, 0.36), cf(x, y + 0.62, z + 0.57) * rot(-0.15, 0, 0), ink, M.Leather, "oval")
	end
	local function window(name, size, frame)
		local p = piece(name, size, frame, glass, M.Glass)
		p.Transparency = 0.42
		return p
	end
	local function sign(panel, name, face)
		local s = Instance.new("SurfaceGui")
		s.Face, s.SizingMode, s.PixelsPerStud, s.MaxDistance = face, Enum.SurfaceGuiSizingMode.PixelsPerStud, 48, 90
		local t = Instance.new("TextLabel")
		t.Text, t.TextScaled, t.Font, t.Size, t.BackgroundTransparency, t.TextColor3 =
			name, true, Enum.Font.GothamBlack, UDim2.fromScale(0.88, 0.68), 1, cream
		t.Position = UDim2.fromScale(0.06, 0.16)
		t.Parent, s.Parent = s, panel
	end
	local function motor(name, at)
		local p = Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Transparency = name, v(0.2, 0.2, 0.2), cf(at), 1
		p.Massless, p.CanCollide, p.CanQuery, p.CanTouch, p.Parent = true, false, false, false, model
		local m = Instance.new("Motor6D")
		m.Name, m.Part0, m.Part1, m.C0, m.Parent = name, root, p, cf(at), root
		return p
	end
	if spec.mode == "road" then
		local truck = key == "Pickup"
		local r = if truck then 1.43 else 1.11
		local wz = length * 0.32
		local cab = if truck then -1.6 else 0.32
		piece("Lower body", v(width * 0.94, 1.38, length * 0.92), cf(0, 0.48, 0), paint, M.SmoothPlastic)
		piece("Hood", v(width * 0.90, 0.65, length * 0.30), cf(0, 1.34, -length * 0.32), paint, M.Metal)
		for _, side in { -1, 1 } do
			local x = side * width * 0.50
			for _, z in { -wz, wz } do
				local target = v(x, 0, z)
				local p = motor((if z < 0 then "Front" else "Rear") .. (if side < 0 then "Left" else "Right"), target)
				piece("Sidewall", v(0.85, 2 * r, 2 * r), cf(target), rubber, M.SmoothPlastic, "round", p)
				piece("Alloy rim", v(0.09, r * 1.40, r * 1.40), cf(x + side * 0.44, 0, z), silver, M.Metal, "round", p)
				piece("Wheel recess", v(0.10, r * 1.18, r * 1.18), cf(x + side * 0.49, 0, z), ink, M.Metal, "round", p)
				for i = 0, 4 do
					piece(
						"Wheel spoke",
						v(0.12, 0.14, r * 0.93),
						cf(x + side * 0.56, 0, z) * rot(i * math.pi / 5, 0, 0),
						silver,
						M.Metal,
						nil,
						p
					)
				end
				local skid = piece(
					"Road contact",
					v(1.9, 1.9, 1.9),
					cf(x - side * 0.33, 0.95 - spec.height, z),
					ink,
					M.Metal,
					"oval"
				)
				skid.Transparency, skid.CanCollide, skid.CustomPhysicalProperties =
					1, true, PhysicalProperties.new(1, 0.03, 0, 100, 100)
			end
			piece(
				"Rocker trim",
				v(0.13, 0.18, length * 0.76),
				cf(x - side * 0.08, 0.10, 0),
				if truck then steel else cream,
				M.Metal
			)
			piece("Mirror body", v(0.53, 0.33, 0.62), cf(x + side * 0.30, 2.04, cab - 1.25), ink, M.Metal, "oval")
			for _, dz in { -1.38, 1.54 } do
				rod(
					"Cab pillar",
					v(side * width * 0.44, 1.42, cab + dz),
					v(side * width * 0.37, if truck then 3.51 else 3.04, cab + dz * 0.79),
					0.18,
					paint
				)
			end
			piece("Door handle", v(0.13, 0.15, 0.55), cf(x - side * 0.10, 1.16, cab + 0.48), silver, M.Metal)
			piece(
				"Headlamp",
				v(width * 0.23, 0.38, 0.18),
				cf(side * width * 0.31, 1.00, -length * 0.466),
				cream,
				M.Neon
			)
			piece("Tail lamp", v(width * 0.19, 0.36, 0.14), cf(side * width * 0.33, 0.88, length * 0.466), red, M.Neon)
			chaise(side * 1.18, 1.00, cab)
		end
		piece("Body roof", v(width * 0.80, 0.22, 3.12), cf(0, if truck then 3.55 else 3.10, cab), paint, M.Metal)
		window(
			"Laminated windshield",
			v(width * 0.79, if truck then 1.82 else 1.44, 0.12),
			cf(0, if truck then 2.52 else 2.28, cab - 1.32) * rot(0.25, 0, 0)
		)
		window(
			"Rear glass",
			v(width * 0.75, if truck then 1.46 else 1.24, 0.12),
			cf(0, 2.30, cab + 1.34) * rot(-0.27, 0, 0)
		)
		piece("Front grille", v(width * 0.46, 0.60, 0.17), cf(0, 0.89, -length * 0.468), ink)
		for i = 1, 3 do
			piece("Grille slat", v(width * 0.43, 0.055, 0.18), cf(0, 0.62 + i * 0.13, -length * 0.472), silver, M.Metal)
		end
		piece("Rear bumper", v(width, 0.36, 0.39), cf(0, -0.03, length * 0.46), steel, M.Metal)
		if truck then
			piece("Bed liner", v(width * 0.82, 0.12, 4.94), cf(0, 1.23, 3.05), ink)
			for _, side in { -1, 1 } do
				piece("Bed rail", v(0.43, 0.83, 5), cf(side * width * 0.43, 1.58, 3.0), paint, M.Metal)
			end
			local tail = piece("Tailgate", v(width * 0.88, 0.76, 0.31), cf(0, 1.54, 5.48), paint)
			sign(tail, "M E S A", Enum.NormalId.Back)
			for _, side in { -1, 1 } do
				rod("Roll bar", v(side * 2.22, 1.94, 2.6), v(side * 2.22, 3.0, 0.96), 0.19, steel)
				piece("Trail lamp", v(0.51, 0.51, 0.25), cf(side * 1.65, 3.84, cab), amber, M.Neon, "oval")
			end
		else
			for _, side in { -1, 1 } do
				piece("Racing stripe", v(0.47, 0.045, length * 0.28), cf(side * 0.41, 1.685, -length * 0.32), cream)
				piece("Downforce mount", v(0.15, 0.56, 0.30), cf(side * 1.78, 1.24, 5.16), ink)
			end
			piece("Rear spoiler", v(5.52, 0.16, 0.74), cf(0, 1.58, 5.20) * rot(-0.12, 0, 0), ink)
		end
		seat("Saddle", -1.18, 1.12, cab)
		seat("Passenger1", 1.18, 1.12, cab)
	elseif spec.mode == "water" then
		local jet = key == "Jetski"
		local cabin = key == "Yacht" or key == "Cutter"
		piece(
			"Keel",
			v(width * 0.82, 1.32, length * 0.76),
			cf(0, -0.17, 0.44),
			if key == "Yacht" then ink else paint,
			M.SmoothPlastic,
			"oval"
		)
		piece(
			"Main deck",
			v(width * 0.93, 0.52, length * 0.77),
			cf(0, 0.34, length * 0.035),
			if cabin then cream else paint
		)
		for _, side in { -1, 1 } do
			local shell = piece(
				"Sheer line",
				v(width * 0.18, 0.89, length * 0.79),
				cf(side * width * 0.43, 0.28, length * 0.03) * rot(0, 0, -side * 0.15),
				paint,
				M.SmoothPlastic,
				"oval"
			)
			if cabin then
				sign(
					shell,
					if key == "Cutter" then "HARBOR • 07" else "MIRADOR",
					if side > 0 then Enum.NormalId.Right else Enum.NormalId.Left
				)
			end
			piece(
				"Bow cheek",
				v(width * 0.30, 0.82, length * 0.38),
				cf(side * width * 0.24, 0.31, -length * 0.34) * rot(0, -side * 0.23, 0),
				paint,
				M.SmoothPlastic,
				"oval"
			)
			piece("Rub rail", v(0.14, 0.20, length * 0.67), cf(side * width * 0.47, 0.59, length * 0.05), ink)
			piece(
				"Navigation lamp",
				v(0.22, 0.19, 0.28),
				cf(side * width * 0.43, 0.85, -length * 0.24),
				if side < 0 then red else green,
				M.Neon
			)
		end
		piece(
			"Bow tip",
			v(width * 0.56, 0.64, length * 0.32),
			cf(0, 0.41, -length * 0.39),
			paint,
			M.SmoothPlastic,
			"oval"
		)
		if jet then
			piece("Engine shroud", v(2.18, 1.13, 2.72), cf(0, 0.89, -1.16), paint, M.SmoothPlastic, "oval")
			piece("Tandem saddle", v(1.39, 0.53, 3), cf(0, 1.0, 0.72), ink, M.Leather, "oval")
			rod("Handlebar", v(-1.13, 1.74, -1.12), v(1.13, 1.74, -1.12), 0.17, steel)
			seat("Saddle", 0, 1.27, 0.13)
			seat("Passenger1", 0, 1.29, 1.46)
		else
			local cabZ = if cabin then -length * 0.05 else 0
			local dx = width * 0.20
			piece(
				"Teak cockpit",
				v(width * 0.79, 0.09, length * 0.60),
				cf(0, 0.65, length * 0.08),
				Color3.fromHex("AA855E"),
				M.WoodPlanks
			)
			for _, side in { -1, 1 } do
				for _, k in { -0.35, -0.15, 0.06, 0.27 } do
					rod(
						"Rail post",
						v(side * width * 0.43, 0.65, length * k),
						v(side * width * 0.43, 1.93, length * k),
						0.085,
						silver
					)
				end
				rod(
					"Guard rail",
					v(side * width * 0.43, 1.92, -length * 0.35),
					v(side * width * 0.43, 1.92, length * 0.27),
					0.10,
					silver
				)
			end
			local dash = piece("Helm pod", v(width * 0.65, 0.73, 1.0), cf(0, 1.53, cabZ - 1.34), ink)
			sign(dash, if cabin then "06 / NAV" else "MARLIN", Enum.NormalId.Back)
			window(
				"Pilot windscreen",
				v(width * 0.73, if cabin then 1.76 else 0.88, 0.16),
				cf(0, if cabin then 2.84 else 2.28, cabZ - 1.62) * rot(0.26, 0, 0)
			)
			if cabin then
				local h = if key == "Yacht" then 4.55 else 4.14
				for _, s in { -1, 1 } do
					for _, z in { cabZ - 1.65, cabZ + 2.51 } do
						rod("Cabin stanchion", v(s * width * 0.32, 0.83, z), v(s * width * 0.31, h, z), 0.22, cream)
					end
					window("Quarter glass", v(0.14, 1.31, 3.74), cf(s * width * 0.32, 3.03, cabZ + 0.44))
				end
				piece("Bridge roof", v(width * 0.77, 0.32, 5.52), cf(0, h, cabZ + 0.45), cream)
				rod("Signal mast", v(0, h, cabZ + 1), v(0, h + 2.32, cabZ + 1.3), 0.15, silver)
				piece("Radar bar", v(2.84, 0.27, 0.35), cf(0, h + 1.87, cabZ + 1.29), cream)
				piece(
					"Anchor locker",
					v(width * 0.63, 0.42, length * 0.16),
					cf(0, 0.94, -length * 0.26),
					cream,
					M.SmoothPlastic,
					"oval"
				)
			end
			chaise(-dx, 1.05, cabZ)
			seat("Saddle", -dx, 1.22, cabZ)
			for i = 1, spec.passengers do
				local x = if i % 2 == 1 then dx else -dx
				local z = cabZ + math.floor(i / 2) * 2.69
				chaise(x, 1.05, z)
				seat("Passenger" .. i, x, 1.22, z)
			end
		end
	else
		piece("Fuselage", v(4.88, 3.66, 7.65), cf(0, 0.33, 0.10), paint, M.Metal, "oval")
		local bubble = piece("Canopy", v(4.28, 3.09, 4.20), cf(0, 0.64, -2.16), glass, M.Glass, "oval")
		bubble.Transparency = 0.52
		piece("Nose bib", v(3.64, 0.83, 3.15), cf(0, -0.49, -2.73), ink, M.SmoothPlastic, "oval")
		piece("Tail boom", v(0.92, 1.01, 6.80), cf(0, 0.71, 5.26) * rot(-0.11, 0, 0), paint, M.Metal, "oval")
		piece("Vertical fin", v(0.33, 2.26, 1.59), cf(0, 1.52, 8.24) * rot(-0.16, 0, 0), paint, M.Metal, "wedge")
		piece("Tail plane", v(3.42, 0.16, 0.79), cf(0, 1.01, 6.81), ink)
		for _, side in { -1, 1 } do
			for _, z in { -1.7, 1.88 } do
				rod("Landing strut", v(side * 1.44, -0.46, z), v(side * 2.15, -1.87, z + 0.1), 0.19, steel)
			end
			rod("Landing skid", v(side * 2.15, -1.87, -3.1), v(side * 2.15, -1.87, 3.1), 0.25, steel)
			rod("Skid toe", v(side * 2.15, -1.87, -3.1), v(side * 2.15, -1.48, -3.78), 0.24, steel)
			rod("Door frame", v(side * 2.14, -0.50, -1.64), v(side * 2.01, 1.62, -1.04), 0.13, ink)
		end
		local rotor = motor("MainRotor", v(0, 2.85, 0.28))
		for i = 0, 3 do
			piece(
				"Rotor blade",
				v(0.48, 0.09, 5.2),
				cf(0, 2.85, 0.28) * rot(0, i * math.pi / 2, 0) * cf(0, 0, 2.65),
				ink,
				M.Metal,
				nil,
				rotor
			)
		end
		rod("Rotor mast", v(0, 1.72, 0.28), v(0, 2.85, 0.28), 0.26, silver)
		local tail = motor("TailRotor", v(0.34, 1.65, 8.05))
		for i = 0, 2 do
			piece(
				"Tail blade",
				v(0.10, 0.20, 1.04),
				cf(0.34, 1.65, 8.05) * rot(i * math.pi * 2 / 3, 0, 0) * cf(0, 0, 0.56),
				ink,
				M.Metal,
				nil,
				tail
			)
		end
		seat("Saddle", -0.93, 0.32, -1.40)
		seat("Passenger1", 0.93, 0.32, -1.40)
		seat("Passenger2", 0, 0.32, 1.15)
	end
	return model
end
return Art
