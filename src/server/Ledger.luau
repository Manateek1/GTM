-- Merge the cumulative earnings of one server visit idempotently, even after a retry.
local Ledger = {}

function Ledger.merge(previous, sessionId, earned, records)
	local result = if type(previous) == "table" then previous else {}
	local receipts = if type(result.receipts) == "table" then result.receipts else {}
	local applied = 0
	for i, receipt in ipairs(receipts) do
		if receipt.id == sessionId then
			applied = receipt.earned
			table.remove(receipts, i)
			break
		end
	end
	result.credits = (tonumber(result.credits) or 0) + math.max(0, earned - applied)
	table.insert(receipts, { id = sessionId, earned = math.max(earned, applied) })
	if #receipts > 48 then table.remove(receipts, 1) end
	result.receipts = receipts
	result.best = if type(result.best) == "table" then result.best else {}
	for id, seconds in pairs(records) do
		result.best[id] = math.min(result.best[id] or math.huge, seconds)
	end
	return result
end

return Ledger
