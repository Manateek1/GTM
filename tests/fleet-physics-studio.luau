-- Run via Studio's local RunScript task on a disposable place copy; generates no production records.
local RS = game:GetService("ReplicatedStorage")
local Test = game:GetService("StudioTestService")
local call = Instance.new("RemoteFunction")
call.Name, call.Parent = "FleetQA", RS
local finish = Instance.new("RemoteEvent")
finish.Name, finish.Parent = "FleetDone", RS
local s = Instance.new("Script")
s.Source = [=[
local RS=game:GetService("ReplicatedStorage")
local Test=game:GetService("StudioTestService")
local Bikes=require(game.ServerScriptService.GTM.Bikes)
local G=require(RS.GTM.Shared.GulfMap)
local result=false
local function done(msg) if not result then result=true;Test:EndTest(msg) end end
RS.FleetQA.OnServerInvoke=function(p,op,key)
 if op=="deliver" then return Bikes.deliver(p,key) end
 if op=="exit" then return Bikes.dismount(p) end
 if op=="wall" then
  local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Include;ray.FilterDescendantsInstances={workspace.City};ray.RespectCanCollide=true
  for _,z in {110,120,140,150,-120,-150} do
   local h=workspace:Raycast(Vector3.new(0,2,z),Vector3.xAxis*96,ray)
   if h and h.Distance>12 and h.Distance<85 and h.Instance.Size.Y>4 and math.abs(h.Normal.Y)<0.1 then
    local assigned=Bikes.getVehicle(p)
    local staged,reason=Bikes.stage(p,0,z,-math.pi/2,false)
    assert(staged,string.format("wall grid for %s at (0,%d): %s; assigned=%s, role=%s, occupant=%s, facade=%s",
     tostring(key),z,tostring(reason),assigned and tostring(assigned:GetAttribute("Build")) or "none",
     tostring(p:GetAttribute("VehicleRole")),tostring(assigned and assigned.Saddle.Occupant),h.Instance:GetFullName()))
    return h.Position.X,h.Instance.Name
   end
  end
  error("Could not find an actual building face")
 end
end
RS.FleetDone.OnServerEvent:Connect(function(_,ok,msg) done((if ok then "PASS " else "FAIL ")..tostring(msg)) end)
task.delay(140,function() done("FAIL fleet QA timeout") end)
]=]
s.Parent = game.ServerScriptService
local c = Instance.new("LocalScript")
c.Source = [=[
local RS=game:GetService("ReplicatedStorage")
local p=game.Players.LocalPlayer
local vi=assert(game:GetService("UserInputService"):CreateVirtualInput())
local function await(msg,fn,t)
 local endAt=os.clock()+(t or 9)
 repeat local val=fn(); if val then return val end; task.wait(0.06) until os.clock()>endAt
 error(msg.." timed out")
end
local held={}
local function key(press,k)
 vi:SendKey(press,k,false);held[k]=press or nil
end
local ok,result=pcall(function()
 local folder=workspace:WaitForChild("GTMBikes",25)
 local function bike(k)
  local m=folder:FindFirstChild(tostring(p.UserId))
  return m and m.PrimaryPart and m:FindFirstChild("Saddle") and m:GetAttribute("Build")==k and p:GetAttribute("VehicleRole")=="Driver" and m.Saddle.Occupant and m
 end
 await("initial motorcycle",function() return bike("Solano") end,25);task.wait(0.7)
 local stats={}
 for _,kind in {"Pickup","Muscle","Jetski","Speedboat","Yacht","Cutter","Helicopter"} do
  assert(RS.FleetQA:InvokeServer("deliver",kind))
  local m=await("delivery "..kind,function() return bike(kind) end)
  local root=m.PrimaryPart
  task.wait(0.45)
  if kind=="Helicopter" then
   local initial=root.Position.Y
   key(true,Enum.KeyCode.Space)
   await("hover lift",function() return root.Position.Y>initial+10 end)
   key(false,Enum.KeyCode.Space)
   task.wait(0.4)
   local hover=root.Position.Y
   task.wait(0.4)
   assert(math.abs(root.Position.Y-hover)<3,"hover drifted")
  end
  local start=root.Position;local f=root.CFrame.LookVector*Vector3.new(1,0,1)
  key(true,Enum.KeyCode.W)
  await("driving "..kind,function() return (root.Position-start):Dot(f)>13 end)
  key(false,Enum.KeyCode.W)
  local d=root.Position-start
  if kind~="Pickup" and kind~="Muscle" and kind~="Helicopter" then
   assert(math.abs(d.Y)<2.2,"boat lost its waterline")
  end
  table.insert(stats,kind.." "..math.floor(d.Magnitude))
 end
 for _,kind in {"Solano","Muscle"} do
  assert(RS.FleetQA:InvokeServer("deliver",kind))
  local m=await("wall vehicle",function() return bike(kind) end)
  local wall,label=RS.FleetQA:InvokeServer("wall",kind)
  local root=m.PrimaryPart
  await("stage at wall",function() return math.abs(root.Position.X)<2 and root.CFrame.LookVector.X>0.9 end)
  task.wait(0.35)
  key(true,Enum.KeyCode.W)
  local spec=require(RS.GTM.Shared.FleetCatalog)[kind]
  local size=Vector3.new((if spec then spec.width else 1.32)*0.84,0.68,(if spec then spec.length else 4.55)*0.78)
  local q=RaycastParams.new();q.FilterType=Enum.RaycastFilterType.Include;q.FilterDescendantsInstances={workspace.City};q.RespectCanCollide=true
  local deadline=os.clock()+8
  local block
  repeat
   local center=root.Position+Vector3.yAxis*0.40-Vector3.xAxis
   local hit=workspace:Blockcast(CFrame.lookAt(center,center+Vector3.xAxis),size,Vector3.xAxis*3.2,q)
   if hit and hit.Normal.X < -0.65 and hit.Instance.Size.Y>4 and root.Position.X>8 and math.abs(root.AssemblyLinearVelocity.X)<1.5 then
    block=hit; break
   end
   task.wait(0.06)
  until os.clock()>deadline
  assert(block,string.format("%s did not reach a collidable facade: position=%s, target=%s x%.1f, role=%s, speed=%s",
   kind,tostring(root.Position),label,wall,tostring(p:GetAttribute("VehicleRole")),tostring(p:GetAttribute("RideSpeed"))))
  local contactX=root.Position.X
  task.wait(0.8)
  key(false,Enum.KeyCode.W)
  assert(root.Position.X<wall and math.abs(root.Position.X-contactX)<0.8,"vehicle crossed actual wall "..block.Instance:GetFullName())
  table.insert(stats,kind.." blocked by "..block.Instance.Name)
 end
 key(true,Enum.KeyCode.X);task.wait(0.15);key(false,Enum.KeyCode.X)
 await("walking",function() return p:GetAttribute("VehicleRole")=="Foot" and not p.Character.Humanoid.SeatPart end)
 local pos=p.Character.HumanoidRootPart.Position
 key(true,Enum.KeyCode.A);task.wait(0.55);key(false,Enum.KeyCode.A)
 assert((p.Character.HumanoidRootPart.Position-pos).Magnitude>1.5,"walking input not restored")
 return table.concat(stats,", ")
end)
for k in held do vi:SendKey(false,k,false) end
RS.FleetDone:FireServer(ok,result)
]=]
c.Parent = game.StarterPlayer.StarterPlayerScripts
local result = Test:ExecuteMultiplayerTestAsync(1, "FleetSolo")
print("GTM_FLEET_NATIVE", result)
assert(type(result) == "string" and result:sub(1, 4) == "PASS", tostring(result))
