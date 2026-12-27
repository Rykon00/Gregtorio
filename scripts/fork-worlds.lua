--------------------------------------------------------------------------------
--- FORK WORLDS (issue #892): the engine's own list of surfaces in remote view (the map), so a player looks at a factory
--- on another world from afar, as in Space Age.
---   * Factorio shows the list as soon as the force has a second space location unlocked, also when the planet is hidden
---     and without the space platforms (tested in the client on 2.1.28; LuaForce.set_surface_hidden has no part in it).
---     So this unlocks a world for a force once one of its players is there. Only worlds with a surface get into the
---     list: looking makes none, and a world only another force has reached stays out.
---   * LuaPlayer.disable_space_map takes the list's entry "Space map" away: there is nothing to fly to on it.
---   * LuaForce.reset_technology_effects (every update of the mod) locks the space locations again, hence the note in
---     storage.fork_worlds = { reached = { force index -> { planet -> true } } }.
--- A save from before counts a world as reached when the force has charted a chunk of it. Event driven, no tick handler.
--- remote.call("fork-worlds", ...) is for devcheck (headless runs have no players): arrive(surface, force),
--- reached(force) -> planet names, on_update() (what an update does to an old save); renew_terrain(planets) is for the
--- migration of issue #893.
--------------------------------------------------------------------------------

local M = {}
local HOME = "nauvis"

local function reached(force)
	storage.fork_worlds = storage.fork_worlds or { reached = {} }
	local all = storage.fork_worlds.reached
	all[force.index] = all[force.index] or {}
	return all[force.index]
end

--- the planet's name of one of Gregtorio's worlds but Nauvis, which every force knows
local function world_of(surface)
	local planet = surface and surface.valid and surface.planet
	if planet and planet.name ~= HOME and planet.prototype.surface_properties["gt-dimension"] then return planet.name end
end

local function unlock(force)
	local any = false
	for planet in pairs(reached(force)) do
		if game.planets[planet] and game.planets[planet].surface then
			force.unlock_space_location(planet)
			any = true
		end
	end
	if any then force.unlock_space_location(HOME) end   -- (a force made by a script does not have it)
end

--- a force has got to a surface
function M.arrive(surface, force)
	local planet = world_of(surface)
	if not planet or reached(force)[planet] then return end
	reached(force)[planet] = true
	unlock(force)
end

--- a player is somewhere (in body: a look by remote view reaches nothing)
function M.on_player_moved(event)
	local player = game.get_player(event.player_index)
	if player then M.arrive(player.physical_surface, player.force) end
end

function M.on_player_created(event)
	local player = game.get_player(event.player_index)
	if player then player.disable_space_map = true end
end

--- (on_technology_effects_reset, on_force_reset)
function M.on_reset(event) unlock(event.force) end

function M.on_forces_merged(event)
	local all = storage.fork_worlds and storage.fork_worlds.reached
	local from = all and all[event.source_index]
	if not from then return end
	all[event.source_index] = nil
	for planet in pairs(from) do reached(event.destination)[planet] = true end
	unlock(event.destination)
end

--- (a force without a player online charts nothing, its requests wait)
local function charted(force, surface)
	for c in surface.get_chunks() do
		if force.is_chunk_charted(surface, c) or force.is_chunk_requested_for_charting(surface, c) then return true end
	end
	return false
end

function M.on_configuration_changed()
	for _, player in pairs(game.players) do
		player.disable_space_map = true
		M.arrive(player.physical_surface, player.force)
	end
	for _, surface in pairs(game.surfaces) do
		local planet = world_of(surface)
		for _, force in pairs(planet and game.forces or {}) do
			if force.name ~= "enemy" and force.name ~= "neutral" and not reached(force)[planet] and charted(force, surface) then
				M.arrive(surface, force)
			end
		end
	end
	for _, force in pairs(game.forces) do unlock(force) end
end

--- issue #893: the terrain of the planet for the chunks a world makes from now on (migrations/2026-12-27-...): its tiles,
--- rocks and decoratives, its cliffs and the noise expressions behind them. Its sliders stay, the explored chunks too.
function M.renew_terrain(planets)
	for _, name in pairs(planets) do
		local surface = game.planets[name] and game.planets[name].surface
		if surface then
			local new, mgs = prototypes.space_location[name].map_gen_settings, surface.map_gen_settings
			mgs.autoplace_settings = new.autoplace_settings
			mgs.cliff_settings = new.cliff_settings
			mgs.property_expression_names = mgs.property_expression_names or {}
			for k, v in pairs(new.property_expression_names or {}) do mgs.property_expression_names[k] = v end
			surface.map_gen_settings = mgs
			log("FORK-WORLDS: " .. name .. " has its planet's terrain for new chunks")
		end
	end
end

remote.add_interface("fork-worlds", {
	renew_terrain = M.renew_terrain,
	arrive = function(surface, force) return M.arrive(game.surfaces[surface] or surface, game.forces[force] or force) end,
	reached = function(force)
		local out = {}
		for planet in pairs(reached(game.forces[force] or force)) do out[#out + 1] = planet end
		table.sort(out)
		return out
	end,
	on_update = M.on_configuration_changed,
})

return M
