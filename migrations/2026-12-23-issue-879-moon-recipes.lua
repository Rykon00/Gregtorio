--------------------------------------------------------------------------------
--- Issue #879: the Moon is a surface with map veins, its vein recipes and their electric twins are unlocked by no
--- technology any more. The mines of an old save go on: this notes the forces that had Reach the Moon before the update;
--- scripts/fork-ore-veins.lua keeps the recipes (mod data fork-electric-mine: kept) enabled for them, also after
--- reset_technology_effects. They stay hidden, so no new mine can choose them. A new game does not run this file.
--------------------------------------------------------------------------------
remote.call("fork-ore-veins", "keep_recipes")
