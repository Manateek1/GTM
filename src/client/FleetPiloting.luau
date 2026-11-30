local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage.GTM.Shared
local Tuning = require(shared.RideTuning)
local Gulf = require(shared.GulfMap)
local Piloting = {}

local function waterRoom(pos, forward, spec)
	local side = forward:Cross(Vector3.yAxis)
	for _, endSign in { -1, 1 } do
		local tip = pos + forward * (endSign * spec.length * 0.37)
		for _, sign in { -1, 1 } do
			local p = tip + side * (sign * spec.width * 0.34)
			if not Tuning.waterAt(p.X, p.Z) then
				return false
			end
		end
	end
	return true
end

function Piloting.velocity(item, heading, speed, steer, climb, dt, probe)
	local root, profile = item.root, item.profile
	local mode = profile.mode or "road"
	local nextPos = root.Position + heading * speed * dt
	local up = if mode == "road" then item.normal else Vector3.yAxis
	local tangent = heading - up * heading:Dot(up)
	local frame = CFrame.lookAt(Vector3.zero, tangent, up)
	if mode == "water" then
		if not waterRoom(nextPos, heading, profile) then
			speed = 0
		end
		local ripple = math.sin(os.clock() * 2.4) * 0.10
		root.Lift.LineVelocity = math.clamp((Gulf.waterY + profile.height + ripple - root.Position.Y) * 5, -14, 14)
		frame *= CFrame.Angles(
			math.min(math.abs(speed) / profile.top, 1) * 0.045,
			0,
			-steer * math.min(math.abs(speed) / profile.top, 1) * 0.14
		)
	elseif mode == "air" then
		local minY = Gulf.waterY + 2.3
		if root.Position.Y < minY + 1 then
			climb = math.max(climb, math.clamp(minY - root.Position.Y, 0, 1))
		end
		if root.Position.Y > 245 then
			climb = math.min(climb, 0)
		end
		root.Lift.LineVelocity = climb * (if climb > 0 then 46 else 36)
		frame *= CFrame.Angles(-speed / profile.top * 0.13, 0, -steer * 0.12)
	elseif root.Position.Y < 7 and Tuning.waterAt(nextPos.X, nextPos.Z) then
		-- Bridge and pier footprints are explicitly excluded from Gulf water.
		local support = workspace:Raycast(nextPos + Vector3.yAxis * 1.7, -Vector3.yAxis * 4.7, probe)
		if not support then
			speed = 0
		end
	end
	local direction = heading * speed
	if math.abs(speed) > 1 then
		local width = profile.width or 1.32
		local length = profile.length or 4.55
		local center = root.Position + Vector3.yAxis * (if mode == "road" then 0.40 else 0)
		local box = CFrame.lookAt(center, center + heading)
		local sweep = workspace:Blockcast(
			box,
			Vector3.new(width * 0.84, if mode == "air" then 1.60 else 0.68, length * 0.78),
			heading * math.sign(speed) * (math.abs(speed) * dt + 0.32),
			probe
		)
		if sweep and math.abs(sweep.Normal.Y) < 0.65 then
			speed = math.sign(speed) * math.min(math.abs(speed), math.max(0, sweep.Distance - 0.32) / dt)
			direction = heading * speed
		end
	end
	root.Steering.CFrame = frame
	root.Drive.PlaneVelocity = Vector2.new(direction.X, direction.Z)
	return speed
end

function Piloting.animate(item, dt, vel, steer)
	local root = item.root
	local ratio = math.abs(vel) / item.profile.top
	if item.profile.mode == "air" then
		item.angle = (item.angle + dt * (if item.model:GetAttribute("RiderId") then 33 else 0)) % (2 * math.pi)
		for _, j in item.motors do
			j.motor.C0 = j.base
				* (
					if j.motor.Name == "MainRotor"
						then CFrame.Angles(0, item.angle, 0)
						else CFrame.Angles(item.angle * 2.5, 0, 0)
				)
		end
	elseif item.profile.mode == "road" then
		item.angle = (item.angle - vel * dt / item.profile.height) % (2 * math.pi)
		for _, j in item.motors do
			j.motor.C0 = j.base
				* CFrame.Angles(0, if j.front then -steer * 0.35 else 0, 0)
				* CFrame.Angles(item.angle, 0, 0)
		end
	end
	item.sound.PlaybackSpeed = 0.84 + math.min(ratio, 1) * 0.82
end
return Piloting
