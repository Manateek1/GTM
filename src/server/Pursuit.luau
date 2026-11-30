local Trail = require(script.Parent.PatrolTrail)
local Pursuit = {}
local active = {}

local markers = Instance.new("Folder")
markers.Name = "GTMPatrols"
markers.Parent = workspace

local function place(state)
	local p = Vector3.new(state.trail.x, 0, state.trail.z)
	state.marker.CFrame = CFrame.lookAt(p, p + Vector3.new(state.trail.headingX, 0, state.trail.headingZ))
end

function Pursuit.sample(player, position, now)
	local state = active[player]
	if not state then
		local marker = Instance.new("Part")
		marker.Name = tostring(player.UserId)
		marker.Transparency = 1
		marker.Size = Vector3.one
		marker.Anchored = true
		marker.CanCollide = false
		marker.CanTouch = false
		marker.CanQuery = false
		marker.CastShadow = false
		state = {trail = Trail.new(position.X, position.Z, now), marker = marker, sent = now}
		active[player] = state
		place(state)
		marker.Parent = markers
		player:SetAttribute("PatrolGap", 62)
		player:SetAttribute("PatrolHold", -1)
		return false
	end
	local gap, remaining, caught = Trail.step(state.trail, position.X, position.Z, now)
	if now - state.sent >= 1/10 or caught then
		state.sent = now
		place(state)
		player:SetAttribute("PatrolGap", math.round(gap))
		player:SetAttribute("PatrolHold", if remaining < 0 then -1 else math.ceil(remaining * 10) / 10)
	end
	return caught
end

function Pursuit.clear(player)
	local state = active[player]
	if state then
		state.marker:Destroy()
		active[player] = nil
		player:SetAttribute("PatrolGap", nil)
		player:SetAttribute("PatrolHold", nil)
	end
end

return Pursuit
