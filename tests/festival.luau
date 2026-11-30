local Festival = require("../src/server/Festival")
local Progress = require("../src/server/Progress")
local routes = require("../src/shared/Routes")
local byId = {}
for _, route in routes do byId[route.id] = route end

local heat = Festival.new()
assert(heat:join(10,"Rosa",10))
assert(not heat:join(10,"Rosa",11) and heat:count() == 1)
assert(heat:advance(29.9,1) == nil)
assert(not heat:join(20,"Luz",30), "invitation expires exactly at deadline")
assert(heat:advance(30,1) == "cancel")

heat = Festival.new()
for i=1,5 do assert(heat:join(i,"Rider"..i,0)) end
local largeGrid = Festival.new()
for i=1,100 do assert(largeGrid:join(i,"Rider"..i,0)) end
assert(largeGrid:advance(1,101) == nil and largeGrid:advance(2,100) == "stage")
assert(heat:advance(2,5) == "stage")
assert(heat:advance(4.9,5) == nil)
assert(not heat:finish(1,4.95) and not heat:join(7,"Late",4.95))
assert(heat:advance(5,5) == "go")
assert(heat.deadline == 305, "new riders receive five minutes to finish the course")
heat.entries[2].index, heat.entries[2].distance = 3, 40
heat.entries[1].index, heat.entries[1].distance = 3, 15
assert(heat:place(1) == 1 and heat:place(2) == 2 and heat:place(3) == 3)
local lap = Progress.begin(byId.festivalcup)
lap.started = heat.started
local gates = lap.route.checkpoints
assert(Progress.sample(lap, gates[2].x,gates[2].z,20,6,gates[2].y) == nil)
for index, gate in gates do
	local event, elapsed = Progress.sample(lap, gate.x,gate.z,35,heat.started+index,gate.y)
	if index == #gates then assert(event == "finish" and elapsed == #gates) end
end
assert(heat:finish(2,21.1) == 16.1)
assert(heat.deadline == 141.1, "other riders have a two-minute finish window")
assert(not heat:finish(2,21.2), "one reward per finish")
assert(heat:finish(1,21.1) == 16.1)
assert(heat:finish(3,23.1) == 18.1)
heat:leave(4)
assert(heat:advance(100,5) == nil)
assert(heat:advance(186,5) == "results", "unfinished riders cannot stall the field")
local result = heat:standings()
assert(result:find("1.  Rider1",1,true) and result:find("1.  Rider2",1,true) and result:find("3.  Rider3",1,true))
assert(result:find("Rider4      DNF",1,true) and result:find("Rider5      DNF",1,true))

heat = Festival.new()
heat:join(1,"A",0)
heat:join(2,"B",2)
assert(heat:advance(3,5) == nil and heat:advance(20,5) == "stage")
heat:leave(1)
assert(heat:advance(21,3) == "cancel", "staged rider gets released if other rider disconnects")

local passport = Progress.begin(byId.postcards)
for slot = #passport.route.checkpoints, 1, -1 do
	local gate = passport.route.checkpoints[slot]
	local action, index = Progress.sample(passport, gate.x,gate.z,0,120-slot,gate.y)
	if slot > 1 then
		assert(action == "stamp" and index == slot)
	else
		assert(action == "finish" and index == nil)
	end
end
assert(passport.count == 6 and passport.stamps == 63)
print("PASS: race invitations, stable grid, shared clock, ordered gates, tie ranking, timeout, disconnect, reverse-order passport.")
