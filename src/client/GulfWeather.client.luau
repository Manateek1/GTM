local Lighting = game:GetService("Lighting")
local Run = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage").GTM
local atmosphere = Lighting:WaitForChild("MarineLayer")
local film = Lighting:WaitForChild("Film")
local clouds = Instance.new("Clouds")
clouds.Name, clouds.Parent = "Gulf cloud bank", workspace.Terrain
local source = Instance.new("Part")
source.Name, source.Size = "Local rain", Vector3.new(54, 1, 54)
source.Anchored, source.Transparency, source.CanCollide, source.CanQuery, source.CanTouch = true, 1, false, false, false
source.Parent = workspace
local rain = Instance.new("ParticleEmitter")
rain.Name, rain.EmissionDirection, rain.LightInfluence = "Squall", Enum.NormalId.Bottom, 0.4
rain.Texture = "rbxasset://textures/particles/sparkles_main.dds"
rain.Orientation = Enum.ParticleOrientation.VelocityParallel
rain.Size = NumberSequence.new(0.11)
rain.Squash = NumberSequence.new(-0.85)
rain.Color = ColorSequence.new(Color3.fromRGB(191, 207, 223))
rain.Transparency = NumberSequence.new(0.44)
rain.Speed, rain.SpreadAngle, rain.Acceleration = NumberRange.new(64, 78), Vector2.new(5, 5), Vector3.new(11, -7, 3)
rain.Lifetime, rain.Rate, rain.Parent = NumberRange.new(0.52, 0.72), 0, source
local ray = RaycastParams.new()
ray.FilterType, ray.RespectCanCollide = Enum.RaycastFilterType.Include, true
ray.FilterDescendantsInstances = { workspace:WaitForChild("City"), workspace.Terrain }
-- Each weather front is server-time synchronized. Adjacent keyframes blend
-- smoothly so riders on separate clients see the same rain line.
local fronts = {
	{ 0, "Gulf afternoon", 15.9, 2.55, 0.18, 0.20, 0.38, Color3.fromRGB(237, 222, 199), Color3.fromRGB(142, 174, 191) },
	{ 185, "Humid sunset", 18.05, 2.0, 0.30, 0.42, 0.52, Color3.fromRGB(255, 182, 137), Color3.fromRGB(161, 118, 147) },
	{ 310, "Gulf squall", 16.8, 1.05, 0.45, 0.92, 0.82, Color3.fromRGB(151, 170, 178), Color3.fromRGB(84, 102, 119) },
	{ 418, "Blue hour", 18.75, 1.55, 0.29, 0.55, 0.60, Color3.fromRGB(185, 175, 196), Color3.fromRGB(114, 129, 168) },
	{ 510, "Sea breeze", 16.15, 2.48, 0.19, 0.25, 0.36, Color3.fromRGB(233, 220, 206), Color3.fromRGB(135, 174, 193) },
}
local fixtures, lit = {}, {}
local pavement = {}
local recentWet = 0
local function sheen(road, original)
	road.Color=original.color:Lerp(Color3.fromRGB(29,34,39), recentWet*.52)
	road.Reflectance=original.reflect + recentWet*.115
end
local city = workspace:WaitForChild("City")
local function fixture(o)
	if o:IsA("BasePart") and o.Material==Enum.Material.Asphalt then
		pavement[o]={color=o.Color,reflect=o.Reflectance}
		sheen(o,pavement[o])
	end
	if o:IsA("BasePart") and (o.Name == "Diffuser" or o.Name == "Lamp face" or o.Name == "Interior strip light") then
		fixtures[o] = true
	end
end
for _, o in city:GetDescendants() do
	fixture(o)
end
city.DescendantAdded:Connect(fixture)
city.DescendantRemoving:Connect(function(o)
	fixtures[o] = nil
	pavement[o] = nil
	lit[o] = nil
end)
local function lamps(eye, dim)
	local near = {}
	for lamp in fixtures do
		local distance = (lamp.Position - eye).Magnitude
		if distance < 120 and (dim or lamp.Name == "Interior strip light") then
			table.insert(near, { lamp = lamp, distance = distance })
		end
	end
	table.sort(near, function(a, b)
		return a.distance < b.distance
	end)
	local keep = {}
	for i = 1, math.min(8, #near) do
		local lamp = near[i].lamp
		keep[lamp] = true
		if not lit[lamp] then
			local glow = Instance.new("SurfaceLight")
			glow.Face, glow.Brightness, glow.Range, glow.Angle = Enum.NormalId.Bottom, 1.5, 32, 128
			glow.Color, glow.Shadows, glow.Parent = Color3.fromRGB(255, 207, 151), false, lamp
			lit[lamp] = glow
		end
	end
	for lamp, light in lit do
		if not keep[lamp] then
			light:Destroy()
			lit[lamp] = nil
		end
	end
end
local elapsed, lampTime = 0, 0
Run.Heartbeat:Connect(function(dt)
	elapsed += dt
	lampTime += dt
	if elapsed < 0.15 then
		return
	end
	elapsed = 0
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local t = workspace:GetServerTimeNow() % 620
	local i = 1
	for n = 2, #fronts do
		if t >= fronts[n][1] then
			i = n
		end
	end
	local a, b = fronts[i], fronts[i % #fronts + 1]
	local nextTime = if i == #fronts then 620 else b[1]
	local k = math.clamp((t - nextTime + 45) / 45, 0, 1)
	k = k * k * (3 - 2 * k)
	local function blend(n)
		return a[n] + (b[n] - a[n]) * k
	end
	Lighting.ClockTime, Lighting.Brightness = blend(3), blend(4)
	atmosphere.Density, clouds.Cover, clouds.Density = blend(5), blend(6), blend(7)
	atmosphere.Color, atmosphere.Decay = a[8]:Lerp(b[8], k), a[9]:Lerp(b[9], k)
	clouds.Color = Color3.fromRGB(250, 235, 217)
		:Lerp(Color3.fromRGB(107, 123, 137), math.clamp((clouds.Cover - 0.4) * 1.5, 0, 1))
	local squall = (if i == 3 then 1 - k else 0) + (if i == 2 then k else 0)
	film.Saturation = 0.075 - squall * 0.22
	local wet = math.floor(squall * 50 + 0.5) / 50
	if RS:GetAttribute("LocalWetness") ~= wet then
		RS:SetAttribute("LocalWetness", wet)
		if math.abs(recentWet-wet)>=.08 or wet==0 or wet==1 then
			recentWet=wet
			for road,original in pavement do sheen(road,original) end
		end
	end
	local position = cam.CFrame.Position
	if lampTime >= 1 then
		lampTime = 0
		lamps(position, Lighting.ClockTime >= 17.5 or squall > 0.35)
	end
	source.Position = position + Vector3.new(-3, 23, -1)
	local roof = workspace:Raycast(position, Vector3.new(0, 100, 0), ray)
	rain.Rate = if roof then 0 else math.floor(265 * squall)
	local weather = if k < 0.5 then a[2] else b[2]
	if RS:GetAttribute("LocalWeather") ~= weather then
		RS:SetAttribute("LocalWeather", weather)
	end
end)
