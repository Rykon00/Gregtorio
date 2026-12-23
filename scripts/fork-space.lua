--------------------------------------------------------------------------------
--- FORK SPACE (issue #880, plan #878; prototypes/176-fork-space.lua): the Rocket Launch Pad, the platforms' way down and
--- the Lunar Lander's way up.
---   * The rocket is kept: the engine uses the rocket item up when the pad readies it, so the script puts one back when a
---     launch is ordered (into the pad, else on the ground beside it) and gives it back with a pad that is mined or
---     destroyed while its rocket stands ready.
---   * A player goes up with their inventory (Factorio's own window refuses anything but armour and guns): the panel beside
---     the pad's and the lander's window lists the platforms in this orbit. Beside the hub's window, one lands on the
---     planet below with the inventory, or puts the inventory into the hub (on a platform the hub's items build).
---   * The lander: one per force beside the spawn of every planet of the mod data (`landers`), made with the planet's
---     surface, and again whenever a player arrives and it is gone. It carries players up for nothing. A player who dies
---     there respawns there (the engine's rule), so the lander is their way back.
---   * Nobody is stranded: when no platform in the lander's orbit can fly (none there, or none with fuel), the lander
---     brings the player home to Nauvis without their items, which stay in containers beside it: a way back, no
---     direct flight for freight.
--- Event driven, no tick handler. State: storage.fork_space = { landers = { surface index -> { force index -> entity } },
--- open = { player index -> entity } }.
--- remote.call("fork-space", ...) is for devcheck (headless runs have no players): board(pad, platform, character),
--- platforms(entity), lander(surface, force), home(character, lander),
--- home_offered(lander), give_back(pad, inventory), press(player_index, entity, action, platform_index): a button, for a test with
--- a player.
--------------------------------------------------------------------------------

local M = {}
local PANEL, REACH = "fork-space-panel", 20
local HOME = "nauvis"

local cache
local function md()
	if not cache then
		local d = prototypes.mod_data["fork-space"]
		cache = d and d.data or { rockets = {}, landers = {} }
	end
	return cache
end

local function state()
	storage.fork_space = storage.fork_space or {}
	local st = storage.fork_space
	st.landers = st.landers or {}
	st.open = st.open or {}
	return st
end

--------------------------------------------------------------------------------
--- THE ROCKET IS KEPT
--------------------------------------------------------------------------------

--- the rocket item of a silo's recipe and its quality; nil for a silo that takes none (the lander)
local function rocket_of(silo)
	local recipe, quality = silo.get_recipe()
	return recipe and md().rockets[recipe.name], quality and quality.name or "normal"
end

function M.on_rocket_launch_ordered(event)
	local silo = event.rocket_silo
	if not (silo and silo.valid) then return end
	local name, quality = rocket_of(silo)
	if not name then return end
	local stack = { name = name, count = 1, quality = quality }
	if silo.insert(stack) == 0 then
		silo.surface.spill_item_stack{ position = silo.position, stack = stack, force = silo.force, allow_belts = false }
	end
end

--- the rockets a pad has used up and not launched: the one that stands (or is being readied) and one crafted ahead
local function held(silo)
	local s = defines.rocket_silo_status
	local ready = { [s.create_rocket] = true, [s.lights_blinking_open] = true, [s.doors_opening] = true, [s.doors_opened] = true,
		[s.rocket_rising] = true, [s.arms_advance] = true, [s.rocket_ready] = true }
	return (ready[silo.rocket_silo_status] and 1 or 0) + silo.rocket_parts
end

--- a pad mined (event.buffer) or destroyed (event.loot): its rockets come with it
function M.on_removed(event)
	local e = event.entity
	if not (e and e.valid and e.name == md().pad) then return end
	local name, quality = rocket_of(e)
	local n = name and held(e) or 0
	if n == 0 then return end
	local stack = { name = name, count = n, quality = quality }
	local to = event.buffer or event.loot
	local put = to and to.valid and to.insert(stack) or 0
	if put < n then
		stack.count = n - put
		e.surface.spill_item_stack{ position = e.position, stack = stack, force = e.force, allow_belts = false }
	end
end

--------------------------------------------------------------------------------
--- PLATFORMS
--------------------------------------------------------------------------------

--- the force's platforms with a hub in the orbit of the entity's planet
local function platforms_at(surface, force)
	local out, planet = {}, surface.planet and surface.planet.name
	for _, p in pairs(planet and force.platforms or {}) do
		if p.valid and p.hub and p.hub.valid and p.space_location and p.space_location.name == planet then out[#out + 1] = p end
	end
	return out
end

--- a platform with a thruster that has fuel and oxidizer left
local function can_fly(platform)
	for _, t in pairs(platform.surface.find_entities_filtered{ type = "thruster" }) do
		if t.get_fluid_count(md().fuel) > 0 and t.get_fluid_count(md().oxidizer) > 0 then return true end
	end
	return false
end

--- send a character with everything it carries up from a pad or the lander; true, or false and the reason's locale key
function M.board(silo, platform, character)
	if not (platform and platform.valid and platform.hub and platform.hub.valid and platform.space_location
		and silo.surface.planet and platform.space_location.name == silo.surface.planet.name) then
		return false, "platform-gone"
	end
	if silo.rocket_silo_status ~= defines.rocket_silo_status.rocket_ready then
		return false, silo.name == md().pad and "no-rocket" or "lander-not-ready"
	end
	if not (character and character.valid) then return false, "no-character" end
	local ok = silo.launch_rocket({ type = defines.cargo_destination.station, station = platform.hub }, character)
	return ok, ok and nil or "no-launch"
end

--------------------------------------------------------------------------------
--- THE LANDER
--------------------------------------------------------------------------------

--- the force's lander on a planet of the platforms, made when it is missing
function M.lander(surface, force)
	if not (surface and surface.valid and surface.planet and md().landers[surface.planet.name]) then return end
	local st = state()
	local here = st.landers[surface.index] or {}
	st.landers[surface.index] = here
	local e = here[force.index]
	if e and e.valid then return e end
	local spawn = force.get_spawn_position(surface)
	local near = { x = spawn.x + 14, y = spawn.y }
	surface.request_to_generate_chunks(near, 1)
	surface.force_generate_chunk_requests()
	local pos = surface.find_non_colliding_position(md().lander, near, 200, 1, true) or near
	e = surface.create_entity{ name = md().lander, position = pos, force = force, raise_built = true }
	if e then
		e.destructible = false
		here[force.index] = e
	end
	return e
end

local function player_forces()
	local out = {}
	for _, f in pairs(game.forces) do
		if #f.players > 0 or table_size(f.platforms) > 0 then out[#out + 1] = f end
	end
	return out
end

--- the surface is made when the first platform arrives in its orbit
function M.on_surface_created(event)
	local s = game.surfaces[event.surface_index]
	if not (s and s.planet and md().landers[s.planet.name]) then return end
	for _, f in pairs(player_forces()) do M.lander(s, f) end
end

function M.on_player_changed_surface(event)
	local player = game.get_player(event.player_index)
	if player and player.physical_surface then M.lander(player.physical_surface, player.force) end
end

--- a character home to Nauvis, its items in containers beside the lander (armour and guns stay on)
function M.home(character, lander, player)
	local surface = lander.surface
	local box
	local function store(stack)
		for _ = 1, 100 do
			if not box then
				local pos = surface.find_non_colliding_position("cargo-pod-container", lander.position, 64, 1)
				box = pos and surface.create_entity{ name = "cargo-pod-container", position = pos, force = lander.force }
				if not box then return false end
			end
			local inv = box.get_inventory(defines.inventory.chest) or box.get_inventory(1)
			local slot = inv and inv.find_empty_stack(stack.name)
			if slot then return slot.transfer_stack(stack) end
			box = nil
		end
		return false
	end
	for _, id in pairs({ defines.inventory.character_main, defines.inventory.character_trash }) do
		local inv = character.get_inventory(id)
		for i = 1, inv and #inv or 0 do
			if inv[i].valid_for_read then store(inv[i]) end
		end
	end
	local home = game.surfaces[HOME]
	local spawn = lander.force.get_spawn_position(home)
	home.request_to_generate_chunks(spawn, 1)
	home.force_generate_chunk_requests()
	local pos = home.find_non_colliding_position("character", spawn, 64, 0.5) or spawn
	if player then player.teleport(pos, home) else character.teleport(pos, home) end
	return true
end

--- whether the lander offers the way home: no platform in its orbit can fly
local function home_offered(lander)
	for _, p in pairs(platforms_at(lander.surface, lander.force)) do if can_fly(p) then return false end end
	return true
end

--------------------------------------------------------------------------------
--- THE PANELS
--------------------------------------------------------------------------------

local function button(parent, action, caption, tooltip, tags)
	tags = tags or {}
	tags.fork_space = action
	local b = parent.add{ type = "button", caption = caption, tooltip = tooltip, tags = tags }
	b.style.horizontally_stretchable = true
	return b
end

local function fill(player, frame, e)
	frame.clear()
	if e.type == "space-platform-hub" then
		local p = e.surface.platform
		local at = p and p.space_location
		if at and (at.name == HOME or md().landers[at.name]) then
			button(frame, "land", { "fork-space.land", at.localised_name or { "space-location-name." .. at.name } },
				{ "fork-space.land-tooltip" })
		end
		button(frame, "unload", { "fork-space.unload" }, { "fork-space.unload-tooltip" })
		return
	end
	local list = platforms_at(e.surface, e.force)
	if #list == 0 then
		frame.add{ type = "label", caption = { "fork-space.no-platform" } }.style.single_line = false
	end
	for _, p in pairs(list) do
		button(frame, "board", { "fork-space.board", p.name }, { "fork-space.board-tooltip" }, { platform = p.index })
	end
	if e.name == md().lander and home_offered(e) then
		button(frame, "home", { "fork-space.home" }, { "fork-space.home-tooltip" })
	end
end

function M.on_gui_opened(event)
	local e = event.entity
	if not (e and e.valid) then return end
	local hub = e.type == "space-platform-hub"
	if not (hub or e.name == md().pad or e.name == md().lander) then return end
	local player = game.get_player(event.player_index)
	if player.gui.relative[PANEL] then player.gui.relative[PANEL].destroy() end
	local frame = player.gui.relative.add{ type = "frame", name = PANEL, direction = "vertical", caption = { "fork-space.title" },
		anchor = { gui = hub and defines.relative_gui_type.space_platform_hub_gui or defines.relative_gui_type.rocket_silo_gui,
			position = defines.relative_gui_position.right } }
	frame.style.maximal_width = 320
	fill(player, frame, e)
	state().open[player.index] = e
end

function M.on_gui_closed(event)
	local player = game.get_player(event.player_index)
	if player and player.gui.relative[PANEL] then player.gui.relative[PANEL].destroy() end
	if storage.fork_space then state().open[event.player_index] = nil end
end

--- why a player cannot use the pad or lander they opened (from afar in remote view), or nil
local function out_of_reach(player, e)
	if not player.character or player.physical_surface ~= e.surface then return "too-far" end
	local p, q = player.physical_position, e.position
	if (p.x - q.x) ^ 2 + (p.y - q.y) ^ 2 > REACH ^ 2 then return "too-far" end
end

local ACTIONS = {}
function ACTIONS.board(player, e, tags)
	local far = out_of_reach(player, e)
	if far then return far end
	local platform
	for _, p in pairs(e.force.platforms) do if p.index == tags.platform then platform = p end end
	local ok, why = M.board(e, platform, player.character)
	return not ok and why or nil
end
function ACTIONS.home(player, e)
	local far = out_of_reach(player, e)
	if far then return far end
	if not home_offered(e) then return "platform-can-fly" end
	M.home(player.character, e, player)
end
function ACTIONS.land(player, e)
	if player.hub ~= e then return "not-aboard" end
	local p = e.surface.platform
	local at = p and p.space_location
	if not at then return "in-flight" end
	local planet = game.planets[at.name]
	if md().landers[at.name] then M.lander(planet.surface or planet.create_surface(), player.force) end
	if not player.land_on_planet() then return "no-landing" end
end
function ACTIONS.unload(player, e)
	if player.hub ~= e then return "not-aboard" end
	--- (a player in a hub has no main inventory of their own, the character keeps it)
	local from = player.character and player.character.get_inventory(defines.inventory.character_main)
	local to = e.get_inventory(defines.inventory.hub_main)
	if not (from and to) then return "nothing-to-unload" end
	for i = 1, #from do
		local s = from[i]
		if s.valid_for_read then
			local empty = s.is_blueprint_book or s.is_blueprint or s.is_item_with_entity_data or s.is_item_with_inventory
				or s.is_item_with_tags
			if empty then
				local slot = to.find_empty_stack(s.name)
				if slot then slot.transfer_stack(s) end
			else
				s.count = s.count - to.insert(s)
			end
		end
	end
	if not from.is_empty() then return "hub-full" end
end

--- a button of the panel: does it and tells the player why it did not work
function M.press(player, e, action, tags)
	local act = ACTIONS[action]
	local why = act and act(player, e, tags or {})
	if why then player.print({ "fork-space." .. why }) end
	return why
end

function M.on_gui_click(event)
	local el = event.element
	if not (el and el.valid and el.tags.fork_space) then return end
	local player = game.get_player(event.player_index)
	local e = state().open[player.index]
	if not (e and e.valid) then return end
	M.press(player, e, el.tags.fork_space, el.tags)
	local frame = player.gui.relative[PANEL]
	if frame and e.valid then fill(player, frame, e) end
end

--- a platform leaves or arrives: the open windows of its hub, and of the pads and landers, show what is possible now
function M.on_platform_changed_state()
	for index, e in pairs(state().open) do
		local player = game.get_player(index)
		local frame = player and player.gui.relative[PANEL]
		if frame and e.valid then fill(player, frame, e) end
	end
end

--------------------------------------------------------------------------------
--- OLD SAVES
--------------------------------------------------------------------------------

function M.on_configuration_changed()
	cache = nil
	for planet in pairs(md().landers) do
		local p = game.planets[planet]
		if p and p.surface then for _, f in pairs(player_forces()) do M.lander(p.surface, f) end end
	end
end

remote.add_interface("fork-space", {
	board = function(silo, platform_index, character)
		for _, p in pairs(silo.force.platforms) do if p.index == platform_index then return M.board(silo, p, character) end end
		return false, "platform-gone"
	end,
	platforms = function(entity)
		local names = {}
		for _, p in pairs(platforms_at(entity.surface, entity.force)) do names[#names + 1] = p.name end
		return names
	end,
	lander = function(surface, force) return M.lander(game.surfaces[surface] or surface, game.forces[force] or force) end,
	give_back = function(pad, inventory) M.on_removed({ entity = pad, buffer = inventory }) end,
	press = function(player_index, entity, action, platform_index)
		return M.press(game.get_player(player_index), entity, action, { platform = platform_index })
	end,
	home_offered = function(lander) return home_offered(lander) end,
	home = function(character, lander) return M.home(character, lander) end,
})

return M
