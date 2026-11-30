local Profile = require("../src/server/GulfProfile")
local Goods = require("../src/shared/GulfGoods")
local old = Profile.open({ credits = 1600, best = { lap = 43.2 } })
assert(old.lifetime == 1600 and old.xp == 400 and Goods.level(old.xp) == 3 and old.best.lap == 43.2)
local seller, one, two = Profile.open(nil), Profile.open(nil), Profile.open(nil)
assert(seller.credits == 250 and Goods.level(0) == 1 and Goods.threshold(2) == 100)
assert(Profile.buy(seller, "stock", "postcard", 24))
assert(Profile.list(seller, "offer-1", "postcard", 77))
assert(not Profile.list(seller, "offer-2", "postcard", 1))
local ticket = table.clone(seller.listing)
assert(Profile.reserve(one, 17, ticket, "a"))
assert(Profile.reserve(two, 17, ticket, "b"))
assert(Profile.sell(seller, one.pending))
assert(Profile.sell(seller, one.pending))
assert(not Profile.sell(seller, two.pending))
local a = one.pending
assert(Profile.receive(one, a, true) and not Profile.receive(one, a, true))
assert(Profile.receive(two, two.pending, false))
assert(
	seller.credits == 303
		and one.credits == 173
		and two.credits == 250
		and one.stock.postcard == 1
		and not two.stock.postcard
)
assert(seller.credits + one.credits + two.credits == 750 - 24)
assert(not Profile.withdraw(seller))
local buyer = Profile.open({ credits = 800 })
assert(Profile.buy(buyer, "stock", "vinyl", 72) and Profile.list(buyer, "two", "vinyl", 40))
assert(Profile.withdraw(buyer) and buyer.stock.vinyl == 1)
assert(not Profile.buy(buyer, "titles", "loft", 1350))
local function award(d)
	return Profile.credit(d, 500, 101, "race", 34)
end
assert(Profile.apply(buyer, "ride-1", award))
assert(Profile.apply(buyer, "ride-1", award))
assert(buyer.tasks.race == 1 and buyer.best.race == 34 and buyer.credits == 1228)
print(
	"PASS: legacy wallet, rank thresholds, retry-safe rewards, two competing orders, escrow, settlement, refund and withdrawal."
)
