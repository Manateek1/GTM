-- Designed in local bike coordinates: +Y up, -Z toward the front wheel, ground at Y=0.
-- Visual parts are massless. Only the two rounded chassis skids touch the street.
local BikeArt = {}
local v = Vector3.new
local cf = CFrame.new
local M = Enum.Material
local black = Color3.fromRGB(23, 26, 30)
local rubber = Color3.fromRGB(34, 36, 40)
local alloy = Color3.fromRGB(156, 165, 166)
local steel = Color3.fromRGB(75, 82, 87)
local gold = Color3.fromRGB(207, 157, 78)
local ivory = Color3.fromRGB(244, 223, 183)
local red = Color3.fromRGB(255, 54, 34)

local function part(parent, name, size, frame, color, material, class)
	local p = Instance.new(class or "Part")
	p.Name, p.Size, p.CFrame = name, size, frame
	p.Color, p.Material = color, material
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Massless, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.CastShadow = math.max(size.X, size.Y, size.Z) > 0.48
	p.Parent = parent
	return p
end

local function weld(root, child)
	local joint = Instance.new("WeldConstraint")
	joint.Part0, joint.Part1, joint.Parent = root, child, child
end

local function pivot(parent, name, at)
	local p = part(parent, name, v(0.2, 0.2, 0.2), cf(at), black, M.SmoothPlastic)
	p.Transparency = 1
	return p
end

local function motor(parent, child, name)
	local joint = Instance.new("Motor6D")
	joint.Name, joint.C0 = name, parent.CFrame:ToObjectSpace(child.CFrame)
	joint.Part0, joint.Part1, joint.Parent = parent, child, parent
	return joint
end

local function shapes(model, pivotPart)
	local function block(name, size, frame, color, material, class)
		local p = part(model, name, size, frame, color, material or M.Metal, class)
		weld(pivotPart, p)
		return p
	end
	local function oval(name, size, frame, color, material)
		local p = block(name, size, frame, color, material)
		p.Shape = Enum.PartType.Ball
		return p
	end
	local function disk(name, size, frame, color, material)
		local p = block(name, size, frame, color, material)
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	local function tube(name, a, b, d, color, material)
		local delta = b - a
		local frame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0)
		return disk(name, v(delta.Magnitude, d, d), frame, color, material)
	end
	return block, oval, disk, tube
end

local function wheel(model, body, z, front, cafe)
	local y, outer = 1.12, 1.12
	local hub = pivot(model, if front then "Front axle" else "Rear axle", v(0, y, z))
	motor(body, hub, if front then "FrontWheel" else "RearWheel")
	local block, _, disk, tube = shapes(model, hub)
	local length = if front then 0.45 else 0.63
	local inner = 0.78
	-- Open negative space between spokes. The tyre rotates around a real axle.
	local function ring(name, radius, radial, width, segments, color, material)
		local step = math.pi * 2 / segments
		for i = 1, segments do
			local angle = step * i
			local frame = cf(0, y, z) * CFrame.Angles(angle, 0, 0) * cf(0, radius, 0)
			block(name, v(width, radial, math.tan(step / 2) * (radius + radial / 2) * 2 + 0.012), frame, color, material)
		end
	end
	ring("Tyre tread", (outer + inner) / 2, outer - inner, length, 16, rubber, M.SmoothPlastic)
	ring("Machined bead", inner + 0.015, 0.12, length + 0.035, 16, if cafe then gold else alloy, M.Metal)
	disk("Axle barrel", v(length + 0.16, 0.42, 0.42), cf(0, y, z), steel)
	for i = 0, (if cafe then 7 else 4) do
		local angle = i * math.pi * 2 / (if cafe then 8 else 5)
		local function point(r, a)
			return v(0, y + r * math.cos(a), z + r * math.sin(a))
		end
		tube("Cast spoke", point(0.12, angle), point(inner, angle + 0.25), if cafe then 0.072 else 0.12, steel)
	end
	disk("Brake rotor", v(0.075, 1.0, 1.0), cf(length / 2 + 0.06, y, z), alloy)
	if front then
		for i = 1, 8 do
			local a = i * math.pi / 4
			disk("Rotor drilling", v(0.02, 0.077, 0.077), cf(length / 2 + 0.099, y + 0.40 * math.cos(a), z + 0.40 * math.sin(a)), black)
		end
	end
	disk("Rotor spider", v(0.09, 0.53, 0.53), cf(length / 2 + 0.085, y, z), black)
	disk("Axle cap", v(0.08, 0.20, 0.20), cf(length / 2 + 0.135, y, z), gold)
end

local function badge(panel, face, words, ink, small)
	local gui = Instance.new("SurfaceGui")
	gui.Name, gui.Face = "Livery", face
	gui.SizingMode, gui.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 80
	gui.MaxDistance, gui.LightInfluence = 62, 0.35
	local label = Instance.new("TextLabel")
	label.Size, label.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	if small then
		label.Size, label.Position = UDim2.fromScale(0.68, 0.40), UDim2.fromScale(0.16, 0.52)
	end
	label.Text, label.TextColor3 = words, ink
	label.TextScaled, label.Font = true, Enum.Font.GothamBlack
	label.Parent, gui.Parent = gui, panel
end

function BikeArt.build(key)
	local cafe = key == "Brasa"
	local paint = if cafe then Color3.fromRGB(48, 164, 147) else Color3.fromRGB(241, 76, 40)
	local model = Instance.new("Model")
	local chassis = part(model, "Chassis", v(1.3, 0.78, 4), cf(0, 1.12, 0), black, M.Metal)
	chassis.RootPriority, chassis.Massless, chassis.Transparency = 127, false, 1
	chassis.CustomPhysicalProperties = PhysicalProperties.new(3.4, 0.05, 0, 90, 0)
	model.PrimaryPart = chassis
	local body = pivot(model, "Coachwork", v(0, 0, 0))
	motor(chassis, body, "Bank")
	local block, oval, disk, tube = shapes(model, body)
	local frontZ, rearZ = if cafe then -2.30 else -2.20, 2.12
	for _, z in {frontZ, rearZ} do
		local skid = part(model, "Road contact", v(1.62, 1.62, 1.62), cf(0, 0.81, z), black, M.SmoothPlastic)
		skid.Shape, skid.Transparency = Enum.PartType.Ball, 1
		skid.CanCollide = true
		skid.CustomPhysicalProperties = PhysicalProperties.new(1, 0.04, 0, 100, 100)
		weld(chassis, skid)
		wheel(model, body, z, z == frontZ, cafe)
	end
	for _, side in {-1, 1} do
		local x = side * 0.51
		tube("Pressed swingarm", v(x, 1.12, rearZ), v(x, 1.43, 0.35), 0.20, steel)
		tube("Trellis backbone", v(x, 2.80, -1.58), v(x, 1.45, 0.48), 0.15, if cafe then black else paint)
		tube("Trellis return", v(x, 1.45, 0.48), v(x, 2.46, 1.48), 0.14, if cafe then black else paint)
		tube("Fork lower", v(x, 1.12, frontZ), v(x, 1.97, frontZ + 0.24), 0.18, alloy)
		tube("Fork slider", v(x, 1.88, frontZ + 0.22), v(x, 3.14, frontZ + 0.59), 0.23, gold)
		tube("Rear damper", v(x, 1.36, 1.68), v(x, 2.45, 0.92), 0.14, alloy)
		for i = 1, 4 do
			local p = v(x, 1.53 + i * 0.145, 1.57 - i * 0.10)
			oval("Damper coil", v(0.23, 0.10, 0.23), cf(p), if cafe then black else gold)
		end
		tube("Header", v(x * 0.61, 1.74, -0.72), v(x * 0.61, 0.77, -0.93), 0.14, gold)
		tube("Collector", v(x * 0.61, 0.77, -0.93), v(x, 0.76, 0.73), 0.14, gold)
		tube("Foot peg", v(x, 1.41, 0.47), v(side * 0.93, 1.41, 0.47), 0.13, rubber)
		tube("Clip-on", v(x, 3.04, -1.55), v(side * 1.02, 3.10, -1.28), 0.14, steel)
		tube("Grip", v(side * 0.79, 3.08, -1.40), v(side * 1.07, 3.10, -1.24), 0.17, rubber)
		tube("Mirror stalk", v(side * 0.93, 3.12, -1.42), v(side * 1.18, 3.43, -1.49), 0.056, steel)
		oval("Mirror", v(0.33, 0.21, 0.12), cf(side * 1.20, 3.46, -1.49), black)
		oval("Mirror glass", v(0.27, 0.15, 0.07), cf(side * 1.20, 3.46, -1.42), alloy)
	end
	oval("Crankcase", v(1.28, 1.13, 1.55), cf(0, 1.54, -0.05), steel)
	disk("Clutch housing", v(1.36, 0.69, 0.69), cf(0, 1.48, 0.22), black)
	disk("Engine medallion", v(1.4, 0.34, 0.34), cf(0, 1.48, 0.22), gold)
	for i = 1, 4 do
		block("Cooling fin", v(1.16, 0.065, 0.65), cf(0, 1.65 + i * 0.13, -0.44) * CFrame.Angles(-0.22, 0, 0), alloy)
	end
	oval("Fuel tank", v(1.49, 0.96, 1.90), cf(0, 2.65, -0.57) * CFrame.Angles(0.09, 0, 0), paint, M.SmoothPlastic)
	disk("Fuel cap", v(0.07, 0.32, 0.32), cf(0, 3.13, -0.63) * CFrame.Angles(0, 0, math.pi / 2), alloy)
	oval("Stitched saddle", v(1.12, 0.32, if cafe then 1.98 else 1.48), cf(0, 2.64, 0.85), if cafe then Color3.fromRGB(100, 65, 47) else rubber, M.Leather)
	if cafe then
		for i = 1, 6 do
			block("Saddle rib", v(0.88, 0.042, 0.055), cf(0, 2.78, 0.32 + i * 0.19), Color3.fromRGB(124, 82, 58), M.Leather)
		end
		oval("Tail cowl", v(1.08, 0.55, 1.10), cf(0, 2.51, 1.87), paint, M.SmoothPlastic)
		oval("Headlamp shell", v(0.91, 0.91, 0.52), cf(0, 2.75, -2.20), alloy)
		oval("Round headlamp", v(0.77, 0.77, 0.15), cf(0, 2.75, -2.45), ivory, M.Neon)
		for _, sign in {-1, 1} do
			local p = disk("Number board", v(0.11, 0.78, 0.78), cf(sign * 0.60, 2.10, 0.83), ivory, M.SmoothPlastic)
			badge(p, if sign > 0 then Enum.NormalId.Right else Enum.NormalId.Left, "65", black)
		end
	else
		for _, sign in {-1, 1} do
			local frame = cf(sign * 0.58, 2.17, -1.01) * CFrame.Angles(0.03, sign * -0.09, sign * -0.10)
			local p = block("Side fairing", v(0.30, 0.95, 1.80), frame, paint, M.SmoothPlastic, "WedgePart")
			badge(p, if sign > 0 then Enum.NormalId.Right else Enum.NormalId.Left, "R / 07", ivory, true)
			block("Fairing blade", v(0.18, 0.22, 1.30), cf(sign * 0.75, 1.86, -0.94) * CFrame.Angles(-0.17, 0, 0), ivory, M.SmoothPlastic)
			oval("Ram air duct", v(0.26, 0.35, 0.96), cf(sign * 0.53, 2.65, -1.78) * CFrame.Angles(0.21, sign * 0.09, 0), black)
			oval("Upper fairing", v(0.36, 0.25, 1.08), cf(sign * 0.54, 2.91, -1.74) * CFrame.Angles(0.18, sign * -0.18, 0), paint, M.SmoothPlastic)
			oval("LED running light", v(0.49, 0.095, 0.12), cf(sign * 0.35, 2.83, -2.60) * CFrame.Angles(0, sign * 0.18, sign * -0.19), ivory, M.Neon)
		end
		oval("Nose fairing", v(1.40, 0.73, 0.90), cf(0, 2.92, -2.16), paint, M.SmoothPlastic)
		local screen = oval("Smoked screen", v(1.06, 0.63, 0.27), cf(0, 3.25, -2.06) * CFrame.Angles(0.72, 0, 0), Color3.fromRGB(55, 67, 76), M.SmoothPlastic)
		screen.Transparency = 0.26
		oval("Raised tail", v(1.06, 0.45, 1.48), cf(0, 2.76, 1.78) * CFrame.Angles(-0.14, 0, 0), paint, M.SmoothPlastic)
		oval("Belly pan", v(1.29, 0.42, 1.68), cf(0, 0.91, -0.04), black, M.SmoothPlastic)
	end
	oval("Front mudguard", v(0.70, 0.28, 1.55), cf(0, 2.24, frontZ), if cafe then alloy else paint, M.SmoothPlastic)
	for _, sign in {-1, 1} do
		block("Mudguard stay", v(0.08, 0.52, 0.19), cf(sign * 0.36, 2.02, frontZ + 0.11) * CFrame.Angles(0.25, 0, 0), steel)
	end
	tube("Silencer", v(0.72, 1.05, 0.62), v(0.86, 1.49, 2.32), if cafe then 0.30 else 0.38, if cafe then alloy else steel)
	oval("Tail lens", v(0.72, 0.15, 0.16), cf(0, if cafe then 2.53 else 2.83, if cafe then 2.40 else 2.48), red, M.Neon)
	local light = Instance.new("SpotLight")
	light.Face, light.Brightness, light.Range, light.Angle = Enum.NormalId.Front, 2.1, 38, 68
	light.Color, light.Shadows = ivory, false
	local lens = block("Headlight mount", v(0.16, 0.16, 0.12), cf(0, 2.74, -2.60), black)
	lens.Transparency, light.Parent = 1, lens
	local seat = part(model, "Saddle", v(1.12, 0.22, 1.15), cf(0, 2.73, 0.67), black, M.SmoothPlastic, "Seat")
	seat.Transparency = 1
	weld(body, seat)
	for _, side in {-1, 1} do
		local prefix = if side == -1 then "Left" else "Right"
		for _, target in {
			{"Grip", v(side * 0.94, 3.16, -1.27)},
			{"Peg", v(side * 0.89, 1.60, 0.42)},
		} do
			local attachment = Instance.new("Attachment")
			attachment.Name, attachment.Position, attachment.Parent = prefix .. target[1], target[2], body
		end
	end
	return model
end

return BikeArt
