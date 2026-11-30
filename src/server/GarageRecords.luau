local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Ledger = require(script.Parent.Ledger)
local store = if game.PlaceId > 0 and not RunService:IsStudio() then DataStoreService:GetDataStore("GTM_Riders_v1") else nil
local sessions = {}
local Records = {}

local function display(player, session)
	player:SetAttribute("Credits", session.base + session.earned)
	for id, time in pairs(session.best) do
		player:SetAttribute("Best_" .. id, time)
	end
end

function Records.open(player)
	if sessions[player] then return end
	local s = { id = HttpService:GenerateGUID(false), base = 0, earned = 0, best = {}, saved = 0, busy = false }
	sessions[player] = s
	display(player, s)
	if not store then return end
	task.spawn(function()
		local ok, data = pcall(function() return store:GetAsync("r" .. player.UserId) end)
		if sessions[player] ~= s then return end
		if ok and type(data) == "table" then
			s.base = tonumber(data.credits) or 0
			for id, time in pairs(data.best or {}) do
				s.best[id] = math.min(s.best[id] or math.huge, time)
			end
			display(player, s)
		elseif not ok then
			warn("GTM could not load prior records for this visit.")
		end
	end)
end

local function save(player, s)
	if not store or s.saved >= s.earned or s.busy then return end
	s.busy = true
	local target = s.earned
	local best = table.clone(s.best)
	local ok = pcall(function()
		store:UpdateAsync("r" .. player.UserId, function(previous)
			return Ledger.merge(previous, s.id, target, best)
		end)
	end)
	if ok then s.saved = target else warn("GTM could not save rider records yet.") end
	s.busy = false
end

function Records.finish(player, route, seconds)
	local s = sessions[player]
	if not s then return end
	s.earned += route.reward
	if seconds then
		s.best[route.id] = math.min(s.best[route.id] or math.huge, seconds)
	end
	display(player, s)
end

local function flush(player, s)
	for attempt = 1, 3 do
		while s.busy do task.wait(0.1) end
		if not store or s.saved >= s.earned then return end
		save(player, s)
		if s.saved < s.earned then task.wait(attempt) end
	end
end

function Records.start()
	Players.PlayerAdded:Connect(Records.open)
	for _, player in Players:GetPlayers() do Records.open(player) end
	Players.PlayerRemoving:Connect(function(player)
		local s = sessions[player]
		if s then
			flush(player, s)
			sessions[player] = nil
		end
	end)
	if not store then return end
	task.spawn(function()
		while task.wait(45) do
			for player, s in pairs(sessions) do task.spawn(save, player, s) end
		end
	end)
	game:BindToClose(function()
		local pending = 0
		for player, s in pairs(sessions) do
			pending += 1
			task.spawn(function()
				flush(player, s)
				pending -= 1
			end)
		end
		while pending > 0 do task.wait(0.1) end
	end)
end

return Records
