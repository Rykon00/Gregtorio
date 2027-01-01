
ICON_PATH = "__gregtorio-continued__/graphics/icons/"

--- Fork: the ore mode (issue #563, startup setting): "map-veins" (plan #494, 165) or "vein-recipes" (the classic vein
--- recipes of 166, no veins on the map)
FORK_ORE_MODE = settings.startup["gregtorio-continued-ore-mode"].value
FORK_CLASSIC_ORES = FORK_ORE_MODE == "vein-recipes"

--- Fork: names (issue #230): the recipes that exist before this mod, and FORK_LOCALE.name_of
require("prototypes.fork-locale")
--- Fork: Factorio 2.1 (issue #535): the keys that changed (fork_category, fork_set_category, fork_generator_pictures, ...)
require("prototypes.fork-factorio-21")
--- Fork: issue #895: the parts whose item is not <material>-<form> (GT's Copper Wire is gt-copper-wire, copper-wire is the
--- engine's wire tool)
require("prototypes.fork-part-names")
--- Fork: load time, the index of the recipes by their results (FORK_PRODUCERS.recipes)
require("prototypes.fork-producers")

--- Fork: issue #824: the crafting machines that exist before this mod (base game, Space Age, mods loaded earlier);
--- 199 lets every machine with fluid boxes that is not in this list, so one this mod makes, be mirrored (issue #890: the
--- boilers too, for fork-rotated-graphics.lua)
FORK_FOREIGN_MACHINES = {}
for _, t in pairs({ "assembling-machine", "furnace", "boiler" }) do
	for name, _ in pairs(data.raw[t] or {}) do FORK_FOREIGN_MACHINES[t .. "/" .. name] = true end
end
--- Fork: issue #853: the recipe categories that exist before this mod; 201 leaves them out of the machine families
FORK_FOREIGN_CATEGORIES = {}
for name, _ in pairs(data.raw["recipe-category"] or {}) do FORK_FOREIGN_CATEGORIES[name] = true end

require("prototypes.03-helper-functions-module")
require("prototypes.04-item-groups-module")
require("prototypes.05-definitions-module")
require("prototypes.06-fluids-module")
require("prototypes.07-ore-processing-module")
require("prototypes.08-material-processing-module")
require("prototypes.09-steam-age-item")
require("prototypes.10-steam-age-entity")
require("prototypes.11-lv-age-item")
require("prototypes.12-lv-age-entity")
require("prototypes.13-mv-age-item")
require("prototypes.14-mv-age-entity")
require("prototypes.15-hv-age-item")
require("prototypes.16-hv-age-entity")
require("prototypes.17-ev-age-item")
require("prototypes.18-ev-age-entity")
require("prototypes.19-iv-age-item")
require("prototypes.20-iv-age-entity")
require("prototypes.21-luv-age-item")
require("prototypes.50-ae2-module")
require("prototypes.98-technology")




-- Check for bad fluid entries in recipes
for name, recipe in pairs(data.raw.recipe) do
	local function scan(t)
		if t then
			for _, v in pairs(t) do
				if v.type == "fluid" and (not v.name or not data.raw["fluid"][v.name]) then
					log("⚠️ Invalid fluid in recipe '" .. name .. "': " .. serpent.block(v))
				end
			end
		end
	end
	scan(recipe.ingredients)
	scan(recipe.results)
end


--- Fork: progression fixes (must be loaded after 98-technology)
require("prototypes.100-fork-fixes")
require("prototypes.101-fork-machines")
require("prototypes.102-fork-resources")
require("prototypes.103-fork-qol-techs")
require("prototypes.110-fork-luv")
--- the ME network is the mod me-network (issue #83): its recipes and technologies on Gregtorio's tiers
require("prototypes.120-fork-me-network-compat")
require("prototypes.125-fork-luv-endgame")
require("prototypes.126-fork-zpm")
require("prototypes.127-fork-uv")
require("prototypes.128-fork-uhv")
require("prototypes.129-fork-water-purification")
require("prototypes.131-fork-uev")
require("prototypes.132-fork-uiv")
require("prototypes.133-fork-umv")
require("prototypes.134-fork-uxv")
require("prototypes.135-fork-endgame")
require("prototypes.136-fork-power")
require("prototypes.137-fork-endgame-materials")
require("prototypes.139-fork-endgame-multiblocks")
require("prototypes.140-fork-godforge")
require("prototypes.141-fork-max")
require("prototypes.138-fork-research-balance")
--- issue #97: the steam, nuclear and storage multiblocks (before the unlock table and the Fluids tab)
require("prototypes.145-fork-power-multiblocks")
--- issue #98: GT's routes for the leftovers of the recipe audit (before 142, which unlocks them, and 143)
require("prototypes.147-fork-gt-routes")
--- issue #96: GTNH's platinum line (bartworks) instead of the GTCEu line of 19 (before 142, which unlocks it)
require("prototypes.146-fork-platinum-line")
--- issues #283-#287: the dimension mines and their technologies (decision of #154), before 142 and 155, which unlock
--- recipes after the technology of their input
require("prototypes.160-fork-dimension-mines")
--- issue #301: the Space Elevator (part 1 of #292's decision), before 142
require("prototypes.162-fork-space-elevator")
--- issue #335: the Ore Drilling Plants and an electric twin of every vein recipe of the Manual Mine (after the veins
--- of 160, before 142 and 155)
require("prototypes.163-fork-electric-mine")
--- issue #91: every Gregtorio recipe gets a technology (after every file that makes recipes and technologies)
require("prototypes.142-fork-recipe-unlocks")
--- issue #91: casts of every form, melts of every ingot, the missing melts (before the molds and the Fluids tab)
require("prototypes.143-fork-casting")
--- issue #91: GregTech's producers and uses of the fluids nothing made or used
require("prototypes.144-fork-dead-fluids")
--- issue #126: GTNH's machine recipes for items the crafting table made, and the allow-list of table-only recipes (before the molds)
require("prototypes.148-fork-gtnh-table-items")
--- issue #127: the unit counts of the technologies with red and green packs only
require("prototypes.149-fork-early-research")
--- issue #152: the Fluid Extractor, the extractor recipes with a fluid result move to it (after every extractor recipe, before the molds)
require("prototypes.151-fork-fluid-extractor")
--- issue #153: air from the compressor, the Air Collectors gone (after 142; before the molds)
require("prototypes.153-fork-compressor-air")
--- issue #165: one Extreme Industrial Greenhouse instead of a greenhouse per tier (after the last tier, before the molds)
require("prototypes.154-fork-greenhouse")
--- issue #185: GTNH's ore chain, phase O1 (purified, centrifuged, impure and pure forms; after every ore, before the molds)
require("prototypes.155-fork-ore-chain")
--- issues #222 and #223: GT's parts of the new ingots and GT's nugget recipes (after 155, before the molds)
require("prototypes.158-fork-gt-parts")
--- issue #262: the monazite rare earth line (lanthanides), after 158 and before 156
require("prototypes.159-fork-lanthanides")
--- issues #355 to #367: GTNH's chemical lines Gregtorio lacked (GT++'s rocket fuels, ...), after 159 and before 161
require("prototypes.164-fork-chemistry")
--- issue #287: the unlock rules of the dimension mines (160), after 159 and before 156
require("prototypes.161-fork-dimension-unlocks")
--- plan #494: GTNH's ore veins on the map (issue #496: the data of GT's ore mixes and the rule for their raw ores), after 161
require("prototypes.165-fork-ore-veins")
--- issue #563: the classic vein recipes, generated from 165's veins, unlocked by the ore chains of 155 and 161 (after 165)
require("prototypes.166-fork-classic-veins")
--- issue #625: the tier goals as tips (their technologies exist by now)
require("prototypes.167-fork-tips")
--- issue #164: the circuit variant recipes show the icon of their GTNH item (156)
require("prototypes.156-fork-circuit-icons")
--- issue #644: GT's single-block naquadah reactors and plasma generators (after the parts and plasmas, before 157)
require("prototypes.169-fork-single-generators")
--- issue #613: the Tinkers-like smeltery, casting table and tool station (after the parts, before 157)
require("prototypes.170-fork-smeltery")
--- issue #618: the maintenance kits and duct tape (setting gregtorio-continued-maintenance; their slots: data-final-fixes)
require("prototypes.171-fork-maintenance")
--- issue #621: the Hazmat Suit (setting gregtorio-continued-radiation; the radioactive items: data-final-fixes)
require("prototypes.172-fork-radiation")
--- issue #622: the wireless energy and dynamo hatches (GT New Horizons' wireless EU, UHV to UXV)
require("prototypes.173-fork-wireless")
--- issue #615: the rockets T1 to T5 and the Reach technologies as their craft-item triggers (after the parts and 161)
require("prototypes.174-fork-rockets")
--- issue #871: the circuit connection of the generators (a proxy for scripts/fork-generator-circuit.lua)
require("prototypes.175-fork-generator-circuit")
--- issue #880: the Rocket Launch Pad and the Lunar Lander (after 174's rockets)
require("prototypes.176-fork-space")
--- issue #898: GT's mechanical armor with jetpack and sprint boosters (after 172's Hazmat Suit and 142)
require("prototypes.177-fork-mechanical-armor")
--- issue #910: GTNH's Matter Manipulators as the personal roboports of the mechanical armor (after 177, whose grids and
--- helpers they use)
require("prototypes.178-fork-matter-manipulator")
require("prototypes.179-fork-moon-buggy")
--- issue #190: GTNH's material recycling (macerator, arc furnace, fluid extractor), after every file that makes recipes
require("prototypes.157-fork-recycling")
--- issue #689: GT New Horizons' tiers, times, item amounts and chances from the recipe dump (after every file that makes
--- recipes, before the molds, the fluid steps and the finalize)
require("prototypes.168-fork-gtnh-numbers")
require("prototypes.150-fork-molds")
require("prototypes.190-fork-manual-labor")
--- issue #137: fire animations of the stone furnace, the iron furnace and the small coal boiler (after their entities)
require("prototypes.191-fork-burner-fire")

---FLUID VOIDING WITH FLUID TRASHCAN
--- Fork (issue #928): after every file that makes or removes a fluid, so the fork's fluids have their recipe too, and before
--- 196 (hides some of the recipes) and 197 to 199 (go over every recipe). A fluid made from 196 on would have none: devcheck
--- fails for it. Global so tools/devcheck can dump the list.
FORK_FLUIDS_NOT_VOIDED = {
	["fluid-unknown"] = true,
	["parameter-0"] = true,
	["parameter-1"] = true,
	["parameter-2"] = true,
	["parameter-3"] = true,
	["parameter-4"] = true,
	["parameter-5"] = true,
	["parameter-6"] = true,
	["parameter-7"] = true,
	["parameter-8"] = true,
	["parameter-9"] = true
}
for _, fluid in pairs(data.raw["fluid"]) do
	-- fluids can have disable_voiding set to true to prevent a voiding recipe from being made
	if not fluid.disable_voiding and not FORK_FLUIDS_NOT_VOIDED[fluid.name] then
		create_recipe{
			icon = "__gregtorio-continued__/graphics/fluids/black-fluid.png",
			category = "fluid-voiding-recipes",
			name = "void-" .. fluid.name,
			ingredients = {{type = "fluid", name = fluid.name, amount = 100}},
			results = {},
			order = "a[fluid-voiding]-[" .. fluid.name .. "]",
			hide_from_player_crafting = true,
			enabled = true
		}
		local recipe = data.raw.recipe["void-" .. fluid.name]
		recipe.hidden_in_factoriopedia = true   -- (issue #928: create_recipe does not take it)
		--- Fork (issue #230): a recipe without results has no product to take its name from
		recipe.localised_name = { "recipe-name.fork-void", FORK_LOCALE.name_of("fluid", fluid.name) }
	end
end

--- subgroups of the Fluids tab (after every file that creates fluids)
require("prototypes.196-fork-subgroups")
--- issue #117: fluid amounts of every recipe on the grid of 2^-24 (after every file that makes or changes a recipe)
require("prototypes.197-fork-fluid-steps")
require("prototypes.198-fork-crafting-menu")
require("prototypes.199-fork-finalize")
--- issue #118 and #145: the material parts in rows by form, the materials by the technology of their ingot (after the final recipes
--- and unlocks of 199)
require("prototypes.200-fork-material-parts")
--- issue #853: the machine families of the ME pattern tooltip (after every file that makes a machine)
require("prototypes.201-fork-machine-families")
