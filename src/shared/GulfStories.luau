local function stage(kind, x, z, title, line, options)
	local item = { kind = kind, x = x, z = z, title = title, line = line }
	for key, value in options or {} do
		item[key] = value
	end
	return item
end

return {
	{
		id = "nightfreight",
		title = "Night Freight",
		series = "PORT STORY",
		credit = 620,
		xp = 160,
		logline = "The Prism Syndicate claims the black-market relay in Dock Eight. Steal the shipment for Sol.",
		stages = {
			stage(
				"meet",
				-120,
				510,
				"Meet Sol at the Strand",
				"SOL   Prism paid for one crate at Pier Eight. So did I. Guess who gets it."
			),
			stage(
				"cargo",
				148,
				635,
				"Steal the black-market relay",
				"SOL   That turquoise case cost someone a summer's wages.",
				{ foot = true, radius = 13 }
			),
			stage("travel", 0, 800, "Take Cargo Avenue", "SOL   Dispatch just read your description over my radio."),
			stage(
				"deliver",
				-535,
				1690,
				"Hand the shipment to Sol",
				"SOL   Crate's mine. East side won't forget this.",
				{ radius = 20 }
			),
		},
	},
	{
		id = "pierglass",
		title = "Glass at the Pier",
		series = "PIER HEIST",
		credit = 940,
		xp = 240,
		logline = "Lift a case of bearer bonds from the shut-down Pelican Palace casino before Prism collects.",
		stages = {
			stage(
				"meet",
				305,
				1450,
				"Meet Mar at Pleasure Pier",
				"MAR   They shuttered the Palace in '08. Nobody ever emptied the vault."
			),
			stage(
				"travel",
				393,
				1450,
				"Cross the old casino floor",
				"MAR   Past the dead marquee. Follow the sound of that console.",
				{ foot = true, radius = 13 }
			),
			stage(
				"puzzle",
				427,
				1463,
				"Match the vault colors",
				"MAR   Three colors on the Palace seal. Match its tune.",
				{ foot = true, radius = 12 }
			),
			stage(
				"cargo",
				427,
				1463,
				"Take the bearer bonds",
				"MAR   That's our score. The alarm's going to wake up the whole pier.",
				{ foot = true, radius = 12 }
			),
			stage(
				"travel",
				240,
				1450,
				"Escape to the promenade",
				"MAR   All that blue light on the water? That's for us.",
				{ radius = 23 }
			),
			stage(
				"deliver",
				93,
				1058,
				"Hand off the bonds",
				"MAR   Hot coffee, cold bonds. Your cut's on the counter.",
				{ radius = 19 }
			),
		},
	},
	{
		id = "muralriot",
		title = "Chromatic Ambush",
		series = "SYNDICATE SHOOTOUT",
		credit = 720,
		xp = 195,
		logline = "Prism's smuggling cartel has cornered Inez at the mural court. Break the ambush.",
		stages = {
			stage(
				"meet",
				-340,
				1160,
				"Find Inez at the court",
				"INEZ   I sold Prism's relay. They sent five blasters to collect.",
				{ radius = 21 }
			),
			stage(
				"tag",
				-340,
				1160,
				"Break the Prism ambush",
				"INEZ   They're firing ink bursts! Knock out the five glowing vests.",
				{ goal = 5, radius = 48 }
			),
			stage(
				"seal",
				-320,
				1160,
				"Claim the mural court",
				"INEZ   The court's yours. Leave a mark where they'll see it.",
				{ foot = true, radius = 14 }
			),
		},
	},
	{
		id = "lastcauseway",
		title = "Last Causeway",
		series = "CHASE STORY",
		credit = 1100,
		xp = 270,
		logline = "Clear the west bridge before the shoreline pursuit catches you.",
		stages = {
			stage(
				"meet",
				-740,
				1770,
				"Meet Mar at the bridge",
				"MAR   We've one final crossing. Start on my signal.",
				{ radius = 24 }
			),
			stage(
				"chase",
				-1080,
				1770,
				"Cross the east span",
				"MAR   The escort's here. Make the far side and keep moving.",
				{ radius = 28 }
			),
			stage(
				"travel",
				-1330,
				1770,
				"Reach the channel marker",
				"MAR   Watch for the rotor lights above the water.",
				{ radius = 28 }
			),
			stage(
				"travel",
				-1580,
				1770,
				"Pass the west span",
				"MAR   There's the shore. One last checkpoint.",
				{ radius = 28 }
			),
			stage(
				"deliver",
				-1970,
				1770,
				"Reach the west landing",
				"MAR   Made it. Meet us back in the city.",
				{ radius = 29 }
			),
		},
	},
	{
		id = "gulfslalom",
		title = "Gulf Slalom",
		series = "JET SKI TRIAL",
		credit = 540,
		xp = 135,
		solo = true,
		logline = "Launch a jet ski and clock a six-buoy run along the oil coast.",
		stages = {
			stage(
				"water",
				355,
				541,
				"Launch at Strand Marina",
				"SOL   Take the jet ski. Your clock starts at the marina.",
				{ radius = 31 }
			),
			stage(
				"water",
				445,
				555,
				"Buoy 1  ·  Port channel",
				"SOL   Take the first float on your right.",
				{ radius = 32 }
			),
			stage("water", 545, 780, "Buoy 2  ·  Inner reach", "SOL   Set up for the long bend.", { radius = 32 }),
			stage("water", 675, 1040, "Buoy 3  ·  Rig light", "SOL   The rig is your landmark.", { radius = 32 }),
			stage("water", 645, 1300, "Buoy 4  ·  Pier water", "SOL   Cut back along the pier.", { radius = 32 }),
			stage("water", 660, 1540, "Buoy 5  ·  Open Gulf", "SOL   A clean line to the last buoy.", { radius = 32 }),
			stage(
				"water",
				585,
				1780,
				"Finish  ·  Harbor mouth",
				"SOL   Through the gate for your time.",
				{ radius = 32 }
			),
		},
	},
}
