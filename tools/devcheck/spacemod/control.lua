--------------------------------------------------------------------------------
--- Issue #880 (devcheck.py space): the direct rocket flight to the Moon and back on an empty map, without a player:
--- characters stand in (plan #878: and with every other rocket tier to its worlds and back), the remotes of scripts/fork-space.lua do what the panel's buttons do. Steps run in order; a step
--- waits for its condition and fails after its time. Logs DEVCHECK-SPACE-FAIL per problem and DEVCHECK-SPACE at the end.
--------------------------------------------------------------------------------
local PAD, ROCKET, LANDER, MOON = "rocket-launch-pad", "tier-1-rocket", "lunar-lander", "gt-moon"
local READY = defines.rocket_silo_status.rocket_ready
local function fail(what) storage.problems = (storage.problems or 0) + 1 log("DEVCHECK-SPACE-FAIL " .. what) end
local function expect(ok, what) if not ok then fail(what) end return ok end
local function space(name, ...) return remote.call("fork-space", name, ...) end

local function pad(x, fuel, y)
	local e = game.surfaces.nauvis.create_entity{ name = PAD, position = { x, y or -40 }, force = "player", raise_built = true }
	expect(e.insert{ name = ROCKET, count = 1 } == 1, "the pad takes no rocket")
	expect(math.abs(e.insert_fluid{ name = "diesel", amount = fuel } - fuel) < 1e-6, "the pad takes no diesel")
	return e
end

--- a character with every slot full, armour, a gun and ammunition
local function traveller(surface, position)
	local c = surface.create_entity{ name = "character", position = position, force = "player" }
	--- (issue #898: the flying armor with its equipment, issue #910: with a Matter Manipulator)
	c.insert{ name = "mechanical-armor-vectored-jetpack", count = 1 }
	local grid = c.get_inventory(defines.inventory.character_armor)[1].grid
	for _, e in ipairs({ "sprint-boosters", "sprint-boosters", "armor-core-quantum", "matter-manipulator-mk3" }) do grid.put{ name = e } end
	c.insert{ name = "submachine-gun", count = 1 }
	c.insert{ name = "firearm-magazine", count = 20 }
	local inv = c.get_inventory(defines.inventory.character_main)
	for i = 1, #inv do inv[i].set_stack{ name = "iron-plate", count = 100 } end
	return c
end
local function carried(c)
	local out = {}
	for _, id in pairs({ "character_main", "character_armor", "character_guns", "character_ammo" }) do
		for _, i in pairs(c.get_inventory(defines.inventory[id]).get_contents()) do out[#out + 1] = i.count .. " " .. i.name end
	end
	local worn = c.get_inventory(defines.inventory.character_armor)[1]
	out[#out + 1] = (worn.valid_for_read and worn.grid and worn.grid.count() or "no") .. " parts in the armor"
	return table.concat(out, ", ")
end
--- issue #910: beside a lander somebody with a Matter Manipulator MK0 and T1 Construction Robots, and five ghosts to build
function builder(w, lander)
	storage.builders = storage.builders or {}
	local x, y = 26, 0
	if lander then x, y = lander.position.x + 26, lander.position.y end
	local c = w.create_entity{ name = "character", position = w.find_non_colliding_position("character", { x, y }, 20, 1), force = "player" }
	c.insert{ name = "mechanical-armor", count = 1 }
	local grid = c.get_inventory(defines.inventory.character_armor)[1].grid
	for _, e in ipairs({ "armor-core-nano", "matter-manipulator-mk0" }) do grid.put{ name = e } end
	grid.find("armor-core-nano").energy = 1e8
	c.insert{ name = "construction-robot", count = 10 }
	c.insert{ name = "wooden-chest", count = 5 }
	local b = { c = c, ghosts = {} }
	for i = 1, 5 do
		local p = w.find_non_colliding_position("wooden-chest", { c.position.x + 2 * i - 6, c.position.y + 4 }, 6, 1)
		if p then b.ghosts[#b.ghosts + 1] = w.create_entity{ name = "entity-ghost", inner_name = "wooden-chest", position = p, force = "player" } end
	end
	storage.builders[w.name] = b
end
--- issue #911: a Moon Buggy on another world, nobody in it. Ghosts to build beside it, or it drives east (its riding state set
--- as a remote driver's keys do); boulders and cliffs in its way go. Returns its record.
local function buggy(world, builds)
	local w = game.surfaces[world]
	local b = w.create_entity{ name = "moon-buggy", position = w.find_non_colliding_position("moon-buggy", { 0, -30 }, 60, 1),
		force = "player", direction = defines.direction.east, raise_built = true }
	for _, e in ipairs({ "armor-core-nano", "matter-manipulator-mk0", "matter-manipulator-mk3", "solar-panel-equipment" }) do
		expect(b.grid.put{ name = e }, "the grid of the Moon Buggy does not take " .. e)
	end
	expect(not b.grid.put{ name = "sprint-boosters" }, "the grid of the Moon Buggy took Sprint Boosters")
	b.grid.take{ equipment = b.grid.find("matter-manipulator-mk3") }   -- (its 100 tiles reach the ghosts of the MK0 test beside the lander)
	b.grid.find("armor-core-nano").energy = 1e8
	local trunk = b.get_inventory(defines.inventory.car_trunk)
	expect(#trunk == 54, "the trunk of the Moon Buggy has " .. #trunk .. " slots")
	trunk.insert{ name = "construction-robot", count = 10 }
	trunk.insert{ name = "wooden-chest", count = 5 }
	trunk.insert{ name = "coke", count = 100 }
	local r = { b = b, x = b.position.x, ghosts = {}, drives = not builds }
	for i = 1, builds and 5 or 0 do
		local p = w.find_non_colliding_position("wooden-chest", { b.position.x + 2 * i - 6, b.position.y + 5 }, 6, 1)
		r.ghosts[i] = w.create_entity{ name = "entity-ghost", inner_name = "wooden-chest", position = p, force = "player" }
	end
	storage.buggies = storage.buggies or {}
	storage.buggies[world] = r
end
local function drive_buggies()
	for _, r in pairs(storage.buggies or {}) do
		if r.drives and r.b.valid then
			local p = r.b.position
			for _, e in pairs(r.b.surface.find_entities_filtered{ type = { "simple-entity", "cliff", "cargo-landing-pad", "rocket-silo" }, area = { { p.x - 3, p.y - 4 }, { p.x + 40, p.y + 4 } } }) do
				if e.type == "simple-entity" or e.type == "cliff" then e.destroy() end
			end
			r.b.riding_state = { acceleration = defines.riding.acceleration.accelerating, direction = defines.riding.direction.straight }
		end
	end
end
--- on foot on a surface
local function stands(c, surface) return c.valid and not c.cargo_pod and c.surface.name == surface end
local function near(c, position, r)
	return (c.position.x - position.x) ^ 2 + (c.position.y - position.y) ^ 2 <= r * r
end
local function refused(why, ok, got) expect(not ok and got == why, "refused with " .. why .. " expected, got " .. tostring(ok) .. ", " .. tostring(got)) end
local function rockets(p) return p.get_item_count(ROCKET) end
local function dropped(surface, position)
	local n = 0
	for _, i in pairs(surface.find_entities_filtered{ type = "item-entity", position = position, radius = 20 }) do
		if i.stack.name == ROCKET then n = n + i.stack.count end
	end
	return n
end

--- plan #878: a pad per flight of the higher tiers: rocket tier, its fuel, fuel of one launch, world, its gt-dimension
local TIERS = {
	{ 2, "diesel", 150, "gt-mars", 6 }, { 3, "dense-hydrazine-fuel-mixture", 150, "gt-asteroids", 7 },
	{ 3, "dense-hydrazine-fuel-mixture", 150, "gt-callisto", 8 }, { 3, "dense-hydrazine-fuel-mixture", 150, "gt-europa", 9 },
	{ 3, "dense-hydrazine-fuel-mixture", 150, "gt-ross128b", 10 }, { 4, "dense-hydrazine-fuel-mixture", 200, "gt-venus", 11 },
	{ 5, "cn3h7o3-rocket-fuel", 250, "gt-ross128ba", 12 },
}
local ORDER = { MOON, "gt-mars", "gt-asteroids", "gt-callisto", "gt-europa", "gt-ross128b", "gt-venus", "gt-ross128ba" }
local REACHED = { 1, 2, 6, 7, 8 }   -- worlds of ORDER per rocket tier
local function every(list, test)
	for i, x in ipairs(list) do if not test(x, i) then return false end end
	return true
end

--- issue #893: the cliffs, boulders and stones of a world and the ways into its craters: the world, the expression of its
--- craters. A path is asked for from the landing site to the middle of the nearest craters with cliffs.
local LOOK = { { MOON, "gt_moon_crater" }, { "gt-mars", "gt_mars_crater" } }
local function look(w)
	local s, crater = game.surfaces[w[1]], w[2]
	s.request_to_generate_chunks({ 0, 0 }, 11)
	s.force_generate_chunk_requests()
	local n = { cliffs = s.count_entities_filtered{ name = w[1] .. "-cliff" }, boulders = s.count_entities_filtered{ name = { w[1] .. "-boulder", w[1] .. "-huge-boulder" } },
		stones = #s.find_decoratives_filtered{ name = { w[1] .. "-stones", w[1] .. "-small-stones" } } }
	log("DEVCHECK-SPACE-STEP " .. w[1] .. ": " .. n.cliffs .. " cliffs, " .. n.boulders .. " boulders, " .. n.stones .. " stones")
	for kind, count in pairs(n) do expect(count > 20, w[1] .. " has " .. count .. " " .. kind) end
	expect(s.count_entities_filtered{ type = { "cliff", "simple-entity" }, position = { 0, 0 }, radius = 28 } == 0, "a cliff or boulder at the landing site of " .. w[1])
	for _, e in pairs(s.find_entities_filtered{ type = { "cliff", "simple-entity" } }) do
		if e.type == "simple-entity" then
			for _, p in pairs(e.prototype.mineable_properties.products) do expect(p.name == "stone", e.name .. " gives " .. p.name) end
		end
		if s.count_entities_filtered{ type = "resource", area = e.bounding_box, limit = 1 } > 0 then
			fail(e.name .. " on ore of " .. w[1] .. " at " .. e.position.x .. ", " .. e.position.y)
		end
	end
	--- the craters, by the middle that the points of a grid give
	local at, points = {}, {}
	for x = -310, 310, 6 do for y = -310, 310, 6 do points[#points + 1] = { x, y } end end
	local v = s.calculate_tile_properties({ crater, crater .. "_cx", crater .. "_cy", crater .. "_radius" }, points)
	for i = 1, #points do
		if v[crater][i] < 0.9 and v[crater .. "_radius"][i] >= 12 then
			local c = { x = v[crater .. "_cx"][i], y = v[crater .. "_cy"][i], r = v[crater .. "_radius"][i] }
			local known = false
			for _, k in pairs(at) do if (k.x - c.x) ^ 2 + (k.y - c.y) ^ 2 < 25 then known = true end end
			if not known and math.max(math.abs(c.x), math.abs(c.y)) + c.r < 300 then at[#at + 1] = c end
		end
	end
	expect(#at > 0, w[1] .. " has no crater with cliffs near the landing site")
	table.sort(at, function(a, b) return a.x ^ 2 + a.y ^ 2 < b.x ^ 2 + b.y ^ 2 end)
	local char = prototypes.entity.character
	local start = s.find_non_colliding_position("character", { 0, 27 }, 5, 0.5)   -- (beside the walls that a step built)
	for i = 1, math.min(#at, 12) do
		local c = at[i]
		local goal = s.find_non_colliding_position("character", { c.x, c.y }, 8, 0.5)
		local id = s.request_path{ bounding_box = char.collision_box, collision_mask = char.collision_mask, start = start, goal = goal,
			force = "player", radius = 2, pathfind_flags = { cache = false, low_priority = false } }
		storage.paths[id] = w[1] .. "'s crater at " .. math.floor(c.x) .. ", " .. math.floor(c.y)
		storage.walks = storage.walks + 1
	end
end

script.on_event(defines.events.on_script_path_request_finished, function(event)
	local what = storage.paths and storage.paths[event.id]
	if not what then return end
	expect(event.path and not event.try_again_later, "no way on foot from the landing site to " .. what .. (event.try_again_later and " (pathfinder busy)" or ""))
	storage.paths[event.id] = nil
	storage.walks = storage.walks - 1
end)

local STEPS = {
	{ "nothing of a space platform shows", 60, function() return true end, function()
		for _, n in pairs({ "space-platform-foundation", "asteroid-collector", "thruster", "cargo-landing-pad", "rocket-silo" }) do
			expect(not prototypes.item[n] or prototypes.item[n].hidden, "the item " .. n .. " is not hidden")
		end
		for n, e in pairs(prototypes.get_entity_filtered({ { filter = "type", type = "asteroid" } })) do
			expect(e.hidden, "the asteroid " .. n .. " is not hidden")
		end
	end },
	{ "a pad is mined while it readies its rocket", 60, function() return storage.early.crafting_progress > 0 end, function()
		local inv = game.create_inventory(20)
		space("give_back", storage.early, inv)
		storage.early.mine{ inventory = inv, force = true }
		expect(rockets(inv) == 1, "a pad mined while it crafts gave back " .. rockets(inv) .. " rockets")
		inv.destroy()
	end },
	{ "the pads ready their rockets", 2400, function()
		for _, p in pairs({ storage.pads[1], storage.pads[2], storage.mined, storage.died }) do
			if p.rocket_silo_status ~= READY then return false end
		end
		return true
	end, function()
		local p, c, f = storage.pads[1], storage.cs[1], game.forces.player
		expect(math.abs(p.get_fluid_count("diesel") - 150) < 1e-6, "a launch takes 100 diesel, " .. p.get_fluid_count("diesel") .. " of 250 are left")
		expect(storage.dry.rocket_silo_status ~= READY and storage.dry.rocket_parts == 0, "a pad with 50 diesel readied its rocket")
		--- the rocket carries passengers only
		local cargo = p.get_inventory(defines.inventory.rocket_silo_rocket)
		expect(not cargo or cargo.insert{ name = "iron-plate", count = 1 } == 0, "the rocket takes freight")
		--- a pad mined or destroyed with a ready rocket gives it back
		local inv = game.create_inventory(20)
		space("give_back", storage.mined, inv)   -- (what on_player_mined_entity does; no script can raise it)
		expect(rockets(inv) == 1, "a mined pad gave back " .. rockets(inv) .. " rockets")
		inv.destroy()
		storage.mined.destroy()
		local pos = storage.died.position
		storage.died.die()
		expect(dropped(p.surface, pos) == 1, "a destroyed pad dropped " .. dropped(p.surface, pos) .. " rockets")
		--- no flight before Reach the Moon
		expect(#space("worlds", p) == 0, "the pad offers a world before Reach the Moon")
		refused("not-reached", space("fly", p, MOON, c))
		expect(not game.planets[MOON].surface, "the Moon has a surface before the first flight")
		f.technologies["reach-the-moon"].research_recursive()
		expect(table.concat(space("worlds", p), " ") == MOON, "Reach the Moon opens " .. table.concat(space("worlds", p), " "))
		--- issue #879: the Moon's old vein recipes and their twins come with no technology in map-vein mode, in classic they do
		local classic = settings.startup["gregtorio-continued-ore-mode"].value == "vein-recipes"
		for _, vein in pairs({ "titanium-chrome", "bauxite", "monazite" }) do
			for _, kind in pairs({ "mining", "drilling", "miner" }) do
				local r = f.recipes[kind .. "-" .. vein .. "-vein"]
				expect(r and r.enabled == classic and r.hidden == not classic, kind .. "-" .. vein .. "-vein is "
					.. (r and (r.enabled and "enabled" or "disabled") .. (r.hidden and " and hidden" or " and shown") or "gone"))
			end
		end
		expect(f.recipes["digging-moon-turf"].enabled, "Reach the Moon does not unlock the moon turf")
		expect(not f.recipes["digging-moon-turf-anywhere"].enabled, "a new game has the old moon turf recipe")
		--- who cannot board: no fuel, a world of no rocket, a character in a vehicle
		refused("no-rocket", space("fly", storage.dry, MOON, c))
		refused("not-reached", space("fly", p, "gt-end", c))
		local car = p.surface.create_entity{ name = "car", position = { 40, 20 }, force = "player" }
		car.set_driver(c)
		refused("in-vehicle", space("fly", p, MOON, c))
		car.set_driver(nil)
		car.destroy()
		--- two characters at one pad: the second one waits, and takes the other pad
		storage.carried = carried(c)
		local ok, why = space("fly", p, MOON, c)
		expect(ok, "the first character cannot fly: " .. tostring(why))
		refused("in-vehicle", space("fly", storage.pads[2], MOON, c))
		refused("no-rocket", space("fly", p, MOON, storage.cs[2]))
		ok, why = space("fly", storage.pads[2], MOON, storage.cs[2])
		expect(ok, "the second character cannot fly: " .. tostring(why))
	end },
	{ "both land on the Moon", 3000, function() return stands(storage.cs[1], MOON) and stands(storage.cs[2], MOON) end, function()
		local m, f = game.surfaces[MOON], game.forces.player
		storage.flight = game.tick - storage.since
		--- issue #892: the map's list of surfaces has the worlds the force has reached, for good, and nothing of platforms
		--- (characters stand in for players, whose arrival the script sees itself)
		local other = game.create_force("devcheck-other")
		expect(not f.is_space_location_unlocked(MOON), "the Moon is on the map's list before a player is there")
		remote.call("fork-worlds", "arrive", MOON, "player")
		expect(f.is_space_location_unlocked(MOON) and f.is_space_location_unlocked("nauvis"), "the reached Moon is not on the map's list")
		f.reset_technology_effects()
		expect(f.is_space_location_unlocked(MOON), "the Moon leaves the map's list when the technology effects are reset")
		remote.call("fork-worlds", "on_update")
		expect(not other.is_space_location_unlocked(MOON), "a force that was never there has the Moon on its list")
		other.chart(m, { { 0, 0 }, { 1, 1 } })   -- (charted in the next ticks: the next step looks)
		for name, planet in pairs(game.planets) do
			if name ~= "nauvis" and name ~= MOON then
				expect(not f.is_space_location_unlocked(name) and not planet.surface, name .. " is on the map's list or has a surface, nobody was there")
			end
		end
		expect(not f.is_space_platforms_unlocked() and not other.is_space_platforms_unlocked(), "the space platforms are unlocked")
		expect(m.get_property("gt-dimension") == 5, "the Moon's gt-dimension is " .. m.get_property("gt-dimension"))
		local landers = m.find_entities_filtered{ name = LANDER }
		expect(#landers == 1, #landers .. " landers on the Moon")
		for i = 1, 2 do
			local c = storage.cs[i]
			expect(carried(c) == storage.carried, "character " .. i .. " arrived with " .. carried(c) .. ", not " .. storage.carried)
			expect(near(c, landers[1].position, 40), "character " .. i .. " landed far from the lander")
		end
		local p, q = storage.pads[1], storage.pads[2]
		expect(rockets(q) == 1 and q.get_fluid_count("diesel") < 1e-6, "the second pad holds " .. rockets(q) .. " rockets and "
			.. q.get_fluid_count("diesel") .. " diesel after its launch")
		expect(math.abs(p.get_fluid_count("diesel") - 50) < 1e-6 and p.rocket_silo_status ~= defines.rocket_silo_status.building_rocket,
			"the rocket of the first pad is not readied again (" .. p.get_fluid_count("diesel") .. " of 50 diesel)")
		--- no pad anywhere but on Nauvis
		local function placeable(s, position)
			return s.can_place_entity{ name = PAD, position = position, force = f, build_check_type = defines.build_check_type.manual }
		end
		expect(placeable(game.surfaces.nauvis, { 40, 40 }), "no pad can stand on Nauvis")
		expect(not placeable(m, m.find_non_colliding_position(PAD, { 0, 40 }, 60, 1)), "a pad can stand on the Moon")
		for name, planet in pairs(game.planets) do
			local d = planet.prototype.surface_properties["gt-dimension"]
			expect(name == "nauvis" or d and d ~= 1, "a pad can stand on " .. name)
		end
		q.insert_fluid{ name = "diesel", amount = 100 }
		--- a lander that is gone is made again
		landers[1].destroy()
		local l = space("lander", MOON, "player")
		expect(l and l.valid and #m.find_entities_filtered{ name = LANDER } == 1, "no new lander for the one that is gone")
		storage.lander = l
		--- the second one dies and stands up again at the spawn, with nothing
		storage.cs[2].die()
		storage.cs[2] = m.create_entity{ name = "character", position = m.find_non_colliding_position("character", { 0, 0 }, 50, 0.5), force = f }
	end },
	{ "the lander is ready", 2400, function() return storage.lander.rocket_silo_status == READY end, function()
		local other = game.forces["devcheck-other"]
		remote.call("fork-worlds", "on_update")
		expect(other.is_space_location_unlocked(MOON) and other.is_space_location_unlocked("nauvis"), "an update does not put the Moon a force has charted on its list")
		game.merge_forces(other, "neutral")
		local ok, why = space("home", storage.lander, storage.cs[1])
		expect(ok, "the lander does not take the first character: " .. tostring(why))
		refused("lander-not-ready", space("home", storage.lander, storage.cs[2]))
	end },
	{ "the lander brings the first one home", 3000, function() return stands(storage.cs[1], "nauvis") end, function()
		local c, p = storage.cs[1], storage.pads[1]
		expect(carried(c) == storage.carried, "home with " .. carried(c) .. ", not " .. storage.carried)
		expect(near(c, p.position, 20), "home at " .. c.position.x .. ", " .. c.position.y .. ", not at the pad")
		expect(p.rocket_silo_status == READY, "the first pad has no rocket ready for the second flight")
		--- no free ground at the landing site
		local m, n = game.surfaces[MOON], 0
		for x = -24, 24 do for y = -24, 24 do
			if m.can_place_entity{ name = "stone-wall", position = { x, y } } and m.create_entity{ name = "stone-wall", position = { x, y }, force = "player" } then n = n + 1 end
		end end
		expect(n > 1500, "only " .. n .. " walls at the landing site")
		local ok, why = space("fly", p, MOON, c)
		expect(ok, "no second flight: " .. tostring(why))
		--- a pad mined under a started rocket: it comes with the rocket, the traveller loses nothing
		ok, why = space("fly", storage.pads[2], MOON, storage.cs[3])
		expect(ok, "no flight from the second pad: " .. tostring(why))
	end },
	{ "a pad is mined under a started rocket", 600, function() return game.tick - storage.since >= 300 end, function()
		local inv = game.create_inventory(20)
		space("give_back", storage.pads[2], inv)
		storage.pads[2].mine{ inventory = inv, force = true }
		expect(rockets(inv) == 1, "the pad under a started rocket gave back " .. rockets(inv) .. " rockets")
		inv.destroy()
	end },
	{ "the lander is ready again", 3000, function() return storage.lander.rocket_silo_status == READY end, function()
		local ok, why = space("home", storage.lander, storage.cs[2])
		expect(ok, "the lander does not take the one who died: " .. tostring(why))
	end },
	{ "the one who died is home, the first one back on the Moon", 3000, function()
		return stands(storage.cs[2], "nauvis") and stands(storage.cs[1], MOON)
	end, function()
		expect(near(storage.cs[2], { x = 0, y = 0 }, 20), "not at Nauvis' spawn")
		local c = storage.cs[3]
		--- (the engine flies on or puts them down beside the pad, by how far the launch was)
		expect((stands(c, "nauvis") or stands(c, MOON)) and carried(c) == storage.carried, "the traveller of the mined pad is "
			.. (c.valid and "on " .. c.surface.name .. (c.cargo_pod and " in a pod" or "") .. " with " .. carried(c) or "gone"))
		c = storage.cs[1]
		expect(carried(c) == storage.carried, "on the second flight with " .. carried(c) .. ", not " .. storage.carried)
		expect(math.max(math.abs(c.position.x), math.abs(c.position.y)) > 24, "landed in the walls at " .. c.position.x .. ", " .. c.position.y)
	end },
	{ "seven Tier 1 pads are ready for another rocket", 2400, function()
		return every(storage.tiers, function(p) return p.rocket_silo_status == READY end)
	end, function()
		local f, s = game.forces.player, game.surfaces.nauvis
		for _, t in pairs({ "reach-mars", "reach-the-asteroid-belt", "reach-the-jovian-moons", "reach-ross128", "reach-venus", "reach-ross128ba" }) do
			f.technologies[t].research_recursive()
		end
		expect(#space("worlds", storage.tiers[1]) == 1, "a Tier 1 Rocket reaches " .. table.concat(space("worlds", storage.tiers[1]), " "))
		storage.travellers = {}
		for i, t in ipairs(TIERS) do
			local old = storage.tiers[i]
			local p, why = space("set_rocket", old, t[1])
			if not expect(p and p.valid and not old.valid, "no Tier " .. t[1] .. " pad: " .. tostring(why)) then return end
			storage.tiers[i] = p
			--- the ready rocket and the one crafted ahead come back, the fuel stays when it is the same, the pad item does not come
			expect(dropped(s, p.position) == 1, "a pad set to Tier " .. t[1] .. " gave back " .. dropped(s, p.position) .. " Tier 1 Rockets")
			expect(p.rocket_silo_status ~= READY and p.rocket_parts == 0, "the Tier " .. t[1] .. " pad has a rocket nobody built")
			expect(math.abs(p.get_fluid_count("diesel") - (t[2] == "diesel" and 60 or 0)) < 1e-6, "the Tier " .. t[1] .. " pad holds "
				.. p.get_fluid_count("diesel") .. " diesel")
			for _, e in pairs(s.find_entities_filtered{ type = "item-entity", position = p.position, radius = 20 }) do
				expect(e.stack.name ~= PAD, "a pad item beside a pad set to Tier " .. t[1])
				e.destroy()
			end
			local list, want = space("worlds", p), {}
			for k = 1, REACHED[t[1]] do want[k] = ORDER[k] end
			expect(table.concat(list, " ") == table.concat(want, " "), "a Tier " .. t[1] .. " Rocket reaches " .. table.concat(list, " "))
			expect(p.insert{ name = "tier-1-rocket", count = 1 } == 0, "a Tier " .. t[1] .. " pad takes a Tier 1 Rocket")
			expect(p.insert{ name = "tier-" .. t[1] .. "-rocket", count = 1 } == 1, "the Tier " .. t[1] .. " pad does not take its rocket")
			p.insert_fluid{ name = t[2], amount = t[3] - p.get_fluid_count(t[2]) }
			storage.travellers[i] = traveller(s, { -20 + 3 * i, 20 })
		end
	end },
	{ "the higher rockets are ready", 2400, function()
		return every(storage.tiers, function(p) return p.rocket_silo_status == READY end)
	end, function()
		for i, t in ipairs(TIERS) do
			local ok, why = space("fly", storage.tiers[i], t[4], storage.travellers[i])
			expect(ok, "no flight to " .. t[4] .. ": " .. tostring(why))
		end
	end },
	{ "seven land on seven worlds", 3000, function()
		return every(TIERS, function(t, i) return stands(storage.travellers[i], t[4]) end)
	end, function()
		storage.landers = {}
		buggy(MOON)
		buggy("gt-asteroids")
		buggy("gt-callisto", true)
		for i, t in ipairs(TIERS) do
			local w, c, p = game.surfaces[t[4]], storage.travellers[i], storage.tiers[i]
			expect(w.get_property("gt-dimension") == t[5], t[4] .. "'s gt-dimension is " .. w.get_property("gt-dimension"))
			expect(w.freeze_daytime == (t[4] == "gt-asteroids"), t[4] .. (w.freeze_daytime and "'s sun stands still" or "'s sun moves"))
			expect(carried(c) == storage.carried, "on " .. t[4] .. " with " .. carried(c) .. ", not " .. storage.carried)
			local l = w.find_entities_filtered{ name = LANDER }
			if expect(#l == 1 and near(c, l[1].position, 40), #l .. " landers near the landing on " .. t[4]) then storage.landers[i] = l[1] end
			expect(p.get_item_count("tier-" .. t[1] .. "-rocket") == 1 and p.get_fluid_count(t[2]) < 1e-6, "the Tier " .. t[1]
				.. " pad holds " .. p.get_item_count("tier-" .. t[1] .. "-rocket") .. " rockets and " .. p.get_fluid_count(t[2]) .. " fuel after its launch")
			--- ground to build on around the landing site
			local free = w.count_tiles_filtered{ area = { { -40, -40 }, { 40, 40 } }, collision_mask = { "water_tile", "out_of_map" }, invert = true }
			expect(free > 1600, t[4] .. " has " .. free .. " tiles of ground around the landing site")
			builder(w, l[1])
		end
	end },
	{ "the Moon and Mars have their look", 10, function() return true end, function()
		storage.paths, storage.walks = {}, 0
		for _, w in ipairs(LOOK) do look(w) end
	end },
	{ "every crater is reached on foot", 1800, function() return storage.walks == 0 end, function() end },
	{ "seven landers are ready", 2400, function()
		return every(TIERS, function(_, i) return storage.landers[i] and storage.landers[i].rocket_silo_status == READY end)
	end, function()
		for i, t in ipairs(TIERS) do
			local ok, why = space("home", storage.landers[i], storage.travellers[i])
			expect(ok, "no flight home from " .. t[4] .. ": " .. tostring(why))
		end
	end },
	{ "seven are home", 3000, function()
		return every(TIERS, function(_, i) return stands(storage.travellers[i], "nauvis") end)
	end, function()
		--- issue #910: the Matter Manipulator built the ghosts on every world
		for _, t in ipairs(TIERS) do
			local b = storage.builders[t[4]]
			local left = 0
			for _, g in pairs(b and b.ghosts or {}) do if g.valid then left = left + 1 end end
			expect(b and #b.ghosts == 5 and left == 0, "the Matter Manipulator left " .. left .. " of " .. (b and #b.ghosts or 0) .. " ghosts on " .. t[4])
			if b and b.c.valid then b.c.destroy() end
		end
		--- issue #911: the buggies drove and built with nobody on their worlds: over the end of the chunks that were there on the
		--- Moon, to the edge of the void in the Asteroid Belt, with fuel out of the trunk
		local r = storage.buggies
		for w, x in pairs(r) do expect(x.b.valid and x.b.health == x.b.max_health, "the Moon Buggy on " .. w .. " is damaged or gone") end
		local m, a = r[MOON], r["gt-asteroids"]
		if m.b.valid and a.b.valid then
			local far = m.b.position.x - m.x
			log("DEVCHECK-SPACE-STEP the Moon Buggy drove " .. math.floor(far) .. " tiles on the Moon, "
				.. math.floor(a.b.position.x - a.x) .. " in the Asteroid Belt")
			expect(far > 450, "the Moon Buggy drove only " .. far .. " tiles on the Moon")
			expect(m.b.get_inventory(defines.inventory.fuel).get_item_count("coke") > 0, "the Moon Buggy does not refuel from its trunk")
			expect(a.b.speed == 0 and a.b.surface.get_tile(a.b.position.x, a.b.position.y).name ~= "gt-asteroids-void"
				and a.b.surface.count_tiles_filtered{ name = "gt-asteroids-void", position = a.b.position, radius = 4 } > 0,
				"the Moon Buggy does not stand at the edge of the Asteroid Belt's void")
		end
		for _, g in pairs(r["gt-callisto"].ghosts) do expect(not g.valid, "the Moon Buggy left a ghost on Callisto") end
		for i, t in ipairs(TIERS) do
			local c = storage.travellers[i]
			expect(carried(c) == storage.carried, "home from " .. t[4] .. " with " .. carried(c))
			expect(near(c, storage.tiers[i].position, 25), "home from " .. t[4] .. " far from the pad")
		end
		storage.stop = true
	end },
}

script.on_init(function()
	local s, f = game.surfaces.nauvis, game.forces.player
	s.request_to_generate_chunks({ 0, 0 }, 4)
	s.force_generate_chunk_requests()
	for _, e in pairs(s.find_entities_filtered{ area = { { -90, -90 }, { 90, 90 } } }) do e.destroy() end
	local t = {}
	for x = -80, 80 do for y = -80, 80 do t[#t + 1] = { name = "grass-1", position = { x, y } } end end
	s.set_tiles(t)
	for _, r in pairs({ PAD, "launching-" .. ROCKET }) do
		expect(f.recipes[r] and not f.recipes[r].enabled, r .. " is enabled from the start")
	end
	f.technologies["tier-1-rocketry"].research_recursive()
	for _, r in pairs({ PAD, "launching-" .. ROCKET }) do
		expect(f.recipes[r] and f.recipes[r].enabled, "Tier 1 Rocketry does not unlock " .. r)
	end
	--- no space platforms (#878): no technology opens them or a place on the star map
	for name, tech in pairs(prototypes.technology) do
		for _, e in pairs(tech.enabled and tech.effects or {}) do
			expect(not e.type:find("space%-platform") and e.type ~= "unlock-space-location", name .. " has the effect " .. e.type)
		end
	end
	for name in pairs(prototypes.get_item_filtered{ { filter = "type", type = "space-platform-starter-pack" } }) do
		fail("there is a starter pack: " .. name)
	end
	storage.pads = { pad(-50, 250), pad(-35, 100) }
	storage.dry, storage.mined, storage.died, storage.early = pad(-20, 50), pad(-5, 100), pad(10, 100), pad(25, 100)
	storage.tiers = {}
	for i = 1, #TIERS do storage.tiers[i] = pad(-75 + 15 * i, 160, 65) end
	storage.cs = { traveller(s, { 20, 0 }), traveller(s, { 24, 0 }), traveller(s, { 28, 0 }) }
	storage.step, storage.since = 1, 0
end)

script.on_nth_tick(10, function(event)
	drive_buggies()
	local st = STEPS[storage.step]
	if not st or storage.stop then return end
	local ok, res = pcall(st[3])
	if not ok then
		fail(st[1] .. ": " .. tostring(res))
		storage.stop = true
	elseif res then
		log("DEVCHECK-SPACE-STEP " .. st[1] .. " (tick " .. event.tick .. ")")
		local done, err = pcall(st[4])
		if not done then fail(st[1] .. ": " .. tostring(err)) storage.stop = true end
		storage.since = event.tick
		storage.step = storage.step + 1
	elseif event.tick - storage.since > st[2] then
		local at = {}
		for i, c in pairs(storage.cs) do at[i] = c.valid and c.surface.name .. (c.cargo_pod and " in a pod" or "") or "gone" end
		fail("timeout: " .. st[1] .. " (characters: " .. table.concat(at, ", ") .. ")")
		storage.stop = true
	end
	if storage.stop then
		log("DEVCHECK-SPACE " .. ((storage.problems or 0) == 0 and "ok" or "failed") .. " (" .. storage.step - 1 .. " of " .. #STEPS
			.. " steps, tick " .. event.tick .. (storage.flight and ", a flight takes " .. math.floor(storage.flight / 60) .. " s" or "") .. ")")
	end
end)
