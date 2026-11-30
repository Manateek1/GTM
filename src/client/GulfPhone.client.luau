local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage").GTM
local UserInput = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local player = Players.LocalPlayer
local Goods = require(RS.Shared.GulfGoods)
local Places = require(RS.Shared.GulfPlaces)
local Work = require(RS.Shared.GulfWork)
local Radio = require(script.Parent.GulfRadio)
local remote = RS.Events:WaitForChild("GulfTown")
local gui = Instance.new("ScreenGui")
gui.Name, gui.DisplayOrder, gui.ResetOnSpawn = "GTM_GulfPhone", 28, false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")
local ink = Color3.fromRGB(16, 27, 38)
local slate = Color3.fromRGB(33, 52, 63)
local pearl = Color3.fromRGB(245, 238, 209)
local mint = Color3.fromRGB(132, 224, 203)
local coral = Color3.fromRGB(255, 159, 108)
local gold = Color3.fromRGB(245, 208, 133)
local function box(parent, class, name, pos, size, color)
	local o = Instance.new(class)
	o.Name, o.Position, o.Size, o.BackgroundColor3, o.BorderSizePixel = name, pos, size, color, 0
	o.Parent = parent
	return o
end
local function word(parent, class, name, str, pos, size, font, n, fg, bg)
	local o = box(parent, class, name, pos, size, bg or ink)
	o.Text, o.TextSize, o.Font, o.TextColor3 = str, n, font, fg
	o.BackgroundTransparency = if bg then 0 else 1
	o.TextWrapped = true
	return o
end
local function round(obj, n)
	local r = Instance.new("UICorner")
	r.CornerRadius, r.Parent = UDim.new(0, n), obj
end
local function inset(obj, n)
	local u = Instance.new("UIPadding")
	u.PaddingLeft, u.PaddingRight, u.Parent = UDim.new(0, n), UDim.new(0, n), obj
end
local B = Enum.Font.GothamBold
local mono = Enum.Font.Code
local toggle = word(
	gui,
	"TextButton",
	"OpenPhone",
	"M  /  GULF",
	UDim2.new(0, 12, 0.5, -17),
	UDim2.fromOffset(77, 32),
	B,
	12,
	ink,
	mint
)
round(toggle, 7)
local scrim = box(gui, "TextButton", "Shade", UDim2.new(), UDim2.fromScale(1, 1), ink)
scrim.Text, scrim.BackgroundTransparency, scrim.Visible = "", 0.37, false
local panel = box(gui, "Frame", "Handset", UDim2.fromScale(0.5, 0.5), UDim2.new(0.91, 0, 0.91, 0), ink)
panel.AnchorPoint, panel.Visible = Vector2.new(0.5, 0.5), false
round(panel, 15)
local bounds = Instance.new("UISizeConstraint")
bounds.MaxSize, bounds.Parent = Vector2.new(386, 558), panel
local stripe = box(panel, "Frame", "Status", UDim2.new(), UDim2.new(1, 0, 0, 34), slate)
local badge = word(
	stripe,
	"TextLabel",
	"Service",
	"G U L F   /   4 G",
	UDim2.fromOffset(14, 0),
	UDim2.new(0.55, -14, 1, 0),
	mono,
	13,
	mint
)
badge.TextXAlignment = Enum.TextXAlignment.Left
local balance =
	word(stripe, "TextLabel", "Wallet", "", UDim2.new(0.45, 0, 0, 0), UDim2.new(0.55, -12, 1, 0), mono, 13, gold)
balance.TextXAlignment = Enum.TextXAlignment.Right
local heading =
	word(panel, "TextLabel", "Page", "Island line", UDim2.fromOffset(16, 36), UDim2.new(1, -72, 0, 38), B, 24, pearl)
heading.TextXAlignment = Enum.TextXAlignment.Left
local close =
	word(panel, "TextButton", "Close", "×", UDim2.new(1, -46, 0, 37), UDim2.fromOffset(34, 33), B, 24, pearl, slate)
round(close, 6)
local scroll = box(panel, "ScrollingFrame", "Directory", UDim2.fromOffset(12, 78), UDim2.new(1, -24, 1, -122), ink)
scroll.CanvasSize, scroll.AutomaticCanvasSize, scroll.ScrollBarThickness = UDim2.new(), Enum.AutomaticSize.Y, 4
local layout = Instance.new("UIListLayout")
layout.Padding, layout.SortOrder, layout.Parent = UDim.new(0, 5), Enum.SortOrder.LayoutOrder, scroll
local back = word(
	panel,
	"TextButton",
	"Back",
	"‹  BACK",
	UDim2.new(0, 12, 1, -36),
	UDim2.fromOffset(78, 26),
	B,
	11,
	mint,
	slate
)
round(back, 5)
local note = word(panel, "TextLabel", "Reply", "", UDim2.new(0, 95, 1, -41), UDim2.new(1, -105, 0, 38), B, 11, gold)
note.TextXAlignment = Enum.TextXAlignment.Right
local page, state, busy, price = "home", {}, false, 100
local pin, first, render
local function track(key)
	if pin then
		pin:Destroy()
		pin = nil
	end
	local loc = Places[key]
	if not loc then
		return
	end
	local a = Instance.new("Part")
	a.Anchored, a.Transparency, a.CanQuery, a.CanCollide, a.CanTouch = true, 1, false, false, false
	a.Size, a.Position, a.Name = Vector3.one, Vector3.new(loc.x, 9, loc.z), "Gulf navigation"
	local bb = Instance.new("BillboardGui")
	bb.Name, bb.Size, bb.AlwaysOnTop, bb.Parent = "Directions", UDim2.fromOffset(178, 39), true, a
	local label = word(bb, "TextLabel", "Destination", loc.name, UDim2.new(), UDim2.fromScale(1, 1), B, 13, ink, mint)
	round(label, 6)
	a.Parent = workspace
	pin = a
end
local function show(visible)
	scrim.Visible, panel.Visible, toggle.Visible = visible, visible, not visible
	player:SetAttribute("GulfPhoneOpen", visible)
	if visible and UserInput.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = first or close
	elseif not visible and GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then
		GuiService.SelectedObject = nil
	end
end
local function visit(nextPage)
	page = nextPage
	note.Text = ""
	scroll.CanvasPosition = Vector2.zero
	render()
end
local function request(action, key, value)
	if busy then
		return
	end
	busy = true
	task.spawn(function()
		local ok, r = pcall(function()
			return remote:InvokeServer(action, key, value)
		end)
		busy = false
		if ok and r then
			if r.data then
				state = r.data
			end
			if r.message and r.message ~= "" then
				note.Text = r.message
			end
		else
			note.Text = "Connection interrupted"
		end
		render()
	end)
end
local function row(str, fn, highlight, height)
	local el = word(
		scroll,
		if fn then "TextButton" else "TextLabel",
		"Row",
		str,
		UDim2.new(),
		UDim2.new(1, -6, 0, height or 39),
		if fn then B else mono,
		if fn then 14 else 12,
		if highlight then ink else (if fn then pearl else mint),
		if highlight then highlight elseif fn then slate else nil
	)
	el.TextXAlignment = Enum.TextXAlignment.Left
	inset(el, 10)
	round(el, 5)
	el.LayoutOrder = #scroll:GetChildren()
	if fn then
		if not first then
			first = el
		end
		el.Activated:Connect(fn)
	end
	return el
end
local function route(key)
	row("↗   Directions to " .. Places[key].name, function()
		track(key)
		show(false)
	end, mint)
end
local function actionPage(evt)
	local action = player.PlayerGui:FindFirstChild("GTM_Action")
	local endpoint = action and action:FindFirstChild(evt)
	if endpoint then
		show(false)
		endpoint:Fire()
	else
		note.Text = "Dispatch connecting"
	end
end
local titles = {
	home = "Island line",
	market = "Strand Exchange",
	dealer = "Motor exchange",
	property = "Property office",
	work = "Shift board",
	crew = "Crew room",
	map = "Island directory",
	radio = "Radio tuner",
	progress = "Rider record",
}
render = function()
	local wasSelected = GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(scroll)
	for _, child in scroll:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	first = nil
	heading.Text = titles[page] or "Island line"
	local level, xp = player:GetAttribute("GulfLevel") or 1, player:GetAttribute("GulfXP") or 0
	balance.Text = string.format("LV %02d   $%d", level, player:GetAttribute("Credits") or 0)
	back.Visible = page ~= "home"
	if page == "home" then
		row("DISPATCH   /   Story missions", function()
			actionPage("OpenBoard")
		end, coral)
		row("FIELD KIT   /   Equipment wheel", function()
			actionPage("OpenWheel")
		end)
		for _, id in { "work", "map", "market", "dealer", "property", "crew", "radio", "progress" } do
			row(titles[id], function()
				visit(id)
			end)
		end
	elseif page == "map" then
		for _, id in
			{
				"desk",
				"market",
				"dealer",
				"loft",
				"depot",
				"dock",
				"busker",
				"fish",
				"cafe",
				"pier",
				"marsh",
				"east",
				"mainland",
				"pavilion",
			}
		do
			route(id)
		end
		row("Clear destination", function()
			track(nil)
		end)
	elseif page == "market" then
		route("market")
		route("fish")
		route("cafe")
		row("STALL STOCK    •    Buy one unit")
		for _, key in Goods.itemOrder do
			local item = Goods.items[key]
			row(
				string.format("%s   $%d   /   %d held", item.name, item.price, (state.stock or {})[key] or 0),
				function()
					request("stock", key)
				end
			)
		end
		row("SELL FROM YOUR BAG    •    One active listing")
		local field = word(
			scroll,
			"TextBox",
			"AskPrice",
			tostring(price),
			UDim2.new(),
			UDim2.new(1, -6, 0, 36),
			mono,
			16,
			ink,
			gold
		)
		field.LayoutOrder = #scroll:GetChildren()
		field.PlaceholderText = "Asking price in credits"
		field.ClearTextOnFocus = false
		field.FocusLost:Connect(function()
			price = math.clamp(math.floor(tonumber(field.Text) or price), 1, 9999)
			field.Text = tostring(price)
		end)
		for _, key in Goods.itemOrder do
			if ((state.stock or {})[key] or 0) > 0 then
				row("List " .. Goods.items[key].name, function()
					request("list", key, math.clamp(math.floor(tonumber(field.Text) or price), 1, 9999))
				end)
			end
		end
		row(
			"WHOLESALE DELIVERY    •    Fish hall buys shrimp and trim. Coffee house buys records and prints.",
			nil,
			nil,
			55
		)
		for _, key in Goods.itemOrder do
			if ((state.stock or {})[key] or 0) > 0 then
				row("Deliver " .. Goods.items[key].name, function()
					request("wholesale", key)
				end)
			end
		end
		row("PLAYER LISTINGS")
		if #(state.listings or {}) == 0 then
			row("No listings in this server yet.")
		end
		for _, offer in state.listings or {} do
			row(
				string.format(
					"%s $%d   /   %s%s",
					Goods.items[offer.item].name,
					offer.price,
					offer.seller,
					if offer.mine then " • Withdraw" else " • Buy"
				),
				function()
					request(if offer.mine then "withdraw" else "buy", offer.id)
				end
			)
		end
		row("Refresh listings", function()
			request("state")
		end)
	elseif page == "dealer" then
		route("dealer")
		for _, key in Goods.order do
			local owned = (state.rides or {})[key] or Goods.fleet[key] == 0
			row(Goods.names[key] .. (if owned then "   /   Deliver" else "   /   $" .. Goods.fleet[key]), function()
				request("fleet", key)
			end)
		end
	elseif page == "property" then
		for _, key in { "loft", "depot" } do
			local p = Goods.properties[key]
			route(key)
			row(
				p.name
					.. (
						if (state.titles or {})[key]
							then "   /   Deed held"
							else "   $" .. p.price .. " • LV " .. p.rank
					),
				function()
					request("property", key)
				end
			)
		end
		for _, key in { "loft", "depot" } do
			if (state.titles or {})[key] then
				row("Enter your " .. Goods.properties[key].name, function()
					request("enter", key)
				end, mint)
			end
		end
		if player:GetAttribute("InsideProperty") then
			row("Take the elevator to the street", function()
				request("street")
			end)
		end
		row("Loft print room  /  Print two postcard sets", function()
			request("press")
		end)
		row("Warehouse  /  Dispatch a night manifest", function()
			visit("work")
		end)
	elseif page == "work" then
		local stop = player:GetAttribute("ShiftStop")
		if stop then
			route(stop)
			row(player:GetAttribute("ShiftText") or "Clock in", function()
				request("work")
			end, coral)
			row("Leave shift", function()
				request("offshift")
			end)
		else
			for _, key in { "post", "session", "coast", "encore", "freight" } do
				local job = Work[key]
				row(job.name .. "   /   $" .. job.pay .. "   +" .. job.xp .. " XP", function()
					request("shift", key)
				end)
				route(job.from)
			end
			row("Join a crewmate's warehouse run", function()
				request("joinshift")
			end)
		end
	elseif page == "crew" then
		local crew = player:GetAttribute("GulfCrewName")
		if crew then
			row(crew .. "   /   " .. table.concat(state.members or {}, ", "))
			if state.leader then
				for _, other in state.citizens or {} do
					row("Invite  " .. other.name, function()
						request("invite", other.id)
					end)
				end
			end
			row("Leave crew", function()
				request("leave")
			end)
		else
			if player:GetAttribute("GulfInvite") then
				row("Join " .. player:GetAttribute("GulfInvite"), function()
					request("accept")
				end, mint)
			end
			row("Form a crew", function()
				request("form")
			end, coral)
		end
		row("Refresh riders", function()
			request("state")
		end)
	elseif page == "radio" then
		for i, name in Radio.names do
			row(name, function()
				Radio.tune(i)
			end, if Radio.station == i then mint else nil)
		end
		row("Switch off", function()
			Radio.tune(0)
		end)
		row(Radio.caption, nil, nil, 68)
	elseif page == "progress" then
		row(string.format("LEVEL %d    /    %d of %d XP", level, xp, Goods.threshold(level + 1)), nil, nil, 45)
		row("Lifetime earnings    $" .. (player:GetAttribute("LifetimeCredits") or 0))
		local keys = {}
		for id in state.tasks or {} do
			table.insert(keys, id)
		end
		table.sort(keys)
		for _, id in keys do
			row(id .. "    ×" .. state.tasks[id])
		end
	end
	if wasSelected and first then
		GuiService.SelectedObject = first
	end
end
local function openPage(id)
	visit(id or "home")
	show(true)
	request("state")
end
toggle.Activated:Connect(function()
	openPage("home")
end)
close.Activated:Connect(function()
	show(false)
end)
scrim.Activated:Connect(function()
	show(false)
end)
back.Activated:Connect(function()
	visit("home")
end)
UserInput.InputBegan:Connect(function(input, processed)
	if processed or UserInput:GetFocusedTextBox() then
		return
	end
	if input.KeyCode == Enum.KeyCode.M or input.KeyCode == Enum.KeyCode.DPadDown then
		if panel.Visible then
			show(false)
		else
			openPage("home")
		end
	end
end)
RS.Events:WaitForChild("GulfCounter").OnClientEvent:Connect(function(key)
	local tabs =
		{ dealer = "dealer", market = "market", cafe = "market", fish = "market", loft = "property", depot = "property" }
	openPage(if player:GetAttribute("ShiftStop") == key then "work" else tabs[key] or "work")
end)
player:GetAttributeChangedSignal("ShiftStop"):Connect(function()
	local id = player:GetAttribute("ShiftStop")
	if id then
		track(id)
	elseif pin then
		track(nil)
	end
	if panel.Visible then
		render()
	end
end)
Radio.Changed.Event:Connect(function()
	if panel.Visible and page == "radio" then
		render()
	end
end)
player:GetAttributeChangedSignal("GulfInvite"):Connect(function()
	if player:GetAttribute("GulfInvite") then
		toggle.Text = "CREW INVITE"
	else
		toggle.Text = "M  /  GULF"
	end
end)
render()
