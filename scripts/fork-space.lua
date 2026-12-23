--------------------------------------------------------------------------------
--- FORK SPACE (issue #880, plan #878; prototypes/176-fork-space.lua): the rocket flies directly from the Rocket Launch Pad
--- on Nauvis to another surface, and the Lunar Lander there brings the player home.
---   * The engine flies (tested on 2.1.28): LuaEntity.launch_rocket(destination, character) with a destination of the type
---     `surface` carries the character with everything it has to a position of another surface. Its own window has no such
---     destination, so the panel beside the pad's window lists the worlds the pad's rocket reaches (its tier or a lower
---     one, 176's mod data) whose Reach technology is researched.
---   * The rocket is kept: the engine uses the rocket item up when the pad readies it, so the script puts one back when a
---     launch is ordered (into the pad, else on the ground beside it) and gives it back with a pad that is mined or
---     destroyed while its rocket stands ready.
---   * A world's surface is made at the first flight. The lander stands beside its spawn, one per force, made with the
---     first flight and again whenever a player arrives or respawns there and it is gone. It is free and always offers the
---     flight home: a player who dies there respawns there (the engine's rule), so it is their way back too.
---   * The way home ends at the pad the player came from, else at Nauvis' spawn.
--- Event driven, no tick handler. State: storage.fork_space = { landers = { surface index -> { force index -> entity } },
--- open = { player index -> entity }, from = { player index (or "c" .. unit number of a character without one) -> pad } }.
--- remote.call("fork-space", ...) is for devcheck (headless runs have no players): worlds(pad), fly(pad, planet,
--- character), home(lander, character), lander(surface, force), give_back(pad, inventory), press(player_index, entity,
--- action, planet): a button, for a test with a player.
--------------------------------------------------------------------------------

local M = {}
local PANEL, REACH = "fork-space-panel", 20
local HOME = "nauvis"

local cache
local function md()
	if not cache then
		local d = prototypes.mod_data["fork-space"]
		cache = d and d.data or { rockets = {}, worlds = {} }
	end
	return cache
end

local function state()
	storage.fork_space = storage.fork_space or {}
	local st = storage.fork_space
	for _, k in pairs({ "landers", "open", "from" }) do st[k] = st[k] or {} end
	return st
end

--------------------------------------------------------------------------------
--- THE ROCKET IS KEPT
--------------------------------------------------------------------------------

--- the rocket ({ item, tier }) of a silo's recipe and its quality; nil for a silo that takes none (the lander)
local function rocket_of(silo)
	local recipe, quality = silo.get_recipe()
	return recipe and md().rockets[recipe.name], quality and quality.name or "normal"
end

function M.on_rocket_launch_ordered(event)
	local silo = event.rocket_silo
	if not (silo and silo.valid) then return end
	local rocket, quality = rocket_of(silo)
	if not rocket then return end
	local stack = { name = rocket.item, count = 1, quality = quality }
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
	local rocket, quality = rocket_of(e)
	local n = rocket and held(e) or 0
	if n == 0 then return end
	local stack = { name = rocket.item, count = n, quality = quality }
	local to = event.buffer or event.loot
	local put = to and to.valid and to.insert(stack) or 0
	if put < n then
		stack.count = n - put
		e.surface.spill_item_stack{ position = e.position, stack = stack, force = e.force, allow_belts = false }
	end
end

--------------------------------------------------------------------------------
--- THE LANDER
--------------------------------------------------------------------------------

--- the force's lander on a world of the mod data, made when it is missing
function M.lander(surface, force)
	if not (surface and surface.valid and surface.planet and md().worlds[surface.planet.name]) then return end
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

--- a player on a world, however they got there, has a lander
local function ensure(event)
	local player = game.get_player(event.player_index)
	if player and player.physical_surface then M.lander(player.physical_surface, player.force) end
end
M.on_player_changed_surface, M.on_player_respawned = ensure, ensure

--------------------------------------------------------------------------------
--- THE FLIGHT
--------------------------------------------------------------------------------

--- the worlds the pad's rocket reaches and its force has researched, by name
local function worlds_of(pad)
	local out, rocket = {}, rocket_of(pad)
	if not rocket or pad.surface.name ~= HOME then return out end
	for planet, w in pairs(md().worlds) do
		local tech = pad.force.technologies[w.tech]
		if w.tier <= rocket.tier and tech and tech.researched and game.planets[planet] then out[#out + 1] = planet end
	end
	table.sort(out)
	return out
end

--- launch a silo with a character to free ground near a position; true, or false and the reason's locale key
local function launch(silo, character, surface, near)
	surface.request_to_generate_chunks(near, 2)
	surface.force_generate_chunk_requests()
	local pos = surface.find_non_colliding_position("cargo-pod-container", near, 128, 1) or near
	return silo.launch_rocket({ type = defines.cargo_destination.surface, surface = surface, position = pos,
		land_at_exact_position = true }, character)
end

--- why a character cannot board, or nil
local function cannot_board(silo, character)
	if not (character and character.valid) then return "no-character" end
	if character.vehicle or character.cargo_pod then return "in-vehicle" end
	if silo.rocket_silo_status ~= defines.rocket_silo_status.rocket_ready then
		return silo.name == md().pad and "no-rocket" or "lander-not-ready"
	end
end

--- who travels, as the key of the pad they came from (as fork-portals.lua's came_from)
local function key_of(character)
	return character.player and character.player.index or "c" .. character.unit_number
end

--- from a pad to a world, with everything the character carries; true, or false and the reason's locale key
function M.fly(pad, planet, character)
	local reached = false
	for _, w in pairs(worlds_of(pad)) do reached = reached or w == planet end
	if not reached then return false, "not-reached" end
	local why = cannot_board(pad, character)
	if why then return false, why end
	local p = game.planets[planet]
	local surface = p.surface or p.create_surface()
	M.lander(surface, pad.force)
	if not launch(pad, character, surface, pad.force.get_spawn_position(surface)) then return false, "no-launch" end
	state().from[key_of(character)] = pad
	return true
end

--- from a lander home, with everything the character carries
function M.home(lander, character)
	local why = cannot_board(lander, character)
	if why then return false, why end
	local home, key = game.surfaces[HOME], key_of(character)
	local from = state().from[key]
	--- (south of the pad: it is 9 x 9)
	local near = from and from.valid and { x = from.position.x, y = from.position.y + 8 } or lander.force.get_spawn_position(home)
	if not launch(lander, character, home, near) then return false, "no-launch" end
	state().from[key] = nil
	return true
end

--------------------------------------------------------------------------------
--- THE PANEL
--------------------------------------------------------------------------------

local function button(parent, action, caption, tooltip, planet)
	local b = parent.add{ type = "button", caption = caption, tooltip = tooltip, tags = { fork_space = action, planet = planet } }
	b.style.horizontally_stretchable = true
end

local function fill(frame, e)
	frame.clear()
	if e.name == md().lander then
		button(frame, "home", { "fork-space.home" }, { "fork-space.home-tooltip" })
		return
	end
	local list = worlds_of(e)
	if #list == 0 then
		frame.add{ type = "label", caption = { "fork-space.no-world" } }.style.single_line = false
	end
	for _, planet in pairs(list) do
		button(frame, "fly", { "fork-space.fly", { "space-location-name." .. planet } }, { "fork-space.fly-tooltip" }, planet)
	end
end

function M.on_gui_opened(event)
	local e = event.entity
	if not (e and e.valid and (e.name == md().pad or e.name == md().lander)) then return end
	local player = game.get_player(event.player_index)
	if player.gui.relative[PANEL] then player.gui.relative[PANEL].destroy() end
	local frame = player.gui.relative.add{ type = "frame", name = PANEL, direction = "vertical", caption = { "fork-space.title" },
		anchor = { gui = defines.relative_gui_type.rocket_silo_gui, position = defines.relative_gui_position.right } }
	frame.style.maximal_width = 320
	fill(frame, e)
	state().open[player.index] = e
end

function M.on_gui_closed(event)
	local player = game.get_player(event.player_index)
	if player and player.gui.relative[PANEL] then player.gui.relative[PANEL].destroy() end
	if storage.fork_space then state().open[event.player_index] = nil end
end

--- whether a player stands too far from the pad or lander they opened (from afar in remote view)
local function too_far(player, e)
	if not player.character or player.physical_surface ~= e.surface then return true end
	local p, q = player.physical_position, e.position
	return (p.x - q.x) ^ 2 + (p.y - q.y) ^ 2 > REACH ^ 2
end

local ACTIONS = {
	fly = function(player, e, planet) return M.fly(e, planet, player.character) end,
	home = function(player, e) return M.home(e, player.character) end,
}

--- a button of the panel: does it and tells the player why it did not work
function M.press(player, e, action, planet)
	local ok, why = false, "too-far"
	if not too_far(player, e) then ok, why = ACTIONS[action](player, e, planet) end
	if not ok then player.print({ "fork-space." .. why }) end
	return why
end

function M.on_gui_click(event)
	local el = event.element
	if not (el and el.valid and el.tags.fork_space) then return end
	local player = game.get_player(event.player_index)
	local e = state().open[player.index]
	if not (e and e.valid) then return end
	M.press(player, e, el.tags.fork_space, el.tags.planet)
end

--- a Reach technology may open a world: the open windows show it
function M.on_research_finished()
	if not storage.fork_space then return end
	for index, e in pairs(state().open) do
		local player = game.get_player(index)
		local frame = player and player.gui.relative[PANEL]
		if frame and e.valid then fill(frame, e) end
	end
end

--------------------------------------------------------------------------------
--- OLD SAVES
--------------------------------------------------------------------------------

function M.on_configuration_changed()
	cache = nil
	for _, player in pairs(game.players) do ensure({ player_index = player.index }) end
end

remote.add_interface("fork-space", {
	worlds = function(pad) return worlds_of(pad) end,
	fly = function(pad, planet, character) return M.fly(pad, planet, character) end,
	home = function(lander, character) return M.home(lander, character) end,
	lander = function(surface, force) return M.lander(game.surfaces[surface] or surface, game.forces[force] or force) end,
	give_back = function(pad, inventory) M.on_removed({ entity = pad, buffer = inventory }) end,
	press = function(player_index, entity, action, planet) return M.press(game.get_player(player_index), entity, action, planet) end,
})

return M
