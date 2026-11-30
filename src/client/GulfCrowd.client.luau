local Run = game:GetService("RunService")
local Places = require(game.ReplicatedStorage.GTM.Shared.GulfPlaces)
local player = game:GetService("Players").LocalPlayer
local localWorld = Instance.new("Folder")
localWorld.Name, localWorld.Parent = "Gulf pedestrians", workspace
local skin = { "C48B63", "86553B", "E2AE86", "A86C4B", "693F31", "F0C09B" }
local shirts = { "277270", "D49856", "A24F46", "476583", "D6C3A9", "BC7158", "55526C", "496348" }
local pants = { "384653", "465057", "515D6B", "2B434B" }
local function part(m, name, size, cf, hex, shape)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color = name, size, cf, Color3.fromHex(hex)
	p.Anchored, p.CanTouch, p.CanQuery, p.CanCollide = true, false, false, false
	p.CastShadow = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = m
	return p
end
local function build(spec)
	local model = Instance.new("Model")
	model.Name = spec.name or "Seawall visitor"
	local id = spec.i
	local shirt, face, trousers = shirts[id % #shirts + 1], skin[id % #skin + 1], pants[id % #pants + 1]
	local pieces = {}
	local function add(name, sz, cf, color, shape, joint, side)
		local piece = part(model, name, sz, cf, color, shape)
		table.insert(pieces, { piece = piece, base = cf, joint = joint, side = side })
	end
	local V, C = Vector3.new, CFrame.new
	add("Shirt", V(1.64, 1.63, 0.88), C(0, 3.0, 0), shirt)
	add("Collar", V(0.59, 0.16, 0.88), C(0, 3.77, -0.03), "DDCEB6")
	add("Waist", V(1.54, 0.44, 0.83), C(0, 2.11, 0), trousers)
	add("Face", V(1.10, 1.22, 1.01), C(0, 4.49, -0.04), face, Enum.PartType.Ball)
	add("Hair", V(1.13, 0.57, 1.05), C(0, 4.89, 0.02), "42362F", Enum.PartType.Ball)
	if id % 3 == 0 or spec.role == "busker" then
		add("Crown", V(1.16, 0.38, 1.09), C(0, 5.10, 0), "B59260", Enum.PartType.Ball)
		add("Brim", V(1.64, 0.13, 1.46), C(0, 4.98, -0.05), "AE8653", Enum.PartType.Ball)
	elseif id % 3 == 1 then
		add("Sunglasses", V(0.90, 0.20, 0.16), C(0, 4.59, -0.48), "36424B")
	end
	for _, s in { -1, 1 } do
		local leg = V(0.42 * s, 2.07, 0)
		add("Denim", V(0.72, 1.58, 0.7), C(0.42 * s, 1.20, 0), trousers, nil, leg, s)
		add("Shoe", V(0.72, 0.39, 0.99), C(0.42 * s, 0.28, -0.12), "403D3D", nil, leg, s)
		local arm = V(s * 0.98, 3.67, 0)
		add("Sleeve", V(0.58, 0.68, 0.70), C(s * 1.02, 3.40, 0), shirt, nil, arm, -s)
		add("Forearm", V(0.47, 0.90, 0.56), C(s * 1.02, 2.64, -0.02), face, nil, arm, -s)
	end
	if spec.role == "busker" then
		add(
			"Guitar bout",
			V(1.53, 0.94, 0.36),
			C(0, 2.72, -0.66) * CFrame.Angles(0, 0, 0.24),
			"B97339",
			Enum.PartType.Ball
		)
		add("Sound hole", V(0.37, 0.34, 0.09), C(0.12, 2.82, -0.84), "332922", Enum.PartType.Ball)
		add("Fretboard", V(1.39, 0.20, 0.18), C(1, 3.07, -0.76) * CFrame.Angles(0, 0, 0.27), "654734")
	elseif id % 4 == 0 then
		add("Beach bag", V(0.86, 0.88, 0.50), C(1.24, 2.10, 0.06), "C9985C")
	end
	model.Parent = localWorld
	return { model = model, parts = pieces }
end
local specs = {}
for key, loc in Places do
	if loc.npc then
		table.insert(specs, { i = #specs + 1, name = loc.npc, x = loc.x, z = loc.z, facing = math.pi, role = key })
	end
end
local stage = Instance.new("Part")
stage.Name, stage.Anchored, stage.Transparency, stage.CanQuery, stage.CanCollide, stage.CanTouch =
	"Seawall music", true, 1, false, false, false
stage.Position, stage.Parent = Vector3.new(290, 3, 1270), localWorld
local music = Instance.new("Sound")
music.SoundId, music.Volume, music.RollOffMinDistance, music.RollOffMaxDistance = "rbxassetid://9045057920", 0.32, 8, 62
music.Looped, music.Parent = true, stage
local rng = Random.new(201607)
local function crowd(count, x1, x2, z1, z2, travel)
	for _ = 1, count do
		table.insert(
			specs,
			{
				i = #specs + 1,
				x = rng:NextNumber(x1, x2),
				z = rng:NextNumber(z1, z2),
				amp = travel,
				phase = rng:NextNumber(0, 6.28),
				pace = rng:NextNumber(0.16, 0.30),
				facing = rng:NextNumber(0, 6.28),
			}
		)
	end
end
crowd(38, 279, 303, 1070, 2010, 12)
crowd(11, 315, 359, 1434, 1464, 4)
crowd(8, 30, 67, 440, 455, 3)
crowd(8, -139, -103, 528, 548, 2)
local slots, clock, anim = {}, 0, 0
Run.Heartbeat:Connect(function(dt)
	clock += dt
	anim += dt
	local camera = workspace.CurrentCamera
	if not camera or anim < 0.10 then
		return
	end
	anim = 0
	local eye = camera.CFrame.Position
	if clock >= 0.65 then
		clock = 0
		local hearBand = (eye - stage.Position).Magnitude < 80
		if hearBand and not music.Playing then
			music:Play()
		elseif not hearBand and music.Playing then
			music:Pause()
		end
		local choices = {}
		for i, s in specs do
			local d = (eye.X - s.x) ^ 2 + (eye.Z - s.z) ^ 2
			if d < 270 ^ 2 then
				table.insert(choices, { i = i, d = d })
			end
		end
		table.sort(choices, function(a, b)
			return a.d < b.d
		end)
		local seen = {}
		for n = 1, math.min(#choices, 24) do
			local i = choices[n].i
			seen[i] = true
			if not slots[i] then
				slots[i] = build(specs[i])
			end
		end
		for i, obj in slots do
			if not seen[i] then
				obj.model:Destroy()
				slots[i] = nil
			end
		end
	end
	local t = workspace:GetServerTimeNow() % 3600
	local parts, poses = {}, {}
	for i, obj in slots do
		local s = specs[i]
		local a = if s.amp then t * s.pace + s.phase else 0
		local along = if s.amp then math.sin(a) * s.amp else 0
		local heading = if s.amp then (if math.cos(a) > 0 then math.pi else 0) else s.facing
		local stride = if s.amp then math.sin(t * 4 + s.phase) * math.min(1, s.amp / 5) * 0.32 else 0
		local dodge = 0
		local rider = player.Character and player.Character.PrimaryPart
		if s.amp and rider and rider.AssemblyLinearVelocity.Magnitude > 12 then
			local diff = Vector3.new(s.x - rider.Position.X, 0, s.z + along - rider.Position.Z)
			local v = rider.AssemblyLinearVelocity
			local nearest = diff - Vector3.new(v.X, 0, v.Z) * math.clamp(diff:Dot(v) / math.max(1, v:Dot(v)), 0, 0.8)
			if nearest.Magnitude < 6 then
				dodge = if nearest.X >= 0 then 5 else -5
			end
		end
		obj.dodge = (obj.dodge or 0) + (dodge - (obj.dodge or 0)) * 0.42
		local base = CFrame.new(s.x + obj.dodge, 0.36, s.z + along) * CFrame.Angles(0, heading, 0)
		for _, p in obj.parts do
			local cf = p.base
			if p.joint then
				local rot = if s.role == "busker" then 0.42 + 0.14 * math.sin(t * 5) * p.side else stride * p.side
				cf = CFrame.new(p.joint) * CFrame.Angles(rot, 0, 0) * CFrame.new(-p.joint) * cf
			end
			table.insert(parts, p.piece)
			table.insert(poses, base * cf)
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, poses, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)
