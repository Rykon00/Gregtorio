--- Issue #895: the part Copper Wire was the item `copper-wire`, the name of Factorio's wire tool, and is `gt-copper-wire`
--- now. The old save has it in a chest, on a belt, in a machine as the ingredient, in an inserter's filter, in the requests
--- of a requester chest and a constant combinator, and in the ME network: stored (normal and uncommon), in a cell's
--- partition, in the encoded patterns of a provider (as product and as ingredient) and in a loose pattern of a chest. After
--- the update every one names `gt-copper-wire`, nothing holds the wire tool, and `copper-wire` is the tool again.
local NET, A = "gregtorio-me-network", "gregtorio-me-autocraft"
local TERMINAL = "gregtorio-me-pattern-terminal"
local OLD, NEW = "copper-wire", "gt-copper-wire"
local AT = { x = 60, y = -30 }                 -- (the engine part, apart from the ME network)
local M = {}

local function skipped() return prototypes.item[NEW] ~= nil end

local function here(name, dx, dy, more)
	local def = { name = name, position = { AT.x + dx + 0.5, AT.y + dy + 0.5 }, force = "player", raise_built = true }
	for k, v in pairs(more or {}) do def[k] = v end
	return game.surfaces[1].create_entity(def)
end

function M.setup()
	if skipped() then
		storage.wire = "skipped"
		return
	end
	local s = game.surfaces[1]
	s.request_to_generate_chunks({ AT.x, AT.y }, 1)
	s.force_generate_chunk_requests()
	local land = {}
	for x = AT.x - 3, AT.x + 24 do
		for y = AT.y - 4, AT.y + 6 do land[#land + 1] = { name = "landfill", position = { x, y } } end
	end
	for _, e in pairs(s.find_entities_filtered{ area = { { AT.x - 3, AT.y - 4 }, { AT.x + 24, AT.y + 6 } } }) do
		if e.type ~= "character" then e.destroy() end
	end
	s.set_tiles(land)
	local w = {}
	w.chest = here("iron-chest", 0, 0)
	w.chest.insert{ name = OLD, count = 100 }
	w.belt = here("transport-belt", 2, 0)
	w.on_belt = w.belt.get_transport_line(1).insert_at_back{ name = OLD, count = 1 } and 1 or 0
	w.inserter = here("fast-inserter", 4, 0)
	w.inserter.use_filters = true
	w.inserter.set_filter(1, { name = OLD, quality = "normal", comparator = "=" })
	w.requester = here("requester-chest", 6, 0)
	w.requester.get_logistic_point(defines.logistic_member_index.logistic_container).get_section(1).set_slot(1,
		{ value = { type = "item", name = OLD, quality = "normal", comparator = "=" }, min = 40 })
	w.combinator = here("constant-combinator", 8, 0)
	w.combinator.get_or_create_control_behavior().get_section(1).set_slot(1,
		{ value = { type = "item", name = OLD, quality = "normal", comparator = "=" }, min = 7 })
	w.machine = here("lv-wiremill", 12, 1)
	local recipe = "gt-draw-fine-copper-wire-from-copper-wire"
	if w.machine and prototypes.recipe[recipe] then
		game.forces.player.recipes[recipe].enabled = true
		w.machine.set_recipe(recipe)
		w.in_machine = w.machine.insert{ name = OLD, count = 2 }
	end
	storage.wire = w
end

--- the ME part, on the network of the crafting job (its drive)
function M.setup_network(drive, place)
	local w = storage.wire
	if type(w) ~= "table" or not remote.interfaces[TERMINAL] then return end
	w.drive = drive
	remote.call(NET, "store_in_drive", drive, OLD, 640)
	remote.call(NET, "store_in_drive", drive, OLD, 12, "uncommon")
	remote.call(NET, "set_partition", drive, 4, { OLD, "copper-ingot" })
	w.provider = place("me-pattern-provider", 8.5, drive.position.y + 3)
	place("iron-chest", 8.5, drive.position.y + 4)            -- (a target, else the provider's patterns are not usable)
	remote.call(NET, "connect", { drive, w.provider }, 16)
	local inv = game.create_inventory(2)
	local function encode(inputs, outputs, target)
		inv.insert{ name = "me-blank-pattern", count = 1 }
		remote.call(TERMINAL, "encode_def", inv, nil, { kind = "processing", inputs = inputs, outputs = outputs })
		local stack = inv.find_item_stack("me-encoded-pattern")
		if target == w.chest then target.insert(stack)
		elseif not (stack and remote.call(A, "insert_pattern", target, stack)) then
			log("DEVCHECK-MIGRATE-FAIL copper wire: the old save's pattern could not be encoded")
		end
		inv.clear()
	end
	local wire, ingot, fine = { key = OLD, amount = 2 }, { key = "copper-ingot", amount = 1 }, { key = "fine-copper-wire", amount = 4 }
	encode({ ingot }, { wire }, w.provider)
	encode({ wire }, { fine }, w.provider)
	encode({ wire }, { fine }, w.chest)
	inv.destroy()
end

function M.check()
	local w = storage.wire
	if type(w) ~= "table" then
		log("DEVCHECK-MIGRATE-WIRE skipped (" .. NEW .. " is in the old version already)")
		return
	end
	local problems = {}
	local function expect(ok, what) if not ok then problems[#problems + 1] = what end end
	local function filter(entity, section)
		local f = section and section.get_slot(1)
		return f and f.value and f.value.name .. " " .. tostring(f.min) or "none"
	end
	expect(prototypes.item[OLD] and prototypes.item[OLD].has_flag("only-in-cursor"), OLD .. " is not Factorio's wire tool")
	expect(w.chest.get_item_count(NEW) == 100 and w.chest.get_item_count(OLD) == 0, "the chest holds "
		.. w.chest.get_item_count(NEW) .. " of 100 " .. NEW)
	expect(w.belt.get_item_count(NEW) == w.on_belt and w.on_belt == 1, "the belt holds " .. w.belt.get_item_count(NEW))
	local f = w.inserter.get_filter(1)
	expect(f and f.name == NEW, "the inserter's filter: " .. serpent.line(f))
	local got = filter(w.requester, w.requester.get_logistic_point(defines.logistic_member_index.logistic_container).get_section(1))
	expect(got == NEW .. " 40", "the requester chest asks for " .. got)
	got = filter(w.combinator, w.combinator.get_or_create_control_behavior().get_section(1))
	expect(got == NEW .. " 7", "the constant combinator sends " .. got)
	local recipe = w.machine and w.machine.valid and w.machine.get_recipe()
	expect(recipe and recipe.name == "gt-draw-fine-copper-wire-from-copper-wire" and recipe.ingredients[1].name == NEW
		and w.in_machine and w.machine.get_item_count(NEW) == w.in_machine, "the wiremill: " .. tostring(recipe and recipe.name)
		.. ", " .. tostring(w.machine and w.machine.get_item_count(NEW)) .. " of " .. tostring(w.in_machine) .. " wires")
	if w.drive then
		local d = w.drive
		local contents = remote.call(NET, "contents", d)
		expect(contents[OLD] == nil and contents[OLD .. "@uncommon"] == nil, "the network still holds the wire tool: "
			.. tostring(contents[OLD]))
		expect(contents[NEW] == 640 and contents[NEW .. "@uncommon"] == 12, "the network holds " .. tostring(contents[NEW])
			.. " of 640 and " .. tostring(contents[NEW .. "@uncommon"]) .. " of 12 uncommon")
		local part = serpent.line(remote.call(NET, "get_partition", d, 4))
		expect(part:find('"' .. NEW .. '"', 1, true) and not part:find('"' .. OLD .. '"', 1, true), "the partition: " .. part)
		local out = remote.call(NET, "extract", d, NEW, 5)
		expect(out == 5 and remote.call(NET, "insert", d, NEW, 5) == 5, "wire taken out of the network: " .. serpent.line(out))
		local made = {}
		for _, k in pairs(remote.call(A, "craftable", w.provider)) do made[k] = true end
		expect(made[NEW] and made["fine-copper-wire"] and not made[OLD], "the provider's patterns make " .. serpent.line(made))
		local plan = remote.call(A, "plan", w.provider, "fine-copper-wire", 4)
		local line = serpent.line(plan)
		expect(line:find('["' .. NEW .. '"]', 1, true) and not line:find('["' .. OLD .. '"]', 1, true)
			and not (plan.missing and next(plan.missing)), "the plan of fine wire from the old pattern: " .. line)
		local loose = w.chest.get_inventory(defines.inventory.chest).find_item_stack("me-encoded-pattern")
		expect(loose and remote.call(A, "insert_pattern", w.provider, loose), "the loose pattern does not go into a provider")
		local slots = (remote.call(A, "provider_info", w.provider) or {}).slots or {}
		for i = 1, 3 do
			local text = serpent.line(slots[i])
			expect(slots[i] and slots[i].ok and text:find('"' .. NEW .. '"', 1, true) and not text:find('"' .. OLD .. '"', 1, true),
				"pattern " .. i .. " in the provider: " .. text)
		end
	end
	for _, p in pairs(problems) do log("DEVCHECK-MIGRATE-FAIL copper wire: " .. p) end
	log("DEVCHECK-MIGRATE-WIRE " .. (#problems == 0 and "ok" or "failed") .. " (Copper Wire of the old save is " .. NEW
		.. " in a chest, on a belt, in a machine, a filter, a request and a signal" .. (w.drive
		and ", in the ME network's storage, partition and patterns" or "") .. "; " .. OLD .. " is the wire tool)")
end

return M
