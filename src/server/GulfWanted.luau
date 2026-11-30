local Pathfinding = game:GetService("PathfindingService")
local shared = game:GetService("ReplicatedStorage").GTM.Shared
local Rules = require(shared.GulfActionRules)
local Nav = require(script.Parent.GulfRoadNav)
local Art = require(script.Parent.GulfUnitArt)
local Wanted = {}
local tierUnits = { { "warden" }, { "cruiser" }, { "response", "swat", "swat" }, { "heli" }, { "marine" } }
local speeds = { warden = 16, cruiser = 91, response = 74, swat = 18, heli = 125, marine = 90 }
local names = {
	warden = "Seawall patrol",
	cruiser = "Gulf patrol cruiser",
	response = "Gulf SRT van",
	swat = "SWAT tag team",
	heli = "Kestrel pursuit",
	marine = "Coast patrol cutter",
}
local budgets = { warden = 9, cruiser = 8, response = 5, swat = 10, heli = 4, marine = 5 }
local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end
local function foot(kind)
	return kind == "warden" or kind == "swat"
end

function Wanted.new(folder)
	local api = { states = {}, actors = {}, folder = folder }
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace:WaitForChild("City") }
	params.RespectCanCollide = true
	local function floor(p)
		local hit = workspace:Raycast(p + Vector3.yAxis * 5, -Vector3.yAxis * 18, params)
		return if hit and hit.Normal.Y > 0.65 then hit.Position else p
	end
	local function clearTier(state, tier)
		for i = #state.units, 1, -1 do
			local unit = state.units[i]
			if unit.tier > tier then
				unit.suspects[state] = nil
				if not next(unit.suspects) then
					api.actors[unit.model] = nil
					unit.model:Destroy()
				end
				table.remove(state.units, i)
			end
		end
	end
	local function spawn(state, tier, kind, p)
		local count, closest, distance = 0, nil, math.huge
		for _, existing in api.actors do
			if existing.kind == kind then
				count += 1
				local d = (p - existing.pos).Magnitude
				if not existing.suspects[state] and d < distance then
					closest, distance = existing, d
				end
			end
		end
		if closest and (distance < 145 or count >= budgets[kind]) then
			closest.suspects[state] = true
			table.insert(state.units, closest)
			return
		end
		if count >= budgets[kind] then
			return
		end
		local angle = (tier * 1.72 + #state.units) * 1.3
		local offset = Vector3.new(math.cos(angle), 0, math.sin(angle)) * (54 + tier * 8)
		local spawnAt
		if kind == "heli" then
			spawnAt = p + offset + Vector3.yAxis * 38
		elseif kind == "marine" then
			spawnAt = Nav.water(p + offset)
		else
			spawnAt = Nav.road(p + offset)
		end
		local model = Art.new(kind, names[kind], spawnAt, #state.units + 1)
		model:SetAttribute("OwnerId", state.player.UserId)
		model:SetAttribute("Faction", "Gulf Patrol")
		model.Parent = folder
		local unit = {
			model = model,
			tier = tier,
			kind = kind,
			pos = spawnAt,
			heading = Vector3.zAxis,
			nextPath = 0,
			path = {},
			index = 1,
			nextFoot = 0,
			stun = 0,
			suspects = { [state] = true },
		}
		api.actors[model] = unit
		table.insert(state.units, unit)
	end
	local function stars(state, p)
		local count = Rules.stars(state.heat)
		if count ~= state.tier then
			clearTier(state, count)
			for i = state.tier + 1, count do
				for _, kind in tierUnits[i] do
					spawn(state, i, kind, p)
				end
			end
			state.tier = count
			state.player:SetAttribute("WantedStars", count)
		end
	end
	local function safeFootStep(unit, target, now)
		local delta = target - unit.pos
		if delta.Magnitude < 0.1 then
			return target
		end
		local clear = not workspace:Raycast(unit.pos + Vector3.yAxis * 2, delta, params)
		if clear and math.abs(delta.Y) < 10 then
			return target
		end
		if now > unit.nextFoot and not unit.computing then
			unit.nextFoot = now + 2.4
			unit.computing = true
			task.spawn(function()
				local path = Pathfinding:CreatePath({
					AgentRadius = 2,
					AgentHeight = 4.5,
					AgentCanJump = false,
					WaypointSpacing = 8,
				})
				local ok = pcall(function()
					path:ComputeAsync(unit.pos + Vector3.yAxis * 2, target + Vector3.yAxis * 2)
				end)
				if unit.model.Parent and ok and path.Status == Enum.PathStatus.Success then
					unit.path = path:GetWaypoints()
					unit.index = 2
				end
				unit.computing = false
			end)
		end
		local spot = unit.path[unit.index]
		if spot then
			if (flat(spot.Position - unit.pos)).Magnitude < 2.8 then
				unit.index += 1
			end
			return spot.Position
		end
		return unit.pos
	end

	function api.offense(player, why, now)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root or not Rules.points[why] then
			return
		end
		local state = api.states[player]
		if not state then
			state = { player = player, heat = 0, contact = 0, tier = 0, lastOffense = now, units = {} }
			api.states[player] = state
		end
		Rules.offense(state, why, now)
		stars(state, root.Position)
		player:SetAttribute("Bounty", math.ceil(state.heat) * 12)
	end
	function api.clear(player)
		local state = api.states[player]
		if state then
			clearTier(state, 0)
			api.states[player] = nil
		end
		player:SetAttribute("WantedStars", 0)
		player:SetAttribute("Bounty", 0)
		player:SetAttribute("WantedContact", nil)
	end
	function api.hit(model, now)
		local unit = api.actors[model]
		if not unit or unit.stun > now then
			return false
		end
		unit.stun = now + 4.5
		unit.model:SetAttribute("TaggedUntil", unit.stun)
		return true
	end

	function api.tick(dt, now, onCapture)
		for player, state in api.states do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if not root then
				api.clear(player)
				continue
			end
			local p = root.Position - Vector3.yAxis * 2.5
			state.position = p
			for _, unit in state.units do
				local gap = (p - unit.pos).Magnitude
				if not unit.targetDistance or gap < unit.targetDistance then
					unit.targetDistance = gap
					unit.target = p
				end
			end
		end
		for _, unit in api.actors do
			local p = unit.target
			unit.target = nil
			unit.targetDistance = nil
			if not p or now < unit.stun then
				continue
			end
			local kind = unit.kind
			local aim
			if kind == "heli" then
				aim = p + Vector3.new(math.sin(now * 0.32) * 17, 34 + math.sin(now) * 1.5, math.cos(now * 0.32) * 17)
			elseif kind == "marine" then
				local coast = Nav.water(p)
				aim = if (coast - p).Magnitude < 38
					then coast
					else Nav.water(coast + Vector3.new(12, 0, math.sin(now * 0.12) * 34))
			elseif foot(kind) then
				local seek = if p.Y < -3 or (p - unit.pos).Magnitude > 190 then Nav.road(p) else p
				aim = safeFootStep(unit, seek, now)
			else
				if now >= unit.nextPath then
					unit.path = Nav.path(unit.pos, p)
					unit.index = 1
					unit.nextPath = now + 1.35
				end
				aim = unit.path[unit.index] or unit.pos
				if (aim - unit.pos).Magnitude < 3 then
					unit.index += 1
					aim = unit.path[unit.index] or aim
				end
			end
			local offset = aim - unit.pos
			if offset.Magnitude > 0.18 then
				local nextPos = unit.pos + offset.Unit * math.min(offset.Magnitude, speeds[kind] * dt)
				if foot(kind) then
					nextPos = floor(nextPos)
				end
				if kind == "marine" then
					nextPos = Nav.water(nextPos)
				end
				unit.pos = nextPos
				if flat(offset).Magnitude > 0.1 then
					unit.heading = flat(offset).Unit
				end
				unit.model.PrimaryPart.CFrame = CFrame.lookAt(unit.pos, unit.pos + unit.heading)
			end
		end
		for player, state in api.states do
			local p = state.position
			if not p then
				continue
			end
			local nearest = math.huge
			for _, unit in state.units do
				if now >= unit.stun and unit.kind ~= "heli" and math.abs(p.Y - unit.pos.Y) < 8 then
					local delta = p - unit.pos
					if delta.Magnitude < 20 and workspace:Raycast(unit.pos + Vector3.yAxis * 2, delta, params) then
						continue
					end
					nearest = math.min(nearest, delta.Magnitude)
				end
			end
			local captured = Rules.cool(state, now, dt, nearest)
			stars(state, p)
			player:SetAttribute("Bounty", math.ceil(state.heat) * 12)
			player:SetAttribute("WantedContact", if state.contact > 0 then math.ceil(4 - state.contact) else nil)
			if captured or state.heat <= 0 then
				api.clear(player)
				if captured then
					onCapture(player)
				end
			end
		end
	end
	return api
end
return Wanted
