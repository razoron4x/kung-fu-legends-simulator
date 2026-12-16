-- Leaderboards: 14 stats. Saved in ordered data stores when the place is published; in Studio or when the
-- store is unavailable the boards show the players in this server. Three physical boards on the first
-- island rotate through the stats; the Boards panel can ask for any of them.
local DataStoreService = game:GetService("DataStoreService")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local Data = require(script.Parent.Data)
local Game = require(script.Parent.Game)

local Boards = {}
local cache: { [string]: { { name: string, value: number } } } = {}
local storeWorks = true
local names: { [number]: string } = {}
local C = Color3.fromRGB

local function valueOf(d, stat: string): number
	if stat == "rank" then
		return d.rank
	elseif stat == "karma" then
		return d.karma
	end
	return d.stats[stat] or 0
end

local function show(stat: string, v: number): string
	if stat == "rank" then
		return Config.ranks[math.clamp(v, 1, #Config.ranks)].name
	elseif stat == "time" then
		return Util.time(v)
	elseif stat == "jump" then
		return Util.fmt(v) .. " studs"
	end
	return Util.fmt(v)
end
Boards.show = show

local function nameFor(userId: number): string
	if names[userId] then
		return names[userId]
	end
	local ok, n = pcall(Players.GetNameFromUserIdAsync, Players, userId)
	names[userId] = ok and n or ("Player " .. userId)
	return names[userId]
end

local function refresh(stat: string)
	local rows = {}
	local seen = {}
	for _, p in Players:GetPlayers() do
		local d = Data.get(p)
		if d then
			names[p.UserId] = p.DisplayName
			seen[p.UserId] = true
			table.insert(rows, { name = p.DisplayName, value = valueOf(d, stat) })
		end
	end
	if storeWorks then
		local ok, err = pcall(function()
			local store = DataStoreService:GetOrderedDataStore(Config.SAVE_KEY .. "_" .. stat)
			for _, p in Players:GetPlayers() do
				local d = Data.get(p)
				if d then
					store:SetAsync("u" .. p.UserId, math.floor(math.min(valueOf(d, stat), 9e15)))
				end
			end
			local page = store:GetSortedAsync(false, 10):GetCurrentPage()
			for _, entry in page do
				local userId = tonumber(string.sub(entry.key, 2))
				if userId and not seen[userId] then
					table.insert(rows, { name = nameFor(userId), value = entry.value })
				end
			end
		end)
		if not ok then
			local s = tostring(err)
			if s:find("403") or s:find("Studio access") then
				storeWorks = false
			end
		end
	end
	table.sort(rows, function(a, b)
		return a.value > b.value
	end)
	for i = #rows, 11, -1 do
		rows[i] = nil
	end
	for _, r in rows do
		r.text = show(stat, r.value)
	end
	cache[stat] = rows
	return rows
end

function Boards.top(stat: string)
	return cache[stat] or refresh(stat)
end

function Game.actions.boards(player, d, stat)
	for _, b in Config.boards do
		if b[1] == stat then
			return true, refresh(stat)
		end
	end
	return false, "Unknown board"
end

-- ===== the physical boards
local function draw(part: BasePart, title: string, rows)
	local gui = part:FindFirstChildOfClass("SurfaceGui")
	if not gui then
		gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.CanvasSize = Vector2.new(480, 640)
		gui.LightInfluence = 0
		gui.Parent = part
	end
	gui:ClearAllChildren()
	local function label(text, y, h, color, size, align)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position = UDim2.fromOffset(16, y)
		l.Size = UDim2.new(1, -32, 0, h)
		l.Font = Enum.Font.FredokaOne
		l.Text = text
		l.TextSize = size
		l.TextColor3 = color
		l.TextXAlignment = align or Enum.TextXAlignment.Center
		l.TextTruncate = Enum.TextTruncate.AtEnd
		l.Parent = gui
		return l
	end
	label(title, 10, 70, C(255, 222, 70), 48)
	for i = 1, 8 do
		local r = rows[i]
		local y = 90 + (i - 1) * 66
		local col = i == 1 and C(255, 222, 70) or i == 2 and C(222, 230, 245) or i == 3 and C(255, 170, 110) or C(255, 255, 255)
		label(r and ("%d. %s"):format(i, r.name) or ("%d. ---"):format(i), y, 60, col, 36, Enum.TextXAlignment.Left)
		label(r and r.text or "", y, 60, col, 36, Enum.TextXAlignment.Right)
	end
end

function Boards.start()
	task.spawn(function()
		local turn = 0
		while true do
			for _, part in CollectionService:GetTagged("Board") do
				local slot = part:GetAttribute("Slot") or 1
				local b = Config.boards[(turn * 3 + slot - 1) % #Config.boards + 1]
				local ok, rows = pcall(refresh, b[1])
				if ok then
					draw(part, b[2], rows)
				end
			end
			turn += 1
			task.wait(15)
		end
	end)
end

return Boards
