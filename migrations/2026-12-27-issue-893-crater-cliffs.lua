--------------------------------------------------------------------------------
--- Issue #893: the Moon and Mars have cliffs on their crater rims, boulders, stones and more kinds of ground. A surface
--- keeps its map settings in the save, so a world visited before gets its planet's (scripts/fork-worlds.lua): its new
--- chunks have the new look, the explored ones stay as they are. A new game does not run this file.
--------------------------------------------------------------------------------
remote.call("fork-worlds", "renew_terrain", { "gt-moon", "gt-mars" })
