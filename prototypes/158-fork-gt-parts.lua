--------------------------------------------------------------------------------
--- FORK GT PARTS (issues #222, #223 B5 and #227)
--- Issue #227 (the maintainer's decision after #222): every metal gets the parts GT New Horizons generates for its
--- material; this file still makes them all, but issue #844 (the maintainer's decision) reverses "not only those a recipe
--- uses": at the end of the data stage prototypes/fork-unused-parts.lua removes every part that no recipe uses (one that
--- takes it to make something other than its own material) with its recipes, and devcheck fails for one that is left.
--- The forms per material come from tools/gen_gt_parts.py
--- (prototypes/gt-parts-data.lua: GT's MaterialsInit.java and OrePrefixes conditions, the frame boxes of
--- LoaderMetaPipeEntities.java, the storage blocks of LoaderGTBlockFluid.java; GT++'s MaterialGenerator.java for its
--- alloys). This file makes the forms Gregtorio lacks, each with the main machine recipe of its source, in Gregtorio's
--- units (time = GT ticks / 20 x the speed of the machine tier; a tenth of GT's litres), plus 143's casts:
--- GT (OP/Processing*.java, GTRecipeRegistrator.java; EU/t through calculateRecipeEU: the material's processing
--- voltage where GT sets one, else the recipe's own; extruder x15, or x60 from 2800 K blast furnace temperature):
---   plate         bender, 1 ingot, mass ticks, 24          double/triple/quadruple/quintuple plate  bender, 2-5 ingots,
---   dense plate   bender, 9 ingots, 9 x mass, 96             n x mass, 96
---   superdense    compressor, 64 plates, 32 x mass, 96       foil          bender, 1 ingot -> 4, 2 x mass, 24
---   rod           lathe, 1 ingot -> rod + 2 small piles, 5 x mass, 16
---   long rod      forge hammer, 2 rods, mass, 16             bolt          cutter, rod + water -> 4, 4 x mass, 4
---   screw         lathe, bolt, mass / 8, 4                   round         lathe, nugget, mass / 4, 8
---   ring          extruder, 1 ingot -> 4, 2 x mass, 6 x 15   fine wire     wiremill, 1 ingot -> 4, 100 ticks, 4
---   small spring  bender, rod -> 2, 5 s, 8                   spring        bender, long rod, 10 s, 16
---   item casing   alloy smelter, 2 ingots + mold -> 3, 6.4 s, 15   frame  assembler, 4 rods, 3.2 s, 7
---   block         compressor, 9 ingots, 15 s, 2              gear          extruder, 1 ingot, mass, 8 x 15
---   large gear    extruder, 4 ingots, 5 x mass, 8 x 15       rotor         assembler, 4 plates + ring + 1.6 soldering
---                                                                          alloy, mass, 24
--- GT++ (xmod/gregtech/loaders/RecipeGen*.java; V: the voltage of the alloy's melting point, MaterialUtils):
---   plate bender 1 ingot, mass; double plate bender 2 ingots, 2 x mass, at least MV; dense plate bender 9 ingots,
---   2 x mass, at least MV; rod lathe 1 ingot -> rod + 2 small piles, mass / 8; long rod forge hammer 2 rods, mass, LV;
---   bolt cutter rod -> 4, 2 x mass; screw lathe bolt, mass / 8, LV; ring extruder 1 ingot -> 4, 2 x mass; large gear
---   extruder 4 ingots, 5 x mass; rotor extruder 5 ingots, 5 x mass; block compressor 9 ingots, 15 s; frame assembler
---   4 rods, 3 s; nugget alloy smelter ingot + mold -> 9, 2 x mass. Issue #228, GT++ elements (rhugnor: no rod):
---   superdense plate compressor 64 plates, 4 x mass; bolt extruder 1 ingot -> 8, 2 x mass (RecipeGenExtruder); foil
---   bender 1 ingot -> 4, 2 x mass; fine wire wiremill 1 ingot -> 8, 5 s, LV (GregtechConduits.generateWireRecipes).
--- Werkstoffe (issue #228: bartworks' ruridit and rhodium-plated palladium, goodgenerator's Incoloy-903; the loaders of
--- bartworks/system/material/werkstoff_loaders/recipe/, EU/t through BWUtil.calculateRecipeEU: the processing voltage
--- where the Werkstoff sets one, else the recipe's own): as GT, but bolt cutter rod -> 4, 2 x mass, no water; fine
--- wire wiremill 1 ingot -> 8, mass, 8 x 15 (x60 from a melting point of 2800); block extruder 9 ingots, 9 x mass,
--- 120 (480 from 2800). Their dense plate, springs and frame come from GT's processing of the Werkstoff's bridge
--- material (OP/ProcessingIngot, ProcessingStick*, ProcessingFrame), so they take GT's numbers.
--- Issue #687: section 3 adds GT's recipes of the other part machines that Gregtorio lacks, from the recipe dump.
--- Not made: GT's tool heads and turbine blades (the TOOL bit: GT's tools and per-material turbine rotors, which
--- Gregtorio does not have) and GT's cells. Machines above UXV take the UXV category; the forge hammer has the LV one.
--- Issue #223, B5: GT's nugget recipes (ProcessingNugget.java) for every metal with a nugget: ingot -> 9 nuggets in the
--- alloy smelter with the mold (5 s), 9 nuggets -> ingot where missing (10 s), nugget -> a tiny pile of the dust in the
--- macerator (registerReverseMacerating: mass / 9 ticks, at least 16); 9 tiny and 4 small piles make the dust at the
--- crafting table and, since #635, in GT's packager (101's pile twins). GT's crafting recipe with the saw is not made (no GT tools).
--- Unlocks: unlock_after of 155 (the first technology after the machine and the inputs). Loads after 155 and before
--- 150, 196, 197, 198, 199 and 200.
--------------------------------------------------------------------------------

local OC = FORK_ORE_CHAIN
local DATA = require("prototypes.gt-parts-data")
--- issue #687: GT's other part routes (section 3)
local ROUTES = require("prototypes.data.gtnh-part-routes")
--- issue #691: GT's chemistry and separation recipes (section 3, the same way)
local CHEMISTRY = require("prototypes.data.gtnh-chemistry")
--- issue #692: GT's metallurgy recipes (section 3, the same way)
local METALLURGY = require("prototypes.data.gtnh-metallurgy")
--- issue #688: GT's crafting table recipes of the parts (section 4)
local CRAFTING = require("prototypes.data.gtnh-part-crafting")
local P = "__gregtorio-continued__/graphics/icons/"

local TIERS = { "lv", "mv", "hv", "ev", "iv", "luv", "zpm", "uv", "uhv", "uev", "uiv", "umv", "uxv", "max" }
local TIER_INDEX = {}
for i, t in pairs(TIERS) do TIER_INDEX[t] = i end
local SPEED = { lv = LV_SPEED, mv = MV_SPEED, hv = HV_SPEED, ev = EV_SPEED, iv = IV_SPEED, luv = LUV_SPEED,
	zpm = ZPM_SPEED, uv = UV_SPEED, uhv = UHV_SPEED, uev = UEV_SPEED, uiv = UIV_SPEED, umv = UMV_SPEED,
	uxv = UXV_SPEED, max = MAX_SPEED }
--- GT's voltage of each tier (V[LV] = 32 ...): a recipe of up to V runs in that tier
local VOLT = { 32, 128, 512, 2048, 8192, 32768, 131072, 524288, 2097152, 8388608, 33554432, 134217728, 536870912 }
local function tier_of(eu)
	for i, v in pairs(VOLT) do
		if eu <= v then return TIERS[i] end
	end
	return "max"
end
--- the highest tier of a machine's categories in Gregtorio (the others: UXV)
local TOP = { ["forge-hammer"] = "lv" }

local function item(name, amount, probability)
	return { type = "item", name = name, amount = amount or 1, independent_probability = probability }
end
local function fluid(name, amount)
	return { type = "fluid", name = name, amount = amount }
end
local function add_item(name, sub, order)
	if data.raw.item[name] then return false end
	data:extend({ { type = "item", name = name, icon = P .. name .. ".png", icon_size = 32, subgroup = sub, order = order,
		stack_size = 64 } })
	return true
end
local function sub_of(name, default)
	local it = data.raw.item[name]
	return it and it.subgroup or default
end

--- the technologies that give an item: 155's (item_techs), else every recipe that makes it now (an item 155 does not
--- know, as an ingot cast in a later file); nil: there from the start
local techs_made = {}   -- recipes of this file -> their technology (155 knows them as well)
local tech_effects
local function item_techs(name)
	local t = OC.item_techs(name)
	if t == nil or #t > 0 then return t end
	if not tech_effects then
		tech_effects = {}
		for tn, tech in pairs(data.raw.technology) do
			for _, e in pairs(tech.effects or {}) do
				if e.type == "unlock-recipe" then
					tech_effects[e.recipe] = tech_effects[e.recipe] or {}
					table.insert(tech_effects[e.recipe], tn)
				end
			end
		end
	end
	local out = {}
	--- (the recipes that make it, from the index of fork-producers.lua: the order of a scan of every recipe)
	for _, rname in pairs(FORK_PRODUCERS.recipes(name)) do
		local r = data.raw.recipe[rname]
		if not r.hidden and not rname:match("recycling") then
			for _, res in pairs(r.results or {}) do
				if res.name == name then
					if r.enabled ~= false then return nil end
					for _, tn in pairs(tech_effects[rname] or techs_made[rname] or {}) do out[#out + 1] = tn end
				end
			end
		end
	end
	return out
end
local ancestor_memo = {}
local function ancestors(t)
	if ancestor_memo[t] then return ancestor_memo[t] end
	local seen, list = {}, {}
	local function walk(n)
		local tech = data.raw.technology[n]
		for _, pre in pairs(tech and tech.prerequisites or {}) do
			if not seen[pre] then
				seen[pre] = true
				list[#list + 1] = pre
				walk(pre)
			end
		end
	end
	walk(t)
	ancestor_memo[t] = list
	return list
end

local made = 0
--- (recipes: every recipe of this file; 199's auto-unlock does not count them as producers, like 143's casts: a form
--- of a material made from another form of it would stand in for the recipe that really makes it)
FORK_GT_PARTS = { recipes = {}, routes_skipped = {}, imported = {}, recycling = {} }
--- issue #849: the nugget macerations (section 1) are GT's recycling; 157's startup setting turns them off too
local RECYCLING_ON = settings.startup["gregtorio-continued-recycling-recipes"] == nil
	or settings.startup["gregtorio-continued-recycling-recipes"].value ~= false
--- issue #849: the recycling recipes of this file (FORK_GT_PARTS.recycling: recipe -> its material's nugget, tiny pile and
--- dust) are unlocked by hidden effects only, as 157's (issue #844); data-final-fixes.lua calls this after every file that
--- moves an unlock. With the recycling setting off they go, except where Gregtorio has no other way yet
--- (FORK_GT_PARTS.recycling_kept: recipe -> why): the tiny pile has a use besides its own material (the rocket plates of
--- 174) or old saves hold it under another name (prototypes/data/item-renames.lua), or no other recipe makes the dust at the maceration's technology or before (the tiny and small piles of the dust
--- itself aside; GT has more ways to some dusts, the mixer of maraging steel 300, the macerator's ingot recycling)
FORK_GT_PARTS.recycling_kept = {}
local RENAMED = {}
for _, pair in ipairs(require("prototypes.data.item-renames")) do RENAMED[pair[2]] = true end
function FORK_GT_PARTS.quiet_recycling()
	local dropped = {}
	if not RECYCLING_ON then
		local makers, takers = {}, {}
		for rname, r in pairs(data.raw.recipe) do
			if not r.hidden then
				for _, x in pairs(r.results or {}) do makers[x.name] = makers[x.name] or {}; makers[x.name][rname] = r end
				for _, x in pairs(r.ingredients or {}) do takers[x.name] = takers[x.name] or {}; takers[x.name][rname] = r end
			end
		end
		local function takes(r, name)
			for _, x in pairs(r.ingredients or {}) do if x.name == name then return true end end
			return false
		end
		local tech_of, memo = {}, {}
		for tname, t in pairs(data.raw.technology) do
			if t.enabled ~= false and not t.hidden then
				for _, e in pairs(t.effects or {}) do
					if e.type == "unlock-recipe" then
						tech_of[e.recipe] = tech_of[e.recipe] or {}
						table.insert(tech_of[e.recipe], tname)
					end
				end
			end
		end
		local function closure(t)
			if memo[t] then return memo[t] end
			local seen, stack = { [t] = true }, { t }
			while #stack > 0 do
				for _, pre in pairs((data.raw.technology[table.remove(stack)] or {}).prerequisites or {}) do
					if not seen[pre] then seen[pre] = true; stack[#stack + 1] = pre end
				end
			end
			memo[t] = seen
			return seen
		end
		--- a recipe there at technology `t` (from the start, or unlocked by `t` or one of its prerequisites)
		local function there(rname, r, t)
			if r.enabled ~= false then return true end
			if not t then return tech_of[rname] ~= nil end
			for _, rt in pairs(tech_of[rname] or {}) do
				if closure(t)[rt] then return true end
			end
			return false
		end
		for rname, f in pairs(FORK_GT_PARTS.recycling) do
			local own = { [f.tiny] = true, [f.dust] = true, [f.nugget] = true, [f.m .. "-ingot"] = true, mold = true,
				["small-pile-of-" .. (f.dust:match("^(.*)%-dust$") or f.dust) .. "-dust"] = true }
			local why = RENAMED[f.tiny] and "a JSON migration renames old items to its tiny pile"
			for tname, t in pairs(takers[f.tiny] or {}) do
				for _, x in pairs(t.results or {}) do
					if not own[x.name] and not x.name:find("%-usage$") then why = "the tiny pile goes into " .. tname end
				end
			end
			if not why then
				local source = false
				local t = (tech_of[rname] or {})[1]
				for mname, mr in pairs(makers[f.dust] or {}) do
					if mname ~= rname and not takes(mr, f.tiny) and there(mname, mr, t) then
						local small = nil
						for _, x in pairs(mr.ingredients or {}) do
							if x.name:find("^small%-pile%-of%-") then small = x.name end
						end
						if not small then source = true end
						--- (the small piles count when something but the dust's own split makes them: the lathe's rod)
						for sname, sr in pairs(small and makers[small] or {}) do
							if not takes(sr, f.dust) and there(sname, sr, t) then source = true end
						end
					end
					if source then break end
				end
				if not source then why = "no other recipe makes " .. f.dust .. (t and (" with " .. t .. " or before") or "") end
			end
			if why then
				FORK_GT_PARTS.recycling_kept[rname] = why
				log("FORK-GT-PARTS: " .. rname .. " stays with the recycling setting off: " .. why .. " (issue #849)")
			else
				dropped[rname] = true
				data.raw.recipe[rname] = nil
				FORK_GT_PARTS.recipes[rname] = nil
			end
		end
		for rname in pairs(dropped) do FORK_GT_PARTS.recycling[rname] = nil end
	end
	local n = 0
	for _, tech in pairs(data.raw.technology) do
		if tech.effects then
			local kept = {}
			for _, e in pairs(tech.effects) do
				if e.type == "unlock-recipe" and dropped[e.recipe] then
					-- (gone with the setting off)
				else
					if e.type == "unlock-recipe" and FORK_GT_PARTS.recycling[e.recipe] and not e.hidden then
						e.hidden = true
						n = n + 1
					end
					kept[#kept + 1] = e
				end
			end
			tech.effects = kept
		end
	end
	local d = 0
	for _ in pairs(dropped) do d = d + 1 end
	log("FORK-GT-PARTS: " .. n .. " unlocks of the nugget maceration hidden, " .. d .. " nugget macerations removed with the "
		.. "recycling setting off (issue #849)")
end
--- issue #729: the metals that get GT's 1x cable (section 2b)
FORK_GT_PARTS.cables = { "annealed-copper", "cupronickel", "electrum", "end-steel", "energetic-alloy", "hssg", "kanthal",
	"nichrome", "trinium", "vibrant-alloy" }
--- a recipe of a machine at a tier (GT ticks or seconds); unlocked after its machine and every item it takes (the mold
--- aside); without a machine: the crafting table
local function recipe(def)
	local name = def.name
	if data.raw.recipe[name] then name = name .. "-gt" end
	if data.raw.recipe[name] then error("158-fork-gt-parts: recipe " .. name .. " exists already") end
	local category, time = "crafting", def.seconds or 0.5
	if def.category then
		--- (issue #687: a recipe of the dump, already in Gregtorio's category and units)
		category, time = def.category, def.energy
	elseif def.machine then
		local t = def.tier or "lv"
		local top = TOP[def.machine] or "uxv"
		if TIER_INDEX[t] > TIER_INDEX[top] then t = top end
		category = t .. "-" .. def.machine .. "-recipes"
		time = (def.seconds or math.max(1, def.ticks) / 20) * SPEED[t]
	end
	data:extend({ {
		type = "recipe", name = name, categories = { category }, enabled = false, energy_required = time,
		ingredients = def.ingredients, results = def.results, main_product = def.results[1].name,
		--- the machine's row, as create_recipe (a recipe without one would follow its item into the Material parts tab)
		subgroup = def.subgroup or (category ~= "crafting" and ("subgroup-" .. category) or nil),
	} })
	OC.made(name)
	FORK_GT_PARTS.recipes[name] = true
	local groups = { category ~= "crafting" and OC.machine_techs(category) or nil }
	--- the mold too (issue #320): it stays in the machine's mold slot (150), but the recipe needs it there
	for _, i in pairs(def.ingredients) do
		--- (issue #687: a route of the dump also after its melt or cutting fluid)
		if i.type == "item" or def.category then groups[#groups + 1] = item_techs(i.name) end
	end
	if not OC.unlock_after(name, groups) then
		--- the machine and the input on branches without a common later technology: the latest of them
		local best, best_n
		for _, g in pairs(groups) do
			for _, t in pairs(g or {}) do
				local n = #ancestors(t)
				if not best or n > best_n then best, best_n = t, n end
			end
		end
		if best then
			fork_add_unlock(best, name)
			techs_made[name] = { best }
		end
	end
	made = made + 1
	return name
end

--- the platinum group: GTNH turns their dusts from ore and part processing into the platinum line's powders and residues
--- (issue #199); no piles of their dust here (they would make the dust outside the platinum line)
local PGM = { platinum = true, palladium = true, iridium = true, osmium = true, rhodium = true, ruthenium = true }
--- issue #691: the platinum line's powder or residue of a platinum group dust (157's PGM_DUST, bartworks'
--- PlatinumSludgeOutputs.convert)
local PGM_DUST = { ["platinum"] = "metallic-platinum-powder", ["palladium"] = "metallic-palladium-powder",
	["iridium"] = "iridium-metal-residue", ["osmium"] = "rarest-metal-mixture" }
--- the small and tiny piles of a material's dust (nil: Gregtorio has no dust of it, or a platinum group metal)
local function piles(d, m)
	if not d.dust or PGM[m] then return nil end
	local base = d.dust:match("^(.*)%-dust$") or d.dust
	return "small-pile-of-" .. base .. "-dust", "tiny-pile-of-" .. base .. "-dust"
end

--------------------------------------------------------------------------------
--- 0) CAST IRON (issue #448). GT New Horizons' Wrought Iron, which GT5-Unofficial merged into Cast Iron in May 2026
---    (b22dc69: Materials.WroughtIron = Materials.CastIron, "Cast Iron"); the name is GTNH's of today. GT's routes: an
---    iron nugget smelts into a cast iron nugget in the furnace (SmelterRecipes.java:60-62), 3 iron ingots or dusts and a
---    carbon dust give 3 ingots in the arc furnace (ArcFurnaceRecipes.java:522-530: 9 s, LV; Gregtorio's carbon dust is
---    the coal dust). Its parts come from the data like every metal's (1 and 2); GT casts none of them (ProcessingIngot.java:60
---    and the others leave CastIron out of the fluid solidifier; issue #674: it melts them, 143's melt, and casts the melt into
---    iron ingots, nuggets and blocks and the anvil, section 3). Iron arc-smelts into iron in GT now (157's ARC_INTO).
--------------------------------------------------------------------------------
local CAST_IRON = "cast-iron-ingot"
if CAST_IRON then
	add_item(CAST_IRON, sub_of("iron-ingot", "subgroup-smelting"), "z-cast-iron-0")
	add_item("cast-iron-nugget", sub_of("iron-ingot", "subgroup-smelting"), "z-cast-iron-a")
	data:extend({ {
		type = "recipe", name = "cast-iron-nugget-smelting", categories = { "smelting" }, enabled = false, energy_required = 10,
		ingredients = { item("iron-nugget") }, results = { item("cast-iron-nugget") }, main_product = "cast-iron-nugget",
		subgroup = "subgroup-smelting",
	} })
	OC.made("cast-iron-nugget-smelting")
	FORK_GT_PARTS.recipes["cast-iron-nugget-smelting"] = true
	OC.unlock_after("cast-iron-nugget-smelting", { item_techs("iron-nugget") })
	for _, from in pairs({ "iron-ingot", "iron-dust" }) do
		recipe{ name = "cast-iron-ingot-from-" .. from, machine = "arc-furnace", tier = "lv", seconds = 9,
			ingredients = { item(from, 3), item("coal-dust") }, results = { item(CAST_IRON, 3) } }
	end
end

--------------------------------------------------------------------------------
--- Issue #467: sections 1 and 2 are FORK_GT_PARTS.run(), called here and again at the end of 164: most metals of the
--- GTNH gap work (#355, #356, #386, ...) get their ingot in 164, after this file. A second run makes only what is
--- missing (an existing item or recipe is skipped) and reads the technologies anew.
--------------------------------------------------------------------------------
local new_parts, nuggets, routes, crafted, new_dusts = 0, 0, 0, 0, 0
--- issue #674: each metal's dust as the data names it
local DUST_NAME = {}
for m, d in pairs(DATA) do DUST_NAME[m] = d.dust end
--- issue #687: a route's row is its machine's of the tier, else of LV (199 would make a row without a name)
local function subgroup_of(category)
	local sg = "subgroup-" .. category
	if data.raw["item-subgroup"][sg] then return sg end
	return "subgroup-" .. category:gsub("^%a+%-", "lv-", 1)
end
function FORK_GT_PARTS.run()
	--- (load time: the lookups of item_techs follow this run's new and removed recipes, fork-producers.lua; no results
	--- are edited in place here)
	FORK_PRODUCERS.begin()
	tech_effects, ancestor_memo = nil, {}
	--------------------------------------------------------------------------------
	--- 1) THE NUGGETS (issue #223 B5 for every metal; the new nuggets of #227 first, the round takes one)
	--------------------------------------------------------------------------------
	--- the GT mass of metals with a nugget and no entry in the data
	local FALLBACK_MASS = { iron = 56, gold = 196, copper = 63, tin = 118, lead = 207, silver = 107, nickel = 58,
		beryllium = 9, thorium = 230, ledox = 98, realgar = 53, neodymium = 144, naquadah = 330, antimony = 121,
		molybdenum = 95 }
	local metals = {}
	for m in pairs(DATA) do metals[#metals + 1] = m end
	for m in pairs(FALLBACK_MASS) do
		if not DATA[m] then metals[#metals + 1] = m end
	end
	table.sort(metals)
	--- issue #674: GT's dust of a metal Gregtorio lacked it for (the data names it; GT, GT++ and bartworks make one for
	--- every metal). Its recipes come with GT's: the macerator of its parts from 157's recycling, the mixer, the blast
	--- furnace and the alloy blast smelter from section 3
	--- (the data's name: the first run sets d.dust to nil for a metal whose ingot comes later, in 164)
	for _, m in pairs(metals) do
		local d, dust = DATA[m], DUST_NAME[m]
		if dust and data.raw.item[m .. "-ingot"] then
			if add_item(dust, sub_of("iron-dust", "subgroup-macerator-dust"), "z-" .. dust) then new_dusts = new_dusts + 1 end
			d.dust = dust
		end
	end
	for _, m in pairs(metals) do
		local d = DATA[m] or { source = "gt", mass = FALLBACK_MASS[m], dust = (m == "antimony") and "antimony" or (m .. "-dust") }
		if d.dust and not data.raw.item[d.dust] then d.dust = nil end
		local ingot, nugget = m .. "-ingot", m .. "-nugget"
		for _, f in pairs(d.forms or {}) do
			if f == "nugget" and data.raw.item[ingot] and add_item(nugget, sub_of(ingot, "subgroup-smelting"), "z-" .. m .. "-a") then
				new_parts = new_parts + 1
			end
		end
		if data.raw.item[nugget] and data.raw.item[ingot] then
			local gtpp = d.source == "gtpp"
			if not data.raw.recipe[m .. "-nugget-from-ingot"] then
				nuggets = nuggets + 1
				recipe{ name = m .. "-nugget-from-ingot", machine = "alloy-smelter", tier = d.tier, seconds = not gtpp and 5 or nil,
					ticks = 2 * d.mass, subgroup = "subgroup-lv-alloy-smelter-recipes",
					ingredients = { item(ingot), item("mold") }, results = { item(nugget, 9), item("mold") } }
			end
			if not data.raw.recipe[m .. "-ingot-from-nuggets"] then
				recipe{ name = m .. "-ingot-from-nuggets", machine = "alloy-smelter", tier = d.tier, seconds = not gtpp and 10 or nil,
					ticks = 2 * d.mass, subgroup = "subgroup-lv-alloy-smelter-recipes",
					ingredients = { item(nugget, 9), item("mold") }, results = { item(ingot), item("mold") } }
			end
			local _, tiny = piles(d, m)
			--- (issue #849: GT files the nugget's maceration under macerator_recycling, so it is recycling as 157's: not
			--- made with the recycling setting off, hidden in Factoriopedia, unlocked by a hidden effect, see quiet_recycling)
			if tiny and not data.raw.recipe[m .. "-nugget-maceration"] then
				add_item(tiny, sub_of(d.dust, "subgroup-macerator-dust"), "z-" .. tiny)
				local rn = recipe{ name = m .. "-nugget-maceration", machine = "macerator", ticks = math.max(16, math.floor(d.mass / 9)),
					ingredients = { item(nugget) }, results = { item(tiny) } }
				data.raw.recipe[rn].hidden_in_factoriopedia = true
				FORK_GT_PARTS.recycling[rn] = { m = m, nugget = nugget, tiny = tiny, dust = d.dust }
				if not data.raw.recipe[d.dust .. "-from-tiny-piles"] then
					recipe{ name = d.dust .. "-from-tiny-piles", ingredients = { item(tiny, 9) }, results = { item(d.dust) } }
				end
			end
		end
	end

	--------------------------------------------------------------------------------
	--- 2) THE PARTS (issues #222 and #227), each part before the parts made from it
	--------------------------------------------------------------------------------
	local ORDER = { plate = "c", ["double-plate"] = "d1", ["triple-plate"] = "d2", ["quadruple-plate"] = "d3",
		["quintuple-plate"] = "d4", ["dense-plate"] = "e", ["superdense-plate"] = "f", foil = "g", rod = "h",
		["long-rod"] = "i", round = "j", bolt = "k", screw = "l", ring = "m", gear = "n", ["large-gear"] = "o",
		["item-casing"] = "p", ["small-spring"] = "q", spring = "r", ["fine-wire"] = "s", frame = "t", block = "u", rotor = "v" }
	local MULTI = { ["double-plate"] = 2, ["triple-plate"] = 3, ["quadruple-plate"] = 4, ["quintuple-plate"] = 5 }
	local NAME = { plate = "%s-plate", ["double-plate"] = "double-%s-plate", ["triple-plate"] = "triple-%s-plate",
		["quadruple-plate"] = "quadruple-%s-plate", ["quintuple-plate"] = "quintuple-%s-plate",
		["dense-plate"] = "dense-%s-plate", ["superdense-plate"] = "superdense-%s-plate", foil = "%s-foil", rod = "%s-rod",
		["long-rod"] = "long-%s-rod", bolt = "%s-bolt", screw = "%s-screw", round = "%s-round", ring = "%s-ring",
		["fine-wire"] = "fine-%s-wire", ["small-spring"] = "small-%s-spring", spring = "%s-spring",
		["item-casing"] = "%s-item-casing", frame = "%s-frame", block = "block-of-%s", gear = "%s-gear",
		["large-gear"] = "large-%s-gear", rotor = "%s-rotor" }
	--- vanilla items that are a form of a material (200's SPECIAL)
	local ALIAS = { ["iron-rod"] = "iron-stick", ["iron-gear"] = "iron-gear-wheel" }

	for _, m in pairs(metals) do
		local d = DATA[m]
		if d and data.raw.item[m .. "-ingot"] then
			local wanted = {}
			for _, f in pairs(d.forms) do wanted[f] = true end
			local ingot = m .. "-ingot"
			local sub = sub_of(ingot, "subgroup-smelting")
			local gtpp, bw = d.source == "gtpp", d.source == "bw"
			local M = d.mass
			local small = piles(d, m)
			--- GT: the material's processing voltage, else the recipe's own; GT++: the alloy's voltage (at least "low")
			local function tier(eu, low)
				if gtpp then
					local t = d.tier
					if low and TIER_INDEX[low] > TIER_INDEX[t] then t = low end
					return t
				end
				return d.tier or tier_of(eu)
			end
			local vm = (d.temp or 0) >= 2800 and 60 or 15
			--- the item of a form (a vanilla item where it is one)
			local function form(f)
				local name = string.format(NAME[f], m)
				return ALIAS[name] or name
			end
			local function part(f)
				local name = form(f)
				if not wanted[f] or data.raw.item[name] then return nil end
				add_item(name, sub, "z-" .. m .. "-" .. ORDER[f])
				new_parts = new_parts + 1
				return name
			end
			local n = part("plate")
			if n then recipe{ name = n, machine = "bending-machine", tier = tier(24), ticks = M,
				ingredients = { item(ingot) }, results = { item(n) } } end
			for _, f in pairs({ "double-plate", "triple-plate", "quadruple-plate", "quintuple-plate" }) do
				n = part(f)
				if n then recipe{ name = n, machine = "bending-machine", tier = tier(96, "mv"), ticks = M * MULTI[f],
					ingredients = { item(ingot, MULTI[f]) }, results = { item(n) } } end
			end
			n = part("dense-plate")
			if n then recipe{ name = n, machine = "bending-machine", tier = tier(96, "mv"), ticks = gtpp and 2 * M or 9 * M,
				ingredients = { item(ingot, 9) }, results = { item(n) } } end
			n = part("superdense-plate")
			if n then recipe{ name = n, machine = "compressor", tier = tier(96), ticks = gtpp and 4 * M or 32 * M,
				ingredients = { item(form("plate"), 64) }, results = { item(n) } } end
			n = part("foil")
			if n then recipe{ name = n, machine = "bending-machine", tier = tier(24), ticks = 2 * M,
				ingredients = { item(ingot) }, results = { item(n, 4) } } end
			n = part("rod")
			if n then
				local results = { item(n) }
				if small then
					add_item(small, sub_of(d.dust, "subgroup-macerator-dust"), "z-" .. small)
					results[2] = item(small, 2)
				end
				recipe{ name = n, machine = "lathe", tier = tier(16), ticks = gtpp and math.max(1, math.floor(M / 8)) or 5 * M,
					ingredients = { item(ingot) }, results = results }
				if small and not data.raw.recipe[d.dust .. "-from-small-piles"] then
					recipe{ name = d.dust .. "-from-small-piles", ingredients = { item(small, 4) }, results = { item(d.dust) } }
				end
			end
			n = part("long-rod")
			if n then recipe{ name = n, machine = "forge-hammer", tier = gtpp and "lv" or tier(16), ticks = M,
				ingredients = { item(form("rod"), 2) }, results = { item(n) } } end
			n = part("bolt")
			if n then
				if gtpp and not wanted["rod"] and not data.raw.item[form("rod")] then
					--- a GT++ element without a rod (rhugnor): the extruder's bolt recipe
					recipe{ name = n, machine = "extruder", tier = tier(0), ticks = 2 * M,
						ingredients = { item(ingot) }, results = { item(n, 8) } }
				elseif gtpp or bw then
					--- (issue #848: GT++'s and bartworks' loaders cut without a fluid, but GT's cutting map adds the water,
					--- distilled water and lubricant variants to every recipe: the water one, twice the loader's time)
					recipe{ name = n, machine = "cutting-machine", tier = tier(4), ticks = 4 * M,
						ingredients = { item(form("rod")), fluid("water", 0.4) }, results = { item(n, 4) } }
				else
					recipe{ name = n, machine = "cutting-machine", tier = tier(4), ticks = 4 * M,
						ingredients = { item(form("rod")), fluid("water", 0.4) }, results = { item(n, 4) } }
				end
			end
			n = part("screw")
			if n then recipe{ name = n, machine = "lathe", tier = gtpp and "lv" or tier(4), ticks = math.max(1, math.floor(M / 8)),
				ingredients = { item(form("bolt")) }, results = { item(n) } } end
			n = part("round")
			if n then recipe{ name = n, machine = "lathe", tier = "lv", ticks = math.max(1, math.floor(M / 4)),
				ingredients = { item(m .. "-nugget") }, results = { item(n) } } end
			n = part("ring")
			if n then recipe{ name = n, machine = "extruder", tier = tier(6 * vm), ticks = 2 * M,
				ingredients = { item(ingot) }, results = { item(n, 4) } } end
			n = part("fine-wire")
			if n then
				if bw then
					recipe{ name = n, machine = "wiremill", tier = tier(8 * vm), ticks = M,
						ingredients = { item(ingot) }, results = { item(n, 8) } }
				elseif gtpp then
					recipe{ name = n, machine = "wiremill", tier = "lv", seconds = 5,
						ingredients = { item(ingot) }, results = { item(n, 8) } }
				else
					recipe{ name = n, machine = "wiremill", tier = "lv", ticks = 100,
						ingredients = { item(ingot) }, results = { item(n, 4) } }
				end
			end
			n = part("small-spring")
			if n then recipe{ name = n, machine = "bending-machine", tier = tier(8), seconds = 5,
				ingredients = { item(form("rod")) }, results = { item(n, 2) } } end
			n = part("spring")
			if n then recipe{ name = n, machine = "bending-machine", tier = tier(16), seconds = 10,
				ingredients = { item(form("long-rod")) }, results = { item(n) } } end
			n = part("item-casing")
			if n then recipe{ name = n, machine = "alloy-smelter", tier = tier(15), seconds = 6.4,
				subgroup = "subgroup-lv-alloy-smelter-recipes",
				ingredients = { item(ingot, 2), item("mold") }, results = { item(n, 3), item("mold") } } end
			n = part("frame")
			if n then recipe{ name = n, machine = "assembling-machine", tier = tier(7), seconds = gtpp and 3 or 3.2,
				ingredients = { item(form("rod"), 4) }, results = { item(n) } } end
			n = part("block")
			if n then
				if bw then
					recipe{ name = n, machine = "extruder", tier = tier(8 * vm), ticks = 9 * M,
						ingredients = { item(ingot, 9) }, results = { item(n) } }
				else
					recipe{ name = n, machine = "compressor", tier = tier(2), seconds = 15,
						ingredients = { item(ingot, 9) }, results = { item(n) } }
				end
			end
			n = part("gear")
			if n then recipe{ name = n, machine = "extruder", tier = tier(8 * vm), ticks = M,
				ingredients = { item(ingot) }, results = { item(n) } } end
			n = part("large-gear")
			if n then recipe{ name = n, machine = "extruder", tier = tier(8 * vm), ticks = 5 * M,
				ingredients = { item(ingot, 4) }, results = { item(n) } } end
			n = part("rotor")
			if n then
				if gtpp then
					recipe{ name = n, machine = "extruder", tier = tier(0), ticks = 5 * M,
						ingredients = { item(ingot, 5) }, results = { item(n) } }
				else
					recipe{ name = n, machine = "assembling-machine", tier = tier(24), ticks = M,
						ingredients = { item(form("plate"), 4), item(form("ring")), fluid("soldering-alloy", 1.6) },
						results = { item(n) } }
				end
			end
		end
	end

	--------------------------------------------------------------------------------
	--- 2b) GT'S 1X CABLES OF GREGTORIO'S WIRES (issue #729, the maintainer's decision: only the cables of the 1x wires
	---    Gregtorio has, no 2x to 16x sizes): GT New Horizons has 1x cables of 52 materials; these are the ones whose
	---    wire Gregtorio has and whose cable it lacked. Section 3 gives them GT's insulation recipes (the assembler's
	---    cable map, gt.recipe.cable: the wire with molten rubber, or silicone or styrene-butadiene rubber and a pulp).
	---    The other sizes and the cables of metals without a Gregtorio wire stay out (tools/gtnh_map.py counts them).
	--------------------------------------------------------------------------------
	for _, m in pairs(FORK_GT_PARTS.cables) do
		local wire = data.raw.item[FORK_PART_NAME[m .. "-wire"] or m .. "-wire"]
		if wire then add_item(m .. "-cable", wire.subgroup, (wire.order or m) .. "-cable") end
	end

	--------------------------------------------------------------------------------
	--- 3) GT'S OTHER PART ROUTES (issue #687): GT New Horizons makes most parts in several machines (the cutting machine
	---    with water, distilled water, lubricant or dimensionally shifted superfluid, the bender's foils and plates, the
	---    extruder's bolts, rods and rotors, the wiremill's wires from rods, the forge hammer, the fluid solidifier and the
	---    lathe; issue #691: prototypes/data/gtnh-chemistry.lua the same for the distillery, electrolyzer, autoclave,
	---    centrifuge, chemical reactors, mixer and chemical bath; issue #692: prototypes/data/gtnh-metallurgy.lua for the
	---    alloy blast smelter, blast furnace, alloy smelter, furnace, arc furnace and compressor). prototypes/data/gtnh-part-routes.lua holds the recipes of these machines that Gregtorio lacks, as GT New
	---    Horizons' recipe dump has them (tools/gtnh_dump/), mapped onto Gregtorio's names and units by tools/gtnh_map.py
	---    (`route_imports`: the tier from GT's EU/t, at most the machine's highest category, GT's time x the tier's speed,
	---    a tenth of GT's litres); `devcheck.py check --gtnh-routes` writes it. Named gt-<verb>-<product>-from-<input>
	---    (-with-<fluid>), made when all their items exist and 155's unlock_after finds a technology after their machine,
	---    items and fluids (the second run makes the ones of 164's metals; the rest is FORK_GT_PARTS.routes_skipped,
	---    devcheck's section GTROUTESKIP). The extruder's and solidifier's shapes are 150's mold, which their machines hold.
	--------------------------------------------------------------------------------
	for _, list in pairs({ ROUTES, CHEMISTRY, METALLURGY }) do
	for _, e in pairs(list) do
		local ok = not data.raw.recipe[e[1]]
		for _, x in pairs(e.i or {}) do ok = ok and data.raw.item[x[1]] ~= nil end
		for _, o in pairs(e.o) do ok = ok and data.raw.item[o[1]] ~= nil end
		for _, f in pairs(e.f or {}) do ok = ok and data.raw.fluid[f[1]] ~= nil end
		for _, f in pairs(e.fo or {}) do ok = ok and data.raw.fluid[f[1]] ~= nil end
		--- (no pile of a platinum group dust, as above)
		for _, o in pairs(e.o) do
			local m = o[1]:match("^%a+%-pile%-of%-(%a+)%-dust$")
			if m and PGM[m] then ok = false end
		end
		if not ok then
			FORK_GT_PARTS.routes_skipped[e[1]] = FORK_GT_PARTS.routes_skipped[e[1]] or "an item or fluid is missing at 158's runs"
		elseif ok then
			local ing, res = {}, {}
			for _, x in pairs(e.i or {}) do ing[#ing + 1] = item(x[1], x[2]) end
			for _, f in pairs(e.f or {}) do ing[#ing + 1] = fluid(f[1], f[2]) end
			for _, o in pairs(e.o) do
				--- (issue #691: GT New Horizons turns a platinum group dust into the platinum line's powder or residue,
				--- two of it, as 157 does)
				local m = o[1]:match("^(%a+)%-dust$")
				if PGM_DUST[m] and data.raw.item[PGM_DUST[m]] then
					res[#res + 1] = item(PGM_DUST[m], 2 * o[2], o[3])
				else
					res[#res + 1] = item(o[1], o[2], o[3])
				end
			end
			for _, f in pairs(e.fo or {}) do res[#res + 1] = fluid(f[1], f[2]) end
			--- (issue #692: the alloy smelter's mold, which 150 moves into its slot)
			if e.mold then
				ing[#ing + 1] = item("mold")
				res[#res + 1] = item("mold")
			end
			--- (only with a technology after its machine, items and fluids: no fallback to the latest of them; a route
			--- whose inputs come later is tried again by the second run)
			data:extend({ { type = "recipe", name = e[1], categories = { e.cat }, enabled = false, energy_required = e.e,
				ingredients = ing, results = res, main_product = res[1].name, subgroup = subgroup_of(e.cat) } })
			local groups = { OC.machine_techs(e.cat) }
			for _, i in pairs(ing) do groups[#groups + 1] = item_techs(i.name) end
			if OC.unlock_after(e[1], groups) then
				OC.made(e[1])
				FORK_GT_PARTS.recipes[e[1]] = true
				FORK_GT_PARTS.imported[e[1]] = true
				FORK_GT_PARTS.routes_skipped[e[1]] = nil
				routes = routes + 1
			else
				data.raw.recipe[e[1]] = nil
				FORK_GT_PARTS.routes_skipped[e[1]] = "no technology after its machine, items and fluids"
			end
		end
	end
	end

	--------------------------------------------------------------------------------
	--- 4) GT'S CRAFTING TABLE RECIPES OF THE PARTS (issue #688): GT New Horizons makes most parts by hand too, with its
	---    tools (the hammer for plates, the file for rods, the saw for bolts, the wire cutter for wires, the wrench for
	---    gears, ...). prototypes/data/gtnh-part-crafting.lua holds the recipes Gregtorio lacks, as GT New Horizons'
	---    recipe dump has them, GT's tools as #612's charges (148's FORK_TOOLS: a craft uses one charge of each tool;
	---    GT's mortar, soft mallet and the other tools Gregtorio does not have leave their recipes out), written by
	---    `devcheck.py check --gtnh-crafting`. Category crafting-table-recipes, as 148's, made when all their items exist
	---    and unlocked like the routes above.
	--------------------------------------------------------------------------------
	for _, e in pairs(CRAFTING) do
		local ok = not data.raw.recipe[e[1]] and data.raw.item[e.p] ~= nil
		for _, x in pairs(e.i) do ok = ok and data.raw.item[x[1]] ~= nil end
		if not ok then
			FORK_GT_PARTS.routes_skipped[e[1]] = FORK_GT_PARTS.routes_skipped[e[1]] or "an item is missing at 158's runs"
		else
			local ing = {}
			for _, x in pairs(e.i) do ing[#ing + 1] = item(x[1], x[2]) end
			data:extend({ { type = "recipe", name = e[1], categories = { "crafting-table-recipes" }, enabled = false,
				energy_required = 1, ingredients = ing, results = { item(e.p, e.n) }, main_product = e.p,
				subgroup = sub_of(e.p, nil) } })
			local groups = {}
			for _, i in pairs(ing) do groups[#groups + 1] = item_techs(i.name) end
			if OC.unlock_after(e[1], groups) then
				OC.made(e[1])
				FORK_GT_PARTS.recipes[e[1]] = true
				FORK_GT_PARTS.imported[e[1]] = true
				FORK_GT_PARTS.routes_skipped[e[1]] = nil
				crafted = crafted + 1
			else
				data.raw.recipe[e[1]] = nil
				FORK_GT_PARTS.routes_skipped[e[1]] = "no technology after its items"
			end
		end
	end
	FORK_PRODUCERS.finish()
end
FORK_GT_PARTS.run()

--- issue #448: GTNH's ULV machine casing and hull of cast iron (AssemblerRecipes.java:2580-2586: 8 plates; MTERecipeLoader
--- registerHulls "PHP", "CMC": 2 wood plates, a cast iron plate, the casing, 2 lead cables). Gregtorio keeps its planks
--- and red alloy cables (it has no lead cable); the iron plates become cast iron ones
if CAST_IRON and data.raw.item["cast-iron-plate"] then
	for _, name in pairs({ "ulv-machine-casing", "ulv-machine-hull" }) do
		for _, i in pairs(data.raw.recipe[name].ingredients) do
			if i.name == "iron-plate" then i.name = "cast-iron-plate" end
		end
	end
	--- issue #446: GT's forge hammer plate (ProcessingIngot.java:107-116: 3 ingots -> 2 plates, mass ticks, 16 EU/t), so the
	--- steam forge hammer makes the cast iron plates of the high pressure steam machines (101) in the steam age
	recipe{ name = "cast-iron-plate-forge-hammer", machine = "forge-hammer", tier = "lv", ticks = 56,
		ingredients = { item(CAST_IRON, 3) }, results = { item("cast-iron-plate", 2) } }
end

FORK_CASTING.run()
--- issue #687: called by data-final-fixes.lua after it disabled the vanilla technologies: a recipe of sections 3 and 4 that
--- only a disabled technology unlocked goes (155's unlock_after may have taken one, the vanilla Lubricant)
function FORK_GT_PARTS.drop_locked_routes()
	local unlocked = {}
	for _, t in pairs(data.raw.technology) do
		if t.enabled ~= false and not t.hidden then
			for _, e in pairs(t.effects or {}) do
				if e.type == "unlock-recipe" then unlocked[e.recipe] = true end
			end
		end
	end
	local n = 0
	for name in pairs(FORK_GT_PARTS.imported) do
		local r = data.raw.recipe[name]
		if r and r.enabled == false and not unlocked[name] then
			data.raw.recipe[name] = nil
			FORK_GT_PARTS.recipes[name] = nil
			FORK_GT_PARTS.imported[name] = nil
			FORK_GT_PARTS.routes_skipped[name] = "only a disabled vanilla technology unlocked it"
			n = n + 1
		end
	end
	--- issue #691: 161 moves the chains of the dimensions' ores after 158 has unlocked (bauxite dust to Reach the Moon):
	--- an imported recipe whose ingredient nothing makes at its technology or before goes too
	local tech_of, makers, memo = {}, {}, {}
	for tname, t in pairs(data.raw.technology) do
		if t.enabled ~= false and not t.hidden then
			for _, e in pairs(t.effects or {}) do
				if e.type == "unlock-recipe" then
					tech_of[e.recipe] = tech_of[e.recipe] or {}
					table.insert(tech_of[e.recipe], tname)
				end
			end
		end
	end
	for rname, r in pairs(data.raw.recipe) do
		if not r.hidden and (r.enabled ~= false or tech_of[rname]) then
			for _, res in pairs(r.results or {}) do
				makers[res.name] = makers[res.name] or {}
				table.insert(makers[res.name], rname)
			end
		end
	end
	local function closure(t)
		if memo[t] then return memo[t] end
		local seen, stack = { [t] = true }, { t }
		while #stack > 0 do
			for _, pre in pairs((data.raw.technology[table.remove(stack)] or {}).prerequisites or {}) do
				if not seen[pre] then seen[pre] = true; stack[#stack + 1] = pre end
			end
		end
		memo[t] = seen
		return seen
	end
	local late = 0
	for name in pairs(FORK_GT_PARTS.imported) do
		local r = data.raw.recipe[name]
		local t = r and r.enabled == false and (tech_of[name] or {})[1]
		if t then
			local before = closure(t)
			for _, i in pairs(r.ingredients or {}) do
				local ok = makers[i.name] == nil   -- (nothing makes it: mined or from the start)
				--- (plan #878: or a map vein gives it, as Venus' quantium dust)
				for vt in pairs(FORK_ORE_CHAIN.vein_techs[i.name] or {}) do ok = ok or vt == "start" or before[vt] == true end
				for _, m in pairs(makers[i.name] or {}) do
					--- (issue #836: a maker this loop dropped before is gone and makes nothing)
					local mr = m ~= name and data.raw.recipe[m]
					if mr and mr.enabled ~= false then ok = true end
					for _, mt in pairs(mr and tech_of[m] or {}) do ok = ok or before[mt] == true end
					if ok then break end
				end
				if not ok then
					for _, tn in pairs(tech_of[name]) do
						local effects = data.raw.technology[tn].effects
						for k = #effects, 1, -1 do
							if effects[k].type == "unlock-recipe" and effects[k].recipe == name then table.remove(effects, k) end
						end
					end
					data.raw.recipe[name] = nil
					FORK_GT_PARTS.recipes[name] = nil
					FORK_GT_PARTS.imported[name] = nil
					FORK_GT_PARTS.routes_skipped[name] = "an input comes later than its technology (161's moves)"
					late = late + 1
					break
				end
			end
		end
	end
	n = n + late
	log("FORK-GT-PARTS: " .. n .. " of GT's imported recipes dropped: only a disabled vanilla technology unlocked them, or an input comes later")
end
function FORK_GT_PARTS.log(when)
	log("FORK-GT-PARTS (" .. when .. "): " .. new_parts .. " new parts and nuggets (issues #222, #227), " .. new_dusts
		.. " new dusts (issue #674), GT's nugget recipes of "
		.. nuggets .. " metals (issue #223), " .. routes .. " of GT's other part routes (issue #687), " .. crafted .. " of GT's crafting table recipes of parts (issue #688), " .. made .. " recipes; casting: " .. FORK_CASTING.casts .. " casts")
end
FORK_GT_PARTS.log("158")
