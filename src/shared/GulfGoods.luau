local Goods = {}
Goods.items = {
	postcard = { name = "Letterpress postcards", price = 24 },
	vinyl = { name = "45 rpm surf single", price = 72 },
	shrimp = { name = "Gulf shrimp cooler", price = 56 },
	parts = { name = "Chrome trim kit", price = 105 },
}
Goods.itemOrder = { "postcard", "shrimp", "vinyl", "parts" }
Goods.properties = {
	loft = { name = "Strand loft suite", price = 1350, rank = 2 },
	depot = { name = "Dockside warehouse bay", price = 2800, rank = 3 },
}
Goods.fleet = {
	Solano = 0,
	Brasa = 0,
	Sierra = 0,
	Pickup = 850,
	Muscle = 1250,
	Jetski = 450,
	Speedboat = 1550,
	Cutter = 3800,
	Yacht = 6600,
	Helicopter = 4800,
}
local fleet = require(if script then script.Parent.FleetCatalog else "./FleetCatalog")
local bikes = require(if script then script.Parent.RideTuning else "./RideTuning")
Goods.names = {}
for key, spec in fleet do
	Goods.names[key] = spec.name
end
for key, spec in bikes.profiles do
	Goods.names[key] = spec.name
end
Goods.order =
	{ "Solano", "Brasa", "Sierra", "Pickup", "Muscle", "Jetski", "Speedboat", "Cutter", "Yacht", "Helicopter" }
function Goods.level(xp)
	return 1 + math.floor((math.sqrt(1 + 8 * math.max(0, xp) / 100) - 1) / 2)
end
function Goods.threshold(level)
	return 50 * level * (level - 1)
end
return Goods
