local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Rules = require(RS.GTM.Shared.GulfActionRules)
local Stories = require(RS.GTM.Shared.GulfStories)
local Art = require(script.Parent.GulfUnitArt)
local byId = {}
for _, s in Stories do
	byId[s.id] = s
end
local Runs = {}

local function root(player)
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
end
local function at(player, stage)
	local part = root(player)
	if not part then
		return false
	end
	local y = if stage.kind == "water" then -6.5 else 1
	return Rules.accepts(
		stage,
		player:GetAttribute("VehicleRole") or "Foot",
		player:GetAttribute("VehicleKey"),
		(part.Position - Vector3.new(stage.x, y, stage.z)).Magnitude
	)
end
local function prop(group, stage)
	if stage.kind ~= "cargo" and stage.kind ~= "puzzle" and stage.kind ~= "seal" then
		return
	end
	local p = Instance.new("Part")
	p.Name = if stage.kind == "puzzle"
		then "Pelican Palace vault console"
		elseif stage.kind == "seal" then "Mural paint box"
		else "Contraband case"
	p.Size = if stage.kind == "puzzle" then Vector3.new(3.8, 2.6, 1.8) else Vector3.new(2.8, 1.7, 1.6)
	p.Position = Vector3.new(stage.x, if stage.x > 350 then 2.35 else 1.25, stage.z)
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Color = Color3.fromRGB(34, 99, 106)
	p.Material = Enum.Material.Metal
	p.Parent = group
	for i, color in { Color3.fromRGB(247, 103, 72), Color3.fromRGB(84, 213, 207), Color3.fromRGB(243, 184, 76) } do
		local light = p:Clone()
		light.Name = "Signal tile"
		light.Size = Vector3.new(0.56, 0.11, 0.51)
		light.Position = p.Position + Vector3.new((i - 2) * 0.82, p.Size.Y / 2 + 0.06, 0)
		light.Color = color
		light.Material = Enum.Material.Neon
		light.Parent = group
	end
end

function Runs.new(folder, signals, remote)
	local api = { rivals = {}, active = {}, groups = {}, list = {} }
	local seq = 0
	local arenas = 0
	local arena = Instance.new("Folder")
	arena.Name = "Prism mural court"
	arena.Parent = folder
	local function crewStatus()
		for _, p in Players:GetPlayers() do
			local crew = p:GetAttribute("CrewId")
			local run = crew and api.groups[crew]
			p:SetAttribute("CrewStory", if run then run.story.id else nil)
		end
	end
	local function info(run)
		local s = run.story.stages[run.index]
		local count = 0
		for _ in run.members do
			count += 1
		end
		for p in run.members do
			p:SetAttribute("StoryId", run.story.id)
			p:SetAttribute("StoryStep", run.index)
			p:SetAttribute("StoryX", s.x)
			p:SetAttribute("StoryZ", s.z)
			p:SetAttribute("StoryCrew", count)
			p:SetAttribute("StoryContributions", run.members[p])
			p:SetAttribute("StoryTags", run.tags)
			p:SetAttribute("StoryStart", run.started)
			p:SetAttribute("StoryPaintMask", run.mask or 0)
			p:SetAttribute("StoryCipher", if s.kind == "puzzle" then table.concat(run.code, " / ") else nil)
			p:SetAttribute("StoryDial", run.dial)
		end
	end
	local function debrief(p, message)
		for _, attr in
			{
				"StoryId",
				"StoryStep",
				"StoryX",
				"StoryZ",
				"StoryCrew",
				"StoryTags",
				"StoryCipher",
				"StoryDial",
				"StoryStart",
				"StoryContributions",
				"StoryPaintMask",
			}
		do
			p:SetAttribute(attr, nil)
		end
		if message then
			remote:FireClient(p, "notice", message)
		end
	end
	local function cleanStage(run)
		if run.inArena then
			arenas -= 1
			run.inArena = false
			if arenas == 0 then
				table.clear(api.rivals)
				arena:ClearAllChildren()
			end
		end
		run.scene:ClearAllChildren()
	end
	local function destroy(run)
		cleanStage(run)
		run.scene:Destroy()
		if run.crew and api.groups[run.crew] == run then
			api.groups[run.crew] = nil
		end
		api.list[run] = nil
		crewStatus()
	end
	function api.leave(p, message)
		local run = api.active[p]
		if not run then
			return
		end
		api.active[p] = nil
		run.members[p] = nil
		debrief(p, message)
		if next(run.members) == nil then
			destroy(run)
		else
			info(run)
		end
	end
	local function enterStage(run, now)
		cleanStage(run)
		local s = run.story.stages[run.index]
		run.tags, run.dial, run.nextPaint, run.mask = 0, 1, now + 3.2, 0
		if s.kind == "puzzle" then
			run.code = Rules.pattern(Random.new():NextInteger(0, 9999))
		end
		prop(run.scene, s)
		if s.kind == "tag" then
			arenas += 1
			run.inArena = true
			for i = 1, (if arenas == 1 then s.goal else 0) do
				local angle = 2 * math.pi * i / s.goal
				local pos = Vector3.new(s.x - 3 + math.cos(angle) * 11, 0.35, s.z + math.sin(angle) * 13)
				local m = Art.new("rival", "Prism • " .. i, pos, i)
				m:SetAttribute("Faction", "Prism Syndicate")
				m:SetAttribute("PrismIndex", i)
				m.Parent = arena
				api.rivals[m] = { home = pos, phase = angle, bit = bit32.lshift(1, i - 1) }
			end
		end
		info(run)
		for p in run.members do
			remote:FireClient(p, "line", run.story.id, run.index)
		end
	end
	function api.join(p, id, now)
		if type(id) ~= "string" or not byId[id] or api.active[p] then
			return
		end
		if (p:GetAttribute("RouteId") or "") ~= "" then
			remote:FireClient(p, "notice", "Leave your current dispatch first.")
			return
		end
		local story = byId[id]
		local crew = if story.solo then nil else p:GetAttribute("CrewId")
		local run = crew and api.groups[crew]
		if run and run.story ~= story then
			remote:FireClient(p, "notice", "Join your crew's current story from the board.")
			return
		end
		if run then
			api.active[p] = run
			run.members[p] = 0
			info(run)
			remote:FireClient(p, "line", id, run.index)
			return
		end
		seq += 1
		local scene = Instance.new("Folder")
		scene.Name = story.title .. " " .. seq
		scene.Parent = folder
		run = { story = story, index = 1, members = { [p] = 0 }, scene = scene, crew = crew, started = 0 }
		api.list[run] = true
		api.active[p] = run
		if crew then
			api.groups[crew] = run
		end
		crewStatus()
		enterStage(run, now)
	end
	local function advance(run, actor, now)
		local stage = run.story.stages[run.index]
		run.members[actor] += 1
		if stage.kind == "cargo" then
			signals.crime(actor, "cargo")
		elseif stage.kind == "puzzle" then
			signals.crime(actor, "heist")
		elseif run.story.id == "lastcauseway" and run.index == 1 then
			for member in run.members do
				signals.crime(member, "heist")
				signals.crime(member, "cargo")
				signals.crime(member, "theft")
			end
		end
		if run.index == 1 then
			run.started = now
		end
		if run.index < #run.story.stages then
			run.index += 1
			enterStage(run, now)
			return
		end
		local seconds = if run.story.solo then math.max(0.01, now - run.started) else nil
		for p, contribution in run.members do
			local eligible = contribution > 0 and (not run.crew or p:GetAttribute("CrewId") == run.crew)
			if eligible then
				signals.award(p, run.story.credit, run.story.xp, run.story.id, seconds)
				p:SetAttribute("LastStory", run.story.id)
			end
			api.active[p] = nil
			debrief(
				p,
				if eligible
					then string.format(
						"%s • +%d CR • +%d XP%s",
						run.story.title,
						run.story.credit,
						run.story.xp,
						if seconds then string.format(" • %.2fs", seconds) else ""
					)
					else "Crew finished • contribute a tag or objective to earn the payout."
			)
		end
		destroy(run)
	end
	function api.interact(p, choice, now)
		local run = api.active[p]
		if not run then
			return
		end
		local s = run.story.stages[run.index]
		if not at(p, s) then
			remote:FireClient(
				p,
				"notice",
				if s.foot then "Approach this marker on foot." else "Move closer to the story marker."
			)
			return
		end
		if s.kind == "puzzle" then
			if choice ~= run.code[run.dial] then
				run.dial = 1
				info(run)
				remote:FireClient(p, "notice", "Signal slipped. Start the shown sequence again.")
				return
			end
			if run.dial < #run.code then
				run.members[p] += 1
				run.dial += 1
				info(run)
				return
			end
		elseif s.kind == "tag" or s.kind == "travel" or s.kind == "water" or s.kind == "chase" then
			return
		end
		advance(run, p, now)
	end
	function api.hit(p, model, now)
		local unit = api.rivals[model]
		local run = api.active[p]
		if not unit or not run or not run.inArena or bit32.band(run.mask, unit.bit) ~= 0 then
			return false
		end
		for viewer in run.members do
			remote:FireClient(viewer, "down", model)
		end
		run.mask = bit32.bor(run.mask, unit.bit)
		run.tags += 1
		run.members[p] += 1
		if run.tags >= run.story.stages[run.index].goal then
			advance(run, p, now)
		else
			info(run)
		end
		return true
	end
	function api.changedCrew(p)
		local run = api.active[p]
		if run and run.crew and run.crew ~= p:GetAttribute("CrewId") then
			api.leave(p, "Left the crew story.")
		end
		crewStatus()
	end
	function api.tick(now, paint)
		for model, unit in api.rivals do
			local pos = unit.home
				+ Vector3.new(math.sin(now + unit.phase) * 3, 0, math.cos(now * 0.72 + unit.phase) * 2)
			local face = Vector3.new(-340, pos.Y, 1160)
			model.PrimaryPart.CFrame = CFrame.lookAt(pos, face)
		end
		for run in api.list do
			local s = run.story.stages[run.index]
			if s.kind == "water" or s.kind == "travel" or s.kind == "chase" then
				for p in run.members do
					if at(p, s) and p:GetAttribute("VehicleRole") ~= "Passenger" then
						advance(run, p, now)
						break
					end
				end
			elseif s.kind == "tag" and now >= run.nextPaint then
				local attacker, victim, closest = nil, nil, 42
				for model, unit in api.rivals do
					if bit32.band(run.mask, unit.bit) ~= 0 then
						continue
					end
					local pos = model.PrimaryPart.Position
					for p in run.members do
						local r = root(p)
						if r and (r.Position - pos).Magnitude < closest then
							closest, attacker, victim = (r.Position - pos).Magnitude, model, p
						end
					end
				end
				run.nextPaint = now + (if attacker then 2.8 else 1)
				if attacker then
					paint(attacker, victim, run)
				end
			end
		end
	end
	return api
end
return Runs
