--------------------------------------------------------------------------------
--- FORK: THE MECHANICAL ARMOR (issue #898, asked for by Sunken; the maintainer's decision: strictly GTNH's tiers)
--- GT's mechanical armor (GT5-Unofficial common/items/armor, api/items/armor/MechArmorAugmentRegistries.java; recipes:
--- NewHorizonsCoreMod gthandler/MechanicalArmorRecipes.java) on Factorio's armor and equipment, without a script:
---   HV  Mechanical Armor: the four pieces as one armor (like the Hazmat Suit, 172), a grid of 5 x 5; the Armor Core
---       (Nano) as a battery in it; no speed and no flight.
---   EV  Mechanical Armor with Jetpack: the same grid, `provides_flight` (the engine has flight only as a property of the
---       armor, so GT's Jetpack augment is an upgrade of the armor).
---   IV  Mechanical Armor with Vectored Jetpack: GT's Vectored Jetpack augment and the grid for tier 2 augments, 5 x 7;
---       the Armor Core (Quantum); the Sprint Boosters (GT's Speed Boost augment), a movement bonus that only this grid
---       takes (GT: core tier 2). At most two as in GT, by their shape: 2 x 4 cells, a third does not fit into 5 x 7.
--- Numbers: GT's cores hold 1M and 10M EU, in the battery buffers' joules (333.3 J per EU). A Speed Boost gives up to
--- twice the speed: +100 % each. GT takes 1 EU/t for a Speed Boost and 20 EU/t for the jetpack; the engine flies for
--- nothing, so the two boosters pay the jetpack's 20 EU/t (at the machines' 2 kW per EU/t: 20 kW each), only while the
--- character moves.
--- Power: GT charges the armor in a charger; Factorio's grid needs a source in it. The stand-in is Factorio's portable
--- solar panel with GT's recipe of the 8 EU/t solar panel cover and its power (16 kW). It gives nothing where the sun
--- does not shine (The Nether, The End): there the core lasts.
--- Left out: the frames (GT's slot counts; the grid comes with the armor), the cores T3 (Living, Creative Flight) and T4
--- (Singularity, infinite energy): flight already is free and nothing in Gregtorio hurts the player, so they would only
--- be a larger battery. The Apprentice Striders are Thaumcraft's. GT's other augments (night vision, water breathing,
--- fall protection, step assist, ...) have no counterpart here or belong to the vanilla equipment that stays locked.
--- Radiation (172, #621): the armor itself does not protect, as in GT; GT's Hazmat augment does (an equipment without
--- any other function, made from the Hazmat Suit; only with the radiation setting). scripts/fork-radiation.lua looks
--- for it in the grid.
--- The void of The End and the Asteroid Belt can be flown over (its tiles are not Factorio's own out-of-map, which stops
--- a flying character too): the outer islands are reached that way. Nobody gets stuck there: the character cannot land on
--- it, and who takes the armor off over it, over water or lava dies as in Space Age and respawns. No portal and no rocket
--- can be skipped, they lead to other surfaces.
--- Parts Gregtorio lacks (named at the recipes): fine energetic alloy wire, molten redstone alloy, GraviSuite's advanced
--- jetpack, IC2's electric jetpack and alloy chestplate, gallium arsenide plates, the Alumite plates of the solar panel.
--------------------------------------------------------------------------------

local ICON = "__gregtorio-continued__/graphics/icons/"
local SUBGROUP = "subgroup-tool-recipes"
local T2 = "mechanical-armor-t2"
local GRID, GRID_T2 = "mechanical-armor-grid", "mechanical-armor-grid-t2"
local HAND = "crafting-or-assembling-recipes"

data:extend({
	{ type = "equipment-category", name = T2 },
	{ type = "equipment-grid", name = GRID, width = 5, height = 5, equipment_categories = { "armor" } },
	{ type = "equipment-grid", name = GRID_T2, width = 5, height = 7, equipment_categories = { "armor", T2 } },
})

--------------------------------------------------------------------------------
--- THE ARMORS: Space Age's armors with their sounds and resistances, without their inventory slots (GT gives none)
--------------------------------------------------------------------------------

--- the character's and the corpse's pictures of an armor for another one
local function looks_like(name, model)
	for _, set in pairs(data.raw.character.character.animations) do
		for _, a in pairs(set.armors or {}) do
			if a == model then set.armors[#set.armors + 1] = name break end
		end
	end
	local map = data.raw["character-corpse"]["character-corpse"].armor_picture_mapping
	map[name] = map[model]
end
local function armor(name, model, grid, order)
	local a = table.deepcopy(data.raw.armor[model])
	a.name, a.order, a.subgroup, a.equipment_grid = name, order, SUBGROUP, grid
	a.icon, a.icons, a.icon_size = ICON .. name .. ".png", nil, 32
	a.inventory_size_bonus, a.factoriopedia_simulation, a.hidden, a.weight = nil, nil, nil, nil
	a.localised_description = { "item-description." .. name }
	data:extend({ a })
	looks_like(name, model)
end
armor("mechanical-armor", "power-armor", GRID, "u[mechanical-armor]-a")
armor("mechanical-armor-jetpack", "mech-armor", GRID, "u[mechanical-armor]-b")
armor("mechanical-armor-vectored-jetpack", "mech-armor", GRID_T2, "u[mechanical-armor]-c")

--------------------------------------------------------------------------------
--- THE EQUIPMENT
--------------------------------------------------------------------------------

local function equipment(name, order, fields)
	local e = { name = name, categories = { "armor" }, localised_description = { "item-description." .. name },
		sprite = { filename = ICON .. name .. ".png", size = 32, scale = 2, priority = "medium" },
		shape = { width = 2, height = 2, type = "full" } }
	for k, v in pairs(fields) do e[k] = v end
	data:extend({ e, {
		type = "item", name = name, icon = ICON .. name .. ".png", icon_size = 32, subgroup = SUBGROUP,
		order = "u[mechanical-armor]-" .. order, stack_size = 16, place_as_equipment_result = name,
		localised_description = { "item-description." .. name },
	} })
end
local function core(name, order, capacity)
	equipment(name, order, { type = "battery-equipment",
		energy_source = { type = "electric", buffer_capacity = capacity, usage_priority = "tertiary" } })
end
core("armor-core-nano", "e", "333.333333MJ")
core("armor-core-quantum", "f", "3333.333333MJ")
equipment("sprint-boosters", "g", { type = "movement-bonus-equipment", categories = { T2 },
	sprite = table.deepcopy(data.raw["movement-bonus-equipment"]["exoskeleton-equipment"].sprite),
	shape = { width = 2, height = 4, type = "full" },
	energy_source = { type = "electric", usage_priority = "secondary-input" },
	energy_consumption = "20kW", movement_bonus = 1 })

--- the portable solar panel: Factorio's item and equipment
local solar = data.raw.item["solar-panel-equipment"]
solar.subgroup, solar.order = SUBGROUP, "u[mechanical-armor]-h"
data.raw["solar-panel-equipment"]["solar-panel-equipment"].power = "16kW"

for i, name in ipairs({ "basic-armor-chip", "advanced-armor-chip" }) do
	create_item{ skip_recipe = true, name = name, subgroup = SUBGROUP, order = "u[mechanical-armor]-d" .. i }
end

--------------------------------------------------------------------------------
--- THE RECIPES (GT's amounts; molten metals a tenth of the litres)
--------------------------------------------------------------------------------

local function recipe(name, category, seconds, ingredients, subgroup)
	local ing = {}
	for _, i in ipairs(ingredients) do
		ing[#ing + 1] = { type = data.raw.fluid[i[1]] and "fluid" or "item", name = i[1], amount = i[2] }
	end
	create_recipe{ recipe_name = name, category = category, energy_required = seconds, ingredients = ing,
		subgroup = subgroup or SUBGROUP, results = { { type = "item", name = name, amount = 1 } }, main_product = name }
end
--- (178's Matter Manipulators go into the same grids)
FORK_ARMOR = { equipment = equipment, recipe = recipe, T2 = T2 }

--- helmet, chestplate, leggings and boots: 20 + 32 + 28 + 16 stainless steel plates, 5 + 8 + 7 + 4 carbon plates, 2000 L
--- coolant and 20 s each
recipe("mechanical-armor", "hv-forming-press-recipes", 80 * HV_SPEED,
	{ { "stainless-steel-plate", 96 }, { "carbon-plate", 24 }, { "coolant", 800 } })
--- 64 fine energetic alloy wires -> 16 wires (as much metal), molten redstone alloy (Ender IO's redstone and silicon) ->
--- molten red alloy
recipe("armor-core-nano", "hv-assembling-machine-recipes", 10 * HV_SPEED,
	{ { "energy-crystal", 1 }, { "energetic-alloy-wire", 16 }, { "processing-unit", 1 }, { "molten-red-alloy", 144 } })
--- 2 double electrum cables -> 4 cables
recipe("basic-armor-chip", "hv-assembling-machine-recipes", 5 * HV_SPEED,
	{ { "stainless-steel-plate", 4 }, { "electrum-cable", 4 }, { "processing-unit", 1 }, { "molten-gold", 57.6 } })
--- GT's 8 EU/t solar panel (AssemblerRecipes.java:9024-9052) with the two 1 EU/t panels in it: 4 + 1 wafers, 2 x 2 LV and
--- 2 MV circuits, 2 carbon plates, 2 x 2 red alloy and 2 tin wires. Glass for the reinforced glass (EV in Gregtorio),
--- aluminium plates for the aluminium iron plates (2, one of them reinforced), a small pile of gallium arsenide x 4 for
--- its plate
recipe("solar-panel-equipment", "mv-assembling-machine-recipes", 40 * MV_SPEED,
	{ { "silicon-wafer", 5 }, { "electronic-circuit", 4 }, { "advanced-circuit", 2 }, { "glass", 2 }, { "carbon-plate", 2 },
		{ "aluminium-plate", 3 }, { "small-pile-of-gallium-arsenide", 4 }, { "red-alloy-wire", 4 }, { "tin-wire", 2 },
		{ "soldering-alloy", 10.8 } })

--- GT's Jetpack augment (4 tungstensteel plates, 2 rods, an EV circuit, the chip, GraviSuite's advanced jetpack) on the
--- armor. The advanced jetpack is written out as GT makes it (CraftingRecipeLoader.java:1901-1908: 2 carbon plates, 2
--- titanium plates, 2 double platinum wires, an EV circuit) with 2 Conductive Iron Thrusters for IC2's electric jetpack;
--- its alloy chestplate is the armor itself
recipe("mechanical-armor-jetpack", HAND, 10,
	{ { "mechanical-armor", 1 }, { "basic-armor-chip", 1 }, { "tungstensteel-plate", 4 }, { "tungstensteel-rod", 2 },
		{ "ev-circuit", 2 }, { "conductive-iron-thruster", 2 }, { "carbon-plate", 2 }, { "titanium-plate", 2 },
		{ "platinum-wire", 4 } })

recipe("armor-core-quantum", "iv-assembling-machine-recipes", 10 * IV_SPEED,
	{ { "lapotronic-energy-orb", 1 }, { "fine-hssg-wire", 64 }, { "ev-field-generator", 2 }, { "molten-vanadium-gallium", 144 } })
recipe("advanced-armor-chip", "iv-assembling-machine-recipes", 5 * IV_SPEED,
	{ { "niobium-titanium-plate", 8 }, { "iv-motor", 2 }, { "luv-circuit", 2 }, { "molten-tungsten", 115.2 } })
recipe("sprint-boosters", HAND, 10,
	{ { "advanced-armor-chip", 1 }, { "vibrant-alloy-plate", 2 }, { "dark-steel-plate", 2 }, { "iv-motor", 2 }, { "iv-circuit", 2 } })
--- (GT's recipe takes the Jetpack augment: here the armor that has it)
recipe("mechanical-armor-vectored-jetpack", "iv-assembling-machine-recipes", 15 * IV_SPEED,
	{ { "mechanical-armor-jetpack", 1 }, { "advanced-armor-chip", 1 }, { "iv-motor", 4 }, { "iv-field-generator", 1 },
		{ "hsss-rotor", 4 }, { "molten-stellite", 230.4 } })

local hv = { "mechanical-armor", "armor-core-nano", "basic-armor-chip", "solar-panel-equipment" }

--- the Hazmat augment: the suit, 4 lead plates and the chip
if FORK_RADIATION.on then
	equipment("hazmat-augment", "i", { type = "battery-equipment",
		energy_source = { type = "electric", buffer_capacity = "1J", input_flow_limit = "0W", output_flow_limit = "0W",
			usage_priority = "tertiary" } })
	recipe("hazmat-augment", HAND, 10, { { "hazmat-suit", 1 }, { "lead-plate", 4 }, { "basic-armor-chip", 1 } })
	hv[#hv + 1] = "hazmat-augment"
	FORK_RADIATION.equipment = { "hazmat-augment" }
end

--------------------------------------------------------------------------------
--- THE TECHNOLOGIES: HV, EV and IV
--------------------------------------------------------------------------------

FORK5B.tech{ name = "mechanical-armor", packs = 4, count = 150, time = 45, recipes = hv,
	prerequisites = { "hv-machines", "energetic-alloy", "mcsb" } }
--- the energy crystal is an HV item in GTNH; Gregtorio had it with the Lapotron Crystals (EV), its first use until now
fork_add_unlock("mechanical-armor", "energium-dust")
fork_add_unlock("mechanical-armor", "gt-autoclave-energy-crystal-from-energium-dust-with-molten-conductive-iron")
FORK5B.tech{ name = "mechanical-armor-jetpack", packs = 5, count = 200, time = 45, recipes = { "mechanical-armor-jetpack" },
	prerequisites = { "mechanical-armor", "ev-machines", "tungstensteel", "platinum", "titanium" } }
FORK5B.tech{ name = "mechanical-armor-quantum", packs = 6, count = 250, time = 45,
	recipes = { "armor-core-quantum", "advanced-armor-chip", "sprint-boosters", "mechanical-armor-vectored-jetpack" },
	prerequisites = { "mechanical-armor-jetpack", "iv-machines", "lapotronic-energy-orb", "vanadium-gallium",
		"space-science-pack", "hsss-parts", "hssg", "ender-io", "niobium-titanium", "extreme-entity-crushers",
		"industrial-electrolyzer", "nanoprocessors" } }

--- Factorio's button that switches the movement bonus off and on comes with the Sprint Boosters
data.raw.shortcut["toggle-equipment-movement-bonus"].technology_to_unlock = "mechanical-armor-quantum"
data.raw.shortcut["toggle-equipment-movement-bonus"].localised_name = { "fork-shortcut.toggle-sprint-boosters" }
