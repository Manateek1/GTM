local Players = game:GetService("Players")
local Places = require(game.ReplicatedStorage.GTM.Shared.GulfPlaces)
local records = require(script.Parent.GarageRecords)
local bikes = require(script.Parent.Bikes)
local Props = {}
local rooms, slots = {}, {}
local function piece(model, origin, label, pos, size, color, material)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanTouch = label, true, false
	p.Color, p.Material = Color3.fromHex(color), material or Enum.Material.SmoothPlastic
	p.Size, p.Position = size, origin + pos
	p.Parent = model
	return p
end
local function makeRoom(player, key, slot)
	local origin = Vector3.new(-985 + (slot - 1) % 15 * 52, -72, 680 + math.floor((slot - 1) / 15) * 51)
	local m = Instance.new("Model")
	m.Name = if key == "loft" then "Strand loft suite" else "Pier 8 warehouse bay"
	m:SetAttribute("OwnerId", player.UserId)
	local V = Vector3.new
	local function box(name, x, y, z, w, h, d, c, mat)
		return piece(m, origin, name, V(x, y, z), V(w, h, d), c, mat)
	end
	box(
		"Sealed floor",
		0,
		-0.5,
		0,
		37,
		1,
		35,
		"756858",
		if key == "loft" then Enum.Material.WoodPlanks else Enum.Material.Concrete
	)
	box("Ceiling", 0, 12.3, 0, 37, 1, 35, "C1B998")
	for _, s in { -1, 1 } do
		box("Party wall", s * 18, 6, 0, 1, 12, 35, "B49C81", Enum.Material.Brick)
		box("Gable wall", 0, 6, s * 17, 35, 12, 1, "A48A73", Enum.Material.Brick)
	end
	local door = box("Freight elevator", 0, 4, 16.31, 6.6, 8, 0.3, "4E6669", Enum.Material.Metal)
	box("Brass elevator seam", 0, 3.9, 16.1, 0.13, 7.7, 0.23, "D3A85D", Enum.Material.Metal)
	local inside = key == "loft"
	if inside then
		box("Cane sofa", -12, 1.2, 1, 3.8, 2.4, 10, "427870", Enum.Material.Fabric)
		box("Upholstered back", -13.7, 2.7, 1, 0.65, 2.1, 10, "315C57", Enum.Material.Fabric)
		box("Parlor rug", -4, 0.08, 0, 12, 0.12, 11, "B56351", Enum.Material.Fabric)
		box("Record console", -4, 1.75, -10, 12, 0.5, 3.8, "926634", Enum.Material.Wood)
		for _, x in { -9, 1 } do
			box("Console legs", x, 0.84, -10, 0.45, 1.7, 2.7, "694E36")
		end
		box("Turntable", -4, 2.18, -10, 2.5, 0.34, 2.1, "3A4248")
		for i = 1, 10 do
			box("Record sleeve", 5 + i * 0.24, 2.6, -11, 0.2, 2.1, 2, "8F574A", Enum.Material.Fabric)
		end
		box("Bed", 11, 1.15, -8, 7, 2, 10, "E1D4BC", Enum.Material.Fabric)
		box("Throw blanket", 11, 2.22, -6.1, 7.2, 0.22, 4.4, "518984", Enum.Material.Fabric)
		box("Pillow", 11, 2.42, -11, 5, 0.55, 1.8, "E9DFCA", Enum.Material.Fabric)
	else
		for _, x in { -12, 12 } do
			for _, z in { -11, -4, 3 } do
				for row = 0, 1 do
					box("Stenciled freight", x, 1.8 + row * 3.55, z, 5.9, 3.5, 5.5, "A88559", Enum.Material.WoodPlanks)
					box("Case binding", x, 2 + row * 3.55, z - 2.81, 4.6, 0.31, 0.14, "4C5B5C", Enum.Material.Metal)
				end
			end
		end
		box("Dispatch table", 0, 2.2, -10, 10, 0.5, 4.4, "4E726B", Enum.Material.Metal)
		for _, x in { -4, 4 } do
			box("Bench foot", x, 1, -10, 0.5, 2, 3, "4B5558")
		end
	end
	for _, x in { -8, 8 } do
		local b = box("Warm batten", x, 11, 0, 4.5, 0.3, 1.1, "FFDDA0", Enum.Material.Neon)
		local light = Instance.new("PointLight")
		light.Color, light.Brightness, light.Range, light.Parent = b.Color, 1.6, 32, b
	end
	local sign = Instance.new("SurfaceGui")
	sign.Face, sign.PixelsPerStud, sign.Parent = Enum.NormalId.Front, 30, door
	local text = Instance.new("TextLabel")
	text.Size, text.BackgroundTransparency, text.TextColor3, text.Font, text.TextScaled =
		UDim2.fromScale(1, 1), 1, Color3.fromHex("F0D6A0"), Enum.Font.GothamBold, true
	text.Text, text.Parent = "STREET  ↑", sign
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText, prompt.ObjectText, prompt.KeyboardKeyCode =
		"Return to street", "Freight elevator", Enum.KeyCode.G
	prompt.RequiresLineOfSight, prompt.Parent = false, door
	prompt.Triggered:Connect(function(p)
		if p == player then
			Props.exit(p)
		end
	end)
	m.Parent = workspace
	return { model = m, slot = slot, origin = origin, key = key }
end
local function cleanup(p)
	local room = rooms[p]
	if room then
		slots[room.slot] = nil
		room.model:Destroy()
		rooms[p] = nil
	end
	p:SetAttribute("InsideProperty", nil)
end
function Props.exit(p)
	local room = rooms[p]
	if not room or not p.Character then
		return false, "Already outside"
	end
	local loc = Places[room.key]
	p:RequestStreamAroundAsync(Vector3.new(loc.x + 2, 4, loc.z + 3), 6)
	if not p.Character or rooms[p] ~= room then
		return false, "Elevator ride interrupted"
	end
	p.Character:PivotTo(CFrame.new(loc.x + 2, 4, loc.z + 3))
	cleanup(p)
	return true, "Back on the street"
end
function Props.enter(p, key)
	local d = records.get(p)
	if not d or not d.titles[key] then
		return false, "A deed is required"
	end
	if
		(p:GetAttribute("WantedStars") or 0) > 0
		or p:GetAttribute("StoryId")
		or (p:GetAttribute("RouteId") or "") ~= ""
	then
		return false, "Finish the pursuit or event first"
	end
	if rooms[p] or not p.Character or not p.Character.PrimaryPart then
		return false, "Elevator unavailable"
	end
	bikes.dismount(p)
	local slot = 1
	while slots[slot] do
		slot += 1
	end
	slots[slot] = true
	local room = makeRoom(p, key, slot)
	rooms[p] = room
	p:RequestStreamAroundAsync(room.origin, 6)
	if not p.Character or rooms[p] ~= room then
		return false, "Elevator ride interrupted"
	end
	p.Character:PivotTo(CFrame.new(room.origin + Vector3.new(0, 4, 11)))
	p:SetAttribute("InsideProperty", key)
	return true, "Your keys are in your pocket"
end
local function join(p)
	p.CharacterRemoving:Connect(function()
		cleanup(p)
	end)
end
Players.PlayerAdded:Connect(join)
for _, p in Players:GetPlayers() do
	join(p)
end
Players.PlayerRemoving:Connect(cleanup)
return Props
