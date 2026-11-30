-- Exercise the finished place in a native rendered client. Test travel sets up
-- the camera at each district; market, elevator and radio use the shipped UI.
local RS = game.ReplicatedStorage
local Test = game:GetService("StudioTestService")
local bridge = Instance.new("RemoteFunction")
bridge.Name, bridge.Parent = "StudioGulfVisit", RS
local server = Instance.new("Script")
server.Source = [=[
local Places=require(game.ReplicatedStorage.GTM.Shared.GulfPlaces)
local Bikes=require(game.ServerScriptService.GTM.Bikes)
local Records=require(game.ServerScriptService.GTM.GarageRecords)
local Test=game:GetService("StudioTestService")
game.ReplicatedStorage.StudioGulfVisit.OnServerInvoke=function(p,act,key)
	if act=="seed" then
		return Records.change(p.UserId,function(d) d.credits+=6000; d.xp+=600; return true end)
	elseif act=="go" then
		Bikes.dismount(p)
		local loc=Places[key]
		p:RequestStreamAroundAsync(Vector3.new(loc.x,4,loc.z),8)
		p.Character:PivotTo(CFrame.new(loc.x,4,loc.z))
		return true
	elseif act=="end" then task.defer(function() Test:EndTest(key) end);return true end
end
task.delay(155,function() Test:EndTest("FAIL timed out") end)
]=]
server.Parent = game.ServerScriptService
local client = Instance.new("LocalScript")
client.Source = [=[
local Players=game:GetService("Players")
local Gui=game:GetService("GuiService")
local Input=game:GetService("UserInputService")
local Run=game:GetService("RunService")
local p=Players.LocalPlayer
local RS=game.ReplicatedStorage
local visit=RS.StudioGulfVisit
local input=Input:CreateVirtualInput()
local function waitFor(label,fn,sec)
	local endTime=os.clock()+(sec or 10)
	repeat local val=fn();if val then return val end;task.wait(.08) until os.clock()>endTime
	local hand=p.PlayerGui:FindFirstChild("GTM_GulfPhone") and p.PlayerGui.GTM_GulfPhone:FindFirstChild("Handset")
	error(label.." timed out, feedback="..tostring(hand and hand.Reply.Text).." page="..tostring(hand and hand.Page.Text).." root="..tostring(p.Character and p.Character.PrimaryPart and p.Character.PrimaryPart.Position))
end
local function key(k) input:SendKey(true,k,false);task.wait(.08);input:SendKey(false,k,false) end
local stats={}
local ok,message=pcall(function()
	assert(workspace.StreamingEnabled,"streaming disabled")
	local hud=p.PlayerGui:WaitForChild("GTM_GulfPhone",20)
	local hand=hud:WaitForChild("Handset")
	local pages=hand.Directory
	local town=RS.GTM.Events:WaitForChild("GulfTown")
	waitFor("wallet",function() return p:GetAttribute("GulfLevel") end,30)
	waitFor("bike",function() return p:GetAttribute("VehicleRole")=="Driver" end,30)
	assert(visit:InvokeServer("seed"))
	local function click(o)
		assert(o and o.Visible,o and o.Name or "missing button")
		if o.Parent==pages then
			pages.CanvasPosition=Vector2.new(0,math.clamp(pages.CanvasPosition.Y+o.AbsolutePosition.Y-pages.AbsolutePosition.Y-25,0,math.max(0,pages.AbsoluteCanvasSize.Y-pages.AbsoluteWindowSize.Y)))
			task.wait(.12)
		end
		local pos=o.AbsolutePosition+o.AbsoluteSize*.5+Gui:GetGuiInset()
		input:SendMousePosition(pos)
		input:SendMouseButton(pos,Enum.UserInputType.MouseButton1,true,0)
		task.wait(.08)
		input:SendMouseButton(pos,Enum.UserInputType.MouseButton1,false,0)
		task.wait(.30)
	end
	local function row(prefix)
		return waitFor(prefix,function()
			for _,o in pages:GetChildren() do if o:IsA("TextButton") and o.Text:sub(1,#prefix)==prefix then return o end end
		end)
	end
	local function open()
		if hand.Visible then return end
		key(Enum.KeyCode.M);waitFor("open phone",function() return hand.Visible end)
		task.wait(.35)
	end
	open();click(row("Property office"))
	waitFor("property page",function() return hand.Page.Text=="Property office" end)
	assert(visit:InvokeServer("go","loft"));task.wait(.65)
	click(row("Strand loft suite"))
	waitFor("deed",function()
		for _,o in pages:GetChildren() do if o:IsA("TextButton") and o.Text:match("Deed held") then return true end end
	end)
	click(row("Enter your Strand loft suite"))
	waitFor("entered furnished loft",function() return p:GetAttribute("InsideProperty")=="loft" and p.Character.PrimaryPart.Position.Y < -55 end)
	click(row("Loft print room"))
	waitFor("two print sets",function() return hand.Reply.Text=="Two postcard sets printed" end)
	click(row("Take the elevator"))
	waitFor("street exit",function() return not p:GetAttribute("InsideProperty") and p.Character.PrimaryPart.Position.Y>-3 end)
	click(hand.Back);click(row("Radio tuner"));click(row("KJET"))
	local music=game.SoundService:WaitForChild("GTM Coast FM")
	waitFor("free radio music loaded",function() return music.IsLoaded and music.TimePosition>.2 end,16)
	click(row("KSLT"))
	waitFor("radio talk",function() local voice=game.SoundService:FindFirstChild("GTM Island Talk");return voice and voice.Text:find("City Hall") and voice.IsPlaying and voice.TimePosition>.08 end,20)
	click(row("Switch off"));click(hand.Close)
	waitFor("phone closed",function() return not hand.Visible end)
	for _,id in {"market","pier","busker","marsh"} do
		assert(visit:InvokeServer("go",id))
		local loc=require(RS.GTM.Shared.GulfPlaces)[id]
		p:RequestStreamAroundAsync(Vector3.new(loc.x,4,loc.z),8)
		task.wait(1)
		local body=p.Character.PrimaryPart
		assert(body and body.Position.Y> -8,id.." fell below ground")
		local camera=workspace.CurrentCamera
		camera.CameraType=Enum.CameraType.Scriptable
		local look=body.Position
		camera.CFrame=CFrame.lookAt(look+Vector3.new(13,8,19),look)
		local frames,cpu,gpu={},{},{}
		local perf=game:GetService("Stats")
		for _=1,65 do table.insert(frames,Run.RenderStepped:Wait());table.insert(cpu,perf.RenderCPUFrameTime);table.insert(gpu,perf.RenderGPUFrameTime) end
		table.sort(frames);table.sort(cpu);table.sort(gpu)
		table.insert(stats,string.format("%s %.0ffps/p95 %.0fms, CPU/GPU %.1f/%.1fms, %d draws",id,1/frames[33],frames[62]*1000,cpu[62]*1000,gpu[62]*1000,perf.SceneDrawcallCount))
		if id=="busker" then
			assert(#workspace["Gulf pedestrians"]:GetChildren()>=7,"missing nearby crowd")
			assert(workspace["Gulf pedestrians"]:FindFirstChild("Marin"),"missing musician")
		end
		camera.CameraType=Enum.CameraType.Custom
	end
	assert(RS.GTM:GetAttribute("LocalWeather"),"weather missing")
	assert(town:InvokeServer("state").data.stock.postcard==2)
end)
visit:InvokeServer("end",if ok then "PASS: native phone controls, deed purchase, furnished loft elevator round trip, printed goods, FM and talk tuner, four streamed districts, pedestrians and weather. "..table.concat(stats,"; ") else "FAIL "..tostring(message))
]=]
client.Parent = game.StarterPlayer.StarterPlayerScripts
print("GTM_GULF_TOUR", Test:ExecuteMultiplayerTestAsync(1, 1))
