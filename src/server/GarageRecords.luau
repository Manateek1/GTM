local DS = game:GetService("DataStoreService")
local Http = game:GetService("HttpService")
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Profile = require(script.Parent.GulfProfile)
local Goods = require(game.ReplicatedStorage.GTM.Shared.GulfGoods)
local Signals = require(script.Parent.GulfSignals)
local store = if game.PlaceId > 0 and not Run:IsStudio() then DS:GetDataStore("GTM_Riders_v1") else nil
local memory, active, busy = {}, {}, {}
local Records = { Changed = Instance.new("BindableEvent") }

local function display(player, d)
	player:SetAttribute("Credits", d.credits)
	player:SetAttribute("LifetimeCredits", d.lifetime)
	player:SetAttribute("GulfXP", d.xp)
	player:SetAttribute("GulfLevel", Goods.level(d.xp))
	for id, seconds in d.best do
		player:SetAttribute("Best_" .. id, seconds)
	end
end

function Records.id()
	return Http:GenerateGUID(false)
end
function Records.get(player)
	return active[player]
end

-- Every write transforms the latest DataStore value. Never overwrite a
-- newer session with an old in-memory profile when a player reconnects.
function Records.change(uid, change, op)
	op = op or Records.id()
	while busy[uid] do
		task.wait(0.04)
	end
	busy[uid] = true
	local accepted, reason, result
	local function update(previous)
		local d = Profile.open(previous)
		accepted, reason = Profile.apply(d, op, change)
		return d
	end
	local wrote = false
	for attempt = 1, 3 do
		local ok, value = pcall(function()
			if store then
				return store:UpdateAsync("r" .. uid, update)
			end
			memory[uid] = update(memory[uid])
			return memory[uid]
		end)
		if ok then
			result, wrote = value, true
			break
		end
		if attempt < 3 then
			task.wait(attempt)
		end
	end
	busy[uid] = nil
	if not wrote then
		warn("GTM profile update unavailable")
		return false, "Save service delayed. Try again shortly.", nil
	end
	local player = Players:GetPlayerByUserId(uid)
	if player and (not active[player] or result.revision >= active[player].revision) then
		active[player] = result
		display(player, result)
		Records.Changed:Fire(player)
	end
	return accepted, reason, result
end

function Records.open(player)
	while player.Parent and not active[player] do
		Records.change(player.UserId, function()
			return true
		end)
		if not active[player] then
			task.wait(8)
		end
	end
end

function Records.reward(player, credits, xp, id, seconds)
	local uid, op = player.UserId, Records.id()
	task.spawn(function()
		for attempt = 1, 4 do
			local ok = Records.change(uid, function(d)
				return Profile.credit(d, credits, xp, id, seconds)
			end, op)
			if ok then
				return
			end
			task.wait(attempt * 2)
		end
	end)
end

function Records.finish(player, route, seconds)
	Records.reward(player, route.reward, math.max(25, math.floor(route.reward / 3)), route.id, seconds)
end

function Records.start()
	Signals.Reward.Event:Connect(Records.reward)
	Players.PlayerAdded:Connect(Records.open)
	for _, player in Players:GetPlayers() do
		task.spawn(Records.open, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		active[player] = nil
	end)
	game:BindToClose(function()
		local deadline = os.clock() + 25
		while next(busy) and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return Records
