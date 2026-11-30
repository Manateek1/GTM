local Players = game:GetService("Players")
local names =
	{ "Channel Pilots", "Salt City Social", "Breakwater Club", "Night Ferries", "The Pelicans", "Seawall Union" }
local Crews = {}
local invites, groups = {}, {}
local function set(player, group)
	player:SetAttribute("CrewId", if group then group.id else nil)
	player:SetAttribute("GulfCrewName", if group then group.name else nil)
end
function Crews.leave(player)
	local id = player:GetAttribute("CrewId")
	local group = groups[id]
	set(player, nil)
	if not group then
		return
	end
	group.members[player] = nil
	if not next(group.members) then
		groups[id] = nil
	elseif group.leader == player then
		group.leader = next(group.members)
	end
end
function Crews.action(player, action, key)
	local group = groups[player:GetAttribute("CrewId")]
	if action == "form" then
		if group then
			return false, "Already in a crew"
		end
		local id = game:GetService("HttpService"):GenerateGUID(false)
		group = { id = id, name = names[math.abs(player.UserId) % #names + 1], leader = player, members = {
			[player] = true,
		} }
		groups[id] = group
		set(player, group)
	elseif action == "invite" then
		local other = if type(key) == "number" then Players:GetPlayerByUserId(key) else nil
		if not group or group.leader ~= player or not other or other == player or other:GetAttribute("CrewId") then
			return false, "Choose a free rider"
		end
		invites[other] = { id = group.id, expires = os.clock() + 90 }
		other:SetAttribute("GulfInvite", group.name)
	elseif action == "accept" then
		local invite = invites[player]
		local target = invite and groups[invite.id]
		if not invite or not target or os.clock() > invite.expires or group then
			return false, "Invite expired"
		end
		target.members[player] = true
		set(player, target)
		player:SetAttribute("GulfInvite", nil)
		invites[player] = nil
	elseif action == "leave" then
		Crews.leave(player)
	else
		return false, "Unknown crew action"
	end
	return true
end
function Crews.leads(player)
	local group = groups[player:GetAttribute("CrewId")]
	return group ~= nil and group.leader == player
end
Players.PlayerRemoving:Connect(function(p)
	Crews.leave(p)
	invites[p] = nil
end)
return Crews
