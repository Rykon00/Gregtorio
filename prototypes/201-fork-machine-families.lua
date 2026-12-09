--------------------------------------------------------------------------------
--- FORK: MACHINE FAMILIES FOR THE ME PATTERN TOOLTIP (issue #853)
---
--- An encoded ME pattern names the machine its recipe belongs to (me-network issue 850). A recipe of Gregtorio runs in
--- every tier of its family (LV to MAX Lathe take `lv-lathe-recipes`), so the pattern names the family without a tier,
--- "Lathe". This file groups the recipe categories of this mod's crafting machines into families: the category without
--- its `-recipes` suffix and its tier prefix (steam, LV to MAX), so `lv-lathe-recipes` to `uxv-lathe-recipes` are the
--- family `lathe` and `steam-macerator-recipes` belongs to `macerator`; an untiered category (`coke-oven-recipes`) is a
--- family of its own. The categories that exist before this mod (the base game's and Space Age's, `smelting`,
--- `crafting`, ...) are left to me-network's own naming.
---
--- Each family's icon is the lowest machine that takes its lowest category (the LV Lathe, the Steam Macerator), its name
--- the locale key `gregtorio-machine-family.<family>` (locale/en/fork.cfg, GT New Horizons' machine name without the
--- tier). me-network gets them through `ME_NETWORK.set_machine_family` when it has that function; an older me-network
--- loads without them. devcheck fails for a category of a machine of this mod outside every family, and for a family
--- without its name (section MACHINEFAMILY).
---
--- Loaded at the end of data.lua, after every file that makes a machine.
--------------------------------------------------------------------------------

FORK_MACHINE_FAMILIES = { families = {}, of = {}, registered = 0 }

local TIERS = { "steam", "lv", "mv", "hv", "ev", "iv", "luv", "zpm", "uv", "uhv", "uev", "uiv", "umv", "uxv", "max" }
local TIER_INDEX = {}
for i, t in ipairs(TIERS) do TIER_INDEX[t] = i end

--- the tier index of a name with a tier prefix (`lv-lathe`, `lv-lathe-recipes`), 0 without one
local function tier_of(name)
	local prefix = name:match("^([a-z]+)%-")
	return prefix and TIER_INDEX[prefix] or 0
end

--- `lv-lathe-recipes` -> `lathe`, `coke-oven-recipes` -> `coke-oven`
function FORK_MACHINE_FAMILIES.family_of(category)
	local id = category:gsub("%-recipes$", "")
	local prefix = id:match("^([a-z]+)%-")
	if prefix and TIER_INDEX[prefix] then id = id:sub(#prefix + 2) end
	return id
end

local function hidden(p)
	if p.hidden then return true end
	for _, flag in pairs(p.flags or {}) do if flag == "hidden" then return true end end
	return false
end

local machines = {}
for _, t in pairs({ "assembling-machine", "furnace" }) do
	for name, p in pairs(data.raw[t] or {}) do
		if not FORK_FOREIGN_MACHINES[t .. "/" .. name] and not hidden(p) then machines[#machines + 1] = p end
	end
end
table.sort(machines, function(a, b) return a.name < b.name end)

--- the machine named after a category (`lv-lathe` for `lv-lathe-recipes`, `steam-macerator` for
--- `steam-macerator-recipes`), if it is one of this mod's
local by_name = {}
for _, m in ipairs(machines) do by_name[m.name] = m end
local function named_machine(category)
	return by_name[category:gsub("%-recipes$", "")]
end

--- the categories of the families: those of this mod's machines, and those of a machine named after them (the steam
--- macerators take `steam-macerator-recipes` only from the end of data-final-fixes.lua, issue #447)
local categories = {}
for _, m in ipairs(machines) do
	for _, category in pairs(m.crafting_categories or {}) do categories[#categories + 1] = category end
end
for category in pairs(data.raw["recipe-category"]) do
	if named_machine(category) then categories[#categories + 1] = category end
end
table.sort(categories)

--- family -> { name, categories = {...} }
do
	for _, category in ipairs(categories) do
		if not FORK_FOREIGN_CATEGORIES[category] and data.raw["recipe-category"][category] then
			local id = FORK_MACHINE_FAMILIES.family_of(category)
			local f = FORK_MACHINE_FAMILIES.families[id]
			if not f then
				f = { name = id, categories = {}, set = {} }
				FORK_MACHINE_FAMILIES.families[id] = f
			end
			if not f.set[category] then
				f.set[category] = true
				f.categories[#f.categories + 1] = category
				FORK_MACHINE_FAMILIES.of[category] = id
			end
		end
	end
end

--- the lowest category, and its machine: the one named after it, else the lowest that takes it: by tier, then the one
--- with fewest categories (the LV Lathe before the Industrial Lathe), then by name
for id, f in pairs(FORK_MACHINE_FAMILIES.families) do
	table.sort(f.categories, function(a, b)
		local ta, tb = tier_of(a), tier_of(b)
		if ta ~= tb then return ta < tb end
		return a < b
	end)
	local lowest = f.categories[1]
	local best, key = named_machine(lowest), nil
	for _, m in ipairs(best and {} or machines) do
		local takes = false
		for _, c in pairs(m.crafting_categories or {}) do if c == lowest then takes = true end end
		if takes then
			local k = { tier_of(m.name) == 0 and 99 or tier_of(m.name), #m.crafting_categories, m.name }
			if not key or k[1] < key[1] or (k[1] == key[1] and (k[2] < key[2] or (k[2] == key[2] and k[3] < key[3]))) then
				best, key = m, k
			end
		end
	end
	f.icon_entity = best and best.name
	f.localised_name = { "gregtorio-machine-family." .. id }
	f.set = nil
end

if ME_NETWORK and ME_NETWORK.set_machine_family then
	local ids = {}
	for id in pairs(FORK_MACHINE_FAMILIES.families) do ids[#ids + 1] = id end
	table.sort(ids)
	for _, id in ipairs(ids) do
		local f = FORK_MACHINE_FAMILIES.families[id]
		ME_NETWORK.set_machine_family { name = "gregtorio-" .. id, localised_name = f.localised_name,
			icon_entity = f.icon_entity, categories = f.categories }
		FORK_MACHINE_FAMILIES.registered = FORK_MACHINE_FAMILIES.registered + 1
	end
end

local count = 0
for _ in pairs(FORK_MACHINE_FAMILIES.families) do count = count + 1 end
log("FORK-MACHINE-FAMILIES: " .. count .. " machine families, " .. FORK_MACHINE_FAMILIES.registered
	.. " registered with me-network (issue #853)")
