-- Exercise the shipped counter, profiles, crew and wallet with three real clients.
local Test = game:GetService("StudioTestService")
local RS = game:GetService("ReplicatedStorage")
local signal = Instance.new("RemoteEvent")
signal.Name, signal.Parent = "GulfTownSmoke", RS
local server = Instance.new("Script")
server.Source = [=[
local RS=game.ReplicatedStorage
local t=game:GetService("StudioTestService")
local Players=game:GetService("Players")
local R=require(game.ServerScriptService.GTM.GarageRecords)
local S=RS.GulfTownSmoke
local seats={}
local reports=0
local function fail(m) t:EndTest("FAIL "..m) end
S.OnServerEvent:Connect(function(p,kind,key)
	if kind=="ready" then
		table.insert(seats,p)
		if #seats<3 then return end
		for i,r in seats do r:SetAttribute("TestSlot",i) end
		RS:SetAttribute("TownSellerId",seats[1].UserId)
		RS:SetAttribute("TownBuyerId",seats[2].UserId)
	elseif kind=="position" then
		local loc=require(RS.GTM.Shared.GulfPlaces)[key]
		local bikes=require(game.ServerScriptService.GTM.Bikes)
		if p.Character.Humanoid.SeatPart then bikes.dismount(p); task.wait(.3) end
		local root=p.Character.HumanoidRootPart
		root.Anchored=true
		root.CFrame=CFrame.new(loc.x,4,loc.z)
		p:SetAttribute("TestAt",key)
	elseif kind=="listed" then RS:SetAttribute("TownOffer",key)
	elseif kind=="invited" then RS:SetAttribute("TownInvite",true)
	elseif kind=="hasCrew" then RS:SetAttribute("TownHasCrew",true)
	elseif kind=="settled" then
		reports+=1
		if reports==3 then
			local success,msg=pcall(function()
				local s,a,b=R.get(seats[1]),R.get(seats[2]),R.get(seats[3])
				assert(not s.listing and s.stock.postcard==0,"seller escrow")
				assert((a.stock.postcard or 0)+(b.stock.postcard or 0)==1,"one buyer receives stock")
				assert(s.credits==250-24+77+190,"seller credited once and shift paid")
				assert(a.credits+b.credits==500-77,"loser refunded")
				assert(s.xp==100 and seats[1]:GetAttribute("GulfLevel")==2,"rank and XP")
				assert(seats[1]:GetAttribute("CrewId")==seats[2]:GetAttribute("CrewId"),"crew formed")
			end)
			t:EndTest(if success then "PASS: three native clients joined, visited the exchange, raced two real orders for one listed item, settled wallets, formed crew, collected and completed a shift and ranked up." else "FAIL "..tostring(msg))
		end
	elseif kind=="failed" then fail(key) end
end)
task.delay(135,function() fail("timeout") end)
]=]
server.Parent = game.ServerScriptService
local client = Instance.new("LocalScript")
client.Source = [=[
local p=game.Players.LocalPlayer
local rs=game.ReplicatedStorage
local remote=rs.GTM.Events:WaitForChild("GulfTown")
local wire=rs.GulfTownSmoke
local function waitUntil(label,f)
	local deadline=os.clock()+40
	repeat local r=f(); if r then return r end; task.wait(.10) until os.clock()>deadline
	error(label.." timeout")
end
local function req(action,key,v)
	task.wait(.20)
	return remote:InvokeServer(action,key,v)
end
local function loc(key)
	wire:FireServer("position",key)
	waitUntil(key,function() return p:GetAttribute("TestAt")==key end)
end
local ok,msg=pcall(function()
	waitUntil("wallet",function() return p:GetAttribute("GulfLevel") end)
	local ui=p.PlayerGui:WaitForChild("GTM_GulfPhone",20)
	assert(ui and ui:WaitForChild("Handset",8),"phone missing")
	assert(ui.Handset:FindFirstChild("Directory"),"phone scroll missing")
	waitUntil("original bike ready",function() return p.Character and p.Character:FindFirstChild("Humanoid") and p.Character.Humanoid.SeatPart end)
	wire:FireServer("ready")
	local slot=waitUntil("slot",function() return p:GetAttribute("TestSlot") end)
	local invalid=req("stock","postcard")
	assert(not invalid.ok,"distance validation")
	loc("market")
	if slot==1 then
		local received=req("stock","postcard"); assert(received.ok,"stock purchase: " .. tostring(received.message))
		local listing=req("list","postcard",77)
		assert(listing.ok and listing.data.listings[1].mine)
		wire:FireServer("listed",listing.data.listings[1].id)
		assert(req("form").ok)
		assert(req("invite",rs:GetAttribute("TownBuyerId")).ok)
		wire:FireServer("invited")
		loc("desk");assert(req("shift","post").ok)
		loc("market");assert(req("work").ok)
		loc("loft");assert(req("work").ok)
		waitUntil("level 2",function() return p:GetAttribute("GulfLevel")==2 end)
	else
		local id=waitUntil("offer",function() return rs:GetAttribute("TownOffer") end)
		req("buy",id)
		if slot==2 then
			waitUntil("invite",function() return rs:GetAttribute("TownInvite") end)
			assert(req("accept").ok)
			wire:FireServer("hasCrew")
		end
	end
	waitUntil("crew joined",function() return rs:GetAttribute("TownHasCrew") end)
end)
wire:FireServer(if ok then "settled" else "failed",tostring(msg))
]=]
client.Parent = game.StarterPlayer.StarterPlayerScripts
print("GTM_TOWN_TEST", Test:ExecuteMultiplayerTestAsync(3, 3))
