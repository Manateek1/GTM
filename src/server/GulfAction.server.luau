local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local shared = RS.GTM.Shared
local Rules = require(shared.GulfActionRules)
local Signals = require(script.Parent.GulfSignals)
local Fleet = require(script.Parent.Bikes)
local Wanted = require(script.Parent.GulfWanted)
local Runs = require(script.Parent.GulfStoryRuns)

local remote = Instance.new("RemoteEvent")
remote.Name = "GulfAction"
remote.Parent = RS.GTM.Events
local scene = Instance.new("Folder")
scene.Name = "GulfActionScene"
scene.Parent = workspace
local patrol = Instance.new("Folder")
patrol.Name = "Patrol"
patrol.Parent = scene
local storyScene = Instance.new("Folder")
storyScene.Name = "Stories"
storyScene.Parent = scene
local wanted = Wanted.new(patrol)
local runs = Runs.new(storyScene, Signals, remote)
local timers = {}
local function gear(player)
	local char = player.Character
	if not char then
		return
	end
	local previous = char:FindFirstChild("GulfTagKit")
	if previous then
		previous:Destroy()
	end
	if player:GetAttribute("VehicleRole") == "Driver" then
		return
	end
	local hand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
	if not hand then
		return
	end
	local slot = player:GetAttribute("TagKit") or "Flare"
	local model = Instance.new("Model")
	model.Name = "GulfTagKit"
	local function component(name, size, offset, color, shape)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.Shape = shape or Enum.PartType.Block
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CFrame = hand.CFrame * offset
		p.Parent = model
		local w = Instance.new("WeldConstraint")
		w.Part0 = hand
		w.Part1 = p
		w.Parent = p
	end
	local coral, aqua, gold = Color3.fromRGB(247, 103, 72), Color3.fromRGB(84, 213, 207), Color3.fromRGB(243, 184, 76)
	if slot == "Glove" then
		component("Tag glove", Vector3.new(0.66, 0.78, 0.68), CFrame.new(0, -0.20, -0.12), gold, Enum.PartType.Ball)
	else
		local color = if slot == "Pop" then aqua else coral
		component("Marker", Vector3.new(0.54, 0.60, 1.23), CFrame.new(0, -0.27, -0.37), color)
		component(
			"Ink pod",
			Vector3.new(0.64, 0.73, 0.72),
			CFrame.new(0, -0.05, -0.55),
			Color3.fromRGB(244, 231, 194),
			Enum.PartType.Ball
		)
		component("Emitter", Vector3.new(0.52, 0.42, 0.43), CFrame.new(0, -0.24, -1.05), aqua)
	end
	model.Parent = char
end
local function setup(p)
	timers[p] = { shot = 0, menu = 0, interact = 0, shield = 100, stunned = 0 }
	p:SetAttribute("TagKit", "Flare")
	p:SetAttribute("TagShield", 100)
	wanted.clear(p)
	p:GetAttributeChangedSignal("VehicleRole"):Connect(function()
		gear(p)
	end)
	p:GetAttributeChangedSignal("CrewId"):Connect(function()
		runs.changedCrew(p)
	end)
	p.CharacterAdded:Connect(function(ch)
		task.spawn(function()
			ch:WaitForChild("Humanoid", 12)
			task.wait(0.45)
			if p.Character == ch then
				gear(p)
			end
		end)
	end)
	p.CharacterRemoving:Connect(function()
		wanted.clear(p)
	end)
	if p.Character then
		task.defer(gear, p)
	end
	runs.changedCrew(p)
end
Players.PlayerAdded:Connect(setup)
for _, p in Players:GetPlayers() do
	setup(p)
end
Players.PlayerRemoving:Connect(function(p)
	runs.leave(p)
	wanted.clear(p)
	timers[p] = nil
end)
Signals.Offense.Event:Connect(function(p, kind)
	if timers[p] then
		wanted.offense(p, kind, workspace:GetServerTimeNow())
	end
end)

local function actor(hit)
	local parent = hit
	while parent and parent ~= scene do
		if runs.rivals[parent] or wanted.actors[parent] then
			return parent
		end
		parent = parent.Parent
	end
	return nil
end
local function excluded(p)
	local list = { p.Character }
	local own = Fleet.getVehicle(p)
	if own then
		table.insert(list, own)
	end
	return list
end
local function raycast(from, ray, ignore)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	return workspace:Raycast(from, ray, params)
end
local bins = {}
local function indexViewers()
	table.clear(bins)
	for _, viewer in Players:GetPlayers() do
		local char = viewer.Character
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			local key = math.floor(r.Position.X / 200) .. "/" .. math.floor(r.Position.Z / 200)
			bins[key] = bins[key] or {}
			table.insert(bins[key], viewer)
		end
	end
end
local function fx(from, to, hue)
	local midpoint = (from + to) * 0.5
	local bx, bz = math.floor(midpoint.X / 200), math.floor(midpoint.Z / 200)
	for x = bx - 1, bx + 1 do
		for z = bz - 1, bz + 1 do
			for _, viewer in bins[x .. "/" .. z] or {} do
				local t = timers[viewer]
				local r = viewer.Character and viewer.Character:FindFirstChild("HumanoidRootPart")
				if t and r and (r.Position - midpoint).Magnitude < 200 and os.clock() >= (t.nextFx or 0) then
					t.nextFx = os.clock() + 0.035
					remote:FireClient(viewer, "ink", from, to, hue)
				end
			end
		end
	end
end
local function nearby(p, from, radius, ignore, marked)
	for _, registry in { runs.rivals, wanted.actors } do
		for model in registry do
			if marked[model] then
				continue
			end
			local target = model.PrimaryPart.Position + Vector3.yAxis * 2.5
			local delta = target - from
			if delta.Magnitude < radius and delta.Magnitude > 0.05 then
				local hit = raycast(from, delta, ignore)
				if not hit or actor(hit.Instance) == model then
					marked[model] = true
				end
			end
		end
	end
end
local function shoot(p, target, melee, now)
	local t = timers[p]
	local char = p.Character
	local head = char and char:FindFirstChild("Head")
	if not head or p:GetAttribute("VehicleRole") == "Driver" or not t or now < t.shot or now < t.stunned then
		return
	end
	if
		typeof(target) ~= "Vector3"
		or target.X ~= target.X
		or target.Y ~= target.Y
		or target.Z ~= target.Z
		or target.Magnitude > 100000
	then
		return
	end
	local slot = if melee then "Glove" else (p:GetAttribute("TagKit") or "Flare")
	local kit = Rules.markers[slot]
	local from = head.Position
	local delta = target - from
	if delta.Magnitude < 0.05 then
		return
	end
	t.shot = now + kit.interval
	local ignore = excluded(p)
	local ray = delta.Unit * math.min(delta.Magnitude + 0.5, kit.range)
	local hit = raycast(from, ray, ignore)
	local dest = if hit then hit.Position else from + ray
	local marked = {}
	local direct = hit and actor(hit.Instance)
	if direct then
		marked[direct] = true
	end
	if kit.splash > 0 then
		local center = if slot == "Glove" then from + delta.Unit * 4 else dest - delta.Unit * 0.35
		nearby(p, center, if slot == "Glove" then 7 else kit.splash, ignore, marked)
	end
	local valid = false
	for model in marked do
		if runs.hit(p, model, now) or wanted.hit(model, now) then
			valid = true
		end
	end
	if valid then
		Signals.crime(p, "tag")
	end
	fx(from, dest, kit.ink)
end

remote.OnServerEvent:Connect(function(p, action, payload)
	local timer = timers[p]
	if not timer then
		return
	end
	local now = workspace:GetServerTimeNow()
	if action == "fire" or action == "melee" then
		shoot(p, payload, action == "melee", now)
		return
	end
	if action == "interact" then
		if now < timer.interact or now < timer.stunned or (payload ~= nil and type(payload) ~= "string") then
			return
		end
		timer.interact = now + 0.18
		runs.interact(p, payload, now)
		return
	end
	if now < timer.menu then
		return
	end
	timer.menu = now + 0.15
	if action == "join" then
		runs.join(p, payload, now)
	elseif action == "leave" then
		runs.leave(p, "Story left.")
	elseif action == "equip" and type(payload) == "string" and Rules.markers[payload] then
		p:SetAttribute("TagKit", payload)
		gear(p)
	end
end)

local function incoming(attacker, victim, run)
	local r = victim.Character and victim.Character:FindFirstChild("HumanoidRootPart")
	if not r then
		return
	end
	local start = attacker.PrimaryPart.Position + Vector3.yAxis * 2.4
	local target = r.Position
	remote:FireClient(victim, "incoming")
	task.delay(0.9, function()
		if not attacker.Parent or runs.active[victim] ~= run or not r.Parent then
			return
		end
		local impact = raycast(start, target - start, { attacker })
		local pos = if impact then impact.Position else target
		fx(start, pos, "aqua")
		if (r.Position - target).Magnitude > 4 or (pos - target).Magnitude > 3.5 then
			return
		end
		local timer = timers[victim]
		if not timer then
			return
		end
		local now = workspace:GetServerTimeNow()
		if now < timer.stunned then
			return
		end
		timer.shield -= 23
		if timer.shield <= 0 then
			timer.stunned = now + 3
			timer.shield = 0
			remote:FireClient(victim, "notice", "Knocked out • regrouping at the court entrance.")
			task.delay(2.2, function()
				if timers[victim] ~= timer then
					return
				end
				if runs.active[victim] == run and victim.Character then
					Fleet.dismount(victim)
					victim.Character:PivotTo(CFrame.new(-355, 4, 1139))
				end
				timer.shield = 100
				victim:SetAttribute("TagShield", 100)
			end)
		else
			remote:FireClient(victim, "notice", "Ink burst hit your shield.")
		end
		victim:SetAttribute("TagShield", timer.shield)
	end)
end
local previous = workspace:GetServerTimeNow()
local nextIndex = 0
while task.wait(0.13) do
	local now = workspace:GetServerTimeNow()
	if now >= nextIndex then
		indexViewers()
		nextIndex = now + 0.65
	end
	local dt = math.clamp(now - previous, 0, 0.4)
	previous = now
	runs.tick(now, incoming)
	wanted.tick(dt, now, function(p)
		Fleet.dismount(p)
		if p.Character then
			p.Character:PivotTo(CFrame.new(28, 4, 453))
		end
		if runs.active[p] then
			runs.leave(p, "Busted • job lost. Regroup at the Strand.")
		else
			remote:FireClient(p, "notice", "Busted • released at the Strand. Bounty cleared.")
		end
	end)
end
