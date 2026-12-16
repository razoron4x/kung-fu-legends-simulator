-- Player data: DataStore with retry + autosave, falling back to memory when the place is not published
-- (Studio test places). Missing fields are filled from defaults so old saves keep working.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local Data = {}
local profiles: { [Player]: any } = {}
local loadFailed: { [Player]: boolean } = {}
local saving: { [Player]: boolean } = {}
local releasing: { [Player]: boolean } = {}
local dirty: { [Player]: boolean } = {}
local pendingSave: { [Player]: boolean } = {}
local lastSaveT: { [Player]: number } = {}
local SAVE_COOLDOWN = 6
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
		boosts = { coins = 0, chi = 0, autosell = 0, luck = 0 }, auto = 300, chests = {}, streak = 0,
		spinDay = 0, spinsUsed = 0, extraSpins = 0, dailyDay = 0, dailyLast = 0,
		friendsOn = 0, quests = {}, questDay = 0, questStreak = 0, questLast = 0,
		season = { id = 0, xp = 0, premium = false, free = {}, prem = {}, base = {}, day = 0, dayXp = 0, extra = 0 },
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

local function isAccessError(err: any): boolean
	local s = tostring(err)
	return s:find("403") ~= nil or s:find("Studio access") ~= nil
end

function Data.load(player: Player)
	if profiles[player] then
		return profiles[player]
	end
	local key = "u" .. player.UserId
	local data
	local okLoad = true
	if store and storeWorks then
		okLoad = false
		for attempt = 1, 3 do
			local ok, res = pcall(function()
				return store:GetAsync(key)
			end)
			if ok then
				data = res
				okLoad = true
				break
			end
			if isAccessError(res) then
				storeWorks = false
				okLoad = true
				break
			end
			warn(("[Data] Load attempt %d failed for %s (%d): %s"):format(attempt, player.Name, player.UserId, tostring(res)))
			if attempt < 3 then
				task.wait(1.5)
			end
		end
	end
	if not player.Parent then
		return nil
	end
	loadFailed[player] = not okLoad or nil
	data = if type(data) == "table" then data else {}
	fill(data, defaults())
	data.rank = math.clamp(math.floor(tonumber(data.rank) or 1), 1, #Config.ranks)
	profiles[player] = data
	lastSaveT[player] = nil
	return data
end

function Data.didFailLoad(player: Player): boolean
	return loadFailed[player] == true
end

function Data.reset(player: Player)
	loadFailed[player] = nil
	profiles[player] = defaults()
	dirty[player] = true
	return profiles[player]
end

function Data.get(player: Player)
	return profiles[player]
end

function Data.save(player: Player, isClosing: boolean?): boolean
	local data = profiles[player]
	if not data or not store or not storeWorks or loadFailed[player] then
		return false
	end
	while saving[player] do
		task.wait(0.05)
	end
	data = profiles[player]
	if not data or not storeWorks or loadFailed[player] then
		return false
	end
	saving[player] = true
	dirty[player] = nil
	data.lastSeen = os.time()
	local retries = isClosing and 0.5 or 1.5
	for attempt = 1, 3 do
		local ok, err = pcall(function()
			store:SetAsync("u" .. player.UserId, data)
		end)
		if ok then
			lastSaveT[player] = os.clock()
			saving[player] = nil
			return true
		end
		if isAccessError(err) then
			storeWorks = false
			saving[player] = nil
			return false
		end
		warn(("[Data] Save attempt %d failed for %s (%d): %s"):format(attempt, player.Name, player.UserId, tostring(err)))
		if attempt < 3 then
			task.wait(retries)
		end
	end
	dirty[player] = true
	saving[player] = nil
	return false
end

-- Schedule a save for critical milestones (like rank-ups) without exceeding DataStore's 6s per-key cooldown.
function Data.saveSoon(player: Player, immediate: boolean?)
	if not profiles[player] or not store or not storeWorks or loadFailed[player] or releasing[player] then
		return
	end
	dirty[player] = true
	if pendingSave[player] then
		return
	end
	local elapsed = if lastSaveT[player] then (os.clock() - lastSaveT[player]) else SAVE_COOLDOWN
	local delaySecs = if immediate and elapsed >= SAVE_COOLDOWN and not saving[player]
		then 0
		else math.max(0.1, SAVE_COOLDOWN - elapsed)
	pendingSave[player] = true
	task.delay(delaySecs, function()
		pendingSave[player] = nil
		if profiles[player] and not releasing[player] and dirty[player] then
			Data.save(player, false)
		end
	end)
end

function Data.release(player: Player)
	if releasing[player] then
		return
	end
	releasing[player] = true
	Data.save(player, true)
	profiles[player] = nil
	loadFailed[player] = nil
	dirty[player] = nil
	pendingSave[player] = nil
	lastSaveT[player] = nil
	releasing[player] = nil
end

task.spawn(function()
	while true do
		task.wait(60)
		local list = {}
		for p in profiles do
			if not releasing[p] then
				table.insert(list, p)
			end
		end
		for _, p in list do
			if profiles[p] and not releasing[p] and not saving[p] then
				task.spawn(Data.save, p, false)
			end
			task.wait(0.2)
		end
	end
end)

game:BindToClose(function()
	local list = {}
	for p in profiles do
		if not releasing[p] then
			table.insert(list, p)
		end
	end
	for _, p in list do
		task.spawn(Data.release, p)
	end
	local deadline = os.clock() + 25
	while (next(profiles) ~= nil or next(saving) ~= nil) and os.clock() < deadline do
		task.wait(0.05)
	end
end)

return Data

