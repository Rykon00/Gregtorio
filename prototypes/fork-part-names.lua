--- Fork: material parts whose item name is not <material>-<form> (issue #895). Required at the top of data.lua.
---
--- `copper-wire` is Factorio's wire tool: the item the shortcut and the key "Make copper wire" put into the cursor. GT's part
--- Copper Wire had the same name and replaced it, so neither could give a tool and no power switch or power pole could be
--- wired by hand. The engine knows the tool by its NAME (probed on Factorio 2.1.28 with a test player and
--- LuaPlayer.drag_wire: any item called `copper-wire` draws the wire, a copy of the tool with all its flags under another name
--- does not), so the part is `gt-copper-wire` and vanilla's item stays as it is. The recipes keep their names
--- (`copper-wire`, `copper-wire-crafting-table`, `recycling-arc-furnace-copper-wire`, `gt-draw-copper-wire-from-copper-rod`),
--- so machines and patterns of old saves keep their recipe; the item is renamed by
--- migrations/2026-12-27-issue-895-copper-wire.json, in ME networks by 120.
---   FORK_PART_NAME    <material>-<form> -> the item, where they differ (tools/gtnh_map.py has the same table)
---   FORK_PART_OF      the other way round
--- devcheck fails for a prototype of this mod that replaces an item of the cursor (flag spawnable or only-in-cursor).

FORK_PART_NAME = { ["copper-wire"] = "gt-copper-wire" }
FORK_PART_OF = {}
for form, item in pairs(FORK_PART_NAME) do FORK_PART_OF[item] = form end

--- the items of the cursor as they are before this mod (devcheck compares them after the load)
FORK_CURSOR_ITEMS = {}
for t in pairs(defines.prototypes.item) do
	for name, item in pairs(data.raw[t] or {}) do
		for _, f in pairs(item.flags or {}) do
			if f == "spawnable" or f == "only-in-cursor" then
				FORK_CURSOR_ITEMS[name] = { type = t, flags = table.concat(item.flags, ",") }
			end
		end
	end
end
