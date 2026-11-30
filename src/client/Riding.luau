local CAS = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Tuning = require(ReplicatedStorage.GTM.Shared.RideTuning)
local Catalog = require(ReplicatedStorage.GTM.Shared.FleetCatalog)
local Piloting = require(script.Parent.FleetPiloting)

local Riding = {}
local player = Players.LocalPlayer
local accent = Color3.fromRGB(255, 188, 83)
local ink = Color3.fromRGB(24, 31, 36)
local pale = Color3.fromRGB(246, 237, 218)

local function touchControls(action, switchView, pressed)
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "GTM Road Controls", false, 4
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")
	local function button(label, anchorX, x, y, width, height, filled, held, activate)
		local b = Instance.new("TextButton")
		b.Name, b.Text = label, label
		b.AnchorPoint = Vector2.new(anchorX, 1)
		b.Position, b.Size = UDim2.new(anchorX, x, 1, y), UDim2.fromOffset(width, height)
		b.Font, b.TextSize = Enum.Font.GothamBold, if height > 32 then 15 else 10
		b.TextColor3, b.BackgroundColor3 = if filled then ink else pale, if filled then accent else ink
		b.BackgroundTransparency, b.BorderSizePixel = 0.13, 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius, corner.Parent = UDim.new(0, 8), b
		local outline = Instance.new("UIStroke")
		outline.ApplyStrokeMode, outline.Transparency = Enum.ApplyStrokeMode.Border, 0.56
		outline.Color, outline.Parent = if filled then accent else pale, b
		b.Parent = gui
		if activate then b.Activated:Connect(activate) end
		if held then
			b.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
					pressed[input] = held
					b.BackgroundTransparency = 0
				end
			end)
			b.InputEnded:Connect(function(input)
				pressed[input] = nil
				b.BackgroundTransparency = 0.13
			end)
		end
	end
	button("‹", 0, 10, -12, 48, 48, false, "left")
	button("›", 0, 64, -12, 48, 48, false, "right")
	button("BRAKE", 1, -76, -12, 58, 48, false, "brake")
	button("GAS", 1, -12, -12, 58, 48, true, "gas")
	button("VIEW", 0, 10, -67, 48, 25, false, nil, switchView)
	button("PAINT", 0, 64, -67, 48, 25, false, nil, function() action:FireServer("paint") end)
	button("BIKE", 1, -12, -67, 58, 25, false, nil, function() action:FireServer("cycle") end)
	button("RESET", 1, -76, -67, 58, 25, false, nil, function() action:FireServer("recover") end)
	button("EXIT", 0, 10, -97, 48, 26, false, nil, function() action:FireServer("exit") end)
	button("UP", 1, -12, -97, 58, 26, false, "up")
	button("DOWN", 1, -76, -97, 58, 26, false, "down")
	return gui
end

function Riding.start()
	local folder = workspace:WaitForChild("GTMBikes")
	local action = ReplicatedStorage:WaitForChild("GTMRideAction")
	local parts = {}
	local animated, nearby = {}, {}
	local untilRefresh = 0
	local own, cameraForward
	local speed, steer, yaw, hudTimer = 0, 0, 0, 0
	local pressed, keys = {}, {}
	local analog, leftTrigger, rightTrigger = 0, 0, 0
	local view = 1 -- chase, look back, and side profile
	local ray = RaycastParams.new()
	ray.FilterType, ray.RespectCanCollide = Enum.RaycastFilterType.Exclude, true
	local groundProbe = RaycastParams.new()
	groundProbe.FilterType, groundProbe.RespectCanCollide = Enum.RaycastFilterType.Include, true
	groundProbe.FilterDescendantsInstances = {workspace:WaitForChild("City")}
	local function switchView() view = view % 3 + 1 end
	local touch = touchControls(action, switchView, pressed)
	local function updateTouch()
		local role=player:GetAttribute("VehicleRole")
		touch.Enabled = UIS.PreferredInput == Enum.PreferredInput.Touch and player:GetAttribute("GulfPhoneOpen")~=true and (role=="Driver" or role=="Passenger")
		for _,b in touch:GetChildren() do
			if b:IsA("TextButton") then
				b.Visible=if b.Name=="UP" or b.Name=="DOWN" then role=="Driver" and player:GetAttribute("VehicleKey")=="Helicopter"
					else role=="Driver" or b.Name=="EXIT"
			end
		end
	end
	UIS:GetPropertyChangedSignal("PreferredInput"):Connect(updateTouch)
	player:GetAttributeChangedSignal("VehicleRole"):Connect(updateTouch)
	player:GetAttributeChangedSignal("VehicleKey"):Connect(updateTouch)
	player:GetAttributeChangedSignal("GulfPhoneOpen"):Connect(updateTouch)
	updateTouch()

	local noticeGui = Instance.new("ScreenGui")
	noticeGui.Name, noticeGui.ResetOnSpawn, noticeGui.DisplayOrder = "GTM Garage Messages", false, 5
	noticeGui.Parent = player.PlayerGui
	local notice = Instance.new("TextLabel")
	notice.Name, notice.AnchorPoint = "Paint", Vector2.new(0.5, 0.5)
	notice.Position, notice.Size = UDim2.fromScale(0.5, 0.36), UDim2.new(0.85, 0, 0, 29)
	notice.TextSize, notice.Font = 13, Enum.Font.GothamBold
	notice.BackgroundColor3, notice.BackgroundTransparency = ink, 0.10
	notice.TextColor3, notice.BorderSizePixel, notice.Visible, notice.Parent = accent, 0, false, noticeGui
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize, limit.Parent = Vector2.new(335, 29), notice
	local radius = Instance.new("UICorner")
	radius.CornerRadius, radius.Parent = UDim.new(0, 6), notice
	player:GetAttributeChangedSignal("GarageNoticeNumber"):Connect(function()
		local serial = player:GetAttribute("GarageNoticeNumber")
		notice.Text, notice.Visible = player:GetAttribute("GarageNotice") or "", true
		task.delay(2.6, function()
			if serial == player:GetAttribute("GarageNoticeNumber") then notice.Visible = false end
		end)
	end)

	local function release()
		table.clear(pressed)
		table.clear(keys)
		analog, leftTrigger, rightTrigger = 0, 0, 0
	end
	UIS.WindowFocusReleased:Connect(release)
	player:GetAttributeChangedSignal("GulfPhoneOpen"):Connect(release)
	UIS.TextBoxFocused:Connect(release)
	GuiService.MenuOpened:Connect(release)
	UIS.InputEnded:Connect(function(input) pressed[input] = nil end)
	-- Suppress Roblox's walking thumbstick and jump button for a mounted character.
	task.spawn(function()
		local module = player.PlayerScripts:WaitForChild("PlayerModule", 12)
		if module then
			local controls=require(module):GetControls()
			local function roleChanged()
				release()
				if player:GetAttribute("VehicleRole")=="Driver" or player:GetAttribute("VehicleRole")=="Passenger" then controls:Disable() else controls:Enable() end
			end
			player:GetAttributeChangedSignal("VehicleRole"):Connect(roleChanged)
			roleChanged()
		end
	end)

	local function binding(name, handler, ...)
		CAS:BindActionAtPriority("GTM_" .. name, function(_, state, input)
			if UIS:GetFocusedTextBox() or GuiService.MenuIsOpen or player:GetAttribute("GulfPhoneOpen") then return Enum.ContextActionResult.Pass end
			local role=player:GetAttribute("VehicleRole")
			if name=="exit" then
				if role~="Driver" and role~="Passenger" then return Enum.ContextActionResult.Pass end
			elseif role~="Driver" and not (name=="recover" and input.KeyCode==Enum.KeyCode.R) then return Enum.ContextActionResult.Pass end
			if (name=="up" or name=="down") and player:GetAttribute("VehicleKey")~="Helicopter" then return Enum.ContextActionResult.Pass end
			handler(state, input)
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value + 1, ...)
	end
	local function digital(name, ...)
		binding(name, function(state, input)
			keys[input.KeyCode] = if state == Enum.UserInputState.Begin then name else nil
		end, ...)
	end
	digital("gas", Enum.KeyCode.W, Enum.KeyCode.Up)
	digital("brake", Enum.KeyCode.S, Enum.KeyCode.Down)
	digital("up", Enum.KeyCode.ButtonR1)
	digital("down", Enum.KeyCode.LeftControl, Enum.KeyCode.ButtonL1)
	binding("space",function(state,input)
		keys[input.KeyCode]=if state==Enum.UserInputState.Begin then (if player:GetAttribute("VehicleKey")=="Helicopter" then "up" else "brake") else nil
	end,Enum.KeyCode.Space)
	digital("left", Enum.KeyCode.A, Enum.KeyCode.Left)
	digital("right", Enum.KeyCode.D, Enum.KeyCode.Right)
	binding("analog", function(state, input)
		local active = state ~= Enum.UserInputState.End and state ~= Enum.UserInputState.Cancel
		local pos = input.Position
		if input.KeyCode == Enum.KeyCode.Thumbstick1 then
			analog = if active and math.abs(pos.X) > 0.12 then pos.X else 0
		elseif input.KeyCode == Enum.KeyCode.ButtonR2 then
			rightTrigger = if active then math.clamp(pos.Z, 0, 1) else 0
		else
			leftTrigger = if active then math.clamp(pos.Z, 0, 1) else 0
		end
	end, Enum.KeyCode.Thumbstick1, Enum.KeyCode.ButtonR2, Enum.KeyCode.ButtonL2)
	binding("cycle", function(state)
		if state == Enum.UserInputState.Begin then action:FireServer("cycle") end
	end, Enum.KeyCode.F, Enum.KeyCode.DPadUp)
	binding("paint", function(state)
		if state == Enum.UserInputState.Begin then action:FireServer("paint") end
	end, Enum.KeyCode.V, Enum.KeyCode.ButtonB)
	binding("recover", function(state)
		if state == Enum.UserInputState.Begin then action:FireServer("recover") end
	end, Enum.KeyCode.R, Enum.KeyCode.ButtonX)
	binding("exit",function(state)
		if state==Enum.UserInputState.Begin then action:FireServer("exit") end
	end,Enum.KeyCode.X,Enum.KeyCode.DPadLeft)
	binding("camera", function(state)
		if state == Enum.UserInputState.Begin then switchView() end
	end, Enum.KeyCode.C, Enum.KeyCode.ButtonR3)

	local function attach(model)
		if not model:IsA("Model") or parts[model] then return end
		local root = model:WaitForChild("Chassis", 8)
		if not root or model.Parent ~= folder or parts[model] then return end
		local spec=Catalog[model:GetAttribute("Build")]
		local body=if spec then nil else model:WaitForChild("Coachwork",8)
		local bank=if body then root:WaitForChild("Bank",8) else nil
		local front=if body then body:WaitForChild("FrontWheel",8) else nil
		local rear=if body then body:WaitForChild("RearWheel",8) else nil
		local drive, gyro = root:WaitForChild("Drive", 8), root:WaitForChild("Steering", 8)
		local saddle, passenger=model:WaitForChild("Saddle",8),model:WaitForChild("Passenger1",8)
		local driverPrompt=saddle and saddle:WaitForChild("TakeControls",8)
		local passPrompt=passenger and passenger:WaitForChild("RideAlong",8)
		if (not spec and (not bank or not front or not rear)) or not drive or not gyro or not driverPrompt or not passPrompt
			or model.Parent ~= folder or parts[model] then return end
		local sound = Instance.new("Sound")
		local recording = if not spec then "134638037198140" elseif spec.mode=="air" then "18630771616"
			elseif spec.mode=="water" then "9112780932" else "75304358280015"
		sound.Name, sound.SoundId = "Motor", "rbxassetid://"..recording
		sound.Looped, sound.Volume = true, 0.16
		sound.RollOffMinDistance, sound.RollOffMaxDistance = 5, 65
		sound.Parent = root
		local motors={}
		if spec then for _,j in root:GetChildren() do
			if j:IsA("Motor6D") then table.insert(motors,{motor=j,base=j.C0,front=j.Name:sub(1,5)=="Front"}) end
		end end
		local item = {
			model = model, root = root, drive = drive, gyro = gyro, bank = bank, front = front, rear = rear,
			bankBase = bank and bank.C0, frontBase = front and front.C0, rearBase = rear and rear.C0, angle = 0, lean = 0,
			profile = spec or Tuning.profiles[model:GetAttribute("Build")] or Tuning.profiles.Solano, motors=motors,
			sound = sound, lastForward = root.CFrame.LookVector, normal = Vector3.yAxis, targetNormal = Vector3.yAxis,
			probeTime = 0, gridRevision = 0,
			driverPrompt = driverPrompt, passPrompt = passPrompt,
		}
		parts[model] = item
	end
	folder.ChildAdded:Connect(function(model) task.spawn(attach, model) end)
	folder.ChildRemoved:Connect(function(model)
		local item = parts[model]
		if item and own == item then
			own, cameraForward = nil, nil
			player:SetAttribute("RideSpeed", 0)
			local cam = workspace.CurrentCamera
			if cam then cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, 70 end
		end
		parts[model] = nil
	end)
	for _, model in folder:GetChildren() do task.spawn(attach, model) end

	RunService.PreSimulation:Connect(function(delta)
		local dt = math.clamp(delta, 0.001, 0.10)
		local active=if player:GetAttribute("VehicleRole")=="Driver" then folder:FindFirstChild(tostring(player.UserId)) else nil
		local current=if active then parts[active] else nil
		if own~=current then
			own,speed,steer,cameraForward=current,0,0,nil
			player:SetAttribute("RideSpeed",0)
			if own then
				local forward=own.root.CFrame.LookVector
				yaw=math.atan2(-forward.X,-forward.Z)
				ray.FilterDescendantsInstances=if player.Character then {folder,player.Character} else {folder}
			elseif workspace.CurrentCamera then
				workspace.CurrentCamera.CameraType=Enum.CameraType.Custom
				workspace.CurrentCamera.FieldOfView=70
			end
		end
		if own then
			local gas, brake, left, right, climb = rightTrigger, leftTrigger, 0, 0, 0
			for _, inputs in {keys, pressed} do
				for _, value in inputs do
					if value == "gas" then gas = 1 elseif value == "brake" then brake = 1
					elseif value == "left" then left = 1 elseif value == "right" then right = 1
					elseif value=="up" then climb+=1 elseif value=="down" then climb-=1 end
				end
			end
			local root = own.root
			local revision = own.model:GetAttribute("GridRevision") or 0
			if revision ~= own.gridRevision or root.Anchored then
				own.gridRevision = revision
				speed, steer, yaw = 0, 0, own.model:GetAttribute("GridYaw") or 0
			end
			if root.Anchored or own.model:GetAttribute("GridLocked") then gas, brake, left, right = 0, 0, 0, 0 end
			local measured = root.AssemblyLinearVelocity:Dot(root.CFrame.LookVector)
			if math.abs(measured) + 12 < math.abs(speed) then
				speed += (measured - speed) * math.min(1, delta * 9)
			end
			steer += (math.clamp(analog + right - left, -1, 1) - steer) * (1 - math.exp(-9 * dt))
			local heading = CFrame.Angles(0, yaw, 0).LookVector
			own.probeTime -= dt
			if own.probeTime <= 0 and (own.profile.mode==nil or own.profile.mode=="road") then
				own.probeTime = 0.05
				local sum = Vector3.zero
				for _, distance in {-2.1, 2.1} do
					local hit = workspace:Raycast(root.Position + heading * distance + Vector3.yAxis * 1.25, -Vector3.yAxis * 5.25, groundProbe)
					if hit and hit.Normal.Y > 0.78 then sum += hit.Normal end
				end
				own.targetNormal = if sum.Magnitude > 0.1 then sum.Unit else Vector3.yAxis
			end
			own.normal = own.normal:Lerp(own.targetNormal, 1 - math.exp(-11 * dt)).Unit
			local grade = -heading:Dot(own.normal) / own.normal.Y
			local turn
			speed, turn = Tuning.step(own.profile, speed, steer, gas, brake, dt, grade,ReplicatedStorage.GTM:GetAttribute("LocalWetness"))
			if own.profile.mode=="air" then turn=steer*own.profile.turn end
			yaw -= turn * dt
			heading = CFrame.Angles(0, yaw, 0).LookVector
			speed=Piloting.velocity(own,heading,speed,steer,math.clamp(climb,-1,1),dt,groundProbe)
			hudTimer += delta
			if hudTimer >= 0.1 then
				hudTimer = 0
				player:SetAttribute("RideSpeed", math.floor(Vector2.new(root.AssemblyLinearVelocity.X, root.AssemblyLinearVelocity.Z).Magnitude + 0.5))
			end
		end

		untilRefresh -= dt
		if untilRefresh <= 0 and workspace.CurrentCamera then
			untilRefresh = 0.22
			table.clear(nearby)
			table.clear(animated)
			local cameraPos=workspace.CurrentCamera.Focus.Position
			local humanoid=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			local seated=humanoid and humanoid.SeatPart and humanoid.SeatPart.Parent
			for _,item in parts do
				local same=seated==item.model
				local drivePrompt=not same or (player:GetAttribute("VehicleRole")=="Passenger")
				if item.driverPrompt.Enabled~=drivePrompt then item.driverPrompt.Enabled=drivePrompt end
				if item.passPrompt.Enabled==same then item.passPrompt.Enabled=not same end
				item.distance=if item==own then -1 else (item.root.Position-cameraPos).Magnitude
				if item.distance<240 and item.model:GetAttribute("RiderId")~=nil then table.insert(nearby,item)
				elseif item.sound.IsPlaying then item.sound:Stop() end
			end
			table.sort(nearby,function(a,b) return a.distance<b.distance end)
			for i,item in nearby do
				-- Every vehicle still replicates its physical pose. Limit decorative joints
				-- and nearby audio separately when a large group gathers in the same block.
				if i<=14 then table.insert(animated,item) end
				if i<=8 and item.distance<70 then
					if not item.sound.Playing then item.sound:Play() end
				elseif item.sound.IsPlaying then item.sound:Stop() end
			end
		end
		for _,item in animated do
			if not item.model.Parent then continue end
			local root=item.root
			local forward = root.CFrame.LookVector
			local vel = root.AssemblyLinearVelocity:Dot(forward)
			if item.profile.mode then Piloting.animate(item,dt,vel,if item==own then steer else -root.AssemblyAngularVelocity.Y);continue end
			local yawRate = math.atan2(item.lastForward:Cross(forward).Y, item.lastForward:Dot(forward)) / dt
			item.lastForward = forward
			local lean = math.clamp(yawRate * vel * 0.007, -0.57, 0.57)
			item.lean += (lean - item.lean) * (1 - math.exp(-6.5 * dt))
			item.angle = (item.angle - vel * dt / Tuning.wheelRadius) % (2 * math.pi)
			item.bank.C0 = item.bankBase * CFrame.Angles(0, 0, item.lean)
			local spin = CFrame.Angles(item.angle, 0, 0)
			item.front.C0 = item.frontBase * CFrame.Angles(0, math.clamp(yawRate * 0.12, -0.28, 0.28), 0) * spin
			item.rear.C0 = item.rearBase * spin
			local n = math.abs(vel)
			local geared = if n < 16 then n / 24 else 0.48 + math.min(n, item.profile.top - 0.001) % 24 / 55
			local pitch = (if item.profile == Tuning.profiles.Brasa then 0.82 elseif item.profile == Tuning.profiles.Sierra then 0.88 else 0.95) + geared
			item.sound.PlaybackSpeed += (pitch - item.sound.PlaybackSpeed) * math.min(1, dt * 6)
		end
	end)

	RunService:BindToRenderStep("GTM_Chase", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local cam = workspace.CurrentCamera
		if not own or not cam then return end
		local root = own.root
		local forward = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		if forward.Magnitude < 0.01 then return end
		forward = forward.Unit
		local blend = 1 - math.exp(-dt * 8)
		local smooth = if cameraForward then cameraForward:Lerp(forward, blend) else forward
		cameraForward = if smooth.Magnitude > 0.01 then smooth.Unit else forward
		local ratio = math.min(math.abs(speed) / own.profile.top, 1)
		local extra=own.profile.radius or 0
		local focus = root.Position + Vector3.new(0, 2+extra*0.12, 0)
		local lookAhead = if view == 2 then -2 elseif view == 3 then 0.6 else 2.4 + 2 * ratio
		local target = focus + cameraForward * lookAhead
		local right = cameraForward:Cross(Vector3.yAxis)
		local desired = if view == 3 then focus + right * (9.8+extra) - cameraForward * 4.0 + Vector3.new(0, 2.0+extra*0.18, 0)
			elseif view == 2 then focus + cameraForward * (9+extra) + Vector3.new(0, 2.9+extra*0.2, 0)
			else focus - cameraForward * (11.5 + extra + 2.5 * ratio) + Vector3.new(0, 4.2+extra*0.26, 0)
		local hit = workspace:Raycast(focus, desired - focus, ray)
		if hit then desired = hit.Position + hit.Normal * 0.45 end
		if (desired - target).Magnitude < 0.08 then return end
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame, cam.Focus = CFrame.lookAt(desired, target), CFrame.new(target)
		cam.FieldOfView += ((if view == 3 then 56 else 64 + ratio * 11) - cam.FieldOfView) * blend
	end)
end

return Riding
