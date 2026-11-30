local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local shared = ReplicatedStorage.GTM.Shared
local Tuning = require(shared.RideTuning)
local Catalog = require(shared.FleetCatalog)
local Map = require(shared.GulfMap)
local BikeArt = require(script.Parent.BikeArt)
local FleetArt = require(script.Parent.FleetArt)
local Traffic = require(script.Parent.FleetTraffic)

local Bikes = {}
local riders, stock, templates = {}, {}, {}
local folder, action
local serial = 0
local function profile(key)
	return Catalog[key] or Tuning.profiles[key]
end
local pointKeys = {
	Pickup = "pickup",
	Muscle = "muscle",
	Jetski = "jetSki",
	Speedboat = "speedboat",
	Yacht = "yacht",
	Cutter = "cutter",
	Helicopter = "airport",
}
local function spawnFrame(key, slot, delivery)
	local spec = Catalog[key]
	if not spec then
		local x, z = Tuning.spawn(slot)
		return CFrame.new(x, 1.25, z)
	end
	local p = Map.points[pointKeys[key]]
	local x, z = p.x, p.z
	if delivery then
		-- Delivery pads are separated from the public display berths.
		if spec.mode == "water" then
			x += 38 + ((slot - 1) % 3) * 17
			z += math.floor((slot - 1) % 9 / 3) * 13
		elseif spec.mode == "road" then
			z += 20 + ((slot - 1) % 3) * 6
		else
			z -= 16 + ((slot - 1) % 3) * 10
		end
	end
	return CFrame.new(x, p.y + spec.height + 0.10, z)
		* CFrame.Angles(0, if spec.mode == "water" then -math.pi / 2 else math.pi, 0)
end

local function deliveryFrame(player, s, key)
	local spec = Catalog[key]
	local base = spawnFrame(key, s.slot, true)
	local size = Vector3.new(if spec then spec.width else 1.8, 1.40, if spec then spec.length else 6.15)
	local params = OverlapParams.new()
	params.FilterType, params.FilterDescendantsInstances, params.RespectCanCollide =
		Enum.RaycastFilterType.Include, { workspace.City }, true
	params.MaxParts = 1
	local function free(f)
		if spec and spec.mode == "water" then
			for _, a in { -1, 1 } do
				for _, b in { -1, 1 } do
					local corner = f:PointToWorldSpace(Vector3.new(a * size.X / 2, 0, b * size.Z / 2))
					if not Tuning.waterAt(corner.X, corner.Z) then
						return false
					end
				end
			end
		end
		for m in stock do
			if m ~= s.bike and m.Parent then
				local other = Catalog[m:GetAttribute("Build")]
				local offset = f:PointToObjectSpace(m.PrimaryPart.Position)
				local oroot = m.PrimaryPart.CFrame
				local halfX = if other then other.width / 2 else 1
				local halfZ = if other then other.length / 2 else 3.08
				local xLimit = size.X / 2
					+ math.abs(oroot.RightVector:Dot(f.RightVector)) * halfX
					+ math.abs(oroot.LookVector:Dot(f.RightVector)) * halfZ
				local zLimit = size.Z / 2
					+ math.abs(oroot.RightVector:Dot(f.LookVector)) * halfX
					+ math.abs(oroot.LookVector:Dot(f.LookVector)) * halfZ
				if
					math.abs(offset.Y) < 5.5
					and math.abs(offset.X) < xLimit + 0.65
					and math.abs(offset.Z) < zLimit + 0.65
				then
					return false
				end
			end
		end
		if spec and spec.mode == "water" then
			return true
		end
		return #workspace:GetPartBoundsInBox(f * CFrame.new(0, 0.9, 0), size * 0.93, params) == 0
	end
	if free(base) then
		return base
	end
	for i = 0, 239 do
		local f
		if not spec then
			local x, z = Tuning.spawn((s.slot + i) % 240 + 1)
			f = CFrame.new(x, 1.25, z)
		elseif spec.mode == "water" then
			f = CFrame.new(
				452 + (i % 24) * 36,
				Map.waterY + spec.height + 0.1,
				Map.points[pointKeys[key]].z + math.floor(i / 24) * 18
			) * CFrame.Angles(0, -math.pi / 2, 0)
		elseif spec.mode == "air" then
			f = CFrame.new(-920 + (i % 3 - 1) * 11, 2.55, 856 + math.floor(i / 3) * 12)
		else
			f = CFrame.new(200 - math.floor(i / 3) * 15, spec.height + 0.10, 480 + (i % 3 - 1) * 10)
				* CFrame.Angles(0, math.pi / 2, 0)
		end
		if free(f) then
			return f
		end
	end
	return nil
end

function Bikes.getVehicle(player)
	local s = riders[player]
	return s and s.bike
end
function Bikes.canDeliver(player, key)
	if not profile(key) then
		return false, "Unknown vehicle"
	end
	local s = riders[player]
	local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not s or not h or h.Health <= 0 then
		return false, "Wait for your character to respawn"
	end
	return true
end
function Bikes.release(player)
	local s = riders[player]
	local m = s and s.bike
	if not m or s.role ~= "Driver" or not m:GetAttribute("GridLocked") then
		return false
	end
	m.PrimaryPart.Anchored = false
	m.PrimaryPart:SetNetworkOwner(player)
	m:SetAttribute("GridLocked", false)
	return true
end
function Bikes.stage(player, x, z, heading, locked)
	local s = riders[player]
	local m = s and s.bike
	local rec = m and stock[m]
	if not rec or rec.driver ~= player or s.role ~= "Driver" then
		return false, "Player is not the assigned driver"
	end
	local h, seat = s.humanoid, s.seat
	if not h or h.Parent ~= player.Character or h.Health <= 0 or seat ~= m.Saddle then
		return false, "Driver or seat is no longer available"
	end
	if seat.Occupant and seat.Occupant ~= h then
		return false, "Driver seat is occupied by another humanoid"
	end
	local spec = Catalog[m:GetAttribute("Build")]
	if spec and spec.mode ~= "road" then
		return false, "An on-road vehicle is required for a starting grid"
	end
	local params = RaycastParams.new()
	params.FilterType, params.RespectCanCollide = Enum.RaycastFilterType.Include, true
	params.FilterDescendantsInstances = { workspace.City }
	local hit = workspace:Raycast(Vector3.new(x, 180, z), Vector3.new(0, -215, 0), params)
	if not hit then
		return false, "No solid road below the requested grid point"
	elseif hit.Normal.Y < 0.86 then
		return false, "Grid slope exceeds the limit on " .. hit.Instance:GetFullName()
	end
	local root = m.PrimaryPart
	if not root.Anchored then
		root:SetNetworkOwner(nil)
	end
	root.Anchored = true
	local f = CFrame.new(x, hit.Position.Y + (if spec then spec.height else 1.15), z)
		* CFrame.Angles(0, heading or 0, 0)
	m:PivotTo(f)
	-- The server assigns the driver before Seat:Sit finishes resolving its weld.
	-- Staging is also used immediately after a fresh delivery. Repair an incomplete
	-- mount at the destination instead of excluding a registered rider from the grid.
	local weld = seat:FindFirstChild("SeatWeld")
	if not weld or not weld:IsA("Weld") or not weld.Part1 or not weld.Part1:IsDescendantOf(player.Character) then
		player.Character:PivotTo(seat.CFrame * CFrame.new(0, 2.1, 0))
		seat:Sit(h)
	end
	root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	root.Drive.PlaneVelocity, root.Steering.CFrame = Vector2.zero, f.Rotation
	m:SetAttribute("GridYaw", heading or 0)
	m:SetAttribute("GridRevision", (m:GetAttribute("GridRevision") or 0) + 1)
	m:SetAttribute("GridLocked", true)
	s.lastPosition, s.budget = f.Position, 55
	if not locked then
		Bikes.release(player)
	end
	return true
end

local function notice(player, message)
	player:SetAttribute("GarageNotice", message)
	player:SetAttribute("GarageNoticeNumber", (player:GetAttribute("GarageNoticeNumber") or 0) + 1)
end
local function milestone(player)
	local count = Tuning.unlockedCount(player:GetAttribute("LifetimeCredits") or player:GetAttribute("Credits") or 0)
	local nextFinish = Tuning.finishes[count + 1]
	player:SetAttribute("NextFinishCredits", if nextFinish then nextFinish.credits else 0)
	return count, nextFinish
end
local function updatePlayer(player, s, m, role)
	s.bike, s.role = m, role
	local key = m and m:GetAttribute("Build") or ""
	player:SetAttribute("VehicleKey", key)
	player:SetAttribute("VehicleRole", role)
	player:SetAttribute("BikeName", if m then profile(key).name else "On foot")
	player:SetAttribute("RideNumber", (player:GetAttribute("RideNumber") or 0) + 1)
end
local function setRiderPart(s, p)
	if not p:IsA("BasePart") or s.previous[p] then
		return
	end
	s.previous[p] = { p.CollisionGroup, p.Massless, p.CanCollide }
	p.CollisionGroup, p.Massless, p.CanCollide = "GTMRiders", true, false
end
local function detach(player, placeBeside)
	local s = riders[player]
	if not s or not s.bike then
		return
	end
	local m, role, h, seat = s.bike, s.role, s.humanoid, s.seat
	local rec = stock[m]
	local root = m.PrimaryPart
	for _, c in s.connections do
		c:Disconnect()
	end
	table.clear(s.connections)
	if seat then
		local w = seat:FindFirstChild("SeatWeld")
		if w then
			w:Destroy()
		end
	end
	if h then
		h.Sit = false
		h.AutoRotate = true
		h:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
		for _, obj in h:GetChildren() do
			if obj:IsA("IKControl") and obj.Name:sub(1, 4) == "Ride" then
				obj:Destroy()
			end
		end
		for part, props in s.previous do
			if part.Parent then
				part.CollisionGroup, part.Massless, part.CanCollide = props[1], props[2], props[3]
			end
		end
		table.clear(s.previous)
	end
	if rec then
		if role == "Driver" then
			rec.driver = nil
			root.Anchored = true
			root.Drive.PlaneVelocity = Vector2.zero
			root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
			m:SetAttribute("GridLocked", false)
			m:SetAttribute("RiderId", nil)
			m.Name = "Parked_" .. rec.serial
		else
			rec.passengers[player] = nil
		end
		rec.parkedAt = os.clock()
	end
	if placeBeside and player.Character and h and h.Health > 0 then
		local spec = Catalog[m:GetAttribute("Build")]
		local pos = (seat or root).Position
			+ root.CFrame.RightVector * ((if spec then spec.width / 2 else 1) + 3.0)
			+ Vector3.yAxis * 3.4
		if spec and spec.mode == "water" then
			local pierZ = if root.Position.Z < 591 then 532 elseif root.Position.Z < 694 then 633 else 730
			pos = if root.Position.X >= 303
					and root.Position.X <= 428
					and math.abs(root.Position.Z - pierZ) < 25
				then Vector3.new(math.clamp(root.Position.X, 310, 417), 2, pierZ)
				else root.Position + root.CFrame.LookVector * math.min(spec.length * 0.24, 6) + Vector3.yAxis * 4
		end
		player.Character:PivotTo(CFrame.new(pos) * root.CFrame.Rotation)
		h:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
	s.humanoid, s.seat, s.lastPosition = nil, nil, nil
	updatePlayer(player, s, nil, "Foot")
end
function Bikes.dismount(player)
	local s = riders[player]
	if not s or not s.bike then
		return false
	end
	detach(player, true)
	return true
end
local function fit(player, s, m, seat, driver)
	local char = player.Character
	local h = char and char:FindFirstChildOfClass("Humanoid")
	if not h or h.Health <= 0 then
		return false
	end
	local rec = stock[m]
	if not rec then
		return false
	end
	if s.bike then
		detach(player, false)
	end
	if driver and rec.driver then
		local expelled = rec.driver
		detach(expelled, true)
		notice(expelled, "Your vehicle was taken")
	end
	local key = m:GetAttribute("Build")
	if driver then
		if rec.traffic then
			rec.traffic.person:Destroy()
			rec.traffic = nil
		end
		rec.driver = player
		m.Name = tostring(player.UserId)
		m:SetAttribute("RiderId", player.UserId)
		if m:GetAttribute("GridLocked") then
			m:SetAttribute("GridLocked", false)
		end
		m.PrimaryPart.Anchored = false
	else
		rec.passengers[player] = true
	end
	s.bike, s.humanoid, s.seat = m, h, seat
	for _, p in char:GetDescendants() do
		setRiderPart(s, p)
	end
	h.AutoRotate = false
	h:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	table.insert(
		s.connections,
		char.DescendantAdded:Connect(function(p)
			setRiderPart(s, p)
		end)
	)
	if driver and not Catalog[key] then
		for _, side in { "Left", "Right" } do
			for _, ch in { { "UpperArm", "Hand", "Grip" }, { "UpperLeg", "Foot", "Peg" } } do
				local arm, tip = char:FindFirstChild(side .. ch[1]), char:FindFirstChild(side .. ch[2])
				if arm and tip then
					local ik = Instance.new("IKControl")
					ik.Name, ik.Type, ik.ChainRoot, ik.EndEffector, ik.Target =
						"Ride" .. side .. ch[2], Enum.IKControlType.Position, arm, tip, m.Coachwork[side .. ch[3]]
					ik.SmoothTime, ik.Parent = 0.04, h
				end
			end
		end
		table.insert(
			s.connections,
			seat.ChildAdded:Connect(function(w)
				if w.Name == "SeatWeld" and w:IsA("Weld") then
					w.C0 *= CFrame.Angles(math.rad(if key == "Solano" then -23 else -15), 0, 0)
				end
			end)
		)
	end
	char:PivotTo(seat.CFrame * CFrame.new(0, 2.1, 0))
	h.Sit = false
	seat:Sit(h)
	if rec.driver and not m.PrimaryPart.Anchored then
		m.PrimaryPart:SetNetworkOwner(rec.driver)
	end
	updatePlayer(player, s, m, if driver then "Driver" else "Passenger")
	s.lastPosition, s.budget = m.PrimaryPart.Position, 55
	player:SetAttribute("FinishName", m:GetAttribute("Finish") or "Factory")
	table.insert(
		s.connections,
		h.Died:Connect(function()
			if s.bike == m then
				detach(player, false)
			end
		end)
	)
	return true
end
function Bikes.board(player, m, passenger)
	local s, rec = riders[player], stock[m]
	if not s or not rec or not player.Character or m:GetAttribute("GridLocked") then
		return false
	end
	if s.bike == m and ((passenger and s.role == "Passenger") or (not passenger and s.role == "Driver")) then
		return false
	end
	local charRoot = player.Character:FindFirstChild("HumanoidRootPart")
	local seat = m.Saddle
	if passenger then
		seat = nil
		for _, p in m:GetChildren() do
			if p:IsA("Seat") and p.Name:match("^Passenger") and p.Occupant == nil then
				seat = p
				break
			end
		end
	end
	if not seat or not charRoot or (charRoot.Position - seat.Position).Magnitude > 18 then
		return false
	end
	local stolen = not passenger and (rec.driver and rec.driver ~= player or rec.owner ~= player.UserId)
	if not fit(player, s, m, seat, not passenger) then
		return false
	end
	if stolen then
		require(script.Parent.GulfSignals).crime(player, "theft")
	end
	return true
end

local function driveParts(model, spec)
	local root = model.PrimaryPart
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p.CanCollide then
			p.CollisionGroup = "GTMSkids"
		end
	end
	local a = Instance.new("Attachment")
	a.Parent = root
	local drive = Instance.new("LinearVelocity")
	drive.Name, drive.Attachment0, drive.VelocityConstraintMode, drive.RelativeTo =
		"Drive", a, Enum.VelocityConstraintMode.Plane, Enum.ActuatorRelativeTo.World
	drive.PrimaryTangentAxis, drive.SecondaryTangentAxis = Vector3.xAxis, Vector3.zAxis
	drive.ForceLimitsEnabled, drive.MaxForce, drive.Parent = true, if spec then 95000 else 12500, root
	local gyro = Instance.new("AlignOrientation")
	gyro.Name, gyro.Attachment0, gyro.Mode = "Steering", a, Enum.OrientationAlignmentMode.OneAttachment
	gyro.MaxTorque, gyro.MaxAngularVelocity, gyro.Responsiveness, gyro.Parent =
		if spec then 900000 else 65000, 9, 35, root
	if spec and spec.mode ~= "road" then
		local lift = Instance.new("LinearVelocity")
		lift.Name, lift.Attachment0, lift.RelativeTo, lift.VelocityConstraintMode =
			"Lift", a, Enum.ActuatorRelativeTo.World, Enum.VelocityConstraintMode.Line
		lift.LineDirection, lift.LineVelocity, lift.MaxForce, lift.Parent = Vector3.yAxis, 0, 650000, root
	end
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
end
local function spawnModel(key, frame, owner, home)
	local m = templates[key]:Clone()
	serial += 1
	local rec = { serial = serial, owner = owner, home = home, parkedAt = os.clock(), passengers = {} }
	stock[m] = rec
	m.Name = "Parked_" .. serial
	m:SetAttribute("Build", key)
	m:SetAttribute("OwnerUserId", owner)
	m:SetAttribute("Finish", "Factory")
	m.PrimaryPart.Anchored = true
	m:PivotTo(frame)
	local function prompt(seat, pass)
		local p = Instance.new("ProximityPrompt")
		p.Name = if pass then "RideAlong" else "TakeControls"
		p.ActionText = if pass then "Ride passenger" else "Take controls"
		p.ObjectText = profile(key).name
		p.KeyboardKeyCode = if pass then Enum.KeyCode.H else Enum.KeyCode.G
		p.GamepadKeyCode = if pass then Enum.KeyCode.ButtonX else Enum.KeyCode.ButtonA
		p.HoldDuration, p.MaxActivationDistance, p.RequiresLineOfSight = if pass then 0.18 else 0.45, 16, false
		p.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
		p.UIOffset = Vector2.new(0, if pass then 34 else -33)
		p.Parent = seat
		p.Triggered:Connect(function(player)
			Bikes.board(player, m, pass)
		end)
	end
	prompt(m.Saddle, false)
	local pass = m:FindFirstChild("Passenger1")
	if pass then
		prompt(pass, true)
	end
	m.Parent = folder
	return m
end
local function retire(m)
	local rec = stock[m]
	if rec and not rec.home and not rec.driver and next(rec.passengers) == nil then
		stock[m] = nil
		m:Destroy()
	end
end
function Bikes.deliver(player, key)
	local ok, why = Bikes.canDeliver(player, key)
	if not ok then
		return false, why
	end
	local s = riders[player]
	local old = s.bike
	local frame = deliveryFrame(player, s, key)
	if not frame then
		return false, "All nearby delivery spaces are occupied"
	end
	local model = spawnModel(key, frame, player.UserId, nil)
	BikeArt.finish(model, Tuning.finishes[s.finish])
	if not fit(player, s, model, model.Saddle, true) then
		retire(model)
		return false, "Delivery interrupted"
	end
	if old then
		retire(old)
	end
	local index = table.find(Tuning.order, key)
	if index then
		s.choice = index
	end
	return true
end

function Bikes.start(onSample)
	for _, group in { "GTMRiders", "GTMSkids" } do
		if not PhysicsService:IsCollisionGroupRegistered(group) then
			PhysicsService:RegisterCollisionGroup(group)
		end
	end
	for _, group in { "GTMRiders", "GTMSkids", "Default" } do
		PhysicsService:CollisionGroupSetCollidable("GTMRiders", group, false)
	end
	PhysicsService:CollisionGroupSetCollidable("GTMSkids", "GTMSkids", true)
	folder = Instance.new("Folder")
	folder.Name, folder.Parent = "GTMBikes", workspace
	action = Instance.new("RemoteEvent")
	action.Name, action.Parent = "GTMRideAction", ReplicatedStorage
	for _, key in Tuning.order do
		local m = BikeArt.build(key)
		local s = Instance.new("Seat")
		s.Name, s.Size, s.Transparency, s.CFrame = "Passenger1", Vector3.new(1, 0.18, 1), 1, CFrame.new(0, 2.97, 1.95)
		s.CanCollide, s.CanTouch, s.CanQuery, s.Massless = false, false, false, true
		s.Parent = m
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1, w.Parent = m.Coachwork, s, s
		-- Broad mid-height collision catches fences and building fronts above the tyres.
		local bumper = Instance.new("Part")
		bumper.Name, bumper.Size, bumper.CFrame, bumper.Transparency =
			"Frame guard", Vector3.new(1.33, 1.43, 4.62), CFrame.new(0, 1.78, 0), 1
		bumper.Massless, bumper.CanTouch, bumper.CanQuery, bumper.Parent = true, false, false, m
		local bw = Instance.new("WeldConstraint")
		bw.Part0, bw.Part1, bw.Parent = m.PrimaryPart, bumper, bumper
		driveParts(m, nil)
		templates[key] = m
	end
	for key, spec in Catalog do
		local m = FleetArt.build(key, spec)
		driveParts(m, spec)
		templates[key] = m
	end
	for key in Catalog do
		local frame = spawnFrame(key, 1, false)
		spawnModel(key, frame, nil, frame)
	end
	for _, entry in
		{ { "Brasa", 31, 1.68, 141, 28 }, { "Sierra", 11, 1.25, 420, 0 }, { "Muscle", -12, 1.4, 655, 0 }, {
			"Pickup",
			-233,
			1.6,
			785,
			90,
		} }
	do
		local f = CFrame.new(entry[2], entry[3], entry[4]) * CFrame.Angles(0, math.rad(entry[5]), 0)
		local model = spawnModel(entry[1], f, nil, f)
		if entry[1] == "Muscle" or entry[1] == "Pickup" then
			local rec = stock[model]
			rec.trafficKey = entry[1]
			rec.traffic = Traffic.create(model, entry[1], f.Position)
		end
	end
	local slots = {}
	local function add(player)
		if riders[player] then
			return
		end
		local slot = table.find(slots, false) or #slots + 1
		slots[slot] = true
		local s =
			{ slot = slot, choice = 1, finish = 1, connections = {}, previous = {}, nextAction = 0, role = "Foot" }
		riders[player] = s
		local function spawned(char)
			if
				not char:WaitForChild("Humanoid", 10)
				or not char:WaitForChild("HumanoidRootPart", 10)
				or player.Character ~= char
			then
				return
			end
			Bikes.deliver(player, Tuning.order[s.choice])
		end
		s.character = player.CharacterAdded:Connect(spawned)
		s.unlocked = milestone(player)
		local function credits()
			local n = milestone(player)
			if n > s.unlocked then
				notice(player, Tuning.finishes[n].name .. " paint unlocked")
			end
			s.unlocked = n
		end
		s.wallet = player:GetAttributeChangedSignal("Credits"):Connect(credits)
		s.lifetime = player:GetAttributeChangedSignal("LifetimeCredits"):Connect(credits)
		if player.Character then
			task.spawn(spawned, player.Character)
		end
	end
	Players.PlayerAdded:Connect(add)
	Players.PlayerRemoving:Connect(function(p)
		local s = riders[p]
		if not s then
			return
		end
		local m = s.bike
		detach(p, false)
		if m then
			retire(m)
		end
		s.character:Disconnect()
		s.wallet:Disconnect()
		s.lifetime:Disconnect()
		slots[s.slot], riders[p] = false, nil
	end)
	for _, p in Players:GetPlayers() do
		add(p)
	end
	action.OnServerEvent:Connect(function(p, cmd, m)
		local s = riders[p]
		if not s or os.clock() < s.nextAction then
			return
		end
		s.nextAction = os.clock() + 0.26
		if cmd == "board" or cmd == "passenger" then
			if typeof(m) == "Instance" then
				Bikes.board(p, m, cmd == "passenger")
			end
		elseif cmd == "exit" then
			Bikes.dismount(p)
		elseif cmd == "recover" or cmd == "cycle" then
			s.nextAction = os.clock() + 1.5
			if cmd == "cycle" then
				s.choice = s.choice % #Tuning.order + 1
			end
			Bikes.deliver(p, Tuning.order[s.choice])
		elseif cmd == "paint" and s.bike and s.role == "Driver" then
			local count, nextFinish = milestone(p)
			s.finish = s.finish % count + 1
			local finish = Tuning.finishes[s.finish]
			BikeArt.finish(s.bike, finish)
			p:SetAttribute("FinishName", finish.name)
			notice(
				p,
				finish.name
					.. " paint"
					.. (
						if nextFinish
							then string.format("  •  %s at %d CR", nextFinish.name, nextFinish.credits)
							else ""
					)
			)
		end
	end)
	local elapsed, cleanup = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		cleanup += dt
		if elapsed < 0.1 then
			return
		end
		local delta = elapsed
		elapsed = 0
		local online = Players:GetPlayers()
		for m, rec in stock do
			if rec.traffic and next(rec.passengers) == nil then
				Traffic.step(m, rec.traffic, delta, online)
			end
		end
		for p, s in riders do
			local m = s.bike
			if not m then
				continue
			end
			local root = m.PrimaryPart
			if not s.humanoid or s.humanoid.Health <= 0 then
				detach(p, false)
				continue
			end
			if s.seat.Occupant ~= s.humanoid then
				s.seat:Sit(s.humanoid)
			end
			if s.role ~= "Driver" then
				continue
			end
			local spec = profile(m:GetAttribute("Build"))
			local pos = root.Position
			local travel = (pos - s.lastPosition).Magnitude
			s.budget = math.min(65, s.budget + delta * (spec.top + 28)) - travel
			local bad = Tuning.outOfBounds(pos.X, pos.Y, pos.Z) or s.budget < -9
			if spec.mode == "water" and (pos.Y < Map.waterY - 6 or pos.Y > Map.waterY + 9) then
				bad = true
			end
			if bad then
				Bikes.deliver(p, Tuning.order[s.choice])
				continue
			end
			s.lastPosition = pos
			if s.seat.Occupant == s.humanoid then
				local vel = root.AssemblyLinearVelocity
				onSample(p, pos, math.min(spec.top + 12, Vector2.new(vel.X, vel.Z).Magnitude))
			end
		end
		if cleanup < 8 then
			return
		end
		cleanup = 0
		for m, rec in stock do
			if rec.driver or rec.traffic or next(rec.passengers) then
				continue
			end
			if
				rec.home
				and os.clock() - rec.parkedAt > 45
				and (rec.trafficKey or (m.PrimaryPart.Position - rec.home.Position).Magnitude > 6)
			then
				m:PivotTo(rec.home)
				rec.parkedAt = os.clock()
				if rec.trafficKey then
					rec.traffic = Traffic.create(m, rec.trafficKey, rec.home.Position)
				end
			elseif not rec.home and os.clock() - rec.parkedAt > 85 then
				retire(m)
			end
		end
	end)
end
return Bikes
