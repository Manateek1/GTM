-- One gate per sample. A delivery requires a real stop inside the marker.
local Progress = {}
local RADIUS = 22

function Progress.begin(route)
	return { route = route, index = 1, started = 0 }
end

function Progress.sample(run, x, z, speed, now)
	local target = run.route.checkpoints[run.index]
	local dx, dz = x - target.x, z - target.z
	if dx * dx + dz * dz > RADIUS * RADIUS or (target.stop and math.abs(speed) > 7) then
		return nil
	end
	if run.index == 1 then
		run.started = now
	end
	run.index += 1
	if run.index > #run.route.checkpoints then
		return "finish", math.max(0.01, now - run.started)
	end
	return "gate"
end

return Progress
