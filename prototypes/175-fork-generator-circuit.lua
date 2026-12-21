--------------------------------------------------------------------------------
--- Issue #871: a circuit connection for the generators. Factorio 2.1 has no circuit_connector for the prototype types
--- `burner-generator` and `generator` and no control behavior for them, so scripts/fork-generator-circuit.lua stands a
--- small proxy at a corner of every generator: a constant combinator that draws a circuit connector, takes the red and
--- green wires and sends the fuel signals. The proxy has no collision, is not deconstructable or upgradable on its own,
--- and its window opens the generator's; a blueprint carries it with its wires, and the script builds its ghost at once
--- (the hidden item is only there so that a blueprint can hold it; nothing makes or needs it).
--------------------------------------------------------------------------------

local NAME = "generator-circuit-connector"
local ICON = "__base__/graphics/icons/constant-combinator.png"

local connector = circuit_connector_definitions.create_single(universal_connector_template,
	{ variation = 26, main_offset = { 0, 0 }, shadow_offset = util.by_pixel(7, 4), show_shadow = true })
local cs = connector.sprites
local layers = {}
for _, k in ipairs({ "connector_main", "connector_shadow", "wire_pins", "wire_pins_shadow" }) do
	if cs[k] then layers[#layers + 1] = cs[k] end
end
local picture = { layers = layers }

data:extend{
	{
		type = "constant-combinator",
		name = NAME,
		icon = ICON,
		flags = { "placeable-neutral", "player-creation", "placeable-off-grid", "not-on-map", "not-rotatable", "not-deconstructable",
			"not-upgradable", "not-flammable", "not-repairable", "hide-alt-info", "not-in-kill-statistics",
			"no-automated-item-removal", "no-automated-item-insertion" },
		hidden = true,
		hidden_in_factoriopedia = true,
		--- mining it mines its generator (the script); it gives nothing itself
		minable = { mining_time = 0.5 },
		placeable_by = { item = NAME, count = 1 },
		max_health = 100,
		create_ghost_on_death = false,
		collision_mask = { layers = {} },
		collision_box = { { -0.2, -0.2 }, { 0.2, 0.2 } },
		selection_box = { { -0.3, -0.3 }, { 0.3, 0.3 } },
		selection_priority = 60,
		allow_copy_paste = true,
		sprites = { north = picture, east = picture, south = picture, west = picture },
		activity_led_light = { intensity = 0, size = 0.9 },
		activity_led_light_offsets = { { 0, 0 }, { 0, 0 }, { 0, 0 }, { 0, 0 } },
		circuit_wire_connection_points = { connector.points, connector.points, connector.points, connector.points },
		circuit_wire_max_distance = default_circuit_wire_max_distance,
	},
	{
		type = "item",
		name = NAME,
		icon = ICON,
		hidden = true,
		hidden_in_factoriopedia = true,
		subgroup = "circuit-network",
		order = "z[generator-circuit-connector]",
		place_result = NAME,
		stack_size = 50,
	},
	--- issue #875: the game's "open" control (left click by default), so a click on a generator without a window of its
	--- own (type "generator") opens the circuit panel as a window
	{
		type = "custom-input",
		name = "fork-gencircuit-open",
		key_sequence = "",
		linked_game_control = "open-gui",
		consuming = "none",
	},
	--- the tip that tells about it
	{
		type = "tips-and-tricks-item",
		name = "gregtorio-generator-circuit",
		category = "gregtorio",
		order = "c",
		starting_status = "unlocked",
	},
}
