local Rules = {}
Rules.markers = {
	Flare = { title = "Flare blaster", range = 148, interval = 0.33, splash = 0, ink = "coral" },
	Pop = { title = "Pop caster", range = 110, interval = 0.83, splash = 10, ink = "aqua" },
	Glove = { title = "Shock glove", range = 10, interval = 0.48, splash = 4, ink = "gold" },
}
Rules.order = { "Flare", "Pop", "Glove" }
Rules.points = { theft = 17, tag = 8, heist = 38, cargo = 15 }
function Rules.stars(heat)
	if heat <= 0 then
		return 0
	end
	if heat < 22 then
		return 1
	end
	if heat < 42 then
		return 2
	end
	if heat < 62 then
		return 3
	end
	if heat < 82 then
		return 4
	end
	return 5
end
function Rules.offense(state, kind, now)
	local increase = Rules.points[kind]
	if not increase then
		return false
	end
	state.heat = math.clamp(state.heat + increase, 0, 100)
	state.lastOffense = now
	return true
end
function Rules.cool(state, now, dt, nearest)
	if now - state.lastOffense > 13 and nearest > 34 then
		state.heat = math.max(0, state.heat - dt * 1.8)
	end
	if nearest < 11 then
		state.contact += dt
	elseif nearest > 17 then
		state.contact = 0
	end
	return state.contact >= 4
end
function Rules.accepts(stage, role, vehicle, distance)
	return distance <= (stage.radius or 23)
		and (not stage.foot or role == "Foot")
		and (stage.kind ~= "water" or (role == "Driver" and vehicle == "Jetski"))
end
function Rules.pattern(seed)
	local choices = { "coral", "aqua", "gold" }
	local a = (seed % 3) + 1
	local b = (a + math.floor(seed / 3) % 2) % 3 + 1
	local c = (b + math.floor(seed / 7) % 2) % 3 + 1
	return { choices[a], choices[b], choices[c] }
end
return Rules
