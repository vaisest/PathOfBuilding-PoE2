describe("TimelessJewel", function()
	local timelessJewel = LoadModule("Modules/TimelessJewel")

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

	-- Some in-game records were taken on the 0.5 passive tree
	local function useTree05()
		build.treeTab:ConvertToVersion("0_5", true, false)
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

	it("rolls the hidden per-socket value like the game", function()
		-- Heroic Tragedy 5998 moved through several sockets in game: { socket, value }
		for _, record in ipairs({ { 26725, 12545 }, { 60735, 32675 }, { 61834, -21986 }, { 7960, -7487 }, { 55190, -32132 }, { 26196, 3179 } }) do
			assert.are.equal(record[2], timelessJewel.BreakValue(5998, 6, build.spec.tree.jewelSlotIndex[record[1]]))
		end
	end)

	it("keeps desecrated overrides on character import", function()
		local slotIndex = build.latestTree.jewelSlotIndex[61834]
		build.importTab:ImportItem({
			id = "timeless", name = "Undying Hate", typeLine = "Timeless Jewel", baseType = "Timeless Jewel",
			frameType = 3, ilvl = 0, identified = true, inventoryId = "PassiveJewels", x = slotIndex, y = 0,
			explicitMods = {
				{ description = "Glorifying the defilement of 8205 souls in tribute to Amanamu\nPassives in radius are Conquered by the Abyssals" },
				{ description = "One Conquered Notable Passive Skill becomes [AbyssJewelHistoricOverrideNotable_T_T_19|Certain Hand]", flags = { desecrated = true } },
			},
		})

		local item = build.itemsTab.items[build.itemsTab.itemOrderList[#build.itemsTab.itemOrderList]]
		assert.are.same({ "certain hand" }, item.jewelData.conqueredNotableOverrides)
	end)

	it("conquers notables from the jewel's seed and socket", function()
		useTree05()
		socketJewel(61834, undyingHate({ "Glorifying the defilement of 8205 souls in tribute to Amanamu" }))

		assert.are.equal("Unfiltered Brutality", build.spec.nodes[49984].dn)
		assert.are.equal("Mystic Brew", build.spec.nodes[60138].dn)
	end)

	it("keeps the tribute of conquered attribute nodes chosen on character import", function()
		local slotIndex = build.latestTree.jewelSlotIndex[61834]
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

	-- Undying Hate jewels with desecrated overrides: socket, the hidden value the game gave them, seed, conqueror, then { override, replaced notable }.
	-- The hidden values are in-game records. The placements use the 1.0.1 tree and data, and agree with Solved Exile's calculator,
	-- except in socket 32763 where its data still has Burnout from before 1.0.1.
	local overrideCases = {
		{ 60735, 29315, 20173, "Ulaman", { "Certain Hand", "Catapult" }, { "Unburdened Shadow", "Wasting" } },
		{ 60735, 9986, 15242, "Kulemak", { "Kingslayer", "Strike Fast" } },
		{ 60735, -1992, 13908, "Tecrod", { "Kingslayer", "Wasting" } },
		{ 60735, 19337, 18204, "Tecrod", { "Enduring Threats", "Counterstancing" } },
		{ 60735, -11101, 27832, "Kurgal", { "Terse Curses", "Prolonged Assault" }, { "Heightened Shadows", "Non Lethal" } },
		{ 60735, -5703, 15340, "Amanamu", { "Twisted Steel", "Staggering Wounds" }, { "Unburdened Shadow", "Catapult" } },
		{ 60735, 18592, 15658, "Ulaman", { "Kingslayer", "Non Lethal" } },
		{ 60735, -25904, 7717, "Kulemak", { "Unsavored Feast", "Fast Acting Toxins" } },
		{ 61834, 29476, 7717, "Kulemak", { "Unsavored Feast", "Explosives Expert" } },
		{ 46882, -6661, 15340, "Amanamu", { "Twisted Steel", "Dread Engineer's Concoction" }, { "Unburdened Shadow", "Bond of the Ape" } },
		{ 32763, 2660, 15340, "Amanamu", { "Twisted Steel", "Inescapable Cold" }, { "Unburdened Shadow", "Archon of the Blizzard" } },
		{ 21984, 20852, 15340, "Amanamu", { "Twisted Steel", "Bone Armour" }, { "Unburdened Shadow", "Forthcoming" } },
	}
	for caseIndex, case in ipairs(overrideCases) do
		it("places desecrated overrides like the game, jewel " .. caseIndex, function()
			local socketId, breakValue, seed, conqueror = case[1], case[2], case[3], case[4]
			assert.are.equal(breakValue, timelessJewel.BreakValue(seed, 7, build.spec.tree.jewelSlotIndex[socketId]))
			local lines = { "Glorifying the defilement of " .. seed .. " souls in tribute to " .. conqueror }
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
