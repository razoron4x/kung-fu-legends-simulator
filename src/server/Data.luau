-- Player data: DataStore with retry + autosave, falling back to memory when the place is not published
-- (Studio test places). Missing fields are filled from defaults so old saves keep working.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local Data = {}
local profiles: { [Player]: any } = {}
local store
do
	local ok, s = pcall(function()
		return DataStoreService:GetDataStore(Config.SAVE_KEY)
	end)
	store = ok and s or nil
end
local storeWorks = true

local function defaults()
	return {
		might = 0, coins = 0, chi = 0, gems = 0, souls = 0, karma = 0, path = "",
		rank = 1, island = 1, found = { ["1"] = true },
		sword = "bokken", belt = "white", style = "wanderer", aura = nil, star = 0,
		swords = { bokken = true }, belts = { white = true }, styles = { wanderer = true }, auras = {},
		skills = { jump = 1, speed = 1 }, kskills = {}, elements = {}, styleXp = {},
		pets = {}, equipped = {}, nextUid = 1,
		boosts = { coins = 0, chi = 0, autosell = 0 }, auto = 300, chests = {}, streak = 0,
		spinDay = 0, spinsUsed = 0, extraSpins = 0, dailyDay = 0, dailyLast = 0,
		skin = nil, skins = {}, codes = {}, lastSeen = 0, tut = 1, auraHide = false, flags = {}, testFlags = {},
		stats = { might = 0, coins = 0, chi = 0, bossHits = 0, bossKills = 0, duels = 0, clones = 0, hatched = 0, evolves = 0, jump = 0, strikes = 0, time = 0, sold = 0 },
	}
end

local function fill(dst, src)
	for k, v in src do
		if dst[k] == nil then
			dst[k] = if type(v) == "table" then table.clone(v) else v
		elseif type(v) == "table" and type(dst[k]) == "table" and next(v) ~= nil and #v == 0 then
			fill(dst[k], v)
		end
	end
end

function Data.load(player: Player)
	local key = "u" .. player.UserId
	local data
	if store and storeWorks then
		for _ = 1, 3 do
			local ok, res = pcall(function()
				return store:GetAsync(key)
			end)
			if ok then
				data = res
				break
			end
			if tostring(res):find("403") or tostring(res):find("Studio access") then
				storeWorks = false
				break
			end
			task.wait(1.5)
		end
	end
	data = data or {}
	fill(data, defaults())
	profiles[player] = data
	return data
end

function Data.reset(player: Player)
	profiles[player] = defaults()
	return profiles[player]
end

function Data.get(player: Player)
	return profiles[player]
end

function Data.save(player: Player)
	local data = profiles[player]
	if not data or not store or not storeWorks then
		return
	end
	data.lastSeen = os.time()
	for _ = 1, 3 do
		local ok, err = pcall(function()
			store:SetAsync("u" .. player.UserId, data)
		end)
		if ok then
			return
		end
		if tostring(err):find("403") then
			storeWorks = false
			return
		end
		task.wait(1.5)
	end
end

function Data.release(player: Player)
	Data.save(player)
	profiles[player] = nil
end

task.spawn(function()
	while true do
		task.wait(90)
		for p in profiles do
			task.spawn(Data.save, p)
			task.wait(0.2)
		end
	end
end)

game:BindToClose(function()
	for p in profiles do
		Data.save(p)
	end
end)

return Data

