-- Image asset ids for the generated icon art. 0 (or missing) means "not uploaded yet": the UI then draws
-- its built-in shape icon instead, so the game always works.
-- The art lives in the repo under assets/art/icons. After the images are uploaded to Roblox, paste each
-- asset id here and that icon swaps in everywhere with no other code change.
local Icons = {
	-- HUD and currency icons (the keys match the drawn icons in Ui.icon)
	might = 0,
	coins = 0,
	chi = 0,
	gems = 0,
	souls = 0,
	karma = 0,
	blade = 0,
	fist = 0,
	paw = 0,
	aura = 0,
	cloud = 0,
	chest = 0,
	trade = 0,
	crown = 0,
	gear = 0,
	star = 0,
	lock = 0,
	check = 0,
	clock = 0,

	-- item art, keyed "<group>:<id>" with the ids from Config (for example ["sword:bokken"] = 1234567890)
	items = {},
}

function Icons.image(key: string): string?
	local id = Icons[key]
	if type(id) == "number" and id > 0 then
		return "rbxassetid://" .. id
	end
	return nil
end

function Icons.item(group: string, id: string): string?
	local n = Icons.items[group .. ":" .. id]
	if n and n > 0 then
		return "rbxassetid://" .. n
	end
	return nil
end

return Icons
