-- Icon lookups for the UI. The uploaded image ids live in ArtIds (generated from assets/ids.json); this
-- module maps the UI's own icon names onto them. A name with no uploaded image returns nil and the UI
-- then draws its built-in shape icon instead, so the game always works.
local ArtIds = require(script.Parent.ArtIds)

local Icons = {}

-- drawn-icon name (see Ui.icon) -> uploaded image key
local MAP = {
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
	return k and ArtIds[k] or nil
end

-- item art: group is sword, style, pet, aura, egg or element; id is the Config id
function Icons.item(group: string, id: string): string?
	return ArtIds.icon(group, id)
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
	return ranks[index]
end

return Icons
