-- Near-field, client-only trim. A streamed structural part carries its facade's local recipe.
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local tag = "GTMFacadeAnchor"
local compact = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local maxPieces = if compact then 360 else 680
local maxBuildings = if compact then 5 else 8
local reach = if compact then 110 else 154
local palette = {
	{Color3.fromRGB(209,186,146), Enum.Material.Concrete},
	{Color3.fromRGB(65,87,86), Enum.Material.Metal},
	{Color3.fromRGB(92,128,137), Enum.Material.Metal},
	{Color3.fromRGB(173,196,187), Enum.Material.Metal},
	{Color3.fromRGB(153,90,66), Enum.Material.CorrodedMetal},
	{Color3.fromRGB(170,129,86), Enum.Material.Metal},
	{Color3.fromRGB(86,138,127), Enum.Material.Wood},
	{Color3.fromRGB(154,129,98), Enum.Material.WoodPlanks},
	{Color3.fromRGB(233,217,183), Enum.Material.Concrete},
	{Color3.fromRGB(165,120,94), Enum.Material.Brick},
	{Color3.fromRGB(52,62,67), Enum.Material.Metal},
}
local root = Instance.new("Folder")
root.Name = "GTM architectural detail"
root:SetAttribute("PartBudget", maxPieces)
root.Parent = workspace
local anchors, queue = {}, {}
local rendered = 0

local function release(state)
	if state.group then
		rendered -= state.next - 1
		state.group:Destroy()
		state.group, state.next = nil, 1
	end
end
local function added(anchor)
	if anchor:IsA("BasePart") then anchors[anchor] = { anchor=anchor, next=1 } end
end
local function removed(anchor)
	local state = anchors[anchor]
	if state then release(state); anchors[anchor] = nil end
end
CollectionService:GetInstanceAddedSignal(tag):Connect(added)
CollectionService:GetInstanceRemovedSignal(tag):Connect(removed)
for _, anchor in CollectionService:GetTagged(tag) do added(anchor) end

local function load(state)
	if state.data then return true end
	local record = state.anchor:FindFirstChild("FacadeRecipe")
	if not record then return false end
	local data = HttpService:JSONDecode(record.Value)
	local o = data.o
	state.data = data
	state.origin = CFrame.new(o[1],o[2],o[3]) * CFrame.Angles(0,math.rad(o[4]),0)
	return true
end

local function findFrontages(camera)
	local eye = camera.CFrame.Position
	local candidates = {}
	for anchor, state in anchors do
		state.wanted = false
		if (anchor.Position-eye).Magnitude < reach+100 and load(state) then
			local localEye = state.origin:PointToObjectSpace(eye)
			local delta = Vector3.new(math.max(0,math.abs(localEye.X)-state.data.w/2),
				math.max(0,localEye.Y-state.data.h,-localEye.Y), math.max(0,math.abs(localEye.Z)-state.data.d/2))
			local distance = delta.Magnitude
			if distance < reach + (if state.group then 14 else 0) then
				local behind = (state.origin.Position-eye):Dot(camera.CFrame.LookVector) < -25
				state.rank = distance + (if behind then 19 else 0) - (if state.group then 9 else 0)
				table.insert(candidates,state)
			end
		end
	end
	table.sort(candidates,function(a,b) return a.rank < b.rank end)
	local budget, count = 0,0
	for _,state in candidates do
		if count < maxBuildings and budget + #state.data.p <= maxPieces then
			state.wanted = true
			budget += #state.data.p
			count += 1
		end
	end
	for _,state in anchors do
		if not state.wanted then release(state) end
	end
	table.clear(queue)
	for _,state in candidates do
		if state.wanted and state.next <= #state.data.p then
			if not state.group then
				state.group = Instance.new("Folder")
				state.group.Name = state.anchor.Parent.Name
				state.group.Parent = root
			end
			table.insert(queue,state)
		end
	end
end

local function make(state,v)
	local part = Instance.new("Part")
	local finish = palette[v[1]+1]
	part.Color, part.Material = finish[1],finish[2]
	part.Name = if v[10] then "Painted wall sign" else "Architectural trim"
	part.Anchored,part.CanCollide,part.CanQuery,part.CanTouch = true,false,false,false
	part.CastShadow = math.max(v[5],v[6],v[7]) > 2 and math.min(v[5],v[6],v[7]) > .38
	part.Size = Vector3.new(v[5],v[6],v[7])
	part.CFrame = state.origin * CFrame.new(v[2],v[3],v[4]) *
		CFrame.Angles(0,math.rad(v[8] or 0),math.rad(v[9] or 0))
	if v[10] then
		local panel = Instance.new("SurfaceGui")
		panel.SizingMode, panel.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 16
		panel.Face, panel.LightInfluence, panel.MaxDistance = Enum.NormalId.Front,.48,145
		local face = Instance.new("TextLabel")
		face.Size, face.Position = UDim2.fromScale(.9,.79), UDim2.fromScale(.05,.105)
		face.BackgroundTransparency, face.TextScaled = 1,true
		face.TextColor3, face.Font, face.Text = Color3.fromRGB(111,62,49), Enum.Font.Garamond, v[10]
		face.Parent, panel.Parent = panel, part
	end
	part.Parent = state.group
	rendered += 1
end

local elapsed = 1
RunService.Heartbeat:Connect(function(dt)
	local camera = workspace.CurrentCamera
	if not camera then return end
	elapsed += dt
	if elapsed >= .42 then
		elapsed = 0
		findFrontages(camera)
	end
	local started, issued = os.clock(),0
	while #queue>0 and issued < (if compact then 12 else 24) and os.clock()-started < .00125 do
		local state = queue[1]
		if not state.group or state.next > #state.data.p then
			table.remove(queue,1)
		else
			make(state,state.data.p[state.next])
			state.next += 1
			issued += 1
		end
	end
	if root:GetAttribute("RenderedParts") ~= rendered then root:SetAttribute("RenderedParts",rendered) end
end)
