local RideTuning = {}
local gulf = require(if script then script.Parent.GulfMap else "./GulfMap")

-- Distances and speeds use Roblox studs and seconds.
RideTuning.order = { "Solano", "Brasa", "Sierra" }
RideTuning.profiles = {
	Solano = { name = "Solano R", top = 128, acceleration = 37, brake = 74, turn = 2.38, gradeDrag = 30 },
	Brasa = { name = "Brasa 650", top = 108, acceleration = 48, brake = 81, turn = 2.85, gradeDrag = 25 },
	Sierra = { name = "Sierra TT", top = 115, acceleration = 43, brake = 83, turn = 2.67, gradeDrag = 7 },
}
-- Lifetime credit milestones. Selecting a finish never spends wallet credits.
RideTuning.finishes = {
	{ name = "Factory", credits = 0 },
	{ name = "Tidepool", credits = 200, coat = "187CA0", trim = "EEDEA4", gloss = 0.12 },
	{ name = "Hibiscus", credits = 600, coat = "A72155", trim = "FFC36A", gloss = 0.16 },
	{ name = "Glacier", credits = 1250, coat = "D1DCD8", trim = "22735E", gloss = 0.09 },
	{ name = "Aurora", credits = 2400, coat = "6054A6", trim = "9BF0CB", gloss = 0.20 },
}
function RideTuning.unlockedCount(credits)
	local count = 1
	for index, finish in ipairs(RideTuning.finishes) do
		if credits < finish.credits then break end
		count = index
	end
	return count
end

function RideTuning.outOfBounds(x, y, z)
	local b = gulf.bounds
	return not (x >= b.minX - 35 and x <= b.maxX + 35 and z >= b.minZ - 35 and z <= b.maxZ + 35 and y >= -18 and y <= 420)
end
RideTuning.wheelRadius = 1.12
RideTuning.garageZ = 175
RideTuning.spawnX = { 0, -7, 7, -14, 14 }

function RideTuning.spawn(slot)
	local row = math.floor((slot - 1) / #RideTuning.spawnX)
	return RideTuning.spawnX[(slot-1) % #RideTuning.spawnX+1] + (if row % 100 >= 50 then -240 else 0),
		RideTuning.garageZ - (row % 50) * 8
end

function RideTuning.waterAt(x,z,margin)
	margin = margin or 0
	local wet = false
	for _,box in gulf.waterZones do
		if x >= box.minX + margin and x <= box.maxX - margin and z >= box.minZ + margin and z <= box.maxZ - margin then wet = true; break end
	end
	if not wet then return false end
	for _,box in gulf.waterObstacles do
		if x >= box.minX-margin and x <= box.maxX+margin and z >= box.minZ-margin and z <= box.maxZ+margin then return false end
	end
	return true
end

function RideTuning.step(profile, speed, steer, gas, brake, dt, grade, wetness)
	local ratio = math.abs(speed) / profile.top
	local wet = if not profile.mode or profile.mode=="road" then math.clamp(wetness or 0,0,1) else 0
	local stopForce = profile.brake * (1-0.23*wet)
	local rate
	if gas > 0 and gas >= brake then
		rate = gas * (if speed < -0.5 then stopForce else profile.acceleration * (1 - 0.48 * ratio) * (1 - 0.08*wet))
	elseif brake > 0 then
		rate = -brake * (if speed > 0.5 then stopForce else 17)
	else
		rate = -math.sign(speed) * math.min(math.abs(speed) / dt, 7 + 9 * ratio)
	end
	-- Only moving bikes roll on grades; neutral at a standstill holds the brake.
	if grade and math.abs(speed) > 0.7 then
		rate -= profile.gradeDrag * math.clamp(grade, -0.30, 0.30)
	end
	speed = math.clamp(speed + rate * dt, -13, profile.top)
	local turn = steer * profile.turn * math.min(math.abs(speed) / 14, 1) / (1 + 0.92 * ratio) * math.sign(speed)
	return speed, turn * (1 - 0.17 * wet * math.min(1,ratio*1.5))
end

return RideTuning
