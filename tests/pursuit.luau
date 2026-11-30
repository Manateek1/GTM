local Trail = require("../src/server/PatrolTrail")
local state = Trail.new(0, 70, 0)
local warned, caught = false, false
for tick = 1, 85 do
	local _, remaining, captured = Trail.step(state, 0, 70, tick / 10)
	if remaining > 0 then warned = true end
	if captured then
		assert(warned and tick > 30, "capture needs a full warning")
		caught = true
		break
	end
end
assert(caught, "a stopped rider should be caught")

state = Trail.new(0, 70, 0)
for tick = 1, 30 do
	Trail.step(state, 0, 70 - 6 * tick, tick / 10)
end
for tick = 1, 35 do
	local _, _, captured = Trail.step(state, tick * 6, -110, 3 + tick / 10)
	assert(not captured)
	assert(math.abs(state.x) < 0.001 or math.abs(state.z + 110) < 0.001, "patrol must follow the corner")
end
assert(state.x > 100, "patrol should round the corner")

state = Trail.new(0, 70, 0)
for tick = 1, 29 do Trail.step(state, 0, 70, tick / 10) end
assert(state.contact > 0 and state.contact < 3)
for tick = 1, 8 do
	local _, _, captured = Trail.step(state, 0, 70 - tick * 10, 2.9 + tick / 10)
	assert(not captured, "accelerating in time must escape")
end
assert(state.contact == 0, "warning must reset after gaining a gap")
for tick = 1, 500 do
	Trail.step(state, 0, -10 - tick * 12, 3.7 + tick / 10)
	assert(state.length <= 205.001 and state.last - state.first < 140)
end
print("Patrol trail, capture warning, escape and bounded history passed.")
