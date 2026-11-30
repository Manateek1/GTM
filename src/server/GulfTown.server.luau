local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage").GTM
local Goods = require(RS.Shared.GulfGoods)
local Places = require(RS.Shared.GulfPlaces)
local Work = require(RS.Shared.GulfWork)
local Records = require(script.Parent.GarageRecords)
local Profile = require(script.Parent.GulfProfile)
local Exchange = require(script.Parent.GulfExchange)
local Crews = require(script.Parent.GulfCrews)
local Properties = require(script.Parent.GulfProperties)
local Signals = require(script.Parent.GulfSignals)
local Bikes = require(script.Parent.Bikes)
local remote = Instance.new("RemoteFunction")
remote.Name, remote.Parent = "GulfTown", RS.Events
local open = Instance.new("RemoteEvent")
open.Name, open.Parent = "GulfCounter", RS.Events
local jobs, calls, lastCall, retrying = {}, {}, {}, {}

local function near(p, key)
	if p:GetAttribute("InsideProperty") == key then
		return true
	end
	local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	local loc = Places[key]
	return r and loc and (r.Position - Vector3.new(loc.x, 3, loc.z)).Magnitude < 32
end
local function brief(p, job)
	local stop = if job then (if job.loaded then job.def.to else job.def.via) else nil
	p:SetAttribute("ShiftStop", stop)
	p:SetAttribute("ShiftText", if job then (if job.loaded then job.def.drop else job.def.load) else nil)
end
local function snapshot(p)
	local d = Records.get(p)
	if not d then
		return {}
	end
	local listings, citizens, members = {}, {}, {}
	for _, other in Players:GetPlayers() do
		local profile = Records.get(other)
		if profile and profile.listing then
			local item = table.clone(profile.listing)
			item.seller, item.mine = other.DisplayName, other == p
			table.insert(listings, item)
		end
		if other ~= p and not other:GetAttribute("CrewId") then
			table.insert(citizens, { id = other.UserId, name = other.DisplayName })
		elseif p:GetAttribute("CrewId") and other:GetAttribute("CrewId") == p:GetAttribute("CrewId") then
			table.insert(members, other.DisplayName)
		end
	end
	table.sort(listings, function(a, b)
		return a.price < b.price
	end)
	table.sort(members)
	return {
		stock = d.stock,
		titles = d.titles,
		rides = d.rides,
		tasks = d.tasks,
		listings = listings,
		citizens = citizens,
		members = members,
		leader = Crews.leads(p),
		ready = true,
	}
end
local function startJob(p, key)
	local def = Work[key]
	if not def or jobs[p] then
		return false, "Finish or leave your current shift"
	end
	if not near(p, def.from) then
		return false, "Meet the dispatcher at " .. Places[def.from].name
	end
	local d = Records.get(p)
	if def.crew and not d.titles.depot then
		return false, "This run requires a warehouse deed"
	end
	local job = { id = key, def = def, crewId = if def.crew then p:GetAttribute("CrewId") else nil }
	jobs[p] = job
	brief(p, job)
	return true, def.load
end
local function workAt(p)
	local job = jobs[p]
	if not job then
		return false, "Choose a shift first"
	end
	local def = job.def
	if job.crewId and p:GetAttribute("CrewId") ~= job.crewId then
		jobs[p] = nil
		brief(p, nil)
		return false, "Crew changed"
	end
	local key = if job.loaded then def.to else def.via
	if not near(p, key) then
		return false, "Head to " .. Places[key].name
	end
	job.contributed = job.contributed or {}
	job.contributed[p] = true
	if not job.loaded then
		job.loaded = true
		for rider, other in jobs do
			if job == other then
				brief(rider, job)
			end
		end
		if def.crew then
			Signals.crime(p, "cargo")
		end
		return true, def.drop
	end
	for rider, other in jobs do
		if job == other then
			jobs[rider] = nil
			brief(rider, nil)
			if job.contributed[rider] and (not job.crewId or rider:GetAttribute("CrewId") == job.crewId) then
				Records.reward(rider, def.pay, def.xp, job.id)
			end
		end
	end
	return true, "+" .. def.pay .. " CR  •  +" .. def.xp .. " XP"
end

local function act(p, action, key, price)
	if action == "state" then
		return true
	end
	if not Records.get(p) then
		return false, "Connecting to your wallet"
	end
	if action == "stock" or action == "list" or action == "buy" or action == "withdraw" then
		if not (near(p, "market") or (action ~= "stock" and (near(p, "fish") or near(p, "cafe")))) then
			return false, "Visit the Strand Exchange"
		end
		if action == "buy" then
			return Exchange.buy(p, key)
		end
		if action == "withdraw" then
			return Records.change(p.UserId, Profile.withdraw)
		end
		local item = Goods.items[key]
		if not item then
			return false, "Unknown item"
		end
		if action == "stock" then
			return Records.change(p.UserId, function(d)
				return Profile.buy(d, "stock", key, item.price)
			end)
		end
		if type(price) ~= "number" or price ~= price or price % 1 ~= 0 or price < 1 or price > 9999 then
			return false, "Set a price from 1 to 9,999 CR"
		end
		local id = Records.id()
		return Records.change(p.UserId, function(d)
			return Profile.list(d, id, key, price)
		end)
	elseif action == "wholesale" then
		local item = Goods.items[key]
		if not item then
			return false, "Unknown item"
		end
		local rate
		if near(p, "fish") then
			rate = if key == "shrimp" or key == "parts" then 1.48 else 0.68
		elseif near(p, "cafe") then
			rate = if key == "vinyl" or key == "postcard" then 1.55 else 0.72
		else
			return false, "Deliver to Caleta Fish Hall or Seawall Coffee House"
		end
		local value = math.floor(item.price * rate)
		return Records.change(p.UserId, function(d)
			if (d.stock[key] or 0) < 1 then
				return false, "No stock in your bag"
			end
			d.stock[key] -= 1
			Profile.credit(d, value, 8, "wholesale")
			return true, "Delivered for $" .. value
		end)
	elseif action == "enter" then
		if not Goods.properties[key] or not near(p, key) then
			return false, "Visit the property's office"
		end
		return Properties.enter(p, key)
	elseif action == "street" then
		return Properties.exit(p)
	elseif action == "property" then
		local spec = Goods.properties[key]
		if not spec or not near(p, key) then
			return false, "Visit the property's office"
		end
		return Records.change(p.UserId, function(d)
			if Goods.level(d.xp) < spec.rank then
				return false, "Requires level " .. spec.rank
			end
			return Profile.buy(d, "titles", key, spec.price)
		end)
	elseif action == "press" then
		if not near(p, "loft") then
			return false, "Visit the loft print room"
		end
		local now = os.time()
		return Records.change(p.UserId, function(d)
			if not d.titles.loft then
				return false, "Requires a loft deed"
			end
			if now < (d.nextPress or 0) then
				return false, "Print run available in " .. math.ceil((d.nextPress - now) / 60) .. " minutes"
			end
			d.nextPress = now + 360
			d.stock.postcard = (d.stock.postcard or 0) + 2
			return true, "Two postcard sets printed"
		end)
	elseif action == "fleet" then
		if Goods.fleet[key] == nil or not near(p, "dealer") then
			return false, "Visit the fleet showroom"
		end
		local ready, why = Bikes.canDeliver(p, key)
		if not ready then
			return false, why
		end
		local ok, reason = Records.change(p.UserId, function(d)
			if d.rides[key] or Goods.fleet[key] == 0 then
				return true
			end
			return Profile.buy(d, "rides", key, Goods.fleet[key])
		end)
		if not ok then
			return false, reason
		end
		return Bikes.deliver(p, key)
	elseif action == "shift" then
		return startJob(p, key)
	elseif action == "work" then
		return workAt(p)
	elseif action == "joinshift" then
		if jobs[p] or not near(p, "depot") or not p:GetAttribute("CrewId") then
			return false, "Meet your crew inside the warehouse"
		end
		for _, job in jobs do
			if job.crewId == p:GetAttribute("CrewId") and not job.loaded then
				jobs[p] = job
				brief(p, job)
				return true, job.def.load
			end
		end
		return false, "Ask the leaseholder to open a warehouse run"
	elseif action == "offshift" then
		jobs[p] = nil
		brief(p, nil)
		return true
	elseif action == "form" or action == "invite" or action == "accept" or action == "leave" then
		return Crews.action(p, action, key)
	end
	return false, "Unknown action"
end

remote.OnServerInvoke = function(p, action, key, price)
	if calls[p] or os.clock() - (lastCall[p] or -10) < 0.15 then
		return { message = "One moment" }
	end
	lastCall[p] = os.clock()
	calls[p] = true
	local success, ok, msg = pcall(act, p, action, key, price)
	calls[p] = nil
	if not success then
		warn("GTM counter", ok)
		return { message = "Counter temporarily unavailable" }
	end
	return { ok = ok, message = msg or (if action == "state" then "" elseif ok then "Done" else "Try again"), data = snapshot(
		p
	) }
end
Records.Changed.Event:Connect(function(p)
	local d = Records.get(p)
	if d and (d.pending or d.ack) and not retrying[p] then
		retrying[p] = true
		task.defer(function()
			while p.Parent do
				local latest = Records.get(p)
				if not latest or (not latest.pending and not latest.ack) then
					break
				end
				Exchange.settle(p)
				task.wait(4)
			end
			retrying[p] = nil
		end)
	end
end)
Players.PlayerRemoving:Connect(function(p)
	jobs[p], calls[p], lastCall[p] = nil, nil, nil
end)

local counters = Instance.new("Folder")
counters.Name, counters.Parent = "GulfCounters", workspace
for id, loc in Places do
	if not loc.npc then
		continue
	end
	local part = Instance.new("Part")
	part.Name, part.Size, part.Position = id, Vector3.one, Vector3.new(loc.x, 3, loc.z)
	part.Transparency, part.Anchored, part.CanQuery, part.CanCollide, part.CanTouch = 1, true, false, false, false
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText, prompt.ObjectText = "Talk", loc.npc .. "  •  " .. loc.role
	prompt.KeyboardKeyCode, prompt.GamepadKeyCode = Enum.KeyCode.G, Enum.KeyCode.ButtonY
	prompt.RequiresLineOfSight, prompt.MaxActivationDistance = false, 12
	prompt.Parent, part.Parent = part, counters
	prompt.Triggered:Connect(function(p)
		if near(p, id) then
			open:FireClient(p, id)
		end
	end)
end
