-- One seller can have one open stall listing. Paid receipts survive until the
-- buyer's profile acknowledges delivery, including across separate servers.
local Profile = {}

function Profile.open(data)
	data = if type(data) == "table" then data else {}
	local returning = data.credits ~= nil
	data.credits = tonumber(data.credits) or 250
	data.lifetime = tonumber(data.lifetime) or (if returning then data.credits else 0)
	data.xp = tonumber(data.xp) or math.floor(data.lifetime / 4)
	for _, field in { "best", "stock", "titles", "rides", "sales", "ops", "tasks" } do
		if type(data[field]) ~= "table" then
			data[field] = {}
		end
	end
	data.revision = tonumber(data.revision) or 0
	return data
end

function Profile.credit(data, amount, xp, id, seconds)
	data.credits += amount
	data.lifetime += amount
	data.xp += xp
	data.tasks[id] = (data.tasks[id] or 0) + 1
	if seconds then
		data.best[id] = math.min(data.best[id] or math.huge, seconds)
	end
	return true
end

function Profile.buy(data, category, key, price)
	local bag = data[category]
	if not bag or (category ~= "stock" and bag[key]) then
		return false, "Already owned"
	end
	if data.credits < price then
		return false, "More credits needed"
	end
	data.credits -= price
	if category == "stock" then
		bag[key] = (bag[key] or 0) + 1
	else
		bag[key] = true
	end
	return true
end

function Profile.list(data, id, item, price)
	if data.listing then
		return false, "Withdraw your current listing first"
	end
	if (data.stock[item] or 0) < 1 then
		return false, "Pick up stock at a market stall"
	end
	data.stock[item] -= 1
	data.listing = { id = id, item = item, price = price }
	return true
end

function Profile.withdraw(data)
	local ticket = data.listing
	if not ticket then
		return false, "No active listing"
	end
	data.stock[ticket.item] = (data.stock[ticket.item] or 0) + 1
	data.listing = nil
	return true
end

function Profile.reserve(data, seller, ticket, token)
	if data.pending or data.ack then
		return false, "Your previous trade is settling"
	end
	if data.credits < ticket.price then
		return false, "More credits needed"
	end
	data.credits -= ticket.price
	data.pending = { seller = seller, id = ticket.id, item = ticket.item, price = ticket.price, token = token }
	return true
end

function Profile.sell(data, order)
	local paid = data.sales[order.id]
	if paid then
		return paid == order.token
	end
	local ticket = data.listing
	if not ticket or ticket.id ~= order.id or ticket.item ~= order.item or ticket.price ~= order.price then
		return false
	end
	data.credits += ticket.price
	data.xp += 10
	data.sales[order.id] = order.token
	data.listing = nil
	return true
end

function Profile.receive(data, order, paid)
	if not data.pending or data.pending.token ~= order.token then
		return false
	end
	if paid then
		data.stock[order.item] = (data.stock[order.item] or 0) + 1
		data.ack = { seller = order.seller, id = order.id, token = order.token }
	else
		data.credits += order.price
	end
	data.pending = nil
	return true
end

function Profile.apply(data, op, change)
	for _, receipt in data.ops do
		if receipt.id == op then
			return receipt.ok, receipt.reason
		end
	end
	local ok, reason = change(data)
	table.insert(data.ops, { id = op, ok = ok, reason = reason })
	if #data.ops > 96 then
		table.remove(data.ops, 1)
	end
	data.revision += 1
	return ok, reason
end
return Profile
