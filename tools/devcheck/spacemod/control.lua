--------------------------------------------------------------------------------
--- Issue #880 (devcheck.py space): the trip by space platform on an empty map, without a player: a character stands in,
--- the remotes of scripts/fork-space.lua do what the buttons do. Steps run in order; a step waits for its condition and
--- fails after its time. Logs DEVCHECK-SPACE-FAIL per problem and DEVCHECK-SPACE at the end.
--------------------------------------------------------------------------------
local PAD, ROCKET, LANDER = "rocket-launch-pad", "tier-1-rocket", "lunar-lander"
local READY = defines.rocket_silo_status.rocket_ready
local problems = 0
local function fail(what) problems = problems + 1 storage.problems = (storage.problems or 0) + 1 log("DEVCHECK-SPACE-FAIL " .. what) end
local function expect(ok, what) if not ok then fail(what) end return ok end
local function on_moon() return game.planets["gt-moon"] ~= nil end

local function pad(x, y, fuel)
	local e = game.surfaces.nauvis.create_entity{ name = PAD, position = { x, y }, force = "player", raise_built = true }
	expect(e.insert{ name = ROCKET, count = 1 } == 1, "the pad takes no rocket")
	expect(fuel == 0 or math.abs(e.insert_fluid{ name = "diesel", amount = fuel } - fuel) < 1e-6, "the pad takes no diesel")
	return e
end

--- where the character is: a surface's name, "pod" or "gone"
local function where()
	local c = storage.c
	if not (c and c.valid) then
		for _, s in pairs(game.surfaces) do
			c = s.find_entities_filtered{ name = "character" }[1]
			if c then storage.c = c break end
		end
	end
	if not (c and c.valid) then return "gone" end
	return c.surface.platform and "platform" or c.surface.name
end

--- a pod from the hub with ten plates down to a surface. A pod of the hub takes no character without a player
--- (set_passenger does nothing), so the character is moved beside it: the player's own landing (LuaPlayer.land_on_planet)
--- is checked in the game, not here
local function down(surface)
	local pod = storage.pf.hub.create_cargo_pod()
	if not expect(pod, "the hub makes no cargo pod") then return end
	expect(pod.get_inventory(defines.inventory.cargo_unit).insert{ name = "copper-plate", count = 10 } == 10, "the pod takes no plates")
	pod.cargo_pod_destination = { type = defines.cargo_destination.surface, surface = surface }
	storage.landing = surface
end
--- the plates that landed on the surface
local function landed()
	local n = 0
	for _, b in pairs(storage.landing.find_entities_filtered{ name = "cargo-pod-container" }) do n = n + b.get_item_count("copper-plate") end
	return n
end
local function step_out(surface)
	storage.c.teleport(surface.find_non_colliding_position("character", { 4, 0 }, 50, 0.5), surface)
	expect(where() == surface.name, "the character is not on " .. surface.name)
end

local function fly(to) storage.pf.schedule = { current = 1, records = { { station = to } } } storage.pf.paused = false end
local function at(name) return storage.pf.space_location and storage.pf.space_location.name == name end

local STEPS = {
	{ "a pad is mined while it readies its rocket", 60, function() return storage.early.crafting_progress > 0 end, function()
		local inv = game.create_inventory(20)
		remote.call("fork-space", "give_back", storage.early, inv)
		storage.early.mine{ inventory = inv, force = true }
		expect(inv.get_item_count(ROCKET) == 1, "a pad mined while it crafts gave back " .. inv.get_item_count(ROCKET) .. " rockets")
		inv.destroy()
	end },
	{ "the pads ready their rockets", 2400, function()
		return storage.pads[1].rocket_silo_status == READY and storage.pads[2].rocket_silo_status == READY
			and storage.mined.rocket_silo_status == READY and storage.died.rocket_silo_status == READY
	end, function()
		local p = storage.pads[1]
		expect(p.get_fluid_count("diesel") < 1e-6, "a launch takes 100 diesel, " .. p.get_fluid_count("diesel") .. " are left")
		expect(storage.dry.rocket_silo_status ~= READY and storage.dry.rocket_parts == 0, "a pad with 50 diesel readied its rocket")
		--- a pad mined or destroyed with a ready rocket gives it back
		local inv = game.create_inventory(20)
		remote.call("fork-space", "give_back", storage.mined, inv)   -- (what on_player_mined_entity does; no script can raise it)
		expect(inv.get_item_count(ROCKET) == 1, "a mined pad gave back "
			.. inv.get_item_count(ROCKET) .. " rockets")
		inv.destroy()
		storage.mined.destroy()
		local pos = storage.died.position
		storage.died.die()
		local n = 0
		for _, i in pairs(p.surface.find_entities_filtered{ type = "item-entity", position = pos, radius = 20 }) do
			if i.stack.name == ROCKET then n = n + i.stack.count end
		end
		expect(n == 1, "a destroyed pad dropped " .. n .. " rockets")
		--- the first launch carries the starter pack
		local cargo = p.get_inventory(defines.inventory.rocket_silo_rocket)
		expect(cargo.insert{ name = "space-platform-starter-pack", count = 1 } == 1, "the rocket carries no starter pack")
		storage.pf = game.forces.player.create_space_platform{ name = "Test", planet = "nauvis",
			starter_pack = "space-platform-starter-pack" }
		expect(p.launch_rocket{ type = defines.cargo_destination.space_platform, space_platform = storage.pf }, "the pack did not launch")
	end },
	{ "the starter pack makes the platform", 3600, function() return storage.pf.hub and storage.pf.hub.valid end, function()
		local pf = storage.pf
		local s = pf.surface
		expect(s.get_property("gt-dimension") == 0, "a platform's gt-dimension is " .. s.get_property("gt-dimension"))
		expect(pf.hub.get_item_count("space-platform-foundation") == 131, "the hub holds "
			.. pf.hub.get_item_count("space-platform-foundation") .. " foundations, not 131")
		expect(storage.pads[1].get_item_count(ROCKET) == 1, "the pad holds " .. storage.pads[1].get_item_count(ROCKET)
			.. " rockets after a launch (it is " .. storage.pads[1].rocket_silo_status .. ", parts " .. storage.pads[1].rocket_parts .. ")")
		local tiles = {}
		for x = -12, 12 do for y = -12, 22 do tiles[#tiles + 1] = { name = "space-platform-foundation", position = { x, y } } end end
		s.set_tiles(tiles)
		for name, ok in pairs({ ["fuel-loader"] = true, ["lv-combustion-generator"] = true, ["mv-chemical-reactor"] = true,
			[PAD] = false, ["lv-dimension-miner"] = false, ["dimension-mine"] = false, ["mv-drilling-rig"] = false }) do
			if expect(prototypes.entity[name], "no entity " .. name) then
				expect(s.can_place_entity{ name = name, position = { 8, 8 }, force = "player",
					build_check_type = defines.build_check_type.manual } == ok, name .. (ok and " cannot" or " can") .. " stand on a platform")
			end
		end
		--- the character goes up with its inventory
		local p = storage.pads[2]
		expect(#remote.call("fork-space", "platforms", p) == 1, "the pad's panel lists no platform")
		expect(not remote.call("fork-space", "board", storage.dry, pf.index, storage.c), "a pad without fuel launched")
		local ok, why = remote.call("fork-space", "board", p, pf.index, storage.c)
		expect(ok, "the character cannot board: " .. tostring(why))
	end },
	{ "the character arrives on the platform", 3600, function() return where() == "platform" end, function()
		expect(storage.c.get_item_count("iron-plate") == 50, "the character arrived with " .. storage.c.get_item_count("iron-plate") .. " of 50 plates")
		expect(storage.pads[2].get_item_count(ROCKET) == 1, "the rocket did not come back into the pad after a passenger")
		local s = storage.pf.surface
		--- the Fuel Loader empties the cells
		local l = s.create_entity{ name = "fuel-loader", position = { 8, 8 }, force = "player", raise_built = true }
		s.create_entity{ name = "electric-energy-interface", position = { -8, 8 }, force = "player" }
		s.create_entity{ name = "substation", position = { 0, 8 }, force = "player" }
		l.set_recipe("loading-rocket-fuel")
		for _, c in pairs({ "diesel-cell", "oxygen-cell" }) do l.insert{ name = c, count = 1 } end
		storage.loader = l
		storage.th = s.create_entity{ name = "thruster", position = { 0, 21.5 }, force = "player" }
		expect(storage.th, "no thruster on the platform")
		if on_moon() then
			expect(not game.forces.player.is_space_location_unlocked("gt-moon"), "the Moon is open before Reach the Moon")
			fly("gt-moon")
		end
	end },
	{ "the Fuel Loader empties its cells", 900, function() return storage.loader.products_finished == 1 end, function()
		local l = storage.loader
		expect(math.abs(l.get_fluid_count("thruster-fuel") - 800) < 1e-3 and math.abs(l.get_fluid_count("thruster-oxidizer") - 800) < 1e-3,
			"the Fuel Loader made " .. l.get_fluid_count("thruster-fuel") .. " fuel and " .. l.get_fluid_count("thruster-oxidizer") .. " oxidizer")
		expect(l.get_item_count("empty-large-steel-fluid-cell") == 2, "the Fuel Loader kept the empty cells")
		expect(storage.th.insert_fluid{ name = "thruster-fuel", amount = 1000 } > 0 and storage.th.insert_fluid{ name = "thruster-oxidizer", amount = 1000 } > 0,
			"the thruster takes no fuel or oxidizer")
	end },
	{ "a platform cannot fly to a world that is not researched", 300, function() return game.tick - storage.since >= 240 end, function()
		if not on_moon() then storage.stop = true return end
		expect(at("nauvis"), "the platform left for the Moon before Reach the Moon")
		game.forces.player.technologies["reach-the-moon"].research_recursive()
		expect(game.forces.player.is_space_location_unlocked("gt-moon"), "Reach the Moon does not open the Moon")
		--- issue #879: the Moon's old vein recipes and their twins come with no technology in map-vein mode, in classic they do
		local classic = settings.startup["gregtorio-continued-ore-mode"].value == "vein-recipes"
		for _, vein in pairs({ "titanium-chrome", "bauxite", "monazite" }) do
			for _, kind in pairs({ "mining", "drilling", "miner" }) do
				local r = game.forces.player.recipes[kind .. "-" .. vein .. "-vein"]
				expect(r and r.enabled == classic and r.hidden == not classic, kind .. "-" .. vein .. "-vein is "
					.. (r and (r.enabled and "enabled" or "disabled") .. (r.hidden and " and hidden" or " and shown") or "gone"))
			end
		end
		expect(game.forces.player.recipes["digging-moon-turf"].enabled, "Reach the Moon does not unlock the moon turf")
		expect(not game.forces.player.recipes["digging-moon-turf-anywhere"].enabled, "a new game has the old moon turf recipe")
		fly("gt-moon")
		storage.left = game.tick
	end },
	{ "the platform flies to the Moon", 9000, function() return at("gt-moon") end, function()
		storage.flight = game.tick - storage.left
		local m = game.planets["gt-moon"].surface
		if not expect(m, "no surface gt-moon after the arrival") then storage.stop = true return end
		expect(m.get_property("gt-dimension") == 5, "the Moon's gt-dimension is " .. m.get_property("gt-dimension"))
		storage.lander = m.find_entities_filtered{ name = LANDER }[1]
		expect(storage.lander, "no Lunar Lander on the Moon")
		expect(#m.find_entities_filtered{ name = LANDER } == 1, "more than one lander")
		down(m)
	end },
	{ "a pod lands on the Moon", 3600, function() return landed() == 10 end, function() step_out(storage.landing) end },
	{ "the lander is ready", 3600, function() return storage.lander.rocket_silo_status == READY end, function()
		local l = storage.lander
		expect(not remote.call("fork-space", "home_offered", l), "the lander offers the emergency return although the platform can fly")
		local ok, why = remote.call("fork-space", "board", l, storage.pf.index, storage.c)
		expect(ok, "the character cannot board from the lander: " .. tostring(why))
	end },
	{ "the lander brings the character back to the platform", 3600, function() return where() == "platform" end, function()
		expect(storage.c.get_item_count("iron-plate") == 50, "the lander left the inventory behind")
		fly("nauvis")
		storage.th.insert_fluid{ name = "thruster-fuel", amount = 1000 }
		storage.th.insert_fluid{ name = "thruster-oxidizer", amount = 1000 }
	end },
	{ "the platform flies home", 18000, function() return at("nauvis") end, function() down(game.surfaces.nauvis) end },
	{ "a pod lands on Nauvis", 3600, function() return landed() == 10 end, function()
		--- the way home of last resort: no platform is in the Moon's orbit
		step_out(storage.lander.surface)
		local l, m = storage.lander, storage.lander.surface
		expect(remote.call("fork-space", "home_offered", l), "no emergency return although no platform can fly")
		remote.call("fork-space", "home", storage.c, l)
		expect(where() == "nauvis", "the emergency return leads to " .. where())
		expect(storage.c.get_item_count("iron-plate") == 0, "the emergency return brought the items along")
		local n = 0
		for _, b in pairs(m.find_entities_filtered{ name = "cargo-pod-container" }) do n = n + b.get_item_count("iron-plate") end
		expect(n == 50, n .. " of 50 plates stayed in the containers at the lander")
		storage.stop = true
	end },
}

script.on_init(function()
	local s = game.surfaces.nauvis
	s.request_to_generate_chunks({ 0, 0 }, 4)
	s.force_generate_chunk_requests()
	for _, e in pairs(s.find_entities_filtered{ area = { { -90, -90 }, { 90, 90 } } }) do e.destroy() end
	local t = {}
	for x = -80, 80 do for y = -80, 80 do t[#t + 1] = { name = "grass-1", position = { x, y } } end end
	s.set_tiles(t)
	local f = game.forces.player
	expect(not f.is_space_platforms_unlocked(), "space platforms are unlocked from the start")
	f.technologies["tier-1-rocketry"].research_recursive()
	expect(f.is_space_platforms_unlocked(), "Tier 1 Rocketry does not unlock space platforms")
	for _, r in pairs({ PAD, "launching-tier-1-rocket", "space-platform-starter-pack", "space-platform-foundation", "thruster",
		"fuel-loader", "loading-rocket-fuel", "oxygen-cell" }) do
		expect(f.recipes[r] and f.recipes[r].enabled, "Tier 1 Rocketry does not unlock " .. r)
	end
	storage.pads = { pad(-50, -40, 100), pad(-35, -40, 100) }
	storage.dry = pad(-20, -40, 50)
	storage.mined = pad(-5, -40, 100)
	storage.died = pad(10, -40, 100)
	storage.early = pad(25, -40, 100)
	storage.c = s.create_entity{ name = "character", position = { 20, 0 }, force = "player" }
	storage.c.insert{ name = "iron-plate", count = 50 }
	storage.step, storage.since = 1, 0
end)

script.on_nth_tick(10, function(event)
	local st = STEPS[storage.step]
	if not st or storage.stop then return end
	local ok, res = pcall(st[3])
	if not ok then fail(st[1] .. ": " .. tostring(res)) storage.stop = true
	elseif res then
		log("DEVCHECK-SPACE-STEP " .. st[1] .. " (tick " .. event.tick .. ")")
		storage.since = event.tick
		local done, err = pcall(st[4])
		if not done then fail(st[1] .. ": " .. tostring(err)) storage.stop = true end
		storage.step = storage.step + 1
	elseif event.tick - storage.since > st[2] then
		local p, names = storage.pf, {}
		for k, v in pairs(defines.space_platform_state) do names[v] = k end
		fail("timeout: " .. st[1] .. " (character " .. where() .. (p and string.format("; platform %s, speed %.3f, at %s, %.0f %% of %s, fuel %.0f, oxidizer %.0f)",
			names[p.state], p.speed, p.space_location and p.space_location.name or "-", 100 * (p.distance or 0),
			p.space_connection and p.space_connection.name or "-", storage.th and storage.th.valid and storage.th.get_fluid_count("thruster-fuel") or 0,
			storage.th and storage.th.valid and storage.th.get_fluid_count("thruster-oxidizer") or 0) or ")"))
		storage.stop = true
	end
	if storage.stop then
		log("DEVCHECK-SPACE " .. ((storage.problems or 0) == 0 and "ok" or "failed") .. " (" .. (storage.step - 1) .. " steps, tick "
			.. event.tick .. (storage.flight and ", the flight to the Moon took " .. math.floor(storage.flight / 60) .. " s with one thruster" or "") .. ")")
	end
end)
