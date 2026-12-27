--------------------------------------------------------------------------------
--- FORK FIXES
--- Closes progression gaps in upstream 0.1.9 without restructuring the upstream
--- files. Loaded at the end of data.lua (after 98-technology).
--------------------------------------------------------------------------------

local function recipe_exists(name)
	if data.raw.recipe[name] then return true end
	log("FORK-FIX: missing recipe: " .. name)
	return false
end

--- Additionally unlock a recipe with a technology
--- (issue #844: `hidden` true gives the effect UnlockRecipeModifier.hidden: it unlocks the recipe, the technology's
--- unlock list does not show it; the recycling recipes of 157)
function fork_add_unlock(tech_name, recipe_name, hidden)
	local tech = data.raw.technology[tech_name]
	if not tech then log("FORK-FIX: missing tech: " .. tech_name) return end
	if not recipe_exists(recipe_name) then return end
	tech.effects = tech.effects or {}
	for _, e in pairs(tech.effects) do
		if e.type == "unlock-recipe" and e.recipe == recipe_name then return end
	end
	table.insert(tech.effects, { type = "unlock-recipe", recipe = recipe_name, hidden = hidden or nil })
	data.raw.recipe[recipe_name].enabled = false
end

--- Unlock a recipe with every tech that unlocks a recipe consuming `product`.
--- This makes the intermediate available no later than when it is first needed.
function fork_unlock_with_consumers(recipe_name, product)
	if not recipe_exists(recipe_name) then return end
	local consumers = {}
	for name, r in pairs(data.raw.recipe) do
		for _, ing in pairs(r.ingredients or {}) do
			if ing.name == product then consumers[name] = true end
		end
	end
	local found = false
	for tname, tech in pairs(data.raw.technology) do
		for _, e in pairs(tech.effects or {}) do
			if e.type == "unlock-recipe" and consumers[e.recipe] then
				fork_add_unlock(tname, recipe_name)
				found = true
				break
			end
		end
	end
	if not found then log("FORK-FIX: no tech consumes " .. product) end
end

--- Add a crafting category to a machine
function fork_add_category(entity_type, entity_name, category)
	local e = data.raw[entity_type] and data.raw[entity_type][entity_name]
	if not e then log("FORK-FIX: missing entity: " .. entity_name) return end
	for _, c in pairs(e.crafting_categories) do if c == category then return end end
	table.insert(e.crafting_categories, category)
end



--------------------------------------------------------------------------------
--- MISSING UNLOCKS (recipe exists but no tech ever unlocks it)
--------------------------------------------------------------------------------

local missing_unlocks = {
	-- recipe                            -- product that is needed later
	{ "annealed-copper-wire",            "annealed-copper-wire" },           -- Microprocessor Mainframe, EV Polarizer
	{ "epoxy-sheet",                     "epoxy-sheet" },                    -- nanoprocessors
	{ "chloroplatinic-acid",             "chloroplatinic-acid" },            -- platinum line
	{ "large-chromium-gear",             "large-chromium-gear" },            -- HV Semifluid Generator
	{ "large-steel-boiler-controller",   "large-steel-boiler-controller" },  -- Large Steel Boiler
	{ "long-aluminium-rod",              "long-aluminium-rod" },             -- Aluminium Spring
	{ "stable-titanium-machine-casing",  "stable-titanium-machine-casing" }, -- EV Drilling Rig, Maceration Stack
	{ "titanium-dust",                   "titanium-dust" },                  -- titanium, staballoy, niobium-titanium
	{ "titanium-gear-box-casing",        "titanium-gear-box-casing" },       -- Heat Vent Block (Alloy Blast Smelter)
	{ "centrifuging-crushed-thorium",    "uranium-238-dust" },               -- staballoy, fuel rods
	{ "vibrant-alloy-wire",              "vibrant-alloy-wire" },             -- Octadic Capacitor (Ender IO)
	{ "dinitrogen-tetroxide",            "dinitrogen-tetroxide" },           -- rocket fuel
}
for _, m in pairs(missing_unlocks) do
	fork_unlock_with_consumers(m[1], m[2])
end



--------------------------------------------------------------------------------
--- MISSING RECIPES
--------------------------------------------------------------------------------

--- ZIRCONIUM: needed for zirconium carbide (Alloy Blast Smelter) but had no source.
--- By-product of the rare earth line (Rare Earth I).
create_recipe{
	recipe_name = "rare-earth-1-zirconium-electrolysis",
	category = "lv-electrolyzer-recipes",
	subgroup = "subgroup-lv-electrolyzer-recipes",
	icon = ICON_PATH .. "zirconium-dust.png",
	energy_required = 12,
	ingredients = {
		{ type = "item", name = "rare-earth-1-dust", amount = 4 },
	},
	results = {
		{ type = "item", name = "zirconium-dust", amount = 1 },
		{ type = "item", name = "yttrium-dust", amount = 1, independent_probability = 0.25 },
	},
	main_product = "zirconium-dust",
}
fork_unlock_with_consumers("rare-earth-1-zirconium-electrolysis", "zirconium-dust")

--- CRYOGENIC HELIUM: needed to cool HSS-G/HSS-E/HSS-S and niobium-titanium, had no recipe.
create_recipe{
	recipe_name = "cryogenic-helium",
	category = "mv-vacuum-freezer-recipes",
	subgroup = "subgroup-mv-vacuum-freezer-recipes",
	icon = "__gregtorio-continued__/graphics/fluids/cryogenic-helium.png",
	energy_required = 4,
	ingredients = {
		{ type = "fluid", name = "helium", amount = 100 },
	},
	results = {
		{ type = "fluid", name = "cryogenic-helium", amount = 100 },
	},
}
fork_unlock_with_consumers("cryogenic-helium", "cryogenic-helium")



--------------------------------------------------------------------------------
--- MACHINES WITHOUT A MATCHING CATEGORY
--------------------------------------------------------------------------------

--- No distillation tower could make osmium tetroxide (ev-distillation)
fork_add_category("assembling-machine", "ev-short-distillation-tower", "ev-distillation-recipes")
fork_add_category("assembling-machine", "ev-tall-distillation-tower", "ev-distillation-recipes")



--------------------------------------------------------------------------------
--- IV SCIENCE: the recipe existed but was never unlocked (progression ended at EV)
--------------------------------------------------------------------------------

fork_add_unlock("utility-science-pack", "iv-science-pack")



--------------------------------------------------------------------------------
--- CHICKEN-AND-EGG PROBLEMS
--------------------------------------------------------------------------------

--- Iridium required the IV chemical reactor, but every IV machine needs iridium (IV emitter).
--- In GregTech iridium comes from the platinum line at EV -> EV category.
if data.raw.recipe["iridium-dust"] then
	fork_set_category(data.raw.recipe["iridium-dust"], "ev-chemical-reactor-recipes")
end

--- The High Powered IC is needed for the IV energy hatch but required the IV chemical reactor,
--- which itself needs IV energy hatches -> EV category.
if data.raw.recipe["hpic-wafer"] then
	fork_set_category(data.raw.recipe["hpic-wafer"], "ev-chemical-reactor-recipes")
end



--------------------------------------------------------------------------------
--- MULTIBLOCKS WITHOUT A TECH
--------------------------------------------------------------------------------

--- The "industrial-wire-factory" tech only unlocked the material press, not the wire factory
fork_add_unlock("industrial-wire-factory", "industrial-wire-factory-controller")
fork_add_unlock("industrial-wire-factory", "wire-factory-casing")
fork_add_unlock("industrial-wire-factory", "iv-industrial-wire-factory")

--- TurboCan Pro had no tech at all
fork_add_unlock("iv-machines", "turbocan-pro-controller")
fork_add_unlock("iv-machines", "iv-turbocan-pro")



--------------------------------------------------------------------------------
--- LV SCIENCE PACK: vanilla ingredients (transport belt + inserter) replaced by LV parts,
--- in the style of the MV pack (LV components -> 4 packs). Everything is available when
--- the LV science tech is researched: LV motor and tin cable (steam-turbine), LV piston
--- (bending-machine), primitive electronic circuit (primitive-electronics).
--- Issue #350 (the maintainer's decision): 4 packs per craft, like the MV pack; with 2 a pack took 2.5 to 4.5 steel (the
--- piston's plates, rods and gear), about 20 h of primitive blast furnace steel for the 1105 packs of the LV technologies.
--------------------------------------------------------------------------------

if data.raw.recipe["lv-science-pack"] then
	local r = data.raw.recipe["lv-science-pack"]
	r.energy_required = 20
	r.ingredients = {
		{ type = "item", name = "lv-motor", amount = 1 },
		{ type = "item", name = "lv-piston", amount = 1 },
		{ type = "item", name = "electronic-circuit", amount = 1 },
		{ type = "item", name = "tin-cable", amount = 2 },
	}
	r.results = { { type = "item", name = "logistic-science-pack", amount = 4 } }
	r.main_product = "logistic-science-pack"
end



--------------------------------------------------------------------------------
--- T1 ROBOTS (issue #336): 14-mv-age-entity.lua makes their items with create_item, which gives no place_result, so a
--- roboport took none of them and the cursor could not place them. Vanilla's robot items are plain items with their
--- robot as place_result; the items keep their type, so saves need no migration.
--------------------------------------------------------------------------------

for _, name in pairs({ "t1-construction-robot", "t1-logistic-robot" }) do
	data.raw.item[name].place_result = name
end



--------------------------------------------------------------------------------
--- TRIGGER ITEMS (issue #547): an item that a technology's craft-item trigger asks for needs a use of its own after it
--- (the stone pickaxe had none once the vein recipes were gone, #505): devcheck fails for a plain item that no recipe
--- or research unit takes and that places, fuels or plants nothing, unless it is in this allow-list (item -> reason)
--------------------------------------------------------------------------------

FORK_TRIGGER_ONLY_ITEMS = {}

--------------------------------------------------------------------------------
--- THE DIAMOND CHEST AS A VANILLA CHEST (issue #894): upstream's prototype (14) has a picture and its slots and nothing
--- else, so it could not be placed over a smaller chest or take a circuit wire. It takes every field it lacks from the
--- steel chest: the fast replace group, the circuit connector, sounds, resistances, explosion, reflection. Its name,
--- picture, 64 slots and 400 health stay, and a placed one needs no migration.
--- devcheck fails for a chest that players build without a fast replace group or a circuit connection unless it is in
--- FORK_CONTAINERS_PLAIN with its reason.
--------------------------------------------------------------------------------
do
	local chest = data.raw.container["diamond-chest"]
	for key, value in pairs(data.raw.container["steel-chest"]) do
		if chest[key] == nil then chest[key] = table.deepcopy(value) end
	end
end
FORK_CONTAINERS_PLAIN = {
	["me-chest"] = "ME Network's block: it is wired by ME cable, not replaced by a chest",
	["me-network-interface"] = "ME Network's block: it is replaced by no chest (its slots belong to the network)",
}

--------------------------------------------------------------------------------
--- THE WIRE SHORTCUTS (issue #895): Factorio unlocks "Make copper wire" with Electronics, a technology Gregtorio disables,
--- so a fresh profile never got the button. Circuit Network, which unlocks the red and green wire, gives it too.
--- devcheck fails for a shortcut whose technology is missing or disabled unless it is in FORK_SHORTCUTS_LOCKED.
--------------------------------------------------------------------------------
if data.raw.shortcut["give-copper-wire"] then
	data.raw.shortcut["give-copper-wire"].technology_to_unlock = "circuit-network"
end
FORK_SHORTCUTS_LOCKED = {
	["give-artillery-targeting-remote"] = "Gregtorio has no artillery",
	["give-discharge-defense-remote"] = "Gregtorio has no military equipment",
	["give-spidertron-remote"] = "Gregtorio has no spidertron",
	["toggle-personal-roboport"] = "Gregtorio has no personal roboport",
	["toggle-equipment-movement-bonus"] = "Gregtorio has no exoskeleton yet (issue #898)",
}



--------------------------------------------------------------------------------
--- THE TORCH (issue #555): upstream's recipe torch made vanilla's electric lamp, dark until there is power. GTNH's torch
--- (a stick and coal or charcoal, from the start) gives light without power: `gt-torch`, a lamp with a void energy source
--- (Factorio 2.1's LampPrototype takes one), always on, a small warm light, 1x1, walked past like a Minecraft torch;
--- graphics drawn by tools/gen_icons.py --drawn. The recipe torch and the technology Torches (vanilla's lamp,
--- data-final-fixes.lua) stay where they were; the charcoal recipe is new. The maintainer's decisions: vanilla's
--- electric lamp stays as the Lamp with an LV assembler recipe of its own, and the small lamps of old saves (all from the
--- torch recipe) become torches (migrations/2026-10-24-issue-555-torch.json).
--------------------------------------------------------------------------------

local TORCH = "gt-torch"
local TORCH_ICON = "__gregtorio-continued__/graphics/icons/gt-torch.png"
local torch_picture = {
	filename = "__gregtorio-continued__/graphics/entity/fork/gt-torch.png",
	priority = "high", width = 64, height = 64, scale = 0.5, shift = { 0, -0.25 },
}
data:extend({
	{
		type = "lamp",
		name = TORCH,
		icon = TORCH_ICON,
		icon_size = 32,
		flags = { "placeable-neutral", "player-creation" },
		minable = { mining_time = 0.1, result = TORCH },
		max_health = 20,
		corpse = "small-remnants",
		collision_box = { { -0.15, -0.15 }, { 0.15, 0.15 } },
		--- without the player layer (and is_object): a character walks past it (me-network's WALKABLE)
		collision_mask = { layers = { item = true, meltable = true, object = true, water_tile = true, is_lower_object = true } },
		selection_box = { { -0.5, -0.5 }, { 0.5, 0.5 } },
		energy_source = { type = "void" },
		energy_usage_per_tick = "1W",
		always_on = true,
		darkness_for_all_lamps_on = 0.5,
		darkness_for_all_lamps_off = 0.3,
		light = { intensity = 0.8, size = 14, color = { 1, 0.78, 0.48 } },
		glow_size = 2,
		glow_color_intensity = 0.6,
		picture_off = torch_picture,
		picture_on = torch_picture,
	},
	{
		type = "item",
		name = TORCH,
		icon = TORCH_ICON,
		icon_size = 32,
		subgroup = "circuit-network",
		order = "a[light]-0[torch]",
		place_result = TORCH,
		stack_size = 64,
	},
})
local torch = data.raw.recipe["torch"]
torch.results = { { type = "item", name = TORCH, amount = 4 } }
torch.main_product = TORCH
local charcoal = table.deepcopy(torch)
charcoal.name = "torch-from-charcoal"
charcoal.ingredients = { { type = "item", name = "stick", amount = 1 }, { type = "item", name = "charcoal", amount = 1 } }
charcoal.order = "a[light]-0[torch]-b"
data:extend({ charcoal })
--- vanilla's electric lamp: an LV assembler recipe with the LV assembler (Automation 2); vanilla's own recipe is deleted
--- (data-final-fixes.lua, VANILLA_RECIPES_REMOVED)
create_recipe{
	name = "small-lamp-lv-assembler",
	category = "lv-assembling-machine-recipes",
	energy_required = 5 * LV_SPEED,
	subgroup = "circuit-network",
	order = "a[light]-a[small-lamp]",
	ingredients = {
		{ type = "item", name = "electronic-circuit", amount = 1 },
		{ type = "item", name = "glass", amount = 1 },
		{ type = "item", name = "steel-plate", amount = 1 },
		{ type = "item", name = "tin-cable", amount = 2 },
	},
	results = { { type = "item", name = "small-lamp", amount = 1 } },
	main_product = "small-lamp",
}
fork_add_unlock("automation-2", "small-lamp-lv-assembler")

--------------------------------------------------------------------------------
--- THE SUBSTATION (issue #820, reported by Totue on Discord): its MV recipe (13-mv-age-item.lua: stainless steel, fine
--- annealed copper wire, 4 MV emitters and 4 MV circuits) bought vanilla's 18x18 supply area and 18 tiles of wire, which
--- nine medium electric poles (18 steel) cover as well. The maintainer's decision: it powers a 64x64 area and reaches 64
--- tiles with its wires, so a grid of substations tiles without gaps; the recipe stays.
--------------------------------------------------------------------------------

local substation = data.raw["electric-pole"]["substation"]
if substation then
	substation.supply_area_distance = 32
	substation.maximum_wire_distance = 64
else
	log("FORK-FIX: missing electric pole: substation")
end

--------------------------------------------------------------------------------
--- THE BRICKED BLAST FURNACE (reported by Dion on Discord): 10-steam-age-entity.lua gives it ingredient_count = 2, and
--- the chalcopyrite dust recipes of issue #373 (155-fork-ore-chain.lua: 2 chalcopyrite dust + 2 sand, glass dust,
--- silicon dioxide, nether quartz or certus quartz dust + fuel) have three item ingredients, so the only machine of
--- their category refused them ("Cannot be crafted in this machine", no machine under "Made in"). GT New Horizons'
--- Bricked Blast Furnace has three input slots (MTEBrickedBlastFurnace.java: INPUT_SLOTS = 3).
--------------------------------------------------------------------------------

local pbf = data.raw["assembling-machine"]["primitive-blast-furnace"]
if pbf then
	pbf.ingredient_count = 3
else
	log("FORK-FIX: missing assembling machine: primitive-blast-furnace")
end

--------------------------------------------------------------------------------
--- CUTTING WITHOUT A FLUID (issue #848, reported by Dion on Discord): GT New Horizons' cutting machine always takes a
--- fluid; its recipe map turns every recipe into a water, a distilled water and a lubricant variant (and one with
--- dimensionally shifted superfluid), and the dump's 6,203 cutting recipes have none without a fluid. Upstream's recipes
--- that cut without one were strictly better than GT's variants that 158 imports next to them (issue #687), so they
--- become GT's water variant: GT's litres / 10 (Gregtorio's rule), GT's time of that variant. The bolts of 03's
--- make_bolt and of 158 do the same there. devcheck fails for a cutting machine recipe without a fluid unless it is in
--- FORK_CUTTING_NO_FLUID with its reason.
--------------------------------------------------------------------------------

--- recipe -> { water, seconds (nil: the recipe's time stays, it is GT's already) }
local CUTTING_WATER = {
	["ilc-chip"] = { 16.8 },                                   -- GT: 168 L, 1800 ticks (45 * MV_SPEED here)
	["simple-system-on-chip"] = { 16.8 },                      -- GT: 168 L, 1800 ticks
	["ultra-low-powered-integrated-circuit"] = { 33.7 },       -- GT: 337 L, 1800 ticks
	["nand-chip"] = { 15, 10 },                                -- GT: 150 L, 200 ticks
	["silicon-wafer"] = { 3.7, 40 },                           -- GT: 37 L, 800 ticks
	["plank"] = { 0.5, 20 },                                   -- GT (a log): 5 L, 400 ticks
	["iron-bolt"] = { 0.4, 11.2 },                             -- GT: 4 L, 224 ticks (not 03's make_bolt)
	["certus-quartz-bolt"] = { 0.4, 19.6 },                    -- GT: 4 L, 392 ticks
}
for name, w in pairs(CUTTING_WATER) do
	local r = recipe_exists(name) and data.raw.recipe[name]
	if r then
		table.insert(r.ingredients, { type = "fluid", name = "water", amount = w[1] })
		if w[2] then r.energy_required = w[2] end
	end
end

--- the cutting machine recipes that keep no fluid on purpose: recipe -> reason
FORK_CUTTING_NO_FLUID = {}
