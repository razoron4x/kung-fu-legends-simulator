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
