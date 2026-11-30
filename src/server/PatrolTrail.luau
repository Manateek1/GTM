-- The patrol consumes the rider's polyline, so a sharp turn or a block between
-- two roads cannot make it cut straight across a building.
local Trail = {}
local CONTACT_SECONDS = 3
local function distance(ax, az, bx, bz)
	return math.sqrt((ax - bx)^2 + (az - bz)^2)
end

function Trail.new(x, z, now)
	return {
		x = x, z = z + 62, headingX = 0, headingZ = -1, time = now,
		lastX = x, lastZ = z, length = 62,
		nodes = {{x, z}}, first = 1, last = 1, contact = 0,
	}
end

local function advance(state, budget)
	while state.first <= state.last and budget > 0 do
		local nextPoint = state.nodes[state.first]
		local dx, dz = nextPoint[1] - state.x, nextPoint[2] - state.z
		local segment = math.sqrt(dx * dx + dz * dz)
		local travel = math.min(segment, budget)
		if segment > 0.0001 then
			state.headingX, state.headingZ = dx / segment, dz / segment
			state.x += state.headingX * travel
			state.z += state.headingZ * travel
		end
		budget -= travel
		state.length = math.max(0, state.length - travel)
		if travel < segment then break end
		state.nodes[state.first] = nil
		state.first += 1
	end
	if state.first > state.last then
		state.first, state.last = 1, 0
	end
end

function Trail.step(state, x, z, now)
	-- A delayed server tick never consumes the entire warning period at once.
	local dt = math.clamp(now - state.time, 0, 0.4)
	state.time = now
	local travel = distance(x, z, state.lastX, state.lastZ)
	if travel >= 1.6 then
		state.last += 1
		state.nodes[state.last] = {x, z}
		state.length += travel
		state.lastX, state.lastZ = x, z
	end
	local pace = 40 + math.max(0, state.length - 40) * 0.76
	advance(state, math.max(math.max(0, state.length - 205), pace * dt))
	local gap = distance(x, z, state.x, state.z)
	if gap <= 13 then
		state.contact += dt
	elseif gap > 17 then
		state.contact = 0
	end
	local remaining = if state.contact > 0 then math.max(0, CONTACT_SECONDS - state.contact) else -1
	return gap, remaining, state.contact >= CONTACT_SECONDS
end

return Trail
