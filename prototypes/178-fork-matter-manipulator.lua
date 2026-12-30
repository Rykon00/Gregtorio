--------------------------------------------------------------------------------
--- FORK: THE MATTER MANIPULATORS (issue #910, asked for by Sunken; strictly GTNH's tiers)
--- GTNH's Matter Manipulator (GTNewHorizons/MatterManipulator, ItemMatterManipulator.ManipulatorTier; recipes:
--- NewHorizonsCoreMod scripts/ScriptMatterManipulator.java) builds planned structures around the player from what it
--- carries. Factorio's personal roboport does the same, so the four MKs are `roboport-equipment` for the grids of the
--- mechanical armor (177), without a script; the robots are the player's own T1 Construction Robots.
---          tier  range  blocks per step   charge   | radius  robots  charging stations
---   MK0    HV    32     16 per 20 ticks   10M EU   | 16      10      2 x 500 kW
---   MKI    IV    64     32 per 10 ticks   100M EU  | 32      25      4 x 1 MW
---   MKII   LuV   128    64 per 5 ticks    1G EU    | 64      50      8 x 2 MW
---   MKIII  ZPM   all    config, 5 ticks   10G EU   | 100     100     16 x 4 MW
--- The radius is half of GTNH's range: the full one would make the MK0 almost as wide as the Roboport Mk1 (40), and the
--- engine has no unlimited one. GTNH's speed per step becomes the number of robots and how fast they are charged.
--- Differences the engine sets: a personal roboport builds, upgrades and deconstructs, while GTNH's MK0 can only place;
--- GTNH's MKI takes blocks out of the ME network and its MKII copies: the material comes from the inventory here (the
--- personal logistics of me-network fills it), copying is Factorio's blueprint.
--- Grid: 2 x 2 cells, beside an Armor Core in 5 x 5 and beside a core and two Sprint Boosters in 5 x 7. The MK0 goes into
--- every grid, the MKI and later only into the grid of IV (177's category mechanical-armor-t2).
--- (me-network's ME Wireless Terminal Module is 2 x 2 as well: it fits beside core and MK0 in 5 x 5; in 5 x 7 it takes the
--- place of one pair of Sprint Boosters.)
--- Power: a roboport takes energy only to charge robots. A T1 Construction Robot uses 4 kJ a tile and holds 1.5 MJ, so the
--- Armor Core (Nano, 333 MJ) is worth about 80 000 tiles of flight, a thousand ghosts and more. Its own buffer is small on
--- purpose (GTNH's charge would be ten cores in the MK0): the core is what carries a building session.
---
--- Stand-ins (Gregtorio has no Thaumcraft, Ender IO skulls, IC2 teleporter, GraviSuite, or gets the part later):
---   * HV superconductor wire (Gregtorio: IV, the Large Extractor) -> energetic alloy wire, as in the Armor Core (Nano);
---     IV -> indovanadium wire, LuV -> yttrium barium cuprate cable, ZPM -> palladium-naqindium wire: the superconductors of
---     Gregtorio's field generators and energy hatches of these tiers;
---   * Thaumcraft's primal charm (a charm with a crystal of every primal aspect) -> an exquisite diamond; the equal trade
---     focus (a wand's crystal that swaps a block for another) -> the ender eye lens, a focus that belongs to teleporting;
---     thaumium (a magic metal harder than steel) -> vanadium steel, the hard steel of HV;
---   * Ender IO's tormented enderman skull (the "computer" of the MK0 is an Enderman's head) -> an eye of ender;
---     2000 L of liquid ender -> the 8 ender pearls it is molten from; enderium (Gregtorio: ZPM) -> end steel;
---   * IC2's teleporter -> the Ender Chest, Gregtorio's own block that moves things without a way between;
---   * the lapotronic energy orb cluster in the MKII (Gregtorio: ZPM science) -> the 8 orbs it is made of; the MKII's 2 UV
---     circuits (Gregtorio: ZPM science) -> 4 ZPM circuits;
---   * quantium (Gregtorio: UHV) -> osmiridium; GraviSuite's gravitation engine (24 LuV superconductor wires around two
---     superconducting coils) -> the superconducting coil block; the red zircon lens -> the fayalite lens, a lens from
---     Ross128b as well;
---   * mysterious crystal (Gregtorio: UHV) -> trinium, the metal of the same core's casings; the magneto-resonatic lens
---     (Gregtorio: UV) -> the lanthanum hexaboride lens; the 16 stable baryon and lepton containment units (Gregtorio: the
---     Large Hadron Collider, UXV) -> 8 quantum stars;
---   * AE2's quantum ring x 8 and link chamber -> me-network's Quantum Bridge, which is both; the 4096k component
---     (Gregtorio: UV) -> four 1024k components; the fluid interface -> the ME Interface, which holds fluids too.
--- The IV circuits of the MK0 stay: the Microprocessor Mainframe makes them at HV science.
--- The short range (issue #920, Gregtorio's own): the engine hands out the ghosts of the whole radius in no order of
--- distance, so far ones hold up the build next to the player. A button narrows the MKI to MKIII to the MK0's radius.
--- Left out: the upgrades and the Quantum Uplink (they change what the tool does with the ME network and its power).
--------------------------------------------------------------------------------

local SUBGROUP = "subgroup-fork-matter-manipulator"
local MM = "matter-manipulator-"

data:extend({ { type = "item-subgroup", name = SUBGROUP, group = data.raw["item-subgroup"]["subgroup-tool-recipes"].group,
	order = (data.raw["item-subgroup"]["subgroup-tool-recipes"].order or "") .. "-matter-manipulator" } })

--------------------------------------------------------------------------------
--- THE EQUIPMENT
--------------------------------------------------------------------------------

local base = data.raw["roboport-equipment"]["personal-roboport-equipment"]
--- the category of the grid, radius, robots, charging stations, power of each and the buffer (MJ)
local MK = {
	[0] = { "armor", 16, 10, 2, 500, 20 },
	{ FORK_ARMOR.T2, 32, 25, 4, 1000, 50 },
	{ FORK_ARMOR.T2, 64, 50, 8, 2000, 100 },
	{ FORK_ARMOR.T2, 100, 100, 16, 4000, 200 },
}
for i = 0, 3 do
	local category, radius, robots, stations, kw, mj = table.unpack(MK[i])
	local fields = { type = "roboport-equipment", categories = { category }, construction_radius = radius, robot_limit = robots,
		charging_station_count = stations, charging_energy = kw .. "kW",
		energy_source = { type = "electric", usage_priority = "secondary-input", buffer_capacity = mj .. "MJ",
			input_flow_limit = stations * kw .. "kW" } }
	for _, key in pairs({ "spawn_and_station_height", "spawn_and_station_shadow_height_offset", "charge_approach_distance",
		"robots_shrink_when_entering_and_exiting", "recharging_animation", "recharging_light", "stationing_offset",
		"charging_station_shift", "charging_distance", "charging_threshold_distance" }) do
		fields[key] = table.deepcopy(base[key])
	end
	FORK_ARMOR.equipment(MM .. "mk" .. i, "j" .. i, fields)
	--- issue #920: the short range, a twin with the MK0's radius that scripts/fork-manipulator-range.lua puts in its place
	if i > 0 then
		local twin = table.deepcopy(data.raw["roboport-equipment"][MM .. "mk" .. i])
		twin.name, twin.take_result = twin.name .. "-near", twin.name
		twin.localised_name = { "equipment-name.matter-manipulator-near", { "equipment-name." .. MM .. "mk" .. i } }
		twin.construction_radius = MK[0][2]
		twin.hidden, twin.hidden_in_factoriopedia = true, true
		data:extend({ twin })
	end
end

--------------------------------------------------------------------------------
--- THE PARTS AND THE RECIPES (GT's amounts, molten metals and coolants a tenth of the litres; the assembler recipes in the
--- machine of their tier, the parts of the MKII and MKIII in the assembly line)
--------------------------------------------------------------------------------

local unlocks, order = {}, 0
--- one part of MK `mk` and its recipe
local function part(mk, name, category, seconds, ingredients)
	order = order + 1
	create_item{ skip_recipe = true, name = name, subgroup = SUBGROUP, order = string.format("a%02d", order), stack_size = 64 }
	FORK_ARMOR.recipe(name, category, seconds, ingredients, SUBGROUP)
	table.insert(unlocks[mk], name)
end
--- the five parts, then the manipulator
local PARTS = { "power-core", "computer-core", "teleporter-core", "frame", "lens-assembly" }
local function manipulator(mk, tier, speed, solder, amount, parts, more)
	unlocks[mk] = unlocks[mk] or {}
	local all = {}
	for _, kind in ipairs(PARTS) do
		local p, name = parts[kind], MM .. kind .. "-mk" .. mk
		part(mk, name, tier .. "-" .. p[1] .. "-recipes", p[2] * speed, p[3])
		all[#all + 1] = { name, 1 }
	end
	for _, name in ipairs(more or {}) do all[#all + 1] = { name, 1 } end
	all[#all + 1] = { solder, amount }
	FORK_ARMOR.recipe(MM .. "mk" .. mk, tier .. "-assembling-machine-recipes", 30 * speed, all)
	table.insert(unlocks[mk], MM .. "mk" .. mk)
end
local ASM, CIRCUIT, BEND, LINE = "assembling-machine", "circuit-assembler", "bending-machine", "assembly-line"
local SOLDER = "molten-indalloy-140"

manipulator(0, "hv", HV_SPEED, "soldering-alloy", 115.2, {
	["power-core"] = { ASM, 20, { { "stainless-steel-item-casing", 8 }, { "energy-crystal", 1 }, { "energetic-alloy-wire", 12 },
		{ "processing-unit", 2 }, { "stainless-steel-screw", 16 }, { "soldering-alloy", 57.6 } } },
	["computer-core"] = { CIRCUIT, 20, { { "stainless-steel-item-casing", 8 }, { "iv-circuit", 2 }, { "eye-of-ender", 1 },
		{ "energetic-alloy-wire", 12 }, { "stainless-steel-screw", 16 }, { "soldering-alloy", 115.2 } } },
	["teleporter-core"] = { ASM, 20, { { "stainless-steel-frame", 1 }, { "hv-emitter", 2 }, { "exquisite-diamond", 1 },
		{ "quantum-eye", 2 }, { "vanadium-steel-item-casing", 8 }, { "vanadium-steel-screw", 16 }, { "ender-pearl", 8 } } },
	["frame"] = { BEND, 20, { { "stainless-steel-plate", 16 } } },
	["lens-assembly"] = { ASM, 20, { { "stainless-steel-ring", 4 }, { "ender-eye-lens", 1 }, { "lv-field-generator", 1 },
		{ "hv-piston", 2 }, { "hv-motor", 2 }, { "soldering-alloy", 57.6 } } },
})

--- the ME Downlink (IV) goes into the MKI, MKII and MKIII
unlocks[1] = {}
part(1, MM .. "me-downlink", "iv-assembling-machine-recipes", 20 * IV_SPEED, { { "me-wireless-access-point", 1 },
	{ "energy-cell", 1 }, { "me-256k-storage-component", 1 }, { "me-interface", 1 }, { "iv-conveyor-module", 2 }, { "iv-pump", 2 },
	{ "iv-circuit", 1 }, { SOLDER, 115.2 } })
manipulator(1, "iv", IV_SPEED, SOLDER, 230.4, {
	["power-core"] = { ASM, 20, { { "tungstensteel-item-casing", 8 }, { "lapotronic-energy-orb", 1 },
		{ "medium-powered-integrated-circuit", 4 }, { "indovanadium-superconductive-wire", 12 }, { "iv-circuit", 2 },
		{ "tungstensteel-screw", 16 }, { SOLDER, 115.2 } } },
	["computer-core"] = { CIRCUIT, 20, { { "tungstensteel-frame", 1 }, { "zpm-circuit", 2 },
		{ "indovanadium-superconductive-wire", 12 }, { "tungstensteel-item-casing", 8 }, { "tungstensteel-screw", 16 },
		{ SOLDER, 230.4 } } },
	["teleporter-core"] = { ASM, 20, { { "end-steel-frame", 1 }, { "ender-chest", 1 }, { "iv-emitter", 2 },
		{ "tungstensteel-item-casing", 8 }, { "tungstensteel-screw", 16 }, { SOLDER, 230.4 } } },
	["frame"] = { BEND, 20, { { "tungstensteel-plate", 32 } } },
	["lens-assembly"] = { ASM, 20, { { "nether-star-lens", 2 }, { "tungstensteel-ring", 4 }, { "iv-field-generator", 1 },
		{ "iv-piston", 2 }, { "iv-motor", 2 }, { SOLDER, 57.6 } } },
}, { MM .. "me-downlink" })

manipulator(2, "luv", LUV_SPEED, SOLDER, 230.4, {
	["power-core"] = { LINE, 60, { { "hsss-item-casing", 8 }, { "lapotronic-energy-orb", 8 },
		{ "high-powered-integrated-circuit", 4 }, { "yttrium-barium-cuprate-cable", 12 }, { "luv-circuit", 2 }, { "hsss-screw", 16 },
		{ SOLDER, 115.2 }, { "coolant", 1600 } } },
	["computer-core"] = { LINE, 60, { { "hsss-frame", 1 }, { "zpm-circuit", 4 }, { "yttrium-barium-cuprate-cable", 18 },
		{ "hsss-item-casing", 8 }, { "hsss-screw", 16 }, { SOLDER, 230.4 }, { "coolant", 3200 } } },
	["teleporter-core"] = { LINE, 60, { { "osmiridium-frame", 1 }, { "luv-emitter", 2 }, { "luv-field-generator", 1 },
		{ "quantum-star", 4 }, { "superconducting-coil-block", 4 }, { "hsss-item-casing", 8 }, { "hsss-screw", 16 },
		{ SOLDER, 230.4 }, { "molten-osmiridium", 230.4 }, { "molten-duranium", 115.2 }, { "coolant", 3200 } } },
	["frame"] = { BEND, 30, { { "hsss-plate", 48 } } },
	["lens-assembly"] = { LINE, 60, { { "fayalite-lens", 2 }, { "hsss-ring", 4 }, { "luv-field-generator", 1 }, { "luv-motor", 2 },
		{ "luv-piston", 2 }, { SOLDER, 57.6 } } },
}, { MM .. "me-downlink" })

unlocks[3] = {}
part(3, MM .. "quantum-downlink", "zpm-assembly-line-recipes", 60 * ZPM_SPEED, { { "me-quantum-bridge", 1 },
	{ "me-controller", 1 }, { "dense-energy-cell", 1 }, { "me-1024k-storage-component", 4 }, { "me-interface", 1 },
	{ "zpm-conveyor-module", 2 }, { "zpm-pump", 2 }, { "uv-circuit", 4 }, { SOLDER, 460.8 } })
manipulator(3, "zpm", ZPM_SPEED, SOLDER, 230.4, {
	["power-core"] = { LINE, 60, { { "naquadah-alloy-item-casing", 8 }, { "energy-module", 1 },
		{ "ultra-high-powered-integrated-circuit", 8 }, { "palladium-naqindium-superconductive-wire", 24 }, { "zpm-circuit", 2 },
		{ "naquadah-alloy-screw", 16 }, { SOLDER, 230.4 }, { "super-coolant", 3200 } } },
	["computer-core"] = { LINE, 60, { { "naquadah-alloy-frame", 1 }, { "uv-circuit", 2 },
		{ "palladium-naqindium-superconductive-wire", 30 }, { "naquadah-alloy-item-casing", 8 }, { "naquadah-alloy-screw", 16 },
		{ SOLDER, 460.8 }, { "super-coolant", 6400 } } },
	["teleporter-core"] = { LINE, 60, { { "trinium-frame", 1 }, { "zpm-emitter", 2 }, { "zpm-field-generator", 1 },
		{ "gravi-star", 4 }, { "quantum-star", 8 }, { "superconducting-coil-block", 16 }, { "trinium-item-casing", 8 },
		{ "trinium-screw", 16 }, { SOLDER, 230.4 }, { "molten-trinium", 230.4 }, { "molten-tritanium", 230.4 },
		{ "super-coolant", 3200 } } },
	["frame"] = { BEND, 30, { { "naquadah-alloy-plate", 64 } } },
	["lens-assembly"] = { LINE, 60, { { "lanthanum-hexaboride-lens", 2 }, { "naquadah-alloy-ring", 4 }, { "zpm-field-generator", 1 },
		{ "zpm-piston", 2 }, { "zpm-motor", 2 }, { SOLDER, 230.4 } } },
}, { MM .. "me-downlink", MM .. "quantum-downlink" })

--------------------------------------------------------------------------------
--- THE TECHNOLOGIES: HV, IV, LuV and ZPM
--------------------------------------------------------------------------------

FORK5B.tech{ name = MM .. "mk0", packs = 4, count = 200, time = 45, recipes = unlocks[0],
	prerequisites = { "mechanical-armor", "construction-robotics", "mainframes", "advanced-hv-machines", "radon" } }
FORK5B.tech{ name = MM .. "mk1", packs = 6, count = 300, time = 45, recipes = unlocks[1],
	prerequisites = { MM .. "mk0", "mechanical-armor-quantum", "luv-components", "advanced-smds", "me-wireless",
		"me-storage-256k", "ender-storage", "end-steel" } }
FORK5B.tech{ name = MM .. "mk2", packs = 7, count = 400, time = 60, recipes = unlocks[2],
	prerequisites = { MM .. "mk1", "luv-machines", "iv-energy-hatches", "naquadah-alloy", "fusion-reactor-mk1",
		"fusion-plasmas-mk1", "reach-ross128" } }
FORK5B.tech{ name = MM .. "mk3", packs = 8, count = 500, time = 60, recipes = unlocks[3],
	prerequisites = { MM .. "mk2", "zpm-machines", "zpm-assembly-line", "uv-materials", "zpm-lapotronic-supercapacitor",
		"zpm-superconductors", "crystal-processor-mainframes", "super-coolant", "fusion-plasmas-mk2", "me-storage-1024k",
		"me-quantum-bridge", "lanthanum-hexaboride" } }
--- first uses of parts Gregtorio made later (#252): the nether star lens (IV) and me-network's energy cells
for _, r in pairs({ "nether-star-dust", "nether-star-plate", "nether-star-lens", "energy-cell" }) do fork_add_unlock(MM .. "mk1", r) end
fork_add_unlock(MM .. "mk3", "dense-energy-cell")

--- Factorio's button and key that switch the personal roboport off and on come with the MK0
data.raw.shortcut["toggle-personal-roboport"].technology_to_unlock = MM .. "mk0"
data.raw.shortcut["toggle-personal-roboport"].localised_name = { "fork-shortcut.toggle-matter-manipulator" }
--- issue #920: the switch to the short range and back comes with the MKI
data:extend({
	{ type = "custom-input", name = "fork-manipulator-range", key_sequence = "ALT + SHIFT + F", action = "lua" },
	{ type = "shortcut", name = "fork-manipulator-range", order = "c[toggles]-a[roboport]-b", action = "lua", toggleable = true,
		localised_name = { "fork-shortcut.manipulator-range" }, localised_description = { "fork-shortcut.manipulator-range-help" },
		associated_control_input = "fork-manipulator-range", technology_to_unlock = MM .. "mk1", unavailable_until_unlocked = true,
		icon = data.raw.item[MM .. "mk0"].icon, icon_size = 32, small_icon = data.raw.item[MM .. "mk0"].icon, small_icon_size = 32 },
})
