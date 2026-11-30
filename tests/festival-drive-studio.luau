-- Standalone native multiplayer run on a disposable built place. Both clients
-- steer with virtual keyboard input and the production motorcycle controller.
local test = game:GetService("StudioTestService")
local rs = game:GetService("ReplicatedStorage")
local report = Instance.new("RemoteEvent")
report.Name, report.Parent = "FestivalDriveReport", rs
local server = Instance.new("Script")
server.Source = [=[
local test = game:GetService("StudioTestService")
local players = game:GetService("Players")
local rs = game:GetService("ReplicatedStorage")
local ready, passed = {}, {}
local ended = false
local function done(msg)
	if not ended then ended = true; test:EndTest(msg) end
end
rs.FestivalDriveReport.OnServerEvent:Connect(function(player, kind, message)
	if kind == "ready" then
		ready[player] = true
		local crew = players:GetPlayers()
		if #crew == 2 and ready[crew[1]] and ready[crew[2]] then rs:SetAttribute("Ready",true) end
	elseif kind == "pass" then
		passed[player] = message
		local crew = players:GetPlayers()
		if #crew == 2 and passed[crew[1]] and passed[crew[2]] then
			done("PASS " .. passed[crew[1]] .. " / " .. passed[crew[2]])
		end
	else
		done("FAIL " .. player.Name .. " " .. tostring(message))
	end
end)
task.delay(235,function() done("FAIL drive test exceeded deadline") end)
]=]
server.Parent = game:GetService("ServerScriptService")
local client = Instance.new("LocalScript")
client.Source = [=[
local players = game:GetService("Players")
local rs = game:GetService("ReplicatedStorage")
local p = players.LocalPlayer
local function waitUntil(label, fn, timeout)
	local deadline = os.clock() + (timeout or 25)
	repeat
		local value = fn()
		if value then return value end
		task.wait(0.05)
	until os.clock() > deadline
	error(label .. " timed out")
end
local function run()
	local gui = p:WaitForChild("PlayerGui"):WaitForChild("GTM_RiderHUD",25)
	assert(gui,"HUD missing")
	local area = gui:WaitForChild("SafeArea")
	local card, map = area:WaitForChild("Contract"), area:WaitForChild("Chart")
	for _, size in {Vector2.new(375,650),Vector2.new(844,345)} do
		area.Size = UDim2.fromOffset(size.X,size.Y)
		task.wait(0.2)
		assert(map.AbsolutePosition.X + map.AbsoluteSize.X <= card.AbsolutePosition.X, "phone chart and action card overlap")
		assert(card.AbsolutePosition.X + card.AbsoluteSize.X <= area.AbsolutePosition.X + area.AbsoluteSize.X + 1, "card overflows phone")
	end
	area.Size = UDim2.fromScale(1,1)
	local folder = workspace:WaitForChild("GTMBikes")
	local bike = waitUntil("mount",function()
		local b = folder:FindFirstChild(tostring(p.UserId))
		return b and b.PrimaryPart and b.Saddle.Occupant and b
	end)
	local keyboard = assert(game:GetService("UserInputService"):CreateVirtualInput())
	local held = {}
	local function key(code, down)
		if (held[code] or false) ~= down then
			keyboard:SendKey(down, code, false)
			held[code] = down
		end
	end
	rs.FestivalDriveReport:FireServer("ready")
	waitUntil("other rider", function() return rs:GetAttribute("Ready") end, 60)
	key(Enum.KeyCode.J,true)
	task.wait(0.12)
	key(Enum.KeyCode.J,false)
	waitUntil("race grid", function() return p:GetAttribute("RouteId") == "festivalcup" end)
	waitUntil("start", function() return (p:GetAttribute("StartedAt") or 0) > 0 end)
	local plan = {Vector2.new(0,130),Vector2.new(0,70),Vector2.new(0,20),Vector2.new(-4,6),Vector2.new(-15,0),Vector2.new(-100,0)}
	for _, pt in require(rs.GTM.Shared.CoastRoad).samples do table.insert(plan,Vector2.new(pt.x,pt.z)) end
	table.insert(plan,Vector2.new(240,-168))
	table.insert(plan,Vector2.new(240,-130))
	local lengths = {0}
	for i=2,#plan do lengths[i] = lengths[i-1] + (plan[i]-plan[i-1]).Magnitude end
	local fast = p.UserId == math.min(players:GetPlayers()[1].UserId,players:GetPlayers()[2].UserId)
	local lane = if fast then -4 else 4
	local cursor, arclength, lastAdvance = 1,0,os.clock()
	local lastGate, crossed = 0,0
	while p:GetAttribute("RouteId") == "festivalcup" and not p:GetAttribute("RaceFinished") do
		local root = bike.PrimaryPart
		local pos = Vector2.new(root.Position.X,root.Position.Z)
		local gate = p:GetAttribute("GateIndex") or 0
		if gate > lastGate then crossed += gate-lastGate; lastGate = gate end
		local bestDist, nextArc, nearest = math.huge, arclength, cursor
		for i=math.max(1,cursor-1),math.min(#plan-1,cursor+6) do
			local ab = plan[i+1]-plan[i]
			local d = ab.Magnitude
			local t = math.clamp((pos-plan[i]):Dot(ab)/(d*d),0,1)
			local dist = (plan[i]+ab*t-pos).Magnitude
			if dist < bestDist then
				bestDist, nextArc, nearest = dist, lengths[i]+d*t, i
			end
		end
		if nextArc > arclength + 0.04 then lastAdvance = os.clock() end
		arclength, cursor = math.max(arclength,nextArc), math.max(cursor,nearest)
		local ahead = arclength + 17
		local i = cursor
		while i < #plan-1 and lengths[i+1] < ahead do i+=1 end
		local direction = (plan[i+1]-plan[i]).Unit
		local target = plan[i]+direction*math.clamp(ahead-lengths[i],0,lengths[i+1]-lengths[i]) + Vector2.new(-direction.Y,direction.X)*lane
		local f = root.CFrame.LookVector
		local delta = (target-pos).Unit
		local angle = math.atan2(f.X*delta.Y - f.Z*delta.X, f.X*delta.X + f.Z*delta.Y)
		local speed = Vector2.new(root.AssemblyLinearVelocity.X,root.AssemblyLinearVelocity.Z).Magnitude
		local cruise = if math.abs(angle)>0.55 then 18 elseif math.abs(angle)>0.27 then 26 elseif fast then 47 else 40
		key(Enum.KeyCode.W,speed < cruise-0.8)
		key(Enum.KeyCode.S,speed > cruise+3.2)
		key(Enum.KeyCode.A,angle < -0.075)
		key(Enum.KeyCode.D,angle > 0.075)
		if os.clock()-lastAdvance > 12 then
			error(string.format("stalled gate %s, arc %.0f/%d, pos %.1f %.1f %.1f, speed %.1f",tostring(gate),arclength,lengths[#lengths],root.Position.X,root.Position.Y,root.Position.Z,speed))
		end
		task.wait(0.065)
	end
	for code in held do key(code,false) end
	waitUntil("ranked results",function() return (p:GetAttribute("RaceResultNumber") or 0)>0 end,130)
	assert((p:GetAttribute("Credits") or 0) >= 900, "no finish reward: " .. tostring(p:GetAttribute("LastResult")))
	local results = p:GetAttribute("RaceResults") or ""
	assert(not string.find(results,"DNF",1,true) and results:find("2.",1,true),"incomplete podium: " .. results)
	assert(crossed == 15, "checkpoint count " .. crossed)
	return string.format("%s completed all 15 gates by virtual driving (%.2fs, %d CR); compact HUD bounds passed",p.Name,p:GetAttribute("Best_festivalcup"),p:GetAttribute("Credits"))
end
local ok,message = pcall(run)
rs.FestivalDriveReport:FireServer(if ok then "pass" else "fail",message)
]=]
client.Parent = game:GetService("StarterPlayer").StarterPlayerScripts
local result = test:ExecuteMultiplayerTestAsync(2,2)
print("GTM_FESTIVAL_DRIVE",result)
assert(type(result)=="string" and result:sub(1,4)=="PASS",tostring(result))
