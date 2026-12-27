--------------------------------------------------------------------------------
--- FORK SPACE PLANETS (plan #878; issue #879: the Moon): the worlds the rockets reach (176's WORLDS), required by 165,
--- which gives them GTNH's veins. Each is a hidden planet without a space connection like gt-end; scripts/fork-space.lua
--- makes its surface at the first flight. None has trees, biters or water but Ross128b, and cliffs only it, the Moon and
--- Mars (issue #893: on the rims of their craters, with boulders and stones).
---   gt-dimension 5 Moon         grey regolith, darker maria, craters with a light rim
---                6 Mars         rust-red dust, dunes, dark basalt, a few large light-rimmed craters (with Phobos' and Deimos' veins)
---                7 Asteroid Belt  rock with holes to the void, metal-grey patches; the sun stands still (176)
---                8 Callisto     dark ground full of craters with bright ice in them
---                9 Europa       smooth ice with rust-brown cracks
---               10 Ross128b     Nauvis' terrain, dry, with water, under an orange sun
---               11 Venus        yellow-brown plains, ridges and dark solidified lava, a hazy orange light
---               12 Ross128ba    violet-grey dust and craters
---   * gravity is about the real one (Ross128b's as Nauvis'). The pressure is 100 x gravity and not the real one: flying
---     robots draw power by gravity / pressure, which stays Nauvis' value, and roboports, boilers and burner machines need
---     10 and more, so every Gregtorio machine works on every world;
---   * the day, in days of Nauvis': GTNH's where its source has one (Galacticraft's WorldProviderMoon 192000 ticks and
---     WorldProviderMars 24660, bartworks' WorldProviderRoss128b 9.9); Callisto and Venus (17 and 117 real days) take the
---     Moon's 8, Europa its real 3.5, Ross128ba (GTNH's 0.1 would flicker) 1;
---   * ambient sounds (issue #897; the music is in data-final-fixes.lua): quiet wind where there is air: Mars Fulgora's
---     without the thunder, Venus Vulcanus', as the Nether, Ross128b Nauvis'. The Moon, the Asteroid Belt, Callisto, Europa
---     and Ross128ba have no air to carry a sound: silent on purpose;
---   * solar power: bartworks' multipliers for Ross128b (138 %) and Ross128ba (190 %), else the sunlight at the distance
---     from the sun.
--------------------------------------------------------------------------------

local function noise(seed, scale)
	return "basis_noise{x = x, y = y, seed0 = map_seed, seed1 = " .. seed .. ", input_scale = 1 / " .. scale .. ", output_scale = 1}"
end
local function expression(name, text, locals)
	data:extend({ { type = "noise-expression", name = name, expression = text, local_expressions = locals } })
end
--- the distance from a crater's middle in radii: 1 is the rim (no crater where the cell's value is below `empty`); one
--- crater per cell of `grid` tiles with a radius of `small` to `small + more` cells. The largest radius with its rim, 0.3
--- cells, hardly passes the 0.25 between a middle and the border of its cell, which would cut the crater off in a straight
--- line
local function crater_voronoi(kind, seed, grid, x, y)
	return "voronoi_" .. kind .. "{x = " .. (x or "x") .. ", y = " .. (y or "y") .. ", seed0 = map_seed, seed1 = " .. seed
		.. ", grid_size = " .. grid .. ", distance_type = 'euclidean', jitter = 0.5}"
end
local function craters(name, seed, grid, empty, small, more)
	expression(name, "if(cell < " .. empty .. ", 9, spot / (" .. small .. " + " .. more .. " * cell))",
		{ cell = crater_voronoi("cell_id", seed, grid), spot = crater_voronoi("spot_noise", seed, grid) })
end

--------------------------------------------------------------------------------
--- Issue #893: cliffs on the rims of a world's craters, boulders and stones.
---   * <name>_elevation is the crater's distance in radii x 10 up to 20: Factorio puts cliffs on the contour line of
---     cliff_elevation at cliff_elevation_0 = 10, the rim, with the low side inside.
---   * <name>_cliffiness (cliffs above 0.5) leaves out: craters of less than `least` tiles in radius (a cliff takes 4 x 4
---     tiles), those within 45 tiles of the landing site, the veins (gt_near_vein) and three gaps of about 12 tiles per
---     crater, 120 degrees apart: every crater is entered on foot. (The gradient of the distance is the direction from
---     the crater's middle, <name>_ux and _uy, and that gives the middle, _cx and _cy; devcheck's `space` walks there.)
---   * boulders and stones keep off the veins and the landing site too (gt_free_ground).
--- Gregtorio's own prototypes, tinted copies of Factorio's and Space Age's: Space Age's volcanic rocks give iron, copper
--- and tungsten ore; these give stone, as Nauvis' big rock does.
--------------------------------------------------------------------------------
expression("gt_near_vein", "(gt_vein_id > 0) * (gt_d < gt_vein_r + 7)")
expression("gt_free_ground", "(distance > 32) * (1 - gt_near_vein)")
local function crater_cliffs(name, seed, grid, empty, small, more, least)
	local function spot(x, y) return grid .. " * " .. crater_voronoi("spot_noise", seed, grid, x, y) end
	expression(name .. "_radius", "if(cell < " .. empty .. ", 0, " .. grid .. " * (" .. small .. " + " .. more .. " * cell))",
		{ cell = crater_voronoi("cell_id", seed, grid) })
	expression(name .. "_distance", spot())
	expression(name .. "_ux", "(" .. spot("x + 1") .. " - " .. spot("x - 1") .. ") / 2")
	expression(name .. "_uy", "(" .. spot(nil, "y + 1") .. " - " .. spot(nil, "y - 1") .. ") / 2")
	expression(name .. "_cx", "x - " .. name .. "_ux * " .. name .. "_distance")
	expression(name .. "_cy", "y - " .. name .. "_uy * " .. name .. "_distance")
	expression(name .. "_elevation", "10 * min(2, " .. name .. ")")
	local gaps, locals = {}, { turn = "2 * pi * " .. crater_voronoi("cell_id", seed + 5, grid) }
	for k = 0, 2 do
		local angle = "turn + " .. k .. " * 2 * pi / 3"
		locals["c" .. k], locals["s" .. k] = "sin(" .. angle .. " + pi / 2)", "sin(" .. angle .. ")"
		gaps[#gaps + 1] = "(" .. name .. "_ux * c" .. k .. " + " .. name .. "_uy * s" .. k .. " > 0) * (abs(" .. name .. "_ux * s" .. k
			.. " - " .. name .. "_uy * c" .. k .. ") * " .. name .. "_distance < 6)"
	end
	expression(name .. "_gap", "max(" .. table.concat(gaps, ", ") .. ")", locals)
	expression(name .. "_cliffiness", "10 * (" .. name .. "_radius >= " .. least .. ") * (1 - " .. name .. "_gap) * (1 - gt_near_vein) * "
		.. "(pow(" .. name .. "_cx * " .. name .. "_cx + " .. name .. "_cy * " .. name .. "_cy, 0.5) > " .. name .. "_radius + 45)")
end

--- a copy of a prototype whose pictures (not the shadows) have a tint
local function tinted(from, name, tint)
	local function walk(t)
		for _, v in pairs(t) do if type(v) == "table" then walk(v) end end
		if (t.filename or t.filenames) and not t.draw_as_shadow then t.tint = tint end
	end
	local p = table.deepcopy(from)
	p.name = name
	for _, k in pairs({ "pictures", "orientations" }) do if p[k] then walk(p[k]) end end
	p.factoriopedia_simulation, p.factoriopedia_alternative = nil, nil
	return p
end

--- a tile from one of Space Age's: { key, from, tint, map colour, expression }; the highest expression wins
local function ground(world, letter, t)
	local tile = table.deepcopy(data.raw.tile[t[2]])
	tile.name = world .. "-" .. t[1]
	tile.localised_name = { "tile-name." .. tile.name }
	tile.order = "z[gt]-" .. letter
	tile.tint, tile.map_color = t[3], t[4]
	tile.autoplace = { probability_expression = t[5] }
	tile.frozen_variant, tile.thawed_variant, tile.sprite_usage_surface, tile.factoriopedia_alternative = nil, nil, nil, nil
	data:extend({ tile })
	return tile.name
end

--- a world's cliff from another one's: { from, tint }
local function cliff(world, t, map_color)
	local c = tinted(data.raw.cliff[t[1]], world .. "-cliff", t[2])
	c.deconstruction_alternative = "cliff"
	c.map_color = map_color
	data:extend({ c })
	return c.name
end
--- boulders: { key, from, tint, probability, stone }; stones and marks on the ground: { key, from, tint, probability }
local function boulder(world, map_color, t)
	local r = tinted(data.raw["simple-entity"][t[2]], world .. "-" .. t[1], t[3])
	r.localised_name = { "entity-name." .. r.name }
	r.order = "z[gt]-" .. r.name
	r.map_color = map_color
	r.minable = { mining_particle = "stone-particle", mining_time = r.minable.mining_time, results = {
		{ type = "item", name = "stone", amount_min = t[5], amount_max = 2 * t[5] } } }
	--- (of prototypes with one order the map places only the likeliest on a tile)
	r.autoplace = { order = "a[doodad]-a[rock]-" .. t[1], probability_expression = "gt_free_ground * (" .. t[4] .. ")" }
	data:extend({ r })
	return r.name
end
local function stones(world, t)
	local d = tinted(data.raw["optimized-decorative"][t[2]], world .. "-" .. t[1], t[3])
	d.order = "z[gt]-" .. d.name
	d.autoplace = { order = "a[doodad]-b[stones]-" .. t[1], probability_expression = "(1 - gt_near_vein) * (" .. t[4] .. ")" }
	data:extend({ d })
	return d.name
end

local nauvis, vulcanus = data.raw.planet.nauvis, data.raw.planet.vulcanus
--- Fulgora's wind without its thunder (issue #897)
local mars_wind = table.deepcopy(data.raw.planet.fulgora.persistent_ambient_sounds)
do
	local gusts = {}
	for _, s in ipairs(mars_wind.semi_persistent or {}) do
		if not serpent.line(s):find("thunder", 1, true) then gusts[#gusts + 1] = s end
	end
	mars_wind.semi_persistent = gusts
end
local DAY = nauvis.surface_properties["day-night-cycle"]

--- a world: name, dimension, day (in Nauvis'), solar (%), gravity, tiles (else its own map_gen_settings), render, sounds
local function world(w)
	local mgs = w.map_gen_settings
	if not mgs then
		local tiles = {}
		for i, t in ipairs(w.tiles) do
			tiles[ground(w.name, string.format("d[%02d]-%d", w.dimension, i), t)] = {}
		end
		mgs = {
			autoplace_controls = {},
			autoplace_settings = { tile = { settings = tiles }, decorative = { settings = {} }, entity = { settings = {} } },
			property_expression_names = { cliffiness = "0" },
		}
		if w.craters then
			mgs.cliff_settings = { name = cliff(w.name, w.cliff, w.rock_color), cliff_elevation_0 = 10, cliff_elevation_interval = 1000,
				cliff_smoothing = 0 }
			mgs.property_expression_names = { cliffiness = w.craters .. "_cliffiness", cliff_elevation = w.craters .. "_elevation" }
		end
		for _, t in ipairs(w.boulders or {}) do mgs.autoplace_settings.entity.settings[boulder(w.name, w.rock_color, t)] = {} end
		for _, t in ipairs(w.stones or {}) do mgs.autoplace_settings.decorative.settings[stones(w.name, t)] = {} end
	end
	data:extend({ {
		type = "planet", name = w.name, hidden = true,
		icon = nauvis.icon, icon_size = nauvis.icon_size, starmap_icon = nauvis.starmap_icon,   -- (165 sets its own)
		starmap_icon_size = nauvis.starmap_icon_size, distance = 1, orientation = 0.98 - 0.01 * (w.dimension - 5),
		map_gen_settings = mgs,
		surface_properties = { ["gt-dimension"] = w.dimension, ["day-night-cycle"] = w.day * DAY,
			["magnetic-field"] = w.magnetic or 0, ["solar-power"] = w.solar, pressure = 100 * w.gravity, gravity = w.gravity },
		surface_render_parameters = w.render or { shadow_opacity = 0.9 }, persistent_ambient_sounds = w.sounds,
	} })
end

--------------------------------------------------------------------------------
--- THE MOON (issue #879)
--------------------------------------------------------------------------------
craters("gt_moon_crater", 51, 96, 0.1, 0.07, 0.2)
crater_cliffs("gt_moon_crater", 51, 96, 0.1, 0.07, 0.2, 12)
--- what the impacts threw out lies around the craters
expression("gt_moon_ejecta", "(gt_moon_crater > 1.15) * max(0, 1.7 - gt_moon_crater)")
expression("gt_moon_lava", noise(52, 160) .. " + 0.2 * " .. noise(53, 25))
expression("gt_moon_mare", "gt_moon_lava > 0.25")
world{ name = "gt-moon", dimension = 5, day = 8, solar = 100, gravity = 1.6, tiles = {
	{ "regolith", "dust-flat", { 0.86, 0.86, 0.88 }, { 128, 128, 132 }, "1" },
	{ "mare", "dust-patchy", { 0.75, 0.75, 0.78 }, { 88, 88, 93 }, "2 * gt_moon_mare" },
	{ "crater", "dust-lumpy", { 0.68, 0.68, 0.71 }, { 72, 72, 77 }, "3 * (gt_moon_crater < 0.85)" },
	{ "crater-rim", "dust-crests", { 1, 1, 1 }, { 165, 165, 170 }, "4 * (gt_moon_crater >= 0.85) * (gt_moon_crater < 1.1)" },
	--- (issue #893: more contrast by grounds of their own; the four above keep their colours, and the explored chunks of
	--- old saves their look)
	{ "bright-rim", "snow-flat", { 0.5, 0.48, 0.46 }, { 190, 190, 196 }, "5 * (gt_moon_crater >= 0.9) * (gt_moon_crater < 1.08)" },
	{ "dark-mare", "volcanic-folds-flat", { 1, 1, 1 }, { 62, 62, 68 }, "2.5 * (gt_moon_lava > 0.45)" },
}, craters = "gt_moon_crater", cliff = { "cliff-vulcanus", { 1, 1, 1 } }, rock_color = { 196, 196, 202 }, boulders = {
	{ "huge-boulder", "huge-volcanic-rock", { 0.95, 0.96, 1 }, "0.0004 + 0.012 * gt_moon_ejecta", 24 },
	{ "boulder", "big-volcanic-rock", { 0.95, 0.96, 1 }, "0.0012 + 0.03 * gt_moon_ejecta", 10 },
}, stones = {
	{ "stones", "medium-volcanic-rock", { 0.95, 0.96, 1 }, "0.004 + 0.12 * gt_moon_ejecta" },
	{ "small-stones", "small-volcanic-rock", { 0.5, 0.5, 0.54 }, "0.012 + 0.25 * gt_moon_ejecta" },
	{ "tiny-stones", "tiny-volcanic-rock", { 0.5, 0.5, 0.54 }, "0.02 + 0.3 * gt_moon_ejecta" },
	{ "small-crater", "crater-small", { 1, 1, 1 }, "0.0025 * (gt_moon_crater > 1.2)" },
	{ "large-crater", "crater-large", { 1, 1, 1 }, "0.001 * (gt_moon_crater > 1.4)" },
} }

--------------------------------------------------------------------------------
--- MARS
--------------------------------------------------------------------------------
craters("gt_mars_crater", 61, 192, 0.5, 0.02, 0.24)
crater_cliffs("gt_mars_crater", 61, 192, 0.5, 0.02, 0.24, 12)
expression("gt_mars_ejecta", "(gt_mars_crater > 1.15) * max(0, 1.5 - gt_mars_crater)")
expression("gt_mars_lava", noise(62, 220) .. " + 0.25 * " .. noise(63, 30))
expression("gt_mars_basalt", "gt_mars_lava > 0.4")
--- dunes: ridges across a wind that turns slowly
expression("gt_mars_dune_height", noise(64, 130) .. " + 0.5 * " .. noise(65, 18))
expression("gt_mars_dune", "gt_mars_dune_height > 0.25")
world{ name = "gt-mars", dimension = 6, day = 1.03, solar = 43, gravity = 3.7, tiles = {
	{ "dust", "dust-flat", { 1, 0.48, 0.28 }, { 160, 82, 45 }, "1" },
	{ "dunes", "dust-crests", { 1, 0.62, 0.38 }, { 188, 108, 62 }, "2 * gt_mars_dune" },
	{ "basalt", "dust-patchy", { 0.6, 0.36, 0.28 }, { 104, 54, 38 }, "3 * gt_mars_basalt" },
	{ "crater", "dust-lumpy", { 0.7, 0.4, 0.28 }, { 122, 62, 38 }, "4 * (gt_mars_crater < 0.9)" },
	--- (issue #893, as on the Moon)
	{ "bright-dust", "dust-flat", { 1, 0.58, 0.36 }, { 214, 126, 76 }, "2.5 * (gt_mars_dune_height > 0.62)" },
	{ "dark-basalt", "volcanic-folds-flat", { 1, 0.7, 0.6 }, { 62, 34, 26 }, "3.5 * (gt_mars_lava > 0.58)" },
	{ "crater-rim", "dust-crests", { 1, 0.58, 0.37 }, { 214, 126, 76 }, "5 * (gt_mars_crater >= 0.9) * (gt_mars_crater < 1.08)" },
}, craters = "gt_mars_crater", cliff = { "cliff", { 0.92, 0.56, 0.42 } }, rock_color = { 92, 46, 30 }, boulders = {
	{ "huge-boulder", "huge-rock", { 0.85, 0.52, 0.4 }, "0.0004 + 0.0025 * gt_mars_basalt + 0.0012 * gt_mars_dune + 0.012 * gt_mars_ejecta", 24 },
	{ "boulder", "big-rock", { 0.85, 0.52, 0.4 }, "0.001 + 0.006 * gt_mars_basalt + 0.003 * gt_mars_dune + 0.03 * gt_mars_ejecta", 10 },
}, stones = {
	{ "stones", "medium-rock", { 0.85, 0.52, 0.4 }, "0.006 + 0.03 * gt_mars_basalt + 0.1 * gt_mars_ejecta" },
	{ "small-stones", "small-rock", { 0.85, 0.52, 0.4 }, "0.015 + 0.06 * gt_mars_basalt + 0.2 * gt_mars_ejecta" },
	{ "tiny-stones", "tiny-rock", { 0.85, 0.52, 0.4 }, "0.03 + 0.08 * gt_mars_basalt + 0.25 * gt_mars_ejecta" },
}, sounds = mars_wind }

--------------------------------------------------------------------------------
--- THE ASTEROID BELT: one rock with holes and hardly an island (nothing is built or walked on the void), so that nearly
--- every vein can be walked to from the landing site, which is rock; 165 keeps the veins on it
--------------------------------------------------------------------------------
expression("gt_asteroid_land", noise(71, 70) .. " + 0.35 * " .. noise(72, 22) .. " + max(0, 2.3 - distance / 40) > -0.55")
expression("gt_asteroid_metal", noise(73, 60) .. " + 0.3 * " .. noise(74, 12) .. " > 0.42")
do
	local void = table.deepcopy(data.raw.tile["out-of-map"])
	void.name, void.localised_name = "gt-asteroids-void", { "tile-name.gt-asteroids-void" }
	void.order = "z[gt]-d[07]-v"
	void.autoplace = { probability_expression = "3 * (1 - gt_asteroid_land)" }
	data:extend({ void })
end
world{ name = "gt-asteroids", dimension = 7, day = 1, solar = 14, gravity = 1, tiles = {
	{ "rock", "dust-lumpy", { 0.7, 0.64, 0.58 }, { 104, 96, 88 }, "1" },
	{ "metal", "dust-patchy", { 0.62, 0.66, 0.74 }, { 120, 126, 138 }, "2 * gt_asteroid_metal" },
} }
data.raw.planet["gt-asteroids"].map_gen_settings.autoplace_settings.tile.settings["gt-asteroids-void"] = {}

--------------------------------------------------------------------------------
--- CALLISTO AND EUROPA
--------------------------------------------------------------------------------
craters("gt_callisto_crater", 81, 80, 0.1, 0.06, 0.2)
craters("gt_callisto_pit", 82, 34, 0.35, 0.08, 0.16)
world{ name = "gt-callisto", dimension = 8, day = 8, solar = 4, gravity = 1.2, tiles = {
	{ "ground", "dust-flat", { 0.56, 0.5, 0.46 }, { 84, 76, 70 }, "1" },
	{ "pit", "dust-lumpy", { 0.44, 0.4, 0.38 }, { 62, 56, 53 }, "2 * (gt_callisto_pit < 0.9)" },
	{ "ice", "snow-patchy", { 0.86, 0.92, 0.98 }, { 176, 188, 200 },
		"3 * max(gt_callisto_crater < 0.55, (gt_callisto_crater >= 0.88) * (gt_callisto_crater < 1.1))" },
} }

--- cracks: where a slow noise passes zero, broad and narrow ones over each other
expression("gt_europa_crack", "max(abs(" .. noise(91, 150) .. " + 0.06 * " .. noise(92, 14) .. ") < 0.035, abs("
	.. noise(93, 60) .. ") < 0.022)")
expression("gt_europa_chaos", noise(94, 110) .. " + 0.3 * " .. noise(95, 20) .. " > 0.5")
world{ name = "gt-europa", dimension = 9, day = 3.5, solar = 4, gravity = 1.3, tiles = {
	{ "ice", "snow-flat", { 0.88, 0.95, 1 }, { 204, 218, 228 }, "1" },
	{ "rough-ice", "snow-lumpy", { 0.78, 0.86, 0.94 }, { 172, 188, 202 }, "2 * gt_europa_chaos" },
	{ "crack", "dust-patchy", { 0.72, 0.48, 0.36 }, { 134, 90, 68 }, "3 * gt_europa_crack" },
} }

--------------------------------------------------------------------------------
--- ROSS128B: Nauvis' map generation without its resources and biters, dry (red desert and sand, few trees)
--------------------------------------------------------------------------------
do
	local mgs = table.deepcopy(nauvis.map_gen_settings)
	mgs.territory_settings = nil
	mgs.autoplace_controls = { trees = { frequency = 1, size = 0.6, richness = 1 }, water = {}, nauvis_cliff = {},
		rocks = {}, starting_area_moisture = {} }
	for name in pairs(mgs.autoplace_controls) do
		if not data.raw["autoplace-control"][name] then mgs.autoplace_controls[name] = nil end
	end
	for name in pairs(mgs.autoplace_settings.entity.settings) do
		if data.raw.resource[name] then mgs.autoplace_settings.entity.settings[name] = nil end
	end
	expression("gt-ross128b-moisture", "0.6 * moisture_nauvis")
	expression("gt-ross128b-aux", "0.45 + 0.55 * aux_nauvis")
	mgs.property_expression_names = { moisture = "gt-ross128b-moisture", aux = "gt-ross128b-aux" }
	local lut = "__space-age__/graphics/lut/vulcanus-"
	world{ name = "gt-ross128b", dimension = 10, day = 9.9, solar = 138, gravity = 10, magnetic = 90, map_gen_settings = mgs,
		sounds = nauvis.persistent_ambient_sounds,
		render = { shadow_opacity = 0.7, day_night_cycle_color_lookup = { { 0, lut .. "1-day.png" }, { 0.2, lut .. "1-day.png" },
			{ 0.45, lut .. "2-night.png" }, { 0.55, lut .. "2-night.png" }, { 0.8, lut .. "1-day.png" } } } }
end

--------------------------------------------------------------------------------
--- VENUS AND ROSS128BA
--------------------------------------------------------------------------------
expression("gt_venus_flow", noise(111, 170) .. " + 0.3 * " .. noise(112, 26) .. " > 0.32")
expression("gt_venus_ridge", "abs(" .. noise(113, 80) .. " + 0.15 * " .. noise(114, 16) .. ") < 0.13")
world{ name = "gt-venus", dimension = 11, day = 8, solar = 190, gravity = 8.9, tiles = {
	{ "plain", "dust-flat", { 0.95, 0.74, 0.42 }, { 176, 134, 72 }, "1" },
	{ "ridge", "dust-crests", { 1, 0.84, 0.52 }, { 206, 164, 96 }, "2 * gt_venus_ridge" },
	{ "lava-field", "volcanic-folds-flat", { 0.8, 0.66, 0.52 }, { 78, 60, 46 }, "3 * gt_venus_flow" },
}, render = table.deepcopy(vulcanus.surface_render_parameters), sounds = vulcanus.persistent_ambient_sounds }

craters("gt_ross128ba_crater", 121, 128, 0.25, 0.05, 0.21)
expression("gt_ross128ba_dark", noise(122, 140) .. " + 0.25 * " .. noise(123, 22) .. " > 0.3")
world{ name = "gt-ross128ba", dimension = 12, day = 1, solar = 190, gravity = 2, tiles = {
	{ "dust", "dust-flat", { 0.72, 0.64, 0.8 }, { 122, 108, 138 }, "1" },
	{ "dark-dust", "dust-patchy", { 0.56, 0.48, 0.64 }, { 84, 72, 98 }, "2 * gt_ross128ba_dark" },
	{ "crater", "dust-lumpy", { 0.5, 0.44, 0.56 }, { 68, 58, 80 }, "3 * (gt_ross128ba_crater < 0.85)" },
	{ "crater-rim", "dust-crests", { 0.88, 0.8, 0.96 }, { 160, 144, 178 },
		"4 * (gt_ross128ba_crater >= 0.85) * (gt_ross128ba_crater < 1.1)" },
} }
