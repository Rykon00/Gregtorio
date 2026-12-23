--------------------------------------------------------------------------------
--- FORK SPACE (issue #880, plan #878): the rocket one builds (174) flies directly from Nauvis to another surface, with
--- the player and everything they carry, as GTNH's Galacticraft rockets do; a lander there brings them home for free. The
--- Nether, the Twilight Forest and The End keep their portals. Goods travel by Ender Chest and Ender Tank (#504), never
--- by rocket. Runtime: scripts/fork-space.lua.
---   * WORLDS: the planets of 165 a rocket reaches, with the rocket tier (174) and the Reach technology that opens each.
---     The next world is a row here, a planet in 165 and an entry in 163.
---   * ROCKETS: the rockets the pad launches, with the fuel of one launch. A rocket reaches the worlds of its tier and of
---     the lower ones; the next tier is a row here. The fuels are GTNH's (its quest book: diesel or RP-1 for T1 and T2,
---     Dense Hydrazine for T3 and T4, CN3H7O3 for T5), the amounts a tenth of the tanks (Galacticraft's
---     getFuelTankCapacity: T1 1000 L, T2 and T3 1500 L; T4 and T5 are Gregtorio's own steps).
---   * A pad prototype per rocket tier with that launch as its fixed recipe: the engine keeps a ready rocket when a silo's
---     recipe changes, so a pad with a free choice would turn a T1 rocket into a T5 one. All of them are the one item
---     Rocket Launch Pad, which places the T1 pad; the panel of scripts/fork-space.lua changes the tier and gives the
---     rocket in it back.
---   * Rocket Launch Pad (Galacticraft's): a rocket silo prototype of our own, on Nauvis only, without power as in GTNH.
---     One launch takes the rocket and its fuel (the T1 tank of 1000 L diesel in Gregtorio's tenth; 174's fuel). The
---     engine uses the rocket item up, the script puts it back into the pad: only the fuel is used (#878 decision 1).
---     GTNH (NewHorizonsCoreMod ScriptGalacticraft.java:108-117): 3 pads from 3 compressed iron, 3 advanced alloy plates
---     and 3 iron blocks, a rocket stands on 3 x 3 pads: 9 of each here (compressed iron -> the triple plate, 174's rule).
---   * Lunar Lander: a second silo without ingredients. The script places it at the landing site of every world, free and
---     not minable, so nobody is stranded, also not after dying there (spike #881, question 8).
--- Both launch passengers only: their rocket has no inventory.
--- Everything comes with Tier 1 Rocketry; nothing of it needs an ore of the Moon. Loads after 174.
--------------------------------------------------------------------------------

local WORLDS = {
	["gt-moon"] = { tier = 1, tech = "reach-the-moon" },
	["gt-mars"] = { tier = 2, tech = "reach-mars" },
	["gt-asteroids"] = { tier = 3, tech = "reach-the-asteroid-belt", daytime = 0 },   -- (daytime: the sun stands still)
	["gt-callisto"] = { tier = 3, tech = "reach-the-jovian-moons" },
	["gt-europa"] = { tier = 3, tech = "reach-the-jovian-moons" },
	["gt-ross128b"] = { tier = 3, tech = "reach-ross128" },
	["gt-venus"] = { tier = 4, tech = "reach-venus" },
	["gt-ross128ba"] = { tier = 5, tech = "reach-ross128ba" },
}
local ROCKETS = {
	{ tier = 1, item = "tier-1-rocket", fuel = "diesel", amount = 100 },
	{ tier = 2, item = "tier-2-rocket", fuel = "diesel", amount = 150 },
	{ tier = 3, item = "tier-3-rocket", fuel = "dense-hydrazine-fuel-mixture", amount = 150 },
	{ tier = 4, item = "tier-4-rocket", fuel = "dense-hydrazine-fuel-mixture", amount = 200 },
	{ tier = 5, item = "tier-5-rocket", fuel = "cn3h7o3-rocket-fuel", amount = 250 },
}

local SUBGROUP = "subgroup-fork-rockets"
local ICON = "__base__/graphics/icons/rocket-silo.png"
local PAD, LANDER, VESSEL = "rocket-launch-pad", "lunar-lander", "fork-passenger-rocket"
local LAUNCH, ASCENT = "rocket-launch-recipes", "lander-ascent-recipes"

local function item(name, amount) return { type = "item", name = name, amount = amount } end
local function fluid(name, amount) return { type = "fluid", name = name, amount = amount } end

data:extend({ { type = "recipe-category", name = LAUNCH }, { type = "recipe-category", name = ASCENT } })

--------------------------------------------------------------------------------
--- THE LAUNCHES: the rocket and its fuel; nothing comes out (the engine takes a rocket part, the script gives the rocket
--- back)
--------------------------------------------------------------------------------

local rockets = {}
for i, r in ipairs(ROCKETS) do
	local name, tech = "launching-" .. r.item, FORK_ROCKETS.rocketry[r.tier]
	create_recipe{
		name = name, category = LAUNCH, subgroup = SUBGROUP, order = "c" .. i, energy_required = 5,
		icon = data.raw.item[r.item].icon, icon_size = data.raw.item[r.item].icon_size,
		ingredients = { item(r.item, 1), fluid(r.fuel, r.amount) }, results = {},
	}
	fork_add_unlock(tech, name)
	table.insert(FORK_ROCKETS.tiers[r.tier].recipes, name)   -- (174: the fuel's technology comes before)
	--- (the launch uses the rocket now; crafting it still researches its Reach technologies)
	FORK_TRIGGER_ONLY_ITEMS[r.item] = nil
	rockets[name] = { item = r.item, tier = r.tier }
end

--- the lander's launch, for nothing
create_recipe{
	name = "lander-ascent", category = ASCENT, subgroup = SUBGROUP, order = "d", energy_required = 1, enabled = true,
	icon = ICON, icon_size = 64, ingredients = {}, results = {},
}
data.raw.recipe["lander-ascent"].hidden = true

--------------------------------------------------------------------------------
--- THE LAUNCH PAD AND THE LANDER
--------------------------------------------------------------------------------

--- the rocket without an inventory: nothing can be put into it and lost
do
	local rocket = table.deepcopy(data.raw["rocket-silo-rocket"]["rocket-silo-rocket"])
	rocket.name, rocket.inventory_size = VESSEL, 0
	rocket.localised_name = { "entity-name.rocket-silo-rocket" }
	data:extend({ rocket })
end

local function silo(name, recipe, category)
	local s = table.deepcopy(data.raw["rocket-silo"]["rocket-silo"])
	s.name = name
	s.icon, s.icons, s.icon_size = ICON, nil, 64
	s.fast_replaceable_group, s.next_upgrade = nil, nil
	s.crafting_categories = { category }
	s.fixed_recipe = recipe
	s.rocket_parts_required = 1
	s.rocket_entity = VESSEL
	s.launch_to_space_platforms = false
	s.to_be_inserted_to_rocket_inventory_size, s.logistic_trash_inventory_size = 0, 0
	s.module_slots, s.allowed_effects = 0, {}
	s.energy_source, s.energy_usage, s.active_energy_usage = { type = "void" }, "1W", "1W"
	s.localised_description = { "entity-description." .. name }
	s.factoriopedia_simulation = nil
	return s
end

local connections = {}
for _, c in pairs({ { 0, -4, "north" }, { 4, 0, "east" }, { 0, 4, "south" }, { -4, 0, "west" } }) do
	connections[#connections + 1] = { flow_direction = "input", direction = defines.direction[c[3]], position = { c[1], c[2] } }
end
local pads = {}   -- pad -> tier
for i, r in ipairs(ROCKETS) do
	local name = i == 1 and PAD or PAD .. "-tier-" .. r.tier
	local pad = silo(name, "launching-" .. r.item, LAUNCH)
	pad.minable = { mining_time = 1, result = PAD }
	pad.surface_conditions = { { property = "gt-dimension", min = 1, max = 1 } }
	pad.fluid_boxes = { { production_type = "input", volume = 10 * r.amount, filter = r.fuel, pipe_connections = connections,
		pipe_covers = pipecoverspictures() } }
	pad.fluid_boxes_off_when_no_fluid_recipe = false
	if i > 1 then
		pad.placeable_by = { item = PAD, count = 1 }
		pad.localised_description = { "entity-description." .. PAD }
		pad.hidden_in_factoriopedia = true
		pad.factoriopedia_alternative = PAD
	end
	data:extend({ pad })
	pads[name] = r.tier
end

local lander = silo(LANDER, "lander-ascent", ASCENT)
lander.minable = nil
lander.surface_conditions = nil   -- (nobody builds it: no "Buildable on" in its tooltip)
lander.flags = { "placeable-neutral", "not-blueprintable", "not-deconstructable", "not-upgradable", "not-in-made-in" }
lander.is_military_target = false
data:extend({ lander })

create_item{
	name = PAD, icon = ICON, icon_size = 64, place_result = PAD, stack_size = 1,
	subgroup = SUBGROUP, order = "b", category = "hv-assembling-machine-recipes", energy_required = 20 * HV_SPEED,
	ingredients = { item("triple-iron-plate", 9), item("advanced-alloy", 9), item("block-of-iron", 9) },
}
--- the pad comes with Tier 1 Rocketry, whose prerequisites 174 takes from its recipes' ingredients (the advanced alloy came
--- with Reinforced Glass, an EV technology: its first use is the pad now, #252)
for _, name in ipairs({ "mixed-metal-ingot", "advanced-alloy", PAD }) do
	table.insert(FORK_ROCKETS.tiers[1].recipes, name)
	fork_add_unlock(FORK_ROCKETS.rocketry[1], name)
end

--------------------------------------------------------------------------------
--- THE TIP AND THE SCRIPT'S DATA
--------------------------------------------------------------------------------

data:extend({ {
	type = "tips-and-tricks-item", name = "gregtorio-space", category = "gregtorio", order = "c[space]",
	tag = "[item=" .. ROCKETS[1].item .. "]", indent = 1, starting_status = "locked",
	trigger = { type = "research", technology = FORK_ROCKETS.rocketry[1] },
} })

for planet, w in pairs(WORLDS) do
	assert(data.raw.planet[planet] and data.raw.technology[w.tech], "FORK-SPACE: no planet or technology of " .. planet)
end
data:extend({ { type = "mod-data", name = "fork-space", data = {
	pads = pads, lander = LANDER,   -- pads: launch pad -> tier
	rockets = rockets,   -- launch recipe -> { item, tier }
	worlds = WORLDS,     -- planet -> { tier, tech, daytime }
} } })
