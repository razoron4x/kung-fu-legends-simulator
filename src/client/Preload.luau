-- Downloads the game's uploaded art in the background, most important first, so pictures are ready the moment
-- a window or banner shows them. Without this a phone fetches each picture the first time it is drawn, which
-- is the short blank (or blurry) moment when scrolling pets and belts or when the island unlock banner pops.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArtIds = require(ReplicatedStorage.Shared.ArtIds)

local Preload = {}

-- file-name prefixes in the order they are fetched: the HUD and banners first, then the lists people scroll
local ORDER = { "island_unlock", "ui_", "currency_", "rank_", "rarity_bg_", "belt_", "style_", "pet_", "sword_", "aura_", "egg_", "chest_", "reward_", "island_", "element_", "medal_", "karma_" }

local function rank(key: string): number
	for i, prefix in ORDER do
		if string.sub(key, 1, #prefix) == prefix then
			return i
		end
	end
	return #ORDER + 1
end

function Preload.start()
	local list = {}
	for key, id in ArtIds do
		if type(id) == "string" then
			table.insert(list, { key = key, id = id, r = rank(key) })
		end
	end
	table.sort(list, function(a, b)
		if a.r ~= b.r then
			return a.r < b.r
		end
		return a.key < b.key
	end)
	task.spawn(function()
		-- small batches with a pause between them, so the download never competes with the first seconds of play
		local batch = {}
		for i, e in list do
			table.insert(batch, e.id)
			if #batch >= 16 or i == #list then
				pcall(ContentProvider.PreloadAsync, ContentProvider, batch)
				batch = {}
				task.wait(0.1)
			end
		end
	end)
end

return Preload
