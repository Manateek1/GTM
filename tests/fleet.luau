local Tuning = require("../src/shared/RideTuning")
local Catalog = require("../src/shared/FleetCatalog")
local Gulf = require("../src/shared/GulfMap")
local seen = {}
for i = 1, 200 do
	local x, z = Tuning.spawn(i)
	local position = x .. "/" .. z
	assert(not seen[position], "large garage has an overlapping spawn")
	assert(math.abs(x) <= 14 and math.abs(z) < 230 and not Tuning.outOfBounds(x, 2, z))
	seen[position] = true
end
local keys = { Jetski = "jetSki", Cutter = "cutter", Yacht = "yacht", Speedboat = "speedboat" }
for key, point in keys do
	local spec, p = Catalog[key], Gulf.points[point]
	assert(spec.mode == "water" and spec.passengers >= 1)
	for _, side in { -1, 1 } do
		for _, endSign in { -1, 1 } do
			assert(
				Tuning.waterAt(p.x + spec.length / 2 * endSign, p.z + spec.width / 2 * side),
				"berth clipped the docks: " .. key
			)
		end
	end
end
assert(not Tuning.waterAt(Gulf.points.airport.x, Gulf.points.airport.z))
assert(not Tuning.waterAt(385, 633), "yacht dock must block water movement")
assert(not Tuning.waterAt(Gulf.points.oilA.x, Gulf.points.oilA.z), "oil platform must block boating")
assert(not Tuning.outOfBounds(Gulf.points.airport.x, 210, Gulf.points.airport.z))
assert(Tuning.outOfBounds(0, -50, 0))
for key, spec in Catalog do
	local speed = 0
	for _ = 1, 800 do
		speed = Tuning.step(spec, speed, 0, 1, 0, 1 / 60)
	end
	assert(speed == spec.top, key .. " speed did not match catalog")
end
local function stoppingDistance(spec, wet)
	local speed, distance = 80, 0
	for _ = 1, 500 do
		speed = Tuning.step(spec, speed, 0, 0, 1, 1 / 60, 0, wet)
		if speed <= 0 then
			break
		end
		distance += speed / 60
	end
	return distance
end
for _, land in { Catalog.Muscle, Tuning.profiles.Solano } do
	assert(stoppingDistance(land, 1) > stoppingDistance(land, 0) * 1.20, "wet road should lengthen braking distance")
	local _, dryTurn = Tuning.step(land, 75, 1, 0, 0, 1 / 60, 0, 0)
	local _, wetTurn = Tuning.step(land, 75, 1, 0, 0, 1 / 60, 0, 1)
	assert(wetTurn < dryTurn, "wet high-speed grip")
end
assert(
	stoppingDistance(Catalog.Yacht, 1) == stoppingDistance(Catalog.Yacht, 0),
	"road wetness must not affect marine handling"
)
print("200 garage spots, seven vehicle profiles, air limits, water edges and four safe berths passed.")
