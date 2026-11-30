local Traffic = {}
local function mannequin(model, color)
	local person = Instance.new("Model")
	person.Name = "City motorist"
	local saddle = model.Saddle
	local function part(name, size, offset, shade, oval)
		local p = Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Color = name, size, saddle.CFrame * offset, shade
		if oval then
			p.Shape = Enum.PartType.Ball
		end
		p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
		p.Parent = person
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1, weld.Parent = saddle, p, p
	end
	local skin = Color3.fromHex("B67F61")
	part("Jacket", Vector3.new(1.25, 1.28, 0.67), CFrame.new(0, 0.85, 0), color)
	part("Head", Vector3.new(0.87, 0.86, 0.81), CFrame.new(0, 1.90, -0.05), skin, true)
	part("Hair", Vector3.new(0.90, 0.40, 0.83), CFrame.new(0, 2.19, -0.01), Color3.fromHex("342F2C"), true)
	for _, side in { -1, 1 } do
		part(
			"Sleeve",
			Vector3.new(0.42, 0.80, 0.46),
			CFrame.new(side * 0.74, 0.92, -0.19) * CFrame.Angles(-0.65, 0, side * 0.05),
			color
		)
		part("Hand", Vector3.new(0.33, 0.36, 0.4), CFrame.new(side * 0.74, 0.69, -0.60), skin, true)
	end
	person.Parent = model
	return person
end

function Traffic.create(model, key, start)
	local nodes = if key == "Muscle"
		then {
			Vector3.new(-10, start.Y, 645),
			Vector3.new(-10, start.Y, 490),
			Vector3.new(-230, start.Y, 490),
			Vector3.new(-230, start.Y, 790),
			Vector3.new(-10, start.Y, 790),
		}
		else {
			Vector3.new(-250, start.Y, 785),
			Vector3.new(-250, start.Y, 810),
			Vector3.new(-450, start.Y, 810),
			Vector3.new(-450, start.Y, 1110),
			Vector3.new(-250, start.Y, 1110),
		}
	return {
		nodes = nodes,
		index = 2,
		position = nodes[1],
		direction = Vector3.zAxis,
		person = mannequin(model, if key == "Pickup" then Color3.fromHex("527453") else Color3.fromHex("777992")),
	}
end

function Traffic.step(model, traffic, dt, players)
	local goal = traffic.nodes[traffic.index]
	local delta = goal - traffic.position
	if delta.Magnitude < 1.1 then
		traffic.index = traffic.index % #traffic.nodes + 1
		goal = traffic.nodes[traffic.index]
		delta = goal - traffic.position
	end
	if delta.Magnitude < 0.01 then
		return
	end
	local nextDir = delta.Unit
	local visible = false
	for _, p in players do
		local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if r then
			local gap = r.Position - traffic.position
			if gap.Magnitude < 270 then
				visible = true
			end
			if gap.Magnitude < 14 and gap:Dot(nextDir) > -1 then
				return
			end
		end
	end
	if not visible then
		return
	end
	traffic.position += nextDir * math.min(delta.Magnitude, dt * 13)
	local blend = traffic.direction:Lerp(nextDir, math.clamp(dt * 5, 0, 1))
	traffic.direction = if blend.Magnitude > 0.15 then blend.Unit else nextDir
	model:PivotTo(CFrame.lookAt(traffic.position, traffic.position + traffic.direction))
end
return Traffic
