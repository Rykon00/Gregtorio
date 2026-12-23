--------------------------------------------------------------------------------
--- FORK SPACE (issue #880, plan #878, spike #881): every trip from the Moon on goes by space platform. The Tier N Rocket
--- one builds only goes up to a platform in the orbit of the surface it stands on; the platform flies on and one lands
--- from there. There is no direct flight between surfaces; the Nether, the Twilight Forest and The End keep their portals.
--- Runtime: scripts/fork-space.lua.
---   * Rocket Launch Pad (Galacticraft's): a rocket silo prototype of our own. One launch takes the Tier 1 Rocket and 100
---     diesel (Galacticraft's T1 rocket tank of 1000 L in Gregtorio's tenth; 174's fuel). The engine uses the rocket item
---     up, the script puts it back into the pad: only the fuel is used (#878 decision 2). No power, as in GTNH.
---     GTNH (NewHorizonsCoreMod ScriptGalacticraft.java:108-117): 3 pads from 3 compressed iron, 3 advanced alloy plates
---     and 3 iron blocks, a rocket stands on 3 x 3 pads: 9 of each here (compressed iron -> the triple plate, 174's rule).
---   * the first platform: the starter pack at the price of GTNH's Overworld station (ScriptGalacticraft.java:1981
---     spaceStationRecipes: 231 Tin Decoration Blocks, 6 glass panes, 4 HV circuits, an HV hull). The blocks are the
---     platform foundation: 100 lie under the hub, 131 come in it. 6 panes are 2.25 glass, rounded up to 3.
---     Deviation: GTNH's dump has no recipe of the Tin Decoration Block; here 8 stone and a compressed tin (the triple
---     plate) make 8 foundations.
---   * the thruster burns Space Age's thruster fuel and oxidizer, which come from diesel and oxygen here, not from
---     asteroids (the Fuel Loader). It cannot burn diesel and oxygen themselves: the engine gives thrust only for fluids
---     with a fuel value (tested), and Gregtorio's fluids have none on purpose (its generators burn them by recipe).
---     GTNH has no station that flies, so its recipe is a stand-in from the T1 rocket's parts: 2 engines, 4 heavy duty
---     plates and an HV pump.
---   * a platform has no pipeline to the ground: Diesel Cells and Oxygen Cells (GT's Large Steel Fluid Cell) go up in the
---     inventory or the rocket, and the Fuel Loader (GTNH's, ScriptGalacticraft.java:208) turns them into the thruster's
---     fluids, or into diesel for a pad away from home. GTNH's loader draws power, so does this one; a combustion generator burns Diesel Cells on a platform too.
---   * the Lunar Lander stands at the landing site of every planet of the platforms: the script places it, nothing removes
---     it. It takes a player with their inventory up for nothing (no freight: that needs a pad, a rocket and fuel down
---     there), so nobody is stranded (spike #881, question 8).
--- Surface properties:
---   * gt-dimension of a platform is 0 (the property's default is 1, the Overworld): machines that need ground get
---     surface_conditions of at least 1 below (a recipe's condition does not stop a recipe set by script);
---   * gt-launch-site is 1 where a platform can be in orbit (Nauvis and WORLDS below) and 0 elsewhere: no pad in the Nether, the Twilight Forest, The End or on a platform.
--- Everything comes with Tier 1 Rocketry; nothing of it needs an ore of the Moon. #323 and #529 stay for the rest: the
--- Space Age planets, their technologies, the asteroid machines and the platform tips are still deleted.
--- Loads after 174.
--------------------------------------------------------------------------------

local TECH = FORK_ROCKETS.rocketry[1]
local SUBGROUP = "subgroup-fork-rockets"
local BASE_ICONS, SA_ICONS = "__base__/graphics/icons/", "__space-age__/graphics/icons/"
local ROCKET, FUEL, FUEL_PER_LAUNCH = "tier-1-rocket", "diesel", 100
local PAD, LANDER, LOADER = "rocket-launch-pad", "lunar-lander", "fuel-loader"
local LAUNCH, ASCENT = "launching-tier-1-rocket", "lander-ascent"
local CELL = "empty-large-steel-fluid-cell"

local function item(name, amount) return { type = "item", name = name, amount = amount } end
local function fluid(name, amount) return { type = "fluid", name = name, amount = amount } end

--- the assembler recipes: with Tier 1 Rocketry, whose prerequisites 174 takes from their ingredients
local function unlocked(name) table.insert(FORK_ROCKETS.tiers[1].recipes, name); fork_add_unlock(TECH, name) end
local order = 0
local function next_order() order = order + 1; return string.format("b%03d", order) end

--------------------------------------------------------------------------------
--- SURFACE PROPERTIES
--------------------------------------------------------------------------------

data:extend({ { type = "surface-property", name = "gt-launch-site", default_value = 0, order = "z-gt-b" } })
data.raw.planet.nauvis.surface_properties["gt-launch-site"] = 1
--- the worlds of the platforms (165's planets): the technology that opens each and the way from Nauvis in km. No asteroids
--- on it: nothing here can shoot them or collects them yet (the T1 trip has no danger in GTNH either)
local WORLDS = { ["gt-moon"] = { tech = "reach-the-moon", length = 1000 } }
FORK_SPACE = { worlds = WORLDS, landers = {} }
for planet, w in pairs(WORLDS) do
	data.raw.planet[planet].surface_properties["gt-launch-site"] = 1
	data:extend({ { type = "space-connection", name = "nauvis-" .. planet, subgroup = "planet-connections", from = "nauvis",
		to = planet, order = "a", length = w.length, asteroid_spawn_definitions = {} } })
	local t = data.raw.technology[w.tech]
	t.effects = t.effects or {}
	table.insert(t.effects, 1, { type = "unlock-space-location", space_location = planet, use_icon_overlay_constant = true })
	FORK_SPACE.landers[planet] = true
end
data.raw.surface["space-platform"].surface_properties["gt-dimension"] = 0

--- the machines that mine, drill or pump the ground, and the Space Elevator's shaft
do
	local GROUND = { ["manual-mine-recipes"] = true, ["electric-mine-recipes"] = true, ["miner-recipes"] = true,
		["manual-digsite-recipes"] = true, ["drilling-rig-recipes"] = true, ["void-miner-1-recipes"] = true,
		["void-miner-2-recipes"] = true, ["void-miner-3-recipes"] = true, ["steam-water-pump-recipes"] = true }
	local function ground(e)
		e.surface_conditions = e.surface_conditions or {}
		table.insert(e.surface_conditions, { property = "gt-dimension", min = 1 })
	end
	for _, kind in pairs({ "assembling-machine", "furnace" }) do
		for _, e in pairs(data.raw[kind]) do
			for _, c in pairs(e.crafting_categories or {}) do
				if GROUND[c] then ground(e) break end
			end
		end
	end
	--- (by name, one per motor tier: 162's mod data)
	local elevators = 0
	for name in pairs(data.raw["mod-data"]["fork-space-elevator"].data.elevators) do
		for kind in pairs(defines.prototypes.entity) do
			local e = data.raw[kind] and data.raw[kind][name]
			if e then ground(e) elevators = elevators + 1 end
		end
	end
	assert(elevators > 0, "FORK-SPACE: no space elevator")
end

--------------------------------------------------------------------------------
--- THE LAUNCH PAD AND THE LANDER
--------------------------------------------------------------------------------

data:extend({ { type = "recipe-category", name = "rocket-launch-recipes" },
	{ type = "recipe-category", name = "lander-ascent-recipes" } })

local function silo(name, recipe, category)
	local s = table.deepcopy(data.raw["rocket-silo"]["rocket-silo"])
	s.name = name
	s.icon, s.icons, s.icon_size = BASE_ICONS .. "rocket-silo.png", nil, 64
	s.fast_replaceable_group, s.next_upgrade = nil, nil
	s.crafting_categories = { category }
	s.fixed_recipe = recipe
	s.rocket_parts_required = 1
	s.launch_to_space_platforms = true
	s.module_slots, s.allowed_effects = 0, {}
	s.energy_source, s.energy_usage, s.active_energy_usage = { type = "void" }, "1W", "1W"
	s.surface_conditions = { { property = "gt-launch-site", min = 1 } }
	s.localised_description = { "entity-description." .. name }
	s.factoriopedia_simulation = nil
	return s
end

local pad = silo(PAD, LAUNCH, "rocket-launch-recipes")
pad.minable = { mining_time = 1, result = PAD }
local connections = {}
for _, c in pairs({ { 0, -4, "north" }, { 4, 0, "east" }, { 0, 4, "south" }, { -4, 0, "west" } }) do
	connections[#connections + 1] = { flow_direction = "input", direction = defines.direction[c[3]], position = { c[1], c[2] } }
end
pad.fluid_boxes = { { production_type = "input", volume = 10 * FUEL_PER_LAUNCH, filter = FUEL, pipe_connections = connections,
	pipe_covers = pipecoverspictures() } }
pad.fluid_boxes_off_when_no_fluid_recipe = false

local lander = silo(LANDER, ASCENT, "lander-ascent-recipes")
lander.minable = nil
lander.flags = { "placeable-neutral", "not-blueprintable", "not-deconstructable", "not-upgradable", "not-in-made-in" }
lander.is_military_target = false
lander.lift_weight = 1   -- (no freight: an item weighs more than that)
data:extend({ pad, lander })

--- the launch: the rocket and its fuel; nothing comes out (the engine takes a rocket part, the script gives the rocket back)
create_recipe{
	name = LAUNCH, category = "rocket-launch-recipes", subgroup = SUBGROUP, order = "c", energy_required = 5,
	icon = data.raw.item[ROCKET].icon, icon_size = data.raw.item[ROCKET].icon_size,
	ingredients = { item(ROCKET, 1), fluid(FUEL, FUEL_PER_LAUNCH) }, results = {},
}
fork_add_unlock(TECH, LAUNCH)
create_recipe{
	name = ASCENT, category = "lander-ascent-recipes", subgroup = SUBGROUP, order = "d", energy_required = 1, enabled = true,
	icon = BASE_ICONS .. "rocket-silo.png", icon_size = 64, ingredients = {}, results = {},
}
data.raw.recipe[ASCENT].hidden = true
--- (the launch uses the rocket now, crafting it still researches Reach the Moon)
FORK_TRIGGER_ONLY_ITEMS[ROCKET] = nil

create_item{
	name = PAD, icon = BASE_ICONS .. "rocket-silo.png", icon_size = 64, place_result = PAD, stack_size = 1,
	subgroup = SUBGROUP, order = next_order(), category = "hv-assembling-machine-recipes", energy_required = 20 * HV_SPEED,
	ingredients = { item("triple-iron-plate", 9), item("advanced-alloy", 9), item("block-of-iron", 9) },
}
--- (the advanced alloy came with Reinforced Glass, an EV technology: its first use is the pad now, #252)
unlocked("mixed-metal-ingot")
unlocked("advanced-alloy")
unlocked(PAD)

--------------------------------------------------------------------------------
--- THE PLATFORM
--------------------------------------------------------------------------------

--- the vanilla items and entities, with GT recipes
create_recipe{
	name = "space-platform-foundation", category = "hv-assembling-machine-recipes", subgroup = SUBGROUP, order = next_order(),
	energy_required = 10 * HV_SPEED, ingredients = { item("triple-tin-plate", 1), item("stone", 8) },
	results = { item("space-platform-foundation", 8) }, main_product = "space-platform-foundation",
}
unlocked("space-platform-foundation")

local STATION_BLOCKS, HUB_BLOCKS = 231, 100
do
	local pack = data.raw["space-platform-starter-pack"]["space-platform-starter-pack"]
	assert(#pack.tiles == HUB_BLOCKS, "FORK-SPACE: the starter pack has " .. #pack.tiles .. " tiles")
	pack.initial_items = { { type = "item", name = "space-platform-foundation", amount = STATION_BLOCKS - HUB_BLOCKS,
		quality_min = "normal", quality_max = "normal" } }
	pack.subgroup, pack.order = SUBGROUP, next_order()
end
create_recipe{
	name = "space-platform-starter-pack", category = "hv-assembling-machine-recipes", subgroup = SUBGROUP, order = next_order(),
	energy_required = 60 * HV_SPEED,
	ingredients = { item("space-platform-foundation", STATION_BLOCKS), item("glass", 3), item("processing-unit", 4),
		item("hv-machine-hull", 1) },
}
unlocked("space-platform-starter-pack")

do
	data.raw.thruster["thruster"].localised_description = { "entity-description.fork-thruster" }
end
create_recipe{
	name = "thruster", category = "hv-assembling-machine-recipes", subgroup = SUBGROUP, order = next_order(),
	energy_required = 20 * HV_SPEED,
	ingredients = { item("tier-1-rocket-engine", 2), item("heavy-duty-plate-t1", 4), item("hv-pump", 1) },
}
unlocked("thruster")
for name, kind in pairs({ ["space-platform-foundation"] = "item", ["thruster"] = "item" }) do
	data.raw[kind][name].subgroup, data.raw[kind][name].order = SUBGROUP, data.raw.recipe[name].order
end

--------------------------------------------------------------------------------
--- THE FUEL LOADER
--------------------------------------------------------------------------------

data:extend({ { type = "recipe-category", name = "fuel-loader-recipes" } })
--- (GTNH: 2 compressed steel, a basic wafer, an HV pump, a Large Steel Fluid Cell, an HV motor, 2 compressed aluminium, a
--- medium steel pipe)
make_electric_machine(LOADER, "lv-canning-machine", "lv-canning-machine", { "fuel-loader-recipes" }, nil, EU8_LV, 1, 4, 0.5,
	3, 3, { fluid_port(-1, 1, "output", defines.direction.south), fluid_port(1, 1, "output", defines.direction.south) })
data.raw["assembling-machine"][LOADER].localised_description = { "entity-description." .. LOADER }
create_item{
	name = LOADER, icon = "__gregtorio-continued__/graphics/icons/lv-canning-machine.png", place_result = LOADER, stack_size = 10,
	subgroup = SUBGROUP, order = next_order(), category = "hv-assembling-machine-recipes", energy_required = 5 * HV_SPEED,
	ingredients = { item("triple-steel-plate", 2), item("silicon-wafer", 1), item("hv-pump", 1), item(CELL, 1),
		item("hv-motor", 1), item("triple-aluminium-plate", 2), item("pipe", 1) },
}
unlocked(LOADER)
--- the badge on the canning machine's icon, on the item and the machine
do
	local layers = { { icon = "__gregtorio-continued__/graphics/icons/lv-canning-machine.png", icon_size = 32 },
		{ icon = data.raw.item["diesel-cell"].icon, icon_size = 32, scale = 0.5, shift = { 8, 8 } } }
	for _, p in pairs({ data.raw.item[LOADER], data.raw["assembling-machine"][LOADER] }) do
		p.icons, p.icon, p.icon_size = table.deepcopy(layers), nil, nil
	end
end

--- the Oxygen Cell: GT's Large Steel Fluid Cell (8000 L, here 800) filled in the canning machine like the fuel cells
create_item{
	name = "oxygen-cell", category = "lv-canning-machine-recipes", energy_required = 4, order = next_order(),
	ingredients = { item(CELL, 1), fluid("oxygen", 800) },
}
unlocked("oxygen-cell")
local function unload(name, cells, fluids)
	local ingredients, results = {}, { item(CELL, #cells) }
	for i, c in ipairs(cells) do
		ingredients[i] = item(c, 1)
		results[i + 1] = fluid(fluids[i], 800)
	end
	create_recipe{ name = name, category = "fuel-loader-recipes", subgroup = SUBGROUP, order = next_order(), energy_required = 4,
		icon = data.raw.item[cells[1]].icon, icon_size = 32, ingredients = ingredients, results = results }
	fork_add_unlock(TECH, name)
end
unload("loading-rocket-fuel", { "diesel-cell", "oxygen-cell" }, { "thruster-fuel", "thruster-oxidizer" })
unload("loading-diesel", { "diesel-cell" }, { FUEL })

--------------------------------------------------------------------------------
--- THE TECHNOLOGY, THE TIP AND THE SCRIPT'S DATA
--------------------------------------------------------------------------------

table.insert(data.raw.technology[TECH].effects, { type = "unlock-space-platforms", modifier = true, hidden = true })
table.insert(data.raw.technology[TECH].effects, { type = "unlock-travel-to-space-platforms", modifier = true, hidden = true })

data:extend({ {
	type = "tips-and-tricks-item", name = "gregtorio-space", category = "gregtorio", order = "c[space]",
	tag = "[item=" .. ROCKET .. "]", indent = 1, trigger = { type = "research", technology = TECH }, starting_status = "locked",
} })

data:extend({ { type = "mod-data", name = "fork-space", data = {
	pad = PAD, lander = LANDER, rockets = { [LAUNCH] = ROCKET }, fuel = "thruster-fuel", oxidizer = "thruster-oxidizer",
	landers = FORK_SPACE.landers,   -- planet -> true
} } })
