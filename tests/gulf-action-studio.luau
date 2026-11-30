-- Studio-only two-client fixtures. Actors travel by test placement; normal server
-- action remotes, city geometry, target raycasts, crew membership and economy run.
local Test = game:GetService("StudioTestService")
local bus = Instance.new("RemoteEvent")
bus.Name = "ActionFixtureBus"
bus.Parent = game:GetService("ReplicatedStorage")
local server = Instance.new("Script")
server.Source = [=[
local P=game:GetService("Players")
local rs=game:GetService("ReplicatedStorage")
local test=game:GetService("StudioTestService")
local owner=game:GetService("ServerScriptService").GTM
local fleet=require(owner.Bikes)
local crews=require(owner.GulfCrews)
local signals=require(owner.GulfSignals)
local bus=rs.ActionFixtureBus
local ready={}
local function waitFor(label,pred,timeout)
	local untilTime=os.clock()+(timeout or 10)
	repeat local value=pred(); if value then return value end; task.wait(.05) until os.clock()>untilTime
	error(label)
end
bus.OnServerEvent:Connect(function(p,cmd,message)
	if cmd=="ready" then ready[p]=true elseif cmd=="failed" then test:EndTest("FAIL client "..tostring(message)) end
end)
local function move(p,x,z,y)
	local r=p.Character.HumanoidRootPart
	r.Anchored=true
	p.Character:PivotTo(CFrame.new(x,y or 4,z))
	task.wait(.28)
end
local function command(p,verb,value)
	bus:FireClient(p,verb,value)
	task.wait(.27)
end
local function step(p,n)
	waitFor("expected step "..n.." got "..tostring(p:GetAttribute("StoryStep")),function() return p:GetAttribute("StoryStep")==n end)
end
local function run()
	waitFor("two clients ready",function()
		local count=0; for _ in ready do count+=1 end; return count==2
	end,55)
	local riders=P:GetPlayers()
	local a,b=riders[1],riders[2]
	for _,p in riders do fleet.dismount(p) end
	assert(crews.action(a,"form")); assert(crews.action(a,"invite",b.UserId)); assert(crews.action(b,"accept"))
	local baseA,baseB=a:GetAttribute("Credits") or 0,b:GetAttribute("Credits") or 0
	command(a,"join","muralriot"); step(a,1)
	command(b,"join","muralriot"); step(b,1)
	assert(a:GetAttribute("StoryCrew")==2)
	move(a,-340,1160); move(b,-342,1166)
	command(a,"interact"); step(a,2); step(b,2)
	local arena=workspace.GulfActionScene.Stories:FindFirstChild("Prism mural court")
	assert(arena and #arena:GetChildren()==5)
	for i=1,5 do
		local who=if i%2==1 then a else b
		local enemy=arena:FindFirstChild("Prism • "..i); assert(enemy)
		local v=enemy.PrimaryPart.Position
		move(who,v.X,v.Z+7,3.8)
		command(who,"target",i)
		if i<5 then waitFor("arcade shot "..i,function() return (a:GetAttribute("StoryTags") or 0)>=i end) end
	end
	step(a,3); step(b,3)
	move(b,-320,1160); command(b,"interact")
	waitFor("both earn shootout credit",function() return (a:GetAttribute("Credits") or 0)>=baseA+720 and (b:GetAttribute("Credits") or 0)>=baseB+720 end)
	command(a,"join","pierglass"); command(b,"join","pierglass")
	move(a,305,1450); command(a,"interact"); step(a,2)
	move(b,393,1450); step(a,3)
	move(a,427,1463); move(b,427,1463)
	local code=string.split(a:GetAttribute("StoryCipher")," / ")
	command(a,"interact",code[1]); command(b,"interact",code[2]); command(a,"interact",code[3])
	step(a,4); command(b,"interact"); step(b,5)
	move(a,240,1450); step(b,6); move(b,93,1058); command(b,"interact")
	waitFor("casino crew payout",function() return (a:GetAttribute("Credits") or 0)>=baseA+1660 and (b:GetAttribute("Credits") or 0)>=baseB+1660 end)
	move(a,260,480)
	for i=1,3 do signals.crime(a,"heist") end
	waitFor("five-star response",function() return a:GetAttribute("WantedStars")==5 end)
	local seen,car={}
	for _,u in workspace.GulfActionScene.Patrol:GetChildren() do
		local kind=u:GetAttribute("UnitKind"); seen[kind]=true
		if kind=="cruiser" then car=u end
	end
	for _,kind in {"warden","cruiser","response","swat","heli","marine"} do assert(seen[kind],"missing "..kind) end
	local here=car.PrimaryPart.Position; move(a,235,640)
	waitFor("patrol physically follows suspect",function() return (car.PrimaryPart.Position-here).Magnitude>4 end)
	-- The second rider enters the real marine seat. Virtual W/A/S/D then follows
	-- all six buoys through the production vehicle controller without injected motion.
	local craft
	for _,m in workspace.GTMBikes:GetChildren() do if m:GetAttribute("Build")=="Jetski" then craft=m; break end end
	assert(craft,"jet ski missing from fleet")
	command(b,"join","gulfslalom")
	move(b,craft.Saddle.Position.X,craft.Saddle.Position.Z,craft.Saddle.Position.Y+2)
	b.Character.HumanoidRootPart.Anchored=false
	assert(fleet.board(b,craft,false),"jet ski mount rejected")
	command(b,"pilot")
	waitFor("real jet ski slalom finish",function() return (b:GetAttribute("Best_gulfslalom") or 0)>0 end,125)
	local lap=b:GetAttribute("Best_gulfslalom")
	fleet.dismount(b)
	command(b,"join","nightfreight"); move(b,-120,510); command(b,"interact"); step(b,2)
	move(b,148,635); command(b,"interact"); step(b,3)
	move(b,0,800); step(b,4); move(b,-535,1690); command(b,"interact")
	waitFor("smuggling payout",function() return b:GetAttribute("LastStory")=="nightfreight" end)
	command(b,"join","lastcauseway"); move(b,-740,1770); command(b,"interact"); step(b,2)
	for i,x in {-1080,-1330,-1580} do move(b,x,1770); step(b,i+2) end
	move(b,-1970,1770); command(b,"interact")
	waitFor("causeway finish",function() return b:GetAttribute("LastStory")=="lastcauseway" end)
	return string.format("PASS two contributors; Syndicate raycasts, vault, smuggling, causeway, physical five-star patrol and six-buoy virtual-keyboard jet trial %.2fs; credits %d/%d",lap,a:GetAttribute("Credits"),b:GetAttribute("Credits"))
end
task.spawn(function() local ok,msg=pcall(run); test:EndTest(if ok then msg else "FAIL "..tostring(msg)) end)
]=]
server.Parent = game:GetService("ServerScriptService")
local client = Instance.new("LocalScript")
client.Source = [=[
local rs=game:GetService("ReplicatedStorage")
local p=game:GetService("Players").LocalPlayer
local action=rs:WaitForChild("GTM").Events:WaitForChild("GulfAction",35)
local bus=rs:WaitForChild("ActionFixtureBus")
local gui=p:WaitForChild("PlayerGui"):WaitForChild("GTM_Action",35)
local ok,err=pcall(function()
	assert(gui and gui:WaitForChild("OpenBoard",15) and gui.SafeArea:WaitForChild("StoryBoard",35),"board unavailable")
	gui.OpenBoard:Fire(); task.wait(.25); assert(gui.SafeArea.StoryBoard.Visible)
	gui.OpenWheel:Fire(); task.wait(.2); assert(gui.SafeArea.KitWheel.Visible)
	local virtual=game:GetService("UserInputService"):CreateVirtualInput()
	virtual:SendKey(true,Enum.KeyCode.Z,false); task.wait(.07); virtual:SendKey(false,Enum.KeyCode.Z,false)
	local deadline=os.clock()+35
	while not p:GetAttribute("VehicleRole") and os.clock()<deadline do task.wait(.15) end
	assert(p:GetAttribute("VehicleRole"),"fleet not initialized")
end)
if not ok then bus:FireServer("failed",err); return end
bus.OnClientEvent:Connect(function(cmd,payload)
	local ok,err=pcall(function()
		if cmd=="target" then
			local arena=workspace:WaitForChild("GulfActionScene"):WaitForChild("Stories"):WaitForChild("Prism mural court")
			local enemy=arena:WaitForChild("Prism • "..payload,4)
			if not enemy or not enemy:WaitForChild("Tracker",4) then error("Prism actor not replicated") end
			action:FireServer("fire",enemy.Tracker.Position+Vector3.new(0,2.55,0))
		elseif cmd=="pilot" then
			local keyboard=assert(game:GetService("UserInputService"):CreateVirtualInput())
			local held={}
			local function key(code,on)
				if (held[code] or false)~=on then keyboard:SendKey(on,code,false); held[code]=on end
			end
			local checkpoints=require(rs.GTM.Shared.GulfStories)[5].stages
			local previous,changed=0,os.clock()
			while p:GetAttribute("StoryId")=="gulfslalom" do
				local n=p:GetAttribute("StoryStep") or 1
				if previous~=n then previous,changed=n,os.clock() end
				local h=p.Character:FindFirstChildOfClass("Humanoid")
				local craft=h and h.SeatPart and h.SeatPart.Parent
				if craft and craft.PrimaryPart and craft:GetAttribute("Build")=="Jetski" and n>=2 then
					local root=craft.PrimaryPart
					local target=checkpoints[n]
					local delta=Vector2.new(target.x-root.Position.X,target.z-root.Position.Z).Unit
					local face=root.CFrame.LookVector
					local angle=math.atan2(face.X*delta.Y-face.Z*delta.X,face.X*delta.X+face.Z*delta.Y)
					local speed=Vector2.new(root.AssemblyLinearVelocity.X,root.AssemblyLinearVelocity.Z).Magnitude
					local limit=if math.abs(angle)>.6 then 18 elseif math.abs(angle)>.3 then 29 else 50
					key(Enum.KeyCode.W,speed<limit-1)
					key(Enum.KeyCode.S,speed>limit+4)
					key(Enum.KeyCode.A,angle<-.06); key(Enum.KeyCode.D,angle>.06)
				end
				if os.clock()-changed>22 then
					local r=p.Character.HumanoidRootPart
					error(string.format("jet pilot stalled at buoy %d, role %s, position %.1f/%.1f/%.1f",n,tostring(p:GetAttribute("VehicleRole")),r.Position.X,r.Position.Y,r.Position.Z))
				end
				task.wait(.055)
			end
			for code in held do key(code,false) end
		else action:FireServer(cmd,payload) end
	end)
	if not ok then bus:FireServer("failed",err) end
end)
bus:FireServer("ready")
]=]
client.Parent = game:GetService("StarterPlayer").StarterPlayerScripts
local result = Test:ExecuteMultiplayerTestAsync(2, 2)
print("GTM_GULF_ACTION", result)
assert(type(result) == "string" and result:sub(1, 4) == "PASS", tostring(result))
