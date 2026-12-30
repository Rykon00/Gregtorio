
--- Fork: the ME network is the mod me-network (issue #83); this hands the ME state of older saves over to it once
local fork_handover = require("scripts.fork-me-handover")
--- Fork: molds stay in the machine's mold slot (see prototypes/150-fork-molds.lua)
local fork_molds = require("scripts.fork-molds")
--- Fork: researching the first level of `victory` wins the game (see prototypes/135-fork-endgame.lua)
local fork_victory = require("scripts.fork-victory")
--- Fork: fuel check of the endgame generators, cooled fluid of the plasma turbines (see prototypes/136-fork-power.lua)
local fork_power = require("scripts.fork-power")
--- Fork: Space Elevator modules run only next to a Space Elevator with free slots (see prototypes/162-fork-space-elevator.lua)
local fork_space_elevator = require("scripts.fork-space-elevator")
--- Fork: a Miner or Ore Drilling Plant that replaces a mine keeps its vein (issue #342, see prototypes/163-fork-electric-mine.lua)
local fork_electric_mine = require("scripts.fork-electric-mine")
--- Fork: the solar boilers make steam by day only (issue #446, see prototypes/101-fork-machines.lua)
local fork_steam_boilers = require("scripts.fork-steam-boilers")
local fork_maintenance = require("scripts.fork-maintenance")   -- issue #618
local fork_ebf_heat = require("scripts.fork-ebf-heat")   -- issue #620
require("scripts.fork-radiation")   -- issue #621
local fork_wireless = require("scripts.fork-wireless")   -- issue #622
--- Fork: the map veins get a chart tag with their name (issue #497, see prototypes/165-fork-ore-veins.lua)
local fork_ore_veins = require("scripts.fork-ore-veins")
--- Fork: the Ore Drilling Plants drink Drilling Fluid per ore mined (issue #499, see prototypes/163-fork-electric-mine.lua)
local fork_ore_drills = require("scripts.fork-ore-drills")
--- Fork: the Nether Portal sends whoever steps onto it to the Nether and back (issue #501, see prototypes/160-fork-dimension-mines.lua)
local fork_portals = require("scripts.fork-portals")
--- Fork: Ender Chests and Ender Tanks of one colour code share their contents on every surface (issue #504, see prototypes/160-fork-dimension-mines.lua)
local fork_ender = require("scripts.fork-ender")
--- Fork: the ore machines of old saves rebuilt as furnaces (issue #560, see prototypes/101-fork-machines.lua; remote only)
require("scripts.fork-ore-furnaces")
--- Fork: red and green wires for the generators, through a proxy (issue #871, see prototypes/175-fork-generator-circuit.lua)
local fork_gencircuit = require("scripts.fork-generator-circuit")
--- Fork: the Rocket Launch Pad and the Lunar Lander (issue #880, see prototypes/176-fork-space.lua)
local fork_space = require("scripts.fork-space")
--- Fork: the worlds a force has reached are in the map's list of surfaces (issue #892)
local fork_worlds = require("scripts.fork-worlds")
--- Fork: a Moon Buggy shows the chunks around it (issue #911, see prototypes/179-fork-moon-buggy.lua)
local fork_moon_buggy = require("scripts.fork-moon-buggy")
--- Fork: the short range of the Matter Manipulators (issue #920, see prototypes/178-fork-matter-manipulator.lua)
local fork_manipulator = require("scripts.fork-manipulator-range")

local function on_built(event)
  local entity = event.entity
  if entity.name == "trash-can" then
    entity.remove_unfiltered_items = true
  end
  fork_electric_mine.on_built(entity)
  fork_molds.on_built(entity)
  fork_power.on_built(entity)
  fork_space_elevator.on_built(entity)
  fork_steam_boilers.on_built(entity)
  fork_maintenance.on_built(entity)
  fork_ebf_heat.on_built(entity)
  fork_wireless.on_built(entity)
  fork_ore_drills.on_built(entity)
  fork_ender.on_built(entity, event.tags)   -- issue #546: the code of a blueprint
  fork_gencircuit.on_built(entity, event.tags)
  fork_moon_buggy.on_built(entity)
end
script.on_event({ defines.events.on_built_entity, defines.events.on_robot_built_entity }, on_built)
--- Fork: the vein of a mine about to be replaced (issue #342)
script.on_event(defines.events.on_pre_build, fork_electric_mine.on_pre_build)
--- Fork: the name of a map vein when the chunk of its centre is charted (issue #497)
script.on_event(defines.events.on_chunk_charted, fork_ore_veins.on_chunk_charted)
--- Fork: a player who steps onto a Nether Portal (issue #501)
script.on_event(defines.events.on_player_changed_position, fork_portals.on_player_changed_position)
script.on_event(defines.events.on_marked_for_upgrade, fork_electric_mine.on_marked_for_upgrade)
script.on_event(defines.events.on_cancelled_upgrade, fork_electric_mine.on_cancelled_upgrade)
script.on_event({ defines.events.on_pre_player_mined_item, defines.events.on_robot_pre_mined }, function(event)
  fork_electric_mine.on_pre_mined(event)
  fork_gencircuit.on_pre_mined(event)   -- issue #871: mining a generator's circuit connection mines the generator
end)

--- Fork: entities built by other scripts or on space platforms, and cloned ones
script.on_event({ defines.events.script_raised_built, defines.events.script_raised_revive,
  defines.events.on_space_platform_built_entity }, function(event)
  fork_electric_mine.on_built(event.entity)
  fork_molds.on_built(event.entity)
  fork_power.on_built(event.entity)
  fork_space_elevator.on_built(event.entity)
  fork_steam_boilers.on_built(event.entity)
  fork_maintenance.on_built(event.entity)
  fork_ebf_heat.on_built(event.entity)
  fork_wireless.on_built(event.entity)
  fork_ore_drills.on_built(event.entity)
  fork_ender.on_built(event.entity, event.tags)
  fork_gencircuit.on_built(event.entity, event.tags)
  fork_moon_buggy.on_built(event.entity)
end)
script.on_event(defines.events.on_entity_cloned, function(event)
  fork_electric_mine.on_built(event.destination)   -- (issue #642: the molds and the mines too)
  fork_molds.on_built(event.destination)
  fork_power.on_built(event.destination)
  fork_space_elevator.on_built(event.destination)
  fork_steam_boilers.on_built(event.destination)
  fork_maintenance.on_built(event.destination)
  fork_ebf_heat.on_built(event.destination)
  fork_wireless.on_built(event.destination)
  fork_ore_drills.on_built(event.destination)
  fork_ender.on_built(event.destination)
  fork_gencircuit.on_entity_cloned(event)
  fork_moon_buggy.on_built(event.destination)
end)
--- Fork: a Space Elevator or a module removed (any way): its surface is assigned again
script.on_event(defines.events.on_object_destroyed, function(event)
  fork_space_elevator.on_object_destroyed(event)
  fork_ore_drills.on_object_destroyed(event)   -- issue #499: an Ore Drilling Plant's hidden tank goes with it
  fork_ender.on_object_destroyed(event)   -- issue #504: an Ender Tank leaves its group
  fork_gencircuit.on_object_destroyed(event)   -- issue #871: a generator's circuit connection goes with it
end)
--- Fork: a turned or mirrored generator takes its circuit connection along (issue #871)
script.on_event({ defines.events.on_player_rotated_entity, defines.events.on_player_flipped_entity }, fork_gencircuit.on_turned)
--- Fork: the colour code panel of the Ender Chest and Ender Tank (issue #504) and the circuit panel of the generators
--- (issue #871)
script.on_event(defines.events.on_gui_opened, function(event)
  fork_ender.on_gui_opened(event)
  fork_gencircuit.on_gui_opened(event)
  fork_space.on_gui_opened(event)
end)
script.on_event(defines.events.on_gui_closed, function(event)
  fork_ender.on_gui_closed(event)
  fork_gencircuit.on_gui_closed(event)
  fork_space.on_gui_closed(event)
end)
script.on_event(defines.events.on_gui_selection_state_changed, function(event)
  fork_ender.on_gui_selection_state_changed(event)
  fork_gencircuit.on_gui_event(event)
end)
script.on_event({ defines.events.on_gui_checked_state_changed, defines.events.on_gui_elem_changed,
  defines.events.on_gui_text_changed }, fork_gencircuit.on_gui_event)
--- issue #875: the circuit panel of a generator without a window, as a window of its own (a click on the generator, the
--- window's close button)
script.on_event("fork-gencircuit-open", function(event) fork_gencircuit.on_open_input(event) end)
script.on_event(defines.events.on_gui_click, function(event)
  fork_gencircuit.on_gui_click(event)
  fork_space.on_gui_click(event)
end)
--- Fork: a launch uses the fuel, not the rocket; a pad that goes gives its rocket back; the lander of a world (#880)
script.on_event(defines.events.on_rocket_launch_ordered, fork_space.on_rocket_launch_ordered)
script.on_event({ defines.events.on_player_mined_entity, defines.events.on_robot_mined_entity, defines.events.on_entity_died },
  fork_space.on_removed)
script.on_event(defines.events.on_player_changed_surface, function(event)
  fork_space.on_player_changed_surface(event)
  fork_worlds.on_player_moved(event)
end)
script.on_event(defines.events.on_player_changed_force, fork_worlds.on_player_moved)
script.on_event(defines.events.on_player_created, fork_worlds.on_player_created)
script.on_event(defines.events.on_force_reset, fork_worlds.on_reset)
script.on_event(defines.events.on_forces_merged, fork_worlds.on_forces_merged)
script.on_event(defines.events.on_player_respawned, fork_space.on_player_respawned)
--- Fork: the short range of the Matter Manipulators, its button and key (issue #920)
script.on_event({ "fork-manipulator-range", defines.events.on_lua_shortcut }, fork_manipulator.toggle)
script.on_event({ defines.events.on_player_placed_equipment, defines.events.on_player_removed_equipment,
  defines.events.on_player_armor_inventory_changed, defines.events.on_player_driving_changed_state }, fork_manipulator.on_event)
--- Fork: the vein recipes an old save keeps for its mines (issue #879); the worlds on the map (issue #892)
script.on_event(defines.events.on_technology_effects_reset, function(event)
  fork_ore_veins.enable_kept(event.force)
  fork_worlds.on_reset(event)
end)
script.on_event(defines.events.on_entity_settings_pasted, function(event)
  fork_ender.on_entity_settings_pasted(event)
  fork_gencircuit.on_entity_settings_pasted(event)
end)
--- Fork: blueprints keep the colour code of the Ender Chest and Ender Tank (issue #546) and the circuit settings of the
--- generators (issue #871)
script.on_event(defines.events.on_player_setup_blueprint, function(event)
  fork_manipulator.on_player_setup_blueprint(event)   -- issue #920: before the others, it writes the entities anew
  fork_ender.on_player_setup_blueprint(event)
  fork_gencircuit.on_player_setup_blueprint(event)
end)
script.on_event(defines.events.on_blueprint_settings_pasted, function(event)
  fork_ender.on_blueprint_settings_pasted(event)
  fork_gencircuit.on_blueprint_settings_pasted(event)
end)

-- Raise a custom event when the cutscene ends
script.on_event(defines.events.on_cutscene_cancelled, function(event)
	local player = game.get_player(event.player_index)
	if player and player.character then
		--- (issue #604: the texts are locale; the hint to disable Nauvis' resource generation is gone: 102 takes the vanilla
		--- resources off every planet anyway, and since the map veins (#497) Gregtorio's own ores lie there)
		player.print({ "fork-hint.manual-labor" })
		--- Fork: where to find machine recipes (issue #49, prototypes/198-fork-crafting-menu.lua)
		if settings.startup["gregtorio-continued-show-machine-recipes"].value then
			player.print({ "fork-hint.machine-recipes" })
		end
		player.print({ "fork-hint.factoriopedia" })
		player.character_crafting_speed_modifier = 1.0
	end
end)




--- the red science technologies whose research gives 1000 Manual Labor (issue #604: the message names the technology by its
--- localised name)
local MOTIVATION_TECHS = {
  ["weapon-shooting-speed-1"] = true,
  ["physical-projectile-damage-1"] = true,
  ["logistic-science-pack"] = true,
  ["steel-backpack"] = true,
  ["repair-pack"] = true,
  ["stone-wall"] = true,
  ["military"] = true,
  ["iron-furnace"] = true,
  ["gun-turret"] = true,
  ["lamp"] = true,
  ["logistics"] = true,
  ["basic-backpack"] = true,
  ["small-coal-boiler"] = true,
  ["steam-alloy-smelter"] = true,
  ["steam-compressor"] = true,
  ["steam-forge-hammer"] = true,
  ["coke-oven"] = true,
  ["steel-processing"] = true,
  ["glassmaking"] = true,
  ["steam-macerator"] = true,
  ["steam-extractor"] = true,
  ["rubber"] = true,
  ["primitive-electronics"] = true,
  ["steam-turbine"] = true,
  ["wiremill"] = true,
  ["bending-machine"] = true,
}

script.on_event(defines.events.on_research_finished, function(event)
  fork_victory.on_research_finished(event)
  fork_space.on_research_finished()
  if not MOTIVATION_TECHS[event.research.name] then return end

  for _, player in pairs(event.research.force.players) do
    if player and player.valid and player.character then
      player.insert({name = "manual-labor", count = 1000})
      player.print({ "fork-hint.motivation", event.research.localised_name })
    end
  end
end)


--- Fork: re-apply tech effects after a mod update so recipes newly added to already
--- researched techs also get unlocked in existing saves.
script.on_configuration_changed(function(data)
	local changes = data.mod_changes and data.mod_changes[script.mod_name]
	if changes or data.mod_startup_settings_changed then
		for _, force in pairs(game.forces) do
			force.reset_technology_effects()
		end
	end
	--- the ME network (its graph rebuild and the migrations of old ME networks) is me-network's since issue #83
	fork_handover.on_configuration_changed()
	fork_molds.on_configuration_changed()
	fork_power.on_configuration_changed()
	fork_space_elevator.on_configuration_changed()
	fork_steam_boilers.on_configuration_changed()
	fork_maintenance.on_configuration_changed()
	fork_ebf_heat.on_configuration_changed()
	fork_wireless.on_configuration_changed()
	fork_ore_drills.on_configuration_changed()
	fork_ore_veins.on_configuration_changed()   -- issue #563: a save whose ore mode changed
	fork_gencircuit.on_configuration_changed()   -- issue #871: the circuit connections of the generators
	fork_space.on_configuration_changed()   -- issue #880: the landers
	fork_worlds.on_configuration_changed()   -- issue #892: the worlds reached before
end)

--- Fork: a new map notes its ore mode (issue #563, scripts/fork-ore-veins.lua)
script.on_init(function()
	fork_ore_veins.on_init()
end)



--- Fork: /gregtorio-remove-vanilla-ores removes the vanilla resource patches, which
--- Gregtorio does not use and which cannot be mined anymore (see 102-fork-resources.lua).
local VANILLA_RESOURCES = {
	"iron-ore", "copper-ore", "stone", "coal", "uranium-ore", "crude-oil",
	"tungsten-ore", "calcite", "scrap", "sulfuric-acid-geyser", "lithium-brine", "fluorine-vent",
}
commands.add_command("gregtorio-remove-vanilla-ores",
	{ "fork-hint.remove-vanilla-ores-help" },
	function(cmd)
		local player = cmd.player_index and game.get_player(cmd.player_index)
		if player and not player.admin then
			player.print({ "fork-hint.admins-only" })
			return
		end
		local names = {}
		for _, n in pairs(VANILLA_RESOURCES) do
			if prototypes.entity[n] then names[#names + 1] = n end
		end
		local removed = 0
		for _, surface in pairs(game.surfaces) do
			for _, e in pairs(surface.find_entities_filtered{ type = "resource", name = names }) do
				e.destroy()
				removed = removed + 1
			end
		end
		game.print({ "fork-hint.vanilla-ores-removed", removed })
	end)
