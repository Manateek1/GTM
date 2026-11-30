local shared = game:GetService("ReplicatedStorage").GTM.Shared
local gulf = require(shared.GulfMap)
local coast = require(shared.CoastRoad)
local Nav = {}
local roads = table.clone(gulf.roads)
for _, v in { -240, 0, 240 } do
	table.insert(roads, { x0 = v, z0 = -240, x1 = v, z1 = 240 })
	table.insert(roads, { x0 = -240, z0 = v, x1 = 240, z1 = v })
end
local nodes, byPosition, edges = {}, {}, {}
local function node(x, z, y)
	local key = x .. "/" .. z
	if byPosition[key] then
		return byPosition[key]
	end
	local n = { id = #nodes + 1, pos = Vector3.new(x, y or 0, z), links = {} }
	byPosition[key] = n
	table.insert(nodes, n)
	return n
end
local function edge(a, b)
	if a == b or a.links[b] then
		return
	end
	local delta = b.pos - a.pos
	a.links[b] = delta.Magnitude
	b.links[a] = delta.Magnitude
	table.insert(edges, { a = a, b = b, delta = delta, len2 = delta:Dot(delta) })
end
local function between(x, a, b)
	return x >= math.min(a, b) and x <= math.max(a, b)
end
for _, r in roads do
	node(r.x0, r.z0)
	node(r.x1, r.z1)
	if r.z0 == r.z1 then
		for _, v in roads do
			if v.x0 == v.x1 and between(v.x0, r.x0, r.x1) and between(r.z0, v.z0, v.z1) then
				node(v.x0, r.z0)
			end
		end
	end
end
for _, r in roads do
	local points = {}
	for _, n in nodes do
		if between(n.pos.X, r.x0, r.x1) and between(n.pos.Z, r.z0, r.z1) then
			table.insert(points, n)
		end
	end
	table.sort(points, function(a, b)
		return a.pos.X + a.pos.Z < b.pos.X + b.pos.Z
	end)
	for i = 2, #points do
		edge(points[i - 1], points[i])
	end
end
local prior
for _, c in coast.controls do
	local n = node(c.x, c.z, c.y)
	if prior then
		edge(prior, n)
	end
	prior = n
end

function Nav.road(p)
	local closest, at, distance = nil, nil, math.huge
	for _, e in edges do
		local point = e.a.pos + e.delta * math.clamp((p - e.a.pos):Dot(e.delta) / e.len2, 0, 1)
		local sep = (point - p).Magnitude
		if sep < distance then
			closest, at, distance = e, point, sep
		end
	end
	return at, closest
end

function Nav.path(origin, target)
	local start, e1 = Nav.road(origin)
	local finish, e2 = Nav.road(target)
	if e1 == e2 then
		return { finish }
	end
	local visited, dist, parent = {}, {}, {}
	for _, n in { e1.a, e1.b } do
		dist[n] = (start - n.pos).Magnitude
	end
	local goal, best = nil, math.huge
	while true do
		local current, least = nil, math.huge
		for n, cost in dist do
			if not visited[n] and cost < least then
				current, least = n, cost
			end
		end
		if not current or least >= best then
			break
		end
		visited[current] = true
		if current == e2.a or current == e2.b then
			local total = least + (finish - current.pos).Magnitude
			if total < best then
				goal, best = current, total
			end
		end
		for nextNode, length in current.links do
			if least + length < (dist[nextNode] or math.huge) then
				dist[nextNode] = least + length
				parent[nextNode] = current
			end
		end
	end
	local list = { finish }
	while goal do
		table.insert(list, 1, goal.pos)
		goal = parent[goal]
	end
	return list
end

function Nav.water(p)
	local nearest, best = nil, math.huge
	for _, z in gulf.waterZones do
		local x = math.clamp(p.X, z.minX + 13, z.maxX - 13)
		local zz = math.clamp(p.Z, z.minZ + 13, z.maxZ - 13)
		for _, ob in gulf.waterObstacles do
			if x > ob.minX - 8 and x < ob.maxX + 8 and zz > ob.minZ - 8 and zz < ob.maxZ + 8 then
				if math.min(x - ob.minX, ob.maxX - x) < math.min(zz - ob.minZ, ob.maxZ - zz) then
					x = if x < (ob.minX + ob.maxX) / 2 then ob.minX - 9 else ob.maxX + 9
				else
					zz = if zz < (ob.minZ + ob.maxZ) / 2 then ob.minZ - 9 else ob.maxZ + 9
				end
			end
		end
		local candidate = Vector3.new(x, gulf.waterY, zz)
		local d = (candidate - p).Magnitude
		if d < best then
			nearest, best = candidate, d
		end
	end
	return nearest
end
return Nav
