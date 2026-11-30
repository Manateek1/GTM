local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Tuning = require(ReplicatedStorage.GTM.Shared.RideTuning)
local BikeArt = require(script.Parent.BikeArt)
local Bikes = {}
local group = "GTMRiders"
local riders = {}

function Bikes.release(player)
	local state = riders[player]
	local model = state and state.bike
	if not model or not model:GetAttribute("GridLocked") then return false end
	model.PrimaryPart.Anchored = false
	model.PrimaryPart:SetNetworkOwner(player)
	model:SetAttribute("GridLocked", false)
	return true
end

function Bikes.stage(player, x, z, heading, locked)
	local state = riders[player]
	local model = state and state.bike
	if not model or not state.humanoid or model.Saddle.Occupant ~= state.humanoid then return false end
	local probe = RaycastParams.new()
	probe.FilterType = Enum.RaycastFilterType.Include
	probe.FilterDescendantsInstances = { workspace.City }
	probe.RespectCanCollide = true
	local hit = workspace:Raycast(Vector3.new(x, 110, z), Vector3.new(0, -125, 0), probe)
	if not hit or hit.Normal.Y < 0.90 then return false end
	local root = model.PrimaryPart
	if not root.Anchored then root:SetNetworkOwner(nil) end
	root.Anchored = true
	local pos = Vector3.new(x, hit.Position.Y + 1.15, z)
	local frame = CFrame.new(pos) * CFrame.Angles(0, heading or 0, 0)
	model:PivotTo(frame)
	-- The rider is joined to the seat but isn't a descendant of the moving Model.
	local seatWeld = model.Saddle:FindFirstChild("SeatWeld")
	if seatWeld and seatWeld.Part1 then
		seatWeld.Part1.CFrame = model.Saddle.CFrame * seatWeld.C0 * seatWeld.C1:Inverse()
	end
	root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	root.Drive.PlaneVelocity, root.Steering.CFrame = Vector2.zero, frame.Rotation
	model:SetAttribute("GridYaw", heading or 0)
	model:SetAttribute("GridRevision", (model:GetAttribute("GridRevision") or 0) + 1)
	model:SetAttribute("GridLocked", true)
	state.lastPosition, state.budget = pos, 35
	if not locked then Bikes.release(player) end
	return true
end

local function creditMilestone(player)
	local count = Tuning.unlockedCount(player:GetAttribute("Credits") or 0)
	local nextFinish = Tuning.finishes[count + 1]
	player:SetAttribute("NextFinishCredits", if nextFinish then nextFinish.credits else 0)
	return count, nextFinish
end

local function finishNotice(player, message)
	player:SetAttribute("GarageNotice", message)
	player:SetAttribute("GarageNoticeNumber", (player:GetAttribute("GarageNoticeNumber") or 0) + 1)
end

local function rigRider(character, humanoid, bike)
	humanoid.AutoRotate = false
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	for _, p in character:GetDescendants() do
		if p:IsA("BasePart") then
			p.CollisionGroup, p.Massless = group, true
			p.CanCollide = false
		end
	end
	-- Avatar parts are isolated from the road even if the Humanoid changes CanCollide.
	local body = bike.Coachwork
	for _, side in {"Left", "Right"} do
		for _, chain in {{"UpperArm", "Hand", "Grip"}, {"UpperLeg", "Foot", "Peg"}} do
			local root, tip = character:FindFirstChild(side .. chain[1]), character:FindFirstChild(side .. chain[2])
			if root and tip then
				local ik = Instance.new("IKControl")
				ik.Name, ik.Type = "Ride" .. side .. chain[2], Enum.IKControlType.Position
				ik.ChainRoot, ik.EndEffector, ik.Target = root, tip, body[side .. chain[3]]
				ik.SmoothTime, ik.Parent = 0.04, humanoid
			end
		end
	end
end

local function clearRide(state)
	for _, connection in state.connections do connection:Disconnect() end
	table.clear(state.connections)
	if state.humanoid then
		for _, ik in state.humanoid:GetChildren() do
			if ik:IsA("IKControl") and ik.Name:sub(1, 4) == "Ride" then ik:Destroy() end
		end
		state.humanoid = nil
	end
	if state.bike then state.bike:Destroy() end
	state.bike, state.lastPosition = nil, nil
end

function Bikes.start(onSample)
	local slots = {}
	if not PhysicsService:IsCollisionGroupRegistered(group) then PhysicsService:RegisterCollisionGroup(group) end
	local skidGroup = "GTMSkids"
	if not PhysicsService:IsCollisionGroupRegistered(skidGroup) then PhysicsService:RegisterCollisionGroup(skidGroup) end
	PhysicsService:CollisionGroupSetCollidable(group, group, false)
	PhysicsService:CollisionGroupSetCollidable(group, skidGroup, false)
	PhysicsService:CollisionGroupSetCollidable(group, "Default", false)
	PhysicsService:CollisionGroupSetCollidable(skidGroup, skidGroup, false)

	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "GTMBikes", workspace
	local action = Instance.new("RemoteEvent")
	action.Name, action.Parent = "GTMRideAction", ReplicatedStorage
	local templates = {}
	for key in Tuning.profiles do
		local model = BikeArt.build(key)
		for _, child in model:GetChildren() do
			if child:IsA("BasePart") and child.CanCollide then child.CollisionGroup = skidGroup end
		end
		local root = model.PrimaryPart
		local attachment = Instance.new("Attachment")
		attachment.Name, attachment.Parent = "DriveAttachment", root
		local drive = Instance.new("LinearVelocity")
		drive.Name, drive.Attachment0 = "Drive", attachment
		drive.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
		drive.RelativeTo = Enum.ActuatorRelativeTo.World
		drive.PrimaryTangentAxis, drive.SecondaryTangentAxis = Vector3.xAxis, Vector3.zAxis
		drive.ForceLimitsEnabled, drive.MaxForce, drive.Parent = true, 12500, root
		local gyro = Instance.new("AlignOrientation")
		gyro.Name, gyro.Attachment0 = "Steering", attachment
		gyro.Mode = Enum.OrientationAlignmentMode.OneAttachment
		gyro.MaxTorque, gyro.MaxAngularVelocity, gyro.Responsiveness = 65000, 9, 35
		gyro.Parent = root
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		templates[key] = model
	end
	local display = templates.Brasa:Clone()
	display.Name = "Caldera showroom · Brasa 650"
	display.PrimaryPart.Anchored = true
	display.Saddle.Disabled = true
	display:PivotTo(CFrame.new(31, 1.68, 141) * CFrame.Angles(0, math.rad(28), 0))
	display.Parent = workspace

	local function mount(player, state, character)
		state.generation += 1
		local generation = state.generation
		local humanoid = character:WaitForChild("Humanoid", 10)
		local torso = character:WaitForChild("HumanoidRootPart", 10)
		if not humanoid or not torso or humanoid.Health <= 0 or riders[player] ~= state
			or player.Character ~= character or generation ~= state.generation then return end
		clearRide(state)
		local key = Tuning.order[state.choice]
		local model = templates[key]:Clone()
		model.Name = tostring(player.UserId)
		model:SetAttribute("Build", key)
		model:SetAttribute("RiderId", player.UserId)
		BikeArt.finish(model, Tuning.finishes[state.finish])
		local start = CFrame.new(Tuning.spawnX[state.slot], 1.25, Tuning.garageZ)
		model:PivotTo(start)
		model.Parent = folder
		state.bike, state.humanoid = model, humanoid
		state.lastPosition, state.budget = start.Position, 35
		rigRider(character, humanoid, model)
		character:PivotTo(model.Saddle.CFrame * CFrame.new(0, 2.1, 0))
		humanoid.Sit = false
		-- Lean the torso from the saddle so the IK hands can reach the clip-ons.
		local function poseSeatWeld(joint)
			if joint:IsA("Weld") and joint.Name == "SeatWeld" then
				joint.C0 *= CFrame.Angles(math.rad(if key == "Solano" then -23 else -15), 0, 0)
			end
		end
		table.insert(state.connections, model.Saddle.ChildAdded:Connect(poseSeatWeld))
		model.Saddle:Sit(humanoid)
		model.PrimaryPart:SetNetworkOwner(player)
		player:SetAttribute("RideNumber", (player:GetAttribute("RideNumber") or 0) + 1)
		player:SetAttribute("BikeName", Tuning.profiles[key].name)
		player:SetAttribute("FinishName", Tuning.finishes[state.finish].name)
		table.insert(state.connections, character.DescendantAdded:Connect(function(part)
			if part:IsA("BasePart") then
				part.CollisionGroup, part.Massless, part.CanCollide = group, true, false
			end
		end))
		table.insert(state.connections, humanoid.Died:Connect(function()
			if state.bike == model then clearRide(state) end
		end))
	end

	local function add(player)
		if riders[player] then return end
		local slot = table.find(slots, false)
		if not slot then
			if #slots >= #Tuning.spawnX then return end
			slot = #slots + 1
		end
		slots[slot] = true
		local state = {slot = slot, choice = 1, finish = 1, generation = 0, connections = {}, nextAction = 0}
		riders[player] = state
		state.unlocked = creditMilestone(player)
		state.walletConnection = player:GetAttributeChangedSignal("Credits"):Connect(function()
			local count = creditMilestone(player)
			if count > state.unlocked then finishNotice(player, Tuning.finishes[count].name .. " paint unlocked") end
			state.unlocked = count
		end)
		state.characterConnection = player.CharacterAdded:Connect(function(character) mount(player, state, character) end)
		if player.Character then task.spawn(mount, player, state, player.Character) end
	end

	action.OnServerEvent:Connect(function(player, command)
		local state = riders[player]
		if not state or not state.bike or os.clock() < state.nextAction then return end
		if command == "paint" then
			state.nextAction = os.clock() + 0.32
			local count, nextFinish = creditMilestone(player)
			state.finish = state.finish % count + 1
			local finish = Tuning.finishes[state.finish]
			BikeArt.finish(state.bike, finish)
			player:SetAttribute("FinishName", finish.name)
			local hint = if nextFinish then string.format("  •  %s at %d CR", nextFinish.name, nextFinish.credits) else ""
			finishNotice(player, finish.name .. " paint" .. hint)
			return
		end
		if command ~= "cycle" and command ~= "recover" then return end
		state.nextAction = os.clock() + 1.5
		if command == "cycle" then state.choice = state.choice % #Tuning.order + 1 end
		if player.Character then mount(player, state, player.Character) end
	end)
	Players.PlayerAdded:Connect(add)
	Players.PlayerRemoving:Connect(function(player)
		local state = riders[player]
		if not state then return end
		state.characterConnection:Disconnect()
		state.walletConnection:Disconnect()
		clearRide(state)
		slots[state.slot], riders[player] = false, nil
	end)
	for _, player in Players:GetPlayers() do add(player) end

	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 0.1 then return end
		local delta = elapsed
		elapsed = 0
		for player, state in riders do
			local model = state.bike
			if not model then continue end
			local root = model.PrimaryPart
			local pos = root.Position
			local top = Tuning.profiles[Tuning.order[state.choice]].top
			local travel = (pos - state.lastPosition).Magnitude
			state.budget = math.min(45, state.budget + delta * (top + 20)) - travel
			local bad = Tuning.outOfBounds(pos.X, pos.Y, pos.Z) or state.budget < -5
			if bad then
				if player.Character then mount(player, state, player.Character) end
				continue
			end
			state.lastPosition = pos
			local humanoid = state.humanoid
			if humanoid and humanoid.Health > 0 and model.Saddle.Occupant ~= humanoid then
				-- A seat can become detached after Roblox rebuilds a player's avatar.
				model.Saddle:Sit(humanoid)
				if not root.Anchored then root:SetNetworkOwner(player) end
			end
			if model.Saddle.Occupant == humanoid then
				local velocity = root.AssemblyLinearVelocity
				onSample(player, pos, math.min(top + 10, Vector2.new(velocity.X, velocity.Z).Magnitude))
			end
		end
	end)
end

return Bikes
