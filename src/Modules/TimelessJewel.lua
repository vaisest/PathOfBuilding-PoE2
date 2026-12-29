-- Path of Building
--
-- Module: Timeless Jewel
-- Conquered notable rolls for timeless jewels
--
local ffi = require("ffi")
local bxor = bit.bxor
local band = bit.band
local lshift = bit.lshift
local rshift = bit.rshift
local m_floor = math.floor
local m_sqrt = math.sqrt

local M = { }

-- GGG's TinyMT32 variant. The state wraps on every store, so plain Lua numbers can be written to it
local mat1, mat2, tmat = 0x8f7011ee, 0xfc78ff1f, 0x3793fdff
local state = ffi.new("uint32_t[4]")

local function initMix(x, multiplier)
	x = bxor(x, rshift(x, 27))
	return tonumber(band(x * multiplier, 0xffffffffLL))
end

local function nextState()
	local a = state[3]
	local b = bxor(band(state[0], 0x7fffffff), state[1], state[2])
	a = bxor(a, lshift(a, 1))
	b = bxor(b, rshift(b, 1), a)
	state[0] = state[1]
	state[1] = state[2]
	state[2] = bxor(a, lshift(b, 10))
	state[3] = b
	if band(b, 1) ~= 0 then
		state[1] = bxor(state[1], mat1)
		state[2] = bxor(state[2], mat2)
	end
end

local function nextUInt()
	nextState()
	local b = state[0] + rshift(state[2], 8)
	local a = bxor(state[3], b)
	if band(b, 1) ~= 0 then
		a = bxor(a, tmat)
	end
	return a % 4294967296
end

-- tinymt32_init_by_array with up to five keys
local function seed(keyCount, key1, key2, key3, key4, key5)
	state[0], state[1], state[2], state[3] = 0, mat1, mat2, tmat
	local r = initMix(bxor(state[0], state[1], state[3]), 1664525LL)
	state[1] = state[1] + r
	r = r + keyCount
	state[2] = state[2] + r
	state[0] = r
	local i = 1
	for j = 1, 7 do
		local i1, i2, i3 = (i + 1) % 4, (i + 2) % 4, (i + 3) % 4
		r = initMix(bxor(state[i], state[i1], state[i3]), 1664525LL)
		state[i1] = state[i1] + r
		local key = 0
		if j <= keyCount then
			key = j == 1 and key1 or j == 2 and key2 or j == 3 and key3 or j == 4 and key4 or key5
		end
		r = r + key + i
		state[i2] = state[i2] + r
		state[i] = r
		i = i1
	end
	for _ = 1, 4 do
		local i1, i2, i3 = (i + 1) % 4, (i + 2) % 4, (i + 3) % 4
		r = initMix(state[i] + state[i1] + state[i3], 1566083941LL)
		state[i1] = bxor(state[i1], r)
		r = r - i
		state[i2] = bxor(state[i2], r)
		state[i] = r
		i = i1
	end
	for _ = 1, 8 do
		nextState()
	end
end

-- Uniform integer in [0, n)
local function roll(n)
	if n <= 1 then
		return 0
	end
	local limit = m_floor(4294967296 / n) * n
	while true do
		local value = nextUInt()
		if value < limit then
			return value % n
		end
	end
end

--- The hidden local_unique_jewel_break_timeless_jewel_calculators value that the game gives a timeless jewel in a socket.
--- It is rolled in [-32768, 32767] from the jewel's seed and version and the socket, so the same seed differs per socket.
---@param jewelSeed number @Seed shown on the jewel
---@param version number @local_unique_jewel_alternate_tree_version
---@param slotIndex number @0-based PassiveJewelSlots row of the socket, which is its index in the tree's jewelSlots
function M.BreakValue(jewelSeed, version, slotIndex)
	seed(5, jewelSeed, version, 1, slotIndex, 0)
	return roll(65536) - 32768
end

---@param pool table[] @Legion notables of the jewel's version with a spawn weight, in table order
---@param breakValue number @See BreakValue
function M.ConquerNotable(nodeId, breakValue, pool)
	seed(3, nodeId, breakValue % 65536, 12345)
	roll(101)
	local pick
	local totalWeight = 0
	for _, legionNode in ipairs(pool) do
		totalWeight = totalWeight + legionNode.weight
		if roll(totalWeight) < legionNode.weight then
			pick = legionNode
		end
	end
	return pick
end

local distance = ffi.new("float[1]")

-- Notables in radius in the order the client builds them: by single precision distance, then by graph order
local function overrideCandidates(tree, socket, radiusIndex, hashInputs)
	local candidates = { }
	local sortDistance = { }
	local graphOrder = { }
	for nodeId, node in pairs(socket.nodesInRadius[radiusIndex]) do
		if hashInputs[nodeId] then
			table.insert(candidates, nodeId)
			local dx, dy = node.x - socket.x, node.y - socket.y
			distance[0] = m_sqrt(dx * dx + dy * dy)
			sortDistance[nodeId] = distance[0]
			for index, groupNodeId in ipairs(tree.groups[node.g].nodes) do
				if groupNodeId == nodeId then
					graphOrder[nodeId] = node.g * 1000 + index
				end
			end
		end
	end
	table.sort(candidates, function(a, b)
		if sortDistance[a] ~= sortDistance[b] then
			return sortDistance[a] < sortDistance[b]
		end
		return graphOrder[a] < graphOrder[b]
	end)
	return candidates
end

--- Places desecrated "One Conquered Notable Passive Skill becomes X" overrides
---@param overrides table[] @Override passives in mod order
---@return table<integer, table> @Override passive for each overridden node
function M.PlaceOverrides(tree, socket, radiusIndex, overrides, breakValue, version)
	local placed = { }
	local hashInputs = tree.legion.overrideHashInputs
	local candidates = overrideCandidates(tree, socket, radiusIndex, hashInputs)
	local count = #candidates
	if not overrides[1] or count == 0 then
		return placed
	end
	local acc = overrides[1].hash
	for size, nodeId in ipairs(candidates) do
		local statCount, stat2, stat3, stat5 = unpack(hashInputs[nodeId])
		acc = acc + stat3
		if nodeId % 2 == 0 then
			acc = acc + statCount
		end
		if nodeId % 3 == 0 then
			acc = acc + m_floor(nodeId / 1000)
		end
		if (statCount + nodeId) % 5 < 2 then
			acc = acc + socket.id % 47 + version
		end
		-- C remainder, which is never positive for a negative sum
		if nodeId + stat5 > 0 and (nodeId + stat5) % 7 > 5 then
			acc = acc + size + stat2
		end
		acc = acc % 4294967296
	end
	seed(3, acc, breakValue % 65536, candidates[1] % 2 == 1 and candidates[count] or socket.id)
	local first = roll(count)
	placed[candidates[first + 1]] = overrides[1]
	if overrides[2] and count > 1 then
		local offset = count == 2 and 1 or (overrides[2].hash + acc) % 4294967296 % (count - 2) + 1
		placed[candidates[(first + offset) % count + 1]] = overrides[2]
	end
	return placed
end

return M
