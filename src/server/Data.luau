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
		coins = 0, chi = 0, mastery = 0, rebirths = 0, rank = 1, island = 1,
		sword = "bokken", style = "wanderer", aura = nil,
		swords = { bokken = true }, styles = { wanderer = true }, auras = {},
		pets = {}, equipped = {}, nextUid = 1,
		codes = {}, lastSeen = 0, lastDaily = 0, streak = 0, lastFreeEgg = 0,
		strikes = 0, hatched = 0, bossKills = 0, seenIntro = false,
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

