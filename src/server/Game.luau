-- Core gameplay: strikes (blade = coins, kung fu = chi), combo + dual flow, ranks, rebirth, shops, pets,
-- eggs, fusion, islands, codes, daily rewards. Everything the client shows is decided here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local R = require(Shared.Remotes)
local Data = require(script.Parent.Data)
local World = require(script.Parent.World)

local Game = {}
local state: { [Player]: any } = {} -- transient per-player (not saved)
local rng = Random.new()
Game.state = state

local function now()
	return os.clock()
end

-- ===== replication
local ATTRS = { "coins", "chi", "mastery", "rank", "rebirths", "sword", "style", "aura", "island" }
function Game.push(player: Player)
	local d = Data.get(player)
	if not d then
		return
	end
	for _, k in ATTRS do
		player:SetAttribute(k, d[k])
	end
	-- equipped pets as "id,id,id" so every client can draw them
	local ids = {}
	for _, uid in d.equipped do
		for _, p in d.pets do
			if p.uid == uid then
				table.insert(ids, p.id)
			end
		end
	end
	player:SetAttribute("pets", table.concat(ids, ","))
end

function Game.sync(player: Player)
	local d = Data.get(player)
	if not d then
		return
	end
	Game.push(player)
	R.Sync:FireClient(player, {
		swords = d.swords, styles = d.styles, auras = d.auras, pets = d.pets, equipped = d.equipped,
		sword = d.sword, style = d.style, aura = d.aura, rank = d.rank, rebirths = d.rebirths,
		lastFreeEgg = d.lastFreeEgg, streak = d.streak, lastDaily = d.lastDaily, codes = d.codes,
		strikes = d.strikes, hatched = d.hatched, bossKills = d.bossKills, coins = d.coins, chi = d.chi, mastery = d.mastery,
	})
end

function Game.notify(player: Player, text: string, kind: string?)
	R.Notify:FireClient(player, text, kind or "info")
end

function Game.addPet(d, id: string)
	local uid = d.nextUid
	d.nextUid += 1
	table.insert(d.pets, { uid = uid, id = id })
	return uid
end

-- ===== training
local function root(player: Player): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function bossDamageHook(player: Player, dmg: number)
	local Events = Game.events
	if Events and Events.damageBoss then
		Events.damageBoss(player, dmg)
	end
end

R.Train.OnServerEvent:Connect(function(player: Player, kind: any)
	local d = Data.get(player)
	local st = state[player]
	local hrp = root(player)
	if not d or not st or not hrp or (kind ~= "blade" and kind ~= "fist") then
		return
	end
	local t = now()
	-- token bucket: MAX_CPS tokens per second, burst of 3
	st.tokens = math.min(3, st.tokens + (t - st.tokenT) * Config.MAX_CPS)
	st.tokenT = t
	if st.tokens < 1 then
		return
	end
	st.tokens -= 1

	-- combo: chain strikes within 1.25s. Dual Flow: alternating blade and fist
	if t - st.lastT > 1.25 then
		st.combo = 0
	end
	local flow = st.lastKind ~= nil and st.lastKind ~= kind and (t - st.lastT) < 1.1
	st.combo = math.min(60, st.combo + 1)
	st.lastT, st.lastKind = t, kind
	local comboFrac = math.min(1, st.combo / 40)

	local ring = World.ringAt(hrp.Position)
	local imult = ring and ring.mult or 1
	local coins = Util.coinGain(d, imult, comboFrac, flow)
	local chi = Util.chiGain(d, imult, comboFrac, flow)
	local mastery = Util.common(d, imult, comboFrac, flow) * 0.5
	-- the weapon you swing feeds its own currency fully, the other path trickles
	if kind == "blade" then
		d.coins += coins
		d.chi += chi * 0.15
	else
		d.chi += chi
		d.coins += coins * 0.15
	end
	d.mastery += mastery
	d.strikes += 1
	player:SetAttribute("coins", d.coins)
	player:SetAttribute("chi", d.chi)
	player:SetAttribute("mastery", d.mastery)

	-- pick the move (cycles through the style's three attacks / blade slashes)
	st.moveI = (st.moveI % 3) + 1
	local moveName, anim
	if kind == "fist" then
		local style = Util.byId(Config.styles, d.style)
		local mv = style.moves[st.moveI]
		moveName, anim = mv[1], mv[2]
	else
		local names = { "slashR", "slashL", "overhead" }
		anim = names[st.moveI]
		moveName = ({ "Rising Cut", "Crosswind", "Heaven Splitter" })[st.moveI]
	end
	local gainShown = kind == "blade" and coins or chi
	local pos = hrp.Position
	for _, other in Players:GetPlayers() do
		local oh = root(other)
		if oh and (oh.Position - pos).Magnitude < 260 then
			R.Fx:FireClient(other, "strike", player, kind, anim, moveName, st.combo, flow)
		end
	end
	R.Combo:FireClient(player, st.combo, comboFrac, flow, gainShown, kind, ring ~= nil and imult or 1, moveName)
	bossDamageHook(player, 6 + 3 * (Util.byId(Config.swords, d.sword).tier + Util.byId(Config.styles, d.style).tier))
end)

-- ===== actions
local actions = {}
Game.actions = actions

local function owns(d, kind, id)
	return d[kind][id] == true
end

local function priceOf(def, d)
	return def.price
end

local function buyItem(player, d, listName, ownKey, equipKey, id, currency)
	local def = Util.byId(Config[listName], id)
	if not def then
		return false, "Unknown item"
	end
	if d[ownKey][id] then
		return false, "Already owned"
	end
	local cost = def.price
	if d[currency] < cost then
		return false, ("Need %s %s"):format(Util.fmt(cost), currency == "coins" and "Coins" or "Chi")
	end
	d[currency] -= cost
	d[ownKey][id] = true
	d[equipKey] = id
	return true, "Bought " .. def.name
end

function actions.buy_sword(player, d, id)
	return buyItem(player, d, "swords", "swords", "sword", id, "coins")
end
function actions.buy_style(player, d, id)
	return buyItem(player, d, "styles", "styles", "style", id, "chi")
end
function actions.buy_aura(player, d, id)
	return buyItem(player, d, "auras", "auras", "aura", id, "chi")
end
function actions.equip_sword(player, d, id)
	if not d.swords[id] then
		return false, "Not owned"
	end
	d.sword = id
	return true, "Equipped"
end
function actions.equip_style(player, d, id)
	if not d.styles[id] then
		return false, "Not owned"
	end
	d.style = id
	return true, "Equipped"
end
function actions.equip_aura(player, d, id)
	if id == "none" then
		d.aura = nil
		return true, "Aura off"
	end
	if not d.auras[id] then
		return false, "Not owned"
	end
	d.aura = id
	return true, "Equipped"
end

function actions.equip_pet(player, d, uid)
	local idx = table.find(d.equipped, uid)
	if idx then
		table.remove(d.equipped, idx)
		return true, "Pet put away"
	end
	local owned = false
	for _, p in d.pets do
		if p.uid == uid then
			owned = true
		end
	end
	if not owned then
		return false, "Not found"
	end
	if #d.equipped >= Util.petSlots(d) then
		return false, "All pet slots full"
	end
	table.insert(d.equipped, uid)
	return true, "Pet equipped"
end

local function rollEgg(egg)
	local total = 0
	for _, w in egg.pool do
		total += w
	end
	local r = rng:NextNumber(0, total)
	for id, w in egg.pool do
		r -= w
		if r <= 0 then
			return id
		end
	end
	return next(egg.pool)
end

function Game.hatch(player, d, egg)
	local id = rollEgg(egg)
	local uid = Game.addPet(d, id)
	d.hatched += 1
	R.Hatch:FireClient(player, id, uid, egg.id)
	return id, uid
end

function actions.hatch(player, d, eggId)
	local egg = Config.eggById[eggId]
	if not egg then
		return false, "Unknown egg"
	end
	if d.rank < Config.islands[egg.island].rank then
		return false, "Reach " .. Config.ranks[Config.islands[egg.island].rank].name .. " first"
	end
	if d[egg.currency] < egg.price then
		return false, "Not enough " .. egg.currency
	end
	if #d.pets >= 150 then
		return false, "Pet storage full (fuse some!)"
	end
	d[egg.currency] -= egg.price
	Game.hatch(player, d, egg)
	return true, ""
end

function actions.freeegg(player, d)
	if os.time() - d.lastFreeEgg < 3600 then
		return false, "Free egg not ready"
	end
	d.lastFreeEgg = os.time()
	Game.hatch(player, d, Config.eggById.meadow)
	return true, ""
end

function actions.fuse(player, d, petId)
	local def = Config.petById[petId]
	if not def or def.rarity >= 5 then
		return false, "Cannot fuse that"
	end
	local picks = {}
	for _, p in d.pets do
		if p.id == petId and not table.find(d.equipped, p.uid) then
			table.insert(picks, p)
			if #picks == Config.FUSE_COUNT then
				break
			end
		end
	end
	if #picks < Config.FUSE_COUNT then
		return false, ("Need %d unequipped %s"):format(Config.FUSE_COUNT, def.name)
	end
	for _, p in picks do
		table.remove(d.pets, table.find(d.pets, p))
	end
	local pool = {}
	for _, pd in Config.pets do
		if pd.rarity == def.rarity + 1 then
			table.insert(pool, pd.id)
		end
	end
	local newId = pool[rng:NextInteger(1, #pool)]
	local uid = Game.addPet(d, newId)
	R.Hatch:FireClient(player, newId, uid, "fuse")
	return true, ""
end

function actions.rankup(player, d)
	local nextRank = Config.ranks[d.rank + 1]
	if not nextRank then
		return false, "Max rank! Try rebirth."
	end
	if d.mastery < nextRank.need then
		return false, ("Need %s Mastery"):format(Util.fmt(nextRank.need))
	end
	if d.chi < nextRank.chi then
		return false, ("Need %s Chi"):format(Util.fmt(nextRank.chi))
	end
	d.chi -= nextRank.chi
	d.rank += 1
	R.Fx:FireAllClients("rankup", player, nextRank.name, d.rank)
	return true, "Promoted to " .. nextRank.name
end

function actions.rebirth(player, d)
	if d.rank < Config.REBIRTH_RANK then
		return false, "Reach " .. Config.ranks[Config.REBIRTH_RANK].name .. " to rebirth"
	end
	d.rebirths += 1
	d.coins, d.chi, d.mastery, d.rank = 0, 0, 0, 1
	d.swords, d.styles = { bokken = true }, { wanderer = true }
	d.sword, d.style = "bokken", "wanderer"
	d.island = 1
	if #d.equipped > Util.petSlots(d) then
		d.equipped = {}
	end
	R.Fx:FireAllClients("rebirth", player, d.rebirths)
	task.defer(Game.teleport, player, 1, true)
	return true, ("Rebirth %d! Permanent x%.1f"):format(d.rebirths, Util.rebirthMult(d))
end

function Game.teleport(player: Player, id: number, force: boolean?)
	local d = Data.get(player)
	local def = Config.islands[id]
	if not d or not def then
		return false, "No such island"
	end
	if not force and d.rank < def.rank then
		return false, ("Reach %s to enter %s"):format(Config.ranks[def.rank].name, def.name)
	end
	local c = player.Character
	if not c then
		return false
	end
	d.island = id
	c:PivotTo(CFrame.new(World.spawnPoint(id)) * CFrame.Angles(0, math.pi, 0))
	R.Fx:FireClient(player, "arrive", def.id)
	Game.push(player)
	return true, "Welcome to " .. def.name
end

function actions.travel(player, d, id)
	return Game.teleport(player, id)
end

function actions.code(player, d, text)
	text = string.upper(tostring(text or "")):gsub("%s", "")
	local c = Config.codes[text]
	if not c then
		return false, "That code does not exist"
	end
	if d.codes[text] then
		return false, "Already redeemed"
	end
	d.codes[text] = true
	d.coins += c.coins or 0
	d.chi += c.chi or 0
	if c.egg then
		Game.hatch(player, d, Config.eggById[c.egg])
	end
	return true, "Code redeemed!"
end

function actions.daily(player, d)
	local day = math.floor(os.time() / 86400)
	local last = math.floor(d.lastDaily / 86400)
	if day == last then
		return false, "Come back tomorrow"
	end
	d.streak = (day == last + 1) and math.min(d.streak + 1, 30) or 1
	d.lastDaily = os.time()
	local reward = 1500 * d.streak * Util.rebirthMult(d)
	d.coins += reward
	d.chi += reward * 0.4
	return true, ("Day %d streak! +%s Coins, +%s Chi"):format(d.streak, Util.fmt(reward), Util.fmt(reward * 0.4))
end

R.Do.OnServerInvoke = function(player: Player, action: any, arg: any)
	local fn = actions[action]
	local d = Data.get(player)
	if type(action) ~= "string" or not fn or not d then
		return false, "Not ready"
	end
	if arg ~= nil and type(arg) ~= "string" and type(arg) ~= "number" then
		return false, "Bad request"
	end
	local ok, msg = fn(player, d, arg)
	Game.sync(player)
	return ok, msg
end

-- ===== lifecycle
local function onChar(player: Player, char: Model)
	local d = Data.get(player)
	if not d then
		return
	end
	task.wait(0.15)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = 18
		hum.JumpPower = 55
	end
	if d.island and d.island > 1 and char.Parent then
		char:PivotTo(CFrame.new(World.spawnPoint(d.island)))
	end
end

function Game.join(player: Player)
	local d = Data.load(player)
	if not player.Parent then
		return
	end
	state[player] = { tokens = 3, tokenT = now(), lastT = 0, combo = 0, moveI = 0, lastKind = nil }
	-- offline chi: pets and breathing keep working while you are away (max 2h)
	local away = d.lastSeen > 0 and math.min(os.time() - d.lastSeen, 7200) or 0
	if away > 120 then
		local gain = Util.chiGain(d, 1, 0, false) * away * 0.2
		d.chi += gain
		task.delay(6, Game.notify, player, ("Your dojo meditated while you were away: +%s Chi"):format(Util.fmt(gain)), "good")
	end
	Game.sync(player)
	player.CharacterAdded:Connect(function(c)
		onChar(player, c)
	end)
	if player.Character then
		task.spawn(onChar, player, player.Character)
	end
	task.delay(4, function()
		if player.Parent and os.time() // 86400 ~= d.lastDaily // 86400 then
			Game.notify(player, "Daily reward ready! Open the Rewards tab.", "good")
		end
	end)
end

function Game.leave(player: Player)
	Data.release(player)
	state[player] = nil
end

-- anything that falls off the world goes home
task.spawn(function()
	while true do
		task.wait(1)
		for _, p in Players:GetPlayers() do
			local h = root(p)
			if h and h.Position.Y < -150 then
				Game.teleport(p, (Data.get(p) or { island = 1 }).island or 1, true)
			end
		end
	end
end)

return Game
