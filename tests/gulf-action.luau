local Rules = require("../src/shared/GulfActionRules")
local stories = require("../src/shared/GulfStories")
local profile = { heat = 0, contact = 0, lastOffense = 0 }
for _, entry in { { 0, 0 }, { 1, 1 }, { 21.9, 1 }, { 22, 2 }, { 41.9, 2 }, { 42, 3 }, { 62, 4 }, { 82, 5 }, { 100, 5 } } do
	assert(Rules.stars(entry[1]) == entry[2])
end
assert(not Rules.offense(profile, "invented", 1) and profile.heat == 0)
Rules.offense(profile, "theft", 2)
assert(profile.heat == 17 and Rules.stars(profile.heat) == 1)
for _ = 1, 20 do
	Rules.offense(profile, "tag", 3)
end
assert(profile.heat == 100 and profile.lastOffense == 3)
Rules.cool(profile, 12, 1, 80)
assert(profile.heat == 100)
Rules.cool(profile, 18, 1, 80)
assert(math.abs(profile.heat - 98.2) < 0.001)
for i = 1, 3 do
	assert(not Rules.cool(profile, 20 + i, 1, 6))
end
assert(Rules.cool(profile, 24, 1, 6))
Rules.cool(profile, 25, 0.1, 19)
assert(profile.contact == 0)
local ids = {}
for _, story in stories do
	assert(not ids[story.id] and story.credit > 0 and story.xp > 0 and #story.stages >= 3)
	ids[story.id] = true
	for _, s in story.stages do
		assert(type(s.x) == "number" and type(s.z) == "number" and #s.title > 0 and #s.line > 0)
		assert(not Rules.accepts(s, "Foot", nil, 10000))
		if s.foot then
			assert(not Rules.accepts(s, "Driver", "Pickup", 1) and Rules.accepts(s, "Foot", nil, 1))
		elseif s.kind == "water" then
			assert(not Rules.accepts(s, "Passenger", "Jetski", 1))
			assert(not Rules.accepts(s, "Driver", "Speedboat", 1))
			assert(Rules.accepts(s, "Driver", "Jetski", s.radius))
		end
	end
end
local variants = {}
for seed = 0, 30 do
	local a = Rules.pattern(seed)
	assert(#a == 3 and a[1] ~= a[2] and a[2] ~= a[3])
	variants[table.concat(a)] = true
end
local count = 0
for _ in variants do
	count += 1
end
assert(count >= 8)
assert(ids.nightfreight and ids.pierglass and ids.muralriot and ids.lastcauseway and ids.gulfslalom)
print(
	"PASS: five heat tiers, escape and capture, diverse vault signals, on-foot interactions and driver-only jet trial."
)
