local route = require(game.ReplicatedStorage.GTM.Shared.FerryRoute)
local vessel = Instance.new("Model")
vessel.Name, vessel.ModelStreamingMode = "Channel ferry hull", Enum.ModelStreamingMode.Atomic
local function box(name, size, offset)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame = name, size, CFrame.new(offset)
	p.Anchored, p.Transparency, p.CanTouch = true, 1, false
	p.Parent = vessel
	return p
end
-- Ferry art pivots on the passenger deck; these two shared solids follow it
-- so every pilot and passenger encounters the same moving vessel.
vessel.PrimaryPart = box("Passenger deck", Vector3.new(14.8, 0.8, 26), Vector3.zero)
box("Hull", Vector3.new(13.6, 3.6, 29), Vector3.new(0, -1.9, -1))
box("Wheelhouse", Vector3.new(10.8, 4.1, 16.8), Vector3.new(0, 2.2, -3.2))
vessel:PivotTo(route(workspace:GetServerTimeNow()))
vessel.Parent = workspace:WaitForChild("City")
while task.wait(0.125) do
	vessel:PivotTo(route(workspace:GetServerTimeNow()))
end
