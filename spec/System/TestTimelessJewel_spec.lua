describe("TimelessJewel", function()
	local function undyingHate(lines)
		return new("Item"):Item([[
Rarity: UNIQUE
Undying Hate
Timeless Jewel
Limited to: 1 Historic
Radius: Very Large
Implicits: 0
]] .. table.concat(lines, "\n"))
	end

	local function socketJewel(nodeId, item)
		build.spec:AllocNode(build.spec.nodes[nodeId])
		build.itemsTab:AddItem(item, true)
		build.spec.jewels[nodeId] = item.id
		build.itemsTab.sockets[nodeId]:SetSelItemId(item.id)
		build.spec:BuildAllDependsAndPaths()
	end

	-- The node in the socket's radius that had this name before being conquered
	local function nodeInRadius(socketId, radiusIndex, name)
		for nodeId, node in pairs(build.spec.tree.nodes[socketId].nodesInRadius[radiusIndex]) do
			if node.dn == name then
				return nodeId
			end
		end
	end

	before_each(function()
		newBuild()
	end)

	it("parses the socket-seed line and keeps it through item text", function()
		local item = undyingHate({ "Glorifying the defilement of 8205 souls in tribute to Amanamu", "The socket-seed is -21986 (Socket 61834)" })
		assert.are.same({ value = -21986, socket = 61834 }, item.jewelData.timelessBreak)

		local copy = new("Item"):Item(item:BuildRaw())
		assert.are.same({ value = -21986, socket = 61834 }, copy.jewelData.timelessBreak)
	end)

	it("adds the socket-seed line on character import", function()
		local slotIndex
		for index, nodeId in ipairs(build.latestTree.jewelSlots) do
			if nodeId == 61834 then
				slotIndex = index - 1
			end
		end
		build.importTab:ImportItem({
			id = "timeless", name = "Undying Hate", typeLine = "Timeless Jewel", baseType = "Timeless Jewel",
			frameType = 3, ilvl = 0, identified = true, inventoryId = "PassiveJewels", x = slotIndex, y = 0,
			explicitMods = {
				{ description = "Glorifying the defilement of 8205 souls in tribute to Amanamu\nPassives in radius are Conquered by the Abyssals" },
				{ description = "One Conquered Notable Passive Skill becomes [AbyssJewelHistoricOverrideNotable_T_T_19|Certain Hand]", flags = { desecrated = true } },
			},
			mods = { explicit = { { stats = { local_unique_jewel_alternate_tree_seed = 8205, local_unique_jewel_break_timeless_jewel_calculators = 6015 } } } },
		})

		local item = build.itemsTab.items[build.itemsTab.itemOrderList[#build.itemsTab.itemOrderList]]
		assert.is_not_nil(item.raw:find("The socket-seed is 6015 (Socket 61834)", 1, true))
		assert.are.same({ value = 6015, socket = 61834 }, item.jewelData.timelessBreak)
		assert.are.same({ "certain hand" }, item.jewelData.conqueredNotableOverrides)
	end)

	it("conquers notables in the imported socket", function()
		socketJewel(61834, undyingHate({ "Glorifying the defilement of 8205 souls in tribute to Amanamu", "The socket-seed is 6015 (Socket 61834)" }))

		assert.are.equal("Unfiltered Brutality", build.spec.nodes[49984].dn)
		assert.are.equal("Mystic Brew", build.spec.nodes[60138].dn)
	end)

	it("keeps the tribute of conquered attribute nodes chosen on character import", function()
		local slotIndex
		for index, nodeId in ipairs(build.latestTree.jewelSlots) do
			if nodeId == 61834 then
				slotIndex = index - 1
			end
		end
		build.spec:AllocNode(build.spec.nodes[61834])
		local attributeId
		for nodeId, node in pairs(build.spec.tree.nodes[61834].nodesInRadius[4]) do
			if node.isAttribute and build.spec.nodes[nodeId].path then
				attributeId = nodeId
				break
			end
		end
		build.spec:AllocNode(build.spec.nodes[attributeId])
		local hashes = { }
		for nodeId in pairs(build.spec.allocNodes) do
			table.insert(hashes, nodeId)
		end

		build.importTab:ImportPassiveTreeAndJewels({
			class = "Witch2",
			jewels = { {
				id = "timeless", name = "Undying Hate", typeLine = "Timeless Jewel", baseType = "Timeless Jewel",
				frameType = 3, ilvl = 0, identified = true, inventoryId = "PassiveJewels", x = slotIndex, y = 0,
				properties = { { name = "Radius", values = { { "Very Large", 0 } } } },
				explicitMods = { "Glorifying the defilement of 8205 souls in tribute to Amanamu", "Passives in radius are Conquered by the Abyssals" },
			} },
			passives = {
				hashes = hashes,
				specialisations = { },
				skill_overrides = { [tostring(attributeId)] = { name = "Intelligence" } },
				jewel_data = { },
				quest_stats = { },
			},
		})

		local node = build.spec.nodes[attributeId]
		assert.are.equal("Intelligence", node.dn)
		assert.are.equal(3, node.modList:Sum("BASE", nil, "Tribute"))
	end)

	it("leaves notables unchanged in other sockets", function()
		socketJewel(61834, undyingHate({ "Glorifying the defilement of 8205 souls in tribute to Amanamu", "The socket-seed is 6015 (Socket 1)" }))

		assert.are.equal("Spellblade", build.spec.nodes[49984].dn)
	end)

	-- In-game placements of desecrated overrides
	local overrideCases = {
		{ 60735, 29315, 20173, "Ulaman", { "Certain Hand", "Hunting Companion" }, { "Unburdened Shadow", "Death from Afar" } },
		{ 60735, 9986, 15242, "Kulemak", { "Kingslayer", "Death from Afar" } },
		{ 60735, -1992, 13908, "Tecrod", { "Kingslayer", "Stimulants" } },
		{ 60735, 19337, 18204, "Tecrod", { "Enduring Threats", "Stand and Deliver" } },
		{ 60735, -11101, 27832, "Kurgal", { "Terse Curses", "Stimulants" }, { "Heightened Shadows", "Bond of the Cat" } },
		{ 60735, -5703, 15340, "Amanamu", { "Twisted Steel", "Freedom of Movement" }, { "Unburdened Shadow", "Escape Velocity" } },
		{ 60735, 18592, 15658, "Ulaman", { "Kingslayer", "Freedom of Movement" } },
		{ 60735, -25904, 7717, "Kulemak", { "Unsavored Feast", "Escape Velocity" } },
		{ 61834, 29476, 7717, "Kulemak", { "Unsavored Feast", "Event Horizon" } },
		{ 46882, -6661, 15340, "Amanamu", { "Twisted Steel", "The Quick Fox" }, { "Unburdened Shadow", "Hunter's Talisman" } },
		{ 32763, 2660, 15340, "Amanamu", { "Twisted Steel", "The Howling Primate" }, { "Unburdened Shadow", "Struck Through" } },
		{ 21984, 20852, 15340, "Amanamu", { "Twisted Steel", "Invigorating Archon" }, { "Unburdened Shadow", "Bone Chains" } },
	}
	for caseIndex, case in ipairs(overrideCases) do
		it("places desecrated overrides like the game, jewel " .. caseIndex, function()
			local socketId, breakValue, seed, conqueror = case[1], case[2], case[3], case[4]
			local lines = { "Glorifying the defilement of " .. seed .. " souls in tribute to " .. conqueror, "The socket-seed is " .. breakValue .. " (Socket " .. socketId .. ")" }
			for i = 5, #case do
				table.insert(lines, "One Conquered Notable Passive Skill becomes " .. case[i][1])
			end
			local item = undyingHate(lines)
			socketJewel(socketId, item)

			for i = 5, #case do
				local nodeId = nodeInRadius(socketId, item.jewelRadiusIndex, case[i][2])
				assert.are.equal(case[i][1], build.spec.nodes[nodeId].dn)
				assert.are.equal(build.spec.nodes[nodeId], build.spec.desecratedNodes[nodeId])
			end
			assert.are.equal("abyss", build.spec.nodes[socketId].conquerorType)
		end)
	end
end)
