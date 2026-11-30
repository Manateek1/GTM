local Players = game:GetService("Players")
local Profile = require(script.Parent.GulfProfile)
local Records = require(script.Parent.GarageRecords)
local Exchange = {}
local working = {}

-- A failed DataStore request is an unknown outcome. Retry the same order;
-- only an authoritative seller response permits a refund or delivery.
function Exchange.settle(player)
	if working[player] then
		return
	end
	working[player] = true
	local function run()
		local d = Records.get(player)
		if not d then
			return
		end
		local order = d.pending
		if order then
			local sold, _, seller = Records.change(order.seller, function(s)
				return Profile.sell(s, order)
			end, "sale:" .. order.token)
			if not seller then
				return
			end
			local _, _, updated = Records.change(player.UserId, function(b)
				return Profile.receive(b, order, sold)
			end, "delivery:" .. order.token)
			if not updated then
				return
			end
			d = updated
		end
		local ack = d.ack
		if ack then
			local _, _, seller = Records.change(ack.seller, function(s)
				if s.sales[ack.id] == ack.token then
					s.sales[ack.id] = nil
				end
				return true
			end, "ack:" .. ack.token)
			if not seller then
				return
			end
			Records.change(player.UserId, function(b)
				if b.ack and b.ack.token == ack.token then
					b.ack = nil
				end
				return true
			end, "close:" .. ack.token)
		end
	end
	local ok, msg = pcall(run)
	working[player] = nil
	if not ok then
		warn("GTM trade settlement", msg)
	end
end

function Exchange.buy(player, listingId)
	local seller, ticket
	for _, other in Players:GetPlayers() do
		local d = Records.get(other)
		if other ~= player and d and d.listing and d.listing.id == listingId then
			seller, ticket = other.UserId, table.clone(d.listing)
			break
		end
	end
	if not ticket then
		return false, "This listing has closed"
	end
	local token = Records.id()
	local ok, reason = Records.change(player.UserId, function(d)
		return Profile.reserve(d, seller, ticket, token)
	end)
	if ok then
		Exchange.settle(player)
	end
	return ok, reason or "Order submitted"
end
return Exchange
