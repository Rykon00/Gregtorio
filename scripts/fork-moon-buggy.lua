--------------------------------------------------------------------------------
--- FORK MOON BUGGY (issue #911, prototypes/179-fork-moon-buggy.lua): a Moon Buggy shows its force the chunks around it, with
--- a driver, with a remote driver and with nobody in it. Without this a remote driver sees nothing beyond the reach of a
--- radar, and the buggy stops where the generated chunks end: a remote driver makes none. The engine's own property for it,
--- `chunk_exploration_radius`, crashes the client of a multiplayer game on a car (see 179), so this asks the force to chart,
--- which also generates.
--- storage.fork_moon_buggies = { unit number -> entity }, filled when a buggy is built; one that is gone leaves it at the next
--- look. Every 60 ticks (a buggy drives up to 30 tiles in that time) from fork-wireless's on_nth_tick(60).
--------------------------------------------------------------------------------

local M = {}
local NAME = "moon-buggy"
local REACH = 80   -- tiles around the buggy: 5 to 6 chunks across

function M.on_built(entity)
	if not entity.valid or entity.name ~= NAME then return end   -- (a script before this one may have replaced it)
	storage.fork_moon_buggies = storage.fork_moon_buggies or {}
	storage.fork_moon_buggies[entity.unit_number] = entity
end

function M.tick()
	local all = storage.fork_moon_buggies
	if not all then return end
	for id, buggy in pairs(all) do
		if buggy.valid then
			local x, y = buggy.position.x, buggy.position.y
			buggy.force.chart(buggy.surface, { { x - REACH, y - REACH }, { x + REACH, y + REACH } })
		else
			all[id] = nil
		end
	end
end

return M
