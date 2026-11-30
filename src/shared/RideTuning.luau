local RideTuning = {}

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
	-- Leaves room beyond the Sierra coast's widest bend and its highest crest.
	return not (x >= -1215 and x <= 315 and z >= -1000 and z <= 315 and y >= -10 and y <= 100)
end
RideTuning.wheelRadius = 1.12
RideTuning.garageZ = 175
RideTuning.spawnX = { 0, -7, 7, -14, 14 }

function RideTuning.step(profile, speed, steer, gas, brake, dt, grade)
	local ratio = math.abs(speed) / profile.top
	local rate
	if gas > 0 and gas >= brake then
		rate = gas * (if speed < -0.5 then profile.brake else profile.acceleration * (1 - 0.48 * ratio))
	elseif brake > 0 then
		rate = -brake * (if speed > 0.5 then profile.brake else 17)
	else
		rate = -math.sign(speed) * math.min(math.abs(speed) / dt, 7 + 9 * ratio)
	end
	-- Only moving bikes roll on grades; neutral at a standstill holds the brake.
	if grade and math.abs(speed) > 0.7 then
		rate -= profile.gradeDrag * math.clamp(grade, -0.30, 0.30)
	end
	speed = math.clamp(speed + rate * dt, -13, profile.top)
	local turn = steer * profile.turn * math.min(math.abs(speed) / 14, 1) / (1 + 0.92 * ratio) * math.sign(speed)
	return speed, turn
end

return RideTuning
