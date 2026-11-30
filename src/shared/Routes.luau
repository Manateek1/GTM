local function gate(x, z, name, stop, y)
	return { x = x, z = z, y = y or 0, name = name, stop = stop or false }
end

return {
	{
		id = "afterglow", name = "Afterglow Sprint", kind = "SPRINT",
		description = "Cross the start line, cut east through downtown and finish on the coast.",
		reward = 220,
		checkpoints = {
			gate(0, 115, "Garage start"), gate(0, 12, "Central junction"),
			gate(175, 0, "Eastbound"), gate(240, -65, "North turn"), gate(240, -199, "Coast finish"),
		},
	},
	{
		id = "lastlight", name = "Last Light Dispatch", kind = "COURIER",
		description = "Brake at the pickup, carry the package west, then stop at the drop.",
		reward = 310,
		checkpoints = {
			gate(0, 142, "Stop for pickup", true), gate(0, 222, "Turn west"),
			gate(-180, 240, "West avenue"), gate(-240, 110, "Northbound"),
			gate(-240, -25, "Stop for delivery", true),
		},
	},
	{
		id = "cinturon", name = "Cinturón de Oro", kind = "CIRCUIT",
		description = "Run a full lap of the outer boulevards. Beat your personal best.",
		reward = 600,
		checkpoints = {
			gate(78, 240, "Boulevard start"), gate(219, 240, "East hairpin"),
			gate(240, 35, "Marina straight"), gate(240, -218, "North turn"),
			gate(0, -240, "North boulevard"), gate(-216, -240, "West turn"),
			gate(-240, 0, "West straight"), gate(-240, 216, "South turn"),
			gate(-62, 240, "Club straight"), gate(78, 240, "Finish line"),
		},
	},
	{
		id = "redline", name = "Redline Run", kind = "PURSUIT",
		description = "Cross the line and outrun the patrol through the west blocks.",
		reward = 450,
		checkpoints = {
			gate(0, 70, "Signal start"), gate(0, -25, "Downtown"),
			gate(0, -219, "North junction"), gate(-175, -240, "Switchback"),
			gate(-240, -160, "West descent"), gate(-240, 17, "Escape line"),
		},
	},
	{
		id = "postcards", name = "Puerto Passport", kind = "PASSPORT",
		description = "Stop at six landmarks in any order to fill your passport.",
		reward = 780,
		checkpoints = {
			gate(240, -85, "Sunwheel Pier", true),
			gate(-555, 105, "Arcos del Agua", true, 9),
			gate(-1095, -352, "Mirador de Cobre", true, 52),
			gate(-752, -615, "Cantera Colorada", true, 29),
			gate(-568, -854, "Sierra Wind Farm", true, 19),
			gate(200, -805, "Faro del Cobre", true),
		},
	},
	{
		id = "farofreight", name = "Faro Freight", kind = "COURIER",
		description = "Deliver a lantern from downtown to the north-coast lighthouse.",
		reward = 540,
		checkpoints = {
			gate(0, 118, "Collect the lantern", true), gate(0, 12, "Central junction"),
			gate(206, 0, "Seafront turn"), gate(240, -216, "Coast Road"),
			gate(221, -375, "North approach"), gate(135, -553, "Cove market"),
			gate(206, -670, "Lighthouse bend"), gate(200, -805, "Deliver the lantern", true),
		},
	},
	{
		id = "festivalcup", name = "Festival Grand Prix", kind = "CREW RACE",
		description = "A race for 2–5 riders over the mountain pass and down the coast.",
		reward = 900,
		checkpoints = {
			gate(0, 18, "Turn west downtown"), gate(-221, 0, "West gate"),
			gate(-445, 34, "Viaduct entry", false, 3), gate(-698, 110, "Ridgeline", false, 17),
			gate(-909, -86, "Mirador ascent", false, 34), gate(-1095, -352, "Lookout turn", false, 52),
			gate(-817, -424, "East descent", false, 40), gate(-752, -615, "Quarry cut", false, 29),
			gate(-729, -800, "Wind farm", false, 24), gate(-393, -833, "Sierra straight", false, 14),
			gate(-70, -867, "Lighthouse approach", false, 3), gate(200, -805, "Cape hairpin"),
			gate(135, -553, "Cove market"), gate(221, -375, "Seafront descent"),
			gate(240, -175, "Malecón finish"),
		},
	},
}
