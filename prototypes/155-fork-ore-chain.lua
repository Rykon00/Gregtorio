--------------------------------------------------------------------------------
--- FORK ORE CHAIN, PHASE O1 (issue #185; plan docs/ORE-CHAIN.md, decision #176)
--- GT New Horizons' ore processing instead of upstream's crushed -> dust shortcut. For every ore of create_ore (07) with a
--- crushed form, from GTNH's byproduct list of the ore (ORE_CHAIN below, appendix B of docs/ORE-CHAIN.md; a step takes
--- entry 1, 2 or 3 of the list, a short list repeats its last entry, an empty one the ore's own dust), with GTNH's numbers
--- in Gregtorio's units (time = GT seconds x LV speed, a tenth of GT's litres; appendix A):
---   ore washer         crushed + 100 water (25 s) or 20 distilled water (15 s) -> purified crushed + byproduct 1, 11.11 %
---   thermal centrifuge crushed or purified -> centrifuged crushed + byproduct 2, 11.11 % (25 s)
---   macerator          crushed -> impure dust + byproduct 1, purified -> pure dust + byproduct 2, centrifuged -> dust +
---                      byproduct 3, each 10 % (20 s)
---   centrifuge         impure dust -> dust + byproduct 1, pure dust -> dust + byproduct 2, 11.11 % (GT mass x 8 ticks)
---   furnaces           impure and pure dust -> the ingot, where the dust smelts
--- GT's stone dust of the washer and the thermal centrifuge is left out (Gregtorio's ores have no host rock; the raw ore
--- macerator never gave it). The shortcuts go: the washer recipe crushed -> dust (named after the dust) and
--- centrifuging-<crushed>; migrations/2026-10-06-issue-185-ore-chain.json maps their names onto the washer recipe of
--- the purified ore and the centrifuge recipe of the impure dust, so an old machine keeps running. Not touched: platinum and
--- palladium (their washing is the platinum line's, 146) and every other recipe that takes a crushed ore (firestone was
--- left out until issue #435 gave it an ore source).
--- New recipes are unlocked with the technologies of the recipes they replace (the washer's, else the centrifuge's) or of
--- the crushed ore (macerator and furnace steps). The nine byproducts Gregtorio lacked are new dusts with GT's
--- decomposition (ProcessingDust.java) as their use. Masses: GT's Materials.getMass (bornite, a bartworks material: copper's).
--- Issue #203: gypsum, sulfur and calcite (upstream's macerator made their dust from the raw ore) have GTNH's crushed ore
--- (07; the macerator recipes keep their names gypsum, sulfur and calcite) and this chain. Their recipes replace none,
--- so they are unlocked after their machine and their input like those of O3 and O4 (o1_late, below); calcite's second
--- byproduct, malachite, is a new dust with GT's decomposition and smelting.
--- Issue #427: GTNH's cauldron (machine in 101, with Rubber) washes every impure and pure dust of the chain into the dust
---   cauldron           impure or pure dust + 33.3 water -> dust, no byproduct (1 s; GT: 333 L, instant)
--- with the technology of the dust recipe it takes (sulfur's with Rubber), so the early game has the dust before the LV
--- Centrifuge; GT's crushed -> purified cauldron recipe is left out (it would replace the ore washer, see CAULDRON).
--- Loads after 149 (every ore exists, 137 removed infused gold) and before 150, 196, 198, 199 and 200.
--------------------------------------------------------------------------------

local ORE_CHAIN = {
	["iron"] = { dust = "iron-dust", byproducts = { "nickel-dust", "tin-dust" }, mass = 56 },   -- GT Iron: Nickel, Tin
	["vanadium-magnetite"] = { dust = "vanadium-magnetite-dust", byproducts = { "magnetite-dust", "vanadium-dust" }, mass = 42 },   -- GT VanadiumMagnetite: Magnetite, Vanadium
	["gold"] = { dust = "gold-dust", byproducts = { "copper-dust", "nickel-dust" }, mass = 196 },   -- GT Gold: Copper, Nickel
	["gypsum"] = { dust = "gypsum", byproducts = {  }, mass = 18 },   -- GT Gypsum: no byproducts (itself)   -- issue #203
	["fullers-earth"] = { dust = "fullers-earth", byproducts = { "alumina", "silicon-dioxide", "magnesium" }, mass = 16 },   -- GT FullersEarth: Aluminiumoxide, SiliconDioxide, Magnesium
	["copper"] = { dust = "copper-dust", byproducts = { "cobalt-dust", "gold-dust", "nickel-dust" }, mass = 63 },   -- GT Copper: Cobalt, Gold, Nickel
	["tin"] = { dust = "tin-dust", byproducts = { "iron-dust", "zinc-dust", "bismuth" }, mass = 118 },   -- GT Tin: Iron, Zinc; 3rd: bismuth, Gregtorio's (its only source, GTNH has a bismuth ore)
	["cassiterite"] = { dust = "cassiterite-dust", byproducts = { "tin-dust" }, mass = 50 },   -- GT Cassiterite: Tin (issue #202: its own crushed ore since then)
	["realgar"] = { dust = "realgar-dust", byproducts = {  }, mass = 53 },   -- GT Realgar: no byproducts (itself)
	["galena"] = { dust = "galena-dust", byproducts = { "sulfur", "silver-dust", "lead-dust" }, mass = 119 },   -- GT Galena: Sulfur, Silver, Lead
	["lead"] = { dust = "lead-dust", byproducts = { "silver-dust", "sulfur" }, mass = 207 },   -- GT Lead: Silver, Sulfur
	["silver"] = { dust = "silver-dust", byproducts = { "lead-dust", "sulfur" }, mass = 107 },   -- GT Silver: Lead, Sulfur
	["cryolite"] = { dust = "cryolite", byproducts = { "alumina", "sodium" }, mass = 20 },   -- GT Cryolite: Aluminiumoxide, Sodium
	["tetrahedrite"] = { dust = "tetrahedrite-dust", byproducts = { "antimony", "zinc-dust" }, mass = 57 },   -- GT Tetrahedrite: Antimony, Zinc
	["stibnite"] = { dust = "antimony", byproducts = { "antimony" }, mass = 67 },   -- GT Stibnite: Antimony
	["sulfur"] = { dust = "sulfur", byproducts = { "sulfur" }, mass = 32 },   -- GT Sulfur: Sulfur   -- issue #203
	["sphalerite"] = { dust = "sphalerite-dust", byproducts = { "yellow-garnet-dust", "cadmium", "gallium", "zinc-dust" }, mass = 48 },   -- GT Sphalerite: GarnetYellow, Cadmium, Gallium, Zinc
	["bauxite"] = { dust = "bauxite-dust", byproducts = { "grossular-dust", "rutile-dust", "gallium" }, mass = 18 },   -- GT Bauxite: Grossular, Rutile, Gallium
	["aluminium"] = { dust = "aluminium-dust", byproducts = { "bauxite-dust" }, mass = 26 },   -- GT Aluminium: Bauxite
	["ilmenite"] = { dust = "ilmenite-dust", byproducts = { "iron-dust", "rutile-dust" }, mass = 60 },   -- GT Ilmenite: Iron, Rutile
	["redstone"] = { dust = "redstone-dust", byproducts = { "cinnabar-dust", "rare-earth", "glowstone-dust" }, mass = 85 },   -- GT Redstone: Cinnabar, RareEarth, Glowstone
	["ruby"] = { dust = "ruby-dust", byproducts = { "chromium-dust", "red-garnet-dust" }, mass = 25 },   -- GT Ruby: Chrome, GarnetRed
	["cinnabar"] = { dust = "cinnabar-dust", byproducts = { "redstone-dust", "sulfur", "glowstone-dust" }, mass = 116 },   -- GT Cinnabar: Redstone, Sulfur, Glowstone
	["coal"] = { dust = "coal-dust", byproducts = { "lignite-dust", "thorium-dust" }, mass = 24 },   -- GT Coal: Lignite, Thorium
	["graphite"] = { dust = "graphite", byproducts = { "carbon" }, mass = 12 },   -- GT Graphite: Carbon
	["diamond"] = { dust = "diamond-dust", byproducts = { "graphite" }, mass = 768 },   -- GT Diamond: Graphite
	["salt"] = { dust = "salt", byproducts = { "rock-salt", "borax" }, mass = 28 },   -- GT Salt: RockSalt, Borax
	["rock-salt"] = { dust = "rock-salt", byproducts = { "salt", "borax" }, mass = 37 },   -- GT RockSalt: Salt, Borax
	["lepidolite"] = { dust = "lepidolite", byproducts = { "lithium", "caesium-dust" }, mass = 18 },   -- GT Lepidolite: Lithium, Caesium
	["nether-quartz"] = { dust = "nether-quartz-dust", byproducts = { "netherrack-dust" }, mass = 98 },   -- GT NetherQuartz: Netherrack
	["barite"] = { dust = "barite", byproducts = {  }, mass = 38 },   -- GT Barite: no byproducts (itself)
	["certus-quartz"] = { dust = "certus-quartz-dust", byproducts = { "quartzite-dust", "barite" }, mass = 98 },   -- GT CertusQuartz: Quartzite, Barite
	["apatite"] = { dust = "apatite", byproducts = { "tricalcium-phosphate", "phosphate", "pyrochlore" }, mass = 32 },   -- GT Apatite: TricalciumPhosphate, Phosphate, Pyrochlore
	["tricalcium-phosphate"] = { dust = "tricalcium-phosphate", byproducts = { "apatite", "phosphate", "pyrochlore" }, mass = 31 },   -- GT TricalciumPhosphate: Apatite, Phosphate, Pyrochlore
	["pyrochlore"] = { dust = "pyrochlore", byproducts = { "apatite", "calcite", "niobium-dust" }, mass = 34 },   -- GT Pyrochlore: Apatite, Calcite, Niobium
	["calcite"] = { dust = "calcite", byproducts = { "andradite-dust", "malachite-dust" }, mass = 20 },   -- GT Calcite: Andradite, Malachite   -- issue #203
	["nickel"] = { dust = "nickel-dust", byproducts = { "cobalt-dust", "platinum-dust", "iron-dust" }, mass = 58 },   -- GT Nickel: Cobalt, Platinum, Iron
	["pentlandite"] = { dust = "pentlandite-dust", byproducts = { "iron-dust", "sulfur", "cobalt-dust" }, mass = 45 },   -- GT Pentlandite: Iron, Sulfur, Cobalt
	["cobaltite"] = { dust = "cobalt-dust", byproducts = { "cobalt-dust" }, mass = 55 },   -- GT Cobaltite: Cobalt
	["lazurite"] = { dust = "lazurite-dust", byproducts = { "sodalite-dust", "lapis-dust" }, mass = 29 },   -- GT Lazurite: Sodalite, Lapis
	["sodalite"] = { dust = "sodalite-dust", byproducts = { "lazurite-dust", "lapis-dust" }, mass = 25 },   -- GT Sodalite: Lazurite, Lapis
	["lapis"] = { dust = "lapis-dust", byproducts = { "lazurite-dust", "sodalite-dust", "pyrite-dust" }, mass = 28 },   -- GT Lapis: Lazurite, Sodalite, Pyrite
	["beryllium"] = { dust = "beryllium-dust", byproducts = { "emerald-dust" }, mass = 9 },   -- GT Beryllium: Emerald
	["emerald"] = { dust = "emerald-dust", byproducts = { "beryllium-dust", "alumina" }, mass = 18 },   -- GT Emerald: Beryllium, Aluminiumoxide
	["thorium"] = { dust = "thorium-dust", byproducts = { "uranium-238-dust", "lead-dust" }, mass = 230 },   -- GT Thorium: Uranium, Lead
	["bastnasite"] = { dust = "bastnasite-dust", byproducts = { "neodymium-dust", "rare-earth" }, mass = 36 },   -- GT Bastnasite: Neodymium, RareEarth
	["monazite"] = { dust = "monazite-dust", byproducts = { "thorium-dust", "neodymium-dust", "rare-earth" }, mass = 58 },   -- GT Monazite: Thorium, Neodymium, RareEarth
	["molybdenite"] = { dust = "molybdenite-dust", byproducts = { "molybdenum-dust" }, mass = 53 },   -- GT Molybdenite: Molybdenum
	["neodymium"] = { dust = "neodymium-dust", byproducts = { "monazite-dust", "rare-earth" }, mass = 144 },   -- GT Neodymium: Monazite, RareEarth
	["grossular"] = { dust = "grossular-dust", byproducts = { "yellow-garnet-dust", "calcium" }, mass = 22 },   -- GT Grossular: GarnetYellow, Calcium
	["spessartine"] = { dust = "spessartine-dust", byproducts = { "red-garnet-dust", "manganese-dust" }, mass = 24 },   -- GT Spessartine: GarnetRed, Manganese
	["pyrolusite"] = { dust = "pyrolusite-dust", byproducts = { "manganese-dust", "tantalite-dust", "niobium-dust" }, mass = 29 },   -- GT Pyrolusite: Manganese, Tantalite, Niobium
	["tantalite"] = { dust = "tantalite-dust", byproducts = { "manganese-dust", "niobium-dust", "tantalum-dust" }, mass = 56 },   -- GT Tantalite: Manganese, Niobium, Tantalum
	["bornite"] = { dust = "copper-dust", byproducts = { "copper-dust", "iron-dust", "sulfur" }, mass = 63 },   -- GT Bornite: Copper, Iron, Sulfur
	["sheldonite"] = { dust = "sheldonite-dust", byproducts = { "palladium-dust", "nickel-dust", "iridium-dust" }, mass = 130 },   -- GT Cooperite: Palladium, Nickel, Iridium
	["platinum"] = { dust = "platinum-dust", byproducts = { "nickel-dust", "iridium-dust" }, mass = 195 },   -- GT Platinum: Nickel, Iridium
	["palladium"] = { dust = "palladium-dust", byproducts = {  }, mass = 106 },   -- GT Palladium: no byproducts (itself)
	["scheelite"] = { dust = "scheelite-dust", byproducts = { "manganese-dust", "molybdenum-dust", "calcium" }, mass = 47 },   -- GT Scheelite: Manganese, Molybdenum, Calcium
	["tungstate"] = { dust = "tungstate-dust", byproducts = { "manganese-dust", "silver-dust", "lithium" }, mass = 37 },   -- GT Tungstate: Manganese, Silver, Lithium
	["pitchblende"] = { dust = "pitchblende-dust", byproducts = { "thorium-dust", "uranium-238-dust", "lead-dust" }, mass = 141 },   -- GT Pitchblende: Thorium, Uranium, Lead
	["uraninite"] = { dust = "uraninite-dust", byproducts = { "uranium-238-dust", "thorium-dust", "uranium-235-dust" }, mass = 90 },   -- GT Uraninite: Uranium, Thorium, Uranium235
	["chromite"] = { dust = "chromium-dust", byproducts = { "iron-dust", "magnesium" }, mass = 32 },   -- GT Chromite: Iron, Magnesium
	["ledox"] = { dust = "ledox-dust", byproducts = {  }, mass = 98 },   -- GT Ledox: no byproducts (itself)
	["naquadah"] = { dust = "naquadah-oxide-mixture", byproducts = { "enriched-naquadah-oxide-mixture" }, mass = 330 },   -- GT Naquadah: NaquadahEnriched   -- issue #205: goodgenerator's earths
	["firestone"] = { dust = "firestone-dust", byproducts = {  }, mass = 98 },   -- GT Firestone: no byproducts (itself)
	["infused-gold"] = { dust = "infused-gold-dust", byproducts = { "gold-dust" }, mass = 98 },   -- GT InfusedGold: Gold
	["neutronium"] = { dust = "neutronium-dust", byproducts = { "neutronium-dust" }, mass = 100 },   -- GT Neutronium: Neutronium
	["adamantium"] = { dust = "adamantium-dust", byproducts = {  }, mass = 98 },   -- GT Adamantium: no byproducts (itself)
	["black-plutonium"] = { dust = "black-plutonium-dust", byproducts = {  }, mass = 98 },   -- GT BlackPlutonium: no byproducts (itself)
	["borax"] = { dust = "borax", byproducts = {  }, mass = 11 },   -- GT Borax: no byproducts (itself)
	["bedrockium"] = { dust = "bedrockium-dust", byproducts = {  }, mass = 20 },   -- GT Bedrockium: no byproducts (itself)
	["infinity-catalyst"] = { dust = "infinity-catalyst-dust", byproducts = {  }, mass = 98 },   -- GT InfinityCatalyst: no byproducts (itself)
	["cosmic-neutronium"] = { dust = "cosmic-neutronium-dust", byproducts = {  }, mass = 98 },   -- GT CosmicNeutronium: no byproducts (itself)
	--- issue #332: the Twilight Forest's ores (160)
	["amber"] = { dust = "amber-dust", byproducts = { "amber-dust" }, mass = 10 },   -- GT Amber: Amber
	["topaz"] = { dust = "topaz-dust", byproducts = {  }, mass = 16 },   -- GT Topaz: BlueTopaz, which the mod lacks (GT has no decomposition of it, so no new dust): itself
	--- issue #364: the Twilight Forest's sapphire vein (160); GT mass of Al2O3: (2 x 27 + 3 x 16) / 5
	["sapphire"] = { dust = "sapphire-dust", byproducts = { "alumina", "green-sapphire-dust" }, mass = 20 },   -- GT Sapphire: Aluminiumoxide, GreenSapphire
	["green-sapphire"] = { dust = "green-sapphire-dust", byproducts = { "alumina", "sapphire-dust" }, mass = 20 },   -- GT GreenSapphire: Aluminiumoxide, Sapphire
}
--- skipped: platinum and palladium (their washing is the platinum line's, 146); firestone has its chain since issue #435
--- (the Nether Ore Asteroid of 162 gives its ore)
FORK_ORE_CHAIN = { ores = ORE_CHAIN, skip = { platinum = true, palladium = true }, migrated = {} }

local P = "__gregtorio-continued__/graphics/icons/"

local function tech_list(recipe)
	local out = {}
	for name, tech in pairs(data.raw.technology) do
		for _, e in pairs(tech.effects or {}) do
			if e.type == "unlock-recipe" and e.recipe == recipe then out[#out + 1] = name end
		end
	end
	table.sort(out)
	return out
end

local function unlock(recipe, techs)
	for _, t in pairs(techs) do fork_add_unlock(t, recipe) end
end

local function item(name, amount, probability)
	return { type = "item", name = name, amount = amount or 1, independent_probability = probability }
end

local function fluid(name, amount)
	return { type = "fluid", name = name, amount = amount }
end

--- issue #363: the ores of GTNH's Overworld veins (160), from GT5-Unofficial 638b3f37ca MaterialsInit.java (byproducts,
--- mass, tags) with the decompositions the mod lacked: GT's (ProcessingDust.java:165-266: the electrolyzer protons x 2
--- ticks, the centrifuge mass x 4 ticks per input dust, components past a stack of 64 left out, every gas and water as a
--- fluid) or, for the ores GT does not decompose, the core mod's (NewHorizonsCoreMod ElectrolyzerRecipes.java). smelt: GT's
--- direct smelting metal (furnace recipes of the ore forms, raw ore smelting, the bricked blast furnace); calcite: GT's
--- BLASTFURNACE_CALCITE_DOUBLE (raw ore + calcite or quicklime -> 2 ingots in the MV blast furnace); ems: GT's
--- ELECTROMAGNETIC_SEPERATION_* metal. Issue #373: GT's byproducts basalt, black granite and rubidium are items now (the
--- mineral sands' centrifuge gives basalt or black granite instead of stone dust).
local NEW_ORES = {
	["lignite"] = { dust = "lignite-dust", byproducts = { "coal-dust" }, mass = 10 },   -- GT Lignite: Coal; its decomposition is the mod's already
	["brown-limonite"] = { dust = "brown-limonite-dust", byproducts = { "malachite-dust", "yellow-limonite-dust" }, mass = 22, smelt = "iron", calcite = 2, ems = "iron", decompose = { "lv-centrifuge-recipes", 17.6, 4, { item("iron-dust", 1), fluid("hydrogen", 100), fluid("oxygen", 200) } } },   -- GT BrownLimonite: Malachite, YellowLimonite; GT decomposition
	["yellow-limonite"] = { dust = "yellow-limonite-dust", byproducts = { "nickel-dust", "brown-limonite-dust", "cobalt-dust" }, mass = 22, smelt = "iron", calcite = 2, ems = "iron", decompose = { "lv-centrifuge-recipes", 17.6, 4, { item("iron-dust", 1), fluid("hydrogen", 100), fluid("oxygen", 200) } } },   -- GT YellowLimonite: Nickel, BrownLimonite, Cobalt; GT decomposition
	["banded-iron"] = { dust = "banded-iron-dust", byproducts = {  }, mass = 32, smelt = "iron", ems = "iron" },   -- GT BandedIron: no byproducts; its decomposition is the mod's already
	["malachite"] = { dust = "malachite-dust", byproducts = { "copper-dust", "brown-limonite-dust", "calcite" }, mass = 22, smelt = "copper" },   -- GT Malachite: Copper, BrownLimonite, Calcite; its decomposition is the mod's already
	["magnetite"] = { dust = "magnetite-dust", byproducts = { "iron-dust", "gold-dust" }, mass = 33, smelt = "iron", calcite = 2, ems = "gold" },   -- GT Magnetite: Iron, Gold; its decomposition is the mod's already
	["chalcopyrite"] = { dust = "chalcopyrite-dust", byproducts = { "pyrite-dust", "cobalt-dust", "cadmium", "gold-dust" }, mass = 45, smelt = "copper" },   -- GT Chalcopyrite: Pyrite, Cobalt, Cadmium, Gold; its decomposition is the mod's already
	["pyrite"] = { dust = "pyrite-dust", byproducts = { "sulfur", "tricalcium-phosphate", "iron-dust" }, mass = 40, smelt = "iron", calcite = 2, ems = "iron" },   -- GT Pyrite: Sulfur, TricalciumPhosphate, Iron; its decomposition is the mod's already
	["spodumene"] = { dust = "spodumene-dust", byproducts = { "alumina", "lithium" }, mass = 18, decompose = { "mv-electrolyzer-recipes", 9 * MV_SPEED, 20, { item("lithium", 2), item("alumina", 5), item("silicon-dioxide", 12), fluid("oxygen", 100) } } },   -- GT Spodumene: Aluminiumoxide, Lithium; core decomposition
	["soapstone"] = { dust = "soapstone-dust", byproducts = {  }, mass = 18, decompose = { "mv-electrolyzer-recipes", 18.9 * MV_SPEED, 21, { item("magnesium", 3), item("raw-silicon", 4), fluid("hydrogen", 200), fluid("oxygen", 1200) } } },   -- GT Soapstone: no byproducts; GT decomposition
	["talc"] = { dust = "talc-dust", byproducts = {  }, mass = 18, decompose = { "mv-electrolyzer-recipes", 18.9 * MV_SPEED, 21, { item("magnesium", 3), item("raw-silicon", 4), fluid("hydrogen", 200), fluid("oxygen", 1200) } } },   -- GT Talc: no byproducts; GT decomposition
	["glauconite"] = { dust = "glauconite-dust", byproducts = { "sodium", "alumina", "iron-dust" }, mass = 18, ems = "iron", decompose = { "mv-electrolyzer-recipes", 18.9 * MV_SPEED, 21, { item("potassium", 1), item("magnesium", 2), item("alumina", 10), fluid("oxygen", 600), fluid("hydrogen", 200) } } },   -- GT Glauconite: Sodium, Aluminiumoxide, Iron; core decomposition
	["vermiculite"] = { dust = "vermiculite-dust", byproducts = { "iron-dust", "alumina", "magnesium" }, mass = 20, ems = "iron", decompose = { "mv-electrolyzer-recipes", 21 * MV_SPEED, 29, { item("iron-dust", 3), item("alumina", 10), item("raw-silicon", 4), fluid("oxygen", 600), fluid("hydrogen", 200), fluid("water", 400) } } },   -- GT Vermiculite: Iron, Aluminiumoxide, Magnesium; core decomposition with its water since #635 (the electrolyzers' third fluid output)
	["alunite"] = { dust = "alunite-dust", byproducts = {  }, mass = 15, decompose = { "mv-electrolyzer-recipes", 10.5 * MV_SPEED, 52, { item("potassium", 2), item("alumina", 15), item("silicon-dioxide", 12), fluid("oxygen", 1100), fluid("hydrogen", 1200) } } },   -- GT Alunite: no byproducts; core decomposition
	["basaltic-mineral-sand"] = { dust = "basaltic-mineral-sand-dust", byproducts = { "basalt-dust", "magnetite-dust" }, mass = 25, smelt = "iron", calcite = 2, ems = "gold", decompose = { "lv-centrifuge-recipes", 10, 2, { item("magnetite-dust", 1), item("basalt-dust", 1) } } },   -- GT BasalticMineralSand: Basalt, Magnetite; GT decomposition
	["granitic-mineral-sand"] = { dust = "granitic-mineral-sand-dust", byproducts = { "black-granite-dust", "magnetite-dust" }, mass = 26, smelt = "iron", calcite = 2, ems = "gold", decompose = { "lv-centrifuge-recipes", 10.4, 2, { item("magnetite-dust", 1), item("black-granite-dust", 1) } } },   -- GT GraniticMineralSand: GraniteBlack, Magnetite; GT decomposition
	["cassiterite-sand"] = { dust = "cassiterite-sand-dust", byproducts = { "tin-dust" }, mass = 50, smelt = "tin", decompose = { "mv-electrolyzer-recipes", 6.6 * MV_SPEED, 3, { item("tin-dust", 1), fluid("oxygen", 200) } } },   -- GT CassiteriteSand: Tin; GT decomposition
	["garnet-sand"] = { dust = "garnet-sand-dust", byproducts = { "red-garnet-dust", "yellow-garnet-dust" }, mass = 23, decompose = { "lv-centrifuge-recipes", 9.2, 2, { item("red-garnet-dust", 1), item("yellow-garnet-dust", 1) } } },   -- GT GarnetSand: GarnetRed, GarnetYellow; GT decomposition
	["asbestos"] = { dust = "asbestos-dust", byproducts = { "asbestos-dust", "silicon-dioxide", "magnesium" }, mass = 15, decompose = { "mv-electrolyzer-recipes", 12.6 * MV_SPEED, 18, { item("magnesium", 3), item("raw-silicon", 2), fluid("hydrogen", 400), fluid("oxygen", 900) } } },   -- GT Asbestos: Asbestos, SiliconDioxide, Magnesium; GT decomposition
	["diatomite"] = { dust = "diatomite-dust", byproducts = { "banded-iron-dust", "sapphire-dust" }, mass = 21, decompose = { "lv-centrifuge-recipes", 42, 10, { item("flint-dust", 8), item("banded-iron-dust", 1), item("sapphire-dust", 1) } } },   -- GT Diatomite: BandedIron, Sapphire; GT decomposition
	["kaolinite"] = { dust = "kaolinite-dust", byproducts = {  }, mass = 15, decompose = { "mv-electrolyzer-recipes", 24 * MV_SPEED, 17, { item("alumina", 5), item("silicon-dioxide", 6), fluid("oxygen", 200), fluid("hydrogen", 400) } } },   -- GT Kaolinite: no byproducts; core decomposition
	["zeolite"] = { dust = "zeolite-dust", byproducts = {  }, mass = 20, decompose = { "mv-electrolyzer-recipes", 47.2 * MV_SPEED, 113, { item("sodium", 1), item("calcium", 4), item("silicon-dioxide", 81), item("aluminium-dust", 9), fluid("oxygen", 1800) } } },   -- GT Zeolite: no byproducts; core decomposition
	["glauconite-sand"] = { dust = "glauconite-sand-dust", byproducts = { "sodium", "alumina", "iron-dust" }, mass = 18, ems = "iron", decompose = { "mv-electrolyzer-recipes", 18.9 * MV_SPEED, 21, { item("potassium", 1), item("magnesium", 2), item("alumina", 10), fluid("oxygen", 600), fluid("hydrogen", 200) } } },   -- GT GlauconiteSand: Sodium, Aluminiumoxide, Iron; core decomposition
	["kyanite"] = { dust = "kyanite-dust", byproducts = {  }, mass = 20, decompose = { "mv-electrolyzer-recipes", 8 * MV_SPEED, 8, { item("alumina", 5), item("silicon-dioxide", 3) } } },   -- GT Kyanite: no byproducts; core decomposition
	["mica"] = { dust = "mica-dust", byproducts = {  }, mass = 20, decompose = { "mv-electrolyzer-recipes", 13 * MV_SPEED, 38, { item("potassium", 2), item("alumina", 15), item("raw-silicon", 6), fluid("oxygen", 1100), fluid("fluorine", 400) } } },   -- GT Mica: no byproducts; core decomposition
	["pollucite"] = { dust = "pollucite-dust", byproducts = { "caesium-dust", "alumina", "rubidium-dust" }, mass = 28, decompose = { "mv-electrolyzer-recipes", 10.5 * MV_SPEED, 22, { item("caesium-dust", 2), item("alumina", 5), item("silicon-dioxide", 12), fluid("oxygen", 100), fluid("water", 200) } } },   -- GT Pollucite: Caesium, Aluminiumoxide, Rubidium; core decomposition
	["dolomite"] = { dust = "dolomite-dust", byproducts = {  }, mass = 18, decompose = { "mv-electrolyzer-recipes", 9 * MV_SPEED, 10, { item("calcium", 1), item("magnesium", 1), item("carbon", 2), fluid("oxygen", 600) } } },   -- GT Dolomite: no byproducts; GT decomposition
	["wollastonite"] = { dust = "wollastonite-dust", byproducts = {  }, mass = 23, decompose = { "mv-electrolyzer-recipes", 5.5 * MV_SPEED, 5, { item("calcium", 1), item("raw-silicon", 1), fluid("oxygen", 300) } } },   -- GT Wollastonite: no byproducts; GT decomposition
	["trona"] = { dust = "trona-dust", byproducts = {  }, mass = 14, decompose = { "mv-electrolyzer-recipes", 9.8 * MV_SPEED, 14, { item("sodium", 3), item("carbon", 2), fluid("hydrogen", 100), fluid("oxygen", 600), fluid("water", 200) } } },   -- GT Trona: no byproducts; GT decomposition with its water since #635 (the electrolyzers' third fluid output)
	["andradite"] = { dust = "andradite-dust", byproducts = { "yellow-garnet-dust", "iron-dust" }, mass = 25 },   -- GT Andradite: GarnetYellow, Iron; its decomposition is the mod's already
	--- issue #365: desh, Mars's Desh vein (160); GT's metal, no byproducts, blast furnace only (below)
	["desh"] = { dust = "desh-dust", byproducts = {  }, mass = 49 },   -- GT Desh: no byproducts (itself)
	--- part 2: the Twilight Forest's and the Nether's veins and the Twilight Forest's small ores (160)
	["olivine"] = { dust = "olivine-dust", byproducts = { "pyrope-dust", "magnesium" }, mass = 28, decompose = { "mv-electrolyzer-recipes", 7 * MV_SPEED, 5, { item("magnesium", 2), item("iron-dust", 1), item("silicon-dioxide", 2) } } },   -- GT Olivine: Pyrope, Magnesium; GT decomposition
	["bentonite"] = { dust = "bentonite-dust", byproducts = { "alumina", "calcium", "magnesium" }, mass = 16, decompose = { "mv-electrolyzer-recipes", 24 * MV_SPEED, 30, { item("sodium", 1), item("magnesium", 6), item("raw-silicon", 12), fluid("hydrogen", 600), fluid("water", 500) } } },   -- GT Bentonite: Aluminiumoxide, Calcium, Magnesium; GT decomposition (GT leaves its oxygen out: past a stack)
	["magnesite"] = { dust = "magnesite-dust", byproducts = { "magnesium" }, mass = 16, decompose = { "mv-electrolyzer-recipes", 4 * MV_SPEED, 5, { item("magnesium", 1), item("carbon", 1), fluid("oxygen", 300) } } },   -- GT Magnesite: Magnesium; GT decomposition
	["garnierite"] = { dust = "garnierite-dust", byproducts = { "nickel-dust" }, mass = 37, smelt = "nickel", calcite = 2, decompose = { "mv-electrolyzer-recipes", 3.6 * MV_SPEED, 2, { item("nickel-dust", 1), fluid("oxygen", 100) } } },   -- GT Garnierite: Nickel; GT decomposition
	["wulfenite"] = { dust = "wulfenite-dust", byproducts = {  }, mass = 61, decompose = { "lv-centrifuge-recipes", 73.2, 6, { item("lead-dust", 1), item("molybdenum-dust", 1), fluid("oxygen", 400) } } },   -- GT Wulfenite: no byproducts; GT decomposition
	["powellite"] = { dust = "powellite-dust", byproducts = {  }, mass = 33, decompose = { "lv-centrifuge-recipes", 39.6, 6, { item("calcium", 1), item("molybdenum-dust", 1), fluid("oxygen", 400) } } },   -- GT Powellite: no byproducts; GT decomposition
	["saltpeter"] = { dust = "saltpeter", byproducts = { "saltpeter" }, mass = 20, decompose = { "mv-electrolyzer-recipes", 5 * MV_SPEED, 5, { item("potassium", 1), fluid("nitrogen", 100), fluid("oxygen", 300) } } },   -- GT Saltpeter: Saltpeter; GT decomposition
	["tanzanite"] = { dust = "tanzanite-dust", byproducts = { "opal-dust" }, mass = 20, decompose = { "mv-electrolyzer-recipes", 14 * MV_SPEED, 44, { item("calcium", 4), item("alumina", 15), item("silicon-dioxide", 18), fluid("oxygen", 500), fluid("hydrogen", 200) } } },   -- GT Tanzanite: Opal; core decomposition
	["amethyst"] = { dust = "amethyst-dust", byproducts = { "amethyst-dust" }, mass = 27, decompose = { "mv-electrolyzer-recipes", 6.5 * MV_SPEED, 5, { item("silicon-dioxide", 4), item("iron-dust", 1) } } },   -- GT Amethyst: Amethyst; GT decomposition
	["opal"] = { dust = "opal-dust", byproducts = { "tanzanite-dust" }, mass = 20, decompose = { "lv-electrolyzer-recipes", 1, 1, { item("silicon-dioxide", 1) } } },   -- GT Opal: Tanzanite; GT decomposition
	["jasper"] = { dust = "jasper-dust", byproducts = {  }, mass = 20, decompose = { "lv-electrolyzer-recipes", 1, 1, { item("silicon-dioxide", 1) } } },   -- GT Jasper: no byproducts; GT decomposition
	["blue-topaz"] = { dust = "blue-topaz-dust", byproducts = { "topaz-dust" }, mass = 16, decompose = { "mv-electrolyzer-recipes", 10.4 * MV_SPEED, 13, { item("alumina", 5), item("silicon-dioxide", 3), fluid("hydrogen", 200), fluid("fluorine", 200) } } },   -- GT BlueTopaz: Topaz; core decomposition
	["spinel"] = { dust = "spinel-dust", byproducts = { "jasper-dust" }, mass = 20, decompose = { "mv-electrolyzer-recipes", 7 * MV_SPEED, 7, { item("magnesium", 1), item("aluminium-dust", 2), fluid("oxygen", 400) } } },   -- GT FoolsRuby (Spinel): Jasper; GT decomposition
	["jade"] = { dust = "jade-dust", byproducts = {  }, mass = 20, decompose = { "mv-electrolyzer-recipes", 10 * MV_SPEED, 20, { item("sodium", 2), item("alumina", 5), item("silicon-dioxide", 12), fluid("oxygen", 100) } } },   -- GT Jade: no byproducts; core decomposition
	["red-garnet"] = { dust = "red-garnet-dust", byproducts = { "spessartine-dust", "pyrope-dust", "almandine-dust" }, mass = 23 },   -- GT GarnetRed: Spessartine, Pyrope, Almandine; its decomposition is the mod's already
	["yellow-garnet"] = { dust = "yellow-garnet-dust", byproducts = { "andradite-dust", "grossular-dust", "uvarovite-dust" }, mass = 23, ems = "iron" },   -- GT GarnetYellow: Andradite, Grossular, Uvarovite; its decomposition is the mod's already
	--- issue #373: the sapphire vein's almandine and pyrope (160); GT has no decomposition of them (their use is #207's
	--- nitric acid centrifuge); mass from Al 26, Fe 56, Mg 24, Si 28, O 16 (GT's Element.java)
	["almandine"] = { dust = "almandine-dust", byproducts = { "red-garnet-dust", "alumina" }, mass = 24 },   -- GT Almandine: GarnetRed, Aluminiumoxide
	["pyrope"] = { dust = "pyrope-dust", byproducts = { "red-garnet-dust", "magnesium" }, mass = 20 },   -- GT Pyrope: GarnetRed, Magnesium
	--- issue #373, group 2: the ores of Ross128b and Ross128ba (160). GT's bismuth (no byproducts: itself; its dust is the
	--- mod's bismuth, no ingot, so no smelting) and enriched naquadah (Naquadah, Naquadria; goodgenerator's earths as
	--- naquadah's; GT mass: no element, technetium's 98), and bartworks' Werkstoffe (WerkstoffLoader.java): byproducts
	--- from their list, padded with themselves; mass the amount-weighted average of their contents; the decomposition of
	--- the ones bartworks electrolyses or centrifuges (DustLoader.java: all contents, the dust count of their sum, mass /
	--- number of contents ticks, min(4, contents) x 30 EU/t (electrolyzer) or x 5 (centrifuge); fluids as fluids, Magic
	--- left out); fluorspar and red zircon keep the mod's electrolysis
	["bismuth"] = { dust = "bismuth", byproducts = {  }, mass = 208 },   -- GT Bismuth: no byproducts (itself)
	["enriched-naquadah"] = { dust = "enriched-naquadah-oxide-mixture", byproducts = { "naquadah-oxide-mixture", "naquadria-oxide-mixture" }, mass = 98 },   -- GT NaquadahEnriched: Naquadah, Naquadria
	["thorianite"] = { dust = "thorianite", byproducts = { "thorium-dust", "thorianite", "thorianite" }, mass = 87, decompose = { "mv-electrolyzer-recipes", 2.15 * MV_SPEED, 3, { item("thorium-dust", 1), fluid("oxygen", 200) } } },   -- bartworks Thorianite: thorium, thorianite, thorianite
	["bismuthinite"] = { dust = "bismuthinite-dust", byproducts = { "bismuth", "sulfur", "bismuthinite-dust" }, mass = 102, decompose = { "mv-electrolyzer-recipes", 2.55 * MV_SPEED, 5, { item("bismuth", 2), item("sulfur", 3) } } },   -- bartworks Bismuthinite: bismuth, sulfur, bismuthinite
	["bismutite"] = { dust = "bismutite-dust", byproducts = { "bismuth", "bismutite-dust", "bismutite-dust" }, mass = 79, decompose = { "mv-electrolyzer-recipes", 1.3 * MV_SPEED, 6, { item("bismuth", 2), fluid("oxygen", 200), fluid("carbon-dioxide", 200) } } },   -- bartworks Bismutite: bismuth, bismutite, bismutite
	["olenite"] = { dust = "olenite-dust", byproducts = { "sodium", "boron", "silicon-dioxide" }, mass = 18 },   -- bartworks Olenite: sodium, boron, silicon-dioxide
	["fluor-buergerite"] = { dust = "fluor-buergerite-dust", byproducts = { "sodium", "boron", "silicon-dioxide" }, mass = 20 },   -- bartworks Fluor-Buergerite: sodium, boron, silicon-dioxide
	["chromo-alumino-povondraite"] = { dust = "chromo-alumino-povondraite-dust", byproducts = { "sodium", "boron", "silicon-dioxide" }, mass = 19 },   -- bartworks Chromo-Alumino-Povondraite: sodium, boron, silicon-dioxide
	["vanadio-oxy-dravite"] = { dust = "vanadio-oxy-dravite-dust", byproducts = { "sodium", "boron", "silicon-dioxide" }, mass = 19 },   -- bartworks Vanadio-Oxy-Dravite: sodium, boron, silicon-dioxide
	["arsenopyrite"] = { dust = "arsenopyrite-dust", byproducts = { "sulfur", "arsenic", "iron-dust" }, mass = 54, decompose = { "mv-electrolyzer-recipes", 0.9 * MV_SPEED, 3, { item("iron-dust", 1), item("arsenic", 1), item("sulfur", 1) } } },   -- bartworks Arsenopyrite: sulfur, arsenic, iron
	["ferberite"] = { dust = "ferberite-dust", byproducts = { "iron-dust", "tungsten-dust", "ferberite-dust" }, mass = 57 },   -- bartworks Ferberite: iron, tungsten, ferberite
	["loellingite"] = { dust = "loellingite-dust", byproducts = { "iron-dust", "arsenic", "loellingite-dust" }, mass = 68, decompose = { "mv-electrolyzer-recipes", 1.7 * MV_SPEED, 3, { item("iron-dust", 1), item("arsenic", 2) } } },   -- bartworks Loellingite: iron, arsenic, loellingite
	["roquesite"] = { dust = "roquesite-dust", byproducts = { "copper-dust", "sulfur", "roquesite-dust" }, mass = 60, decompose = { "mv-electrolyzer-recipes", 1 * MV_SPEED, 4, { item("copper-dust", 1), item("indium", 1), item("sulfur", 2) } } },   -- bartworks Roquesite: copper, sulfur, roquesite
	["huebnerite"] = { dust = "huebnerite-dust", byproducts = { "manganese-dust", "tungsten-dust", "huebnerite-dust" }, mass = 57 },   -- bartworks Huebnerite: manganese, tungsten, huebnerite
	["djurleite"] = { dust = "djurleite-dust", byproducts = { "copper-dust", "copper-dust", "sulfur" }, mass = 52, decompose = { "mv-electrolyzer-recipes", 1.3 * MV_SPEED, 47, { item("copper-dust", 31), item("sulfur", 16) } } },   -- bartworks Djurleite: copper, copper, sulfur
	["wittichenite"] = { dust = "wittichenite-dust", byproducts = { "copper-dust", "bismuth", "sulfur" }, mass = 65, decompose = { "mv-electrolyzer-recipes", 1.05 * MV_SPEED, 10, { item("copper-dust", 5), item("bismuth", 1), item("sulfur", 4) } } },   -- bartworks Wittichenite: copper, bismuth, sulfur
	["forsterite"] = { dust = "forsterite-dust", byproducts = { "magnesium", "silicon-dioxide", "forsterite-dust" }, mass = 20 },   -- bartworks Forsterite: magnesium, silicon-dioxide, forsterite
	["fayalite"] = { dust = "fayalite-dust", byproducts = { "iron-dust", "silicon-dioxide", "fayalite-dust" }, mass = 29 },   -- bartworks Fayalite: iron, silicon-dioxide, fayalite
	["orange-descloizite"] = { dust = "orange-descloizite-dust", byproducts = { "lead-dust", "zinc-dust", "vanadium-dust" }, mass = 55, decompose = { "mv-electrolyzer-recipes", 0.65 * MV_SPEED, 7, { item("lead-dust", 1), item("copper-dust", 1), item("vanadium-dust", 1), fluid("oxygen", 400) } } },   -- bartworks Orange Descloizite: lead, zinc, vanadium
	["red-descloizite"] = { dust = "red-descloizite-dust", byproducts = { "lead-dust", "copper-dust", "vanadium-dust" }, mass = 55, decompose = { "mv-electrolyzer-recipes", 0.65 * MV_SPEED, 7, { item("lead-dust", 1), item("zinc-dust", 1), item("vanadium-dust", 1), fluid("oxygen", 400) } } },   -- bartworks Red Descloizite: lead, copper, vanadium
	["hedenbergite"] = { dust = "hedenbergite-dust", byproducts = { "iron-dust", "calcium", "silicon-dioxide" }, mass = 24 },   -- bartworks Hedenbergite: iron, calcium, silicon-dioxide
	["green-fuchsite"] = { dust = "green-fuchsite-dust", byproducts = { "potassium", "alumina", "silicon-dioxide" }, mass = 18 },   -- bartworks Green Fuchsite: potassium, aluminiumoxide, silicon-dioxide
	["red-fuchsite"] = { dust = "red-fuchsite-dust", byproducts = { "potassium", "chromium-dust", "silicon-dioxide" }, mass = 22 },   -- bartworks Red Fuchsite: potassium, chrome, silicon-dioxide
	["red-zircon"] = { dust = "red-zircon-dust", byproducts = { "zirconium-dust", "silicon-dioxide", "red-zircon-dust" }, mass = 30 },   -- bartworks Red Zircon: zirconium, silicon-dioxide, red-zircon
	["tiberium"] = { dust = "tiberium-dust", byproducts = { "tiberium-dust", "tiberium-dust", "tiberium-dust" }, mass = 326 },   -- bartworks Tiberium: tiberium, tiberium, tiberium
	["bartimaeusnek"] = { dust = "bartimaeusnek-dust", byproducts = { "boron", "titanium-dust", "europium-dust" }, mass = 42, decompose = { "lv-centrifuge-recipes", 0.25, 8, { item("boron", 1), fluid("argon", 100), item("titanium-dust", 1), item("europium-dust", 1), item("sulfur", 1), fluid("neon", 100), item("potassium", 1) } } },   -- bartworks BArTiMaEuSNeK: boron, titanium, europium; decomposition without its Magic (no dust in GT) boron, titanium, europium
	["prasiolite"] = { dust = "prasiolite-dust", byproducts = { "prasiolite-dust", "prasiolite-dust", "prasiolite-dust" }, mass = 22 },   -- bartworks Prasiolite: prasiolite, prasiolite, prasiolite
	["fluorspar"] = { dust = "fluorspar", byproducts = { "fluorspar", "fluorspar", "fluorspar" }, mass = 25 },
	--- issue #373, group 3: GT++'s ores of the Toxic Everglades (160; gtPlusPlus/core/material/MaterialsOres.java,
	--- RecipeGenOre.java): dust ores without gems or smelting. Byproducts A and B are the first two components with a solid
	--- form (stone dust when there is none), as the platinum line's and gtnhlanth's outputs (cerium-rich mixture); mass =
	--- floor of the plain average of the components' protons plus that of their neutrons (fluorite (F): 14, GT++'s
	--- quirk); decomposition: up to 6 components the LV electrolyzer, 7 to 9 the LV chemical dehydrator, mass x 3 or x 4
	--- ticks, 16 EU/t, gases as fluids (a tenth of GT's cells), every component the mod has no item of left out (named
	--- per ore). Agardite (Cd), yttrialite and lanthanite (Ce) are the mod's agardite, yttrialite and lanthanite dust
	--- (rare earth I) and keep their electrolysis.
	["agardite-cd"] = { dust = "agardite-dust", byproducts = { "copper-dust", "arsenic" }, mass = 51 },   -- GT++ Agardite (Cd); the mod's electrolysis of its dust stays
	["agardite-la"] = { dust = "agardite-la-dust", byproducts = { "lanthanum-dust", "copper-dust" }, mass = 54, decompose = { "lv-electrolyzer-recipes", 8.1, 38, { item("lanthanum-dust", 1), item("calcium", 1), item("copper-dust", 5), item("arsenic", 2), fluid("oxygen", 1900), fluid("hydrogen", 1000) } } },   -- GT++ Agardite (La)
	["agardite-nd"] = { dust = "agardite-nd-dust", byproducts = { "neodymium-dust", "copper-dust" }, mass = 56, decompose = { "lv-electrolyzer-recipes", 8.4, 47, { item("neodymium-dust", 1), item("calcium", 1), item("copper-dust", 6), item("arsenic", 6), fluid("oxygen", 2100), fluid("hydrogen", 1200) } } },   -- GT++ Agardite (Nd)
	["agardite-y"] = { dust = "agardite-y-dust", byproducts = { "yttrium-dust", "copper-dust" }, mass = 46, decompose = { "lv-electrolyzer-recipes", 6.9, 46, { item("yttrium-dust", 1), item("calcium", 1), item("copper-dust", 5), item("arsenic", 6), fluid("oxygen", 2100), fluid("hydrogen", 1200) } } },   -- GT++ Agardite (Y)
	["alburnite"] = { dust = "alburnite-dust", byproducts = { "gold-dust" }, mass = 106, decompose = { "lv-electrolyzer-recipes", 15.9, 15, { item("gold-dust", 8), item("germanium-dust", 1), item("tellurium-dust", 2), item("sulfur", 4) } } },   -- GT++ Alburnite; tellurium since #356, germanium since #630
	["barite-ra"] = { dust = "barite-ra-dust", byproducts = { "radium-dust", "sulfur" }, mass = 102, decompose = { "lv-electrolyzer-recipes", 15.3, 64, { item("barium", 32), item("radium-dust", 1), item("sulfur", 16), fluid("oxygen", 1500) } } },   -- GT++ Barite (Ra): Radium, Sulfur (the GTNH dump's chain; radium since #632)
	["cerite"] = { dust = "cerite-dust", byproducts = { "cerium-rich-mixture", "lanthanum-dust" }, mass = 54, decompose = { "lv-dehydrator-recipes", 10.8, 64, { item("cerium-rich-mixture", 9), item("lanthanum-dust", 9), item("calcium", 9), item("magnesium", 3), item("iron-dust", 3), item("raw-silicon", 7), fluid("oxygen", 2000), fluid("hydrogen", 400) } } },   -- GT++ Cerite; hydrogen since #635 (the dehydrators' second fluid output)
	["crocoite"] = { dust = "crocoite-dust", byproducts = { "lead-dust", "chromium-dust" }, mass = 101, decompose = { "lv-electrolyzer-recipes", 15.15, 8, { item("lead-dust", 2), item("chromium-dust", 2), fluid("oxygen", 300), item("caesium-dust", 1) } } },   -- GT++ Crocoite
	["cryolite-f"] = { dust = "cryolite-f-dust", byproducts = { "stone-dust", "aluminium-dust" }, mass = 22, decompose = { "lv-electrolyzer-recipes", 3.3, 10, { item("sodium", 3), item("aluminium-dust", 1), fluid("fluorine", 600) } } },   -- GT++ Cryolite (F)
	["demicheleite-br"] = { dust = "demicheleite-br-dust", byproducts = { "bismuth", "stone-dust" }, mass = 106, decompose = { "lv-electrolyzer-recipes", 15.9, 25, { item("bismuth", 13), item("sulfur", 11) } } },   -- GT++ Demicheleite (Br); its bromine: 164 section 57 (#632)
	["florencite"] = { dust = "florencite-dust", byproducts = { "samarium-ore-concentrate" }, mass = 43, decompose = { "lv-electrolyzer-recipes", 6.45, 21, { item("samarium-ore-concentrate", 1), item("aluminium-dust", 3), item("phosphorus", 1), fluid("oxygen", 1000), fluid("hydrogen", 600) } } },   -- GT++ Florencite: Samarium Ore Concentrate (since #631, 160's raw samarium; the GTNH dump's chain)
	["fluorcaphite"] = { dust = "fluorcaphite-dust", byproducts = { "stone-dust", "cerium-rich-mixture" }, mass = 44, decompose = { "lv-dehydrator-recipes", 8.8, 41, { item("calcium", 5), item("strontium-oxide-dust", 5), item("cerium-rich-mixture", 5), item("sodium", 5), item("phosphorus", 3), fluid("oxygen", 1200), fluid("fluorine", 600) } } },   -- GT++ Fluorcaphite; strontium oxide since #356 (the netherite chain); fluorine since #635 (the dehydrators' second fluid output)
	["gadolinite-ce"] = { dust = "gadolinite-ce-dust", byproducts = { "cerium-rich-mixture", "erbium-dust" }, mass = 98, decompose = { "lv-dehydrator-recipes", 19.6, 36, { item("cerium-rich-mixture", 4), item("erbium-dust", 2), item("lanthanum-dust", 2), item("neodymium-dust", 2), item("yttrium-dust", 2), item("gadolinium-dust", 1), item("beryllium-dust", 2), item("raw-silicon", 7), fluid("oxygen", 1400) } } },   -- GT++ Gadolinite (Ce); erbium since #355
	["gadolinite-y"] = { dust = "gadolinite-y-dust", byproducts = { "cerium-rich-mixture", "erbium-dust" }, mass = 98, decompose = { "lv-dehydrator-recipes", 19.6, 30, { item("cerium-rich-mixture", 2), item("erbium-dust", 2), item("lanthanum-dust", 2), item("neodymium-dust", 2), item("yttrium-dust", 4), item("gadolinium-dust", 2), item("beryllium-dust", 3), item("raw-silicon", 4), fluid("oxygen", 900) } } },   -- GT++ Gadolinite (Y); erbium since #355
	["geikielite"] = { dust = "geikielite-dust", byproducts = { "magnesium", "titanium-dust" }, mass = 29, decompose = { "lv-electrolyzer-recipes", 4.35, 5, { item("magnesium", 1), item("titanium-dust", 1), fluid("oxygen", 300) } } },   -- GT++ Geikielite
	["hibonite"] = { dust = "hibonite-dust", byproducts = { "cerium-rich-mixture", "aluminium-dust" }, mass = 48, decompose = { "lv-electrolyzer-recipes", 7.2, 57, { item("calcium", 1), item("cerium-rich-mixture", 1), item("aluminium-dust", 12), item("titanium-dust", 12), item("magnesium", 12), fluid("oxygen", 1900) } } },   -- GT++ Hibonite
	["honeaite"] = { dust = "honeaite-dust", byproducts = { "gold-dust" }, mass = 175, decompose = { "lv-electrolyzer-recipes", 26.25, 6, { item("gold-dust", 3), item("thallium-dust", 1), item("tellurium-dust", 2) } } },   -- GT++ Honeaite; tellurium since #356, thallium since #611 (164's isotopes)
	["irarsite"] = { dust = "irarsite-dust", byproducts = { "iridium-metal-residue", "iridium-group-sludge" }, mass = 102, decompose = { "lv-dehydrator-recipes", 20.4, 7, { item("iridium-metal-residue", 2), item("iridium-group-sludge", 2), item("crude-rhodium-residue", 2), item("metallic-platinum-powder", 2), item("arsenic", 1), item("sulfur", 1), fluid("oxygen", 100) } } },   -- GT++ Irarsite
	["kashinite"] = { dust = "kashinite-dust", byproducts = { "iridium-metal-residue", "crude-rhodium-residue" }, mass = 109, decompose = { "lv-electrolyzer-recipes", 16.35, 7, { item("iridium-metal-residue", 4), item("crude-rhodium-residue", 4), item("sulfur", 3) } } },   -- GT++ Kashinite
	["lafossaite"] = { dust = "lafossaite-dust", byproducts = { "stone-dust" }, mass = 106, decompose = { "lv-electrolyzer-recipes", 15.9, 3, { item("thallium-dust", 1), fluid("chlorine", 100) } } },   -- GT++ Lafossaite; thallium since #611; its bromine: 164 section 57 (#632)
	["lanthanite-ce"] = { dust = "lanthanite-dust", byproducts = { "cerium-rich-mixture", "stone-dust" }, mass = 42 },   -- GT++ Lanthanite (Ce); the mod's electrolysis of its dust stays
	["lanthanite-la"] = { dust = "lanthanite-la-dust", byproducts = { "lanthanum-dust", "stone-dust" }, mass = 41, decompose = { "lv-electrolyzer-recipes", 6.15, 38, { item("lanthanum-dust", 2), item("carbon", 3), fluid("oxygen", 1700), fluid("hydrogen", 1600) } } },   -- GT++ Lanthanite (La)
	["lautarite"] = { dust = "lautarite-dust", byproducts = { "stone-dust" }, mass = 61, decompose = { "lv-electrolyzer-recipes", 9.15, 9, { item("calcium", 1), fluid("oxygen", 600) } } },   -- GT++ Lautarite; its iodine: 164 section 54 (#631)
	["lepersonnite"] = { dust = "lepersonnite-dust", byproducts = { "ytterbium-dust", "gadolinium-dust" }, mass = 111, decompose = { "lv-dehydrator-recipes", 22.2, 63, { item("calcium", 1), item("ytterbium-dust", 3), item("gadolinium-dust", 2), item("dysprosium-dust", 2), item("uranium-235-dust", 2), fluid("oxygen", 2900), fluid("hydrogen", 2400) } } },   -- GT++ Lepersonnite; hydrogen since #635 (the dehydrators' second fluid output); ytterbium and dysprosium since #355
	["miessiite"] = { dust = "miessiite-dust", byproducts = { "metallic-palladium-powder" }, mass = 104, decompose = { "lv-electrolyzer-recipes", 15.6, 15, { item("metallic-palladium-powder", 22), item("tellurium-dust", 2), item("selenium-dust", 2) } } },   -- GT++ Miessiite; tellurium since #356, selenium since #630
	["nichromite"] = { dust = "nichromite-dust", byproducts = { "nickel-dust", "cobalt-dust" }, mass = 44, decompose = { "lv-electrolyzer-recipes", 6.6, 17, { item("nickel-dust", 1), item("cobalt-dust", 1), item("iron-dust", 3), item("aluminium-dust", 2), item("chromium-dust", 2), fluid("oxygen", 800) } } },   -- GT++ Nichromite
	["perroudite"] = { dust = "perroudite-dust", byproducts = { "silver-dust" }, mass = 96, decompose = { "lv-electrolyzer-recipes", 14.4, 20, { item("sulfur", 5), item("silver-dust", 4), fluid("mercury", 500), fluid("chlorine", 200) } } },   -- GT++ Perroudite; its iodine and bromine: 164 section 54 (#631)
	["polycrase"] = { dust = "polycrase-dust", byproducts = { "yttrium-dust", "cerium-rich-mixture" }, mass = 119, decompose = { "lv-dehydrator-recipes", 23.8, 17, { item("yttrium-dust", 1), item("calcium", 1), item("cerium-rich-mixture", 1), item("uranium-235-dust", 1), item("thorium-dust", 1), item("titanium-dust", 2), item("niobium-dust", 2), item("tantalum-dust", 2), fluid("oxygen", 600) } } },   -- GT++ Polycrase
	["samarskite-y"] = { dust = "samarskite-y-dust", byproducts = { "yttrium-dust", "iron-dust" }, mass = 147, decompose = { "lv-electrolyzer-recipes", 22.05, 22, { item("yttrium-dust", 2), item("iron-dust", 10), item("uranium-235-dust", 2), item("thorium-dust", 3), item("niobium-dust", 2), item("tantalum-dust", 3) } } },   -- GT++ Samarskite (Y)
	["samarskite-yb"] = { dust = "samarskite-yb-dust", byproducts = { "ytterbium-dust", "iron-dust" }, mass = 161, decompose = { "lv-electrolyzer-recipes", 24.15, 21, { item("ytterbium-dust", 2), item("iron-dust", 9), item("uranium-235-dust", 3), item("thorium-dust", 2), item("niobium-dust", 3), item("tantalum-dust", 2) } } },   -- GT++ Samarskite (Yb); ytterbium since #355
	["titanite"] = { dust = "titanite-dust", byproducts = { "titanium-dust", "raw-silicon" }, mass = 72, decompose = { "lv-electrolyzer-recipes", 10.8, 17, { item("calcium", 2), item("titanium-dust", 2), item("raw-silicon", 2), item("thorium-dust", 1), fluid("oxygen", 1000) } } },   -- GT++ Titanite
	["xenotime"] = { dust = "xenotime-dust", byproducts = { "yttrium-dust", "ytterbium-dust" }, mass = 103, decompose = { "lv-electrolyzer-recipes", 15.45, 17, { item("yttrium-dust", 2), item("ytterbium-dust", 2), item("erbium-dust", 2), item("europium-dust", 1), item("phosphorus", 2), fluid("oxygen", 800) } } },   -- GT++ Xenotime; ytterbium and erbium since #355
	["yttrialite"] = { dust = "yttrialite-dust", byproducts = { "yttrium-dust", "thorium-dust" }, mass = 90 },   -- GT++ Yttrialite; the mod's electrolysis of its dust stays
	["yttrocerite"] = { dust = "yttrocerite-dust", byproducts = { "cerium-rich-mixture", "yttrium-dust" }, mass = 71, decompose = { "lv-electrolyzer-recipes", 10.65, 8, { item("cerium-rich-mixture", 1), item("calcium", 1), fluid("fluorine", 500), item("yttrium-dust", 1) } } },   -- GT++ Yttrocerite
	["zimbabweite"] = { dust = "zimbabweite-dust", byproducts = { "lead-dust", "arsenic" }, mass = 87, decompose = { "lv-dehydrator-recipes", 17.4, 39, { item("calcium", 2), item("potassium", 2), item("lead-dust", 1), item("arsenic", 4), item("niobium-dust", 4), item("tantalum-dust", 4), item("titanium-dust", 4), fluid("oxygen", 1800) } } },   -- GT++ Zimbabweite
	["zircon"] = { dust = "zircon-dust", byproducts = { "zirconium-dust", "raw-silicon" }, mass = 44, decompose = { "lv-electrolyzer-recipes", 6.6, 6, { item("zirconium-dust", 1), item("raw-silicon", 1), fluid("oxygen", 400) } } },   -- GT++ Zircon
	["zirconolite"] = { dust = "zirconolite-dust", byproducts = { "zirconium-dust", "titanium-dust" }, mass = 66, decompose = { "lv-electrolyzer-recipes", 9.9, 23, { item("calcium", 2), item("zirconium-dust", 2), item("titanium-dust", 4), item("cerium-rich-mixture", 1), fluid("oxygen", 1400) } } },   -- GT++ Zirconolite
	["zirkelite"] = { dust = "zirkelite-dust", byproducts = { "thorium-dust", "cerium-rich-mixture" }, mass = 93, decompose = { "lv-dehydrator-recipes", 18.6, 15, { item("calcium", 1), item("thorium-dust", 1), item("cerium-rich-mixture", 1), item("zirconium-dust", 1), item("titanium-dust", 2), item("niobium-dust", 2), fluid("oxygen", 700) } } },   -- GT++ Zirkelite
	["fluorite-f"] = { dust = "fluorite-f-dust", byproducts = { "stone-dust", "iron-dust" }, mass = 14 },   -- GT++ Fluorite (F)
	["runite"] = { dust = "runite-dust", byproducts = {  }, mass = 160 },   -- GT++ Runite
	--- issue #373, group 4: Neper's ores of the Void Miner III (160). GT's dilithium (a crystallisable gem; GT's sifter's
	--- default table), mysterious crystal (a metal of the blast furnace) and vinteum (metal and gem; its decomposition
	--- into Thaumcraft's thaumium is left out, and the mod has no vinteum ingot for its furnace recipe); none of the three
	--- has a composition, so GT's mass is technetium's 98 (vinteum: thaumium's 56)
	["dilithium"] = { dust = "dilithium-dust", byproducts = {  }, mass = 98 },   -- GT Dilithium: Dilithium
	["mysterious-crystal"] = { dust = "mysterious-crystal-dust", byproducts = {  }, mass = 98 },   -- GT MysteriousCrystal: none (itself)
	["vinteum"] = { dust = "vinteum-dust", byproducts = {  }, mass = 56 },   -- GT Vinteum: Vinteum   -- bartworks Fluorspar: fluorspar, fluorspar, fluorspar
	--- issue #356: the Mehen Belt's draconium and awakened draconium (Void Miner III, 160); no composition (GT's mass is
	--- technetium's 98), no byproducts of their own (GT: themselves)
	["draconium"] = { dust = "draconium-dust", byproducts = {  }, mass = 98 },   -- GT Draconium: none (itself)
	["awakened-draconium"] = { dust = "awakened-draconium-dust", byproducts = {  }, mass = 98 },   -- GT DraconiumAwakened: none (itself)
	--- issue #355 step 5: Horus's oriharukon (Void Miner III, 160); GT's element Oh (76 protons, 125 neutrons), no
	--- byproducts of its own
	["oriharukon"] = { dust = "oriharukon-dust", byproducts = {  }, mass = 201 },   -- GT Oriharukon: none (itself)
	--- issue #636: Phobos's and Mars's arsenic and antimony (the HeavyPentele vein, Reach Mars, 160; GT's elements As and
	--- Sb), Seth's raw tengam and tartarite and Maahes's naquadria (Void Miner III, 160; no composition: technetium's
	--- 98); raw tengam's magnetic neodymium and samarium byproducts are left out (no such dusts in the mod)
	["arsenic"] = { dust = "arsenic", byproducts = {  }, mass = 75 },   -- GT Arsenic: none (itself)
	["antimony"] = { dust = "antimony", byproducts = { "zinc-dust", "iron-dust" }, mass = 121 },   -- GT Antimony: Zinc, Iron
	["tengam"] = { dust = "raw-tengam-dust", byproducts = {  }, mass = 98 },   -- GT TengamRaw: NeodymiumMagnetic, SamariumMagnetic (left out)
	["tartarite"] = { dust = "tartarite-dust", byproducts = {  }, mass = 98 },   -- GT Tartarite: none (itself)
	["naquadria"] = { dust = "naquadria-dust", byproducts = {  }, mass = 98 },   -- GT Naquadria: Naquadria (itself)
	--- issue #631: GT's samarium ore (Void Miners II and III, 160), whose dust is gtnhlanth's samarium ore concentrate
	--- (GTNH: every step of its chain gives 2 concentrate as its byproduct; GT's samarium: 62 protons, 88 neutrons)
	["samarium"] = { dust = "samarium-ore-concentrate", byproducts = { "samarium-ore-concentrate" }, mass = 150 },   -- GT Samarium: SamariumOreConcentrate
	--- issue #631 part 3: GT's lanthanide ores (160; GT's elements, no byproducts of their own)
	["lanthanum"] = { dust = "lanthanum-dust", byproducts = {  }, mass = 138 },   -- GT Lanthanum: none (itself)
	["praseodymium"] = { dust = "praseodymium-dust", byproducts = {  }, mass = 140 },   -- GT Praseodymium: none (itself)
	["cerium"] = { dust = "cerium-dust", byproducts = {  }, mass = 140 },   -- GT Cerium: none (itself)
	["europium"] = { dust = "europium-dust", byproducts = {  }, mass = 151 },   -- GT Europium: none (itself)
	["gadolinium"] = { dust = "gadolinium-dust", byproducts = {  }, mass = 157 },   -- GT Gadolinium: none (itself)
	["terbium"] = { dust = "terbium-dust", byproducts = {  }, mass = 158 },   -- GT Terbium: none (itself)
	["dysprosium"] = { dust = "dysprosium-dust", byproducts = {  }, mass = 162 },   -- GT Dysprosium: none (itself)
	["holmium"] = { dust = "holmium-dust", byproducts = {  }, mass = 164 },   -- GT Holmium: none (itself)
	["erbium"] = { dust = "erbium-dust", byproducts = {  }, mass = 167 },   -- GT Erbium: none (itself)
	["ytterbium"] = { dust = "ytterbium-dust", byproducts = {  }, mass = 173 },   -- GT Ytterbium: none (itself)
	["lutetium"] = { dust = "lutetium-dust", byproducts = {  }, mass = 174 },   -- GT Lutetium: none (itself)
	--- issue #356: the Lutetium Asteroid's thulium and tellurium (162); GT gives them no byproducts of their own
	["thulium"] = { dust = "thulium-dust", byproducts = {  }, mass = 168 },   -- GT Thulium: none (itself)
	["tellurium"] = { dust = "tellurium-dust", byproducts = {  }, mass = 127 },   -- GT Tellurium: none (itself)
	--- issue #496: the raw ores of GTNH's T0 veins the mod lacked (160); quartzite a crystallisable gem without
	--- composition (GT's mass is technetium's 98, as nether quartz), native molybdenum GT's element Mo (42 + 54)
	["quartzite"] = { dust = "quartzite-dust", byproducts = { "certus-quartz-dust", "barite" }, mass = 98 },   -- GT Quartzite: CertusQuartz, Barite
	["molybdenum"] = { dust = "molybdenum-dust", byproducts = {  }, mass = 96, smelt = "molybdenum" },   -- GT Molybdenum: no byproducts (itself)
}
for x, o in pairs(NEW_ORES) do
	ORE_CHAIN[x] = { dust = o.dust, byproducts = o.byproducts, mass = o.mass }
end

--- issue #199: GTNH sends every ore processing output through bartworks' PlatinumSludgeOutputs.convert
--- (gtenhancement/PlatinumSludgeOutputs.java, called from ProcessingDirty, ProcessingCrushedOre, ProcessingPure and
--- ProcessingDust): a platinum, palladium or iridium dust becomes two of the platinum line's powder or residue, so the
--- nickel and sheldonite byproducts go through the platinum line (146) as in GTNH. Osmium, ruthenium and rhodium have no
--- dust among the byproducts here.
local PGM_OUTPUT = { ["platinum-dust"] = "metallic-platinum-powder", ["palladium-dust"] = "metallic-palladium-powder",
	["iridium-dust"] = "iridium-metal-residue" }

--- issue #205: GT New Horizons' goodgenerator turns every naquadah dust of ore processing into two of its earth
--- (NaquadahRecipeOutputs.convert, x2): Gregtorio's naquadah oxide mixtures (125-fork-luv-endgame.lua)
local NQ_EARTH = { ["naquadah-oxide-mixture"] = true, ["enriched-naquadah-oxide-mixture"] = true,
	["naquadria-oxide-mixture"] = true }

local function recipe(def)
	for _, r in pairs(def.results or {}) do
		if NQ_EARTH[r.name] then r.amount = (r.amount or 1) * 2 end
		local to = PGM_OUTPUT[r.name]
		if to and r.name ~= def.main and data.raw.item[to] then
			r.name = to
			r.amount = (r.amount or 1) * 2
		end
	end
	data:extend({ {
		type = "recipe", name = def.name, categories = { def.category }, enabled = false, energy_required = def.time,
		ingredients = def.ingredients, results = def.results, main_product = def.main, subgroup = def.subgroup,
	} })
	return def.name
end

--- issue #388: a technology that still names a recipe removed for good (98-technology.lua, 142's tables) is logged as
--- FORK-STALE-UNLOCK; devcheck fails for it, so the files never read as if the recipe existed. `replaced`: the washer
--- and centrifuge shortcuts of the chain below, whose technologies the chain's recipes take over (the unlock there is
--- where the chain is read from, not a dead line)
local function remove_recipe(name, replaced)
	if not data.raw.recipe[name] then return end
	data.raw.recipe[name] = nil
	for _, tech in pairs(data.raw.technology) do
		if tech.effects then
			local keep = {}
			for _, e in pairs(tech.effects) do
				if e.type == "unlock-recipe" and e.recipe == name then
					if not replaced then log("FORK-STALE-UNLOCK: " .. tech.name .. " " .. name) end
				else
					keep[#keep + 1] = e
				end
			end
			tech.effects = keep
		end
	end
	log("FORK-REMOVED: recipe " .. name)
end

--- the nine byproducts of GTNH's lists that Gregtorio lacked, with GT's decomposition (ProcessingDust.java:165-266:
--- electrolyzer protons x 2 ticks, centrifuge mass x 4 ticks, per input dust; netherrack: CentrifugeRecipes.java:546)
--- (malachite, the tenth, is GTNH's byproduct of calcite only, which has its crushed form since issue #203; issue #207:
--- pyrope, almandine and uvarovite, the rest of GT's red and yellow garnet)
for _, n in pairs({ "andradite-dust", "red-garnet-dust", "yellow-garnet-dust", "lignite-dust", "magnetite-dust",
	"netherrack-dust", "pyrite-dust", "quartzite-dust", "malachite-dust", "pyrope-dust", "almandine-dust", "uvarovite-dust" }) do
	data:extend({ { type = "item", name = n, icon = P .. n .. ".png", icon_size = 32,
		subgroup = "subgroup-macerator-dust", order = "z-" .. n, stack_size = 100 } })
end
--- issue #373: GT's byproducts the mod lacked, basalt and black granite (the mineral sands) and rubidium (pollucite)
--- issue #355: GT's erbium, ytterbium and dysprosium, the byproducts and decomposition outputs of GT++'s gadolinites,
--- lepersonnite, samarskite (Yb) and xenotime (MaterialsOres.java; left out in #373 for lack of the items); #356: GT++'s strontium
--- oxide of fluorcaphite (the netherite chain, 164 section 24)
for _, n in pairs({ "basalt-dust", "black-granite-dust", "rubidium-dust", "erbium-dust", "ytterbium-dust",
		"dysprosium-dust", "strontium-oxide-dust" }) do
	data:extend({ { type = "item", name = n, icon = P .. n .. ".png", icon_size = 32,
		subgroup = "subgroup-macerator-dust", order = "z-" .. n, stack_size = 100 } })
end
--- GT burns lignite for 1200 ticks, coal for 1600 (GTProxy.java:380-414): three quarters of coal's fuel value
do
	local coal = data.raw.item["coal"]
	if coal and coal.fuel_value then
		local lig = data.raw.item["lignite-dust"]
		local num, unit = coal.fuel_value:match("^([%d%.]+)(%a+)$")
		if num then
			lig.fuel_categories = coal.fuel_categories or { "chemical" }
			lig.fuel_value = (tonumber(num) * 0.75) .. unit
		end
	end
end
--- (issue #207: GT's red garnet gives pyrope, almandine and spessartine, its yellow garnet andradite, grossular and
--- uvarovite; GT's electrolyzer runs at 30 EU/t per output item, up to 4: andradite, pyrite (issue #223), malachite and
--- uvarovite in the MV electrolyzer)
local DECOMPOSE = {
	--- issue #373: GT's centrifuge of basalt (16 dusts, mass 18: 1152 ticks, LV) and black granite (5 dusts, mass 20: 400
	--- ticks; its biotite left out, the mod has none)
	{ "basalt-dust", "lv-centrifuge-recipes", 57.6, 16,
		{ item("olivine-dust", 1), item("calcite", 3), item("flint-dust", 8), item("dark-ash-dust", 4) } },
	{ "black-granite-dust", "lv-centrifuge-recipes", 20, 5, { item("silicon-dioxide", 4) } },
	{ "andradite-dust", "mv-electrolyzer-recipes", 24 * MV_SPEED, 20,   -- issue #223: GT's 90 EU/t (was LV)
		{ item("calcium", 3), item("iron-dust", 2), item("raw-silicon", 3), fluid("oxygen", 1200) } },
	{ "red-garnet-dust", "lv-centrifuge-recipes", 73.6, 16,
		{ item("pyrope-dust", 3), item("almandine-dust", 5), item("spessartine-dust", 8) } },
	{ "yellow-garnet-dust", "lv-centrifuge-recipes", 73.6, 16,
		{ item("andradite-dust", 5), item("grossular-dust", 8), item("uvarovite-dust", 3) } },
	{ "lignite-dust", "lv-electrolyzer-recipes", 2, 4, { item("carbon", 3), fluid("water", 100) } },
	{ "magnetite-dust", "lv-electrolyzer-recipes", 10.5, 7, { item("iron-dust", 3), fluid("oxygen", 400) } },
	{ "netherrack-dust", "lv-centrifuge-recipes", 288, 36,
		{ item("redstone-dust", 4, 0.5625), item("sulfur", 9, 0.99), item("coal-dust", 4, 0.5625), item("gold-dust", 1, 0.25) } },
	{ "pyrite-dust", "mv-electrolyzer-recipes", 5.7 * MV_SPEED, 3, { item("iron-dust", 1), item("sulfur", 2) } },   -- issue #223: GT's 60 EU/t
	--- issue #202: cassiterite (SnO2, protons 22: 3 dusts x 44 ticks)
	{ "cassiterite-dust", "lv-electrolyzer-recipes", 6.6, 3, { item("tin-dust", 1), fluid("oxygen", 200) } },
	--- issue #203: malachite, Cu2CO3(OH)2 (protons 10: 10 dusts x 20 ticks; GT gives the oxygen in cells)
	{ "malachite-dust", "mv-electrolyzer-recipes", 10 * MV_SPEED, 10,
		{ item("copper-dust", 2), item("carbon", 1), fluid("hydrogen", 200), fluid("oxygen", 500) } },
	--- issue #207: uvarovite, Ca3Cr2Si3O12 (protons 12: 20 dusts x 24 ticks); GT has no decomposition of pyrope and
	--- almandine (their use is the nitric acid centrifuge below)
	{ "uvarovite-dust", "mv-electrolyzer-recipes", 24 * MV_SPEED, 20,
		{ item("calcium", 3), item("chromium-dust", 2), item("raw-silicon", 3), fluid("oxygen", 1200) } },
	--- GT has no decomposition of quartzite (a quartz): Gregtorio's, into silicon dioxide
	{ "quartzite-dust", "lv-centrifuge-recipes", 2, 1, { item("silicon-dioxide", 1) } },
	--- issue #332: amber, C10H10O16 (protons 5: 36 dusts x 10 ticks; GT's 60 EU/t: the hydrogen as fluid, the oxygen in
	--- cells, here a fluid too), new with the Twilight Forest's ore (160); GT has no decomposition of topaz
	{ "amber-dust", "mv-electrolyzer-recipes", 18 * MV_SPEED, 36,
		{ item("carbon", 10), fluid("hydrogen", 1000), fluid("oxygen", 1600) } },
}
--- issue #363: the decompositions of the new ores' dusts
for x, o in pairs(NEW_ORES) do
	if o.decompose then
		local d = o.decompose
		table.insert(DECOMPOSE, { o.dust, d[1], d[2], d[3], d[4] })
	end
end
local decompose_of = {}
for _, d in pairs(DECOMPOSE) do
	local name = d[1] .. "-decomposition"
	recipe{ name = name, category = d[2], time = d[3], ingredients = { item(d[1], d[4]) }, results = d[5],
		main = d[5][1].name }
	decompose_of[d[1]] = name
end

local made = 0
local furnace_made = {}   -- issue #207: the furnace recipes of this file, for the multi smelter (end of the file)
local o1_late = {}   -- issue #203: recipes unlocked after their machine and input (below)
--- issue #427: GT New Horizons' cauldron (machine in 101). GTPostLoad.addCauldronRecipe and
--- MetaGeneratedItem01.getCauldronWashingResult turn an impure or a pure dust into the ore's dust with one cauldron level,
--- 333 L of water, in no time and without a byproduct; here a tenth of the water (as the ore washer's 100 for GT's 1000 L)
--- and a short time. The dust is the one of ORE_CHAIN, as GT's cauldronRemap gives goodgenerator's naquadah earth for
--- naquadah, one per dust (not the two of the ore processing outputs, NQ_EARTH); its other remaps (cerium, samarium, the
--- platinum metals) concern no ore of this chain. GT's third cauldron recipe, crushed -> purified crushed ore, is left out
--- on purpose: it would replace the ore washer (and the byproduct of its first step) for an early player; and the LV
--- Centrifuge stays with Ore Centrifuging: the cauldron is the early route without byproducts, the centrifuge the one
--- with them, as in GTNH (decision of #427, a later issue can revisit both).
local CAULDRON = { water = 33.3, time = 1, washes = {} }   -- washes: { ore, impure dust, pure dust, dust }
--- (load time: the macerator lookups of this loop follow its new and removed recipes, fork-producers.lua; it edits no
--- results of an existing recipe)
FORK_PRODUCERS.begin()
for x, ore in pairs(ORE_CHAIN) do
	local crushed = "crushed-" .. x
	if data.raw.item[crushed] and data.raw.item[ore.dust] and not FORK_ORE_CHAIN.skip[x] then
		made = made + 1
		local b = ore.byproducts
		local function byp(i)
			if #b == 0 then return ore.dust end
			return b[math.min(i, #b)]
		end
		local purified, centrifuged = "purified-" .. x, "centrifuged-" .. x
		local impure, pure = "impure-" .. x .. "-dust", "pure-" .. x .. "-dust"
		local ci = data.raw.item[crushed]
		local csub = ci.subgroup or "subgroup-macerator-crushed"
		local dsub = data.raw.item[ore.dust].subgroup or "subgroup-macerator-dust"
		for _, f in pairs({ { purified, csub, "b" }, { centrifuged, csub, "c" }, { impure, dsub, "b" }, { pure, dsub, "c" } }) do
			data:extend({ { type = "item", name = f[1], icon = P .. f[1] .. ".png", icon_size = 32, subgroup = f[2],
				order = (ci.order or x) .. "-" .. f[3], stack_size = ci.stack_size or 100 } })
		end

		--- the technologies of the recipes this replaces
		local old_wash = data.raw.recipe[ore.dust]
		local wash_ok = old_wash ~= nil and fork_has_category(old_wash, "lv-ore-washer-recipes")
		local old_cf = "centrifuging-" .. crushed
		--- the macerator recipes raw ore -> this crushed ore (issue #202: Raw Tin's is macerating-raw-tin)
		local t_crush, seen = {}, {}
		--- (the recipes that make it, from the index of fork-producers.lua: the order of a scan of every recipe)
		for _, rname in pairs(FORK_PRODUCERS.recipes(crushed)) do
			local r = data.raw.recipe[rname]
			if fork_has_category(r, "lv-macerator-recipes") and r.results and #r.results == 1 and r.results[1].name == crushed then
				for _, t in pairs(tech_list(rname)) do
					if not seen[t] then seen[t] = true; t_crush[#t_crush + 1] = t end
				end
			end
		end
		table.sort(t_crush)
		if #t_crush == 0 then t_crush = tech_list("centrifuging-" .. crushed) end
		local t_cf = tech_list(old_cf)
		local t_wash = wash_ok and tech_list(ore.dust) or t_cf
		if #t_wash == 0 then t_wash = #t_cf > 0 and t_cf or t_crush end
		if #t_cf == 0 then t_cf = t_wash end

		--- issue #203: an ore whose chain replaces no recipe (no washer recipe, no centrifuge recipe) has nothing to take
		--- the technologies from: its recipes are unlocked after their machine and input (o1_late)
		local late = not wash_ok and #tech_list(old_cf) == 0
		local function u(name, techs)
			if late then o1_late[#o1_late + 1] = name else unlock(name, techs) end
		end
		u(recipe{ name = purified, category = "lv-ore-washer-recipes", time = 25, main = purified,
			ingredients = { item(crushed), fluid("water", 100) },
			results = { item(purified), item(byp(1), 1, 0.1111) } }, t_wash)
		u(recipe{ name = purified .. "-distilled-water", category = "lv-ore-washer-recipes", time = 15, main = purified,
			ingredients = { item(crushed), fluid("distilled-water", 20) },
			results = { item(purified), item(byp(1), 1, 0.1111) } }, t_wash)
		u(recipe{ name = centrifuged, category = "lv-thermal-centrifuge-recipes", time = 25, main = centrifuged,
			ingredients = { item(purified) }, results = { item(centrifuged), item(byp(2), 1, 0.1111) } }, t_cf)
		u(recipe{ name = centrifuged .. "-from-crushed", category = "lv-thermal-centrifuge-recipes", time = 25,
			main = centrifuged, ingredients = { item(crushed) }, results = { item(centrifuged), item(byp(2), 1, 0.1111) } }, t_cf)
		u(recipe{ name = impure, category = "lv-macerator-recipes", time = 20, main = impure,
			ingredients = { item(crushed) }, results = { item(impure), item(byp(1), 1, 0.1) } }, t_crush)
		u(recipe{ name = pure, category = "lv-macerator-recipes", time = 20, main = pure,
			ingredients = { item(purified) }, results = { item(pure), item(byp(2), 1, 0.1) } }, t_wash)
		u(recipe{ name = centrifuged .. "-maceration", category = "lv-macerator-recipes", time = 20, main = ore.dust,
			ingredients = { item(centrifuged) }, results = { item(ore.dust), item(byp(3), 1, 0.1) } }, t_cf)
		local cf_time = math.max(0.05, ore.mass * 8 / 20)
		u(recipe{ name = "centrifuging-" .. impure, category = "lv-centrifuge-recipes", time = cf_time, main = ore.dust,
			ingredients = { item(impure) }, results = { item(ore.dust), item(byp(1), 1, 0.1111) } }, t_cf)
		u(recipe{ name = "centrifuging-" .. pure, category = "lv-centrifuge-recipes", time = cf_time, main = ore.dust,
			ingredients = { item(pure) }, results = { item(ore.dust), item(byp(2), 1, 0.1111) } }, t_cf)
		CAULDRON.washes[#CAULDRON.washes + 1] = { x, impure, pure, ore.dust }   -- issue #427 (end of the file)
		local smelt = data.raw.recipe[ore.dust .. "-smelter"]
		if smelt and fork_has_category(smelt, "smelting") then
			for _, f in pairs({ { impure, t_crush }, { pure, t_wash } }) do
				local r = table.deepcopy(smelt)
				r.name = f[1] .. "-smelter"
				r.ingredients = { item(f[1]) }
				r.enabled = false
				data:extend({ r })
				furnace_made[#furnace_made + 1] = r.name
				u(r.name, f[2])
			end
		end
		--- the byproducts Gregtorio lacked come with the recipe that uses them
		for i = 1, 3 do
			local d = decompose_of[byp(i)]
			if d and fork_category(data.raw.recipe[d]):sub(1, 3) == "lv-" then u(d, t_wash) end   -- MV ones: below
		end

		--- the shortcuts go; their names are mapped by the JSON migration
		if wash_ok then
			remove_recipe(ore.dust, true)
			FORK_ORE_CHAIN.migrated[ore.dust] = purified
		end
		if data.raw.recipe[old_cf] then
			remove_recipe(old_cf, true)
			FORK_ORE_CHAIN.migrated[old_cf] = "centrifuging-" .. impure
		end
	end
end
FORK_PRODUCERS.finish()
--- a technology that unlocks a thermal centrifuge recipe without leading to the LV thermal centrifuge (galena,
--- hydrochloric acid) unlocks the machine too (its parts are there)
do
	local machine_techs = tech_list("lv-thermal-centrifuge")
	local function closure(name, seen)
		seen = seen or {}
		if seen[name] then return seen end
		seen[name] = true
		local tech = data.raw.technology[name]
		for _, pr in pairs(tech and tech.prerequisites or {}) do closure(pr, seen) end
		return seen
	end
	local done = {}
	for name, r in pairs(data.raw.recipe) do
		if fork_has_category(r, "lv-thermal-centrifuge-recipes") then
			for _, tn in pairs(tech_list(name)) do
				if not done[tn] then
					done[tn] = true
					local cl, reaches = closure(tn), false
					for _, m in pairs(machine_techs) do if cl[m] then reaches = true end end
					if not reaches then
						fork_add_unlock(tn, "lv-thermal-centrifuge")
						log("FORK-ORE-CHAIN: " .. tn .. " unlocks the LV thermal centrifuge too")
					end
				end
			end
		end
	end
end

log("FORK-ORE-CHAIN: " .. made .. " ores with GTNH's chain")

--------------------------------------------------------------------------------
--- PHASE O2 (issue #186): GTNH's chemical bath washing (OP/ProcessingDirty.java:128-193). The ore itself and then its
--- byproducts are checked in order; the first one tagged WASHING_MERCURY gives crushed + 100 mercury (GT 1000 L) ->
--- purified + that material's dust at 70 %, else the first tagged WASHING_MERCURY_99_PERCENT the same at 99 %; the first
--- tagged WASHING_SODIUMPERSULFATE gives crushed + 10 sodium persulfate (GT 100 L) -> purified + its dust at 70 %. 40 s.
--- The tags (MaterialsInit.java) by Gregtorio ore name and by dust; GT's stone dust (40 %) is left out as in O1. Bornite
--- is bartworks' and only checks its own tags (none). Unlocked with the first technology that comes after the chemical
--- bath, a source of the fluid and the ore washer recipe of the ore (or, if none of them comes after the others, with the
--- technology with the fewest ancestors that has all three before it).
--------------------------------------------------------------------------------
local BATH_TAGS = {
	mercury = { ore = { gold = true, platinum = true, sheldonite = true },
		dust = { ["gold-dust"] = true, ["platinum-dust"] = true, ["sheldonite-dust"] = true, ["osmium-dust"] = true } },
	mercury99 = { ore = { silver = true }, dust = { ["silver-dust"] = true } },
	persulfate = { ore = { copper = true, nickel = true, cobaltite = true, tetrahedrite = true },
		dust = { ["cobalt-dust"] = true, ["copper-dust"] = true, ["nickel-dust"] = true, ["zinc-dust"] = true,
			["tetrahedrite-dust"] = true } },
}
local BATH_SKIP = { bornite = true }
--- issue #373: bartworks' ores of Ross128 check only their own tags too (CrushedLoader.java), none has one
for _, x in pairs({ "thorianite", "bismuthinite", "bismutite", "olenite", "fluor-buergerite", "chromo-alumino-povondraite",
	"vanadio-oxy-dravite", "arsenopyrite", "ferberite", "loellingite", "roquesite", "huebnerite", "djurleite", "wittichenite",
	"forsterite", "fayalite", "orange-descloizite", "red-descloizite", "hedenbergite", "green-fuchsite", "red-fuchsite",
	"red-zircon", "tiberium", "bartimaeusnek", "prasiolite", "fluorspar" }) do BATH_SKIP[x] = true end
--- and GT++'s ores of the Everglades (RecipeGenOre.java has no chemical bath; fluorite (F)'s hydrogen bath is left out)
for _, x in pairs({ "agardite-cd", "agardite-la", "agardite-nd", "agardite-y", "alburnite", "barite-ra", "cerite", "crocoite", "cryolite-f", "demicheleite-br", "florencite", "fluorcaphite", "gadolinite-ce", "gadolinite-y", "geikielite", "hibonite", "honeaite", "irarsite", "kashinite", "lafossaite", "lanthanite-ce", "lanthanite-la", "lautarite", "lepersonnite", "miessiite", "nichromite", "perroudite", "polycrase", "samarskite-y", "samarskite-yb", "titanite", "xenotime", "yttrialite", "yttrocerite", "zimbabweite", "zircon", "zirconolite", "zirkelite", "fluorite-f", "runite" }) do BATH_SKIP[x] = true end

--- the technologies that unlock a recipe making the fluid (an enabled one: none needed)
local function producer_techs(fluid_name)
	local out, free = {}, false
	for name, r in pairs(data.raw.recipe) do
		for _, res in pairs(r.results or {}) do
			if res.type == "fluid" and res.name == fluid_name then
				if r.enabled ~= false then free = true end
				for _, t in pairs(tech_list(name)) do out[#out + 1] = t end
			end
		end
	end
	return out, free
end

local ancestors_cache = {}
local function ancestors(tech)
	if ancestors_cache[tech] then return ancestors_cache[tech] end
	local seen = {}
	local function walk(n)
		local t = data.raw.technology[n]
		for _, pre in pairs(t and t.prerequisites or {}) do
			if not seen[pre] then
				seen[pre] = true
				walk(pre)
			end
		end
	end
	walk(tech)
	ancestors_cache[tech] = seen
	return seen
end

--- the earliest technology (fewest ancestors, then by name) of the groups that has one of every group at or before it
local function size(set)
	local n = 0
	for _ in pairs(set) do n = n + 1 end
	return n
end
--- (load time: the number of ancestors of a technology, kept with its cached ancestors)
local count_cache = {}
local function count(tech)
	local n = count_cache[tech]
	if not n then
		n = size(ancestors(tech))
		count_cache[tech] = n
	end
	return n
end
local function by_count(x, y)
	local nx, ny = count(x), count(y)
	if nx ~= ny then return nx < ny end
	return x < y
end
local function after_all(groups)
	local cand = {}
	for _, g in pairs(groups) do
		for _, t in pairs(g) do cand[t] = true end
	end
	local names = {}
	for t in pairs(cand) do names[#names + 1] = t end
	table.sort(names)
	local found, found_n
	for _, c in pairs(names) do
		local a, ok = ancestors(c), true
		for _, g in pairs(groups) do
			local hit = false
			for _, t in pairs(g) do
				if t == c or a[t] then hit = true break end
			end
			if not hit then ok = false break end
		end
		if ok and (not found or count(c) < found_n) then found, found_n = c, count(c) end
	end
	if found then return found end
	--- none of them comes after the others (the chemical bath and the mercury of the centrifuge are on parallel
	--- branches): the technology with the fewest ancestors that has one of every group before it
	--- (load time: the technologies by fewest ancestors, then by name, so the first one that has every group before it
	--- is the one; every technology's ancestors are read first, as the cache holds them from then on)
	local list = {}
	for name, tech in pairs(data.raw.technology) do
		if not tech.hidden and tech.enabled ~= false then
			count(name)
			list[#list + 1] = name
		end
	end
	table.sort(list, by_count)
	local best
	for _, name in ipairs(list) do
		local a, ok = ancestors(name), true
		for _, g in pairs(groups) do
			local hit = false
			for _, t in pairs(g) do
				if a[t] then hit = true break end
			end
			if not hit then ok = false break end
		end
		if ok then
			best = name
			break
		end
	end
	if best then log("FORK-ORE-CHAIN: a recipe after parallel technologies goes to " .. best) end
	return best
end

local bath_techs = tech_list("lv-chemical-bath")
local fluid_techs = {}
for _, f in pairs({ "mercury", "sodium-persulfate" }) do
	local techs, free = producer_techs(f)
	fluid_techs[f] = (not free) and techs or nil
end

local baths = 0
local bath_late = {}   -- issue #363
for x, ore in pairs(ORE_CHAIN) do
	local purified, crushed = "purified-" .. x, "crushed-" .. x
	if data.raw.recipe[purified] and not BATH_SKIP[x] then
		local found = {}
		local list = { { name = ore.dust, self = true } }
		for _, b in pairs(ore.byproducts) do list[#list + 1] = { name = b } end
		for _, e in pairs(list) do
			local function tagged(tag)
				return (e.self and BATH_TAGS[tag].ore[x]) or ((not e.self) and BATH_TAGS[tag].dust[e.name])
			end
			if not found.mercury and tagged("mercury") then
				found.mercury = { e.name, 0.7 }
			elseif not found.mercury and tagged("mercury99") then
				found.mercury = { e.name, 0.99 }
			end
			if not found.persulfate and tagged("persulfate") then found.persulfate = { e.name, 0.7 } end
		end
		for _, k in pairs({ { "mercury", "mercury", 100 }, { "persulfate", "sodium-persulfate", 10 } }) do
			local f = found[k[1]]
			if f then
				local groups = { bath_techs, tech_list(purified) }
				if fluid_techs[k[2]] then groups[#groups + 1] = fluid_techs[k[2]] end
				local name = purified .. "-" .. k[2]
				recipe{ name = name, category = "lv-chemical-bath-recipes", time = 40, main = purified,
					ingredients = { item(crushed), fluid(k[2], k[3]) }, results = { item(purified), item(f[1], 1, f[2]) } }
				--- issue #363: an ore whose chain is unlocked late (o1_late) has no technology for its purified ore yet: its
				--- bath recipe follows it (below)
				local tech = #groups[2] > 0 and after_all(groups) or nil
				if #groups[2] == 0 then
					bath_late[#bath_late + 1] = { name, purified, fluid_techs[k[2]] }
				elseif tech then
					fork_add_unlock(tech, name)
				else
					log("FORK-ORE-CHAIN: no technology after the chemical bath, " .. k[2] .. " and " .. purified .. " for " .. name)
				end
				baths = baths + 1
			end
		end
	end
end
log("FORK-ORE-CHAIN: " .. baths .. " chemical bath washing recipes")

--------------------------------------------------------------------------------
--- PHASES O3 AND O4 (issues #187 and #188): unlocks. A recipe goes to the first technology after a machine of its
--- category and the recipe that makes its input (after_all); an input made from the start counts as given, and a
--- recipe whose machine and input are both there from the start is enabled.
--------------------------------------------------------------------------------
--- issue #348: upstream's Ruby Lens from a plain ruby (11-lv-age-item.lua: LV lathe, 1 ruby -> 1 lens) is no GT recipe;
--- GT cuts a lens from a plate or an exquisite gem (ProcessingLens.java, both below). It goes before the unlocks are read.
for _, tech in pairs(data.raw.technology) do
	local keep = {}
	for _, e in pairs(tech.effects or {}) do
		if not (e.type == "unlock-recipe" and e.recipe == "ruby-lens") then keep[#keep + 1] = e end
	end
	if tech.effects and #keep < #tech.effects then tech.effects = keep end
end
data.raw.recipe["ruby-lens"] = nil
log("FORK-REMOVED: recipe ruby-lens")

local techs_of_recipe = {}
for tname, tech in pairs(data.raw.technology) do
	for _, e in pairs(tech.effects or {}) do
		if e.type == "unlock-recipe" then
			techs_of_recipe[e.recipe] = techs_of_recipe[e.recipe] or {}
			table.insert(techs_of_recipe[e.recipe], tname)
		end
	end
end
local makers = {}   -- item -> recipes that make it
for rname, r in pairs(data.raw.recipe) do
	for _, res in pairs(r.results or {}) do
		makers[res.name] = makers[res.name] or {}
		table.insert(makers[res.name], rname)
	end
end
--- issue #505: a raw ore of the map veins (163's FORK_ORE_VEINS, the mixes of prototypes/data/ore-mixes.lua) comes from
--- the start on Nauvis, else with the reach technology of each planet that has it
local vein_techs = {}
for _, m in pairs(require("prototypes.data.ore-mixes").mixes) do
	if not FORK_ORE_VEINS.dropped[m.name] then
		for _, d in pairs(m.dimensions) do
			if FORK_ORE_VEINS.planets[d] then
				local fewer = FORK_CLASSIC_ORES and FORK_ORE_VEINS.classic_fewer[m.name] or {}
				for _, role in pairs({ "primary", "secondary", "between", "sporadic" }) do
					if not fewer[m[role]] then
						local raw = FORK_ORE_VEINS.raw_of(m[role])
						local t = vein_techs[raw] or {}
						if d == "OW" then t.start = true else t[FORK_ORE_VEINS.techs[d]] = true end
						vein_techs[raw] = t
					end
				end
			end
		end
	end
end
--- the technologies that give an item (nil: it is there from the start)
local function item_techs(name)
	local vt = vein_techs[name]
	if vt and vt.start then return nil end
	local out = {}
	for t in pairs(vt or {}) do out[#out + 1] = t end
	for _, rname in pairs(makers[name] or {}) do
		local r = data.raw.recipe[rname]   -- nil: removed since (issue #223's raw ore smelting)
		if r and r.enabled ~= false and not r.hidden then return nil end
		if r then
			for _, t in pairs(techs_of_recipe[rname] or {}) do out[#out + 1] = t end
		end
	end
	return out
end
local machine_techs_cache = {}
--- the technologies that give a machine of a category (nil: one is there from the start)
local function machine_techs(category)
	if machine_techs_cache[category] ~= nil then return machine_techs_cache[category] or nil end
	local out = {}
	for _, kind in pairs({ "assembling-machine", "furnace" }) do
		for ename, e in pairs(data.raw[kind] or {}) do
			for _, c in pairs((FORK_MACHINES_NOT_FIRST or {})[ename] and {} or e.crafting_categories or {}) do
				if c == category then
					for iname, it in pairs(data.raw.item) do
						if it.place_result == ename then
							local t = item_techs(iname)
							if t == nil then
								machine_techs_cache[category] = false
								return nil
							end
							for _, x in pairs(t) do out[#out + 1] = x end
						end
					end
				end
			end
		end
	end
	--- (issue #446: FORK_MACHINES_NOT_FIRST of 101, the high pressure steam machines, are upgrades that never come first)
	--- issue #449: the MV machines run the LV extruder and laser engraver categories too (101's
	--- fork_lv_machine_categories, applied in 199 after this file)
	local base = category:match("^lv%-(.+)$")
	if base == "extruder-recipes" or base == "laser-engraver-recipes" then
		local t = machine_techs("mv-" .. base)
		if t == nil then
			machine_techs_cache[category] = false
			return nil
		end
		for _, x in pairs(t) do out[#out + 1] = x end
	end
	machine_techs_cache[category] = out
	return out
end
--- issue #373: recipes of a machine that 159 makes later (the chemical dehydrators) wait for 161, which calls
--- FORK_ORE_CHAIN.unlock_after_159 (after 159's machines and 164's moves): recipe -> its inputs
local after_159 = {}
local function waits_for_159(category) return category:match("%-dehydrator%-recipes$") ~= nil end
--- unlock a recipe after its machine and its inputs (each a list of technologies, nil = there from the start)
local function unlock_after(name, groups)
	local g = {}
	for _, x in pairs(groups) do
		if x ~= nil and x ~= false then
			if #x == 0 then
				log("FORK-ORE-CHAIN: nothing gives an input of " .. name)
				return
			end
			g[#g + 1] = x
		end
	end
	local r = data.raw.recipe[name]
	if #g == 0 then
		r.enabled = true
		return true
	end
	local tech = after_all(g)
	if tech then
		fork_add_unlock(tech, name)
		techs_of_recipe[name] = { tech }
	else
		log("FORK-ORE-CHAIN: no technology for " .. name)
	end
	return tech   -- issue #227: nil when nothing unlocks it (158 falls back to the latest of the groups)
end
local function add_item(name, sub, order, extra)
	local it = { type = "item", name = name, icon = P .. name .. ".png", icon_size = 32, subgroup = sub,
		order = order, stack_size = 64 }
	for k, v in pairs(extra or {}) do it[k] = v end
	data:extend({ it })
	makers[name] = makers[name] or {}
end
local function made(rname)
	local r = data.raw.recipe[rname]
	for _, res in pairs(r.results or {}) do
		makers[res.name] = makers[res.name] or {}
		table.insert(makers[res.name], rname)
	end
	return rname
end
local function sub_of(name, default)
	local it = data.raw.item[name]
	return it and it.subgroup or default
end
--- issue #203: the O1 recipes of the ores whose chain replaces no recipe, in the order of the chain's steps
for _, name in pairs(o1_late) do
	local r = data.raw.recipe[name]
	unlock_after(name, { machine_techs(fork_category(r)), item_techs(r.ingredients[1].name) })
end
--- issue #363: the bath recipes of the ores unlocked late, and the LV decompositions of new ores' own dusts
for _, b in pairs(bath_late) do
	unlock_after(b[1], { bath_techs, techs_of_recipe[b[2]], b[3] or false })
end
for x, o in pairs(NEW_ORES) do
	local name = decompose_of[o.dust]
	if name and waits_for_159(fork_category(data.raw.recipe[name])) then
		after_159[name] = { o.dust }
	elseif name and #tech_list(name) == 0 and fork_category(data.raw.recipe[name]):sub(1, 3) == "lv-" then
		unlock_after(name, { machine_techs(fork_category(data.raw.recipe[name])), item_techs(o.dust) })
	end
end
--- the decompositions GT runs at MV (andradite, pyrite, malachite, uvarovite; issues #207, #223): after the MV
--- electrolyzer and their dust
for d, name in pairs(decompose_of) do
	if fork_category(data.raw.recipe[name]):sub(1, 3) ~= "lv-" then
		unlock_after(name, { machine_techs(fork_category(data.raw.recipe[name])), item_techs(d) })
	end
end

--- issue #373: GT++'s fluorite (F) decomposes only in this chemical dehydrator recipe (MaterialGenerator.java:278-294):
--- 37 dusts and 8000 sulfuric acid -> 15 gypsum, silver (10 %), 2 gold (10 %), tin (30 %), 2 copper (20 %) and 16000
--- hydrofluoric acid; 10 min at HV (240 EU/t)
do
	local name = made(recipe{ name = "fluorite-f-dust-dehydration", category = "hv-dehydrator-recipes", time = 600 * HV_SPEED,
		main = "gypsum", ingredients = { item("fluorite-f-dust", 37), fluid("sulfuric-acid", 800) },
		results = { item("gypsum", 15), item("silver-dust", 1, 0.1), item("gold-dust", 2, 0.1), item("tin-dust", 1, 0.3),
			item("copper-dust", 2, 0.2), fluid("hydrofluoric-acid", 1600) } })
	after_159[name] = { "fluorite-f-dust" }   -- (sulfuric acid comes long before: HV)
end
--- issue #207: GT's use of the garnet minerals (BauxiteRefineChain.java:230-324): a dust and 1 nitric acid (GT 10 L) ->
--- 1 sluice juice and six dusts by chance, 2.25 s at MV. For pyrope and almandine it is GT's only use.
local GARNET_SLUICE = {
	{ "pyrope-dust", { { "alumina", 0.5 }, { "magnesia", 0.4 }, { "silver-dust", 0.03 }, { "iron-dust", 0.03 },
		{ "calcite", 0.03 }, { "vanadium-dust", 0.02 } } },
	{ "almandine-dust", { { "alumina", 0.5 }, { "iron-dust", 0.4 }, { "gold-dust", 0.03 }, { "calcite", 0.03 },
		{ "chromium-dust", 0.02 }, { "vanadium-dust", 0.02 } } },
	{ "spessartine-dust", { { "alumina", 0.5 }, { "pyrolusite-dust", 0.4 }, { "iron-dust", 0.03 }, { "calcite", 0.03 },
		{ "magnesium", 0.03 }, { "tantalum-dust", 0.02 } } },
	{ "andradite-dust", { { "quicklime", 0.5 }, { "iron-dust", 0.4 }, { "alumina", 0.03 }, { "gold-dust", 0.03 },
		{ "vanadium-dust", 0.02 }, { "rutile-dust", 0.06 } } },
	{ "uvarovite-dust", { { "quicklime", 0.5 }, { "chromium-dust", 0.1 }, { "iron-dust", 0.03 }, { "silver-dust", 0.03 },
		{ "alumina", 0.02 }, { "manganese-dust", 0.02 } } },
	{ "grossular-dust", { { "quicklime", 0.5 }, { "alumina", 0.4 }, { "iron-dust", 0.03 }, { "gold-dust", 0.03 },
		{ "calcite", 0.03 }, { "vanadium-dust", 0.02 } } },
}
for _, g in pairs(GARNET_SLUICE) do
	local results = {}
	for _, o in pairs(g[2]) do results[#results + 1] = item(o[1], 1, o[2]) end
	results[#results + 1] = fluid("sluice-juice", 1)
	local name = made(recipe{ name = g[1] .. "-with-nitric-acid", category = "mv-centrifuge-recipes", time = 2.25 * MV_SPEED,
		main = g[2][1][1], ingredients = { item(g[1]), fluid("nitric-acid", 1) }, results = results })
	unlock_after(name, { machine_techs("mv-centrifuge-recipes"), item_techs(g[1]), item_techs("nitric-acid") })
end

local the_ores = {}
for x in pairs(ORE_CHAIN) do
	if data.raw.recipe["purified-" .. x] then the_ores[#the_ores + 1] = x end
end
table.sort(the_ores)

--------------------------------------------------------------------------------
--- PHASE O3 (issue #187): GTNH's Electromagnetic Separator (OP/ProcessingDust.java:406-449). The pure dust of an ore
--- tagged GOLD, IRON or NEODYMIUM (MaterialsInit.java; appendix B, column EM separator) -> its dust, a small dust of the
--- metal at 40 % and a nugget of it at 20 %, 20 s (GT 400 ticks, 24 EU/t). The small dusts and nuggets are new (decision
--- on #187): 4 small dusts make a dust at the crafting table (GT's shapeless recipe) and, since #635, in the packager, 9 nuggets an ingot in the alloy smelter with the mold (GT ProcessingNugget.java:47-55, 10 s).
--------------------------------------------------------------------------------
local EMS_TAG = {
	["vanadium-magnetite"] = "gold",
	tin = "iron", ilmenite = "iron", nickel = "iron", pentlandite = "iron", chromite = "iron", bornite = "iron",
	bastnasite = "neodymium", monazite = "neodymium",
}
for x, o in pairs(NEW_ORES) do EMS_TAG[x] = o.ems or EMS_TAG[x] end   -- issue #363
local EMS_CAT = "lv-electromagnetic-separator-recipes"
for _, m in pairs({ "gold", "iron", "neodymium" }) do
	local dust, ingot = m .. "-dust", m .. "-ingot"
	local small, nugget = "small-pile-of-" .. m .. "-dust", m .. "-nugget"
	add_item(small, sub_of(dust, "subgroup-macerator-dust"), "z-" .. small)
	add_item(nugget, sub_of(ingot, "subgroup-smelting"), "z-" .. nugget)
end
local separations = 0
for _, x in pairs(the_ores) do
	local m = EMS_TAG[x]
	if m then
		local ore, pure = ORE_CHAIN[x], "pure-" .. x .. "-dust"
		local name = made(recipe{ name = "separating-" .. pure, category = EMS_CAT, time = 20, main = ore.dust,
			ingredients = { item(pure) },
			results = { item(ore.dust), item("small-pile-of-" .. m .. "-dust", 1, 0.4), item(m .. "-nugget", 1, 0.2) } })
		unlock_after(name, { machine_techs(EMS_CAT), techs_of_recipe[pure] })
		separations = separations + 1
	end
end
for _, m in pairs({ "gold", "iron", "neodymium" }) do
	local small, nugget = "small-pile-of-" .. m .. "-dust", m .. "-nugget"
	local name = made(recipe{ name = m .. "-dust-from-small-piles", category = "crafting", time = 0.5, main = m .. "-dust",
		ingredients = { item(small, 4) }, results = { item(m .. "-dust") } })
	unlock_after(name, { item_techs(small) })
	if data.raw.item[m .. "-ingot"] then
		--- in the alloy smelter's row (the ingot's row is in the Material parts tab, which has items only)
		name = made(recipe{ name = m .. "-ingot-from-nuggets", category = "lv-alloy-smelter-recipes", time = 10,
			subgroup = "subgroup-lv-alloy-smelter-recipes", main = m .. "-ingot", ingredients = { item(nugget, 9), item("mold") },
			results = { item(m .. "-ingot"), item("mold") } })
		unlock_after(name, { machine_techs("lv-alloy-smelter-recipes"), item_techs(nugget), item_techs("mold") })
	end
end
log("FORK-ORE-CHAIN: " .. separations .. " electromagnetic separator recipes")

--------------------------------------------------------------------------------
--- PHASE O4 (issue #188), 1: the gems. GT's grades (chipped, flawed, gem, flawless, exquisite) for the gem ores of the
--- sifter (OP/ProcessingCrushedOre.java:80-122), new items where Gregtorio had none (decision on #188; diamond had
--- them), and the gems Gregtorio lacked (apatite, tricalcium phosphate, lazurite, sodalite, monazite: their "gem" was
--- the dust; named <x>-gem, an item "monazite" is in a draft recipe of the monazite line). Uses as GT's
--- (OP/ProcessingGem.java, ProcessingLens.java):
---   forge hammer        exquisite -> 2 flawless -> 2 gems -> 2 flawed -> 2 chipped (3.2 s)
---   implosion           3 chipped -> flawed, 3 flawed -> gem, 3 gems -> flawless, 3 flawless -> exquisite, with an
---                       explosive (GT: 8 TNT, Gregtorio's iridium plate takes one explosive for GT's 8) (1 s)
---                       and 2 tiny piles of dark ash (issue #193)
---   lathe               exquisite -> 3 lenses + a dust for GT's gem lenses: ruby, emerald, diamond (2 min; the
---                       emerald and diamond lens are new, issue #193)
---   laser engraver      3 chipped -> flawed (30 s, LV), 3 flawed -> gem (30 s, MV), 3 gems -> flawless (60 s, HV),
---                       3 flawless -> exquisite (2 min, EV), with a lens of the gem's colour that stays (issue #193):
---                       red the ruby lens (ruby), green the emerald lens (emerald, monazite), white the diamond lens
---                       (diamond, nether quartz); issues #328 and #370: cyan the green sapphire lens (apatite,
---                       lazurite, green sapphire) and blue the sapphire lens (sodalite, lapis, sapphire), GT's lenses
---                       (#325's apatite and lapis lens before); issue #332: orange the amber lens (amber, topaz).
---                       Certus quartz (GT: light gray) has no lens of its colour in Gregtorio: no
---                       engraver steps for it. Gregtorio's laser engraver
---                       starts at MV: the LV step is in the MV category with its LV time (an MV engraver runs it
---                       twice as fast, as GT's overclock)
---   macerator           the grades back into dust: chipped 1 small pile, flawed 2 small piles of the gem's dust
---                       (new, issue #193; 4 make a dust at the crafting table), flawless 2, exquisite 4 dusts; the new
---                       gems -> 1 dust. Times scaled from Gregtorio's diamond (2.8 s per gem)
--- Dark ash (GT's AshDark, issue #193): 9 tiny piles make a dust at the crafting table, the dust -> carbon in the
--- electrolyzer (GT's electrolyzer recipe of the material, carbon's 6 protons x 2 ticks).
--------------------------------------------------------------------------------
local GEMS = {
	--  ore                         gem item                    table       crystallisable (autoclave)
	{ "ruby",                 "ruby",                     "precious", false },
	{ "emerald",              "emerald",                  "precious", false },
	{ "diamond",              "diamond",                  "precious", false },
	{ "nether-quartz",        "nether-quartz",            "default",  true },
	{ "certus-quartz",        "certus-quartz",            "default",  true },
	{ "apatite",              "apatite-gem",              "default",  true },
	{ "tricalcium-phosphate", "tricalcium-phosphate-gem", "default",  false },
	{ "lazurite",             "lazurite-gem",             "default",  true },
	{ "lapis",                "lapis-lazuli",             "default",  true },
	{ "sodalite",             "sodalite-gem",             "default",  true },
	{ "monazite",             "monazite-gem",             "default",  true },
	--- issue #332: the Twilight Forest's gems (160), GT's precious table (ProcessingCrushedOre.java:91); amber before
	--- topaz, whose engraver steps take the amber lens
	{ "amber",                "amber-gem",                "precious", false },
	{ "topaz",                "topaz-gem",                "precious", false },
	--- issue #364: the sapphire vein's gems (160), GT's precious table
	{ "sapphire",             "sapphire-gem",             "precious", false },
	{ "green-sapphire",       "green-sapphire-gem",       "precious", false },
	--- issue #363: the gems of the Twilight Forest's olivine vein and small ores (160); GT's precious table for all but
	--- jade (ProcessingCrushedOre.java:91; spinel is GT's FoolsRuby), jade crystallisable
	{ "olivine",              "olivine-gem",              "precious", false },
	{ "tanzanite",            "tanzanite-gem",            "precious", false },
	{ "amethyst",             "amethyst-gem",             "precious", false },
	{ "opal",                 "opal-gem",                 "precious", false },
	{ "jasper",               "jasper-gem",               "precious", false },
	{ "blue-topaz",           "blue-topaz-gem",           "precious", false },
	{ "spinel",               "spinel-gem",               "precious", false },
	{ "jade",                 "jade-gem",                 "default",  true },
	--- issue #373: bartworks' gem ores of Ross128b and Ross128ba (160), bartworks' sifter (GemLoader.java:74-85)
	{ "bismutite",                  "bismutite-gem",                  "bartworks", false },
	{ "olenite",                    "olenite-gem",                    "bartworks", false },
	{ "fluor-buergerite",           "fluor-buergerite-gem",           "bartworks", false },
	{ "chromo-alumino-povondraite", "chromo-alumino-povondraite-gem", "bartworks", false },
	{ "vanadio-oxy-dravite",        "vanadio-oxy-dravite-gem",        "bartworks", false },
	{ "forsterite",                 "forsterite-gem",                 "bartworks", false },
	{ "fayalite",                   "fayalite-gem",                   "bartworks", false },
	{ "hedenbergite",               "hedenbergite-gem",               "bartworks", false },
	{ "red-zircon",                 "red-zircon-gem",                 "bartworks", false },
	{ "tiberium",                   "tiberium-gem",                   "bartworks", false },
	{ "bartimaeusnek",              "bartimaeusnek-gem",              "bartworks", false },
	{ "prasiolite",                 "prasiolite-gem",                 "bartworks", false },
	{ "fluorspar",                  "fluorspar-gem",                  "bartworks", false },
	--- issue #373: Neper's gems (GT's default table; dilithium crystallises in the autoclave)
	{ "dilithium",                  "dilithium-gem",                  "default",   true },
	{ "vinteum",                    "vinteum-gem",                    "default",   false },
}
--- GT's sifter tables: exquisite, flawless, gem, flawed, chipped, dust (ProcessingCrushedOre.java:90-120)
local SIFT = { precious = { 0.03, 0.12, 0.45, 0.14, 0.28, 0.35 }, default = { 0.01, 0.04, 0.15, 0.20, 0.40, 0.50 },
	bartworks = { 0.02, 0.10, 0.25, 0.20, 0.40, 0.50 } }   -- issue #373: bartworks' GemLoader.java:82
local GRADES = { "chipped", "flawed", "gem", "flawless", "exquisite" }
--- dusts (count, or small piles for the two lower grades)
local MACERATE = { chipped = { 1, small = true }, flawed = { 2, small = true }, gem = { 1 }, flawless = { 2 }, exquisite = { 4 } }
--- the lenses the lathe makes from an exquisite gem (GT: the gems whose material keeps the lens prefix)
--- issue #205: the red and yellow garnet lens (GT's GarnetRed and GarnetYellow keep the lens prefix)
--- issue #370 (maintainer's decision, replaces #325's apatite and lapis lens): GTNH's cyan and blue lens of the wafer
--- engraving, the green sapphire and the sapphire lens (GT has no apatite or lapis lens: removeOrePrefix(lens))
--- issue #332: the orange lens from amber (GT cuts it from amber or topaz; the amber vein is the larger source)
--- issue #363: the colours Gregtorio had no lens of, now that their gems exist: lime (olivine; GT++'s dehydrator coil
--- wires of 159 take it instead of the emerald lens), purple (tanzanite) and pink (amethyst)
local LENS = { ruby = "ruby-lens", emerald = "emerald-lens", diamond = "diamond-lens", ["red-garnet"] = "red-garnet-lens",
	["yellow-garnet"] = "yellow-garnet-lens", sapphire = "sapphire-lens", ["green-sapphire"] = "green-sapphire-lens",
	amber = "amber-lens",
	olivine = "olivine-lens", tanzanite = "tanzanite-lens", amethyst = "amethyst-lens" }
--- the lens of the gem's colour for the laser engraver (MaterialsInit.java setColor; GT takes any lens of the colour)
--- (issue #205: quartzite white, red garnet red, yellow garnet yellow; tricalcium phosphate, yellow, gets the yellow garnet
--- lens after the byproduct gems below)
local ENGRAVER_LENS = { ruby = "ruby-lens", emerald = "emerald-lens", monazite = "emerald-lens",
	diamond = "diamond-lens", ["nether-quartz"] = "diamond-lens", quartzite = "diamond-lens", ["red-garnet"] = "ruby-lens",
	["yellow-garnet"] = "yellow-garnet-lens",
	--- issues #328 and #370: cyan apatite and lazurite the green sapphire lens, blue sodalite and lapis the sapphire lens
	apatite = "green-sapphire-lens", lazurite = "green-sapphire-lens", sodalite = "sapphire-lens", lapis = "sapphire-lens",
	amber = "amber-lens", topaz = "amber-lens",   -- issue #332: orange
	--- issue #370: sapphire (GT dyeBlue) and green sapphire (dyeCyan) their own lenses
	sapphire = "sapphire-lens", ["green-sapphire"] = "green-sapphire-lens",
	--- issue #363: lime, purple and pink their own lenses; red jasper and spinel the ruby lens, blue opal and blue topaz the
	--- sapphire lens (issue #370), green jade the emerald lens
	olivine = "olivine-lens", tanzanite = "tanzanite-lens", amethyst = "amethyst-lens", jasper = "ruby-lens",
	spinel = "ruby-lens", opal = "sapphire-lens", ["blue-topaz"] = "sapphire-lens", jade = "emerald-lens",
	--- issue #373: bartworks' gems engrave with every lens of their dye (GemLoader.java:209-240; the dye from their colour
	--- by BWColorUtil.getDyeFromColor): yellow bismutite and prasiolite, cyan chromo-alumino-povondraite and
	--- vanadio-oxy-dravite, white forsterite, green hedenbergite, tiberium and BArTiMaEuSNeK, red red zircon and fluorspar;
	--- olenite (light gray), fluor-buergerite and fayalite (black) have no lens of their colour in the mod
	bismutite = "yellow-garnet-lens", prasiolite = "yellow-garnet-lens", ["chromo-alumino-povondraite"] = "green-sapphire-lens",
	["vanadio-oxy-dravite"] = "green-sapphire-lens", forsterite = "diamond-lens", hedenbergite = "emerald-lens",
	tiberium = "emerald-lens", bartimaeusnek = "emerald-lens", ["red-zircon"] = "ruby-lens", fluorspar = "ruby-lens",
	--- issue #373: white dilithium the diamond lens (light blue vinteum has no lens of its colour in the mod)
	dilithium = "diamond-lens" }
--- grade -> the engraver category and time of the step up (GT tier: LV, MV, HV, EV; time x the tier's speed; issue #449:
--- the chipped step in the LV engraver's category, 101)
local ENGRAVE = { chipped = { "lv-laser-engraver-recipes", 30 }, flawed = { "mv-laser-engraver-recipes", 60 },
	gem = { "hv-laser-engraver-recipes", 240 }, flawless = { "ev-laser-engraver-recipes", 960 } }

--- issue #193: GT's dark ash, the implosion's waste
local DARK_TINY, DARK_DUST = "tiny-pile-of-dark-ash-dust", "dark-ash-dust"
add_item(DARK_TINY, "subgroup-macerator-dust", "z-dark-ash-a")
add_item(DARK_DUST, "subgroup-macerator-dust", "z-dark-ash-b")
for _, lens in pairs({ "emerald-lens", "diamond-lens", "red-garnet-lens", "yellow-garnet-lens", "sapphire-lens", "green-sapphire-lens",
	"amber-lens", "olivine-lens", "tanzanite-lens", "amethyst-lens" }) do
	if not data.raw.item[lens] then add_item(lens, sub_of("ruby-lens", "subgroup-lv-lathe-recipes"), "z-" .. lens) end
end

local function macerates(name)
	for rname, r in pairs(data.raw.recipe) do
		if fork_category(r):match("%-macerator%-recipes$") and r.ingredients and #r.ingredients == 1
			and r.ingredients[1].name == name then return rname end
	end
end

--- issue #205: unlock now, or (pending given) later, when every input has a producer (grades that only their own
--- recipes make)
local function later(pending, name, groups)
	if pending then pending[#pending + 1] = { name, groups } else unlock_after(name, groups()) end
end
--- unlock the pending recipes in the order their inputs get a producer
local function unlock_pending(pending)
	local progress = true
	while progress and #pending > 0 do
		progress = false
		local rest = {}
		for _, p in pairs(pending) do
			local ready = true
			for _, g in pairs(p[2]()) do
				if g ~= nil and g ~= false and #g == 0 then ready = false end
			end
			if ready then
				unlock_after(p[1], p[2]())
				progress = true
			else
				rest[#rest + 1] = p
			end
		end
		pending = rest
	end
	for _, p in pairs(pending) do unlock_after(p[1], p[2]()) end   -- logs what nothing gives
end

--- the laser engraver steps of a gem's grades with a lens of its colour, which stays (150 moves it from ingredient and
--- result into the engraver's lens slot, issue #316); returns the number of recipes
local function engrave(grade, lens, pending)
	local n = 0
	for i, k in pairs(GRADES) do
		local up = GRADES[i + 1]
		if up then
			local e = ENGRAVE[k]
			local name = made(recipe{ name = "engraving-" .. grade[k] .. "-to-" .. up, category = e[1], time = e[2],
				main = grade[up], ingredients = { item(grade[k], 3), item(lens) }, results = { item(grade[up]), item(lens) } })
			later(pending, name, function() return { machine_techs(e[1]), item_techs(grade[k]), item_techs(lens) } end)
			n = n + 1
		end
	end
	return n
end

--- the grades of a gem material x (grade: its chipped, flawed, gem, flawless and exquisite items) and its dust: the
--- small piles, the lathe's lens, forge hammer, implosion, laser engraver and macerator steps; returns the number of recipes
local function gem_grades(x, grade, dust, pending)
	local n = 0
	--- issue #193: the small piles of the gem's dust (from chipped and flawed gems)
	local small = "small-pile-of-" .. x .. "-dust"
	if not data.raw.item[small] then add_item(small, sub_of(dust, "subgroup-macerator-dust"), "z-" .. small) end

	local name
	--- the lens first: the engraver steps below need it (issue #348: GT's ProcessingLens.java, 1 lens and 2 dusts; only
	--- the diamond gives 3 lenses and 1 dust)
	if LENS[x] and data.raw.item[LENS[x]] then
		local lens_out = x == "diamond" and { item(LENS[x], 3), item(dust) } or { item(LENS[x], 1), item(dust, 2) }
		name = made(recipe{ name = LENS[x] .. "-from-exquisite", category = "lv-lathe-recipes", time = 120, main = LENS[x],
			ingredients = { item(grade.exquisite) }, results = lens_out })
		later(pending, name, function() return { machine_techs("lv-lathe-recipes"), item_techs(grade.exquisite) } end)
		n = n + 1
	end

	--- the grades into each other and back into dust
	for i, k in pairs(GRADES) do
		local up, down = GRADES[i + 1], GRADES[i - 1]
		if down then
			name = made(recipe{ name = "hammering-" .. grade[k], category = "lv-forge-hammer-recipes", time = 3.2,
				main = grade[down], ingredients = { item(grade[k]) }, results = { item(grade[down], 2) } })
			later(pending, name, function() return { machine_techs("lv-forge-hammer-recipes"), item_techs(grade[k]) } end)
			n = n + 1
		end
		if up then
			name = made(recipe{ name = "implosion-" .. grade[k] .. "-to-" .. up, category = "lv-implosion-compressor-recipes",
				time = 1, main = grade[up], ingredients = { item(grade[k], 3), item("explosives") },
				results = { item(grade[up]), item(DARK_TINY, 2) } })
			later(pending, name, function() return { machine_techs("lv-implosion-compressor-recipes"), item_techs(grade[k]),
				item_techs("explosives") } end)
			n = n + 1
		end
		if not macerates(grade[k]) then
			local mac = MACERATE[k]
			local out = mac.small and small or dust
			name = made(recipe{ name = grade[k] .. "-maceration", category = "lv-macerator-recipes",
				time = mac.small and 0.7 * mac[1] or 2.8 * mac[1], main = out, ingredients = { item(grade[k]) },
				results = { item(out, mac[1]) } })
			later(pending, name, function() return { machine_techs("lv-macerator-recipes"), item_techs(grade[k]) } end)
			n = n + 1
		end
	end
	name = made(recipe{ name = dust .. "-from-small-piles", category = "crafting", time = 0.5, main = dust,
		ingredients = { item(small, 4) }, results = { item(dust) } })
	later(pending, name, function() return { item_techs(small) } end)
	n = n + 1
	if ENGRAVER_LENS[x] then n = n + engrave(grade, ENGRAVER_LENS[x], pending) end
	return n
end

--- GT's lens from a plate (ProcessingLens.java; the route is explained with issue #325's lenses below)
local function plate_lens(m, gem)
	local dust, plate, lens, small = m .. "-dust", m .. "-plate", m .. "-lens", "small-pile-of-" .. m .. "-dust"
	local sub = sub_of("ruby-lens", "subgroup-lv-lathe-recipes")
	if not data.raw.item[dust] then
		add_item(dust, "subgroup-macerator-dust", "z-" .. dust)
		local name = made(recipe{ name = dust .. "-maceration", category = "lv-macerator-recipes", time = 2.8, main = dust,
			ingredients = { item(gem) }, results = { item(dust) } })
		unlock_after(name, { machine_techs("lv-macerator-recipes"), item_techs(gem) })
	end
	if not data.raw.item[plate] then add_item(plate, sub, "z-" .. plate) end
	if not data.raw.item[lens] then add_item(lens, sub, "z-" .. lens) end
	local name = made(recipe{ name = plate .. "-compressor", category = "lv-compressor-recipes", time = 15, main = plate,
		ingredients = { item(dust) }, results = { item(plate) } })
	unlock_after(name, { machine_techs("lv-compressor-recipes"), item_techs(dust) })
	local out = { item(lens) }
	if data.raw.item[small] then out[2] = item(small) end
	name = made(recipe{ name = lens .. "-from-plate", category = "mv-lathe-recipes", time = 60 * MV_SPEED, main = lens,
		ingredients = { item(plate) }, results = out })
	unlock_after(name, { machine_techs("mv-lathe-recipes"), item_techs(plate) })
end
--- issue #370: the sapphire and green sapphire lens from a plate before the gem steps, whose cyan and blue engraving
--- (Laser Engraver) and the RAM wafer (Advanced Integrated Circuits) come long before an exquisite sapphire
plate_lens("sapphire", "sapphire-gem")
plate_lens("green-sapphire", "green-sapphire-gem")
--- issue #373: and the yellow garnet lens (yellow bismutite and prasiolite of Ross128 engrave with it)
plate_lens("yellow-garnet")

--- PHASE O4, 2: the autoclave grows the gem from impure and pure dust of the crystallisable ores
--- (OP/ProcessingDust.java:450-479): 200 L water (here 20) 90 % / 95 % in 100 s, 100 L distilled water (10)
--- 95 % / 100 % in 75 s. GT's third variant with molten Void is not made: 137-fork-endgame-materials.lua
--- removed void metal (a Thaumcraft material) on purpose (issue #193). Returns the number of recipes.
local function autoclave_dusts(x, gem)
	local n = 0
	for _, d in pairs({ { "impure-" .. x .. "-dust", 0.9, 0.95 }, { "pure-" .. x .. "-dust", 0.95, 1 } }) do
		for _, w in pairs({ { "water", 20, 100, d[2], "" }, { "distilled-water", 10, 75, d[3], "-distilled-water" } }) do
			local name = made(recipe{ name = "autoclave-" .. d[1] .. w[5], category = "lv-autoclave-recipes", time = w[3],
				main = gem, ingredients = { item(d[1]), fluid(w[1], w[2]) },
				results = { item(gem, 1, w[4] < 1 and w[4] or nil) } })
			unlock_after(name, { machine_techs("lv-autoclave-recipes"), item_techs(d[1]) })
			n = n + 1
		end
	end
	return n
end

local gem_recipes = 0
for _, g in pairs(GEMS) do
	local x, gem, tbl = g[1], g[2], g[3]
	local ore = ORE_CHAIN[x]
	local purified = "purified-" .. x
	if ore and data.raw.recipe[purified] then
		local grade = { gem = gem }
		for _, k in pairs({ "chipped", "flawed", "flawless", "exquisite" }) do grade[k] = k .. "-" .. x end
		local sub = sub_of(gem, sub_of(ore.dust, "subgroup-macerator-dust"))
		if not data.raw.item[gem] then
			add_item(gem, sub, "z-" .. x .. "-c")
		end
		for i, k in pairs({ "chipped", "flawed", "flawless", "exquisite" }) do
			if not data.raw.item[grade[k]] then add_item(grade[k], sub, "z-" .. x .. "-" .. ({ "a", "b", "d", "e" })[i]) end
		end

		--- the sifter (diamond's recipe of upstream sifts crushed diamond: GT sifts the purified ore)
		local chances = SIFT[tbl]
		local name = (x == "diamond" and data.raw.recipe["diamond-sifter"]) and "diamond-sifter" or ("sifting-" .. purified)
		if name == "diamond-sifter" then data.raw.recipe[name] = nil end
		recipe{ name = name, category = "lv-sifter-recipes", time = 40, main = gem, ingredients = { item(purified) },
			results = { item(grade.exquisite, 1, chances[1]), item(grade.flawless, 1, chances[2]), item(gem, 1, chances[3]),
				item(grade.flawed, 1, chances[4]), item(grade.chipped, 1, chances[5]), item(ore.dust, 1, chances[6]) } }
		made(name)
		unlock_after(name, { machine_techs("lv-sifter-recipes"), techs_of_recipe[purified] })
		gem_recipes = gem_recipes + 1

		gem_recipes = gem_recipes + gem_grades(x, grade, ore.dust)
		if g[4] then gem_recipes = gem_recipes + autoclave_dusts(x, gem) end
	end
end
do
	local name = made(recipe{ name = DARK_DUST .. "-from-tiny-piles", category = "crafting", time = 0.5, main = DARK_DUST,
		ingredients = { item(DARK_TINY, 9) }, results = { item(DARK_DUST) } })
	unlock_after(name, { item_techs(DARK_TINY) })
	name = made(recipe{ name = DARK_DUST .. "-electrolysis", category = "lv-electrolyzer-recipes", time = 0.6, main = "carbon",
		ingredients = { item(DARK_DUST) }, results = { item("carbon") } })
	unlock_after(name, { machine_techs("lv-electrolyzer-recipes"), item_techs(DARK_DUST) })
end
log("FORK-ORE-CHAIN: " .. gem_recipes .. " gem recipes (sifter, grades, lenses, engraver, autoclave)")

--------------------------------------------------------------------------------
--- Issue #205, 1: GT's gems of four byproduct materials Gregtorio had as dusts only (MaterialsInit.java addGemItems:
--- Lignite, Quartzite, GarnetRed, GarnetYellow), with GT's grades: the raw ore macerator gives them (part 3), their
--- recipes follow it (end of the file). Lignite coal burns like lignite dust (GTProxy.java:380-391: gem and dust 1200
--- ticks, a small pile 375).
--------------------------------------------------------------------------------
local BYPRODUCT_GEMS = {
	--  material          dust                  gem
	{ "lignite",       "lignite-dust",       "lignite-gem" },
	{ "quartzite",     "quartzite-dust",     "quartzite-gem" },
	{ "red-garnet",    "red-garnet-dust",    "red-garnet-gem" },
	{ "yellow-garnet", "yellow-garnet-dust", "yellow-garnet-gem" },
}
for _, g in pairs(BYPRODUCT_GEMS) do
	local sub = sub_of(g[2], "subgroup-macerator-dust")
	local dust = data.raw.item[g[2]]
	add_item(g[3], sub, "z-" .. g[1] .. "-c", dust.fuel_value and { fuel_categories = dust.fuel_categories,
		fuel_value = dust.fuel_value } or nil)
	for i, k in pairs({ "chipped", "flawed", "flawless", "exquisite" }) do
		add_item(k .. "-" .. g[1], sub, "z-" .. g[1] .. "-" .. ({ "a", "b", "d", "e" })[i])
	end
end

--------------------------------------------------------------------------------
--- PHASE O4, 3: forge hammer crushing (OP/ProcessingRawOre.java:201-212, ProcessingDirty.java:43-49,
--- ProcessingPure.java:163-168, ProcessingCrushedOre.java:37-44): raw ore -> crushed ore (GT's ore multiplier, half
--- of the macerator's), crushed -> impure dust, purified -> pure dust, centrifuged -> dust, each 10 ticks (0.5 s), in
--- every forge hammer (the steam one runs the LV category too). No byproducts, as in GT.
--- Issue #202: GTNH's raw ore recipes for every raw ore with a macerator recipe to a crushed item
--- (OP/ProcessingRawOre.java registerStandardOreRecipes; bornite: bartworks RawOreLoader.java), the ore multiplier is
--- GT's (07): the forge hammer gives the multiplier x the crushed ore, or x the gem where GT's material has one
--- (FORK_ORE_HAMMER_GEM); the macerator 2 x the multiplier crushed ores and the first of GT's byproducts at 5 % x GT's
--- byproduct multiplier (an ore without byproducts: its own dust), as a gem where GT's byproduct material has one and
--- Gregtorio the item (lignite, quartzite and the garnets have none here: their dust), platinum group dusts as the
--- platinum line's powders (#199); GT's stone dust is left out (phase O1). Hammer recipes are named after the raw ore.
--- FORK_ORE_HAMMER_SKIP: raw ores without them on purpose, with the reason (devcheck fails for any other).
--------------------------------------------------------------------------------
FORK_ORE_HAMMER_SKIP = {
}
FORK_ORE_HAMMER_GEM = {
	["raw-coal"] = "coal", ["raw-ruby"] = "ruby", ["raw-emerald"] = "emerald", ["raw-diamond"] = "diamond",
	["raw-lapis"] = "lapis-lazuli", ["raw-lazurite"] = "lazurite-gem", ["raw-sodalite"] = "sodalite-gem",
	["raw-apatite"] = "apatite-gem", ["raw-certus-quartz"] = "certus-quartz", ["raw-nether-quartz"] = "nether-quartz",
	["raw-monazite"] = "monazite-gem", ["raw-tricalcium-phosphate"] = "tricalcium-phosphate-gem",
	["raw-amber"] = "amber-gem", ["raw-topaz"] = "topaz-gem",   -- issue #332
	["raw-sapphire"] = "sapphire-gem", ["raw-green-sapphire"] = "green-sapphire-gem",   -- issue #364
	["raw-lignite"] = "lignite-gem",   -- issue #363
	["raw-red-garnet"] = "red-garnet-gem", ["raw-yellow-garnet"] = "yellow-garnet-gem",
	["raw-olivine"] = "olivine-gem",
	["raw-tanzanite"] = "tanzanite-gem",
	["raw-amethyst"] = "amethyst-gem",
	["raw-opal"] = "opal-gem",
	["raw-jasper"] = "jasper-gem",
	["raw-blue-topaz"] = "blue-topaz-gem",
	["raw-spinel"] = "spinel-gem",
	["raw-jade"] = "jade-gem",
	--- issue #373: bartworks' gem ores (RawOreLoader.java: the forge hammer gives the gem)
	["raw-bismutite"] = "bismutite-gem", ["raw-olenite"] = "olenite-gem", ["raw-fluor-buergerite"] = "fluor-buergerite-gem",
	["raw-chromo-alumino-povondraite"] = "chromo-alumino-povondraite-gem",
	["raw-vanadio-oxy-dravite"] = "vanadio-oxy-dravite-gem", ["raw-forsterite"] = "forsterite-gem",
	["raw-fayalite"] = "fayalite-gem", ["raw-hedenbergite"] = "hedenbergite-gem", ["raw-red-zircon"] = "red-zircon-gem",
	["raw-tiberium"] = "tiberium-gem", ["raw-bartimaeusnek"] = "bartimaeusnek-gem", ["raw-prasiolite"] = "prasiolite-gem",
	["raw-fluorspar"] = "fluorspar-gem",
	["raw-dilithium"] = "dilithium-gem", ["raw-vinteum"] = "vinteum-gem",   -- issue #373: Neper's gems
	["raw-quartzite"] = "quartzite-gem",   -- issue #496
}
--- issue #373: GT++'s ores have no forge hammer recipe for the raw ore (RecipeGenOre.java registers it for the ore block
--- only, which Gregtorio has none of)
for _, x in pairs({ "agardite-cd", "agardite-la", "agardite-nd", "agardite-y", "alburnite", "barite-ra", "cerite", "crocoite", "cryolite-f", "demicheleite-br", "florencite", "fluorcaphite", "gadolinite-ce", "gadolinite-y", "geikielite", "hibonite", "honeaite", "irarsite", "kashinite", "lafossaite", "lanthanite-ce", "lanthanite-la", "lautarite", "lepersonnite", "miessiite", "nichromite", "perroudite", "polycrase", "samarskite-y", "samarskite-yb", "titanite", "xenotime", "yttrialite", "yttrocerite", "zimbabweite", "zircon", "zirconolite", "zirkelite", "fluorite-f", "runite" }) do
	FORK_ORE_HAMMER_SKIP["raw-" .. x] = "GT++ ore: RecipeGenOre.java hammers the ore block, not the raw ore (issue #373)"
end
--- the first byproduct of the ores ORE_CHAIN leaves out (GT Platinum: Nickel; GT Palladium: none, its own dust)
local RAW_BYPRODUCT = { ["raw-platinum"] = "nickel-dust", ["raw-palladium"] = "palladium-dust",
	["raw-firestone-ore"] = "firestone-dust" }   -- (issue #435: GT Firestone has no byproducts: itself)
--- GT's gems of byproduct materials that Gregtorio has
local BYPRODUCT_GEM = { ["emerald-dust"] = "emerald", ["apatite"] = "apatite-gem",
	["tricalcium-phosphate"] = "tricalcium-phosphate-gem", ["lazurite-dust"] = "lazurite-gem",
	["sodalite-dust"] = "sodalite-gem", ["monazite-dust"] = "monazite-gem", ["amber-dust"] = "amber-gem",
	["topaz-dust"] = "topaz-gem",   -- issue #332
	["firestone-dust"] = "raw-firestone",   -- issue #435: Railcraft's firestone, GT's gemFirestone
	["sapphire-dust"] = "sapphire-gem", ["green-sapphire-dust"] = "green-sapphire-gem" }   -- issue #364
for _, g in pairs({ "olivine", "tanzanite", "amethyst", "opal", "jasper", "blue-topaz", "spinel", "jade" }) do BYPRODUCT_GEM[g .. "-dust"] = g .. "-gem" end   -- issue #363
for _, g in pairs(BYPRODUCT_GEMS) do BYPRODUCT_GEM[g[2]] = g[3] end   -- issue #205
--- GT's byproduct multipliers (Materials.java setByProductMultiplier; 1 for every other ore)
local BYPRODUCT_MULT = { ["raw-apatite"] = 2, ["raw-coal"] = 2, ["raw-cryolite"] = 4, ["raw-lapis"] = 4,
	["raw-sodalite"] = 4, ["raw-lazurite"] = 4, ["raw-monazite"] = 2 }
local hammered = 0
local macerated = {}
for rname, r in pairs(data.raw.recipe) do
	if fork_has_category(r, "lv-macerator-recipes") and not r.hidden and #(r.ingredients or {}) == 1 then
		local raw = r.ingredients[1].name or ""
		if raw:sub(1, 4) == "raw-" and data.raw.item[raw] and r.ingredients[1].amount == 1
			and not FORK_ORE_HAMMER_SKIP[raw] then
			for _, res in pairs(r.results or {}) do
				if (res.name or ""):sub(1, 8) == "crushed-" and data.raw.item[res.name] and res.amount then
					macerated[#macerated + 1] = { raw, res.name, math.max(1, math.floor(res.amount / 2)), rname }
				end
			end
		end
	end
end
table.sort(macerated, function(a, b) return a[4] < b[4] end)
local byproducts = 0
for _, s in pairs(macerated) do
	local out = FORK_ORE_HAMMER_GEM[s[1]] or s[2]
	local name = made(recipe{ name = "hammering-" .. s[1], category = "lv-forge-hammer-recipes", time = 0.5, main = out,
		ingredients = { item(s[1]) }, results = { item(out, s[3]) } })
	unlock_after(name, { machine_techs("lv-forge-hammer-recipes"), item_techs(s[1]) })
	hammered = hammered + 1
	local ore = ORE_CHAIN[s[1]:sub(5)]
	local byp = RAW_BYPRODUCT[s[1]] or (ore and (ore.byproducts[1] or ore.dust))
	if byp then
		byp = BYPRODUCT_GEM[byp] or byp
		local amount = 1
		if PGM_OUTPUT[byp] and data.raw.item[PGM_OUTPUT[byp]] then byp, amount = PGM_OUTPUT[byp], 2 end
		if NQ_EARTH[byp] then amount = 2 end
		local mac = data.raw.recipe[s[4]]
		table.insert(mac.results, item(byp, amount, 0.05 * (BYPRODUCT_MULT[s[1]] or 1)))
		mac.main_product = s[2]
		made(s[4])
		byproducts = byproducts + 1
	else
		log("FORK-ORE-CHAIN: no byproduct known for the macerator recipe " .. s[4])
	end
end
log("FORK-ORE-CHAIN: " .. byproducts .. " raw ore macerator recipes with GT's byproduct")
--- issue #435: firestone ore comes from the Nether Ore Asteroid (162); its furnace recipes give Railcraft's firestone, GT's
--- gemFirestone (raw-firestone), which GT's macerator turns into the dust (as the other gems)
for _, r in pairs({ "raw-firestone-ore-smelter", "raw-firestone-ore-multismelter" }) do
	unlock_after(r, { item_techs("raw-firestone-ore") })
end
unlock_after(made(recipe{ name = "raw-firestone-maceration", category = "lv-macerator-recipes", time = 2.8, main = "firestone-dust",
	ingredients = { item("raw-firestone") }, results = { item("firestone-dust") } }),
	{ machine_techs("lv-macerator-recipes"), item_techs("raw-firestone-ore") })
--- issue #202: cassiterite dust, new with its own crushed ore, decomposes in the electrolyzer
unlock_after(decompose_of["cassiterite-dust"], { machine_techs("lv-electrolyzer-recipes"), item_techs("cassiterite-dust") })
for _, x in pairs(the_ores) do
	local ore = ORE_CHAIN[x]
	local crushed = "crushed-" .. x
	local steps = {
		{ crushed, "impure-" .. x .. "-dust", 1 },
		{ "purified-" .. x, "pure-" .. x .. "-dust", 1 },
		{ "centrifuged-" .. x, ore.dust, 1 },
	}
	for _, s in pairs(steps) do
		local name = made(recipe{ name = "hammering-" .. s[1], category = "lv-forge-hammer-recipes", time = 0.5, main = s[2],
			ingredients = { item(s[1]) }, results = { item(s[2], s[3]) } })
		unlock_after(name, { machine_techs("lv-forge-hammer-recipes"), item_techs(s[1]) })
		hammered = hammered + 1
	end
end
log("FORK-ORE-CHAIN: " .. hammered .. " forge hammer crushing recipes")

--------------------------------------------------------------------------------
--- Issue #205, 1 (continued): the grades of the four byproduct gems (as the sifted gems' above: hammer, implosion,
--- lathe lens, engraver with a lens of the colour, macerator into dust and small piles); tricalcium phosphate (yellow)
--- gets the engraver steps with the new yellow garnet lens. GT's ways from dust to gem (OP/ProcessingDust.java:269-297,
--- 326-395): the crystallisable gems grow in the autoclave from their dust (200 L water, here 20, 70 % in 100 s; 100 L
--- distilled water, here 10, 90 % in 75 s; 24 EU/t, LV; upstream's MV autoclave recipe of a gem becomes the distilled
--- water one; GT's Void variant is not made, see O4 above), ruby, emerald, the garnets and monazite are imploded (4 dusts
--- -> 3 gems in 1 s, LV, with GT's TNT as explosives, one for GT's 8 TNT: ruby and emerald 24 TNT and 12 tiny piles of
--- dark ash, the garnets and monazite 16 and 8). Issue #223: diamond as GT's (ProcessingDust.java:330-339): 4 dusts + 32 TNT
--- (4 explosives) -> 3 diamonds (GT: IC2's industrial diamond, a diamond) and 16 tiny piles of dark ash; upstream's
--- autoclave recipes of ruby, emerald and diamond (MV, 5 distilled water, no GT counterpart) are removed.
--------------------------------------------------------------------------------
local late_gems = 0
local pending = {}
for _, g in pairs(BYPRODUCT_GEMS) do
	local grade = { gem = g[3] }
	for _, k in pairs({ "chipped", "flawed", "flawless", "exquisite" }) do grade[k] = k .. "-" .. g[1] end
	late_gems = late_gems + gem_grades(g[1], grade, g[2], pending)
end
do
	--- a small pile of lignite burns 375 of the dust's 1200 ticks
	local lig, small = data.raw.item["lignite-dust"], data.raw.item["small-pile-of-lignite-dust"]
	local num, unit = (lig.fuel_value or ""):match("^([%d%.]+)(%a+)$")
	if num and small then
		small.fuel_categories = lig.fuel_categories
		small.fuel_value = (tonumber(num) * 375 / 1200) .. unit
	end
	local tcp = { gem = "tricalcium-phosphate-gem" }
	for _, k in pairs({ "chipped", "flawed", "flawless", "exquisite" }) do tcp[k] = k .. "-tricalcium-phosphate" end
	if data.raw.item[tcp.chipped] then late_gems = late_gems + engrave(tcp, "yellow-garnet-lens", pending) end
end
unlock_pending(pending)
--- issue #363: lignite and the garnets are ores now (GTNH's LigniteCoal vein, the Twilight Forest's small ores, 160): GT
--- sifts their purified ore (lignite the default table, the garnets the precious one; their grades are #205's above);
--- issue #496: quartzite too (the Nether's veins, 160; the default table), crystallisable, so the autoclave grows its gem
--- from its impure and pure dust
for _, g in pairs({ { "lignite", "default" }, { "red-garnet", "precious" }, { "yellow-garnet", "precious" },
		{ "quartzite", "default", true } }) do
	local x, purified = g[1], "purified-" .. g[1]
	if data.raw.recipe[purified] then
		local c = SIFT[g[2]]
		local name = made(recipe{ name = "sifting-" .. purified, category = "lv-sifter-recipes", time = 40, main = x .. "-gem",
			ingredients = { item(purified) },
			results = { item("exquisite-" .. x, 1, c[1]), item("flawless-" .. x, 1, c[2]), item(x .. "-gem", 1, c[3]),
				item("flawed-" .. x, 1, c[4]), item("chipped-" .. x, 1, c[5]), item(x .. "-dust", 1, c[6]) } })
		unlock_after(name, { machine_techs("lv-sifter-recipes"), techs_of_recipe[purified] })
		late_gems = late_gems + 1
		if g[3] then late_gems = late_gems + autoclave_dusts(x, x .. "-gem") end
	end
end
local DUST_GEMS = {
	--  dust                    gem                         autoclave  implosion: explosives, tiny piles of dark ash
	{ "nether-quartz-dust",  "nether-quartz",            true },
	{ "certus-quartz-dust",  "certus-quartz",            true },
	{ "apatite",             "apatite-gem",              true },
	{ "lazurite-dust",       "lazurite-gem",             true },
	{ "sodalite-dust",       "sodalite-gem",             true },
	{ "lapis-dust",          "lapis-lazuli",             true },
	{ "monazite-dust",       "monazite-gem",             true,      { 2, 8 } },
	{ "quartzite-dust",      "quartzite-gem",            true },
	{ "ruby-dust",           "ruby",                     false,     { 3, 12 } },
	{ "emerald-dust",        "emerald",                  false,     { 3, 12 } },
	{ "diamond-dust",        "diamond",                  false,     { 4, 16 } },   -- issue #223
	{ "red-garnet-dust",     "red-garnet-gem",           false,     { 2, 8 } },
	{ "yellow-garnet-dust",  "yellow-garnet-gem",        false,     { 2, 8 } },
	{ "topaz-dust",          "topaz-gem",                false,     { 3, 12 } },   -- issue #332
	{ "amber-dust",          "amber-gem",                false,     { 2, 8 } },    -- issue #332
	{ "sapphire-dust",       "sapphire-gem",             false,     { 3, 12 } },   -- issue #364 (GT: as ruby)
	{ "green-sapphire-dust", "green-sapphire-gem",       false,     { 3, 12 } },   -- issue #364
	--- issue #363 (ProcessingDust.java:355-392): 24 TNT for olivine, opal, blue topaz, tanzanite and amethyst, 16 for jasper
	--- and spinel (GT's FoolsRuby); jade grows in the autoclave
	{ "olivine-dust",        "olivine-gem",              false,     { 3, 12 } },
	{ "opal-dust",           "opal-gem",                 false,     { 3, 12 } },
	{ "blue-topaz-dust",     "blue-topaz-gem",           false,     { 3, 12 } },
	{ "tanzanite-dust",      "tanzanite-gem",            false,     { 3, 12 } },
	{ "amethyst-dust",       "amethyst-gem",             false,     { 3, 12 } },
	{ "jasper-dust",         "jasper-gem",               false,     { 2, 8 } },
	{ "spinel-dust",         "spinel-gem",               false,     { 2, 8 } },
	{ "jade-dust",           "jade-gem",                 true },
}
for _, g in pairs(DUST_GEMS) do
	local dust, gem = g[1], g[2]
	if data.raw.item[dust] and data.raw.item[gem] then
		if g[3] then
			--- upstream's autoclave recipe of the gem (MV, 5 distilled water) is GT's distilled water one
			local upstream
			for rname, r in pairs(data.raw.recipe) do
				if fork_category(r):match("%-autoclave%-recipes$") and r.ingredients and #r.ingredients == 2
					and r.ingredients[1].name == dust and r.results and #r.results == 1 and r.results[1].name == gem then
					upstream = rname
				end
			end
			local name = recipe{ name = "autoclave-" .. dust, category = "lv-autoclave-recipes", time = 100, main = gem,
				ingredients = { item(dust), fluid("water", 20) }, results = { item(gem, 1, 0.7) } }
			unlock_after(made(name), { machine_techs("lv-autoclave-recipes"), item_techs(dust) })
			local r = upstream and data.raw.recipe[upstream]
			if r then
				fork_set_category(r, "lv-autoclave-recipes")
				r.energy_required = 75
				r.ingredients = { item(dust), fluid("distilled-water", 10) }
				r.results = { item(gem, 1, 0.9) }
				r.main_product = gem
			else
				name = recipe{ name = "autoclave-" .. dust .. "-distilled-water", category = "lv-autoclave-recipes", time = 75,
					main = gem, ingredients = { item(dust), fluid("distilled-water", 10) }, results = { item(gem, 1, 0.9) } }
				unlock_after(made(name), { machine_techs("lv-autoclave-recipes"), item_techs(dust) })
			end
			late_gems = late_gems + 2
		end
		if g[4] then
			local name = recipe{ name = "implosion-" .. dust .. "-to-gem", category = "lv-implosion-compressor-recipes",
				time = 1, main = gem, ingredients = { item(dust, 4), item("explosives", g[4][1]) },
				results = { item(gem, 3), item(DARK_TINY, g[4][2]) } }
			unlock_after(made(name), { machine_techs("lv-implosion-compressor-recipes"), item_techs(dust),
				item_techs("explosives") })
			late_gems = late_gems + 1
		end
	end
end
for _, r in pairs({ "ruby-autoclave", "emerald-autoclave", "diamond-autoclave" }) do remove_recipe(r) end   -- issue #223
log("FORK-ORE-CHAIN: " .. late_gems .. " recipes of the byproduct gems and from dust to gem (issue #205)")

--------------------------------------------------------------------------------
--- Issue #364: GTNH's sapphire and green sapphire juice (gregtech/loaders/postload/chains/BauxiteRefineChain.java:115-213),
--- next to upstream's ruby juice (13): the mixer dissolves 9 crushed, purified, impure or pure ores with a sodium hydroxide
--- dust in 9000 L hydrochloric acid (here 900) into 900 juice (HV, 3 s; GT's x1 recipe takes a tiny pile of sodium
--- hydroxide, which Gregtorio lacks), the centrifuge turns 100 juice into 2 aluminium hydroxide, GT's chance byproducts and
--- the hydrochloric acid back (100 EU/t: MV, 2.25 s)
--------------------------------------------------------------------------------
FORK5B.fluid("sapphire-juice", "spackled-medium-blue-fluid", { 0.39, 0.39, 0.78 })
FORK5B.fluid("green-sapphire-juice", "pale-green-fluid", { 0.39, 0.78, 0.51 })
for _, j in pairs({
	{ "sapphire", { item("iron-dust", 1, 0.03), item("vanadium-dust", 1, 0.02), item("magnesium", 1, 0.02) } },
	{ "green-sapphire", { item("iron-dust", 1, 0.03), item("vanadium-dust", 1, 0.02), item("manganese-dust", 1, 0.02),
		item("beryllium-dust", 1, 0.02) } },
}) do
	local juice = j[1] .. "-juice"
	for _, form in pairs({ "crushed-" .. j[1], "purified-" .. j[1], "impure-" .. j[1] .. "-dust", "pure-" .. j[1] .. "-dust" }) do
		local name = made(recipe{ name = juice .. "-from-" .. form, category = "hv-mixer-recipes", time = 3 * HV_SPEED,
			main = juice, ingredients = { item(form, 9), item("sodium-hydroxide"), fluid("hydrochloric-acid", 900) },
			results = { fluid(juice, 900) } })
		unlock_after(name, { machine_techs("hv-mixer-recipes"), item_techs(form), item_techs("sodium-hydroxide") })
	end
	local results = { item("aluminium-hydroxide", 2) }
	for _, r in pairs(j[2]) do results[#results + 1] = r end
	results[#results + 1] = fluid("hydrochloric-acid", 100)
	local name = made(recipe{ name = juice .. "-centrifuging", category = "mv-centrifuge-recipes", time = 2.25 * MV_SPEED,
		main = "aluminium-hydroxide", ingredients = { fluid(juice, 100) }, results = results })
	unlock_after(name, { machine_techs("mv-centrifuge-recipes"), item_techs(juice) })
end

--------------------------------------------------------------------------------
--- Issue #205, 3: GT's furnace recipes of the ore forms (OP/ProcessingOreSmelting.java; GTNH's config
--- mixedOreOnlyYieldsTwoThirdsOfPureOre is false): crushed, purified and centrifuged ore of an ore that smelts into
--- itself -> 10 nuggets, of one that smelts into another metal (setDirectSmelting) -> 1 ingot of it; its dust, impure
--- and pure dust -> 1 ingot. Nothing for ores that need the blast furnace, NO_SMELTING ores and ores without an ingot
--- (MaterialsInit.java); a platinum ingot as 2 platinum metallic powder (PlatinumSludgeOutputs.convertSmelting).
--- Platinum and palladium ore stay the platinum line's (146); bornite is bartworks' and keeps upstream's dust smelting;
--- a recipe Gregtorio has already stays. 10 s, the furnace only (as the impure and pure dusts of phase O1).
--- New where Gregtorio lacked them: the nuggets of these metals (9 make an ingot in the alloy smelter with the mold, as
--- phase O3's) and the ingots of realgar, thorium, antimony and molybdenum (from their dust in the furnace, back into
--- dust in the macerator in GT mass ticks).
--------------------------------------------------------------------------------
local SMELT_SELF = { "iron", "gold", "copper", "tin", "lead", "silver", "nickel", "beryllium", "thorium", "ledox",
	"realgar" }
local SMELT_INTO = { cassiterite = "tin", galena = "lead", molybdenite = "molybdenum", pentlandite = "nickel",
	sphalerite = "zinc", stibnite = "antimony", tetrahedrite = "copper", sheldonite = "platinum" }
--- the ingots GT has and Gregtorio lacked: their dust and GT mass
local NEW_INGOTS = { realgar = { "realgar-dust", 53 }, thorium = { "thorium-dust", 230 }, antimony = { "antimony", 122 },
	molybdenum = { "molybdenum-dust", 96 } }
for x, o in pairs(NEW_ORES) do SMELT_INTO[x] = o.smelt or SMELT_INTO[x] end   -- issue #363
local smelt_into = {}
for _, m in pairs(SMELT_SELF) do smelt_into[m] = m end
for x, m in pairs(SMELT_INTO) do smelt_into[x] = m end
local metal_sub = sub_of("tin-ingot", "subgroup-smelting")
local new_items = 0
for m, _ in pairs(NEW_INGOTS) do
	if not data.raw.item[m .. "-ingot"] then
		add_item(m .. "-ingot", metal_sub, "z-" .. m .. "-ingot")
		new_items = new_items + 1
	end
end
for _, m in pairs(SMELT_SELF) do
	if not data.raw.item[m .. "-nugget"] then
		add_item(m .. "-nugget", metal_sub, "z-" .. m .. "-nugget")
		new_items = new_items + 1
	end
end
local function smelts(name)
	for _, r in pairs(data.raw.recipe) do
		if fork_has_category(r, "smelting") and r.ingredients and #r.ingredients == 1 and r.ingredients[1].name == name then
			return true
		end
	end
end
local smelted = 0
local function smelt(input, out, amount)
	if not data.raw.item[input] or smelts(input) then return end
	if out == "platinum-ingot" then out, amount = "metallic-platinum-powder", amount * 2 end
	local name = input .. "-smelter"
	if data.raw.recipe[name] then
		log("FORK-ORE-CHAIN: " .. name .. " exists and is no furnace recipe of " .. input)
		return
	end
	recipe{ name = name, category = "smelting", subgroup = "subgroup-smelting", time = 10, main = out,
		ingredients = { item(input) }, results = { item(out, amount) } }
	unlock_after(made(name), { item_techs(input) })
	furnace_made[#furnace_made + 1] = name
	smelted = smelted + 1
end
for x, m in pairs(smelt_into) do
	local ore = ORE_CHAIN[x]
	if ore then
		for _, f in pairs({ "crushed-" .. x, "purified-" .. x, "centrifuged-" .. x }) do
			if m == x then smelt(f, m .. "-nugget", 10) else smelt(f, m .. "-ingot", 1) end
		end
		for _, f in pairs({ ore.dust, "impure-" .. x .. "-dust", "pure-" .. x .. "-dust" }) do smelt(f, m .. "-ingot", 1) end
	end
end
--- issue #203: malachite dust (calcite's byproduct) smelts into copper (GT: setDirectSmelting Copper)
smelt("malachite-dust", "copper-ingot", 1)
--- issue #207: crushed platinum (the platinum line's ore, 146) smelts into 10 platinum nuggets in GT, which
--- PlatinumSludgeOutputs.convertSmelting turns into 20 tiny piles of platinum metallic powder (9 make the powder at the
--- crafting table and, since #635, in GT's packager). Palladium needs GT's blast furnace (1828 K: no furnace
--- recipe of its ore forms); bornite is a bartworks material without an ingot (CrushedLoader.java: none).
do
	local tiny = "tiny-pile-of-metallic-platinum-powder"
	add_item(tiny, sub_of("metallic-platinum-powder", "subgroup-macerator-dust"), "z-" .. tiny)
	new_items = new_items + 1
	smelt("crushed-platinum", tiny, 20)
	local name = made(recipe{ name = "metallic-platinum-powder-from-tiny-piles", category = "crafting", time = 0.5,
		main = "metallic-platinum-powder", ingredients = { item(tiny, 9) }, results = { item("metallic-platinum-powder") } })
	unlock_after(name, { item_techs(tiny) })
end
for m, d in pairs(NEW_INGOTS) do
	smelt(d[1], m .. "-ingot", 1)
	local name = d[1] .. "-macerator"
	if not data.raw.recipe[name] then
		recipe{ name = name, category = "lv-macerator-recipes", time = d[2] / 20, main = d[1],
			ingredients = { item(m .. "-ingot") }, results = { item(d[1]) } }
		unlock_after(made(name), { machine_techs("lv-macerator-recipes"), item_techs(m .. "-ingot") })
	end
end
for _, m in pairs(SMELT_SELF) do
	local name = m .. "-ingot-from-nuggets"
	if not data.raw.recipe[name] and data.raw.item[m .. "-ingot"] then
		--- in the alloy smelter's row (the ingot's row is in the Material parts tab, which has items only)
		recipe{ name = name, category = "lv-alloy-smelter-recipes", time = 10, subgroup = "subgroup-lv-alloy-smelter-recipes",
			main = m .. "-ingot", ingredients = { item(m .. "-nugget", 9), item("mold") },
			results = { item(m .. "-ingot"), item("mold") } }
		unlock_after(made(name), { machine_techs("lv-alloy-smelter-recipes"), item_techs(m .. "-nugget"), item_techs("mold") })
	end
end
log("FORK-ORE-CHAIN: " .. smelted .. " furnace recipes of ore forms, " .. new_items .. " new ingots and nuggets (issue #205)")
--- issue #365: desh (GT's metal of the Desh vein, 160) needs the blast furnace (2500 K): its dust into the hot ingot (core mod
--- BlastFurnaceRecipes.java:233-241: 100 s with 1000 L oxygen, here 100, or 140 s without, HV), the vacuum freezer the
--- ingot (VacuumFreezerRecipes.java:214-216: 7.35 s, HV), the macerator the ingot back into dust (GT mass ticks)
do
	add_item("hot-desh-ingot", metal_sub, "z-desh-ingot-a")
	add_item("desh-ingot", metal_sub, "z-desh-ingot-b")
	new_items = new_items + 2
	local ebf = "hv-electric-blast-furnace-recipes"
	local name = made(recipe{ name = "hot-desh-ingot", category = ebf, time = 100 * HV_SPEED, main = "hot-desh-ingot",
		ingredients = { item("desh-dust"), fluid("oxygen", 100) }, results = { item("hot-desh-ingot") } })
	unlock_after(name, { machine_techs(ebf), item_techs("desh-dust") })
	name = made(recipe{ name = "hot-desh-ingot-without-oxygen", category = ebf, time = 140 * HV_SPEED, main = "hot-desh-ingot",
		ingredients = { item("desh-dust") }, results = { item("hot-desh-ingot") } })
	unlock_after(name, { machine_techs(ebf), item_techs("desh-dust") })
	name = made(recipe{ name = "desh-ingot", category = "hv-vacuum-freezer-recipes", time = 7.35 * HV_SPEED, main = "desh-ingot",
		ingredients = { item("hot-desh-ingot") }, results = { item("desh-ingot") } })
	unlock_after(name, { machine_techs("hv-vacuum-freezer-recipes"), item_techs("hot-desh-ingot") })
	name = made(recipe{ name = "desh-dust-macerator", category = "lv-macerator-recipes", time = 49 / 20, main = "desh-dust",
		ingredients = { item("desh-ingot") }, results = { item("desh-dust") } })
	unlock_after(name, { machine_techs("lv-macerator-recipes"), item_techs("desh-ingot") })
end

--------------------------------------------------------------------------------
--- Issue #223, B1: GT's raw ore smelting (OP/ProcessingRawOre.java:118-198; bornite: bartworks RawOreLoader.java:44). A
--- raw ore smelts into the ingot of its direct smelting metal (setDirectSmelting) x GT's smelting multiplier, unless
--- that metal needs the blast furnace; else into the gem of its material (ruby, emerald, diamond, coal, the quartzes,
--- lapis ...), one per ore; never into a dust (upstream's furnace turned most raw ores into their dust, and some into
--- the ore multiplier's count). Platinum ingots come as 2 platinum metallic powder (PlatinumSludgeOutputs). The
--- multi smelter recipes follow (64 x the output). GT's blast furnace recipes of BLASTFURNACE_CALCITE_TRIPLE ores (of
--- Gregtorio's: iron): raw ore + calcite or quicklime -> 3 ingots + dark ashes (25 %), 25 s at MV.
--- RAW_SMELT: raw ore -> { item, amount } (false: none in GT). Ores without an entry keep their recipe (it matches GT),
--- except three dusts GT does not smelt that stay on purpose: raw redstone -> 5 redstone dust (the red alloy of the
--- pistons of the steam machines) and raw gypsum and calcite -> their dust (the firebricks and concrete of the Bricked
--- Blast Furnace) come before Gregtorio's first machine that makes a dust; without them the game cannot be started
--- (devcheck: no logistic science pack).
--------------------------------------------------------------------------------
local RAW_SMELT = {
	["raw-aluminium"] = false, ["raw-barite"] = false, ["raw-bastnasite"] = false, ["raw-bauxite"] = false,
	["raw-bornite"] = false, ["raw-chromite"] = false, ["raw-cinnabar"] = false,
	["raw-cobaltite"] = false, ["raw-cryolite"] = false, ["raw-fullers-earth"] = false, ["raw-graphite"] = false,
	["raw-grossular"] = false, ["raw-ilmenite"] = false, ["raw-lepidolite"] = false,
	["raw-pitchblende"] = false, ["raw-pyrochlore"] = false, ["raw-pyrolusite"] = false, 
	["raw-rock-salt"] = false, ["raw-salt"] = false, ["raw-scheelite"] = false, ["raw-spessartine"] = false,
	["raw-sulfur"] = false, ["raw-tantalite"] = false, ["raw-tungstate"] = false, ["raw-uraninite"] = false,
	["raw-vanadium-magnetite"] = false,
	--- the gem, one per ore
	["raw-apatite"] = { "apatite-gem", 1 }, ["raw-certus-quartz"] = { "certus-quartz", 1 }, ["raw-coal"] = { "coal", 1 },
	["raw-lapis"] = { "lapis-lazuli", 1 }, ["raw-lazurite"] = { "lazurite-gem", 1 }, ["raw-monazite"] = { "monazite-gem", 1 },
	["raw-nether-quartz"] = { "nether-quartz", 1 }, ["raw-sodalite"] = { "sodalite-gem", 1 },
	["raw-tricalcium-phosphate"] = { "tricalcium-phosphate-gem", 1 },
	--- issue #388: the gem ores of 160's veins (issues #332, #363, #364), which had no furnace recipe; GT smelts them
	--- into their gem like the others (ProcessingRawOre.java:187-198, also spinel, whose NO_SMELTING the raw ore ignores)
	["raw-amber"] = { "amber-gem", 1 }, ["raw-amethyst"] = { "amethyst-gem", 1 }, ["raw-blue-topaz"] = { "blue-topaz-gem", 1 },
	["raw-green-sapphire"] = { "green-sapphire-gem", 1 }, ["raw-jade"] = { "jade-gem", 1 }, ["raw-jasper"] = { "jasper-gem", 1 },
	["raw-lignite"] = { "lignite-gem", 1 }, ["raw-olivine"] = { "olivine-gem", 1 }, ["raw-opal"] = { "opal-gem", 1 },
	["raw-red-garnet"] = { "red-garnet-gem", 1 }, ["raw-sapphire"] = { "sapphire-gem", 1 },
	["raw-spinel"] = { "spinel-gem", 1 }, ["raw-tanzanite"] = { "tanzanite-gem", 1 }, ["raw-topaz"] = { "topaz-gem", 1 },
	["raw-yellow-garnet"] = { "yellow-garnet-gem", 1 },
	--- the ingot of the direct smelting metal
	["raw-cassiterite"] = { "tin-ingot", 1 }, ["raw-galena"] = { "lead-ingot", 1 },
	["raw-molybdenite"] = { "molybdenum-ingot", 1 }, ["raw-realgar"] = { "realgar-ingot", 1 },
	["raw-stibnite"] = { "antimony-ingot", 1 }, ["raw-thorium"] = { "thorium-ingot", 1 },
	["raw-platinum"] = { "metallic-platinum-powder", 2 }, ["raw-sheldonite"] = { "metallic-platinum-powder", 2 },
}
RAW_SMELT["raw-dilithium"] = { "dilithium-gem", 1 }   -- issue #373: GT smelts its raw ore into the gem
RAW_SMELT["raw-quartzite"] = { "quartzite-gem", 1 }   -- issue #496: likewise (the raw ore ignores NO_SMELTING, as spinel)
for x, o in pairs(NEW_ORES) do   -- issue #363: the raw ores of the new ores smelt into GT's direct smelting metal
	if o.smelt then RAW_SMELT["raw-" .. x] = { o.smelt .. "-ingot", 1 } end
end
--- issue #505: the other raw ores' furnace recipes of the same product (their technologies; nil: one is there from the
--- start, false: there is none): a raw ore of the map veins, there from the start, smelts no earlier than they do (raw
--- brown limonite into iron with Smelt Iron Ingots, as raw iron)
local function smelt_techs(name, product)
	local out = {}
	for _, rname in pairs(makers[product] or {}) do
		local r = data.raw.recipe[rname]
		if rname ~= name and r and not r.hidden and fork_has_category(r, "smelting") and #(r.ingredients or {}) == 1
			and r.ingredients[1].name:match("^raw%-") then
			if r.enabled ~= false and not techs_of_recipe[rname] then return nil end
			for _, t in pairs(techs_of_recipe[rname] or {}) do out[#out + 1] = t end
		end
	end
	return #out > 0 and out or false
end
local raw_changed, raw_removed = 0, 0
for raw, out in pairs(RAW_SMELT) do
	local name, multi = raw .. "-smelter", raw .. "-multismelter"
	if out == false then
		for _, n in pairs({ name, multi }) do
			if data.raw.recipe[n] then
				remove_recipe(n)
				raw_removed = raw_removed + 1
			end
		end
	elseif data.raw.item[raw] and data.raw.item[out[1]] then
		local r = data.raw.recipe[name]
		if r then
			r.results = { item(out[1], out[2]) }
			r.main_product = out[1]
		else
			recipe{ name = name, category = "smelting", subgroup = "subgroup-smelting", time = 10, main = out[1],
				ingredients = { item(raw) }, results = { item(out[1], out[2]) } }
			unlock_after(made(name), { item_techs(raw), smelt_techs(name, out[1]) })
		end
		local m = data.raw.recipe[multi]
		if m then
			m.results = { item(out[1], out[2] * 64) }
			m.main_product = out[1]
		else
			recipe{ name = multi, category = "multismelter-recipes", subgroup = "subgroup-multismelter-recipes", time = 10,
				main = out[1], ingredients = { item(raw, 64) }, results = { item(out[1], out[2] * 64) } }
			unlock_after(made(multi), { machine_techs("multismelter-recipes"), item_techs(raw), smelt_techs(name, out[1]) })
		end
		raw_changed = raw_changed + 1
	else
		log("FORK-ORE-CHAIN: no raw ore smelting for " .. raw)
	end
end
--- vanadium magnetite has no ingot and no direct smelting in GT: its dust smelts into nothing either (upstream: iron)
for _, n in pairs({ "vanadium-magnetite-dust-smelter", "vanadium-magnetite-dust-multismelter" }) do
	if data.raw.recipe[n] then
		remove_recipe(n)
		raw_removed = raw_removed + 1
	end
end
--- issue #363: GT's BLASTFURNACE_CALCITE_DOUBLE ores the same way with 2 ingots (OP/ProcessingRawOre.java:159-185)
local CALCITE_ORES = { { "raw-iron", "iron-ingot", 3 } }
local new_x = {}
for x in pairs(NEW_ORES) do new_x[#new_x + 1] = x end
table.sort(new_x)
for _, x in pairs(new_x) do
	local o = NEW_ORES[x]
	if o.calcite and o.smelt then CALCITE_ORES[#CALCITE_ORES + 1] = { "raw-" .. x, o.smelt .. "-ingot", o.calcite } end
end
for _, c in pairs(CALCITE_ORES) do
	for _, add in pairs({ "calcite", "quicklime" }) do
		local name = made(recipe{ name = c[1] .. "-with-" .. add, category = "mv-electric-blast-furnace-recipes",
			subgroup = "subgroup-mv-electric-blast-furnace-recipes",
			time = 25 * MV_SPEED, main = c[2], ingredients = { item(c[1]), item(add) },
			results = { item(c[2], c[3]), item("dark-ash-dust", 1, 0.25) } })
		unlock_after(name, { machine_techs("mv-electric-blast-furnace-recipes"), item_techs(c[1]), item_techs(add) })
	end
end
--- issue #388: a raw ore that is left without a furnace recipe (GT has neither an ingot outside the blast furnace nor a
--- gem for it) says so in its description, so a player who expects vanilla's furnace finds the crushing route
local smeltable, raw_hint = {}, {}
for _, r in pairs(data.raw.recipe) do
	if fork_has_category(r, "smelting") then
		for _, i in pairs(r.ingredients or {}) do smeltable[i.name] = true end
	end
end
for x in pairs(ORE_CHAIN) do
	local raw = data.raw.item["raw-" .. x]
	if raw and x ~= "firestone" and not smeltable[raw.name] then   -- (raw-firestone is the gem, the ore is raw-firestone-ore)
		raw.localised_description = { "item-description.fork-raw-no-smelting" }
		raw_hint[#raw_hint + 1] = raw.name
	end
end
table.sort(raw_hint)
log("FORK-ORE-CHAIN: raw ore smelting as GT's (issue #223): " .. raw_changed .. " ores smelt into GT's ingot or gem, "
	.. raw_removed .. " recipes removed; " .. #raw_hint .. " raw ores cannot be smelted (issue #388): "
	.. table.concat(raw_hint, " "))

--------------------------------------------------------------------------------
--- Issue #223, B2: GT's bricked blast furnace recipes of the dusts that smelt into another metal
--- (OP/ProcessingOreSmelting.java:84-99, 115-175): 2 dusts -> 3 ingots, 2 min, with 2 coal or charcoal (gem or coal
--- dust; GT's dust of charcoal is not in Gregtorio) and dark ashes at 2/9, or 1 coke in two thirds of the time and ashes
--- at 1/9 (RecipeMaps.java:902-990, primitiveBlastRecipes: ADDITIVE_AMOUNT 2). Tetrahedrite (DONT_ADD_DEFAULT_BBF_RECIPE)
--- has GT's special recipe with 9 antimony nuggets; molybdenite and sheldonite (DONT_ADD_DEFAULT_BBF_RECIPE) have none,
--- stibnite's dust is antimony here and bornite is bartworks'.
--- Issue #223, B3: malachite's blast furnace recipe (BlastFurnaceRecipes.java:132-141): 2 dusts + carbon -> 3 copper
--- ingots, ashes (22.22 %) and 300 carbon dioxide, 12 s at MV (1200 K). GT's Ashes (Materials.Ash) are new; their
--- centrifuge (CentrifugeRecipes.java:662-673) with potash and banded iron is built below (issue #225).
--------------------------------------------------------------------------------
add_item("ash-dust", "subgroup-macerator-dust", "z-ash-dust")
--- the new nuggets of #222's metals (their recipes: 158-fork-gt-parts.lua); tetrahedrite needs antimony's
for _, m in pairs({ "antimony", "molybdenum" }) do
	if not data.raw.item[m .. "-nugget"] then add_item(m .. "-nugget", metal_sub, "z-" .. m .. "-nugget") end
end
local PBF = {
	{ "cassiterite-dust", { item("tin-ingot", 3) } },
	{ "galena-dust", { item("lead-ingot", 3) } },
	{ "pentlandite-dust", { item("nickel-ingot", 3) } },
	{ "sphalerite-dust", { item("zinc-ingot", 3) } },
	{ "malachite-dust", { item("copper-ingot", 3) } },
	{ "tetrahedrite-dust", { item("copper-ingot", 3), item("antimony-nugget", 9) } },
}
--- issue #363: the new ores' dusts that smelt into another metal (chalcopyrite: GT's special recipes below, issue #373;
--- malachite has one above)
for _, x in pairs(new_x) do
	local o = NEW_ORES[x]
	if o.smelt and x ~= "chalcopyrite" and x ~= "malachite" then PBF[#PBF + 1] = { o.dust, { item(o.smelt .. "-ingot", 3) } } end
end
local PBF_FUEL = {   -- fuel, amount, time factor, ash, its chance
	{ "coal", 2, 1, "dark-ash-dust", 2 / 9 }, { "coal-dust", 2, 1, "dark-ash-dust", 2 / 9 },
	{ "charcoal", 2, 1, "dark-ash-dust", 2 / 9 }, { "coke", 1, 2 / 3, "ash-dust", 1 / 9 },
}
local pbf = 0
for _, p in pairs(PBF) do
	if data.raw.item[p[1]] then
		for _, f in pairs(PBF_FUEL) do
			if data.raw.item[f[1]] then
				local results = table.deepcopy(p[2])
				results[#results + 1] = item(f[4], 1, f[5])
				local name = made(recipe{ name = p[1] .. "-pbf-" .. f[1], category = "pbf-recipes",
					subgroup = "subgroup-pbf-recipes", time = 120 * f[3], main = p[2][1].name,
					ingredients = { item(p[1], 2), item(f[1], f[2]) }, results = results })
				unlock_after(name, { machine_techs("pbf-recipes"), item_techs(p[1]), item_techs(f[1]) })
				pbf = pbf + 1
			end
		end
	end
end
--- issue #373: chalcopyrite's special recipes (ProcessingOreSmelting.java:117-160; DONT_ADD_DEFAULT_BBF_RECIPE): 2 dusts
--- with 2 sand, glass dust, silicon dioxide, nether or certus quartz dust -> 3 copper ingots and small piles of GT's
--- ferrosilite (6, 21, 3, 3, 3), with the fuels above; ferrosilite (FeSiO3) decomposes in GT's electrolyzer (5 dusts, 12
--- protons: 120 ticks, 60 EU/t, MV)
add_item("ferrosilite-dust", "subgroup-macerator-dust", "z-ferrosilite-dust")
add_item("small-pile-of-ferrosilite-dust", "subgroup-macerator-dust", "z-ferrosilite-dust-small")
for _, a in pairs({ { "sand", 6 }, { "glass-dust", 21 }, { "silicon-dioxide", 3 }, { "nether-quartz-dust", 3 },
	{ "certus-quartz-dust", 3 } }) do
	for _, f in pairs(PBF_FUEL) do
		local name = made(recipe{ name = "chalcopyrite-dust-with-" .. a[1] .. "-pbf-" .. f[1], category = "pbf-recipes",
			subgroup = "subgroup-pbf-recipes", time = 120 * f[3], main = "copper-ingot",
			ingredients = { item("chalcopyrite-dust", 2), item(a[1], 2), item(f[1], f[2]) },
			results = { item("copper-ingot", 3), item("small-pile-of-ferrosilite-dust", a[2]), item(f[4], 1, f[5]) } })
		unlock_after(name, { machine_techs("pbf-recipes"), item_techs("chalcopyrite-dust"), item_techs(a[1]),
			item_techs(f[1]) })
		pbf = pbf + 1
	end
end
do
	local name = made(recipe{ name = "ferrosilite-dust-from-small-piles", category = "crafting", time = 0.5,
		main = "ferrosilite-dust", ingredients = { item("small-pile-of-ferrosilite-dust", 4) },
		results = { item("ferrosilite-dust") } })
	unlock_after(name, { item_techs("small-pile-of-ferrosilite-dust") })
	name = made(recipe{ name = "ferrosilite-dust-decomposition", category = "mv-electrolyzer-recipes", time = 6 * MV_SPEED,
		main = "iron-dust", ingredients = { item("ferrosilite-dust", 5) },
		results = { item("iron-dust"), item("raw-silicon"), fluid("oxygen", 300) } })
	unlock_after(name, { machine_techs("mv-electrolyzer-recipes"), item_techs("ferrosilite-dust") })
end
do
	local name = made(recipe{ name = "malachite-dust-blast-furnace", category = "mv-electric-blast-furnace-recipes",
		subgroup = "subgroup-mv-electric-blast-furnace-recipes",
		time = 12 * MV_SPEED, main = "copper-ingot", ingredients = { item("malachite-dust", 2), item("carbon") },
		results = { item("copper-ingot", 3), item("ash-dust", 1, 0.2222), fluid("carbon-dioxide", 300) } })
	unlock_after(name, { machine_techs("mv-electric-blast-furnace-recipes"), item_techs("malachite-dust") })
end
--- Issue #225: GT's potash (K2O) and banded iron (Fe2O3; MaterialsInit.java: dust items with an electrolyzer recipe,
--- banded iron smelts into iron) and the use of GT's ashes: the LV centrifuge (CentrifugeRecipes.java:662-673) turns 36
--- ashes into 18 quicklime (64 %), 9 potash (60 %), a magnesia (45 %), 2 phosphorus pentoxide, a soda ash (sodium
--- carbonate) and 4 banded iron in 5 min. Their decomposition (ProcessingDust.java:240-241): 2 ticks per proton and input
--- dust, 30 EU/t per item output (the oxygen is a fluid): potash 3 dusts (15 protons) -> 2 potassium + 100 oxygen in
--- 4.5 s, banded iron 5 dusts (15 protons) -> 2 iron dust + 300 oxygen in 7.5 s, both LV. Banded iron smelts into an iron
--- ingot and in the MV blast furnace (BlastFurnaceRecipes.java:142-150): 2 dusts + carbon -> 3 iron ingots, ashes
--- 22.22 % and 100 carbon dioxide, 12 s, 1200 K.
add_item("potash-dust", "subgroup-macerator-dust", "z-potash-dust")
add_item("banded-iron-dust", "subgroup-macerator-dust", "z-banded-iron-dust")
do
	local name = made(recipe{ name = "ash-dust-centrifuging", category = "lv-centrifuge-recipes", time = 300 * LV_SPEED,
		subgroup = "subgroup-lv-centrifuge-recipes",
		main = "quicklime", ingredients = { item("ash-dust", 36) },
		results = { item("quicklime", 18, 0.64), item("potash-dust", 9, 0.6), item("magnesia", 1, 0.45),
			item("phosphorus-pentoxide", 2), item("sodium-carbonate", 1), item("banded-iron-dust", 4) } })
	unlock_after(name, { machine_techs("lv-centrifuge-recipes"), item_techs("ash-dust") })
	for _, d in pairs({
		{ "potash-dust", 4.5, 3, { item("potassium", 2), fluid("oxygen", 100) } },
		{ "banded-iron-dust", 7.5, 5, { item("iron-dust", 2), fluid("oxygen", 300) } },
	}) do
		local e = made(recipe{ name = d[1] .. "-decomposition", category = "lv-electrolyzer-recipes", time = d[2] * LV_SPEED,
			subgroup = "subgroup-lv-electrolyzer-recipes",
			ingredients = { item(d[1], d[3]) }, results = d[4], main = d[4][1].name })
		unlock_after(e, { machine_techs("lv-electrolyzer-recipes"), item_techs(d[1]) })
	end
	smelt("banded-iron-dust", "iron-ingot", 1)
	local ebf = made(recipe{ name = "banded-iron-dust-blast-furnace", category = "mv-electric-blast-furnace-recipes",
		subgroup = "subgroup-mv-electric-blast-furnace-recipes",
		time = 12 * MV_SPEED, main = "iron-ingot", ingredients = { item("banded-iron-dust", 2), item("carbon") },
		results = { item("iron-ingot", 3), item("ash-dust", 1, 0.2222), fluid("carbon-dioxide", 100) } })
	unlock_after(ebf, { machine_techs("mv-electric-blast-furnace-recipes"), item_techs("banded-iron-dust") })
end
log("FORK-ORE-CHAIN: " .. pbf .. " bricked blast furnace recipes of ore dusts (issue #223)")

--------------------------------------------------------------------------------
--- Issue #207, 5: GT's multi smelter runs every furnace recipe. Gregtorio's multi smelter has its own recipes, 64 inputs
--- -> 64 x the outputs in the time of the furnace recipe (create_ore's <input>-multismelter): every furnace recipe of
--- this file gets one, named after its input like create_ore's.
--------------------------------------------------------------------------------
local multismelted = 0
for _, fname in pairs(furnace_made) do
	local f = data.raw.recipe[fname]
	local input = f and f.ingredients and f.ingredients[1] and f.ingredients[1].name
	local name = input and (input .. "-multismelter")
	if not input then
		log("FORK-ORE-CHAIN: no furnace recipe " .. fname)
	elseif data.raw.recipe[name] then
		log("FORK-ORE-CHAIN: " .. name .. " exists already")
	else
		local results = {}
		for _, res in pairs(f.results or {}) do results[#results + 1] = item(res.name, (res.amount or 1) * 64, res.independent_probability) end
		recipe{ name = name, category = "multismelter-recipes", subgroup = "subgroup-multismelter-recipes",
			time = f.energy_required or 10, main = f.main_product or results[1].name, ingredients = { item(input, 64) },
			results = results }
		unlock_after(made(name), { machine_techs("multismelter-recipes"), item_techs(input) })
		multismelted = multismelted + 1
	end
end
log("FORK-ORE-CHAIN: " .. multismelted .. " multi smelter recipes of the furnace recipes above (issue #207)")

--------------------------------------------------------------------------------
--- Issue #207, 6: GT's melts of the new ingots (GT makes a molten fluid for every material with metal items:
--- SMELTING_TO_FLUID, Materials.java) and the casts of the ingots and nuggets this file makes: they go into 143's
--- MATERIALS and 143 runs once more (FORK_CASTING.run). The solidifier tier as 143's rule: the tier of the technology
--- that unlocks the ingot (the furnace is no machine tier). The technology: the ingot's, or the one of the tier's
--- solidifier or fluid extractor where that comes after it (on parallel branches the ingot's, as 143's neighbours).
--- Colours: GT's material colours (tools/gen_gt_icons.py --molten; realgar and thorium lifted, issue #99). GT's other
--- parts of these metals are not made (Gregtorio makes a part where a recipe uses it; issue #222).
--------------------------------------------------------------------------------
do
	local NEW_MELTS = {
		realgar = { "lv", color = { 192, 137, 137 } },
		thorium = { "lv", color = { 0, 131, 0 } },
		antimony = { "lv", color = { 220, 220, 240 } },
		molybdenum = { "ev", color = { 180, 180, 220 } },
	}
	for m, def in pairs(NEW_MELTS) do
		local tier = def[1]
		local tech = tech_list(NEW_INGOTS[m][1] .. "-smelter")[1]   -- the ingot's furnace recipe of issue #205
		for _, machine in pairs({ tier .. "-fluid-solidifier", tier .. "-fluid-extractor" }) do
			for _, t in pairs(tech_list(machine)) do
				if tech and ancestors(t)[tech] then tech = t end
			end
		end
		if tech and not FORK_CASTING.materials[m] then
			FORK_CASTING.materials[m] = { tier, tech, color = def.color }
		else
			log("FORK-ORE-CHAIN: no technology for the melt of " .. m)
		end
	end
	FORK_CASTING.run()
	log("FORK-ORE-CHAIN: casting run for the ingots and nuggets of this file: " .. FORK_CASTING.casts .. " casts, "
		.. FORK_CASTING.melts .. " melt recipes in all (issue #207)")
end

--------------------------------------------------------------------------------
--- Issue #325: GTNH's lens for the other laser engraver recipes. GT engraves with a lens that stays (stack size 0); a
--- recipe here takes its lens as ingredient and result, and 150 turns it into the engraver's lens slot. GT takes any lens
--- of the colour (OreDictRegistrationHandler.java:303-308: a transparent material's lens is craftingLens<its dye>);
--- Gregtorio names one: red the ruby lens, white the diamond lens, green the emerald lens, yellow the yellow garnet lens,
--- cyan the green sapphire lens and blue the sapphire lens (issue #370; #325's apatite and lapis lens before), orange
--- the amber lens (issue #332). Sources: gregtech LaserEngraverRecipes.java (LE) and NewHorizonsCoreMod's LaserEngraverRecipes.java (NHC).
--- The NAND and NOR wafers take GT's ender pearl and ender eye lens (NHC 99-152). GT's lens from a plate (ProcessingLens.java:
--- 1 min, MV, with a small pile of the dust where Gregtorio has one), the plate of a gem that cannot be hammered from its
--- dust (ProcessingDust.java: compressor, 15 s), the dust from the gem in the macerator (2.8 s, as Gregtorio's diamond). The
--- yellow garnet and the emerald lens get this route too: the exquisite yellow garnet comes only from the implosion
--- compressor, after the LPIC wafer, the exquisite emerald from the sifter, after the ULPIC wafer. Issue #348: the ruby lens
--- too, instead of upstream's lens from a plain ruby.
--------------------------------------------------------------------------------
plate_lens("ender-pearl", "ender-pearl")
plate_lens("ender-eye", "eye-of-ender")
plate_lens("emerald", "emerald")   -- the ULPIC wafer (MV Energy Hatches) comes before the emerald sifter
plate_lens("amber", "amber-gem")   -- issue #332: the lens with the simple SoC wafer (NAND Chips, the MV lathe)
plate_lens("ruby", "ruby")         -- issue #348: instead of upstream's lens from a plain ruby (removed above)
plate_lens("olivine", "olivine-gem")   -- issue #363: the lime lens of the dehydrator coil wires (159)
plate_lens("fayalite", "fayalite-gem")   -- issue #355 step 5: the Optically Enriched Crystalline Boule (164 section 37)

--- recipe -> its lens (the GT recipe: file, line of the output). Gregtorio's wafers: sw silicon (GT's Wafer), pd phosphorus
--- (Wafer2), nd/qd naquadah (Wafer3), ed europium (Wafer4), ad americium (Wafer5)
local ENGRAVER_RECIPE_LENS = {
	["ilc-wafer-sw"] = "ruby-lens", ["ilc-wafer-pd"] = "ruby-lens", ["ilc-wafer-nd"] = "ruby-lens",   -- LE 308-323, red
	["npic-wafer"] = "ruby-lens",                                                                     -- LE 331-339, red
	["cpu-wafer-sw"] = "diamond-lens", ["cpu-wafer-pd"] = "diamond-lens", ["cpu-wafer-nd"] = "diamond-lens",
	["cpu-wafer-ed"] = "diamond-lens", ["cpu-wafer-ad"] = "diamond-lens",                             -- LE 457-489, white
	["ulpic-wafer-sw"] = "emerald-lens", ["ulpic-wafer-pd"] = "emerald-lens",                         -- LE 364-371, green
	["crystal-cpu"] = "emerald-lens",                                                                 -- LE 348, green
	["lpic-wafer-sw"] = "yellow-garnet-lens", ["lpic-wafer-pd"] = "yellow-garnet-lens",               -- LE 163-170, yellow
	["soc-wafer-nd"] = "yellow-garnet-lens", ["soc-wafer-ed"] = "yellow-garnet-lens",
	["soc-wafer-ad"] = "yellow-garnet-lens",                                                          -- LE 178-194, yellow
	["ram-wafer-sw"] = "green-sapphire-lens", ["ram-wafer-pd"] = "green-sapphire-lens",
	["ram-wafer-qd"] = "green-sapphire-lens",                                                         -- LE 250-281, cyan
	["mpic-wafer-pd"] = "sapphire-lens", ["mpic-wafer-nd"] = "sapphire-lens",                         -- LE 120-128 (PIC), blue
	["qpic-wafer"] = "sapphire-lens",                                                                 -- LE 136, blue
	["engraved-lapotron-chip"] = "sapphire-lens",                                                     -- LE 104 (master chip), blue
	["nand-memory-wafer-pd"] = "ender-pearl-lens", ["nand-memory-nd"] = "ender-pearl-lens",
	["nand-memory-wafer-ed"] = "ender-pearl-lens", ["nand-memory-wafer-ad"] = "ender-pearl-lens",     -- NHC 103-124
	["nor-memory-wafer-pd"] = "ender-eye-lens", ["nor-memory-wafer-nd"] = "ender-eye-lens",           -- NHC 131-138
	--- issue #332: orange, GT's lens of topaz or amber (craftingLensOrange: the lens of every transparent dyeOrange
	--- material), here the amber lens of the Twilight Forest's amber (160)
	["simple-soc-wafer-sw"] = "amber-lens", ["simple-soc-wafer-pd"] = "amber-lens",
	["simple-soc-wafer-nd"] = "amber-lens", ["simple-soc-wafer-ed"] = "amber-lens",                   -- LE 200-224, orange
}
--- laser engraver recipes that keep no lens, with the reason (devcheck fails for any other engraver recipe without one)
local CHEMICAL = "GTNH makes this wafer in the chemical reactor, not in the laser engraver, so there is no lens to follow"
FORK_ENGRAVER_NO_LENS = {
	["ppic-wafer"] = CHEMICAL .. " (NHC ChemicalReactorRecipes.java:257)",
	["fpic-wafer"] = CHEMICAL .. " (NHC ChemicalReactorRecipes.java:261)",
	["apic-wafer"] = CHEMICAL .. " (NHC ChemicalReactorRecipes.java:528)",
}
local given = 0
for name, lens in pairs(ENGRAVER_RECIPE_LENS) do
	local r = data.raw.recipe[name]
	if r and data.raw.item[lens] then
		r.ingredients, r.results = table.deepcopy(r.ingredients), table.deepcopy(r.results)   -- (tables may be shared)
		table.insert(r.ingredients, item(lens))
		table.insert(r.results, item(lens))
		given = given + 1
	else
		log("FORK-ORE-CHAIN: no engraver recipe " .. name .. " or no item " .. lens .. " (issue #325)")
	end
end
log("FORK-ORE-CHAIN: " .. given .. " laser engraver recipes take GTNH's lens (issue #325)")

--------------------------------------------------------------------------------
--- ISSUE #427: the cauldron's recipes (CAULDRON, above the O1 loop): impure and pure dust -> the dust of every ore of
--- the chain. A recipe comes with the technology of the impure or pure dust recipe it washes (t_crush, t_wash or
--- o1_late's: sulfur's with Rubber), or with the first one after the cauldron's (Rubber) where that technology does not
--- follow it (gypsum's and calcite's impure dust come with Steel Processing). Made last, outside `makers`, so that no
--- unlock of this file or of 158 (item_techs) takes the cauldron for an earlier source of a dust and moves the dust's
--- consumers: the cauldron adds a route and moves nothing. 161 gates them with the other recipes of the dimension ores'
--- impure and pure dust.
--------------------------------------------------------------------------------
do
	local made_c = 0
	for _, w in pairs(CAULDRON.washes) do
		local x, dust = w[1], w[4]
		for _, d in pairs({ w[2], w[3] }) do
			local name = "cauldron-" .. d
			data:extend({ {
				type = "recipe", name = name, categories = { "cauldron-recipes" }, enabled = false, energy_required = CAULDRON.time,
				ingredients = { item(d), fluid("water", CAULDRON.water) }, results = { item(dust) }, main_product = dust,
				subgroup = "subgroup-cauldron-recipes", order = x .. "-" .. d,
			} })
			unlock_after(name, { machine_techs("cauldron-recipes"), tech_list(d) })
			made_c = made_c + 1
		end
	end
	log("FORK-ORE-CHAIN: " .. made_c .. " cauldron recipes")
end

--- issue #222: the helpers for 158-fork-gt-parts.lua (the parts of the new ingots and GT's nugget recipes)
--- issue #373: the recipes that wait for 159's dehydrators, called by 161 (the machine cache is filled without them)
function FORK_ORE_CHAIN.unlock_after_159()
	FORK_PRODUCERS.begin()   -- (load time: one scope of fork-producers.lua for the machines' lookups below)
	--- the technologies of the machines of a category (159's items are not in this file's makers)
	local function machines(category)
		local out = {}
		for ename, e in pairs(data.raw["assembling-machine"]) do
			for _, c in pairs((FORK_MACHINES_NOT_FIRST or {})[ename] and {} or e.crafting_categories or {}) do
				if c == category then
					for iname, it in pairs(data.raw.item) do
						if it.place_result == ename then
							--- (the recipes that make it, from the index of fork-producers.lua: the order of a scan of every recipe)
							for _, rname in pairs(FORK_PRODUCERS.recipes(iname)) do
								local r = data.raw.recipe[rname]
								for _, res in pairs(r.results or {}) do
									if res.name == iname then
										for _, t in pairs(tech_list(rname)) do out[#out + 1] = t end
									end
								end
							end
						end
					end
				end
			end
		end
		return out
	end
	local names = {}
	for name in pairs(after_159) do names[#names + 1] = name end
	table.sort(names)
	for _, name in pairs(names) do
		local groups = { machines(fork_category(data.raw.recipe[name])) }
		for _, i in pairs(after_159[name]) do groups[#groups + 1] = item_techs(i) end
		unlock_after(name, groups)
	end
	FORK_PRODUCERS.finish()
end
FORK_ORE_CHAIN.unlock_after, FORK_ORE_CHAIN.machine_techs, FORK_ORE_CHAIN.item_techs, FORK_ORE_CHAIN.made =
	unlock_after, machine_techs, item_techs, made
FORK_ORE_CHAIN.vein_techs = vein_techs   -- (item of the map veins -> { start = true } or its Reach technologies)
