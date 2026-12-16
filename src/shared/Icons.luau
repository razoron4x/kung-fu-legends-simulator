-- Icon lookups for the UI. The uploaded image ids live in ArtIds (generated from assets/ids.json); this
-- module maps the UI's own icon names onto them. A name with no uploaded image returns nil and the UI
-- then draws its built-in shape icon instead, so the game always works.
local ArtIds = require(script.Parent.ArtIds)

local Icons = {}

-- drawn-icon name (see Ui.icon) -> uploaded image key
local MAP = {
	might = { "currency_might", "sword_ironwind" },
	menu_styles = { "ui_btn_kungfu", "style_tiger" },
	menu_auras = { "ui_btn_auras", "aura_ember" },
	menu_rewards = { "ui_btn_rewards", "ui_btn_wheel" },
	menu_store = { "ui_btn_store" },
	unlock_banner = "island_unlock_banner",
	aura_on = "ui_aura_on",
	aura_off = "ui_aura_off",
	lock = "ui_lock",
	check = "ui_check",
	clock = "ui_clock",
	crown = "ui_crown",
	wheel = "ui_wheel",
	premium_star = "ui_premium_star",
	blade = "ui_hotbar_blade", -- hotbar blade slot fallback + Training Rival row
	fist = "ui_hotbar_kungfu", -- hotbar Kung Fu slot fallback + player rows
	reward_daily = "reward_daily",
	reward_gift = "reward_gift",
	reward_key = "reward_key",
	reward_coin_sack = "reward_coin_sack",
	coins = "currency_coins",
	chi = "currency_chi",
	gems = "currency_gems",
	souls = "currency_souls",
	-- menu buttons on the right edge of the HUD
	menu_shop = "ui_btn_shop",
	menu_pets = "ui_btn_pets",
	menu_travel = "ui_btn_map",
	menu_trade = "ui_btn_trade",
	menu_boards = "ui_btn_boards",
	menu_settings = "ui_btn_settings",
}

function Icons.image(key: string): string?
	local k = MAP[key]
	if type(k) == "table" then
		for _, name in k do
			if ArtIds[name] then
				return ArtIds[name]
			end
		end
		return nil
	end
	return k and ArtIds[k] or nil
end

-- item art: group is sword, style, pet, aura, egg or element; id is the Config id
-- Config ids whose picture was drawn under the item's themed name instead of its id
local ALIAS = {
	["style:wanderer"] = "style_white_belt",
	["aura:stone"] = "aura_diamond", -- Diamond Halo
	["aura:storm"] = "aura_electro", -- Electro Crown
	["aura:starfall"] = "aura_quantum", -- Quantum Radiance
	["aura:demon"] = "aura_shadow", -- Demon King's Fury (Shadow path)
	["egg:storm"] = "egg_tempest",
}
function Icons.item(group: string, id: string): string?
	local alias = ALIAS[group .. ":" .. id]
	return (alias and ArtIds[alias]) or ArtIds.icon(group, id)
end

-- realm emblem for an island id (island_<n>_<name>), karma path emblem, top-3 medals, element and belt art
local islands = {}
for key, id in ArtIds do
	local n = type(key) == "string" and string.match(key, "^island_(%d+)_")
	if n then
		islands[tonumber(n)] = id
	end
end
islands[5] = ArtIds.island_5_demon or islands[5] -- island 5 is the Shadow Demon Palace
function Icons.island(index: number): string?
	return islands[index]
end
function Icons.karma(path: string): string?
	return path == "light" and ArtIds.karma_good or path == "dark" and ArtIds.karma_evil or nil
end
function Icons.medal(place: number): string?
	return place == 1 and ArtIds.medal_gold or place == 2 and ArtIds.medal_silver or place == 3 and ArtIds.medal_bronze or nil
end
function Icons.element(id: string): string?
	return ArtIds["element_" .. id]
end
-- Shop sashes that match one of the drawn belt badges (the rest keep the drawn sash)
local BELT_ART = { white = "style_white_belt", yellow = "style_yellow_belt", red = "style_red_belt", black = "style_black_belt" }
function Icons.belt(id: string): string?
	return ArtIds["belt_" .. id] or (BELT_ART[id] and ArtIds[BELT_ART[id]]) or nil
end

-- slot background plate for a rarity index: 1 Common .. 5 Legendary, 6 Mythic, 7 Ultra Mythic
local RARITY_BG = { "common", "uncommon", "rare", "epic", "legendary", "mythic", "ultra_mythic" }
function Icons.rarityBg(rarity: number): string?
	local name = RARITY_BG[math.clamp(math.floor(rarity or 1), 1, #RARITY_BG)]
	return ArtIds["rarity_bg_" .. name]
end

-- chest art by rarity (common .. legendary). The daily chest grows with your streak; the rest are fixed per chest.
local CHEST_TIER = { daily = 1, group = 2, forge = 2, frost = 3, storm = 4, light = 4, dark = 4, sanctum = 5, daily2 = 2, daily3 = 3, daily4 = 4, daily5 = 5, daily6 = 5, daily7 = 5, moonwell = 5, sunvault = 5, sky1 = 2, sky2 = 3, sky3 = 4, sky4 = 5, sky5 = 5, sky6 = 5 }
-- chests with their own picture instead of a rarity one
local CHEST_ART = { frost = "chest_monk_chi", sky1 = "chest_sky", sky2 = "chest_sky", sky3 = "chest_sky", sky4 = "chest_sky", sky5 = "chest_sky", sky6 = "chest_sky6", sunvault = "chest_sunvault", daily7 = "chest_daily7" } -- Monk's Chi Chest
local TIER_KEY = { "chest_common", "chest_uncommon", "chest_rare", "chest_epic", "chest_legendary" }
function Icons.chest(id: string, streak: number?): string?
	local tier = CHEST_TIER[id] or 1
	if id == "daily" then
		local s = streak or 0
		tier = s >= 30 and 5 or s >= 14 and 4 or s >= 7 and 3 or s >= 3 and 2 or 1
	end
	return (CHEST_ART[id] and ArtIds[CHEST_ART[id]]) or ArtIds[TIER_KEY[tier]]
end

-- rank badges are named rank_<index>_<name>; only the index matters here
local ranks = {}
for key, id in ArtIds do
	local n = type(key) == "string" and string.match(key, "^rank_(%d+)_")
	if n then
		ranks[tonumber(n)] = id
	end
end
function Icons.rank(index: number): string?
	-- ranks past the last drawn badge keep the highest one
	for i = index, 1, -1 do
		if ranks[i] then
			return ranks[i]
		end
	end
	return nil
end

return Icons
