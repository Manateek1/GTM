return function(now)
	local t = (now % 180) * 2 * math.pi / 180
	local position = Vector3.new(618 + 53 * math.cos(t), -4.85 + 0.19 * math.sin(1.2 * now), -98 + 398 * math.sin(t))
	local forward = Vector3.new(-53 * math.sin(t), 0, 398 * math.cos(t))
	return CFrame.lookAt(position, position + forward) * CFrame.Angles(0, 0, 0.018 * math.sin(now))
end
