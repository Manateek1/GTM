-- World-space gates along Puerto Lumbre's three avenues and three cross streets.
local function gate(x, z, name, stop)
	return { x = x, z = z, name = name, stop = stop or false }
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
}
