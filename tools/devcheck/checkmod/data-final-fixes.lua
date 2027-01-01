--- Dumps the final prototype state into the log for tools/devcheck/devcheck.py.
--- Every section is framed by DEVCHECK-<NAME>-BEGIN / -END lines, one tab-separated row per line.
local function section(name, rows)
	log("DEVCHECK-" .. name .. "-BEGIN\n" .. table.concat(rows, "\n") .. "\nDEVCHECK-" .. name .. "-END")
end
local function names(list)
	local t = {}
	for _, x in pairs(list or {}) do
		if type(x) == "table" then t[#t + 1] = (x.type or "item") .. ":" .. (x.name or x[1]) else t[#t + 1] = tostring(x) end
	end
	return table.concat(t, ",")
end

--- R recipe category enabled ingredients results hidden hide_from_player_crafting subgroup group
--- C crafter type categories fluid_in fluid_out ingredient_count
--- I item type place_result uses spoil_ticks | F fluid | T tech prereqs unlocks science trigger enabled count
---   (uses, issue #547: what an item does besides being an ingredient: fuel, tile, equipment, plant; spoil_ticks, issue
---   #602: 0 for an item that does not spoil)
--- M resource result results category | O offshore-pump fluid
local dump = {}
local function D(...) dump[#dump + 1] = table.concat({ ... }, "\t") end
--- subgroup and tab of a recipe as the crafting menu shows it (without subgroup: the main product's)
local function product_proto(n)
	if data.raw.fluid[n] then return data.raw.fluid[n] end
	for t, _ in pairs(defines.prototypes.item) do
		if data.raw[t] and data.raw[t][n] then return data.raw[t][n] end
	end
end
local function recipe_subgroup(r)
	if r.subgroup then return r.subgroup end
	local main = r.main_product
	if (not main or main == "") and r.results and #r.results == 1 then main = r.results[1].name end
	local p = main and main ~= "" and product_proto(main)
	if not p then return "other" end
	return p.subgroup or (p.type == "fluid" and "fluid" or "other")
end
for n, r in pairs(data.raw.recipe) do
	local sg = recipe_subgroup(r)
	local g = data.raw["item-subgroup"][sg] and data.raw["item-subgroup"][sg].group or "other"
	D("R", n, table.concat(r.categories or { "crafting" }, ","), tostring(r.enabled ~= false), names(r.ingredients), names(r.results),
		tostring(r.hidden == true), tostring(r.hide_from_player_crafting == true), sg, g, r.icon or "")
end
for _, t in pairs({ "assembling-machine", "furnace", "rocket-silo", "character" }) do
	for n, e in pairs(data.raw[t] or {}) do
		local fi, fo = 0, 0
		for _, fb in pairs(e.fluid_boxes or {}) do
			if fb.production_type == "input" or fb.production_type == "input-output" then fi = fi + 1 end
			if fb.production_type == "output" then fo = fo + 1 end
		end
		-- the item ingredients a recipe may have here (fluids do not count); the engine's default is 65535
		D("C", n, t, table.concat(e.crafting_categories or {}, ","), fi, fo, e.ingredient_count or 65535)
	end
end
for t, _ in pairs(defines.prototypes.item) do
	for n, it in pairs(data.raw[t] or {}) do
		local uses = {}
		if it.fuel_value and not tostring(it.fuel_value):match("^0*%.?0*%a*$") then uses[#uses + 1] = "fuel" end
		if it.place_as_tile then uses[#uses + 1] = "tile" end
		if it.place_as_equipment_result then uses[#uses + 1] = "equipment" end
		if it.plant_result then uses[#uses + 1] = "plant" end
		D("I", n, t, it.place_result or "", table.concat(uses, ","), tostring(it.spoil_ticks or 0))
	end
end
for n, _ in pairs(data.raw.fluid) do D("F", n) end
for n, tech in pairs(data.raw.technology) do
	local eff, ing = {}, {}
	for _, e in pairs(tech.effects or {}) do if e.type == "unlock-recipe" then eff[#eff + 1] = e.recipe end end
	if tech.unit then for _, i in pairs(tech.unit.ingredients or {}) do ing[#ing + 1] = i[1] or i.name end end
	local trig = tech.research_trigger and serpent.line(tech.research_trigger) or ""
	D("T", n, table.concat(tech.prerequisites or {}, ","), table.concat(eff, ","), table.concat(ing, ","), trig,
		tostring(tech.enabled ~= false and not tech.hidden), tostring(tech.unit and tech.unit.count or ""))
end
for n, e in pairs(data.raw.resource) do
	local m = e.minable or {}
	D("M", n, m.result or "", names(m.results), e.category or "basic-solid")
end
--- P resource planet technology (issue #501): the resources a planet's map generation places and the technology that
--- reaches the planet (FORK_ORE_VEINS of 163; "" for Nauvis and any planet without one: from the start)
for pname, planet in pairs(data.raw.planet or {}) do
	local mgs = planet.map_gen_settings
	local ent = mgs and mgs.autoplace_settings and mgs.autoplace_settings.entity
	local tech = ""
	for dim, p in pairs(FORK_ORE_VEINS and FORK_ORE_VEINS.planets or {}) do
		if p == pname then tech = (FORK_ORE_VEINS.techs or {})[dim] or "" end
	end
	for name in pairs(ent and ent.settings or {}) do
		if data.raw.resource[name] then D("P", name, pname, tech) end
	end
end
for n, e in pairs(data.raw["offshore-pump"] or {}) do D("O", n, e.fluid or "") end
--- B item burnt_result fuel_categories | U entity fuel_categories (burners: a fuel's burnt result comes out of them)
for t, _ in pairs(defines.prototypes.item) do
	for n, it in pairs(data.raw[t] or {}) do
		if it.burnt_result and it.fuel_categories then D("B", n, it.burnt_result, table.concat(it.fuel_categories, ",")) end
	end
end
for t, _ in pairs(defines.prototypes.entity) do
	for n, e in pairs(data.raw[t] or {}) do
		for _, src in pairs({ e.energy_source, e.burner }) do
			if type(src) == "table" and src.type == "burner" and (src.burnt_inventory_size or 0) > 0 then
				D("U", n, table.concat(src.fuel_categories or { "chemical" }, ","))
			end
		end
	end
end
--- K recipe item: the mold or lens a recipe needs in the machine's module slot, not as an ingredient
--- (prototypes/150-fork-molds.lua, issue #316; absent in older versions)
local md = data.raw["mod-data"] and data.raw["mod-data"]["fork-mold-recipes"]
for n, item in pairs(md and md.data or {}) do D("K", n, item) end
section("DUMP", dump)

--- Issue #91: the Gregtorio recipes that stay locked on purpose (FORK_RECIPES_LOCKED in
--- prototypes/142-fork-recipe-unlocks.lua; absent in older versions)
local lk = {}
for name, reason in pairs(FORK_RECIPES_LOCKED or {}) do lk[#lk + 1] = name .. "\t" .. reason end
section("LOCKEDOK", lk)

--- Issue #237: the causes of recipes unlocked before their technology's science can make them, kept on purpose
--- (FORK_UNLOCK_GAPS in prototypes/142-fork-recipe-unlocks.lua, "<technology>:<cause>" -> reason; absent in older versions)
local ug = {}
for key, reason in pairs(FORK_UNLOCK_GAPS or {}) do ug[#ug + 1] = key .. "\t" .. reason end
section("UNLOCKGAPOK", ug)

--- Issue #252: items a technology's recipes take that its prerequisites do not make yet, kept on purpose
--- (FORK_UNLOCK_TREE_GAPS in prototypes/142-fork-recipe-unlocks.lua, "<technology>:<item>" -> reason; absent in older versions)
local ut = {}
for key, reason in pairs(FORK_UNLOCK_TREE_GAPS or {}) do ut[#ut + 1] = key .. "\t" .. reason end
section("UNLOCKTREEOK", ut)

--- Issue #556: machines a technology unlocks before any recipe they can run, kept on purpose
--- (FORK_MACHINES_BEFORE_RECIPES in prototypes/142-fork-recipe-unlocks.lua, "<technology>:<machine>" -> reason; absent in
--- older versions)
local me = {}
for key, reason in pairs(FORK_MACHINES_BEFORE_RECIPES or {}) do me[#me + 1] = key .. "\t" .. reason end
section("MACHINEEARLYOK", me)

--- Issue #560: recipes with the same inputs in a furnace machine's categories, kept on purpose (FORK_FURNACE_SAME_INPUTS in
--- prototypes/101-fork-machines.lua, "<recipe>+<recipe>" -> { wins = <recipe>, reason = ... }; absent in older versions)
local fs = {}
for key, v in pairs(FORK_FURNACE_SAME_INPUTS or {}) do fs[#fs + 1] = key .. "\t" .. tostring(v.wins) .. "\t" .. tostring(v.reason) end
section("FURNACESAMEOK", fs)

--- Issue #571: steam macerator copies that come with a technology of a higher science than Steam Macerator although their
--- input is there at its science, kept on purpose (FORK_STEAM_LATE in prototypes/101-fork-machines.lua, recipe -> reason;
--- absent in older versions)
local sl = {}
for name, reason in pairs(FORK_STEAM_LATE or {}) do sl[#sl + 1] = name .. "\t" .. reason end
section("STEAMLATEOK", sl)

--- Issue #841: every steam macerator copy with its results and its LV recipe's main product and results, each result as
--- name:amount:amount_min:amount_max:probability:independent_probability:extra_count_fraction ("" when unset), joined by ";"
local sf = {}
local function stacks(list)
	local t = {}
	for _, x in ipairs(list or {}) do
		local f = {}
		for i, k in ipairs({ "name", "amount", "amount_min", "amount_max", "probability", "independent_probability",
				"extra_count_fraction" }) do
			f[i] = x[k] == nil and "" or tostring(x[k])
		end
		t[#t + 1] = table.concat(f, ":")
	end
	return table.concat(t, ";")
end
for name, r in pairs(data.raw.recipe) do
	local cats = r.categories or { r.category }
	if #cats == 1 and cats[1] == "steam-macerator-recipes" then
		local o = name:sub(1, 6) == "steam-" and data.raw.recipe[name:sub(7)] or nil
		sf[#sf + 1] = table.concat({ name, o and (o.main_product or "") or "?", stacks(o and o.results), stacks(r.results) }, "\t")
	end
end
table.sort(sf)
section("STEAMFIRST", sf)

--- Issue #586: technologies that make a nugget by an ore form's furnace recipe before any nugget -> ingot recipe, kept on
--- purpose (FORK_NUGGETS_BEFORE_INGOTS in prototypes/101-fork-machines.lua, "<technology>:<nugget>" -> reason; absent in
--- older versions)
local ni = {}
for key, reason in pairs(FORK_NUGGETS_BEFORE_INGOTS or {}) do ni[#ni + 1] = key .. "\t" .. reason end
section("NUGGETINGOTOK", ni)

--- Issue #564: steam per second of the boilers and steam machines (FORK_STEAM_RATES of prototypes/fork-steam-rates.lua);
--- one row per entity: name, kind (boiler, solar, uses), fluid, rate, Small Coal Boilers or "", then whether the line is in
--- the entity's description and in its items' ("entity", "items": the ones that lack it), then a boiler's watts (issue
--- #593, "" for the others) (absent in older versions)
local sr = {}
local function has_line(p) return p and serpent.line(p.localised_description or ""):find("fork%-steam%.") ~= nil end
for name, s in pairs(FORK_STEAM_RATES or {}) do
	local e = s.type and data.raw[s.type] and data.raw[s.type][name]
	local lacking = {}
	for _, kind in pairs({ "item", "item-with-entity-data" }) do
		for iname, it in pairs(data.raw[kind] or {}) do
			if it.place_result == name and s.line ~= false and not has_line(it) then lacking[#lacking + 1] = iname end
		end
	end
	sr[#sr + 1] = table.concat({ name, s.kind, s.fluid, tostring(s.rate), s.boilers and tostring(s.boilers) or "",
		(s.line == false and "game") or (has_line(e) and "entity") or "-", table.concat(lacking, ","),
		s.watts and tostring(s.watts) or "" }, "\t")
end
section("STEAMRATES", sr)

--- Issue #593: the boiler output setting (FORK_BOILER_OUTPUT of prototypes/fork-boiler-output.lua): a row with the factor,
--- then one per entity: name, "changed" or "left", its kind or the reason (absent in older versions)
local bo = {}
if FORK_BOILER_OUTPUT then
	bo[1] = "factor\t" .. tostring(FORK_BOILER_OUTPUT.factor)
	for name, what in pairs(FORK_BOILER_OUTPUT.changed) do bo[#bo + 1] = name .. "\tchanged\t" .. what end
	for name, why in pairs(FORK_BOILER_OUTPUT.left_out) do bo[#bo + 1] = name .. "\tleft\t" .. why end
end
section("BOILEROUTPUT", bo)

--- Issue #889: every recipe that makes steam or superheated steam in an electric machine: machine, recipe, fluid, the
--- power the craft draws (J, the machine's energy_usage x time / speed), the power the best generator gets out of the steam
--- (J, less the steam that goes in), that generator. A generator's share is its effectivity of the fluid's fuel_value; a
--- turbine that gives another steam back (145's high pressure one, mod data `fork-power`: cooled, ratio) counts what the
--- best generator gets out of that one too.
local sp = {}
do
	local energy = require("util").parse_energy
	local STEAM = { steam = true, ["superheated-steam"] = true }
	local md = data.raw["mod-data"] and data.raw["mod-data"]["fork-power"]
	md = md and md.data or {}
	local best = {}
	local function worth(fluid, depth)
		local f = data.raw.fluid[fluid]
		if not f or not f.fuel_value or depth > 3 then return 0, "-" end
		if best[fluid] then return best[fluid][1], best[fluid][2] end
		local top, by = 0, "-"
		for name, g in pairs(data.raw.generator or {}) do
			local filter = g.fluid_box and g.fluid_box.filter
			local burns = filter == fluid
			if not filter then
				burns = (md.fuels or {})[name] == nil
				for _, x in pairs((md.fuels or {})[name] or {}) do if x == fluid then burns = true end end
			end
			if g.burns_fluid and burns then
				local j, back = energy(f.fuel_value) * (g.effectivity or 1), nil
				for _, t in pairs(md.turbines or {}) do if t == name then back = (md.cooled or {})[fluid] end end
				if back and STEAM[back] then j = j + ((md.ratio or {})[fluid] or 1) * worth(back, depth + 1) end
				if j > top then top, by = j, name end
			end
		end
		best[fluid] = { top, by }
		return top, by
	end
	for fluid in pairs(STEAM) do
		local j, by = worth(fluid, 0)
		sp[#sp + 1] = table.concat({ "#worth", fluid, string.format("%.6g", j), by }, "\t")
	end
	local by_category = {}
	for rname, r in pairs(data.raw.recipe) do
		local j, made = 0, nil
		for _, x in pairs(r.results or {}) do
			if x.type == "fluid" and STEAM[x.name] then
				j = j + (x.amount or x.amount_max or 0) * (x.independent_probability or 1) * worth(x.name, 0)
				made = made or x.name
			end
		end
		for _, x in pairs(made and r.ingredients or {}) do
			if x.type == "fluid" and STEAM[x.name] then j = j - (x.amount or 0) * worth(x.name, 0) end
		end
		if made then
			for _, c in pairs(r.categories or { "crafting" }) do
				by_category[c] = by_category[c] or {}
				table.insert(by_category[c], { rname, made, j, r.energy_required or 0.5 })
			end
		end
	end
	for _, t in pairs({ "assembling-machine", "furnace" }) do
		for name, m in pairs(data.raw[t] or {}) do
			if m.energy_source and m.energy_source.type == "electric" then
				local seen = {}
				for _, c in pairs(m.crafting_categories or {}) do
					for _, r in pairs(by_category[c] or {}) do
						if not seen[r[1]] and (not m.fixed_recipe or m.fixed_recipe == "" or m.fixed_recipe == r[1]) then
							seen[r[1]] = true
							--- (parse_energy gives a power as the energy of a tick)
							local cost = energy(m.energy_usage) * 60 * r[4] / (m.crafting_speed or 1)
							local _, by = worth(r[2], 0)
							sp[#sp + 1] = table.concat({ name, r[1], r[2], string.format("%.6g", cost),
								string.format("%.6g", r[3]), by }, "\t")
						end
					end
				end
			end
		end
	end
end
section("STEAMPOWER", sp)
--- the recipes whose steam comes from the chemicals that go in (FORK_STEAM_POWER_OK of prototypes/101-fork-machines.lua)
local spk = {}
for name, reason in pairs(FORK_STEAM_POWER_OK or {}) do spk[#spk + 1] = name .. "\t" .. reason end
section("STEAMPOWEROK", spk)

--- Issue #126: the recipes of items only the crafting table, the ME Molecular Assembler or the hand can make, on purpose
--- (FORK_RECIPES_TABLE_ONLY in prototypes/148-fork-gtnh-table-items.lua; absent in older versions)
local tk = {}
for name, reason in pairs(FORK_RECIPES_TABLE_ONLY or {}) do tk[#tk + 1] = name .. "\t" .. reason end
section("TABLEONLYOK", tk)

--- Issue #547: the items whose only use is a technology's craft-item trigger, on purpose (FORK_TRIGGER_ONLY_ITEMS in
--- prototypes/100-fork-fixes.lua; absent in older versions)
local to = {}
for name, reason in pairs(FORK_TRIGGER_ONLY_ITEMS or {}) do to[#to + 1] = name .. "\t" .. reason end
section("TRIGGERONLYOK", to)

--- Issues #894, #895, #897: rules about vanilla things Gregtorio must not break, read by check_vanilla_ways.
--- CONTAINERS name, fast_replaceable_group, circuit_wire_max_distance: the chests a player can place (not hidden)
--- CURSORITEMS name, type and flags before Gregtorio (FORK_CURSOR_ITEMS), type and flags after the load ("" when gone)
--- SHORTCUTS name, technology, its state (ok, missing, disabled) | PLANETS name, number of its main tracks
--- VANILLAWAYSOK rule, name, reason: the allow-lists of prototypes/100-fork-fixes.lua
local cont, cur, short, plan, ways = {}, {}, {}, {}, {}
local placeable = {}
for t in pairs(defines.prototypes.item) do
	for _, it in pairs(data.raw[t] or {}) do
		if it.place_result and not it.hidden then placeable[it.place_result] = true end
	end
end
for name, c in pairs(data.raw.container or {}) do
	if placeable[name] and not c.hidden then
		cont[#cont + 1] = name .. "\t" .. (c.fast_replaceable_group or "") .. "\t" .. tostring(c.circuit_wire_max_distance or 0)
	end
end
for name, old in pairs(FORK_CURSOR_ITEMS or {}) do
	local now, flags = "", ""
	for t in pairs(defines.prototypes.item) do
		local it = data.raw[t] and data.raw[t][name]
		if it then now, flags = t, table.concat(it.flags or {}, ",") end
	end
	cur[#cur + 1] = table.concat({ name, old.type, old.flags, now, flags }, "\t")
end
for name, s in pairs(data.raw.shortcut or {}) do
	local t = s.technology_to_unlock
	if t then
		local tech = data.raw.technology[t]
		short[#short + 1] = name .. "\t" .. t .. "\t"
			.. (not tech and "missing" or (tech.enabled == false or tech.hidden) and "disabled" or "ok")
	end
end
for name in pairs(data.raw.planet or {}) do
	local n = 0
	for _, s in pairs(data.raw["ambient-sound"] or {}) do
		for _, p in pairs(s.track_type == "main-track" and s.planets or {}) do if p == name then n = n + 1 end end
	end
	plan[#plan + 1] = name .. "\t" .. n
end
for name, why in pairs(FORK_CONTAINERS_PLAIN or {}) do ways[#ways + 1] = "container\t" .. name .. "\t" .. why end
for name, why in pairs(FORK_SHORTCUTS_LOCKED or {}) do ways[#ways + 1] = "shortcut\t" .. name .. "\t" .. why end
section("CONTAINERS", cont)
section("CURSORITEMS", cur)
section("SHORTCUTS", short)
section("PLANETS", plan)
section("VANILLAWAYSOK", ways)

--- Issue #898: ARMORS armor, width, height and categories of its grid, flies (true/false), its pictures (walk, fly, corpse)
--- EQUIPMENT item, width, height and categories of the equipment it places
local arm, equ = {}, {}
for name, a in pairs(data.raw.armor or {}) do
	local grid = a.equipment_grid and data.raw["equipment-grid"][a.equipment_grid]
	local pics = {}
	for _, set in pairs(data.raw.character.character.animations or {}) do
		for _, n in pairs(set.armors or {}) do
			if n == name then
				pics[#pics + 1] = "walk"
				if set.idle_with_gun_in_air and set.take_off and set.landing then pics[#pics + 1] = "fly" end
			end
		end
	end
	if data.raw["character-corpse"]["character-corpse"].armor_picture_mapping[name] then pics[#pics + 1] = "corpse" end
	arm[#arm + 1] = table.concat({ name, grid and grid.width or 0, grid and grid.height or 0,
		grid and table.concat(grid.equipment_categories, ",") or "", tostring(a.provides_flight == true), table.concat(pics, ",") }, "\t")
end
local equipments = {}
for t in pairs(defines.prototypes.equipment) do for n, e in pairs(data.raw[t] or {}) do equipments[n] = e end end
for t in pairs(defines.prototypes.item) do
	for _, it in pairs(data.raw[t] or {}) do
		local e = it.place_as_equipment_result and equipments[it.place_as_equipment_result]
		if e then
			equ[#equ + 1] = table.concat({ it.name, e.shape.width, e.shape.height, table.concat(e.categories, ",") }, "\t")
		end
	end
end
section("ARMORS", arm)
section("EQUIPMENT", equ)

--- Issue #616: the machines GT overclocking changed (prototypes/fork-gt-overclocking.lua) with their factor, and every
--- electric crafting machine with its crafting speed (and, issue #864, its tier's speed: a multiblock's crafting speed holds
--- GT's parallels, FORK_MACHINE_TIER_SPEED); the first row says whether the setting is on (absent in older versions)
local oc = {}
if FORK_GT_OVERCLOCKING then
	oc[1] = "setting\t" .. tostring(FORK_GT_OVERCLOCKING.on)
	for _, t in pairs({ "assembling-machine", "furnace" }) do
		for name, e in pairs(data.raw[t] or {}) do
			if e.energy_source and e.energy_source.type == "electric" then
				oc[#oc + 1] = name .. "\t" .. tostring(e.crafting_speed or 1) .. "\t" .. tostring(FORK_GT_OVERCLOCKING.changed[name] or 1)
					.. "\t" .. tostring((FORK_MACHINE_TIER_SPEED or {})[name] or e.crafting_speed or 1)
			end
		end
	end
end
section("OVERCLOCK", oc)

--- Issue #867: the IV industrial multiblocks of prototypes/101-fork-machines.lua section 4 (FORK_IV_MULTIBLOCKS) with their
--- crafting speed, power, GT's parallels and speed bonus, the power of the IV machine of their family and the factor of
--- GT overclocking
local ivm = {}
for name, d in pairs(FORK_IV_MULTIBLOCKS or {}) do
	local e = data.raw["assembling-machine"][name] or data.raw["furnace"][name]
	if e then
		ivm[#ivm + 1] = table.concat({ name, tostring(e.crafting_speed), tostring(e.energy_usage), tostring(d.iv_power),
			tostring(d.parallels), tostring(d.bonus), tostring(FORK_GT_OVERCLOCKING and FORK_GT_OVERCLOCKING.changed[name] or 1) }, "\t")
	else
		ivm[#ivm + 1] = name .. "\tmissing"
	end
end
section("IVMULTIBLOCK", ivm)

--- Issue #618: every crafting machine with whether it is a crafting multiblock (FORK_MAINTENANCE.multiblocks), whether it allows
--- the module category maintenance and whether prototypes/fork-maintenance.lua listed it; the first row: the setting
local mt = {}
if FORK_MAINTENANCE then
	mt[1] = "setting	" .. tostring(FORK_MAINTENANCE.on)
	--- (the rule once more after every file: a machine made after fork-maintenance.lua would be missing)
	local multi = FORK_MAINTENANCE.multiblocks and FORK_MAINTENANCE.multiblocks() or {}
	for _, t in pairs({ "assembling-machine", "furnace" }) do
		for name, e in pairs(data.raw[t] or {}) do
			local allows = false
			for _, c in pairs(e.allowed_module_categories or {}) do allows = allows or c == "maintenance" end
			mt[#mt + 1] = name .. "	" .. tostring(multi[name] or false) .. "	" .. tostring(allows) .. "	"
				.. tostring(FORK_MAINTENANCE.machines[name] or false)
		end
	end
end
section("MAINT", mt)

--- Issue #620: the heating coils with their heat, the blast furnaces with their tier, their coil and their categories, the
--- blast furnace recipes with their heat and whether it is GT's (prototypes/fork-ebf-heat.lua; absent in older versions)
local eh = {}
if FORK_EBF_HEAT then
	for name, heat in pairs(FORK_EBF_HEAT.coils) do eh[#eh + 1] = "coil\t" .. name .. "\t" .. heat end
	for name, m in pairs(FORK_EBF_HEAT.machines) do
		local e = data.raw["assembling-machine"][name]
		local slot = false
		for _, c in pairs(e.allowed_module_categories or {}) do slot = slot or c == "heating-coil" end
		eh[#eh + 1] = "machine\t" .. name .. "\t" .. m.tier .. "\t" .. m.coil .. "\t" .. table.concat(e.crafting_categories, ",")
			.. "\t" .. tostring(slot or e.allowed_module_categories == nil) .. "\t" .. (e.module_slots or 0)
	end
	for name, r in pairs(data.raw.recipe) do
		if fork_category(r):match("electric%-blast%-furnace%-recipes$") then
			eh[#eh + 1] = "recipe\t" .. name .. "\t" .. fork_category(r) .. "\t" .. tostring(FORK_EBF_HEAT.recipes[name] or "")
				.. "\t" .. tostring(FORK_EBF_HEAT.from_gt[name] or false)
		end
	end
end
section("EBFHEAT", eh)
local ehl = {}
for name, why in pairs(FORK_EBF_HEAT_LATE or {}) do ehl[#ehl + 1] = name .. "	" .. why end
section("EBFHEATLATE", ehl)

--- Issue #621: the radiation setting, the radioactive items of the mod data with their level, the protecting armors
--- (prototypes/fork-radiation.lua; absent in older versions)
local rad = {}
if FORK_RADIATION then
	rad[1] = "setting\t" .. tostring(FORK_RADIATION.on)
	for name, level in pairs(FORK_RADIATION.items or {}) do rad[#rad + 1] = "item\t" .. name .. "\t" .. level end
	for _, name in pairs(FORK_RADIATION.protect or {}) do rad[#rad + 1] = "armor\t" .. name end
end
section("RADIATION", rad)

--- Issue #602: the items that spoil on purpose (FORK_SPOILING_KEPT in data-final-fixes.lua; absent in older versions)
local sk = {}
for name, reason in pairs(FORK_SPOILING_KEPT or {}) do sk[#sk + 1] = name .. "\t" .. reason end
section("SPOILOK", sk)
--- Issue #605: the technologies whose counts prototypes/138-fork-research-balance.lua sets (the bands of the research count
--- rule) and the ones outside their band on purpose (FORK_RESEARCH_OUTLIERS; both absent in older versions)
local rc, ro = {}, {}
for name, count in pairs(FORK_RESEARCH_BALANCE and FORK_RESEARCH_BALANCE.counts or {}) do rc[#rc + 1] = name .. "\t" .. count end
for name, reason in pairs(FORK_RESEARCH_OUTLIERS or {}) do ro[#ro + 1] = name .. "\t" .. reason end
section("RESEARCHCOUNTS", rc)
section("RESEARCHOK", ro)
--- Issue #639: the icon files of Gregtorio's own graphics on technologies, items, fluids and recipes (class, name, files),
--- for devcheck's rule against the NYI placeholder; and the ones that keep it on purpose (FORK_NYI_ICONS of
--- prototypes/199-fork-finalize.lua, absent in older versions)
local ic, nk = {}, {}
local function icon_files(p)
	local files = {}
	if p.icon then files[#files + 1] = p.icon end
	for _, layer in pairs(p.icons or {}) do files[#files + 1] = layer.icon end
	local own = {}
	for _, f in pairs(files) do if f:find("__gregtorio-continued__/", 1, true) == 1 then own[#own + 1] = f end end
	return own
end
local function icon_rows(class, list)
	for name, p in pairs(list or {}) do
		local own = icon_files(p)
		if #own > 0 then ic[#ic + 1] = class .. "\t" .. name .. "\t" .. table.concat(own, ",") end
	end
end
icon_rows("technology", data.raw.technology)
icon_rows("fluid", data.raw.fluid)
icon_rows("recipe", data.raw.recipe)
for t, _ in pairs(defines.prototypes.item) do icon_rows("item", data.raw[t]) end
for name, reason in pairs(FORK_NYI_ICONS or {}) do nk[#nk + 1] = name .. "\t" .. reason end
section("ICONS", ic)
section("NYIOK", nk)

--- Issue #809: the entities whose pipe connections may lie inside them or face into them (FORK_PIPE_CONNECTIONS_INSIDE in
--- prototypes/199-fork-finalize.lua; absent in older versions)
local pc = {}
for name, reason in pairs(FORK_PIPE_CONNECTIONS_INSIDE or {}) do pc[#pc + 1] = name .. "\t" .. reason end
section("PIPEINSIDEOK", pc)

--- Issue #812: the entities with a collision box that is not square, and whether their graphics differ per direction
--- (the keys north/east/south/west, or north_.../east_..., outside the fluid boxes, the energy source and the circuit
--- connector, or a direction_count above 1; issue #890: four directions that all draw the same count as one picture); the allow-list FORK_ROTATED_GRAPHICS_OK of
--- prototypes/fork-rotated-graphics.lua (absent in older versions) and the sheets that file needs turned
--- (FORK_ROTATED_GRAPHICS.files; section ROTATEDSPRITES: file, frame width, height, frame count, line length, x, y).
--- type, name, "true" with graphics per direction
local rg = {}
local ROT_SKIP = { fluid_boxes = true, fluid_box = true, output_fluid_box = true, input_fluid_box = true,
	energy_source = true, circuit_connector = true, circuit_wire_connection_points = true }
local ROT_DIRECTIONS = { "north", "east", "south", "west" }
--- issue #890: whether the values of `t`'s four direction keys (`<direction><suffix>`: suffix "", "_animation" and
--- the like) are not all the same; a direction that is left out draws `fallback`
local function directions_differ(t, suffix, fallback)
	local first
	for _, d in pairs(ROT_DIRECTIONS) do
		local v = t[d .. suffix]
		if v == nil then v = fallback end
		local s = serpent.line(v, { comment = false, sortkeys = true })
		if first and s ~= first then return true end
		first = first or s
	end
	return false
end
local function per_direction(t, depth)
	if depth > 8 then return false end
	for k, v in pairs(t) do
		if type(k) == "string" and not ROT_SKIP[k] then
			for _, d in pairs(ROT_DIRECTIONS) do
				if k == d and directions_differ(t, "", t.north) then return true end
				if k:sub(1, #d + 1) == d .. "_" and directions_differ(t, k:sub(#d + 1), t[k:sub(#d + 2)]) then return true end
			end
			if k == "direction_count" and type(v) == "number" and v > 1 then return true end
		end
		if type(v) == "table" and not ROT_SKIP[k] and per_direction(v, depth + 1) then return true end
	end
	return false
end
for t, ps in pairs(data.raw) do
	for n, p in pairs(ps) do
		local cb = type(p) == "table" and p.collision_box
		if cb and p.selection_box then
			local a, b = cb[1] or cb.left_top, cb[2] or cb.right_bottom
			local w, h = (b[1] or b.x) - (a[1] or a.x), (b[2] or b.y) - (a[2] or a.y)
			if math.abs(w - h) > 0.05 or t == "assembling-machine" or t == "furnace" or t == "boiler" then   -- (issues #850, #890: square ones too)
				rg[#rg + 1] = t .. "\t" .. n .. "\t" .. tostring(per_direction(p, 0))
			end
		end
	end
end
section("ROTATEGFX", rg)
local rk = {}
for name, reason in pairs(FORK_ROTATED_GRAPHICS_OK or {}) do rk[#rk + 1] = name .. "\t" .. reason end
section("ROTATEGFXOK", rk)
local rsheets = {}
for file, f in pairs((FORK_ROTATED_GRAPHICS or {}).files or {}) do
	rsheets[#rsheets + 1] = file .. "\t" .. table.concat(f, "\t")
end
section("ROTATEDSPRITES", rsheets)

--- Issue #824: the crafting machines of this mod with fluid boxes that cannot be mirrored (H and V on the machine, a
--- flipped blueprint), and the allow-list FORK_NOT_MIRRORED of prototypes/199-fork-finalize.lua. "Of this mod": not in
--- FORK_FOREIGN_MACHINES, the machines that existed when its data.lua started (absent in older versions)
local nm, nmk = {}, {}
if FORK_FOREIGN_MACHINES then
	local with_boxes = 0
	for _, t in pairs({ "assembling-machine", "furnace" }) do
		for n, p in pairs(data.raw[t] or {}) do
			if not FORK_FOREIGN_MACHINES[t .. "/" .. n] and p.fluid_boxes and next(p.fluid_boxes) then
				with_boxes = with_boxes + 1
				if p.use_mirroring ~= true then nm[#nm + 1] = t .. "\t" .. n end
			end
		end
	end
	nm[#nm + 1] = "#checked\t" .. with_boxes
end
for name, reason in pairs(FORK_NOT_MIRRORED or {}) do nmk[#nmk + 1] = name .. "\t" .. reason end
section("NOTMIRRORED", nm)
section("NOTMIRROREDOK", nmk)

--- Issue #318: the vanilla recipes without a technology, of items Gregtorio makes, that stay on purpose
--- (FORK_VANILLA_RECIPES_KEPT in data-final-fixes.lua; absent in older versions)
local vk = {}
for name, reason in pairs(FORK_VANILLA_RECIPES_KEPT or {}) do vk[#vk + 1] = name .. "\t" .. reason end
section("VANILLAKEPT", vk)

--- Issue #325: the laser engraver recipes that keep no lens on purpose (FORK_ENGRAVER_NO_LENS in
--- prototypes/155-fork-ore-chain.lua; absent in older versions)
local nl = {}
for name, reason in pairs(FORK_ENGRAVER_NO_LENS or {}) do nl[#nl + 1] = name .. "\t" .. reason end
section("ENGRAVERNOLENS", nl)

--- Issue #848: the cutting machine recipes that keep no fluid on purpose (FORK_CUTTING_NO_FLUID in
--- prototypes/100-fork-fixes.lua; absent in older versions)
local cf = {}
for name, reason in pairs(FORK_CUTTING_NO_FLUID or {}) do cf[#cf + 1] = name .. "\t" .. reason end
section("CUTNOFLUIDOK", cf)

--- Issue #853: the machine families of the ME pattern tooltip (FORK_MACHINE_FAMILIES of
--- prototypes/201-fork-machine-families.lua; absent in older versions): "family", id, icon entity, categories; and
--- "missing", machine, category for a category of a crafting machine of this mod (not hidden, not one that existed before
--- the mod) that is in no family
local mf = {}
if FORK_MACHINE_FAMILIES then
	for id, f in pairs(FORK_MACHINE_FAMILIES.families) do
		mf[#mf + 1] = "family\t" .. id .. "\t" .. (f.icon_entity or "") .. "\t" .. table.concat(f.categories, ",")
	end
	for _, t in pairs({ "assembling-machine", "furnace" }) do
		for name, p in pairs(data.raw[t] or {}) do
			local hidden = p.hidden
			for _, flag in pairs(p.flags or {}) do if flag == "hidden" then hidden = true end end
			if not FORK_FOREIGN_MACHINES[t .. "/" .. name] and not hidden then
				for _, c in pairs(p.crafting_categories or {}) do
					if not FORK_FOREIGN_CATEGORIES[c] and not FORK_MACHINE_FAMILIES.of[c] then
						mf[#mf + 1] = "missing\t" .. name .. "\t" .. c
					end
				end
			end
		end
	end
end
section("MACHINEFAMILY", mf)

--- Issue #335: the Manual Mine and Dig Site recipes, their electric twins (FORK_ELECTRIC_MINE.twins in
--- prototypes/163-fork-electric-mine.lua; issue #337: FORK_ELECTRIC_MINE.miner_twins of the miners) and the ones without
--- a twin on purpose (FORK_ELECTRIC_MINE_EXCLUDED); one row per name: name, "manual" or "-", the twin or "-", the
--- allow-list reason, the miners' twin or "-" (absent in older versions); issue #758: the surface conditions of the
--- recipe and of its twins when they differ, else ""
local em, em_seen = {}, {}
local function em_row(name)
	if em_seen[name] then return end
	em_seen[name] = true
	local fem = FORK_ELECTRIC_MINE or {}
	local r, twin, miner = data.raw.recipe[name], (fem.twins or {})[name], (fem.miner_twins or {})[name]
	local cat = r and r.categories and r.categories[1]
	local manual = cat == "manual-mine-recipes" or cat == "manual-digsite-recipes"
	local function sc(x) return x and x.surface_conditions and serpent.line(x.surface_conditions) or "-" end
	local own, t1, t2 = sc(r), sc(twin and data.raw.recipe[twin]), sc(miner and data.raw.recipe[miner])
	local differ = (twin and t1 ~= own) or (miner and t2 ~= own)
	em[#em + 1] = table.concat({ name, manual and "manual" or "-", (twin and data.raw.recipe[twin]) and twin or "-",
		(FORK_ELECTRIC_MINE_EXCLUDED or {})[name] or "", (miner and data.raw.recipe[miner]) and miner or "-",
		differ and (own .. " / " .. t1 .. " / " .. t2) or "" }, "\t")
end
for name, r in pairs(data.raw.recipe) do
	local cat = r.categories and r.categories[1]
	if cat == "manual-mine-recipes" or cat == "manual-digsite-recipes" then em_row(name) end
end
for name in pairs(FORK_ELECTRIC_MINE_EXCLUDED or {}) do em_row(name) end
section("ELECTRICMINE", em)

--- Issue #563: every vein the map places (GT's mixes of FORK_ORE_MIXES on a planet of FORK_ORE_VEINS, not skipped),
--- read here from the data, not from 166's list, with its classic recipe and twins (prototypes/166-fork-classic-veins.lua)
--- and the ores the vein holds; one row per mix: name, recipe, twin, miner ("-": none), the vein's ores, the recipe's
--- results (absent in older versions)
local cv = {}
if FORK_ORE_MIXES and FORK_CLASSIC_VEINS then
	local by_mix = {}
	for _, v in pairs(FORK_CLASSIC_VEINS.veins) do by_mix[v.mix] = v end
	for _, m in ipairs(FORK_ORE_MIXES.mixes) do
		local placed = false
		for _, d in pairs(m.dimensions) do if FORK_ORE_VEINS.planets[d] then placed = true end end
		if placed and not (FORK_ORE_MIX_SKIPPED or {})["mix:" .. m.name] then
			local v = by_mix[m.name] or {}
			local function have(n) return (n and data.raw.recipe[n]) and n or "-" end
			local ores, seen = {}, {}
			for _, role in pairs({ "primary", "secondary", "between", "sporadic" }) do
				local x = FORK_ORE_VEINS.ore_of(m, role)
				if x and not seen[x] and not (v.fewer and v.fewer[x]) then seen[x] = true; ores[#ores + 1] = FORK_ORE_VEINS.raw_of and FORK_ORE_VEINS.raw_of(x) or "raw-" .. x end
			end
			local res = {}
			local r = v.recipe and data.raw.recipe[v.recipe]
			for _, x in pairs(r and r.results or {}) do res[#res + 1] = x.name end
			cv[#cv + 1] = table.concat({ m.name, have(v.recipe), have(v.twin), have(v.miner), table.concat(ores, ","),
				table.concat(res, ","), v.kept and "kept" or "" }, "\t")
		end
	end
end
section("CLASSICVEINS", cv)

--- Issue #574: the placed veins for the vein table of docs/ORE-VEINS.md (FORK_ORE_VEINS.table of 165); one row per vein:
--- mix, label, planets, primary, secondary, between, sporadic ("" left out), weight, density, size (absent in older
--- versions)
local vt = {}
for _, v in ipairs(FORK_ORE_VEINS and FORK_ORE_VEINS.table or {}) do
	vt[#vt + 1] = table.concat({ v.mix, v.label, table.concat(v.planets, ","), v.primary, v.secondary, v.between,
		v.sporadic, tostring(v.weight), tostring(v.density), tostring(v.size) }, "\t")
end
section("VEINTABLE", vt)

--- Issue #891: the worlds of every vein ore, read from the planets' map generation, against the worlds its pages name; one
--- row per resource: resource, the item it gives, the planets that place it, the ones its own description names, the ones
--- the item's names, the planets that list its autoplace control without placing it (Factoriopedia claims those)
local ow = {}
local function named_worlds(v, out)
	if type(v) == "table" then
		local p = type(v[1]) == "string" and v[1]:match("^space%-location%-name%.(.+)$")
		if p then out[p] = true end
		for _, x in pairs(v) do named_worlds(x, out) end
	end
	return out
end
local function sorted_keys(t)
	local out = {}
	for k in pairs(t) do out[#out + 1] = k end
	table.sort(out)
	return table.concat(out, ",")
end
for name, r in pairs(data.raw.resource) do
	if r.category == "gt-ore" then
		local places, claims = {}, {}
		local control = r.autoplace and r.autoplace.control
		for pn, p in pairs(data.raw.planet) do
			local mgs = p.map_gen_settings or {}
			local entity = mgs.autoplace_settings and mgs.autoplace_settings.entity
			if entity and entity.settings and entity.settings[name] then
				places[pn] = true
			elseif control and mgs.autoplace_controls and mgs.autoplace_controls[control] then
				claims[pn] = true
			end
		end
		local raw = r.minable.result or r.minable.results[1].name
		local it = data.raw.item[raw]
		ow[#ow + 1] = table.concat({ name, raw, sorted_keys(places), sorted_keys(named_worlds(r.localised_description, {})),
			sorted_keys(named_worlds(it and it.localised_description, {})), sorted_keys(claims), "." }, "\t")
	end
end
section("OREWORLDS", ow)

--- Issue #214: the recipes of me-network (ME_NETWORK.recipes) and which of them prototypes/120-fork-me-network-compat.lua
--- gives a Gregtorio recipe (FORK_ME_RECIPES) or keeps standalone on purpose (FORK_ME_RECIPES_STANDALONE); one row per
--- name: name, "me" (a recipe of me-network) or "-", "gregtorio" or "-", the allow-list reason (absent in older versions)
local mr, mr_seen = {}, {}
local function me_row(name)
	if mr_seen[name] then return end
	mr_seen[name] = true
	local listed = false
	for _, n in pairs(ME_NETWORK and ME_NETWORK.recipes or {}) do if n == name then listed = true end end
	mr[#mr + 1] = table.concat({ name, listed and "me" or "-", (FORK_ME_RECIPES or {})[name] and "gregtorio" or "-",
		(FORK_ME_RECIPES_STANDALONE or {})[name] or "" }, "\t")
end
for _, name in pairs(ME_NETWORK and ME_NETWORK.recipes or {}) do me_row(name) end
for name in pairs(FORK_ME_RECIPES_STANDALONE or {}) do me_row(name) end
section("MERECIPES", mr)

--- Issue #519: the ME items (ME_NETWORK.items and Gregtorio's own FORK_ME_TAB_ITEMS) with their subgroup and its item
--- group, the allow-list FORK_ME_TAB_OUTSIDE, and the Gregtorio recipes of ME items (FORK_ME_RECIPES) that sit in a row
--- of the tab, with the row of their item; rows "group" name, "item" name subgroup group, "allow" name reason, "recipe"
--- name subgroup item-subgroup (absent in older versions)
local function any_item(name)
	for t in pairs(defines.prototypes.item) do
		if data.raw[t] and data.raw[t][name] then return data.raw[t][name] end
	end
end
local function group_of(subgroup)
	local sg = subgroup and data.raw["item-subgroup"][subgroup]
	return sg and sg.group or "-"
end
local mt = { "group\t" .. (ME_NETWORK and ME_NETWORK.GROUP or "-") }
for _, list in pairs({ ME_NETWORK and ME_NETWORK.items or {}, FORK_ME_TAB_ITEMS or {} }) do
	for _, name in pairs(list) do
		local item = any_item(name)
		if item then mt[#mt + 1] = table.concat({ "item", name, item.subgroup or "-", group_of(item.subgroup) }, "\t") end
	end
end
for name, reason in pairs(FORK_ME_TAB_OUTSIDE or {}) do mt[#mt + 1] = "allow\t" .. name .. "\t" .. reason end
for name in pairs(FORK_ME_RECIPES or {}) do
	local r = data.raw.recipe[name]
	if r and ME_NETWORK and group_of(r.subgroup) == ME_NETWORK.GROUP then
		local item = any_item(r.main_product or (r.results and r.results[1] and r.results[1].name) or name)
		mt[#mt + 1] = table.concat({ "recipe", name, r.subgroup, item and item.subgroup or "-" }, "\t")
	end
end
section("METAB", mt)

--- Issue #496: GT's ore mixes (FORK_ORE_MIXES of prototypes/165-fork-ore-veins.lua) with Gregtorio's surfaces, the ores
--- left out (FORK_ORE_MIX_SKIPPED) and those without an ore chain (FORK_ORE_MIX_NO_CHAIN); rows "surface" dimension,
--- "mix" name dimensions, "ore" mix role material raw-item-or-"-", "skip" key reason, "nochain" material reason
--- (absent in older versions)
local om = {}
for d in pairs(FORK_ORE_MIX_SURFACES or {}) do om[#om + 1] = "surface\t" .. d end
for _, mix in pairs(FORK_ORE_MIXES and FORK_ORE_MIXES.mixes or {}) do
	om[#om + 1] = "mix\t" .. mix.name .. "\t" .. table.concat(mix.dimensions, ",")
	for _, role in pairs({ "primary", "secondary", "between", "sporadic" }) do
		local raw = FORK_ORE_VEINS.raw_of and FORK_ORE_VEINS.raw_of(mix[role]) or "raw-" .. mix[role]
		om[#om + 1] = table.concat({ "ore", mix.name, role, mix[role], data.raw.item[raw] and raw or "-" }, "\t")
	end
end
for key, reason in pairs(FORK_ORE_MIX_SKIPPED or {}) do om[#om + 1] = "skip\t" .. key .. "\t" .. reason end
for key, reason in pairs(FORK_ORE_MIX_NO_CHAIN or {}) do om[#om + 1] = "nochain\t" .. key .. "\t" .. reason end
section("OREMIXES", om)

--- Issue #202: the raw ores without a forge hammer recipe on purpose (FORK_ORE_HAMMER_SKIP in
--- prototypes/155-fork-ore-chain.lua; absent in older versions)
local hk = {}
for name, reason in pairs(FORK_ORE_HAMMER_SKIP or {}) do hk[#hk + 1] = name .. "\t" .. reason end
section("HAMMERSKIPOK", hk)
--- the raw ores whose forge hammer recipe gives GT's gem instead of the crushed ore (FORK_ORE_HAMMER_GEM)
local hg = {}
for name, gem in pairs(FORK_ORE_HAMMER_GEM or {}) do hg[#hg + 1] = name .. "\t" .. gem end
section("HAMMERGEM", hg)

--- Issue #118 (prototypes/200-fork-material-parts.lua): the material parts in rows by form; the materials without a tier
--- (absent in older versions)
local mp = {}
if FORK_MATERIAL_PARTS then
	mp[#mp + 1] = "count\t" .. FORK_MATERIAL_PARTS.parts .. "\t" .. FORK_MATERIAL_PARTS.materials
	for _, m in pairs(FORK_MATERIAL_PARTS.unranked) do mp[#mp + 1] = "unranked\t" .. m end
end
section("MATERIALPARTS", mp)

--- Issue #190 (prototypes/157-fork-recycling.lua): the recycling blacklist with its reasons (absent in older versions)
local rb = {}
for item, why in pairs(FORK_RECYCLING_BLACKLIST or {}) do
	rb[#rb + 1] = item .. "\t" .. tostring(why or "") .. "\t" .. tostring(data.raw.item[item] ~= nil or data.raw.tool[item] ~= nil)
end
section("RECYCLEBLACK", rb)
--- Issue #844: every recycling recipe of 157: shown in Factoriopedia or not, hidden, its unlock effects (h: hidden, v: shown)
local rq = {}
do
	local effects = {}
	for tn, tech in pairs(data.raw.technology) do
		for _, e in pairs(tech.effects or {}) do
			if e.type == "unlock-recipe" and (e.recipe:find("^recycling%-") or e.recipe:find("%-nugget%-maceration$")) then
				effects[e.recipe] = effects[e.recipe] or {}
				table.insert(effects[e.recipe], (e.hidden and "h:" or "v:") .. tn)
			end
		end
	end
	for n, r in pairs(data.raw.recipe) do
		--- (issue #849: 158's nugget maceration and its steam macerator copy are GT's recycling too)
		if n:find("^recycling%-") or n:find("%-nugget%-maceration$") then
			--- (issue #849: a nugget maceration that stays with the setting off, and why)
			local kept = FORK_GT_PARTS and FORK_GT_PARTS.recycling_kept
				and (FORK_GT_PARTS.recycling_kept[n] or FORK_GT_PARTS.recycling_kept[(n:gsub("^steam%-", ""))]) or ""
			rq[#rq + 1] = table.concat({ n, tostring(r.hidden_in_factoriopedia == true), tostring(r.hidden == true),
				tostring(r.enabled ~= false), table.concat(effects[n] or {}, ","), kept }, "\t")
		end
	end
	local st = settings.startup["gregtorio-continued-recycling-recipes"]
	rq[#rq + 1] = "setting\t" .. tostring(st == nil and "absent" or st.value)
end
section("RECYCLEQUIET", rq)
--- Issue #844: the material parts no recipe uses (prototypes/fork-unused-parts.lua; absent in older versions), and how many
--- the load removed
local up = {}
if FORK_UNUSED_PARTS then
	local a = FORK_UNUSED_PARTS.analyse()
	for _, p in pairs(a.unused) do up[#up + 1] = "unused\t" .. p .. "\t" .. a.parts[p] end
	local n, k = 0, 0
	for _ in pairs(a.parts) do k = k + 1 end
	for _ in pairs(FORK_UNUSED_PARTS.removed) do n = n + 1 end
	up[#up + 1] = "count\t" .. k .. "\t" .. n
end
section("UNUSEDPARTS", up)
--- Issue #849: the nuggets and dust piles hidden in Factoriopedia (they only lead back to their material) and removed
--- (nothing makes them), per form (absent in older versions)
local bf = {}
if FORK_UNUSED_PARTS and FORK_UNUSED_PARTS.forms then
	local F = FORK_UNUSED_PARTS.forms
	for _, k in pairs({ "nugget", "small", "tiny" }) do
		local shown = 0
		for name in pairs(data.raw.item) do
			if FORK_UNUSED_PARTS.base_kind(name) == k and not data.raw.item[name].hidden_in_factoriopedia then shown = shown + 1 end
		end
		bf[#bf + 1] = table.concat({ "form", k, F.hidden[k], F.removed[k], shown }, "\t")
	end
	bf[#bf + 1] = "recipes\t" .. F.recipes_hidden .. "\t" .. F.recipes_removed
	for _, n in pairs(F.names) do bf[#bf + 1] = "removed\t" .. n end
end
section("BASEFORMS", bf)
--- Issue #670 (prototypes/157-fork-recycling.lua): the material blocks that stay a dead end on purpose, with their reasons
local bd = {}
for item, why in pairs(FORK_BLOCKS_DEAD_END or {}) do bd[#bd + 1] = item .. "\t" .. tostring(why or "") end
section("BLOCKDEADOK", bd)
--- Issue #689 (prototypes/168-fork-gtnh-numbers.lua): the recipes that keep their own numbers against GT's, with their reasons
local gk = {}
for recipe, why in pairs(FORK_GTNH_NUMBERS_KEPT or {}) do gk[#gk + 1] = recipe .. "\t" .. tostring(why or "") end
section("GTNHKEPT", gk)
--- Issue #724: the recipes that keep their tier below GT's, with their reasons
local gtk = {}
for recipe, why in pairs(FORK_GTNH_TIER_KEPT or {}) do gtk[#gtk + 1] = recipe .. "\t" .. tostring(why or "") end
section("GTNHTIERKEPT", gtk)
--- Issue #687 (prototypes/158-fork-gt-parts.lua): GT's part routes 158 left out (no technology after their inputs)
local rs = {}
for recipe, why in pairs((FORK_GT_PARTS or {}).routes_skipped or {}) do rs[#rs + 1] = recipe .. "\t" .. tostring(why) end
section("GTROUTESKIP", rs)

--- Every __gregtorio-continued__/ file referenced anywhere, with its owner prototype
local paths, seen = {}, {}
local function scan(t, owner, depth)
	if depth > 12 then return end
	for _, v in pairs(t) do
		if type(v) == "string" and v:sub(1, 24) == "__gregtorio-continued__/" then
			local k = v .. "\t" .. owner
			if not seen[k] then seen[k] = true; paths[#paths + 1] = k end
		elseif type(v) == "table" then
			scan(v, owner, depth + 1)
		end
	end
end
for t, ps in pairs(data.raw) do for n, p in pairs(ps) do scan(p, t .. ":" .. n, 0) end end
section("PATHS", paths)

--- Sprite layers of crafting machines (to check sheet sizes against the image files)
local sprites = {}
local function layers_of(anim)
	if not anim then return {} end
	return anim.layers or { anim }
end
for n, e in pairs(data.raw["assembling-machine"]) do
	local gs = e.graphics_set or {}
	for _, key in pairs({ "animation", "idle_animation" }) do
		--- issue #812: a picture per direction (prototypes/fork-rotated-graphics.lua) counts in each direction
		local anims = { [key] = gs[key] }
		if gs[key] and (gs[key].north or gs[key].east or gs[key].south or gs[key].west) then
			anims = {}
			for _, d in pairs({ "north", "east", "south", "west" }) do anims[key .. "." .. d] = gs[key][d] end
		end
		for label, anim in pairs(anims) do
			for _, l in pairs(layers_of(anim)) do
				if l.filename then
					sprites[#sprites + 1] = table.concat({ n, label, l.filename, l.width or 0, l.height or 0,
						l.frame_count or 1, l.line_length or 0, l.x or 0, l.y or 0 }, "\t")
				end
			end
		end
	end
end
section("SPRITES", sprites)

--- Issue #230: the prototypes that stay without a name on purpose (FORK_LOCALE_MISSING in prototypes/fork-locale.lua,
--- "<class>:<name>" -> reason; absent in older versions). The names themselves are checked on the runtime prototypes
--- (section NAMES of control.lua): only the engine knows the name it resolves and the mod that created a prototype.
local lo = {}
for key, reason in pairs(FORK_LOCALE_MISSING or {}) do lo[#lo + 1] = key .. "\t" .. reason end
section("LOCALEOK", lo)

--- Technology icons
local ti = {}
for n, t in pairs(data.raw.technology) do
	if t.enabled ~= false and not t.hidden then ti[#ti + 1] = n .. "\t" .. tostring(t.icon) end
end
section("TECHICONS", ti)

--- Crafting menu (issue #49): the startup setting and the allow-list of recipes that stay hidden
--- (FORK_CRAFTING_MENU_HIDDEN in prototypes/198-fork-crafting-menu.lua; absent in older versions)
local cm = {}
local s = settings.startup["gregtorio-continued-show-machine-recipes"]
cm[#cm + 1] = "setting\t" .. (s and tostring(s.value) or "absent")
for kind, list in pairs(FORK_CRAFTING_MENU_HIDDEN or {}) do
	for name, reason in pairs(list) do cm[#cm + 1] = kind .. "\t" .. name .. "\t" .. reason end
end
section("CRAFTMENU", cm)

--- Fluids tab: name, subgroup (Factorio's default "other" when there is none), its group and order, hidden,
--- parameter, order, icon, icon_size (prototypes/196-fork-subgroups.lua; `devcheck.py check --fluids-out`)
local fl = {}
for n, f in pairs(data.raw.fluid) do
	local sg = f.subgroup or "other"
	local sgp = data.raw["item-subgroup"][sg] or {}
	local icon = f.icon or (f.icons and f.icons[1] and f.icons[1].icon) or ""
	local size = f.icon_size or (f.icons and f.icons[1] and f.icons[1].icon_size) or 64
	fl[#fl + 1] = table.concat({ n, sg, sgp.group or "other", sgp.order or "", tostring(f.hidden == true),
		tostring(f.parameter == true), f.order or "", icon, size }, "\t")
end
section("FLUIDS", fl)

--- fluids that keep an icon of another mod on purpose (FORK_FLUID_ICONS_KEPT in prototypes/196-fork-subgroups.lua, issue #119;
--- absent in older versions)
local fk = {}
for name, reason in pairs(FORK_FLUID_ICONS_KEPT or {}) do fk[#fk + 1] = name .. "\t" .. reason end
section("FLUIDICONSOK", fk)

--- Voiding recipes of the Fluid Trash Can (issue #928, data.lua): `fluid <name> <state>` per fluid (state: `void` it needs a
--- recipe, `disabled` disable_voiding, `listed` in FORK_FLUIDS_NOT_VOIDED), `listed <name>` per entry of that list, and
--- `recipe <name> <ingredients> <number of results> <enabled> <hidden_in_factoriopedia> <hide_from_player_crafting>` per
--- recipe of the category fluid-voiding-recipes
local vd = {}
for n, f in pairs(data.raw.fluid) do
	vd[#vd + 1] = "fluid\t" .. n .. "\t" .. (f.disable_voiding and "disabled" or (FORK_FLUIDS_NOT_VOIDED or {})[n] and "listed" or "void")
end
for n in pairs(FORK_FLUIDS_NOT_VOIDED or {}) do vd[#vd + 1] = "listed\t" .. n end
for n, r in pairs(data.raw.recipe) do
	for _, c in pairs(r.categories or {}) do
		if c == "fluid-voiding-recipes" then
			vd[#vd + 1] = table.concat({ "recipe", n, names(r.ingredients), #(r.results or {}), tostring(r.enabled ~= false),
				tostring(r.hidden_in_factoriopedia == true), tostring(r.hide_from_player_crafting == true) }, "\t")
		end
	end
end
section("VOIDING", vd)

--- Fluid amounts off the grid of 2^-24 (issue #117, prototypes/197-fork-fluid-steps.lua): recipe, kind, fluid, amount.
--- The game cuts every amount off at the step below, so a recipe that is not on the grid gives and takes less than it says.
local off = {}
for n, r in pairs(data.raw.recipe) do
	for _, key in pairs({ "ingredients", "results" }) do
		for _, x in pairs(r[key] or {}) do
			if x.type == "fluid" then
				for _, f in pairs({ "amount", "amount_min", "amount_max" }) do
					local a = x[f]
					if a and a * 2 ^ 24 ~= math.floor(a * 2 ^ 24) then
						off[#off + 1] = table.concat({ n, key, x.name, string.format("%.12g", a) }, "\t")
					end
				end
			end
		end
	end
end
section("FLUIDSTEPS", off)

--- Balance data (`devcheck.py check --balance-out`): recipes with amounts and times, machine speeds,
--- technology unit counts. One JSON object per line.
local bal = {}
local function stacks(list)
	local t = {}
	for _, x in pairs(list or {}) do
		t[#t + 1] = {
			name = x.name or x[1], type = x.type or "item", amount = x.amount or x[2],
			amount_min = x.amount_min, amount_max = x.amount_max, probability = x.independent_probability,
			shared_probability = x.shared_probability,
			catalyst = x.ignored_by_productivity,
		}
	end
	return t
end
for n, r in pairs(data.raw.recipe) do
	bal[#bal + 1] = helpers.table_to_json({
		-- (issue #535: `category` is the first of Factorio 2.1's `categories`, the one of a Gregtorio recipe, as 2.0's files
		-- have it; `categories` all of them)
		kind = "recipe", name = n, category = (r.categories or { "crafting" })[1], categories = r.categories or { "crafting" },
		time = r.energy_required or 0.5,
		-- (issue #759: the time before 168 set GT's, when it did)
		own_time = FORK_GTNH_NUMBERS and FORK_GTNH_NUMBERS.own_time and FORK_GTNH_NUMBERS.own_time[n],
		enabled = r.enabled ~= false, hidden = r.hidden == true,
		ingredients = stacks(r.ingredients), results = stacks(r.results),
	})
end
for _, t in pairs({ "assembling-machine", "furnace", "rocket-silo" }) do
	for n, e in pairs(data.raw[t] or {}) do
		bal[#bal + 1] = helpers.table_to_json({
			kind = "crafter", name = n, speed = e.crafting_speed, categories = e.crafting_categories,
			energy = e.energy_usage,
		})
	end
end
for n, tech in pairs(data.raw.technology) do
	local u = tech.unit
	bal[#bal + 1] = helpers.table_to_json({
		kind = "tech", name = n, enabled = tech.enabled ~= false and not tech.hidden,
		prerequisites = tech.prerequisites or {},
		unlocks = (function() local e = {} for _, x in pairs(tech.effects or {}) do
			if x.type == "unlock-recipe" then e[#e + 1] = x.recipe end end return e end)(),
		count = u and u.count, count_formula = u and u.count_formula, time = u and u.time,
		ingredients = u and stacks(u.ingredients) or {}, max_level = tech.max_level,
	})
end
section("BALANCE", bal)

--- Startup settings of the mod (name, value), so a check knows what it is looking at (`devcheck.py check --set`)
local st = {}
for name, v in pairs(settings.startup) do
	if name:find("^gregtorio%-continued%-") then st[#st + 1] = name .. "\t" .. tostring(v.value) end
end
section("SETTINGS", st)

--- Issue #535 (the port to Factorio 2.1): every key a prototype still carries that Factorio removed (removed-keys.lua,
--- written by tools/devcheck/removed_keys.py from the API of both versions, as me-network's devcheck does). Factorio 2.1
--- refuses a few of them with an error (a recipe's `category`, a product's `probability`, an item's `fuel_category`, a
--- fluid box's temperatures) and ignores the others (a generator's `horizontal_animation`, a crafting machine's
--- `forced_symmetry`, a fluid box's `hide_connection_info`, ...), which fail silently. One row per key:
--- <data.raw type>/<name><path>, the key.
local K = require("removed-keys")
local found = {}
local function walk(v, node, path, seen)
	local spec = K.nodes[node]
	if type(v) ~= "table" or not spec then return end
	if spec.tag and type(v.type) == "string" and v.type ~= spec.tag then return end    -- (another option of a union)
	seen[v] = seen[v] or {}
	if seen[v][node] then return end
	seen[v][node] = true
	for i, x in ipairs(v) do walk(x, node, path .. "[" .. i .. "]", seen) end
	for k, x in pairs(v) do
		if type(k) == "string" then
			if spec.removed[k] then found[#found + 1] = path .. "\t" .. k end
			for _, n in ipairs(spec.fields[k] or {}) do walk(x, n, path .. "." .. k, seen) end
		end
	end
end
for t, list in pairs(data.raw) do
	local node = K.prototypes[t]
	if node then
		for n, p in pairs(list) do walk(p, node, t .. "/" .. n, {}) end
	end
end
table.sort(found)
section("REMOVEDKEYS", found)
