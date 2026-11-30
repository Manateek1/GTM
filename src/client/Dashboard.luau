local Players = game:GetService("Players")
local Storage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local UI = require(script.Parent.RiderUI)
local RiderMap = require(script.Parent.RiderMap)
local Waypoint = require(script.Parent.RiderWaypoint)
local PatrolVisuals = require(script.Parent.PatrolVisuals)
local Dashboard = {}
local stopDashboard

local function clock(seconds)
	local tenths = math.max(0, math.floor(seconds * 10))
	return string.format("%d:%02d.%d", math.floor(tenths / 600), math.floor(tenths / 10) % 60, tenths % 10)
end

local function newDispatch(parent)
	local card = UI.panel(parent, "Contract")
	local fields = { card = card }
	UI.frame(card, "Accent", UI.orange, UDim2.fromOffset(0, 0), UDim2.new(0, 3, 1, 0))
	fields.category = UI.text(card, "Discipline", "", UDim2.fromOffset(12, 6), UDim2.new(0.60, -12, 0, 18), UI.bold, 11, UI.teal)
	fields.wallet = UI.text(card, "Wallet", "", UDim2.new(0.6, 0, 0, 6), UDim2.new(0.4, -12, 0, 18), UI.mono, 11, UI.sand)
	fields.wallet.TextXAlignment = Enum.TextXAlignment.Right
	fields.title = UI.text(card, "Title", "", UDim2.fromOffset(12, 25), UDim2.new(1, -24, 0, 29), UI.heavy, 21, UI.cream)
	fields.detail = UI.text(card, "Briefing", "", UDim2.fromOffset(12, 56), UDim2.new(1, -24, 0, 33), UI.body, 12, UI.sand)
	fields.detail.TextWrapped = true
	fields.detail.TextTruncate = Enum.TextTruncate.None
	fields.detail.TextYAlignment = Enum.TextYAlignment.Top
	fields.stats = UI.text(card, "Timing", "", UDim2.fromOffset(12, 92), UDim2.new(1, -24, 0, 16), UI.mono, 11, UI.teal)
	fields.primary = UI.button(card, "EnterOrLeave", UI.orange, UI.deep)
	fields.next = UI.button(card, "Next", UI.line, UI.cream)
	return fields
end

local function newSpeed(parent)
	local panel = UI.panel(parent, "Instruments")
	local speed = UI.text(panel, "Speed", "0", UDim2.fromOffset(4, 4), UDim2.fromOffset(74, 41), UI.heavy, 36, UI.cream)
	speed.TextXAlignment = Enum.TextXAlignment.Right
	local unit = UI.text(panel, "Unit", "KM/H", UDim2.fromOffset(84, 18), UDim2.fromOffset(40, 23), UI.bold, 11, UI.teal)
	local model = UI.text(panel, "Motorcycle", "", UDim2.fromOffset(119, 5), UDim2.new(1, -130, 0, 40), UI.bold, 13, UI.cream)
	model.TextXAlignment = Enum.TextXAlignment.Right
	local help = UI.text(panel, "Controls", "", UDim2.fromOffset(10, 45), UDim2.new(1, -20, 0, 19), UI.body, 10, UI.sand)
	help.TextXAlignment = Enum.TextXAlignment.Right
	return {panel = panel, speed = speed, unit = unit, model = model, help = help}
end

function Dashboard.start()
	if stopDashboard then
		stopDashboard()
	end
	local player = Players.LocalPlayer
	local gtm = Storage:WaitForChild("GTM")
	local routes = require(gtm:WaitForChild("Shared"):WaitForChild("Routes"))
	local contract = gtm:WaitForChild("Events"):WaitForChild("Contract")
	local byId = {}
	for index, route in routes do
		byId[route.id] = index
	end

	local screen = Instance.new("ScreenGui")
	screen.Name = "GTM_RiderHUD"
	screen.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 7
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local root = UI.frame(screen, "SafeArea", UI.deep, UDim2.new(), UDim2.fromScale(1, 1))
	root.BackgroundTransparency = 1
	local map = RiderMap.new(root)
	local marker = Waypoint.new()
	local stopPatrolArt = PatrolVisuals.start()
	local dispatch = newDispatch(root)
	local speed = newSpeed(root)
	local toast = UI.panel(root, "RideResult")
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Visible = false
	local result = UI.text(toast, "Message", "", UDim2.fromOffset(8, 3), UDim2.new(1, -16, 1, -6), UI.bold, 14, UI.cream)
	result.TextXAlignment = Enum.TextXAlignment.Center
	result.TextWrapped = true
	result.TextTruncate = Enum.TextTruncate.None
	screen.Parent = player:WaitForChild("PlayerGui")

	local active, checkpoint
	local selection = 1
	local gateIndex = 1
	local compact, touch, pad = false, false, false
	local connections = {}
	local lastRequest = -math.huge
	local toastUntil = 0

	local function listen(signal, callback)
		table.insert(connections, signal:Connect(callback))
	end

	local function syncContract()
		local id = player:GetAttribute("RouteId")
		active = if byId[id] then routes[byId[id]] else nil
		if active then
			selection = byId[id]
		end
		gateIndex = player:GetAttribute("GateIndex") or 1
		checkpoint = if active then active.checkpoints[gateIndex] else nil
		marker.set(checkpoint, gateIndex)
		map.destination(checkpoint)
		local route = routes[selection]
		local primaryKey = if touch then "" elseif pad then "Y   " else "E   "
		local nextKey = if touch then "" elseif pad then "D→   " else "Q   "
		dispatch.category.Text = if active then "GATE  " .. gateIndex .. " / " .. #route.checkpoints
			else string.format("%s  %02d/%02d", route.kind, selection, #routes)
		dispatch.title.Text = route.name
		dispatch.detail.Text = if checkpoint then checkpoint.name else route.description
		dispatch.stats.TextColor3 = UI.teal
		dispatch.primary.Text = primaryKey .. (if active then "Leave event" else "Start event")
		dispatch.primary.BackgroundColor3 = if active then UI.line else UI.orange
		dispatch.primary.TextColor3 = if active then UI.cream else UI.deep
		dispatch.next.Text = nextKey .. "Next"
		dispatch.next.Visible = not active
		if not active then
			local best = player:GetAttribute("Best_" .. route.id) or 0
			dispatch.stats.Text = string.format("+%d CR   •   BEST %s", route.reward, if best > 0 then clock(best) else "—")
		end
	end

	local function layout()
		local size = root.AbsoluteSize
		local preferred = Input.PreferredInput
		touch = preferred == Enum.PreferredInput.Touch
		pad = preferred == Enum.PreferredInput.Gamepad
		compact = size.X < 720 or size.Y < 520 or (touch and size.X < 1000)
		map.layout(compact, touch)
		local margin = if compact then 7 else 18
		local right = compact or touch
		local card = dispatch.card
		card.AnchorPoint = Vector2.new(if right then 1 else 0, 0)
		card.Position = UDim2.new(if right then 1 else 0, if right then -margin else margin, 0, margin)
		local width = if compact then math.clamp(size.X - 135, 155, 203) else 265
		local height = if compact then 125 else 157
		card.Size = UDim2.fromOffset(width, height)
		dispatch.title.TextSize = if compact then 16 else 21
		dispatch.title.Position = UDim2.fromOffset(12, if compact then 20 else 24)
		dispatch.title.Size = UDim2.new(1, -24, 0, if compact then 22 else 30)
		dispatch.detail.Position = UDim2.fromOffset(12, if compact then 44 else 55)
		dispatch.detail.TextSize = if compact then 11 else 12
		dispatch.detail.Size = UDim2.new(1, -24, 0, if compact then 26 else 33)
		dispatch.stats.Position = UDim2.fromOffset(12, if compact then 70 else 92)
		dispatch.stats.TextSize = if compact then 10 else 11
		local bh = if compact then 32 else 35
		dispatch.primary.Position = UDim2.new(0, 8, 1, -bh - 5)
		dispatch.primary.Size = UDim2.new(0.59, -10, 0, bh)
		dispatch.next.Position = UDim2.new(0.59, 2, 1, -bh - 5)
		dispatch.next.Size = UDim2.new(0.41, -9, 0, bh)
		dispatch.primary.TextSize = if compact then 11 else 12
		dispatch.next.TextSize = dispatch.primary.TextSize

		local central = touch or compact
		speed.panel.AnchorPoint = Vector2.new(if central then 0.5 else 1, 1)
		speed.panel.Position = UDim2.new(if central then 0.5 else 1, if central then 0 else -margin, 1, -margin)
		speed.panel.Size = if central then UDim2.fromOffset(85, 40) else UDim2.fromOffset(249, 69)
		speed.speed.Position = UDim2.fromOffset(2, 1)
		speed.speed.Size = UDim2.fromOffset(if central then 46 else 74, if central then 37 else 45)
		speed.speed.TextSize = if central then 26 else 36
		speed.unit.Position = UDim2.fromOffset(if central then 51 else 83, if central then 11 else 18)
		speed.unit.TextSize = if central then 9 else 11
		speed.model.Visible = not central
		speed.help.Visible = not central
		speed.help.Text = if pad then "RT/LT  Ride    ↑  Bike    X  Recover    R3  View"
			else "WASD  Ride    F  Bike    R  Recover    C  View"
		toast.Size = UDim2.fromOffset(math.clamp(size.X - 30, 180, 340), 43)
		toast.Position = if compact then UDim2.fromScale(0.5, 0.47) else UDim2.new(0.5, 0, 0, margin)
		syncContract()
	end

	local function activate()
		if os.clock() - lastRequest < 0.4 then
			return
		end
		lastRequest = os.clock()
		if active then
			contract:FireServer("cancel")
		else
			contract:FireServer("start", routes[selection].id)
		end
	end

	local function chooseNext()
		if active then
			return
		end
		selection = selection % #routes + 1
		syncContract()
	end

	listen(dispatch.primary.Activated, activate)
	listen(dispatch.next.Activated, chooseNext)
	listen(Input.InputBegan, function(input, processed)
		if processed or GuiService.MenuIsOpen or Input:GetFocusedTextBox() then
			return
		end
		local key = input.KeyCode
		if key == Enum.KeyCode.E or key == Enum.KeyCode.ButtonY then
			activate()
		elseif key == Enum.KeyCode.Q or key == Enum.KeyCode.DPadRight then
			chooseNext()
		end
	end)
	listen(root:GetPropertyChangedSignal("AbsoluteSize"), layout)
	listen(Input:GetPropertyChangedSignal("PreferredInput"), layout)
	for _, attribute in {"RouteId", "GateIndex"} do
		listen(player:GetAttributeChangedSignal(attribute), syncContract)
	end
	for _, route in routes do
		listen(player:GetAttributeChangedSignal("Best_" .. route.id), syncContract)
	end

	local function wallet()
		dispatch.wallet.Text = tostring(player:GetAttribute("Credits") or 0) .. " CR"
	end
	wallet()
	listen(player:GetAttributeChangedSignal("Credits"), wallet)
	local function bikeLabel()
		speed.model.Text = string.upper(player:GetAttribute("BikeName") or "")
	end
	bikeLabel()
	listen(player:GetAttributeChangedSignal("BikeName"), bikeLabel)
	listen(player:GetAttributeChangedSignal("LastResult"), function()
		local message = player:GetAttribute("LastResult")
		if message and message ~= "" then
			result.Text = message
			toast.Visible = true
			toastUntil = os.clock() + 4.5
		end
	end)
	listen(Players.PlayerRemoving, function(peer)
		map.peer(peer.UserId, nil)
	end)

	layout()
	local accumulated, crewElapsed = 0, 0
	listen(RunService.Heartbeat, function(dt)
		accumulated += dt
		crewElapsed += dt
		if accumulated < 0.10 then
			return
		end
		accumulated = 0
		local rides = workspace:FindFirstChild("GTMBikes")
		local bike = rides and rides:FindFirstChild(tostring(player.UserId))
		local primary = bike and bike.PrimaryPart
		if not primary and player.Character then
			primary = player.Character:FindFirstChild("HumanoidRootPart")
		end
		map.move(primary)
		local patrols = active and active.kind == "PURSUIT" and workspace:FindFirstChild("GTMPatrols")
		map.patrol(if patrols then patrols:FindFirstChild(tostring(player.UserId)) else nil)
		local studsPerSecond = player:GetAttribute("RideSpeed") or (if primary then primary.AssemblyLinearVelocity.Magnitude else 0)
		speed.speed.Text = tostring(math.round(math.max(0, studsPerSecond) * 1.008))
		if checkpoint then
			local distance = if primary then math.round(Vector2.new(primary.Position.X - checkpoint.x, primary.Position.Z - checkpoint.z).Magnitude * 0.28) else nil
			local gateLabel = if checkpoint.stop then "BRAKE  •  " .. checkpoint.name else checkpoint.name
			dispatch.detail.Text = gateLabel .. (if distance then "  /  " .. distance .. " m" else "")
			local started = player:GetAttribute("StartedAt") or 0
			dispatch.stats.Text = if started > 0 then "TIME  " .. clock(workspace:GetServerTimeNow() - started)
				elseif checkpoint.stop then "STOP IN THE GATE" else "RIDE TO THE START"
			if active.kind == "PURSUIT" and started > 0 then
				local remaining = player:GetAttribute("PatrolHold") or -1
				local gap = player:GetAttribute("PatrolGap")
				if remaining >= 0 then
					dispatch.stats.Text = string.format("PULL AWAY   %.1f s", remaining)
					dispatch.stats.TextColor3 = UI.orange
				elseif gap then
					dispatch.stats.Text ..= string.format("  •  PATROL %d m", math.round(gap * 0.28))
					dispatch.stats.TextColor3 = UI.teal
				end
			end
		end
		if toast.Visible and os.clock() >= toastUntil then
			toast.Visible = false
		end
		if crewElapsed >= 0.5 then
			crewElapsed = 0
			for _, peer in Players:GetPlayers() do
				if peer ~= player then
					local other = rides and rides:FindFirstChild(tostring(peer.UserId))
					map.peer(peer.UserId, other and other.PrimaryPart)
				end
			end
		end
	end)

	stopDashboard = function()
		for _, connection in connections do
			connection:Disconnect()
		end
		marker.destroy()
		stopPatrolArt()
		screen:Destroy()
		stopDashboard = nil
	end
	return stopDashboard
end

return Dashboard
