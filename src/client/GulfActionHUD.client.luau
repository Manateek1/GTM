local Players = game:GetService("Players")
local Storage = game:GetService("ReplicatedStorage")
local Input = game:GetService("UserInputService")
local Gui = game:GetService("GuiService")
local Run = game:GetService("RunService")
local UI = require(script.Parent.RiderUI)
local Visuals = require(script.Parent.GulfActionVisuals)
local shared = Storage:WaitForChild("GTM"):WaitForChild("Shared")
local stories = require(shared:WaitForChild("GulfStories"))
local rules = require(shared:WaitForChild("GulfActionRules"))
local remote = Storage.GTM:WaitForChild("Events"):WaitForChild("GulfAction")
local p = Players.LocalPlayer
local ids = {}
for i, s in stories do
	ids[s.id] = i
end

local screen = Instance.new("ScreenGui")
screen.Name = "GTM_Action"
screen.ResetOnSpawn = false
screen.DisplayOrder = 12
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screen.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
screen.Parent = p:WaitForChild("PlayerGui")
local openBoard = Instance.new("BindableEvent")
openBoard.Name = "OpenBoard"
openBoard.Parent = screen
local openWheel = Instance.new("BindableEvent")
openWheel.Name = "OpenWheel"
openWheel.Parent = screen
local root = UI.frame(screen, "SafeArea", UI.deep, UDim2.new(), UDim2.fromScale(1, 1))
root.BackgroundTransparency = 1
local vis = Visuals.new(root)
local function label(parent, name, value, x, y, w, h, size, color, font)
	return UI.text(
		parent,
		name,
		value,
		UDim2.fromOffset(x, y),
		w and UDim2.fromOffset(w, h) or UDim2.new(1, -2 * x, 0, h),
		font or UI.bold,
		size,
		color
	)
end
local function button(parent, name, caption, color, textColor)
	local b = UI.button(parent, name, color, textColor)
	b.Text = caption
	b.Selectable = true
	return b
end
local function center(frame, w, h)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.49)
	frame.Size = UDim2.fromOffset(w, h)
end

local heat = UI.panel(root, "Wanted")
heat.AnchorPoint = Vector2.new(1, 0)
heat.Visible = false
local stars = label(heat, "Stars", "", 8, 1, nil, 24, 19, UI.orange, UI.heavy)
local bounty = label(heat, "Bounty", "", 8, 24, nil, 16, 10, UI.cream, UI.mono)
local brief = UI.panel(root, "Story")
brief.Visible = false
local briefType = label(brief, "Series", "", 10, 4, nil, 16, 10, UI.teal)
local objective = label(brief, "Objective", "", 10, 22, nil, 24, 17, UI.cream, UI.heavy)
local distance = label(brief, "Subtitle", "", 10, 48, nil, 19, 11, UI.sand, UI.mono)
local use = button(brief, "Use", "Interact", UI.teal, UI.deep)
use.Position = UDim2.new(0, 7, 1, -33)
use.Size = UDim2.new(1, -14, 0, 28)
local paletteFrame = UI.frame(brief, "Cipher", UI.deep, UDim2.new(0, 7, 1, -33), UDim2.new(1, -14, 0, 28))
paletteFrame.BackgroundTransparency = 1
local tiles = {}
for i, k in { "coral", "aqua", "gold" } do
	local b =
		button(paletteFrame, k, string.upper(k), ({ UI.orange, UI.teal, Color3.fromRGB(249, 193, 82) })[i], UI.deep)
	b.Position = UDim2.fromScale((i - 1) / 3, 0)
	b.Size = UDim2.new(1 / 3, -2, 1, 0)
	b.TextSize = 11
	b.Activated:Connect(function()
		remote:FireServer("interact", k)
	end)
	tiles[i] = b
end

local subtitle = UI.panel(root, "Dialogue")
subtitle.AnchorPoint = Vector2.new(0.5, 1)
subtitle.Visible = false
local subtitleText = label(subtitle, "Line", "", 8, 2, nil, 36, 13, UI.cream)
subtitleText.TextWrapped = true
subtitleText.TextTruncate = Enum.TextTruncate.None
subtitleText.TextXAlignment = Enum.TextXAlignment.Center
local reticle = label(root, "Aim", "+", 0, 0, 26, 26, 22, UI.cream, UI.body)
reticle.AnchorPoint = Vector2.new(0.5, 0.5)
reticle.Position = UDim2.fromScale(0.5, 0.5)
reticle.TextXAlignment = Enum.TextXAlignment.Center
reticle.Visible = false
reticle.TextStrokeTransparency = 0.24
reticle.TextStrokeColor3 = UI.deep
local touchBar = UI.frame(root, "TagControls", UI.deep, UDim2.new(), UDim2.fromOffset(132, 34))
touchBar.AnchorPoint = Vector2.new(1, 1)
touchBar.BackgroundTransparency = 1
touchBar.Position = UDim2.new(1, -8, 1, -113)
local fire = button(touchBar, "Fire", "FIRE", UI.orange, UI.deep)
fire.Size = UDim2.fromOffset(65, 34)
local kit = button(touchBar, "Kit", "KIT", UI.ink, UI.cream)
kit.Position = UDim2.fromOffset(69, 0)
kit.Size = UDim2.fromOffset(60, 34)

local board = UI.panel(root, "StoryBoard")
board.Visible = false
board.ZIndex = 10
local boardTitle = label(board, "Title", "Gulf story board", 12, 5, nil, 30, 24, UI.cream, UI.heavy)
local close = button(board, "Close", "×", UI.line, UI.cream)
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -8, 0, 7)
close.Size = UDim2.fromOffset(31, 28)
local list = Instance.new("ScrollingFrame")
list.Name = "CaseFiles"
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Position = UDim2.fromOffset(9, 43)
list.Size = UDim2.new(1, -18, 1, -139)
list.ScrollBarThickness = 4
list.ScrollBarImageColor3 = UI.teal
list.CanvasSize = UDim2.fromOffset(0, #stories * 40)
list.Parent = board
local rows = {}
for i, s in stories do
	local row = button(list, s.id, "", UI.line, UI.cream)
	row.Position = UDim2.fromOffset(0, (i - 1) * 40)
	row.Size = UDim2.new(1, -5, 0, 37)
	label(row, "Title", s.title, 9, 0, nil, 21, 15, UI.cream)
	label(row, "Series", s.series, 9, 19, nil, 14, 9, UI.teal, UI.mono)
	rows[i] = row
end
local preview = label(board, "Brief", "", 12, 0, nil, 38, 12, UI.sand, UI.body)
preview.Position = UDim2.new(0, 12, 1, -89)
preview.TextWrapped = true
preview.TextTruncate = Enum.TextTruncate.None
preview.TextYAlignment = Enum.TextYAlignment.Top
local start = button(board, "Accept", "Start story", UI.orange, UI.deep)
start.Position = UDim2.new(0, 9, 1, -45)
start.Size = UDim2.new(1, -18, 0, 35)

local wheel = UI.panel(root, "KitWheel")
wheel.Visible = false
wheel.ZIndex = 10
local whTitle = label(wheel, "Title", "Tag kit", 0, 7, nil, 24, 19, UI.cream, UI.heavy)
whTitle.TextXAlignment = Enum.TextXAlignment.Center
local wheelClose = button(wheel, "Close", "×", UI.line, UI.cream)
wheelClose.Position = UDim2.new(1, -36, 0, 7)
wheelClose.Size = UDim2.fromOffset(29, 25)
local centerKit = label(wheel, "Equipped", "", 0, 86, nil, 27, 12, UI.sand)
centerKit.TextXAlignment = Enum.TextXAlignment.Center
local wheelButtons = {}
for i, key in rules.order do
	local b =
		button(wheel, key, rules.markers[key].title, ({ UI.orange, UI.teal, Color3.fromRGB(249, 193, 82) })[i], UI.deep)
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Size = UDim2.fromOffset(102, 40)
	b.TextSize = 12
	b.Position = ({ UDim2.fromScale(0.5, 0.31), UDim2.fromScale(0.73, 0.72), UDim2.fromScale(0.27, 0.72) })[i]
	wheelButtons[i] = b
end

local selection, subUntil, aiming = 1, 0, false
local active, stage, step
local lastStamp = ""
local function modal()
	return board.Visible or wheel.Visible
end
local function closeAll()
	board.Visible = false
	wheel.Visible = false
	if Gui.SelectedObject and Gui.SelectedObject:IsDescendantOf(root) then
		Gui.SelectedObject = nil
	end
end
local function notice(line, seconds)
	subtitleText.Text = line
	subtitle.Visible = true
	subUntil = os.clock() + (seconds or 3.6)
end
local function syncBoard()
	local selected = stories[selection]
	local current = p:GetAttribute("StoryId")
	for i, row in rows do
		row.BackgroundColor3 = if i == selection then Color3.fromRGB(55, 85, 84) else UI.ink
		rows[i].Series.Text = stories[i].series
			.. (if p:GetAttribute("CrewStory") == stories[i].id then "   •   CREW LIVE" else "")
	end
	preview.Text = selected.logline .. "   +" .. selected.credit .. " CR  /  +" .. selected.xp .. " XP"
	start.Text = if current
		then "Leave current story"
		elseif p:GetAttribute("CrewStory") == selected.id then "Join crew story"
		else "Start " .. selected.title
end
local function showBoard()
	closeAll()
	selection = ids[p:GetAttribute("StoryId")] or ids[p:GetAttribute("CrewStory")] or selection
	syncBoard()
	board.Visible = true
	if Input.PreferredInput == Enum.PreferredInput.Gamepad then
		Gui.SelectedObject = rows[selection]
	end
end
local function showWheel()
	closeAll()
	wheel.Visible = true
	centerKit.Text = "HELD  /  " .. string.upper(p:GetAttribute("TagKit") or "Flare")
	if Input.PreferredInput == Enum.PreferredInput.Gamepad then
		Gui.SelectedObject = wheelButtons[1]
	end
end
local function equip(i)
	remote:FireServer("equip", rules.order[i])
	closeAll()
	notice(rules.markers[rules.order[i]].title .. " equipped", 1.5)
end
for i, row in rows do
	row.Activated:Connect(function()
		selection = i
		syncBoard()
		if Input.PreferredInput == Enum.PreferredInput.Gamepad then
			Gui.SelectedObject = start
		end
	end)
end
for i, b in wheelButtons do
	b.Activated:Connect(function()
		equip(i)
	end)
end
openBoard.Event:Connect(showBoard)
openWheel.Event:Connect(showWheel)
close.Activated:Connect(closeAll)
wheelClose.Activated:Connect(closeAll)
start.Activated:Connect(function()
	if p:GetAttribute("StoryId") then
		remote:FireServer("leave")
	else
		remote:FireServer("join", stories[selection].id)
	end
	closeAll()
end)
use.Activated:Connect(function()
	remote:FireServer("interact")
end)
kit.Activated:Connect(showWheel)

local function shoot(melee)
	if modal() or p:GetAttribute("VehicleRole") == "Driver" then
		return
	end
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local ray
	if Input.PreferredInput == Enum.PreferredInput.KeyboardAndMouse and not aiming then
		local cursor = Input:GetMouseLocation()
		ray = cam:ViewportPointToRay(cursor.X, cursor.Y)
	else
		ray = cam:ViewportPointToRay(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { p.Character }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 420, params)
	remote:FireServer(if melee then "melee" else "fire", if hit then hit.Position else ray.Origin + ray.Direction * 420)
end
fire.Activated:Connect(function()
	shoot(false)
end)
local function aim(enabled)
	aiming = enabled and p:GetAttribute("VehicleRole") ~= "Driver"
	local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
	if h then
		h.CameraOffset = if aiming and p:GetAttribute("VehicleRole") == "Foot"
			then Vector3.new(1.7, 0.25, 0)
			else Vector3.zero
	end
end

Input.InputBegan:Connect(function(input, processed)
	if Input:GetFocusedTextBox() or Gui.MenuIsOpen then
		return
	end
	local k = input.KeyCode
	if modal() then
		if k == Enum.KeyCode.Z or k == Enum.KeyCode.B or k == Enum.KeyCode.ButtonB then
			closeAll()
		elseif wheel.Visible then
			local choices = {
				[Enum.KeyCode.One] = 1,
				[Enum.KeyCode.Two] = 2,
				[Enum.KeyCode.Three] = 3,
				[Enum.KeyCode.DPadUp] = 1,
				[Enum.KeyCode.DPadRight] = 2,
				[Enum.KeyCode.DPadLeft] = 3,
			}
			if choices[k] then
				equip(choices[k])
			end
		end
		return
	end
	if processed then
		return
	end
	if k == Enum.KeyCode.B then
		showBoard()
	elseif k == Enum.KeyCode.Z or (k == Enum.KeyCode.ButtonB and p:GetAttribute("VehicleRole") == "Foot") then
		showWheel()
	elseif k == Enum.KeyCode.K or (k == Enum.KeyCode.ButtonR1 and p:GetAttribute("VehicleRole") ~= "Driver") then
		if stage and stage.kind ~= "puzzle" then
			remote:FireServer("interact")
		elseif stage then
			Gui.SelectedObject = tiles[1]
		end
	elseif
		stage
		and stage.kind == "puzzle"
		and (k == Enum.KeyCode.One or k == Enum.KeyCode.Two or k == Enum.KeyCode.Three)
	then
		remote:FireServer(
			"interact",
			if k == Enum.KeyCode.One then "coral" elseif k == Enum.KeyCode.Two then "aqua" else "gold"
		)
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 or k == Enum.KeyCode.ButtonR2 then
		shoot(false)
	elseif k == Enum.KeyCode.T or (k == Enum.KeyCode.ButtonR3 and p:GetAttribute("VehicleRole") == "Foot") then
		shoot(true)
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 or k == Enum.KeyCode.ButtonL2 then
		aim(true)
	end
end)
Input.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 or input.KeyCode == Enum.KeyCode.ButtonL2 then
		aim(false)
	end
end)
Input.WindowFocusReleased:Connect(function()
	aim(false)
end)
p:GetAttributeChangedSignal("VehicleRole"):Connect(function()
	aim(false)
end)
remote.OnClientEvent:Connect(function(kind, a, b, c)
	if kind == "ink" then
		vis.ink(a, b, c)
	elseif kind == "down" then
		vis.down(a)
	elseif kind == "notice" then
		notice(a)
	elseif kind == "incoming" then
		notice("PRISM  •  Paint burst incoming", 1.1)
	elseif kind == "line" and ids[a] then
		local nextStage = stories[ids[a]].stages[b]
		if nextStage then
			notice(nextStage.line, 4.4)
			if b == 1 then
				closeAll()
				vis.cut(nextStage)
			end
		end
	end
end)

local function update()
	local size = root.AbsoluteSize
	local compact = size.X < 730 or size.Y < 515
	local touch = Input.PreferredInput == Enum.PreferredInput.Touch
	local pad = Input.PreferredInput == Enum.PreferredInput.Gamepad
	center(board, math.clamp(size.X - 24, 220, 380), math.clamp(size.Y - 18, 190, 347))
	center(wheel, math.clamp(size.X - 24, 220, 270), 185)
	heat.Position = UDim2.new(1, -8, 0, if compact then (if active then 112 else 166) else 10)
	heat.Size = UDim2.fromOffset(if compact then 140 else 166, 44)
	local wanted = p:GetAttribute("WantedStars") or 0
	heat.Visible = wanted > 0 and not modal()
	stars.Text = string.rep("★", wanted) .. string.rep("☆", 5 - wanted)
	local contact = p:GetAttribute("WantedContact")
	bounty.Text = if contact
		then string.format("BREAK AWAY  •  %ds", contact)
		else "BOUNTY  $" .. tostring(p:GetAttribute("Bounty") or 0)
	local index = ids[p:GetAttribute("StoryId")]
	active = if index then stories[index] else nil
	step = p:GetAttribute("StoryStep") or 1
	stage = active and active.stages[step]
	local stamp = if stage then active.id .. step else ""
	if stamp ~= lastStamp then
		lastStamp = stamp
		vis.mark(stage, step)
	end
	brief.Visible = stage ~= nil and not modal()
	brief.AnchorPoint = if compact then Vector2.new(1, 0) else Vector2.zero
	brief.Position = if compact then UDim2.new(1, -7, 0, 6) else UDim2.fromOffset(18, 16)
	brief.Size = UDim2.fromOffset(if compact then math.clamp(size.X - 134, 161, 240) else 312, 104)
	objective.TextSize = if compact then 14 else 17
	if stage then
		local crew = p:GetAttribute("StoryCrew") or 1
		briefType.Text = string.format(
			"%s   %02d/%02d%s",
			active.series,
			step,
			#active.stages,
			if crew > 1 then "  •  " .. crew .. " RIDERS" else ""
		)
		objective.Text = stage.title
		local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local d = if r
			then math.round(Vector2.new(r.Position.X - stage.x, r.Position.Z - stage.z).Magnitude * 0.28)
			else 0
		distance.Text = if stage.kind == "puzzle"
			then string.upper(p:GetAttribute("StoryCipher") or "") .. "   " .. (p:GetAttribute("StoryDial") or 1) .. "/3"
			elseif stage.kind == "tag" then string.format(
				"%d / %d TAGS   •   SHIELD %d",
				p:GetAttribute("StoryTags") or 0,
				stage.goal,
				p:GetAttribute("TagShield") or 100
			)
			elseif stage.kind == "water" and (p:GetAttribute("StoryStart") or 0) > 0 then string.format(
				"%d m   •   %.1f s",
				d,
				workspace:GetServerTimeNow() - p:GetAttribute("StoryStart")
			)
			else string.format("%d m%s", d, if stage.foot then "   •   ON FOOT" else "")
		paletteFrame.Visible = stage.kind == "puzzle"
		use.Visible = not paletteFrame.Visible
		local manual = stage.kind == "meet" or stage.kind == "cargo" or stage.kind == "deliver" or stage.kind == "seal"
		use.Active = manual
		use.Selectable = manual
		use.BackgroundColor3 = if manual then UI.teal else UI.ink
		use.TextColor3 = if manual then UI.deep else UI.sand
		use.Text = if manual
			then (if touch then "Interact" elseif pad then "RB   Interact" else "K   Interact")
			elseif stage.kind == "water" then "PILOT A JET SKI"
			elseif stage.kind == "tag" then (if touch then "KIT  /  FIRE" else "AIM AT THE GLOWING VESTS")
			else "FOLLOW THE MARKER"
	end
	touchBar.Visible = touch and not modal() and p:GetAttribute("VehicleRole") ~= "Driver"
	reticle.Visible = not modal() and p:GetAttribute("VehicleRole") ~= "Driver" and (aiming or touch or pad)
	subtitle.Position = UDim2.new(0.5, 0, 1, if compact then -94 else -55)
	subtitle.Size = UDim2.fromOffset(math.clamp(size.X - 32, 160, 510), 41)
	if os.clock() >= subUntil then
		subtitle.Visible = false
	end
	if board.Visible then
		syncBoard()
	end
end
local dtSum = 0
Run.Heartbeat:Connect(function(dt)
	dtSum += dt
	if dtSum >= 0.16 then
		dtSum = 0
		update()
	end
end)
update()
