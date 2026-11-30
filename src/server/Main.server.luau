local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage.GTM
local contract = shared.Events.Contract
local routes = require(shared.Shared.Routes)
local Progress = require(script.Parent.Progress)
local Pursuit = require(script.Parent.Pursuit)
local Records = require(script.Parent.GarageRecords)
local Bikes = require(script.Parent.Bikes)

local runs, requestedAt = {}, {}
local byId = {}
for _, route in routes do byId[route.id] = route end

local function reset(player, message)
	runs[player] = nil
	Pursuit.clear(player)
	player:SetAttribute("StartedAt", 0)
	player:SetAttribute("GateIndex", 0)
	player:SetAttribute("RouteId", "")
	player:SetAttribute("LastResult", message)
end

local function onJoin(player)
	reset(player, "")
	player:GetAttributeChangedSignal("RideNumber"):Connect(function()
		if runs[player] then reset(player, "Back at the garage • event ended") end
	end)
	player.CharacterRemoving:Connect(function()
		if runs[player] then reset(player, "Rider reset • event ended") end
	end)
end

Records.start()
Players.PlayerAdded:Connect(onJoin)
for _, player in Players:GetPlayers() do onJoin(player) end
Players.PlayerRemoving:Connect(function(player)
	Pursuit.clear(player)
	runs[player], requestedAt[player] = nil, nil
end)

contract.OnServerEvent:Connect(function(player, action, id)
	local now = workspace:GetServerTimeNow()
	if now - (requestedAt[player] or 0) < 0.25 then return end
	requestedAt[player] = now
	if action == "cancel" and runs[player] then
		reset(player, "Event cancelled")
	elseif action == "start" and not runs[player] and type(id) == "string" and byId[id] then
		local run = Progress.begin(byId[id])
		runs[player] = run
		player:SetAttribute("GateIndex", 1)
		player:SetAttribute("StartedAt", 0)
		player:SetAttribute("LastResult", "")
		player:SetAttribute("RouteId", id)
	end
end)

Bikes.start(function(player, position, speed)
	local run = runs[player]
	if not run then return end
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
	local status, seconds = Progress.sample(run, position.X, position.Z, speed, now)
	if status == "gate" then
		player:SetAttribute("StartedAt", run.started)
		player:SetAttribute("GateIndex", run.index)
	elseif status == "finish" then
		Records.finish(player, run.route, seconds)
		reset(player, string.format("%s  •  %.2fs  •  +%d CR", run.route.name, seconds, run.route.reward))
	end
end)
