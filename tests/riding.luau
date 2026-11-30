local Tuning = require("../src/shared/RideTuning")

for _, spec in Tuning.profiles do
	local speed, turn = 0, 0
	for _ = 1, 900 do speed = Tuning.step(spec, speed, 0, 1, 0, 1/60) end
	assert(speed == spec.top, "throttle must approach the build's actual speed limit")
	local before = speed
	for _ = 1, 35 do speed, turn = Tuning.step(spec, speed, 1, 0, 1, 1/60) end
	assert(speed < before - 25 and speed > 0 and turn > 0, "braking into a right turn")
	for _ = 1, 500 do speed, turn = Tuning.step(spec, speed, 1, 0, 1, 1/60) end
	assert(speed == -13 and turn < 0, "low-speed reverse and reverse steering")
	for _ = 1, 500 do speed, turn = Tuning.step(spec, speed, 1, 0, 0, 1/60) end
	assert(math.abs(speed) < 0.001 and math.abs(turn) < 0.001, "coasting should settle the bike")
end

local fast, agile = Tuning.profiles.Solano, Tuning.profiles.Brasa
local fastSpeed, fastTurn = Tuning.step(fast, 30, 1, 1, 0, 1/60)
local agileSpeed, agileTurn = Tuning.step(agile, 30, 1, 1, 0, 1/60)
assert(agileSpeed > fastSpeed and agileTurn > fastTurn and fast.top > agile.top, "builds need distinct handling")
assert(#Tuning.spawnX == 5)
print("Ride tuning passed for both motorcycles.")
