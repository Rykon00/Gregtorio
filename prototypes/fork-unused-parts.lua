--------------------------------------------------------------------------------
--- FORK UNUSED PARTS (issue #844)
--- Issue #227 gave every metal the parts GT New Horizons generates for its material, "not only those a recipe uses". In
--- GTNH NEI hides the ones nothing needs; in Factorio every one is a prototype, a Factoriopedia entry, a row in the item
--- lists and a line in a technology's unlock list. The maintainer's decision on #844: parts that no recipe uses go.
---
--- A part is an item named after a form of a material (FORMS below: the plates up to superdense, foil, rod, long rod,
--- round, bolt, screw, ring, gears, rotor, item casing, springs, fine wire, frame) whose material has an ingot, a dust or
--- a gem. Ingots, nuggets, blocks, dusts, wires and cables are the materials themselves and stay.
--- A part is used when
---   * a shown recipe takes it and makes something worth having: an item or fluid that is no base form of the part's
---     material (its ingot, hot ingot, nugget, dust and piles, block, gem, melt) and no part that is unused itself
---     (repeated to a fixed point: a long rod that only an unused spring takes is unused too). Recycling (157), melting
---     and casting (143) and the part's own way back to its ingot or dust are no use;
---   * or any other prototype names it (a technology's research trigger or science pack, an entity's mining result,
---     place result, burnt result, a tip, mod data ...), or names a recipe that takes or makes it (a fixed recipe, a tip),
---     or a JSON migration renames old items to it (prototypes/data/item-renames.lua).
--- FORK_UNUSED_PARTS.run(), from data-final-fixes.lua after every file that makes, changes or drops a recipe (after
--- 158's drop_locked_routes), removes every unused part with each recipe that takes it, strips it from the results of the
--- others (a recipe left with only base forms of a material, such as the lathe's small dust piles, goes too) and removes
--- the technology effects of the recipes it removed. `FORK-UNUSED-PART` in the log names each part. devcheck fails for
--- a part that is unused after the load (checkmod calls FORK_UNUSED_PARTS.analyse() at the end of the data stage).
--------------------------------------------------------------------------------

--- required here, not in analyse(): devcheck's checkmod calls analyse() from its own mod, where the path does not resolve
local ITEM_RENAMES = require("prototypes.data.item-renames")

FORK_UNUSED_PARTS = { removed = {}, recipes = {}, stripped = 0 }

--- the forms of a part: prefix, suffix (the longest first: superdense-x-plate before x-plate)
local FORMS = {
	{ "superdense-", "-plate" }, { "dense-", "-plate" }, { "double-", "-plate" }, { "triple-", "-plate" },
	{ "quadruple-", "-plate" }, { "quintuple-", "-plate" }, { "long-", "-rod" }, { "large-", "-gear" }, { "fine-", "-wire" },
	{ "small-", "-spring" }, { "", "-item-casing" }, { "", "-plate" }, { "", "-foil" }, { "", "-rod" }, { "", "-round" },
	{ "", "-bolt" }, { "", "-screw" }, { "", "-ring" }, { "", "-gear" }, { "", "-rotor" }, { "", "-spring" }, { "", "-frame" },
}

local function item_proto(name)
	for t in pairs(defines.prototypes.item) do
		local it = data.raw[t] and data.raw[t][name]
		if it then return it, t end
	end
	return nil
end

--- the material of a part, or nil when `name` is no part
local function material_of(name)
	for _, f in ipairs(FORMS) do
		local pre, suf = f[1], f[2]
		if #name > #pre + #suf and name:sub(1, #pre) == pre and name:sub(-#suf) == suf then
			local m = name:sub(#pre + 1, #name - #suf)
			if item_proto(m .. "-ingot") or item_proto(m .. "-dust") or item_proto(m .. "-gem") then return m end
		end
	end
	return nil
end
FORK_UNUSED_PARTS.material_of = material_of

--- the base forms of material `m`: what recycling, melting and the way back give
local function base_forms(m)
	return { [m .. "-ingot"] = true, ["hot-" .. m .. "-ingot"] = true, [m .. "-nugget"] = true, [m .. "-dust"] = true,
		["small-pile-of-" .. m .. "-dust"] = true, ["tiny-pile-of-" .. m .. "-dust"] = true, ["block-of-" .. m] = true,
		[m .. "-block"] = true, [m .. "-gem"] = true, [m] = true, ["molten-" .. m] = true, ["mold"] = true }
end

local function is_recycling(name)
	return name:find("^recycling%-") ~= nil or (FORK_RECYCLING and (FORK_RECYCLING.recipes[name] or FORK_RECYCLING.blocks[name]))
end

--- mod data that only records facts about recipes for the scripts (each mold recipe's mold, issue #316; the recipes
--- 168 moved up a tier, issue #724): naming a recipe there is no use of it, and an entry of a removed recipe goes
local BOOKKEEPING = { ["fork-mold-recipes"] = function(d, gone) for r in pairs(gone) do d[r] = nil end end,
	["fork-gtnh-raised"] = function(d, gone) for r in pairs(gone) do if d.recipes then d.recipes[r] = nil end end end }

--- every string any prototype except the recipes and the technologies' unlock effects holds (the names it refers to),
--- an item's own name left out
local function referenced()
	local refs, seen = {}, {}
	local who
	local function walk(v, self)
		if type(v) == "string" then
			if v ~= self then refs[v] = refs[v] or who end
		elseif type(v) == "table" and not seen[v] then
			seen[v] = true
			for k, x in pairs(v) do
				if type(k) == "string" and k ~= self then refs[k] = refs[k] or who end
				walk(x, self)
			end
		end
	end
	for t, protos in pairs(data.raw) do
		if t ~= "recipe" and t ~= "item-subgroup" and t ~= "item-group" then
			for name, p in pairs(protos) do
				who = t .. "/" .. name
				if t == "mod-data" and BOOKKEEPING[name] then
					-- (nothing)
				elseif t == "technology" then
					walk(p.research_trigger, name)
					walk(p.unit, name)
				elseif type(p) == "table" then
					for k, x in pairs(p) do
						if k ~= "name" and k ~= "subgroup" and k ~= "order" and k ~= "localised_name"
							and k ~= "localised_description" then walk(x, name) end
					end
				end
			end
		end
	end
	return refs
end

--- `parts`: name -> material of every part; `used`: name -> the reason it is used; `unused`: sorted names
function FORK_UNUSED_PARTS.analyse()
	local parts = {}
	for t in pairs(defines.prototypes.item) do
		for name in pairs(data.raw[t] or {}) do
			local m = material_of(name)
			if m then parts[name] = m end
		end
	end
	local refs = referenced()
	--- an item a JSON migration renames old items to (prototypes/data/item-renames.lua) stays: old saves hold it
	for _, pair in ipairs(ITEM_RENAMES) do refs[pair[2]] = refs[pair[2]] or "migrations/*.json" end
	local used = {}
	for p in pairs(parts) do
		if refs[p] then used[p] = "referenced by " .. refs[p] end
	end
	--- a recipe a prototype names (a fixed recipe, a tip): what it takes and makes stays
	for rname, r in pairs(data.raw.recipe) do
		if refs[rname] then
			for _, list in pairs({ r.ingredients or {}, r.results or {} }) do
				for _, x in pairs(list) do
					if parts[x.name] and not used[x.name] then used[x.name] = "recipe " .. rname .. " is referenced by " .. refs[rname] end
				end
			end
		end
	end
	--- the recipes that take parts
	local takers = {}
	for rname, r in pairs(data.raw.recipe) do
		if not r.hidden and not is_recycling(rname) then
			for _, i in pairs(r.ingredients or {}) do
				if parts[i.name] then
					takers[i.name] = takers[i.name] or {}
					table.insert(takers[i.name], r)
				end
			end
		end
	end
	local changed = true
	while changed do
		changed = false
		for p, list in pairs(takers) do
			if not used[p] then
				local base = base_forms(parts[p])
				for _, r in ipairs(list) do
					for _, x in pairs(r.results or {}) do
						if x.name ~= p and not base[x.name] and (not parts[x.name] or used[x.name]) then
							used[p] = "recipe " .. r.name
							break
						end
					end
					if used[p] then changed = true break end
				end
			end
		end
	end
	local unused = {}
	for p in pairs(parts) do
		if not used[p] then unused[#unused + 1] = p end
	end
	table.sort(unused)
	return { parts = parts, used = used, unused = unused, refs = refs }
end

--- remove every unused part (see the header)
function FORK_UNUSED_PARTS.run()
	if FORK_UNUSED_PARTS_DRY then return end              -- (a measuring mod's data.lua may set it)
	local a = FORK_UNUSED_PARTS.analyse()
	local refs = a.refs
	local gone = {}
	for _, p in pairs(a.unused) do gone[p] = true end
	if not next(gone) then return end
	local function only_base(results)
		for _, x in pairs(results) do
			local m = x.name:match("^(.+)%-ingot$") or x.name:match("^(.+)%-dust$") or x.name:match("^(.+)%-nugget$")
				or x.name:match("^small%-pile%-of%-(.+)%-dust$") or x.name:match("^tiny%-pile%-of%-(.+)%-dust$")
				or x.name:match("^molten%-(.+)$")
			if not m and x.name ~= "mold" then return false end
		end
		return true
	end
	local deleted, lost = {}, {}
	for rname, r in pairs(data.raw.recipe) do
		local drop = false
		for _, i in pairs(r.ingredients or {}) do
			if gone[i.name] then drop = true break end
		end
		if not drop then
			local kept, stripped = {}, false
			for _, x in pairs(r.results or {}) do
				if gone[x.name] then stripped = true else kept[#kept + 1] = x end
			end
			if stripped then
				if #kept == 0 or only_base(kept) then
					drop = true
				else
					r.results = kept
					if r.main_product and gone[r.main_product] then r.main_product = kept[1].name end
					FORK_UNUSED_PARTS.stripped = FORK_UNUSED_PARTS.stripped + 1
				end
			end
		end
		if drop then
			deleted[rname] = true
			for _, x in pairs(r.results or {}) do lost[x.name] = true end
		end
	end
	--- A dust pile that lost a producer here (the lathe's small piles of a rod) and is now made only from its own material
	--- (the split of its dust at the crafting table) and taken only back into it is no use either: it goes with those
	--- recipes, else a pile -> dust recipe would wait for a pile nothing makes
	local piles = 0
	for p in pairs(lost) do
		local m = type(p) == "string" and (p:match("^small%-pile%-of%-(.+)%-dust$") or p:match("^tiny%-pile%-of%-(.+)%-dust$"))
		local t
		if m then t = select(2, item_proto(p)) end
		if t and not refs[p] then
			local base = base_forms(m)
			local function own(list)
				for _, x in pairs(list or {}) do
					if x.name ~= p and not base[x.name] and not x.name:find("%-usage$") then return false end
				end
				return true
			end
			local recipes, useful = {}, false
			for rname, r in pairs(data.raw.recipe) do
				if not deleted[rname] then
					local makes, takes = false, false
					for _, x in pairs(r.results or {}) do if x.name == p then makes = true end end
					for _, x in pairs(r.ingredients or {}) do if x.name == p then takes = true end end
					if makes or takes then
						if r.hidden or not own(r.ingredients) or not own(r.results) then useful = true break end
						recipes[#recipes + 1] = rname
					end
				end
			end
			if not useful then
				for _, rname in pairs(recipes) do deleted[rname] = true end
				gone[p] = true
				piles = piles + 1
			end
		end
	end
	for name, clean in pairs(BOOKKEEPING) do
		local md = data.raw["mod-data"] and data.raw["mod-data"][name]
		if md and md.data then clean(md.data, deleted) end
	end
	for rname in pairs(deleted) do
		data.raw.recipe[rname] = nil
		FORK_UNUSED_PARTS.recipes[rname] = true
		if FORK_RECYCLING then
			FORK_RECYCLING.recipes[rname] = nil
			FORK_RECYCLING.blocks[rname] = nil
		end
	end
	for _, tech in pairs(data.raw.technology) do
		if tech.effects then
			local kept, dropped = {}, false
			for _, e in pairs(tech.effects) do
				if e.type == "unlock-recipe" and deleted[e.recipe] then dropped = true else kept[#kept + 1] = e end
			end
			if dropped then tech.effects = kept end
		end
	end
	local n, r = 0, 0
	for p in pairs(gone) do
		local _, t = item_proto(p)
		data.raw[t][p] = nil
		FORK_UNUSED_PARTS.removed[p] = true
		n = n + 1
		log("FORK-UNUSED-PART: " .. p)
	end
	for _ in pairs(deleted) do r = r + 1 end
	--- the rows of the item group "Material parts" (200) left without an item go too
	local filled = {}
	for t in pairs(defines.prototypes.item) do
		for _, it in pairs(data.raw[t] or {}) do if it.subgroup then filled[it.subgroup] = true end end
	end
	for _, list in pairs({ data.raw.recipe, data.raw.fluid }) do
		for _, x in pairs(list) do if x.subgroup then filled[x.subgroup] = true end end
	end
	for name, sg in pairs(data.raw["item-subgroup"]) do
		if sg.group == "material-parts" and not filled[name] then
			data.raw["item-subgroup"][name] = nil
			log("FORK-UNUSED-PART: row " .. name .. " is empty")
		end
	end
	log("FORK-UNUSED-PARTS: " .. (n - piles) .. " parts no recipe uses and " .. piles .. " dust piles nothing else makes removed with "
		.. r .. " recipes, " .. FORK_UNUSED_PARTS.stripped .. " recipes lost a result (issue #844)")
end
