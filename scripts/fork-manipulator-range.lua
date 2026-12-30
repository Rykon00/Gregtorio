--------------------------------------------------------------------------------
--- FORK MATTER MANIPULATOR, SHORT RANGE (issue #920, prototypes/178-fork-matter-manipulator.lua). The game gives a personal
--- roboport's robots the ghosts of its whole radius in no order of distance, so an outpost 80 tiles away holds up the
--- build next to the player. The button "Matter Manipulator: short range" and its key narrow the MKI, MKII and MKIII to the
--- MK0's 16 tiles and back; robots and charging stay.
--- The engine fixes the radius in the prototype, so each of the three has a hidden twin `<name>-near` with that radius and
--- everything else the same, which gives the same item when it is taken out. The switch puts the twin in its place in the grid, with
--- the energy it had. The grid holds the state: nothing is stored.
--- Which grid: the vehicle's if the player sits in one (or drives it from the map) and it has one of the three, else the
--- armor's.
--------------------------------------------------------------------------------

local M = {}
local SHORTCUT = "fork-manipulator-range"
local TWIN = {}   -- name -> the other one
for mk = 1, 3 do
	local name = "matter-manipulator-mk" .. mk
	TWIN[name], TWIN[name .. "-near"] = name .. "-near", name
end

--- a grid's Matter Manipulators that can be switched
local function switchable(grid)
	local list = {}
	for _, e in pairs(grid and grid.equipment or {}) do
		if TWIN[e.name] then list[#list + 1] = e end
	end
	return list
end
local function near(e) return e.name:sub(-5) == "-near" end

--- the grid the switch works on and its Matter Manipulators
local function find(player)
	local vehicle, character = player.vehicle, player.character
	local list = switchable(vehicle and vehicle.grid)
	if list[1] then return vehicle.grid, list end
	local grid = character and character.grid
	return grid, switchable(grid)
end

--- switches every Matter Manipulator of `grid` to the short range (`short`) or back; returns how many changed
function M.set(grid, short)
	local n = 0
	for _, e in pairs(switchable(grid)) do
		if near(e) ~= short then
			local position, quality, energy = e.position, e.quality, e.energy
			local name = TWIN[e.name]
			grid.take{ equipment = e }
			grid.put{ name = name, position = position, quality = quality }.energy = energy
			n = n + 1
		end
	end
	return n
end

--- the button shows the state of the grid it works on
local function show(player)
	local _, list = find(player)
	player.set_shortcut_toggled(SHORTCUT, list[1] ~= nil and near(list[1]))
end

function M.on_event(event)
	local player = game.get_player(event.player_index)
	if player then show(player) end
end

function M.toggle(event)
	if event.prototype_name and event.prototype_name ~= SHORTCUT then return end
	local player = game.get_player(event.player_index)
	local grid, list = find(player)
	if not list[1] then
		player.create_local_flying_text{ text = { "fork-shortcut.range-none" }, create_at_cursor = true }
	else
		M.set(grid, not near(list[1]))
		local _, now = find(player)
		player.create_local_flying_text{ text = { "fork-shortcut.range-now",
			now[1].prototype.logistic_parameters.construction_radius }, create_at_cursor = true }
	end
	show(player)
end

--- A blueprint of a vehicle at the short range names the twin, which no item places: the game would ask for no Matter
--- Manipulator. The blueprint gets the full one and its item instead; returns how many it changed
function M.clean_blueprint(bp)
	local entities, n = bp.get_blueprint_entities(), 0
	for _, entity in pairs(entities or {}) do
		for _, slot in pairs(entity.grid or {}) do
			local id = slot.equipment
			if TWIN[id.name] and id.name:sub(-5) == "-near" then
				id.name = TWIN[id.name]
				entity.items = entity.items or {}
				local plan
				for _, p in pairs(entity.items) do
					if p.id.name == id.name and (p.id.quality or "normal") == (id.quality or "normal") then plan = p end
				end
				if not plan then
					plan = { id = { name = id.name, quality = id.quality }, items = {} }
					table.insert(entity.items, plan)
				end
				plan.items.grid_count = (plan.items.grid_count or 0) + 1
				n = n + 1
			end
		end
	end
	if n > 0 then bp.set_blueprint_entities(entities) end
	return n
end

local function usable(bp) return bp and bp.valid_for_read ~= false and bp.valid and bp.is_blueprint_setup and bp.is_blueprint_setup() end
function M.on_player_setup_blueprint(event)
	local player = game.get_player(event.player_index)
	for _, bp in ipairs({ event.record or event.stack or false, player.blueprint_to_setup, player.cursor_stack }) do
		if bp and usable(bp) then M.clean_blueprint(bp) return end
	end
end

--- for the tests: set(grid, short), clean_blueprint(stack)
remote.add_interface("fork-manipulator-range", { set = M.set, clean_blueprint = M.clean_blueprint })

return M
