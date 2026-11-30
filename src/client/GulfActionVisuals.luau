local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local Debris = game:GetService("Debris")
local Tween = game:GetService("TweenService")
local UI = require(script.Parent.RiderUI)
local Visuals = {}
local palette = { coral = UI.orange, aqua = UI.teal, gold = Color3.fromRGB(249, 193, 82) }
local function shape(parent, name, size, frame, color, shapeType, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = frame
	p.Color = color
	p.Shape = shapeType or Enum.PartType.Block
	p.Material = material or Enum.Material.Neon
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Parent = parent
	return p
end
function Visuals.new(gui)
	local localPlayer = Players.LocalPlayer
	local scene = Instance.new("Folder")
	scene.Name = "LocalActionEffects"
	scene.Parent = workspace
	local marker = Instance.new("Folder")
	marker.Name = "StoryGuide"
	marker.Parent = scene
	local rotors = {}
	local function rotor(obj)
		if obj:IsA("Motor6D") and obj.Name == "Rotor" then
			rotors[obj] = true
		end
	end
	local action = workspace:WaitForChild("GulfActionScene")
	for _, item in action:GetDescendants() do
		rotor(item)
	end
	action.DescendantAdded:Connect(rotor)
	action.DescendantRemoving:Connect(function(item)
		rotors[item] = nil
	end)
	local bandA = UI.frame(gui, "TopLetterbox", UI.deep, UDim2.new(), UDim2.new(1, 0, 0, 12))
	local bandB = UI.frame(gui, "BottomLetterbox", UI.deep, UDim2.new(0, 0, 1, -12), UDim2.new(1, 0, 0, 12))
	bandA.Visible = false
	bandB.Visible = false
	local cut
	local api = {}
	local hidden = {}
	function api.down(model)
		if typeof(model) ~= "Instance" or not model:IsA("Model") or not model.PrimaryPart then
			return
		end
		local clone = model:Clone()
		clone.Name = "Prism knockout"
		clone.Parent = scene
		local body = clone.PrimaryPart
		local endPose = body.CFrame * CFrame.new(0, 0.3, 0) * CFrame.Angles(math.rad(78), 0.16, 0)
		Tween:Create(body, TweenInfo.new(0.34, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = endPose })
			:Play()
		for _, obj in model:GetDescendants() do
			if obj:IsA("BasePart") then
				obj.LocalTransparencyModifier = 1
			end
		end
		hidden[model] = os.clock() + 2
		task.delay(0.33, function()
			for _, obj in clone:GetDescendants() do
				if obj:IsA("BasePart") then
					Tween:Create(obj, TweenInfo.new(0.4), { Transparency = 1 }):Play()
				end
			end
		end)
		Debris:AddItem(clone, 0.85)
	end
	function api.ink(a, b, key)
		local c = palette[key] or UI.teal
		local delta = b - a
		if delta.Magnitude > 0.04 then
			local trail =
				shape(scene, "Ink streak", Vector3.new(0.09, 0.09, delta.Magnitude), CFrame.lookAt((a + b) / 2, b), c)
			trail.Transparency = 0.22
			Debris:AddItem(trail, 0.11)
		end
		local splash = shape(scene, "Color pop", Vector3.new(1.45, 1.45, 1.45), CFrame.new(b), c, Enum.PartType.Ball)
		splash.Transparency = 0.30
		local pop = Instance.new("Sound")
		pop.Name = "Ink impact"
		pop.SoundId = "rbxasset://sounds/impact_water.mp3"
		pop.Volume = if key == "aqua" then 0.24 else 0.16
		pop.PlaybackSpeed = if key == "gold" then 1.2 elseif key == "aqua" then 1.55 else 1.9
		pop.RollOffMinDistance, pop.RollOffMaxDistance = 7, 90
		pop.Parent = splash
		pop:Play()
		Debris:AddItem(splash, 0.23)
		for n = 1, 3 do
			local offset = Vector3.new(math.cos(n * 2.1) * 0.95, 0.24 * n, math.sin(n * 2.1) * 0.84)
			local spark =
				shape(scene, "Ink drop", Vector3.new(0.43, 0.43, 0.43), CFrame.new(b + offset), c, Enum.PartType.Ball)
			Debris:AddItem(spark, 0.23)
		end
	end
	function api.mark(stage, number)
		marker:ClearAllChildren()
		if not stage then
			return
		end
		local water = stage.kind == "water"
		local y = if water then -6.4 elseif stage.x > 350 then 1.15 else 0.4
		local pivot = Vector3.new(stage.x, y, stage.z)
		if water then
			for _, direction in { -1, 1 } do
				local p = pivot + Vector3.xAxis * direction * 18
				shape(
					marker,
					"Float",
					Vector3.new(3.2, 3.2, 3.2),
					CFrame.new(p + Vector3.yAxis),
					if direction < 0 then UI.orange else UI.teal,
					Enum.PartType.Ball
				)
				shape(marker, "Buoy pole", Vector3.new(0.29, 6, 0.29), CFrame.new(p + Vector3.yAxis * 3.9), UI.cream)
				shape(
					marker,
					"Pennant",
					Vector3.new(2.8, 1.4, 0.15),
					CFrame.new(p + Vector3.new(1.35, 6, 0)),
					if direction < 0 then UI.orange else UI.teal
				)
			end
		else
			local radius = math.min((stage.radius or 22) * 0.78, 13)
			for i = 0, 11 do
				local a = i * math.pi / 6
				shape(
					marker,
					"Waymark",
					Vector3.new(radius * 0.36, 0.12, 0.37),
					CFrame.new(pivot + Vector3.new(math.sin(a) * radius, 0.1, math.cos(a) * radius))
						* CFrame.Angles(0, a, 0),
					UI.teal
				)
			end
		end
		local labelPart = shape(marker, "Objective", Vector3.one, CFrame.new(pivot + Vector3.yAxis * 6.4), UI.teal)
		labelPart.Transparency = 1
		local billboard = Instance.new("BillboardGui")
		billboard.Adornee = labelPart
		billboard.Size = UDim2.fromOffset(55, 27)
		billboard.MaxDistance = 165
		billboard.AlwaysOnTop = true
		billboard.Parent = labelPart
		local flag = UI.frame(billboard, "Tag", UI.deep, UDim2.fromOffset(3, 2), UDim2.new(1, -6, 1, -4))
		local t = UI.text(
			flag,
			"Index",
			string.format("◆ %02d", number),
			UDim2.new(),
			UDim2.fromScale(1, 1),
			UI.bold,
			13,
			UI.teal
		)
		t.TextXAlignment = Enum.TextXAlignment.Center
	end
	function api.cut(stage)
		local char = localPlayer.Character
		local body = char and char:FindFirstChild("HumanoidRootPart")
		if not body or body.AssemblyLinearVelocity.Magnitude > 8 or not workspace.CurrentCamera then
			return
		end
		local focus = Vector3.new(stage.x, if stage.kind == "water" then -2 else 3, stage.z)
		cut = {
			at = os.clock(),
			focus = focus,
			previous = workspace.CurrentCamera.CameraType,
			previousFrame = workspace.CurrentCamera.CFrame,
		}
		bandA.Visible = true
		bandB.Visible = true
	end
	function api.endCut()
		if not cut then
			return
		end
		local camera = workspace.CurrentCamera
		if camera then
			camera.CameraType = cut.previous
			camera.CFrame = cut.previousFrame
		end
		cut = nil
		bandA.Visible = false
		bandB.Visible = false
	end
	Input.InputBegan:Connect(function(_, processed)
		if not processed and cut and os.clock() - cut.at > 0.18 then
			api.endCut()
		end
	end)
	Run:BindToRenderStep("GulfActionVisuals", Enum.RenderPriority.Last.Value, function()
		local now = os.clock()
		for model, untilTime in hidden do
			local index = model:GetAttribute("PrismIndex") or 1
			local mask = localPlayer:GetAttribute("StoryPaintMask") or 0
			if not model.Parent or (now > untilTime and bit32.band(mask, bit32.lshift(1, index - 1)) == 0) then
				if model.Parent then
					for _, obj in model:GetDescendants() do
						if obj:IsA("BasePart") then
							obj.LocalTransparencyModifier = 0
						end
					end
				end
				hidden[model] = nil
			end
		end
		if next(rotors) then
			local spin = CFrame.Angles(0, now * 19, 0)
			for joint in rotors do
				joint.Transform = spin
			end
		end
		if cut then
			local t = (now - cut.at) / 1.6
			if t >= 1 then
				api.endCut()
				return
			end
			local eye = cut.focus + Vector3.new(-27 + t * 7, 14 - t * 2, 29 - t * 3)
			local cam = workspace.CurrentCamera
			if cam then
				cam.CameraType = Enum.CameraType.Scriptable
				cam.CFrame = CFrame.lookAt(eye, cut.focus)
			end
		end
	end)
	return api
end
return Visuals
