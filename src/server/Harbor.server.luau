-- The flat water panels are also the edit-mode preview. In game, they form the
-- seabed below the animated Terrain water. All land and riding surfaces stay dry.
local bay = workspace.City:WaitForChild("Bahía del Sol")
local terrain = workspace.Terrain
terrain.WaterColor = Color3.fromRGB(55, 137, 152)
terrain.WaterTransparency = 0.42
terrain.WaterReflectance = 0.36
terrain.WaterWaveSize = 0.14
terrain.WaterWaveSpeed = 8

local function flood(panel)
	local surface = panel.Position.Y + panel.Size.Y * 0.5
	terrain:FillBlock(CFrame.new(panel.Position.X, surface - 6, panel.Position.Z),
		Vector3.new(panel.Size.X, 12, panel.Size.Z), Enum.Material.Water)
	panel.Position -= Vector3.new(0, 13, 0)
end
for _, name in {"Pacific water", "Channel water"} do
	flood(bay:WaitForChild(name))
end
local gulf = workspace.City:WaitForChild("Galveston Island"):WaitForChild("Gulf waterways")
for _, panel in gulf:GetChildren() do
	if panel:IsA("BasePart") then flood(panel) end
end
for _, part in bay:GetChildren() do
	if part.Name == "Tidal glint" then part.Transparency = 1 end
end
