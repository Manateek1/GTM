-- Studio CLI regression check. This creates six local clients in the open test copy.
local test = game:GetService("StudioTestService")
local runner = Instance.new("Script")
runner.Name = "FleetCrewTest"
runner.Source = [=[
local test=game:GetService("StudioTestService")
local Players=game:GetService("Players")
local Bikes=require(game.ServerScriptService.GTM.Bikes)
local Signals=require(game.ServerScriptService.GTM.GulfSignals)
local function await(msg,f,limit)
 local deadline=os.clock()+(limit or 8)
 repeat local a=f();if a then return a end;task.wait(.12) until os.clock()>deadline
 error(msg.." timed out")
end
local ok,msg=pcall(function()
 await("six real riders",function()
  if #Players:GetPlayers()~=6 then return false end
  for _,p in Players:GetPlayers() do
   local m=Bikes.getVehicle(p)
   if not m or not p.Character or m.Saddle.Occupant~=p.Character:FindFirstChildOfClass("Humanoid") then return false end
  end
  return true
 end,95)
 local all=Players:GetPlayers();table.sort(all,function(a,b)return a.Name<b.Name end)
 local occupied={}
 for _,p in all do
  local pos=Bikes.getVehicle(p).PrimaryPart.Position
  for _,other in occupied do assert((pos-other).Magnitude>5,"garage spots overlap") end
  table.insert(occupied,pos)
 end
 local owner,thief=all[1],all[2]
 local target=Bikes.getVehicle(owner)
 local origin=target.PrimaryPart.Position
 local wanted=0
 local event=Signals.Offense.Event:Connect(function(who,why) if who==thief and why=="theft" then wanted+=1 end end)
 assert(Bikes.dismount(thief))
 thief.Character:PivotTo(CFrame.new(origin+Vector3.new(3,3,1)))
 assert(Bikes.board(thief,target,true),"board pillion")
 await("two seats",function()return target.Passenger1.Occupant==thief.Character.Humanoid and target.Saddle.Occupant==owner.Character.Humanoid end)
 assert(wanted==0,"passenger was treated as theft")
 assert(Bikes.board(thief,target,false),"commandeer occupied rider")
 await("theft state",function()return wanted==1 and target.Saddle.Occupant==thief.Character.Humanoid and owner:GetAttribute("VehicleRole")=="Foot" end)
 assert(target:GetAttribute("RiderId")==thief.UserId and Bikes.getVehicle(owner)==nil)
 assert(Bikes.deliver(thief,"Yacht"))
 local yacht=Bikes.getVehicle(thief)
 for _,p in {owner,all[3],all[4],all[5]} do
  Bikes.dismount(p)
  p.Character:PivotTo(yacht.Saddle.CFrame*CFrame.new(-2.8,2.5,0.4))
  assert(Bikes.board(p,yacht,true),"board yacht")
  task.wait(.2)
 end
 for i=1,4 do assert(yacht["Passenger"..i].Occupant,"empty yacht cabin "..i) end
 assert(yacht.Saddle.Occupant==thief.Character.Humanoid)
 assert(wanted==1,"legitimate purchase emitted theft")
 -- A stock car with a city motorist exports a drivable, stealable traffic asset.
 local npc
 for _,m in workspace.GTMBikes:GetChildren() do if m:FindFirstChild("City motorist") and m:GetAttribute("Build")=="Pickup" then npc=m;break end end
 assert(npc,"missing street traffic")
 local last=all[6];Bikes.dismount(last)
 last.Character:PivotTo(npc.Saddle.CFrame*CFrame.new(-3.8,2.2,0))
 assert(Bikes.board(last,npc,false),"commandeer street pickup")
 await("motorist exit",function()return npc.Saddle.Occupant==last.Character.Humanoid and not npc:FindFirstChild("City motorist") end)
 event:Disconnect()
 return "six live clients spawned independently; motorcycle pillion, driver theft, wanted signal, displaced walker, four yacht passengers, NPC vehicle theft"
end)
test:EndTest((if ok then "PASS " else "FAIL ")..tostring(msg))
]=]
runner.Parent = game.ServerScriptService
local result = test:ExecuteMultiplayerTestAsync(6, "SixRiderFleet")
print("GTM_CREW_FLEET", result)
assert(type(result) == "string" and result:sub(1, 4) == "PASS", tostring(result))
