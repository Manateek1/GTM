-- One gate per sample. A delivery requires a real stop inside the marker.
local Progress = {}
local RADIUS = 22

function Progress.begin(route)
	return { route = route, index = 1, started = 0, stamps = 0, count = 0 }
end

local function inside(target, x, z, y, speed)
	local dx, dz = x - target.x, z - target.z
	return dx * dx + dz * dz <= RADIUS * RADIUS and math.abs(y - (target.y or 0)) <= 10
		and (not target.stop or math.abs(speed) <= 7)
end

function Progress.sample(run, x, z, speed, now, y)
	y = y or 0
	if run.route.kind == "PASSPORT" then
		for index, target in run.route.checkpoints do
			local bit = bit32.lshift(1, index - 1)
			if bit32.band(run.stamps, bit) == 0 and inside(target, x, z, y, speed) then
				run.stamps = bit32.bor(run.stamps, bit)
				run.count += 1
				if run.count == #run.route.checkpoints then return "finish", nil end
				return "stamp", index
			end
		end
		return nil
	end
	local target = run.route.checkpoints[run.index]
	if not target or not inside(target, x, z, y, speed) then return nil end
	if run.index == 1 and run.started == 0 then
		run.started = now
	end
	run.index += 1
	if run.index > #run.route.checkpoints then
		return "finish", math.max(0.01, now - run.started)
	end
	return "gate"
end

return Progress
