-- Run from the Studio CLI in edit mode on the packaged local place, never save this test copy.
local COUNT = 5
local Test = game:GetService("StudioTestService")
local env = game:GetService("ReplicatedStorage")
local report = Instance.new("RemoteEvent")
report.Name, report.Parent = "StudioRiderSmoke", env

local server = Instance.new("Script")
server.Name = "StudioRiderSmoke"
server.Source = [=[
local Test = game:GetService("StudioTestService")
local RS = game:GetService("ReplicatedStorage")
local count = Test:GetTestArgs()
local answers, countDone = {}, 0
local ready, readyCount = {}, 0
local finished = false
local function done(message)
	if finished then return end
	finished = true
	Test:EndTest(message)
end
RS.StudioRiderSmoke.OnServerEvent:Connect(function(player, ok, message)
	if ok == "ready" then
		if not ready[player] then ready[player], readyCount = true, readyCount + 1 end
		if readyCount == count then RS:SetAttribute("SmokeGridReady", true) end
		return
	end
	if answers[player] then return end
	answers[player] = true
	if not ok then done("FAIL " .. tostring(message)); return end
	countDone += 1
	if countDone == count then
		local mounted = 0
		for _, model in workspace.GTMBikes:GetChildren() do
			if model.Saddle.Occupant then mounted += 1 end
		end
		assert(mounted == count, "A racer lost their mount")
		done(string.format("PASS %d clients rode through the solo and synchronized festival start gates; %d mounted riders", countDone, mounted))
	end
end)
task.delay(140, function() done("FAIL timed out, clients reported " .. countDone .. "/" .. count) end)
]=]
server.Parent = game:GetService("ServerScriptService")

local client = Instance.new("LocalScript")
client.Name = "StudioRiderSmoke"
client.Source = [=[
local RS = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer
local function awaitCondition(label, predicate, timeout)
	local deadline = os.clock() + (timeout or 15)
	repeat
		local value = predicate()
		if value then return value end
		task.wait(0.1)
	until os.clock() >= deadline
	error(label .. " timed out")
end
local ok, message = pcall(function()
	local gui = player:WaitForChild("PlayerGui", 10)
	assert(gui:WaitForChild("GTM_RiderHUD", 18), "missing rider HUD")
	local folder = assert(workspace:WaitForChild("GTMBikes", 12), "missing motorcycle folder")
	local function mounted()
		local bike = folder:FindFirstChild(tostring(player.UserId))
		return bike and bike.PrimaryPart and bike.Saddle.Occupant and bike
	end
	local bike = awaitCondition("initial mount", mounted, 20)
	local virtual = assert(game:GetService("UserInputService"):CreateVirtualInput(), "VirtualInput unavailable")
	local function press(key)
		virtual:SendKey(true, key, false)
		task.wait(0.15)
		virtual:SendKey(false, key, false)
	end
	task.wait(1)
	press(Enum.KeyCode.E)
	awaitCondition("start contract", function() return player:GetAttribute("RouteId") == "afterglow" end)
	local origin = bike.PrimaryPart.Position
	virtual:SendKey(true, Enum.KeyCode.W, false)
	awaitCondition("first gate", function() return (player:GetAttribute("GateIndex") or 0) >= 2 end, 10)
	virtual:SendKey(false, Enum.KeyCode.W, false)
	assert(bike.PrimaryPart.Position.Z < origin.Z - 28, "bike did not travel north")
	press(Enum.KeyCode.F)
	awaitCondition("bike change", function() return player:GetAttribute("BikeName") == "Brasa 650" and mounted() end)
	awaitCondition("event ended on bike change", function() return player:GetAttribute("RouteId") == "" end)
	RS.StudioRiderSmoke:FireServer("ready")
	awaitCondition("five bikes ready", function() return RS:GetAttribute("SmokeGridReady") end, 60)
	press(Enum.KeyCode.J)
	awaitCondition("enter festival", function() return player:GetAttribute("RouteId") == "festivalcup" end)
	awaitCondition("racing grid countdown", function() return RS.GTM:GetAttribute("CrewPhase") == "countdown" end)
	assert(RS.GTM:GetAttribute("CrewCount") == 5, "incorrect grid size")
	awaitCondition("shared start", function() return RS.GTM:GetAttribute("CrewPhase") == "running" end)
	virtual:SendKey(true, Enum.KeyCode.W, false)
	awaitCondition("first festival gate", function() return (player:GetAttribute("GateIndex") or 0) >= 2 end, 15)
	virtual:SendKey(false, Enum.KeyCode.W, false)
end)
RS.StudioRiderSmoke:FireServer(ok, tostring(message))
]=]
client.Parent = game:GetService("StarterPlayer").StarterPlayerScripts
local result = if COUNT == 1 then Test:ExecutePlayModeAsync(COUNT) else Test:ExecuteMultiplayerTestAsync(COUNT, COUNT)
print("GTM_STUDIO_SMOKE", result)
assert(type(result) == "string" and string.find(result, "PASS", 1, true) == 1, tostring(result))
