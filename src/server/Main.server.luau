local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage.GTM
local contract = shared.Events.Contract
local routes = require(shared.Shared.Routes)
local Progress = require(script.Parent.Progress)
local Pursuit = require(script.Parent.Pursuit)
local Festival = require(script.Parent.Festival)
local Records = require(script.Parent.GarageRecords)
local Bikes = require(script.Parent.Bikes)

local runs, requestedAt, albums = {}, {}, {}
local byId = {}
for _, route in routes do byId[route.id] = route end
local festival = Festival.new()

local function announce()
	shared:SetAttribute("CrewDeadline", festival.deadline)
	shared:SetAttribute("CrewCount", festival:count())
	shared:SetAttribute("CrewPhase", festival.phase)
end

local function reset(player, message)
	local run = runs[player]
	if run and run.route.id == "festivalcup" then
		festival:leave(player.UserId)
		Bikes.release(player)
		announce()
	end
	runs[player] = nil
	Pursuit.clear(player)
	player:SetAttribute("RaceFinished", false)
	player:SetAttribute("RacePlace", nil)
	player:SetAttribute("StartedAt", 0)
	player:SetAttribute("GateIndex", 0)
	player:SetAttribute("RouteId", "")
	player:SetAttribute("LastResult", message)
end

local function updateAlbum(player, run)
	local count = if run then run.count else 0
	albums[player] = if run then {stamps = run.stamps, count = count} else nil
	player:SetAttribute("StampCount", count)
	player:SetAttribute("StampMask", if run then run.stamps else 0)
end

local function onJoin(player)
	reset(player, "")
	updateAlbum(player, nil)
	player:GetAttributeChangedSignal("RideNumber"):Connect(function()
		if runs[player] then reset(player, "Back at the garage • event ended") end
	end)
	player.CharacterRemoving:Connect(function()
		if runs[player] then reset(player, "Rider reset • event ended") end
	end)
end

announce()
Records.start()
Players.PlayerAdded:Connect(onJoin)
for _, player in Players:GetPlayers() do onJoin(player) end
Players.PlayerRemoving:Connect(function(player)
	festival:leave(player.UserId)
	announce()
	Pursuit.clear(player)
	runs[player], requestedAt[player], albums[player] = nil, nil, nil
end)

contract.OnServerEvent:Connect(function(player, action, id)
	local now = workspace:GetServerTimeNow()
	if now - (requestedAt[player] or 0) < 0.25 then return end
	requestedAt[player] = now
	if action == "cancel" and runs[player] then
		reset(player, "Back to free ride")
	elseif action == "start" and not runs[player] and not player:GetAttribute("StoryId") and type(id) == "string" and byId[id] then
		local run = Progress.begin(byId[id])
		if id == "festivalcup" then
			if not festival:join(player.UserId, player.DisplayName, now) then
				player:SetAttribute("LastResult", "The race grid has closed")
				return
			end
			run.index = 0
			announce()
		elseif run.route.kind == "PASSPORT" and albums[player] then
			run.stamps, run.count = albums[player].stamps, albums[player].count
		end
		runs[player] = run
		player:SetAttribute("GateIndex", run.index)
		player:SetAttribute("StartedAt", 0)
		player:SetAttribute("LastResult", "")
		player:SetAttribute("RouteId", id)
	end
end)

local function closeHeat(completed)
	local results = if completed then festival:standings() else nil
	local participants = {}
	for id in festival.entries do table.insert(participants, id) end
	for _, id in participants do
		local player = Players:GetPlayerByUserId(id)
		local inHeat = player and runs[player] and runs[player].route.id == "festivalcup"
		local finished = festival.entries[id].state == "finished"
		if inHeat then
			reset(player, if completed then "" else "Grid closed • two mounted riders are needed")
		end
		if player and results and (inHeat or finished) then
			player:SetAttribute("RaceResults", results)
			player:SetAttribute("RaceResultNumber", (player:GetAttribute("RaceResultNumber") or 0) + 1)
		end
	end
	festival = Festival.new()
	announce()
end

local function stage(go)
	local ids = {}
	for id in festival.entries do table.insert(ids, id) end
	table.sort(ids)
	local started = 0
	for i, id in ids do
		local player = Players:GetPlayerByUserId(id)
		local run = player and runs[player]
		local entry = festival.entries[id]
		if not go then
			local columns = math.min(#ids, 5)
			entry.gridX = ((i - 1) % columns - (columns - 1) / 2) * 7
			entry.gridZ = 130 + math.floor((i - 1) / columns) * 10
		end
		if run and Bikes.stage(player, entry.gridX, entry.gridZ, 0, not go) then
			started += 1
			if go then
				run.index, run.started = 1, festival.started
				run.lastPosition, run.lastSample = nil, nil
				player:SetAttribute("StartedAt", run.started)
				player:SetAttribute("GateIndex", 1)
			end
		elseif run then
			reset(player, "Mount your bike to join the next grid")
		else
			festival:leave(id)
		end
	end
	if started < 2 then closeHeat(false) else announce() end
end

task.spawn(function()
	while task.wait(0.15) do
		if festival.phase ~= "idle" then
			local action = festival:advance(workspace:GetServerTimeNow(), #Players:GetPlayers())
			if action == "stage" then stage(false)
			elseif action == "go" then stage(true)
			elseif action == "cancel" or action == "results" then closeHeat(action == "results") end
			if festival.phase == "running" then
				local positions=festival:positions()
				for id in festival.entries do
					local rider = Players:GetPlayerByUserId(id)
					if rider and runs[rider] and runs[rider].route.id == "festivalcup" then
						rider:SetAttribute("RacePlace", positions[id])
					end
				end
			end
		end
	end
end)

Bikes.start(function(player, position, speed)
	local run = runs[player]
	if not run then return end
	local crew = run.route.id == "festivalcup"
	if crew then
		local racer = festival.entries[player.UserId]
		if festival.phase ~= "running" or not racer or racer.state ~= "ready" or run.index == 0 then return end
	end
	local now = workspace:GetServerTimeNow()
	if run.lastPosition then
		local distance = (position - run.lastPosition).Magnitude
		if distance > 14 + 160 * (now - run.lastSample) then
			reset(player, "Ride interrupted • choose an event to restart")
			return
		end
	end
	run.lastPosition, run.lastSample = position, now
	if run.route.id == "redline" and run.started > 0 and Pursuit.sample(player, position, now) then
		reset(player, "Patrol caught up • try another run")
		return
	end
	local status, value = Progress.sample(run, position.X, position.Z, speed, now, position.Y)
	if crew and run.route.checkpoints[run.index] then
		local target = run.route.checkpoints[run.index]
		local entry = festival.entries[player.UserId]
		entry.index = run.index
		entry.distance = (position.X - target.x)^2 + (position.Z - target.z)^2
	end
	if status == "gate" then
		player:SetAttribute("StartedAt", run.started)
		player:SetAttribute("GateIndex", run.index)
	elseif status == "stamp" then
		updateAlbum(player, run)
		player:SetAttribute("LastResult", run.route.checkpoints[value].name .. "  •  stamp collected")
	elseif status == "finish" then
		if crew then
			local seconds = festival:finish(player.UserId, now)
			if seconds then
				Records.finish(player, run.route, seconds)
				announce()
				player:SetAttribute("GateIndex", 0)
				player:SetAttribute("RaceFinished", true)
				player:SetAttribute("LastResult", string.format("Across the line  •  %.2fs  •  +%d CR", seconds, run.route.reward))
			end
		else
			Records.finish(player, run.route, value)
			local result = if value then string.format("%s  •  %.2fs", run.route.name, value) else "Festival passport complete"
			if run.route.kind == "PASSPORT" then updateAlbum(player, nil) end
			reset(player, string.format("%s  •  +%d CR", result, run.route.reward))
		end
	end
end)
