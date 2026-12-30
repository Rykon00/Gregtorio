--------------------------------------------------------------------------------
--- FORK: PICTURES THAT TURN WITH THE MACHINE (issue #812)
---
--- A crafting machine whose collision box is not square turns its box when a player rotates it (R before placing, or
--- on the placed machine): the Bricked Blast Furnace (3x4), the Electric Blast Furnaces, the Alloy Blast Smelters, the
--- distillation towers, the crackers, the pyrolyse ovens, the drilling rigs, the Large Sifter and the assembly lines.
--- Their graphics had one direction, so a machine facing east or west drew its upright picture over a lying box: the
--- picture covered tiles the machine did not take and left tiles it took, and inserters and pipes seemed to be off.
--- Locking the rotation is no way out for them: their pipe connections turn with the machine, and saves have turned ones.
---
--- This file gives every such machine its picture per direction: the picture it has for north, and that picture turned
--- by 90, 180 and 270 degrees for east, south and west, so the controller and the hatches drawn on it follow the pipe
--- connections. The turned pictures are files beside the original (`<name>-east.png`, `-south.png`, `-west.png`),
--- written by `tools/devcheck/devcheck.py check --rotated-sprites` from FORK_ROTATED_GRAPHICS.files; devcheck fails when
--- one is missing or is not the turned original, and for a machine that turns with one picture (section ROTATE), unless
--- it is in the allow-list FORK_ROTATED_GRAPHICS_OK with its reason. Issue #890: the boilers of this mod the same way, at the
--- end of the file (the Large Bronze and the Large Steel Boiler, 3x4, drew one upright picture in every direction).
---
--- Loaded at the end of data-final-fixes.lua, after every file that makes or changes a machine's graphics.
--------------------------------------------------------------------------------

--- source file -> { width, height, frame_count, line_length, x, y } of its frames (the sheet devcheck turns)
FORK_ROTATED_GRAPHICS = { files = {}, machines = 0, skipped = {} }
--- entity -> reason: the entities that may turn with one picture
FORK_ROTATED_GRAPHICS_OK = {
	["cryogenic-plant"] = "issue #850: Space Age's machine with its own picture, as the base game's and Space Age's machines "
		.. "without a front marker (only this mod's square machines draw one)",
	["straight-rail"] = "issue #918: Factorio's rail, its pictures per direction are in `pictures`",
	["elevated-straight-rail"] = "issue #918: Factorio's rail, its pictures per direction are in `pictures`",
	["legacy-straight-rail"] = "issue #918: Factorio's rail, its pictures per direction are in `pictures`",
	["legacy-curved-rail"] = "issue #918: Factorio's rail, its pictures per direction are in `pictures`",
}

local PREFIX = "__gregtorio-continued__/"
local DIRECTIONS = { "east", "south", "west" }

--- a sheet devcheck can turn: one file of this mod with plain frames
local function plain(layer)
	return type(layer.filename) == "string" and layer.filename:sub(1, #PREFIX) == PREFIX and layer.filename:find("%.png$")
		and layer.width and layer.height and not layer.stripes and not layer.filenames and not layer.draw_as_shadow
end

local function layers_of(anim)
	return anim.layers or { anim }
end

local function turnable(anim)
	for _, layer in pairs(layers_of(anim)) do
		if not plain(layer) then return false end
	end
	return true
end

--- the layer turned clockwise to `direction`: the turned file, frame size and shift
local function turned_layer(layer, direction)
	local l = table.deepcopy(layer)
	local frames = layer.frame_count or 1
	FORK_ROTATED_GRAPHICS.files[layer.filename] = { layer.width, layer.height, frames, layer.line_length or frames,
		layer.x or 0, layer.y or 0 }
	l.filename = layer.filename:gsub("%.png$", "-" .. direction .. ".png")
	l.x, l.y = nil, nil
	local shift = layer.shift or { 0, 0 }
	local sx, sy = shift[1] or shift.x or 0, shift[2] or shift.y or 0
	if direction == "east" then
		l.width, l.height, l.shift = layer.height, layer.width, { -sy, sx }
	elseif direction == "south" then
		l.shift = { -sx, -sy }
	else
		l.width, l.height, l.shift = layer.height, layer.width, { sy, -sx }
	end
	return l
end

local function turned(anim, direction)
	local layers = {}
	for _, layer in pairs(layers_of(anim)) do layers[#layers + 1] = turned_layer(layer, direction) end
	return { layers = layers }
end

local function four_way(anim)
	local out = { north = anim }
	for _, direction in pairs(DIRECTIONS) do out[direction] = turned(anim, direction) end
	return out
end

local function is_four_way(anim)
	return anim.north ~= nil or anim.east ~= nil or anim.south ~= nil or anim.west ~= nil
end

for _, machine_type in pairs({ "assembling-machine", "furnace" }) do
	for name, m in pairs(data.raw[machine_type] or {}) do
		local box, gs = m.collision_box, m.graphics_set
		local a, b = box and (box[1] or box.left_top), box and (box[2] or box.right_bottom)
		local square = not box or math.abs(((b[1] or b.x) - (a[1] or a.x)) - ((b[2] or b.y) - (a[2] or a.y))) < 0.05
		local locked = false
		for _, flag in pairs(m.flags or {}) do if flag == "not-rotatable" then locked = true end end
		if not square and not locked and gs and not FORK_ROTATED_GRAPHICS_OK[name] then
			--- every picture of the machine turns, or none (a half turned machine would be worse than the old one)
			local ok, any = true, false
			for _, key in pairs({ "animation", "idle_animation" }) do
				local anim = gs[key]
				if anim and not is_four_way(anim) then
					any = true
					if not turnable(anim) then ok = false end
				end
			end
			for _, v in pairs(gs.working_visualisations or {}) do
				if v.animation and not v.north_animation then
					any = true
					if not turnable(v.animation) then ok = false end
				end
			end
			if any and not ok then
				FORK_ROTATED_GRAPHICS.skipped[#FORK_ROTATED_GRAPHICS.skipped + 1] = name
			elseif any then
				for _, key in pairs({ "animation", "idle_animation" }) do
					local anim = gs[key]
					if anim and not is_four_way(anim) then gs[key] = four_way(anim) end
				end
				for _, v in pairs(gs.working_visualisations or {}) do
					if v.animation and not v.north_animation then
						v.north_animation = v.animation
						for _, direction in pairs(DIRECTIONS) do v[direction .. "_animation"] = turned(v.animation, direction) end
						v.animation = nil
					end
				end
				FORK_ROTATED_GRAPHICS.machines = FORK_ROTATED_GRAPHICS.machines + 1
			end
		end
	end
end

local files = 0
for _ in pairs(FORK_ROTATED_GRAPHICS.files) do files = files + 1 end
log("FORK-ROTATED-GRAPHICS: " .. FORK_ROTATED_GRAPHICS.machines .. " crafting machines with a box that is not square draw "
	.. files .. " pictures per direction (issue #812)"
	.. (#FORK_ROTATED_GRAPHICS.skipped > 0 and "; not turned: " .. table.concat(FORK_ROTATED_GRAPHICS.skipped, ", ") or ""))

--------------------------------------------------------------------------------
--- FORK: FRONT MARKER OF THE SQUARE MACHINES THAT TURN (issue #850, the maintainer's option B)
---
--- A crafting machine with a square box keeps its picture when it is rotated (GT's front face on its tier hull, lit
--- from the top left), but its pipe connections turn, so the player could not see which way it faced. Every such
--- machine of this mod that turns (it has fluid boxes, or a fluid or heat energy source) gets a front marker: a small
--- plate with an arrow on the edge it faces, one picture per direction (graphics/entity/fork/direction-marker.png,
--- `tools/gen_icons.py --drawn`), drawn always as a working visualisation over the machine. The picture itself does not
--- turn. devcheck's section ROTATE covers these machines too: one that turns with one picture fails unless it is in
--- FORK_ROTATED_GRAPHICS_OK.
--------------------------------------------------------------------------------

FORK_ROTATED_GRAPHICS.marked = 0
local MARKER = "__gregtorio-continued__/graphics/entity/fork/direction-marker.png"
--- the frame of each direction in the sheet, and the plate's half depth (14 of the 64 px) and the inset from the edge
local MARKER_FRAME = { north = 0, east = 1, south = 2, west = 3 }
local PLATE_HALF, INSET = 14 / 64, 0.05

--- the marker on the edge that faces `direction` of a square machine `w` tiles wide: a 3x3 machine draws it one tile wide,
--- larger ones up to 2.5 tiles, a 1x1 one a third of a tile
local function marker(direction, w)
	local size = math.max(1 / 3, math.min(2.5, math.ceil(w) / 3))
	local offset = w / 2 - INSET - PLATE_HALF * size
	local shift = ({ north = { 0, -offset }, east = { offset, 0 }, south = { 0, offset }, west = { -offset, 0 } })[direction]
	return { filename = MARKER, width = 64, height = 64, x = 64 * MARKER_FRAME[direction], frame_count = 1,
		scale = 0.5 * size, shift = shift }
end

local function turns(m)
	for _, flag in pairs(m.flags or {}) do if flag == "not-rotatable" then return false end end
	if m.fluid_boxes and next(m.fluid_boxes) then return true end
	local es = m.energy_source
	return es ~= nil and (es.type == "fluid" or es.type == "heat")
end

local function has_directions(gs)
	for _, key in pairs({ "animation", "idle_animation" }) do
		if gs[key] and is_four_way(gs[key]) then return true end
	end
	for _, v in pairs(gs.working_visualisations or {}) do
		if v.north_animation or v.north_position then return true end
	end
	return false
end

for _, machine_type in pairs({ "assembling-machine", "furnace" }) do
	for name, m in pairs(data.raw[machine_type] or {}) do
		local box, gs = m.collision_box, m.graphics_set
		--- (this mod's machines only: the base game's and Space Age's keep their own look, as for #824's mirroring)
		local ours = not FORK_FOREIGN_MACHINES[machine_type .. "/" .. name]
		if ours and box and gs and turns(m) and not FORK_ROTATED_GRAPHICS_OK[name] and not has_directions(gs) then
			local a, b = box[1] or box.left_top, box[2] or box.right_bottom
			local w, h = (b[1] or b.x) - (a[1] or a.x), (b[2] or b.y) - (a[2] or a.y)
			if math.abs(w - h) < 0.05 then
				--- (secondary_draw_order: over the pipe stubs of the fluid boxes, whose default is 1; facing south the stub hid
				--- the whole marker, east and west half of it)
				local v = { always_draw = true, render_layer = "object", secondary_draw_order = 100 }
				for direction in pairs(MARKER_FRAME) do v[direction .. "_animation"] = marker(direction, w) end
				gs.working_visualisations = gs.working_visualisations or {}
				table.insert(gs.working_visualisations, v)
				FORK_ROTATED_GRAPHICS.marked = FORK_ROTATED_GRAPHICS.marked + 1
			end
		end
	end
end
log("FORK-ROTATED-GRAPHICS: " .. FORK_ROTATED_GRAPHICS.marked
	.. " square machines that turn draw a front marker (issue #850)")

--------------------------------------------------------------------------------
--- FORK: THE BOILERS (issue #890)
---
--- A boiler has `pictures.<direction>.structure` instead of a graphics set and no working visualisations. This mod's
--- boilers drew the same file in all four directions, so the Large Bronze and the Large Steel Boiler (3x4) did not match
--- their box facing east or west, and on the square ones nothing showed where the steam comes out. Now
---   * a boiler whose box is not square draws its picture turned per direction, as the crafting machines above: its steam
---     output is at the top of the north picture and follows it;
---   * a square boiler keeps its picture (as decided for #850) and gets the front marker on the side of its steam output,
---     as the top layer of its structure. Its fire (prototypes/191-fork-burner-fire.lua) stays where it is. The pipe stub
---     of the steam output is drawn under the boiler (`secondary_draw_order`), as it covered the marker in every
---     direction but north. Facing south the burning fire covers the structure's marker too (the engine draws `fire` over
---     `structure`), so there the marker is drawn once more as the `patch`, the sprite above the fire.
--------------------------------------------------------------------------------

FORK_ROTATED_GRAPHICS.boilers = { turned = 0, marked = 0 }
local CLOCKWISE = { "north", "east", "south", "west" }

--- how many quarter turns from north the steam leaves a boiler that faces north
local function output_turns(b)
	local c = b.output_fluid_box and b.output_fluid_box.pipe_connections and b.output_fluid_box.pipe_connections[1]
	return c and math.floor((c.direction or defines.direction.north) / defines.direction.east + 0.5) or 0
end

for name, b in pairs(data.raw.boiler or {}) do
	local box, pics = b.collision_box, b.pictures
	local north = pics and pics.north and pics.north.structure
	--- (only a boiler that draws one picture in every direction)
	local same = north ~= nil
	for _, direction in pairs(DIRECTIONS) do
		local p = same and pics[direction]
		if p and not table.compare(p, pics.north) then same = false end
	end
	if same and box and not FORK_FOREIGN_MACHINES["boiler/" .. name] and not FORK_ROTATED_GRAPHICS_OK[name] then
		local a, c = box[1] or box.left_top, box[2] or box.right_bottom
		local w, h = (c[1] or c.x) - (a[1] or a.x), (c[2] or c.y) - (a[2] or a.y)
		local square = math.abs(w - h) < 0.05
		if square or (turnable(north) and not pics.north.fire and not pics.north.fire_glow and not pics.north.patch) then
			local out = output_turns(b)
			local turned_pics = {}
			for i, direction in ipairs(CLOCKWISE) do
				local p = table.deepcopy(pics.north)
				if square then
					p.structure = { layers = table.deepcopy(layers_of(north)) }
					local mark, first = marker(CLOCKWISE[(i - 1 + out) % 4 + 1], w), p.structure.layers[1]
					mark.repeat_count = (first.frame_count or 1) * (first.repeat_count or 1)
					mark.animation_speed = first.animation_speed
					table.insert(p.structure.layers, mark)
					b.output_fluid_box.secondary_draw_order = -1
					if p.fire and mark.x == 64 * MARKER_FRAME.south then
						p.patch = { filename = mark.filename, width = mark.width, height = mark.height, x = mark.x,
							scale = mark.scale, shift = mark.shift }
					end
				elseif direction ~= "north" then
					p.structure = turned(north, direction)
				end
				turned_pics[direction] = p
			end
			b.pictures = turned_pics
			local count = FORK_ROTATED_GRAPHICS.boilers
			if square then count.marked = count.marked + 1 else count.turned = count.turned + 1 end
		else
			log("FORK-ROTATED-GRAPHICS: boiler " .. name .. " is not turned (its picture has a fire or is not a plain sheet)")
		end
	end
end
log("FORK-ROTATED-GRAPHICS: " .. FORK_ROTATED_GRAPHICS.boilers.turned .. " boilers draw a picture per direction, "
	.. FORK_ROTATED_GRAPHICS.boilers.marked .. " square ones a front marker at their steam output (issue #890)")
