local Progress = require("../src/server/Progress")
local Ledger = require("../src/server/Ledger")
local Routes = require("../src/shared/Routes")
local Coast = require("../src/shared/CoastRoad")

local function surveyed(gate)
	if math.abs(gate.x) <= 240 and math.abs(gate.z) <= 240 and (gate.x % 240 == 0 or gate.z % 240 == 0) then
		return gate.y == 0
	end
	for _, point in Coast.controls do
		if point.x == gate.x and point.z == gate.z and point.y == gate.y then return true end
	end
	return false
end

local ids = {}
for _, route in Routes do
	assert(not ids[route.id] and #route.checkpoints >= 4 and route.reward > 0)
	ids[route.id] = true
	local run = Progress.begin(route)
	for i, gate in route.checkpoints do
		assert(surveyed(gate), "Gate missing from city or mountain road survey: " .. gate.name)
		if i > 1 then
			local prior = route.checkpoints[i - 1]
			assert((gate.x-prior.x)^2 + (gate.z-prior.z)^2 > 44^2)
		end
		assert(Progress.sample(run, gate.x+32, gate.z+32, 0, 5 + i, gate.y) == nil)
		assert(Progress.sample(run, gate.x, gate.z, 0, 5 + i, gate.y + 20) == nil)
		if gate.stop then assert(Progress.sample(run, gate.x, gate.z, 15, 5 + i, gate.y) == nil) end
		local status, elapsed = Progress.sample(run, gate.x, gate.z, 0, 5 + i, gate.y)
		if route.kind == "PASSPORT" then
			assert(status == (if i < #route.checkpoints then "stamp" else "finish"))
			assert(run.count == i)
			assert(Progress.sample(run, gate.x, gate.z, 0, 6 + i, gate.y) == nil, "no duplicate stamps")
			continue
		end
		if i < #route.checkpoints then
			assert(status == "gate" and elapsed == nil)
		else
			assert(status == "finish" and elapsed == i - 1)
		end
	end
end

local state = Ledger.merge(nil, "A", 300, {sprint=30})
state = Ledger.merge(state, "A", 300, {sprint=30})
state = Ledger.merge(state, "B", 150, {sprint=32})
state = Ledger.merge(state, "A", 420, {sprint=27})
state = Ledger.merge(state, "A", 300, {sprint=30})
assert(state.credits == 570 and state.best.sprint == 27)
print("PASS: route ordering, off-road misses, courier stops, race clocks, replay-safe record merges.")
