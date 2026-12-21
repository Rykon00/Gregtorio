--------------------------------------------------------------------------------
--- FORK GENERATOR CIRCUIT (issue #871): red and green wires for every generator (the `burner-generator`s of
--- create_burner_generator and the fluid `generator`s: steam, plasma and naquadah turbines). Factorio 2.1 cannot wire
--- these types, so each generator gets a proxy (prototypes/175-fork-generator-circuit.lua, a constant combinator without
--- collision) at the bottom right corner of its box; the wires end there. Its window opens the generator's; the
--- panel beside the generator's window (relative GUI, shown while a wire is connected) has vanilla's two modes:
---   * Enable if <condition>: while the condition is false the generator is stopped through scripts/fork-stop.lua
---     (reason `circuit`, status "Disabled by control behavior"): no fuel burnt, no power. fork-power's fuel check has
---     its own reason, so either one keeps it stopped;
---   * Read fuel: the proxy sends the items in the fuel slot and the burnt result slot, or the fluid of a fluid
---     generator (its pipeline segment's amount, as fork-power counts it), e.g. `fuel cell < 1` on the inserter keeps
---     one fuel cell in the Basic Nuclear Reactor;
---   * Read power output (issue's option): the power of the last tick in kW on a signal of choice (P by default).
--- An unset condition is false (vanilla's). Signals are the sum of the red and green networks; Everything and Anything
--- (and Each, read as Anything) work in the first slot.
--- Work: the wired generators (st.wired) are polled in shares every POLL_TICKS ticks (fork-batch), every generator's
--- wires every WIRE_TICKS ticks (one or two reads each, nothing else for an unwired generator); writes only on a change.
--- Built, mined, upgraded: a generator that is built takes the proxy standing in its box (one of a blueprint, or the
--- one of the generator it replaced, with its settings and wires), else a new one; a removed generator takes its proxy
--- along; mining the proxy mines its generator. A blueprint carries the proxy with its wires (its ghost is built at
--- once: it waits for its generator, and goes when that ghost goes) and the settings as the generator's entity tag
--- TAG; pasting settings between generators (or their proxies) copies them. Saves from before get their proxies in
--- on_configuration_changed.
--- State: storage.fork_gencircuit = { gens = unit -> rec, wired = unit -> rec, reg = registration -> unit, proxies =
--- proxy unit -> generator unit, orphans = proxy unit -> { proxy, since }, open = player index -> generator unit };
--- rec = { entity, proxy, s = settings, stopped, out = the output last written }.
--- Remote fork-generator-circuit: settings, set_settings, proxy, poll, tag_blueprint, stand_in_panel (devcheck).
--------------------------------------------------------------------------------
local M = {}
local fork_stop = require("scripts.fork-stop")
local batch = require("scripts.fork-batch")
local stand_in = require("scripts.fork-stand-in")
local fork_power = require("scripts.fork-power")

local PROXY = "generator-circuit-connector"
local REASON = "circuit"
local STEP_TICKS = 3            -- (free: 5 molds, 10 runtime power, 12 ore drills, 20 ender, 24 boilers, 30, 60)
local POLL_TICKS = 6
local WIRE_TICKS = 120
local ORPHAN_TICKS = 600        -- a proxy without generator or ghost is removed after this
local TAG = "fork_generator_circuit"
local PREFIX = "fork-gencircuit-"
local PANEL = PREFIX .. "panel-"
local RED, GREEN = defines.wire_connector_id.circuit_red, defines.wire_connector_id.circuit_green
local STATUS = { diode = defines.entity_status_diode.red, label = { "entity-status.disabled-by-control-behavior" } }
local COMPARATORS = { "<", ">", "=", "≥", "≤", "≠" }
local DEFAULT_POWER_SIGNAL = { type = "virtual", name = "signal-P" }
local WILDCARD = { ["signal-everything"] = "everything", ["signal-anything"] = "anything", ["signal-each"] = "anything" }
--- the windows a generator may open (Factorio 2.1 has no generator window type of its own; a relative GUI shows only
--- with the window it is anchored to, and only for the generator's name)
local WINDOWS = { defines.relative_gui_type.entity_with_energy_source_gui, defines.relative_gui_type.generic_on_off_entity_gui }
local GENERATOR_TYPES = { "generator", "burner-generator" }

local generator_names
local function names()
	if generator_names then return generator_names end
	generator_names = {}
	for name, p in pairs(prototypes.get_entity_filtered{ { filter = "type", type = GENERATOR_TYPES } }) do
		if not p.hidden and p.items_to_place_this and #p.items_to_place_this > 0 then generator_names[name] = true end
	end
	return generator_names
end

local function state()
	local st = storage.fork_gencircuit
	if not st then
		st = { gens = {}, wired = {}, reg = {}, proxies = {}, orphans = {}, open = {} }
		storage.fork_gencircuit = st
	end
	return st
end

local function default_settings()
	return { enable = false, cond = { comparator = "<", constant = 0 }, read_fuel = false, read_power = false,
		power_signal = DEFAULT_POWER_SIGNAL }
end

--- settings from a tag or a remote call, checked (a blueprint may come from anywhere)
local function signal_or_nil(s)
	if type(s) ~= "table" or type(s.name) ~= "string" then return nil end
	local t = s.type or "item"
	local ok = (t == "item" and prototypes.item[s.name]) or (t == "fluid" and prototypes.fluid[s.name])
		or (t == "virtual" and prototypes.virtual_signal[s.name])
	if not ok then return nil end
	return { type = t, name = s.name, quality = type(s.quality) == "string" and prototypes.quality[s.quality] and s.quality or nil }
end
local function clean_settings(t)
	local s = default_settings()
	if type(t) ~= "table" then return s end
	s.enable = t.enable == true
	s.read_fuel = t.read_fuel == true
	s.read_power = t.read_power == true
	s.power_signal = signal_or_nil(t.power_signal) or DEFAULT_POWER_SIGNAL
	local c = type(t.cond) == "table" and t.cond or {}
	for _, cmp in pairs(COMPARATORS) do
		if c.comparator == cmp then s.cond.comparator = cmp end
	end
	s.cond.first = signal_or_nil(c.first)
	s.cond.second = signal_or_nil(c.second)
	local k = tonumber(c.constant)
	if k then s.cond.constant = math.max(-2147483648, math.min(2147483647, math.floor(k))) end
	return s
end
local function is_default(s)
	return not (s.enable or s.read_fuel or s.read_power or s.cond.first)
end

--------------------------------------------------------------------------------
--- The proxy
--------------------------------------------------------------------------------

local function corner(entity)
	local b = entity.selection_box
	return { x = b.right_bottom.x - 0.5, y = b.right_bottom.y - 0.5 }
end

local function is_wired(p)
	local r = p.get_wire_connector(RED, false)
	if r and r.connection_count > 0 then return true end
	local g = p.get_wire_connector(GREEN, false)
	return g ~= nil and g.connection_count > 0
end

local function new_proxy(entity)
	local p = entity.surface.create_entity{ name = PROXY, position = corner(entity), force = entity.force,
		create_build_effect_smoke = false }
	if p then p.destructible = false end
	return p
end

--- the constant combinator's output: `list` of { signal, count }; `key` the same as text, written only on a change
local function write_output(rec, list, key)
	if rec.out == key then return end
	local p = rec.proxy
	local cb = p.get_or_create_control_behavior()
	local section = cb.sections_count > 0 and cb.get_section(1) or cb.add_section()
	for i = cb.sections_count, 2, -1 do cb.remove_section(i) end
	local filters = {}
	for i, v in ipairs(list) do
		local sig = v[1]
		filters[i] = { value = { type = sig.type, name = sig.name, quality = sig.quality or "normal", comparator = "=" },
			min = v[2] }
	end
	section.filters = filters
	rec.out = key
end

--------------------------------------------------------------------------------
--- Records
--------------------------------------------------------------------------------

local function stop(rec, stopped)
	if (rec.stopped or false) == stopped then return end
	local e = rec.entity
	fork_stop.set(e, REASON, stopped and STATUS or nil)
	rec.stopped = stopped or nil
	fork_power.refresh(e)
end

--- wires gone (or the settings say nothing): run free, send nothing
local function release(rec)
	if rec.entity.valid then stop(rec, false) end
	if rec.proxy and rec.proxy.valid then write_output(rec, {}, "") end
end

--- `rec` gone: its proxy with it (unless another generator took it), its reasons forgotten
local function drop(st, id)
	local rec = st.gens[id]
	if not rec then return end
	st.gens[id], st.wired[id] = nil, nil
	fork_stop.forget(id)
	local p = rec.proxy
	if p and p.valid and st.proxies[p.unit_number] == id then
		st.proxies[p.unit_number] = nil
		p.destroy()
	end
end

local function find_proxies(entity)
	return entity.surface.find_entities_filtered{ name = PROXY, area = entity.selection_box, force = entity.force }
end

--- the generator `entity` gets its record and proxy: one standing in its box that has no live generator (of a
--- blueprint, or of the generator it replaced, whose settings it takes), else a new one. `tags`: blueprint tags.
local function attach(entity, tags)
	local st = state()
	local id = entity.unit_number
	local rec = st.gens[id]
	if rec and rec.proxy and rec.proxy.valid then
		if type(tags) == "table" and tags[TAG] then rec.s = clean_settings(tags[TAG]); rec.out = nil end
		return rec
	end
	local proxy, settings
	for _, p in pairs(find_proxies(entity)) do
		local owner_id = st.proxies[p.unit_number]
		local owner = owner_id and st.gens[owner_id]
		if owner_id == id or not (owner and owner.entity.valid) then
			proxy = p
			if owner and owner_id ~= id then
				settings = owner.s
				st.gens[owner_id], st.wired[owner_id] = nil, nil
				fork_stop.forget(owner_id)
			end
			st.orphans[p.unit_number] = nil
			break
		end
	end
	proxy = proxy or new_proxy(entity)
	if not proxy then return nil end
	proxy.destructible = false
	if not rec then
		rec = { entity = entity }
		st.gens[id] = rec
		st.reg[script.register_on_object_destroyed(entity)] = id
	end
	rec.proxy, rec.out = proxy, nil
	rec.s = (type(tags) == "table" and tags[TAG] and clean_settings(tags[TAG])) or rec.s or settings or default_settings()
	st.proxies[proxy.unit_number] = id
	if is_wired(proxy) then st.wired[id] = rec else write_output(rec, {}, "") end
	return rec
end

local function rec_of(entity)
	if not (entity and entity.valid) then return nil end
	local st = state()
	if entity.name == PROXY then
		local id = st.proxies[entity.unit_number]
		return id and st.gens[id]
	end
	if not names()[entity.name] then return nil end
	return st.gens[entity.unit_number] or attach(entity)
end

--------------------------------------------------------------------------------
--- Condition and output
--------------------------------------------------------------------------------

local function compare(a, cmp, b)
	if cmp == "<" then return a < b elseif cmp == ">" then return a > b elseif cmp == "=" then return a == b
	elseif cmp == "≥" then return a >= b elseif cmp == "≤" then return a <= b else return a ~= b end
end

local function value(p, sig)
	return p.get_signal(sig, RED, GREEN) or 0
end

function M.condition(p, c)
	local first = c.first
	if not first then return false end
	local b = c.constant or 0
	if c.second and not (c.second.type == "virtual" and WILDCARD[c.second.name]) then b = value(p, c.second) end
	local wild = first.type == "virtual" and WILDCARD[first.name]
	if wild then
		local sigs = p.get_signals(RED, GREEN) or {}
		if wild == "everything" then
			for _, s in pairs(sigs) do
				if not compare(s.count, c.comparator, b) then return false end
			end
			return true
		end
		for _, s in pairs(sigs) do
			if compare(s.count, c.comparator, b) then return true end
		end
		return false
	end
	return compare(value(p, first), c.comparator, b)
end

local function clamp(n)
	n = math.floor(n + 0.5)
	if n > 2147483647 then return 2147483647 end
	return n
end

--- the power of a generator in kW: a fluid generator's of the last tick; a burner generator has no such reading, so
--- its fuel energy (burning and in the slot) is compared with the last look's, times the burner's effectivity; a look
--- after fuel came in keeps the last value
local function power_kw(rec)
	local e = rec.entity
	if e.disabled_by_script then
		rec.fuel_j, rec.kw = nil, 0
		return 0
	end
	if e.type == "generator" then return e.energy_generated_last_tick * 60 / 1000 end
	local b = e.burner
	if not b then return 0 end
	local j = b.remaining_burning_fuel
	for _, it in pairs(e.get_fuel_inventory().get_contents()) do
		j = j + prototypes.item[it.name].fuel_value * it.count
	end
	local tick = game.tick
	if rec.fuel_j and tick > rec.fuel_tick and j <= rec.fuel_j then
		rec.kw = (rec.fuel_j - j) * e.prototype.burner_prototype.effectivity / (tick - rec.fuel_tick) * 60 / 1000
	end
	rec.fuel_j, rec.fuel_tick = j, tick
	return rec.kw or 0
end

local function output(rec)
	local e, s = rec.entity, rec.s
	local list, key = {}, {}
	local function add(sig, n)
		if n == 0 then return end
		list[#list + 1] = { sig, n }
		key[#key + 1] = sig.type .. "/" .. sig.name .. "/" .. (sig.quality or "") .. "=" .. n
	end
	if s.read_fuel then
		for _, inv in pairs({ e.get_fuel_inventory(), e.get_burnt_result_inventory() }) do
			for _, it in pairs(inv.get_contents()) do
				add({ type = "item", name = it.name, quality = it.quality }, it.count)
			end
		end
		if e.type == "generator" then
			local f = e.get_fluid(1)
			local seg = e.has_fluid_segment(1) and e.get_fluid_segment_fluid(1)
			if f then
				add({ type = "fluid", name = f.name }, clamp(seg and seg.name == f.name and seg.amount or f.amount))
			elseif seg and seg.amount > 0 then
				add({ type = "fluid", name = seg.name }, clamp(seg.amount))
			end
		end
	end
	if s.read_power then add(s.power_signal, clamp(power_kw(rec))) end
	write_output(rec, list, table.concat(key, ","))
end

--- one look at a wired generator: its condition and its output; unwired, it is let go
local function poll(st, id, rec)
	local e, p = rec.entity, rec.proxy
	if not e.valid then return drop(st, id) end
	if not (p and p.valid) then
		st.wired[id] = nil
		rec.proxy = nil
		stop(rec, false)
		return
	end
	if not is_wired(p) then
		st.wired[id] = nil
		return release(rec)
	end
	stop(rec, rec.s.enable and not M.condition(p, rec.s.cond))
	output(rec)
end

local apply

--- the slow look at every generator: wires connected since, a lost proxy
local function look(st, id, rec)
	local e, p = rec.entity, rec.proxy
	if not e.valid then return drop(st, id) end
	if not (p and p.valid) then
		rec.proxy = nil
		attach(e)
		return
	end
	if not st.wired[id] and is_wired(p) then
		st.wired[id] = rec
		poll(st, id, rec)
	end
end

--- the wires of proxy (or proxy ghost) `from` go to proxy `to`, and `from` goes
local function merge(from, to)
	for _, wid in pairs({ RED, GREEN }) do
		local c = from.get_wire_connector(wid, false)
		if c then
			local target = to.get_wire_connector(wid, true)
			for _, w in pairs(c.connections) do target.connect_to(w.target, false, w.origin) end
		end
	end
	from.destroy()
end

--- a proxy whose generator is not there yet: taken by the generator (one that has a proxy already gets its wires), or
--- gone with its ghost
local function orphan_look(st, unit, o)
	local p = o.proxy
	if not p.valid then st.orphans[unit] = nil return end
	local pos = p.position
	local area = { { pos.x - 0.01, pos.y - 0.01 }, { pos.x + 0.01, pos.y + 0.01 } }
	local gen = p.surface.find_entities_filtered{ type = GENERATOR_TYPES, area = area, force = p.force, limit = 1 }[1]
	if gen and names()[gen.name] then
		st.orphans[unit] = nil
		local rec = attach(gen)
		if rec and rec.proxy ~= p and rec.proxy.valid then
			merge(p, rec.proxy)
			apply(rec)
		end
		return
	end
	local ghost = p.surface.find_entities_filtered{ ghost_type = GENERATOR_TYPES, area = area, force = p.force, limit = 1 }[1]
	if ghost then
		o.since = game.tick
	elseif game.tick - o.since >= ORPHAN_TICKS then
		st.orphans[unit] = nil
		p.destroy()
	end
end

script.on_nth_tick(STEP_TICKS, function()
	local st = storage.fork_gencircuit
	if not st then return end
	batch.visit(st, "wired", POLL_TICKS, STEP_TICKS, function(id, rec) poll(st, id, rec) end)
	batch.visit(st, "gens", WIRE_TICKS, STEP_TICKS, function(id, rec) look(st, id, rec) end)
	batch.visit(st, "orphans", WIRE_TICKS, STEP_TICKS, function(unit, o) orphan_look(st, unit, o) end)
end)

--- a change of the settings takes effect at once
function apply(rec)
	rec.out = nil
	local st = state()
	local id = rec.entity.unit_number
	if rec.proxy and rec.proxy.valid and is_wired(rec.proxy) then
		st.wired[id] = rec
		poll(st, id, rec)
	else
		release(rec)
	end
end

--------------------------------------------------------------------------------
--- Built and removed
--------------------------------------------------------------------------------

--- a proxy's ghost (from a blueprint) is built at once; one placed on a proxy that stands already gives it its wires
local function build_proxy_ghost(ghost)
	local st = state()
	local pos, surface, force = ghost.position, ghost.surface, ghost.force
	local area = { { pos.x - 0.01, pos.y - 0.01 }, { pos.x + 0.01, pos.y + 0.01 } }
	local there = surface.find_entities_filtered{ name = PROXY, area = area, force = force, limit = 1 }[1]
	if there then
		merge(ghost, there)
		local id = st.proxies[there.unit_number]
		if id and st.gens[id] then apply(st.gens[id]) end
		return
	end
	local _, p = ghost.revive()
	if not (p and p.valid) then return end
	p.destructible = false
	st.orphans[p.unit_number] = { proxy = p, since = game.tick }
	orphan_look(st, p.unit_number, st.orphans[p.unit_number])
end

--- `tags`: the blueprint tags of a built ghost
function M.on_built(entity, tags)
	if not (entity and entity.valid) then return end
	if entity.name == "entity-ghost" then
		if entity.ghost_name == PROXY then build_proxy_ghost(entity) end
		return
	end
	if entity.name == PROXY then
		local st = state()
		if not st.proxies[entity.unit_number] then
			entity.destructible = false
			st.orphans[entity.unit_number] = { proxy = entity, since = game.tick }
			orphan_look(st, entity.unit_number, st.orphans[entity.unit_number])
		end
		return
	end
	if names()[entity.name] then
		local rec = attach(entity, tags)
		if rec then apply(rec) end
	end
end

--- a copy (clone) of a generator takes the source's settings
function M.on_entity_cloned(event)
	local src, dst = event.source, event.destination
	M.on_built(dst)
	if dst.valid and names()[dst.name] then
		local from, to = rec_of(src), rec_of(dst)
		if from and to then
			to.s = clean_settings(from.s)
			apply(to)
		end
	end
end

function M.on_object_destroyed(event)
	local st = storage.fork_gencircuit
	local id = st and st.reg[event.registration_number]
	if not id then return end
	st.reg[event.registration_number] = nil
	local rec = st.gens[id]
	if rec and not rec.entity.valid then drop(st, id) end
end

--- a turned or mirrored generator (a box that is not square turns with it): its proxy goes to the new corner
function M.on_turned(event)
	local e = event.entity
	if not (e and e.valid and names()[e.name]) then return end
	local rec = state().gens[e.unit_number]
	if rec and rec.proxy and rec.proxy.valid then rec.proxy.teleport(corner(e)) end
end

--- mining the proxy mines its generator (`player`: issue #651's stand-in for the event's player, devcheck)
function M.on_pre_mined(event, player)
	local e = event.entity
	if not (e and e.valid and e.name == PROXY) then return end
	local st = state()
	local id = st.proxies[e.unit_number]
	local rec = id and st.gens[id]
	player = player or (event.player_index and game.get_player(event.player_index))
	if rec and rec.entity.valid and player then
		st.proxies[e.unit_number] = nil
		rec.proxy = nil
		pcall(function() player.mine_entity(rec.entity, false) end)   -- (an inventory that is full: the proxy comes back on the next look)
	end
end

--- saves from before (and new generator prototypes): every generator gets its proxy; records of gone ones go
function M.on_configuration_changed()
	generator_names = nil
	local st = state()
	for id, rec in pairs(st.gens) do
		if not (rec.entity.valid and names()[rec.entity.name]) then
			if rec.entity.valid then release(rec) end
			drop(st, id)
		end
	end
	for unit, o in pairs(st.orphans) do
		if not o.proxy.valid then st.orphans[unit] = nil end
	end
	local list = {}
	for n, _ in pairs(names()) do list[#list + 1] = n end
	for _, surface in pairs(game.surfaces) do
		if #list > 0 then
			for _, e in pairs(surface.find_entities_filtered{ name = list }) do
				if not st.gens[e.unit_number] then attach(e) end
			end
		end
		--- proxies without a generator (a generator prototype that is gone)
		for _, p in pairs(surface.find_entities_filtered{ name = PROXY }) do
			if not st.proxies[p.unit_number] and not st.orphans[p.unit_number] then p.destroy() end
		end
	end
end

--------------------------------------------------------------------------------
--- Settings: paste, blueprints
--------------------------------------------------------------------------------

function M.on_entity_settings_pasted(event)
	local from, to = rec_of(event.source), rec_of(event.destination)
	if from and to then
		to.s = clean_settings(from.s)
		apply(to)
	elseif to then
		apply(to)   -- (a constant combinator's sections pasted onto the proxy: written again)
	end
end

--- a blueprint pasted over a built generator (a ghost keeps the tags itself)
function M.on_blueprint_settings_pasted(event)
	local e = event.entity
	if not (e and e.valid and e.type ~= "entity-ghost" and names()[e.name]) then return end
	local tags = event.tags
	local rec = attach(e)
	if rec then
		rec.s = clean_settings(type(tags) == "table" and tags[TAG] or nil)
		apply(rec)
	end
end

--- the settings of every generator as blueprint entity tag (default settings: none); `mapping` blueprint entity index ->
--- source entity
function M.tag_blueprint(bp, mapping)
	local st = storage.fork_gencircuit
	if not st then return end
	for index, e in pairs(mapping) do
		if e.valid and names()[e.name] then
			local rec = st.gens[e.unit_number]
			if rec and not is_default(rec.s) then bp.set_blueprint_entity_tag(index, TAG, rec.s) end
		end
	end
end

local function blueprint_usable(bp)
	if not (bp and bp.valid) then return false end
	if bp.object_name == "LuaRecord" then return true end
	return bp.valid_for_read and bp.is_blueprint
end

--- a new blueprint, or the blueprint of the copy and cut tools (as fork-ender.lua finds it)
function M.on_player_setup_blueprint(event)
	if not storage.fork_gencircuit then return end
	local player = game.get_player(event.player_index)
	local bp = event.record or event.stack
	if not blueprint_usable(bp) and player then bp = player.blueprint_to_setup end
	if not blueprint_usable(bp) and player then bp = player.cursor_stack end
	if not blueprint_usable(bp) then return end
	--- the mapping can be stale when another mod changed the blueprint: never break blueprinting
	pcall(function() M.tag_blueprint(bp, event.mapping.get()) end)
end

--------------------------------------------------------------------------------
--- The panel
--------------------------------------------------------------------------------

--- issue #875: the panel as a window of its own, for a generator without a window (type "generator": Factorio 2.1 opens
--- none for it, so no relative GUI can show)
local WINDOW = PANEL .. "window"

local function close_panels(player)
	for i = 1, #WINDOWS do
		local f = player.gui.relative[PANEL .. i]
		if f then f.destroy() end
	end
	local w = player.gui.screen and player.gui.screen[WINDOW]
	if w then w.destroy() end
end

--- issue #875: does the generator open a window of its own (a burner generator does, a fluid generator does not)
function M.has_window(entity)
	return entity.type ~= "generator"
end

local function comparator_index(cmp)
	for i, c in ipairs(COMPARATORS) do
		if c == cmp then return i end
	end
	return 1
end

--- the panel's elements in `frame` (its "inner" frame) for the settings `s`
local function add_inner(frame, s)
	local inner = frame.add{ type = "frame", name = "inner", direction = "vertical",
		style = "inside_shallow_frame_with_padding" }
	inner.add{ type = "checkbox", name = PREFIX .. "enable", state = s.enable,
		caption = { "gui-control-behavior-modes.enable-if" },
		tooltip = { "gui-control-behavior-modes.enable-if-description" } }
	local row = inner.add{ type = "flow", name = "condition", direction = "horizontal" }
	row.add{ type = "choose-elem-button", name = PREFIX .. "first", elem_type = "signal", signal = s.cond.first,
		enabled = s.enable }
	row.add{ type = "drop-down", name = PREFIX .. "comparator", items = COMPARATORS,
		selected_index = comparator_index(s.cond.comparator), enabled = s.enable,
		style = "circuit_condition_comparator_dropdown" }
	row.add{ type = "choose-elem-button", name = PREFIX .. "second", elem_type = "signal", signal = s.cond.second,
		enabled = s.enable, tooltip = { "fork-gencircuit.second-tooltip" } }
	row.add{ type = "textfield", name = PREFIX .. "constant", text = tostring(s.cond.constant or 0), numeric = true,
		allow_negative = true, enabled = s.enable and s.cond.second == nil, style = "very_short_number_textfield" }
	inner.add{ type = "line", name = "line" }
	inner.add{ type = "checkbox", name = PREFIX .. "read-fuel", state = s.read_fuel,
		caption = { "fork-gencircuit.read-fuel" }, tooltip = { "fork-gencircuit.read-fuel-description" } }
	local prow = inner.add{ type = "flow", name = "power", direction = "horizontal" }
	prow.add{ type = "checkbox", name = PREFIX .. "read-power", state = s.read_power,
		caption = { "fork-gencircuit.read-power" }, tooltip = { "fork-gencircuit.read-power-description" } }
	prow.add{ type = "choose-elem-button", name = PREFIX .. "power-signal", elem_type = "signal",
		signal = s.power_signal, enabled = s.read_power }
end

--- one panel per window type it may sit at; returns the panels
function M.open_panel(player, rec)
	close_panels(player)
	local e = rec.entity
	local frames = {}
	for i, window in ipairs(WINDOWS) do
		local frame = player.gui.relative.add{ type = "frame", name = PANEL .. i, direction = "vertical",
			caption = { "gui-control-behavior.circuit-connection" },
			anchor = { gui = window, position = defines.relative_gui_position.right, name = e.name } }
		add_inner(frame, rec.s)
		frames[i] = frame
	end
	state().open[player.index] = e.unit_number
	return frames
end

--- issue #875: the panel as a window of its own (title bar with the generator's name, drag and close), opened as the
--- player's opened GUI so E and Escape close it; returns the window
function M.open_window(player, rec)
	close_panels(player)
	local e = rec.entity
	local frame = player.gui.screen.add{ type = "frame", name = WINDOW, direction = "vertical" }
	local bar = frame.add{ type = "flow", name = "titlebar", direction = "horizontal" }
	bar.drag_target = frame
	bar.add{ type = "label", name = "title", style = "frame_title", ignored_by_interaction = true,
		caption = { "", { "gui-control-behavior.circuit-connection" }, ": ", e.localised_name } }
	local drag = bar.add{ type = "empty-widget", name = "drag", style = "draggable_space_header" }
	drag.drag_target = frame
	drag.style.horizontally_stretchable = true
	drag.style.height = 24
	drag.style.minimal_width = 24
	bar.add{ type = "sprite-button", name = WINDOW .. "-close", style = "close_button", sprite = "utility/close",
		tooltip = { "gui.close-instruction" } }
	add_inner(frame, rec.s)
	frame.auto_center = true
	state().open[player.index] = e.unit_number
	player.opened = frame
	return frame
end

function M.on_gui_opened(event, player)
	local e = event.entity
	if not (e and e.valid) then return end
	player = player or game.get_player(event.player_index)
	if not player then return end
	if e.name == PROXY then
		--- the proxy's window is the generator's; a generator without a window (issue #875) gets the panel as one, as the
		--- panel beside a window only while a wire is connected
		local rec = rec_of(e)
		if not (rec and rec.entity.valid) then return end
		if M.has_window(rec.entity) then
			player.opened = rec.entity
		else
			player.opened = nil
			if is_wired(e) then M.open_window(player, rec) end
		end
		return
	end
	if not names()[e.name] then return end
	local rec = rec_of(e)
	if not (rec and rec.proxy and rec.proxy.valid) then return end
	if not is_wired(rec.proxy) then
		close_panels(player)
		return
	end
	M.open_panel(player, rec)
end

function M.on_gui_closed(event)
	local player = game.get_player(event.player_index)
	if player then close_panels(player) end
	if storage.fork_gencircuit then storage.fork_gencircuit.open[event.player_index] = nil end
end

--- issue #875: a click on a generator without a window (the game's "open" control with the generator selected) opens
--- the panel as a window; the window's close button
--- (`stand_in`: a stand-in player of the tests, which has no cursor and reaches everything; a LuaPlayer errors on a key it
--- does not have, so the flag cannot be read from it)
function M.on_open_input(event, stand_in_player)
	local player = stand_in_player or game.get_player(event.player_index)
	if not player then return end
	local e = player.selected
	if not (e and e.valid and names()[e.name] and not M.has_window(e)) then return end
	if not stand_in_player then
		if player.cursor_stack and player.cursor_stack.valid_for_read or player.cursor_ghost then return end
		if not player.can_reach_entity(e) then return end
	end
	local rec = rec_of(e)
	if rec and rec.proxy and rec.proxy.valid and is_wired(rec.proxy) then M.open_window(player, rec) end
end

function M.on_gui_click(event)
	local el = event.element
	if not (el and el.valid and el.name == WINDOW .. "-close") then return end
	local player = game.get_player(event.player_index)
	if player and player.opened == el.parent.parent then player.opened = nil end
	if el.valid then
		local w = el.parent.parent
		if w and w.valid then w.destroy() end
	end
end

--- the panel's elements of a player (all panels: one per window type), by element name
local function panel_elements(player, name)
	local out = {}
	local frames = {}
	for i = 1, #WINDOWS do frames[#frames + 1] = player.gui.relative[PANEL .. i] end
	frames[#frames + 1] = player.gui.screen and player.gui.screen[WINDOW]      -- (issue #875)
	for _, f in pairs(frames) do
		if f and f.valid then
			local inner = f.inner
			local el = inner[name] or inner.condition[name] or inner.power[name]
			if el then out[#out + 1] = el end
		end
	end
	return out
end

--- an element of the panel changed (a real one or issue #651's stand-in); `player` its player
function M.changed(player, el)
	if not (el and el.valid and el.name and el.name:sub(1, #PREFIX) == PREFIX) then return end
	local st = storage.fork_gencircuit
	local id = st and st.open[player.index]
	local rec = id and st.gens[id]
	if not (rec and rec.entity.valid) then return end
	local s, n = rec.s, el.name:sub(#PREFIX + 1)
	if n == "enable" then s.enable = el.state
	elseif n == "first" then s.cond.first = signal_or_nil(el.elem_value)
	elseif n == "comparator" then s.cond.comparator = COMPARATORS[el.selected_index] or "<"
	elseif n == "second" then s.cond.second = signal_or_nil(el.elem_value)
	elseif n == "constant" then
		local k = tonumber(el.text)
		s.cond.constant = k and math.max(-2147483648, math.min(2147483647, math.floor(k))) or 0
	elseif n == "read-fuel" then s.read_fuel = el.state
	elseif n == "read-power" then s.read_power = el.state
	elseif n == "power-signal" then
		s.power_signal = signal_or_nil(el.elem_value) or DEFAULT_POWER_SIGNAL
		if not el.elem_value then el.elem_value = s.power_signal end
	else return end
	--- the panels of the other window types and the enabled state of the condition's elements
	for _, x in pairs(panel_elements(player, PREFIX .. "first")) do x.enabled = s.enable end
	for _, x in pairs(panel_elements(player, PREFIX .. "comparator")) do x.enabled = s.enable end
	for _, x in pairs(panel_elements(player, PREFIX .. "second")) do x.enabled = s.enable end
	for _, x in pairs(panel_elements(player, PREFIX .. "constant")) do x.enabled = s.enable and s.cond.second == nil end
	for _, x in pairs(panel_elements(player, PREFIX .. "power-signal")) do x.enabled = s.read_power end
	apply(rec)
end

function M.on_gui_event(event)
	local player = game.get_player(event.player_index)
	if player then M.changed(player, event.element) end
end

--------------------------------------------------------------------------------
--- Remote (devcheck)
--------------------------------------------------------------------------------

remote.add_interface("fork-generator-circuit", {
	settings = function(entity)
		local rec = rec_of(entity)
		return rec and rec.s
	end,
	set_settings = function(entity, s)
		local rec = rec_of(entity)
		if not rec then return false end
		rec.s = clean_settings(s)
		apply(rec)
		return true
	end,
	proxy = function(entity)
		local rec = rec_of(entity)
		return rec and rec.proxy
	end,
	--- the generator's look right now (the tests do not wait for the round)
	poll = function(entity)
		local rec = rec_of(entity)
		if not rec then return nil end
		local st = state()
		look(st, entity.unit_number, rec)
		if st.wired[entity.unit_number] then poll(st, entity.unit_number, rec) end
		return { wired = st.wired[entity.unit_number] ~= nil, stopped = rec.stopped == true }
	end,
	--- whether the generator is polled (wired) and how many records, proxies and orphans there are
	counts = function()
		local st = state()
		return { gens = table_size(st.gens), wired = table_size(st.wired), orphans = table_size(st.orphans),
			proxies = table_size(st.proxies) }
	end,
	tag_blueprint = function(bp, mapping) M.tag_blueprint(bp, mapping) end,
	paste = function(source, destination) M.on_entity_settings_pasted{ source = source, destination = destination } end,
	--- a generator as in a save from before: no record, no proxy
	forget = function(entity)
		local st = state()
		local rec = st.gens[entity.unit_number]
		if rec and rec.proxy and rec.proxy.valid then
			st.proxies[rec.proxy.unit_number] = nil
			rec.proxy.destroy()
		end
		st.gens[entity.unit_number], st.wired[entity.unit_number] = nil, nil
	end,
	has_record = function(entity) return state().gens[entity.unit_number] ~= nil end,
	--- Task-Ingame #872: a build event with blueprint tags (a player's build raises on_built_entity with them); a proxy mined by
	--- a stand-in player of index `index` with `character` (its inventory decides whether the generator can be mined)
	built = function(entity, tags) M.on_built(entity, tags) end,
	pre_mined = function(proxy, index, character) M.on_pre_mined({ entity = proxy }, stand_in.player(index, character)) end,
	--- Task-Ingame #872: the anchors of the panels `entity`'s window gets (one per window type), for a stand-in player
	panel_anchors = function(entity, index)
		local rec = rec_of(entity)
		if not rec then return nil end
		local player = stand_in.player(index, nil)
		local out = {}
		for i, f in ipairs(M.open_panel(player, rec)) do out[i] = f.anchor end
		close_panels(player)
		state().open[index] = nil
		return out
	end,
	--- issue #875: a stand-in player of index `index` opens `entity`'s circuit panel by a click on its connection (`via`
	--- "proxy") or on the generator ("click"), then changes elements as stand_in_panel does: { window (the window of its
	--- own opened), opened (the window is the player's opened GUI), entity (the generator is the opened GUI), relative
	--- (relative panels), title, s (the settings after) }
	stand_in_window = function(entity, index, via, changes)
		local rec = rec_of(entity)
		if not rec then return nil end
		local player = stand_in.player(index, nil)
		if via == "proxy" then
			M.on_gui_opened({ entity = rec.proxy }, player)
		else
			player.selected = entity
			M.on_open_input({}, player)
		end
		local w = player.gui.screen[WINDOW]
		local out = { window = w ~= nil, opened = w ~= nil and player.opened == w, entity = player.opened == entity,
			relative = #player.gui.relative.children, title = w and w.titlebar.title.caption }
		if w then
			for _, c in pairs(changes or {}) do
				local inner = w.inner
				local el = inner[PREFIX .. c[1]] or inner.condition[PREFIX .. c[1]] or inner.power[PREFIX .. c[1]]
				if el then
					el[c[2]] = c[3]
					M.changed(player, el)
				end
			end
		end
		out.s = rec.s
		close_panels(player)
		state().open[index] = nil
		return out
	end,
	configuration_changed = function() M.on_configuration_changed() end,
	turned = function(entity) M.on_turned{ entity = entity } end,
	--- issue #651: a stand-in player of index `index` opens `entity`'s panel and changes elements: `changes` is a list
	--- of { name, field, value } (e.g. { "enable", "state", true }); returns the settings after
	stand_in_panel = function(entity, index, changes)
		local rec = rec_of(entity)
		if not rec then return nil end
		local player = stand_in.player(index, nil)
		local frames = M.open_panel(player, rec)
		for _, c in pairs(changes or {}) do
			local inner = frames[1].inner
			local el = inner[PREFIX .. c[1]] or inner.condition[PREFIX .. c[1]] or inner.power[PREFIX .. c[1]]
			if el then
				el[c[2]] = c[3]
				M.changed(player, el)
			end
		end
		close_panels(player)
		state().open[index] = nil
		return rec.s
	end,
})

return M
