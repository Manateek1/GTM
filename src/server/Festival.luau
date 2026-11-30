-- One festival heat per server. The server clock drives invitations, the grid,
-- and the finish deadline even while riders are parked or disconnected.
local Festival = {}
Festival.__index = Festival

function Festival.new()
	return setmetatable({ phase = "idle", deadline = 0, started = 0, entries = {} }, Festival)
end

function Festival:count()
	local count = 0
	for _ in self.entries do count += 1 end
	return count
end

function Festival:join(id, name, now)
	if self.phase ~= "idle" and self.phase ~= "open" then return false end
	if self.entries[id] then return false end
	if self.phase == "open" and now >= self.deadline then return false end
	if self.phase == "idle" then
		self.phase, self.deadline = "open", now + 20
	end
	self.entries[id] = {id = id, name = name, state = "ready", index = 1}
	return true
end

function Festival:leave(id)
	local entry = self.entries[id]
	if not entry then return end
	if self.phase == "open" or self.phase == "countdown" then
		self.entries[id] = nil
	elseif entry.state ~= "finished" then
		entry.state = "retired"
	end
end

function Festival:finish(id, now)
	local entry = self.entries[id]
	if self.phase ~= "running" or not entry or entry.state ~= "ready" then return nil end
	entry.state = "finished"
	entry.seconds = math.max(0.01, math.round((now - self.started) * 100) / 100)
	self.deadline = math.min(self.deadline, now + 120)
	return entry.seconds
end

function Festival:positions()
	local active, finished = {}, 0
	for _, entry in self.entries do
		if entry.state=="finished" then finished += 1
		elseif entry.state=="ready" then table.insert(active, entry) end
	end
	table.sort(active,function(a,b)
		if a.index~=b.index then return a.index>b.index end
		return (a.distance or math.huge)<(b.distance or math.huge)
	end)
	local result,place,prev={},0,nil
	for i,racer in active do
		if not prev or prev.index~=racer.index or prev.distance~=racer.distance then place=i+finished end
		result[racer.id]=place
		prev=racer
	end
	return result
end

function Festival:place(id)
	return self:positions()[id]
end

function Festival:advance(now, present)
	local count = self:count()
	if self.phase == "open" then
		if count == 0 then return "cancel" end
		if now >= self.deadline or (count >= 2 and count >= present) then
			if count < 2 then return "cancel" end
			self.phase, self.deadline = "countdown", now + 3
			return "stage"
		end
	elseif self.phase == "countdown" then
		if count < 2 then return "cancel" end
		if now >= self.deadline then
			self.phase, self.started, self.deadline = "running", now, now + 300
			return "go"
		end
	elseif self.phase == "running" then
		if now < self.deadline then
			for _, entry in self.entries do
				if entry.state == "ready" then return nil end
			end
		end
		return "results"
	end
	return nil
end

function Festival:standings()
	local rows = {}
	for _, entry in self.entries do table.insert(rows, entry) end
	table.sort(rows, function(a, b)
		if a.seconds ~= b.seconds then return (a.seconds or math.huge) < (b.seconds or math.huge) end
		return a.id < b.id
	end)
	local lines = {}
	local previous, place
	for i, entry in rows do
		if entry.seconds then
			if entry.seconds ~= previous then place = i end
			local cs = math.round(entry.seconds * 100)
			table.insert(lines, string.format("%d.  %s      %d:%02d.%02d", place, entry.name,
				math.floor(cs / 6000), math.floor(cs / 100) % 60, cs % 100))
			previous = entry.seconds
		else
			table.insert(lines, entry.name .. "      DNF")
		end
	end
	return table.concat(lines, "\n")
end

return Festival
