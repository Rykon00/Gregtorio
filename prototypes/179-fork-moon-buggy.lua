--------------------------------------------------------------------------------
--- FORK: THE MOON BUGGY (issue #911, asked for by Sunken; recipe and tier GTNH's)
--- GTNH's Moon Buggy (Galacticraft's EntityBuggy; recipe: NewHorizonsCoreMod scripts/ScriptGalacticraft.java, buggyRecipes)
--- is the HV vehicle for the worlds of the rockets. Here it is a `car` of its own beside Factorio's: GTNH's top speed (0.5
--- blocks a tick) is the car's, so it has the car's engine, weight and fuel. No guns (GTNH's has none). GTNH's four
--- versions differ in the chest built in (0, 18, 36 or 54 slots): one version here, the largest.
---
--- Gregtorio's own, NOT in GTNH, for building on a world without being there (Sunken's wish, the maintainer's decision):
---   * the equipment grid: Armor Core, solar panels and a Matter Manipulator (178), whose construction robots and material
---     ride in the trunk. No Sprint Boosters: they speed up who wears them, a vehicle gets nothing from them;
---   * remote driving through the map, as Factorio's tank (`allow_remote_driving`);
---   * it shows the chunks around it, with nobody in it as well (scripts/fork-moon-buggy.lua, the maintainer's decision of
---     2026-12-29): a remotely driven car charts and generates nothing, so its driver would see and enter only what is
---     explored. NOT by `chunk_exploration_radius`, which in the game only the spidertron has: a car with it crashes the
---     client of a multiplayer game as soon as it drives into new chunks (Factorio 2.1.28, Vehicle::scanAndChart in the
---     latency state);
---   * a Logistics tab, as the tank: logistic robots of a roboport beside it fill the trunk.
--- The engine of a car takes its next fuel out of the trunk by itself (Factorio 2.0 and later), so nobody has to come for
--- it: a stack of coke lasts for almost an hour of full throttle. Boulders, trees and walls do it no harm, as the tank:
--- nobody is there to repair it. It stops at the void of the Asteroid Belt.
--- The car's surface condition (gravity) goes at the end of data-final-fixes.lua: every world meets it (issue #918).
---
--- Stand-ins: the compressed plates, meteoric iron, the seat and the frequency module as in 174 (triple plates; iron;
--- 3 rubber sheets and 5 triple steel plates; an HV sensor); the wheel's titanium (Gregtorio: EV) -> stainless steel; the
--- NASA workbench has no tier: the HV assembler, 20 s, as the rockets.
--------------------------------------------------------------------------------

local NAME = "moon-buggy"
local GRID = "moon-buggy-grid"
local WHITE = { 0.86, 0.92, 1 }
local BODY = { 0.92, 0.94, 0.96, 0.75 }   -- (the mask over the car's body, which has the player's colour on the car)
--- the car's picture with the Moon in the corner at the bottom right; `size`: how large the picture is drawn
local function with_moon(picture, picture_size, size)
	return { { icon = picture, icon_size = picture_size, tint = WHITE },
		{ icon = "__gregtorio-continued__/graphics/icons/gt-moon.png", icon_size = 64, scale = size / 64 * 0.45,
			shift = { size * 0.27, size * 0.27 } } }
end

--- its own equipment category: the Matter Manipulators MKI to MKIII go into it, the Sprint Boosters (177's T2) do not
data:extend({
	{ type = "equipment-category", name = NAME },
	{ type = "equipment-grid", name = GRID, width = 5, height = 5, equipment_categories = { "armor", NAME } },
})
for i = 1, 3 do
	for _, twin in pairs({ "", "-near" }) do
		table.insert(data.raw["roboport-equipment"]["matter-manipulator-mk" .. i .. twin].categories, NAME)
	end
end

--------------------------------------------------------------------------------
--- THE VEHICLE: Factorio's car without its gun. To tell it from the car (issue #919) its body is white in every player's
--- colour, as a lunar rover, and its icon and the technology's carry the Moon in a corner
--------------------------------------------------------------------------------

local car = data.raw.car.car
local buggy = table.deepcopy(car)
buggy.name = NAME
buggy.icon, buggy.icon_size = nil, nil
buggy.icons = with_moon(car.icon, car.icon_size or 64, 32)
buggy.minable.result = NAME
buggy.guns, buggy.turret_animation, buggy.turret_rotation_speed, buggy.turret_return_timeout = nil, nil, nil, nil
buggy.is_military_target = false
buggy.animation.layers[1].tint = WHITE
buggy.animation.layers[2].apply_runtime_tint, buggy.animation.layers[2].tint = nil, BODY
buggy.immune_to_tree_impacts, buggy.immune_to_rock_impacts, buggy.immune_to_all_impacts = true, true, true
buggy.inventory_size = 54
buggy.trash_inventory_size = 20
buggy.equipment_grid = GRID
buggy.allow_remote_driving = true
buggy.factoriopedia_simulation = nil
buggy.localised_description = { "entity-description." .. NAME }

local item = table.deepcopy(data.raw["item-with-entity-data"].car)
item.name, item.place_result = NAME, NAME
item.icon, item.icon_size = nil, nil
item.icons = table.deepcopy(buggy.icons)
item.order = (item.order or "") .. "-" .. NAME
item.factoriopedia_simulation = nil
data:extend({ buggy, item })

--------------------------------------------------------------------------------
--- THE RECIPES AND THE TECHNOLOGY (HV, behind the first rocket's parts)
--------------------------------------------------------------------------------

create_item{ skip_recipe = true, name = "buggy-wheel", subgroup = "transport", order = item.order .. "-a", stack_size = 64 }
FORK_ARMOR.recipe("buggy-wheel", "crafting-or-assembling-recipes", 2,
	{ { "triple-steel-plate", 4 }, { "rubber-sheet", 4 }, { "triple-stainless-steel-plate", 1 } }, "transport")
FORK_ARMOR.recipe(NAME, "hv-assembling-machine-recipes", 20 * HV_SPEED, {
	{ "hv-sensor", 1 }, { "rubber-sheet", 3 }, { "triple-steel-plate", 5 },   -- (the frequency module; the seat)
	{ "rocket-control-computer-t1", 1 }, { "buggy-wheel", 4 }, { "stainless-steel-rod", 4 }, { "triple-iron-plate", 5 },
	{ "stainless-steel-screw", 8 }, { "heavy-duty-plate-t1", 10 },
	{ "steel-chest", 1 } }, "transport")   -- (Gregtorio's Gold Chest: 54 slots)

FORK5B.tech{ name = NAME, packs = 4, count = 200, time = 45, recipes = { "buggy-wheel", NAME },
	prerequisites = { "tier-1-rocketry", "automobilism", "mechanical-armor" } }
local tech, auto = data.raw.technology[NAME], data.raw.technology["automobilism"]
tech.icon, tech.icon_size = nil, nil
tech.icons = with_moon(auto.icon, auto.icon_size or 256, 128)
