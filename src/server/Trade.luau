-- Player trading: request/accept, both sides add pets, blades, styles, auras and gems, both LOCK, then both
-- CONFIRM. Any change unlocks everyone (no bait-and-switch). A fairness meter compares offered value.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local R = require(ReplicatedStorage.Shared.Remotes)
local Data = require(script.Parent.Data)
local Game = require(script.Parent.Game)

local Trade = {}
local pending: { [Player]: { from: Player, t: number } } = {} -- keyed by target
local session: { [Player]: any } = {} -- both players point at the same table

local function find(d, kind, id)
	if kind == "pet" then
		for _, p in d.pets do
			if p.uid == id then
				return p
			end
		end
	end
end

local function itemValue(kind, ident, petId)
	if kind == "pet" then
		local def = Config.petById[petId and petId.id]
		return def and Config.cloneCost(def, petId.evo or 0) * (1 + ((petId.lvl or 1) - 1) * 0.02) or 0
	end
	local list = kind == "sword" and Config.swords or kind == "style" and Config.styles or Config.auras
	local def = Util.byId(list, ident)
	return def and def.price * 1.2 or 0
end

local function view(s, me: Player)
	local other = s.a == me and s.b or s.a
	local function side(p)
		local o = s.offer[p]
		local items, val = {}, o.gems
		local d = Data.get(p)
		for _, it in o.items do
			local pet = it.kind == "pet" and find(d, "pet", it.id) or nil
			table.insert(items, { kind = it.kind, id = it.id, petId = pet and pet.id, evo = pet and pet.evo or 0, lvl = pet and pet.lvl or 1 })
			val += itemValue(it.kind, it.id, pet)
		end
		return { items = items, gems = o.gems, locked = s.locked[p], confirmed = s.confirmed[p], value = val }
	end
	local wait = s.lockT and math.max(0, 5 - (os.clock() - s.lockT)) or nil
	return { type = "session", partner = other.DisplayName, partnerId = other.UserId, mine = side(me), theirs = side(other), wait = wait }
end

local function push(s)
	R.TradeSync:FireClient(s.a, view(s, s.a))
	R.TradeSync:FireClient(s.b, view(s, s.b))
end

local function close(s, text)
	for _, p in { s.a, s.b } do
		session[p] = nil
		if p.Parent then
			R.TradeSync:FireClient(p, { type = "closed", text = text })
		end
	end
end

local function unlock(s)
	s.lockT = nil
	s.locked[s.a], s.locked[s.b] = false, false
	s.confirmed[s.a], s.confirmed[s.b] = false, false
end

local function validate(s)
	for _, p in { s.a, s.b } do
		local d = Data.get(p)
		local partner = p == s.a and s.b or s.a
		local pd = Data.get(partner)
		local o = s.offer[p]
		if not d or not pd then
			return false, "A player left"
		end
		if o.gems > d.gems then
			return false, p.DisplayName .. " does not have those gems"
		end
		for _, it in o.items do
			if it.kind == "pet" then
				if not find(d, "pet", it.id) or table.find(d.equipped, it.id) then
					return false, "A pet is no longer tradeable"
				end
			else
				local key = it.kind == "sword" and "swords" or it.kind == "style" and "styles" or "auras"
				if not d[key][it.id] then
					return false, "An item is missing"
				end
				if pd[key][it.id] then
					return false, partner.DisplayName .. " already owns " .. it.id
				end
			end
		end
	end
	return true
end

local function finish(s)
	local ok, why = validate(s)
	if not ok then
		close(s, why)
		return
	end
	local da, db = Data.get(s.a), Data.get(s.b)
	local function move(from, to, o)
		from.gems -= o.gems
		to.gems += o.gems
		for _, it in o.items do
			if it.kind == "pet" then
				local p = find(from, "pet", it.id)
				table.remove(from.pets, table.find(from.pets, p))
				table.insert(to.pets, { uid = to.nextUid, id = p.id, evo = p.evo or 0, lvl = p.lvl or 1, xp = p.xp or 0 })
				to.nextUid += 1
			else
				local key = it.kind == "sword" and "swords" or it.kind == "style" and "styles" or "auras"
				from[key][it.id] = nil
				to[key][it.id] = true
				local eq = it.kind
				if from[eq] == it.id then
					from[eq] = ({ sword = "bokken", style = "wanderer" })[eq]
				end
			end
		end
	end
	if #da.pets - #s.offer[s.a].items + #s.offer[s.b].items > Util.petStorage(da) or #db.pets - #s.offer[s.b].items + #s.offer[s.a].items > Util.petStorage(db) then
		close(s, "Not enough pet storage")
		return
	end
	move(da, db, s.offer[s.a])
	move(db, da, s.offer[s.b])
	Game.stat(da, "trades", 1)
	Game.stat(db, "trades", 1)
	Game.sync(s.a)
	Game.sync(s.b)
	Data.saveSoon(s.a, true)
	Data.saveSoon(s.b, true)
	Game.notify(s.a, "Trade complete!", "good")
	Game.notify(s.b, "Trade complete!", "good")
	R.Fx:FireClient(s.a, "tradeDone")
	R.Fx:FireClient(s.b, "tradeDone")
	close(s, "Trade complete")
end

local A = Game.actions

function A.trade_request(player, d, userId)
	local target = Players:GetPlayerByUserId(tonumber(userId) or 0)
	if not target or target == player then
		return false, "Player not found"
	end
	if session[player] or session[target] then
		return false, "Someone is already trading"
	end
	pending[target] = { from = player, t = os.clock() }
	R.TradeSync:FireClient(target, { type = "request", from = player.DisplayName, fromId = player.UserId })
	return true, "Request sent to " .. target.DisplayName
end

function A.trade_decline(player)
	local p = pending[player]
	pending[player] = nil
	if p and p.from.Parent then
		Game.notify(p.from, player.DisplayName .. " declined the trade", "bad")
	end
	return true, ""
end

function A.trade_accept(player, d, userId)
	local p = pending[player]
	if not p or p.from.UserId ~= tonumber(userId) or os.clock() - p.t > 60 or not p.from.Parent then
		return false, "Request expired"
	end
	pending[player] = nil
	if session[player] or session[p.from] then
		return false, "Busy"
	end
	local s = { a = p.from, b = player, offer = {}, locked = {}, confirmed = {} }
	s.offer[s.a] = { items = {}, gems = 0 }
	s.offer[s.b] = { items = {}, gems = 0 }
	session[s.a], session[s.b] = s, s
	push(s)
	return true, ""
end

function A.trade_add(player, d, key)
	local s = session[player]
	if not s or type(key) ~= "string" then
		return false, "Not trading"
	end
	local kind, id = key:match("^(%a+):(.+)$")
	if not kind then
		return false, "Bad item"
	end
	if kind == "pet" then
		id = tonumber(id)
		if not id or not find(d, "pet", id) or table.find(d.equipped, id) then
			return false, "Unequip that pet first"
		end
	else
		return false, "Only pets and Gems can be traded"
	end
	local o = s.offer[player]
	for _, it in o.items do
		if it.kind == kind and it.id == id then
			return false, "Already offered"
		end
	end
	if #o.items >= 8 then
		return false, "Max 8 items"
	end
	table.insert(o.items, { kind = kind, id = id })
	unlock(s)
	push(s)
	return true, ""
end

function A.trade_remove(player, d, key)
	local s = session[player]
	if not s then
		return false
	end
	local o = s.offer[player]
	for i, it in o.items do
		if it.kind .. ":" .. tostring(it.id) == key then
			table.remove(o.items, i)
			break
		end
	end
	unlock(s)
	push(s)
	return true, ""
end

function A.trade_gems(player, d, n)
	local s = session[player]
	n = math.floor(tonumber(n) or 0)
	if not s then
		return false
	end
	s.offer[player].gems = math.clamp(n, 0, math.floor(d.gems))
	unlock(s)
	push(s)
	return true, ""
end

function A.trade_lock(player)
	local s = session[player]
	if not s then
		return false
	end
	s.locked[player] = not s.locked[player]
	s.confirmed[s.a], s.confirmed[s.b] = false, false
	-- both locked: a 5 second look-it-over delay before anyone can confirm
	s.lockT = (s.locked[s.a] and s.locked[s.b]) and os.clock() or nil
	push(s)
	return true, ""
end

function A.trade_confirm(player)
	local s = session[player]
	if not s or not (s.locked[s.a] and s.locked[s.b]) then
		return false, "Both players must lock first"
	end
	if not s.lockT or os.clock() - s.lockT < 5 then
		return false, "Look it over... confirm unlocks in a few seconds"
	end
	s.confirmed[player] = true
	if s.confirmed[s.a] and s.confirmed[s.b] then
		finish(s)
	else
		push(s)
	end
	return true, ""
end

function A.trade_cancel(player)
	local s = session[player]
	if s then
		close(s, "Trade cancelled")
	end
	return true, ""
end

Players.PlayerRemoving:Connect(function(p)
	pending[p] = nil
	local s = session[p]
	if s then
		close(s, p.DisplayName .. " left")
	end
end)

return Trade
