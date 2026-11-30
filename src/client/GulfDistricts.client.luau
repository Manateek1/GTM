local Players = game:GetService("Players")
local Tween = game:GetService("TweenService")
local p = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name, gui.DisplayOrder, gui.ResetOnSpawn = "GTM_IslandTitles", 5, false
gui.Parent = p:WaitForChild("PlayerGui")
local card = Instance.new("Frame")
card.AnchorPoint, card.Position, card.Size =
	Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.68), UDim2.new(0.72, 0, 0, 59)
card.BackgroundTransparency, card.Parent = 1, gui
local title = Instance.new("TextLabel")
title.Size, title.Position = UDim2.new(1, 0, 0, 34), UDim2.new()
title.BackgroundTransparency, title.FontFace, title.TextSize =
	1, Font.new("rbxasset://fonts/families/SourceSansPro.json", Enum.FontWeight.Bold, Enum.FontStyle.Italic), 33
title.TextColor3, title.TextStrokeColor3, title.TextStrokeTransparency =
	Color3.fromRGB(251, 206, 133), Color3.fromRGB(29, 34, 39), 0.22
title.Parent = card
local line = title:Clone()
line.Name, line.Size, line.Position = "Callsign", UDim2.new(1, 0, 0, 18), UDim2.fromOffset(0, 32)
line.TextSize, line.Font, line.TextColor3, line.Parent = 12, Enum.Font.Code, Color3.fromRGB(240, 234, 221), card
local function district(v)
	if v.X < -2030 and v.Z > 600 then
		return "Bolivar Landing"
	end
	if v.Z > 2350 and v.X > -950 then
		return "East End"
	end
	if v.X > 660 and v.Z > 350 then
		return "Ship Channel"
	end
	if v.X < -1160 and v.Z > 1250 then
		return "Galveston Causeway"
	end
	if v.Z > 2100 or (v.X < -900 and v.Z > 1200) then
		return "West Bay Marsh"
	end
	if v.Z > 380 then
		if v.Z < 850 and v.X > 220 then
			return "Port of Galveston"
		end
		if v.Z > 1300 and v.Z < 1540 and v.X > 305 then
			return "Pleasure Pier"
		end
		if v.X > 210 and v.Z > 960 then
			return "The Seawall"
		end
		if v.X < -710 and v.Z < 1175 and v.Z > 790 then
			return "Scholes Field"
		end
		if v.Z < 1140 and v.X > -460 then
			return "The Strand"
		end
		return "Galveston Island"
	end
	if v.X < -625 or v.Z < -500 then
		return "Sierra Brava"
	end
	if v.X > 285 then
		return "Solana Pier"
	end
	return "Puerto Lumbre"
end
local last, level = nil, 0
local busyUntil = 0
local function ribbon(a, b, now)
	title.Text, line.Text = a, b
	title.TextTransparency, line.TextTransparency = 0, 0
	title.TextStrokeTransparency, line.TextStrokeTransparency = 0.22, 0.3
	busyUntil = now + 3
end
while task.wait(0.35) do
	local root = p.Character and p.Character.PrimaryPart
	if not root then
		continue
	end
	local current = district(root.Position)
	local rank = p:GetAttribute("GulfLevel") or 1
	local t = os.clock()
	if last ~= current and t >= busyUntil then
		ribbon(
			current,
			if not last then "GULF COAST   /   OPEN THE GULF PHONE FOR WORK" else "GALVESTON COUNTY   /   GULF COAST",
			t
		)
		last = current
	elseif level > 0 and rank > level then
		ribbon("Rank " .. rank, "GULF COUNTY   /   REPUTATION UP", t)
	end
	level = rank
	card.Visible = not p:GetAttribute("GulfPhoneOpen")
		and not p:GetAttribute("StoryId")
		and (p:GetAttribute("RouteId") or "") == ""
	if busyUntil > 0 and t >= busyUntil then
		local info = TweenInfo.new(0.65)
		for _, label in { title, line } do
			Tween:Create(label, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
		busyUntil = 0
	end
end
