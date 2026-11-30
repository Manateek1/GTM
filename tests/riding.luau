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
local rally = Tuning.profiles.Sierra
for _, spec in {fast, agile, rally} do
	local flat = Tuning.step(spec, 50, 0, 1, 0, 1/30, 0)
	local climb = Tuning.step(spec, 50, 0, 1, 0, 1/30, 0.075)
	local descent = Tuning.step(spec, 50, 0, 1, 0, 1/30, -0.075)
	assert(climb < flat and flat < descent)
	assert(Tuning.step(spec, 0, 0, 0, 0, 1/30, 0.075) == 0)
end
assert(rally.gradeDrag < fast.gradeDrag and rally.gradeDrag < agile.gradeDrag)
for i, finish in ipairs(Tuning.finishes) do
	assert(Tuning.unlockedCount(finish.credits) == i)
	if i > 1 then assert(Tuning.unlockedCount(finish.credits - 1) == i - 1) end
end
assert(Tuning.unlockedCount(100000) == #Tuning.finishes)
local road = require("../src/shared/CoastRoad")
for _, point in road.samples do
	for _, edge in {-road.width/2, road.width/2} do
		assert(not Tuning.outOfBounds(point.x + edge, point.y + 1.25, point.z + edge), "all rally road edges must allow riding")
	end
end
assert(Tuning.outOfBounds(0, -20, 0) and Tuning.outOfBounds(0/0, 0, 0))
print("Ride tuning, coast bounds and earned finishes passed for three motorcycles.")
