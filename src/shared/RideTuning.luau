local RideTuning = {}

-- Distances and speeds use Roblox studs and seconds.
RideTuning.order = { "Solano", "Brasa" }
RideTuning.profiles = {
	Solano = { name = "Solano R", top = 128, acceleration = 37, brake = 74, turn = 2.38 },
	Brasa = { name = "Brasa 650", top = 108, acceleration = 48, brake = 81, turn = 2.85 },
}
RideTuning.wheelRadius = 1.12
RideTuning.garageZ = 175
RideTuning.spawnX = { 0, -7, 7, -14, 14 }

function RideTuning.step(profile, speed, steer, gas, brake, dt)
	local ratio = math.abs(speed) / profile.top
	local rate
	if gas > 0 and gas >= brake then
		rate = gas * (if speed < -0.5 then profile.brake else profile.acceleration * (1 - 0.48 * ratio))
	elseif brake > 0 then
		rate = -brake * (if speed > 0.5 then profile.brake else 17)
	else
		rate = -math.sign(speed) * math.min(math.abs(speed) / dt, 7 + 9 * ratio)
	end
	speed = math.clamp(speed + rate * dt, -13, profile.top)
	local turn = steer * profile.turn * math.min(math.abs(speed) / 14, 1) / (1 + 0.92 * ratio) * math.sign(speed)
	return speed, turn
end

return RideTuning
