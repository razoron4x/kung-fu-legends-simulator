-- Core gameplay. Blade swings fill your belt with Might, the sell ring turns Might into Coins, Kung Fu earns
-- Chi. Shops, ranks, skills, elements, pets (hatch, evolve, clone, XP), chests, wheel, karma, codes.
-- Everything the client shows is decided here.
local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")
local GroupService = game:GetService("GroupService")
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

local function root(player: Player): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end
Game.root = root

-- ===== replication
local ATTRS = { "might", "coins", "chi", "gems", "souls", "karma", "path", "rank", "sword", "style", "aura", "belt", "island", "star", "auto", "auraHide", "skin" }
function Game.push(player: Player)
	local d = Data.get(player)
	if not d then
		return
	end
	for _, k in ATTRS do
		player:SetAttribute(k, d[k])
	end
	player:SetAttribute("cap", Util.cap(d))
	player:SetAttribute("jumps", d.skills.jump)
	-- equipped pets as "id:evo,id:evo" so every client can draw them
	local ids = {}
	for _, uid in d.equipped do
		for _, p in d.pets do
			if p.uid == uid then
				table.insert(ids, p.id .. ":" .. (p.evo or 0))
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
	R.Sync:FireClient(player, d, os.time())
end

function Game.notify(player: Player, text: string, kind: string?)
	R.Notify:FireClient(player, text, kind or "info")
end

function Game.stat(d, key: string, add: number)
	d.stats[key] = (d.stats[key] or 0) + add
end

function Game.addPet(d, id: string, evo: number?)
	local uid = d.nextUid
	d.nextUid += 1
	table.insert(d.pets, { uid = uid, id = id, evo = evo or 0, lvl = 1, xp = 0 })
	return uid
end

function Game.findPet(d, uid)
	for i, p in d.pets do
		if p.uid == uid then
			return p, i
		end
	end
	return nil
end

local function applyHumanoid(player: Player)
	local d = Data.get(player)
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if d and hum then
		hum.WalkSpeed = Config.RUN_SPEED * (1 + (d.skills.speed - 1) * 0.1)
		hum.UseJumpPower = true
		hum.JumpPower = 55
	end
end

Game.applyHumanoid = applyHumanoid

function Game.addSouls(d, n: number): number
	if d.kskills.reaper then
		n *= 2
	end
	d.souls += n
	return n
end

function Game.addKarma(player, d, n: number)
	if d.path == "" then
		return 0
	end
	d.karma += n
	return n
end

-- generic reward table: coins, chi, gems, souls, auto (secs), boost + secs, egg, spin, chiScale, coinScale, pets
-- exact = a Robux purchase or a code: pays in full, undoing Config.PROGRESSION on the income-scaled parts
function Game.grant(player: Player, d, r, scale: number?, exact: boolean?): string
	local parts = {}
	local k = scale or 1
	local full = exact and 1 / Config.PROGRESSION or 1
	local coins = (r.coins or 0) * k + (r.coinScale or 0) * Util.income(d) * full
	local chi = (r.chi or 0) * k + (r.chiScale or 0) * Util.chiIncome(d) * full
	if coins > 0 then
		d.coins += coins
		Game.stat(d, "coins", coins)
		table.insert(parts, "+" .. Util.fmt(coins) .. " Coins")
	end
	if chi > 0 then
		d.chi += chi
		Game.stat(d, "chi", chi)
		table.insert(parts, "+" .. Util.fmt(chi) .. " Chi")
	end
	if r.gems then
		d.gems += r.gems
		table.insert(parts, "+" .. r.gems .. " Gems")
	end
	if r.souls then
		table.insert(parts, "+" .. Game.addSouls(d, r.souls) .. " Souls")
	end
	if r.auto then
		d.auto += r.auto
		table.insert(parts, "+" .. r.auto // 60 .. " min Auto-Train")
	end
	local BOOST_NAME = { coins = "x2 Coins", chi = "x2 Chi", autosell = "Auto-Sell", luck = "x2 Luck" }
	if r.boost then
		d.boosts[r.boost] = math.max(d.boosts[r.boost] or 0, os.time()) + r.secs
		table.insert(parts, BOOST_NAME[r.boost] .. " for " .. r.secs // 60 .. " min")
	end
	if r.boosts then
		-- several timed boosts at once (Power Hour)
		for key, secs in r.boosts do
			d.boosts[key] = math.max(d.boosts[key] or 0, os.time()) + secs
			table.insert(parts, BOOST_NAME[key] .. " for " .. secs // 60 .. " min")
		end
	end
	if r.seasonPremium or r.seasonTiers then
		Game.seasonCheck(player, d)
	end
	if r.seasonPremium then
		d.season.premium = true
		table.insert(parts, Config.SEASON.name .. " Premium Pass")
	end
	if r.seasonTiers then
		Game.seasonAdd(player, d, r.seasonTiers * Config.SEASON.tierXp, true)
		table.insert(parts, "+" .. r.seasonTiers .. " season tiers")
	end
	if r.spin then
		d.extraSpins += r.spin
		table.insert(parts, "+" .. r.spin .. " wheel spin")
	end
	local eggDef = r.egg and Config.eggById[r.egg]
	if r.eggBest then
		for _, e in Config.eggs do
			if not e.premium and d.found[tostring(e.island)] then
				eggDef = e
			end
		end
	end
	if eggDef then
		for _ = 1, r.eggCount or 1 do
			Game.hatch(player, d, eggDef)
		end
		table.insert(parts, eggDef.name)
	end
	if r.restore then
		-- put the daily calendar back as if yesterday had been claimed
		d.dailyLast = os.time() // 86400 - 1
		table.insert(parts, "Daily streak restored")
	end
	if r.skin then
		d.skins[r.skin] = true
		d.skin = r.skin
		table.insert(parts, Util.byId(Config.skins, r.skin).name .. " skin")
	end
	if r.pets then
		for _, id in r.pets do
			Game.addPet(d, id)
		end
		table.insert(parts, #r.pets .. " pets")
	end
	return table.concat(parts, ", ")
end

-- ===== selling
function Game.sell(player: Player, d): number
	if d.might <= 0 then
		return 0
	end
	local coins = d.might * Util.sellMult(d)
	d.might = 0
	d.coins += coins
	Game.stat(d, "coins", coins)
	Game.stat(d, "sold", 1)
	player:SetAttribute("might", 0)
	player:SetAttribute("coins", d.coins)
	R.Fx:FireClient(player, "sell", coins)
	if d.tut == 2 then
		Game.tut(player, d, 3)
	end
	return coins
end

-- ===== tutorial: 1 swing, 2 sell, 3 buy a blade, 4 train kung fu, 5 hatch a pet, 6 done
function Game.tut(player: Player, d, step: number)
	if d.tut < step then
		d.tut = step
		player:SetAttribute("tut", step)
	end
end

-- ===== training
Game.hooks = { strike = {} } -- lists of callbacks, filled by Events (boss) and Social (duels)
local function hook(name: string, ...)
	for _, fn in Game.hooks[name] do
		fn(...)
	end
end

local function petXp(player: Player, d, amount: number)
	local changed = false
	for _, uid in d.equipped do
		local p = Game.findPet(d, uid)
		if p and p.lvl < Config.PET_MAX_LEVEL then
			p.xp += amount
			while p.lvl < Config.PET_MAX_LEVEL and p.xp >= Config.petXpNeed(p.lvl) do
				p.xp -= Config.petXpNeed(p.lvl)
				p.lvl += 1
				changed = true
			end
		end
	end
	if changed then
		player:SetAttribute("cap", Util.cap(d))
		R.Fx:FireClient(player, "petlevel")
	end
end

-- a player air-jumped: tell everyone else so they see the flip too
R.AirJump.OnServerEvent:Connect(function(player: Player)
	local st = state[player]
	local t = os.clock()
	if not st or t - (st.lastFlip or 0) < 0.2 then
		return
	end
	st.lastFlip = t
	for _, other in Players:GetPlayers() do
		if other ~= player then
			R.Fx:FireClient(other, "airflip", player)
		end
	end
end)

R.Train.OnServerEvent:Connect(function(player: Player, kind: any, isAuto: any)
	local d = Data.get(player)
	local st = state[player]
	local hrp = root(player)
	if not d or not st or not hrp or (kind ~= "blade" and kind ~= "fist" and kind ~= "star") then
		return
	end
	local t = now()
	if isAuto == true and not (st.auto and (d.auto > 0 or Util.has(d, "autoswing"))) then
		return
	end
	-- token bucket: max strikes per second, burst of 3
	st.tokens = math.min(3, st.tokens + (t - st.tokenT) * Util.maxCps(d))
	st.tokenT = t
	if st.tokens < 1 then
		return
	end
	st.tokens -= 1

	local ring = World.ringAt(hrp.Position)
	local rmult = ring and ring.ring or 1

	if kind == "star" then
		local star = Config.stars[d.star]
		if not star or t - st.starT < 0.8 then
			return
		end
		st.starT = t
		local gain = Util.starGain(d, rmult)
		local cap = Util.cap(d)
		local add = math.min(gain, math.max(0, cap - d.might))
		d.might += add
		Game.stat(d, "might", add)
		player:SetAttribute("might", d.might)
		R.Fx:FireAllClients("star", player, d.star, gain)
		hook("strike", player, d, "star")
		return
	end

	-- combo: chain strikes within 1.25s. Dual Flow: alternating blade and fist
	if t - st.lastT > 1.25 then
		st.combo = 0
	end
	local flow = st.lastKind ~= nil and st.lastKind ~= kind and (t - st.lastT) < 1.1
	st.combo = math.min(60, st.combo + 1)
	st.lastT, st.lastKind = t, kind
	local comboFrac = math.min(1, st.combo / 40)

	local gainShown
	local full = false
	if kind == "blade" then
		local gain = Util.mightGain(d, rmult, comboFrac, flow)
		local cap = Util.cap(d)
		local add = math.min(gain, math.max(0, cap - d.might))
		d.might += add
		Game.stat(d, "might", add)
		gainShown = gain
		full = d.might >= cap
		player:SetAttribute("might", d.might)
		if full then
			if (d.boosts.autosell or 0) > os.time() then
				Game.sell(player, d)
				full = false
			elseif t - st.fullT > 30 then
				st.fullT = t
				Game.notify(player, "Belt is full! Press SELL NOW or step into the yellow ring.", "info")
			end
		end
		if d.tut == 1 and (full or (cap == math.huge and d.might > 0)) then
			Game.tut(player, d, 2)
		end
	else
		local gain = Util.chiGain(d, rmult, comboFrac, flow)
		d.chi += gain
		Game.stat(d, "chi", gain)
		gainShown = gain
		player:SetAttribute("chi", d.chi)
		-- style mastery
		local before = Util.styleLevel(d, d.style)
		d.styleXp[d.style] = (d.styleXp[d.style] or 0) + 1
		local after = Util.styleLevel(d, d.style)
		if after > before then
			Game.notify(player, ("%s mastery %d! +%d%% Chi"):format(Util.byId(Config.styles, d.style).name, after, after * 10), "good")
			Game.sync(player)
		end
		if d.tut == 4 and d.chi >= Config.eggs[1].price then
			Game.tut(player, d, 5)
		end
	end
	Game.stat(d, "strikes", 1)
	petXp(player, d, st.petZone or 1) -- petZone is the training ground's multiplier (x4, x6)

	-- pick the move (cycles through the style's three attacks / blade slashes)
	local style = Util.byId(Config.styles, d.style)
	st.moveI = (st.moveI % (kind == "fist" and #style.moves or 3)) + 1
	local moveName, anim
	if kind == "fist" then
		local mv = style.moves[st.moveI]
		moveName, anim = mv[1], mv[2]
	else
		anim = ({ "slashR", "slashL", "overhead" })[st.moveI]
		moveName = ({ "Rising Cut", "Crosswind", "Heaven Splitter" })[st.moveI]
	end
	local pos = hrp.Position
	for _, other in Players:GetPlayers() do
		local oh = root(other)
		if oh and (oh.Position - pos).Magnitude < 260 then
			R.Fx:FireClient(other, "strike", player, kind, anim, moveName, st.combo, flow)
		end
	end
	R.Combo:FireClient(player, st.combo, comboFrac, flow, gainShown, kind, rmult, moveName, full)
	hook("strike", player, d, kind)
	-- open sparring: outside the safe plazas a strike hurts another player standing right in front of you
	if not st.duel and not World.safeAt(hrp.Position) and not World.arenaAt(hrp.Position) then
		for _, other in Players:GetPlayers() do
			local oh = other ~= player and root(other)
			local hum = oh and oh.Parent:FindFirstChildOfClass("Humanoid")
			local ost = state[other]
			if oh and hum and hum.Health > 0 and not (ost and ost.duel) and not World.safeAt(oh.Position) then
				local off = oh.Position - hrp.Position
				if off.Magnitude < 9 and hrp.CFrame.LookVector:Dot(off.Unit) > 0.2 then
					hum:TakeDamage(kind == "blade" and 12 or 9)
					if hum.Health <= 0 then
						Game.notify(player, "You knocked out " .. other.DisplayName .. "!", "good")
						Game.notify(other, player.DisplayName .. " knocked you out. The plaza in the middle of each island is safe.", "info")
					end
				end
			end
		end
	end
end)

-- ===== actions
local actions = {}
Game.actions = actions

local CUR = { coins = "Coins", chi = "Chi", gems = "Gems", souls = "Souls" }
local function pay(d, cur: string, cost: number)
	if d[cur] < cost then
		return false, ("Need %s %s"):format(Util.fmt(cost), CUR[cur])
	end
	d[cur] -= cost
	return true
end

-- group membership. Player:IsInGroup is cached for about a minute on the server, so a player who just joined
-- through the in-game prompt still reads as "not in group". When it says no, ask GroupService:GetGroupsAsync,
-- which is not cached (limited to once every 5 seconds per player so CLAIM spam cannot flood the web API).
local groupChecked = setmetatable({}, { __mode = "k" })
local function inGroup(player: Player): (boolean, boolean)
	local ok, member = pcall(player.IsInGroup, player, Config.GROUP_ID)
	if ok and member then
		return true, true
	end
	local last = groupChecked[player]
	if last and os.clock() - last < 5 then
		return ok, false
	end
	groupChecked[player] = os.clock()
	local ok2, groups = pcall(GroupService.GetGroupsAsync, GroupService, player.UserId)
	if ok2 and type(groups) == "table" then
		for _, g in groups do
			if g.Id == Config.GROUP_ID then
				return true, true
			end
		end
		return true, false
	end
	return ok, false
end

local function found(d, island: number): boolean
	return d.found[tostring(island)] == true
end

local function bestOwned(list, owned)
	local best
	for _, def in list do
		if owned[def.id] then
			best = def
		end
	end
	return best
end

function actions.buy_sword(player, d, id)
	local def = Util.byId(Config.swords, id)
	if not def or d.swords[id] then
		return false, def and "Already owned" or "Unknown blade"
	end
	if not found(d, def.island) then
		return false, "Reach " .. Config.islands[def.island].name .. " first"
	end
	if bestOwned(Config.belts, d.belts).index < def.needBelt then
		return false, "Upgrade your belt to the " .. Config.belts[def.needBelt].name .. " to swing this blade"
	end
	local ok, msg = pay(d, "coins", Util.swordPrice(d, def))
	if not ok then
		return false, msg
	end
	d.swords[id] = true
	d.sword = bestOwned(Config.swords, d.swords).id
	if d.tut == 3 then
		Game.tut(player, d, 4)
	end
	return true, "Bought " .. def.name
end
function actions.equip_sword(player, d, id)
	if not d.swords[id] then
		return false, "Not owned"
	end
	d.sword = id
	return true, "Equipped"
end

function actions.buy_belt(player, d, id)
	local def = Util.byId(Config.belts, id)
	if not def or d.belts[id] then
		return false, def and "Already owned" or "Unknown belt"
	end
	if not found(d, def.island) then
		return false, "Reach " .. Config.islands[def.island].name .. " first"
	end
	local ok, msg = pay(d, "coins", def.price)
	if not ok then
		return false, msg
	end
	d.belts[id] = true
	d.belt = bestOwned(Config.belts, d.belts).id
	return true, "Bought " .. def.name
end
function actions.equip_belt(player, d, id)
	if not d.belts[id] then
		return false, "Not owned"
	end
	d.belt = id
	return true, "Equipped"
end

-- buy every blade or belt you can afford, cheapest first
function actions.buy_all(player, d, kind)
	local list = kind == "belts" and Config.belts or Config.swords
	local n = 0
	for _, def in list do
		if not d[kind == "belts" and "belts" or "swords"][def.id] and found(d, def.island) then
			local ok = (kind == "belts" and actions.buy_belt or actions.buy_sword)(player, d, def.id)
			if not ok then
				break
			end
			n += 1
		end
	end
	return n > 0, n > 0 and ("Bought %d item%s"):format(n, n == 1 and "" or "s") or "Nothing affordable yet"
end

function actions.buy_star(player, d)
	local def = Config.stars[d.star + 1]
	if not def then
		return false, "Best stars owned"
	end
	if not found(d, def.island) then
		return false, "Reach " .. Config.islands[def.island].name .. " first"
	end
	local ok, msg = pay(d, "coins", def.price)
	if not ok then
		return false, msg
	end
	d.star += 1
	return true, "Bought " .. def.name .. " (press E to throw)"
end

function actions.buy_skill(player, d, name)
	local def = Config.skills[name]
	if not def then
		return false, "Unknown skill"
	end
	local level = d.skills[name]
	if level >= def.max then
		return false, "Maxed"
	end
	local needIsland = def.needIsland and def.needIsland[level + 1]
	if needIsland and not d.found[tostring(needIsland)] then
		return false, "Reach " .. Config.islands[needIsland].name .. " to unlock " .. def.label(level + 1)
	end
	local ok, msg = pay(d, "coins", def.price(level + 1))
	if not ok then
		return false, msg
	end
	d.skills[name] = level + 1
	applyHumanoid(player)
	return true, def.name .. ": " .. def.label(level + 1)
end

function actions.buy_style(player, d, id)
	local def = Util.byId(Config.styles, id)
	if not def or d.styles[id] then
		return false, def and "Already owned" or "Unknown style"
	end
	if not found(d, def.island) then
		return false, "Reach " .. Config.islands[def.island].name .. " first"
	end
	if bestOwned(Config.belts, d.belts).index < def.needBelt then
		return false, "Upgrade your belt to the " .. Config.belts[def.needBelt].name .. " to learn this Kung Fu"
	end
	local ok, msg = pay(d, "chi", def.price)
	if not ok then
		return false, msg
	end
	d.styles[id] = true
	d.style = id
	return true, "Learned " .. def.name
end
function actions.equip_style(player, d, id)
	if not d.styles[id] then
		return false, "Not owned"
	end
	d.style = id
	return true, "Equipped"
end

function actions.buy_aura(player, d, id)
	local def = Util.byId(Config.auras, id)
	if not def or d.auras[id] then
		return false, def and "Already owned" or "Unknown aura"
	end
	if def.path and d.path ~= def.path then
		return false, "Needs the " .. Config.karma[def.path].name
	end
	local met, need = Util.auraEarned(d, def)
	if met == false then
		return false, need
	elseif met == nil then
		local ok, msg = pay(d, def.cur, def.price)
		if not ok then
			return false, msg
		end
	end
	d.auras[id] = true
	d.aura = id
	return true, (met and "Earned " or "Bought ") .. def.name
end

-- ===== skins
function actions.buy_skin(player, d, id)
	local def = Util.byId(Config.skins, id)
	if not def or d.skins[id] then
		return false, def and "Already owned" or "Unknown skin"
	end
	if def.product then
		return actions.store(player, d, def.product)
	end
	if def.season then
		return false, "Earn this outfit on the Season Pass"
	end
	if not d.found[tostring(def.island)] then
		return false, "Reach " .. Config.islands[def.island].name .. " to buy this"
	end
	local ok, msg = pay(d, def.cur, def.price)
	if not ok then
		return false, msg
	end
	d.skins[id] = true
	d.skin = id
	return true, "Bought " .. def.name
end
function actions.equip_skin(player, d, id)
	if id == "none" then
		d.skin = nil
		return true, "Skin off"
	end
	if not d.skins[id] then
		return false, "Not owned"
	end
	d.skin = id
	return true, "Wearing " .. Util.byId(Config.skins, id).name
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

-- show or hide the aura you have on (the bonus stays either way)
function actions.aura_toggle(player, d)
	if not d.aura then
		return false, "Pick an aura at the Aura Shrine first"
	end
	d.auraHide = not d.auraHide
	return true, d.auraHide and "Aura hidden" or "Aura on"
end

-- teleport to the first island's SELL ring and sell the belt
function actions.sell_tp(player, d)
	if d.might <= 0 then
		return false, "Nothing to sell yet"
	end
	local hrp = root(player)
	local spot = World.sellSpot(1)
	if hrp and spot then
		d.island = 1
		player:SetAttribute("island", 1)
		hrp.Parent:PivotTo(CFrame.new(spot + Vector3.new(0, 4, 0)))
	end
	Game.sell(player, d)
	return true, ""
end

-- ===== ranks: pay Coins, multiply everything, start the climb again
function actions.rankup(player, d)
	local nextRank = Config.ranks[d.rank + 1]
	if not nextRank then
		return false, "You are the Legend of Legends!"
	end
	local ok, msg = pay(d, "coins", Util.rankPrice(d, d.rank + 1))
	if not ok then
		return false, msg
	end
	d.rank += 1
	d.might, d.coins = 0, 0
	d.swords, d.belts = { bokken = true }, { white = true }
	d.sword, d.belt, d.star = "bokken", "white", 0
	local keep = Util.has(d, "islands") or not Config.RELOCK_ISLANDS
	if not keep then
		d.found = { ["1"] = true }
		d.island = 1
		task.defer(Game.teleport, player, 1, true)
	end
	R.Fx:FireAllClients("rankup", player, nextRank.name, d.rank)
	return true, ("Promoted to %s! Everything x%s"):format(nextRank.name, tostring(nextRank.mult))
end

function Game.teleport(player: Player, id: number, force: boolean?)
	local d = Data.get(player)
	local def = Config.islands[id]
	if not d or not def then
		return false, "No such island"
	end
	-- no rank requirement, but an island must be discovered (climbed to) before you can travel to it
	if not force and id ~= 1 and not found(d, id) then
		return false, "Climb the sky path to discover " .. def.name .. " first"
	end
	local c = player.Character
	if not c then
		return false
	end
	d.island = id
	d.found[tostring(id)] = true
	c:PivotTo(CFrame.new(World.spawnPoint(id)) * CFrame.Angles(0, math.pi, 0))
	local h = root(player)
	if h then
		h.AssemblyLinearVelocity = Vector3.zero
	end
	R.Fx:FireClient(player, "arrive", def.id)
	Game.push(player)
	return true, "Welcome to " .. def.name
end

function actions.travel(player, d, id)
	return Game.teleport(player, tonumber(id) or 1)
end

-- ===== elements
function actions.element(player, d, id)
	local def = Config.elements[id]
	if not def or d.elements[id] then
		return false, def and "Already mastered" or "Unknown element"
	end
	if d.rank < def.rank then
		return false, "Needs rank " .. Config.ranks[def.rank].name
	end
	d.elements[id] = true
	R.Fx:FireAllClients("element", player, id)
	return true, def.name .. " mastered! " .. table.concat(def.perks, ", ")
end

-- ===== pets
function actions.equip_pet(player, d, uid)
	local idx = table.find(d.equipped, uid)
	if idx then
		table.remove(d.equipped, idx)
		return true, "Pet put away"
	end
	if not Game.findPet(d, uid) then
		return false, "Not found"
	end
	if #d.equipped >= Util.petSlots(d) then
		return false, "All pet slots full"
	end
	table.insert(d.equipped, uid)
	return true, "Pet equipped"
end

function actions.equip_best(player, d)
	local sorted = table.clone(d.pets)
	table.sort(sorted, function(a, b)
		return Util.petPower(a, d) > Util.petPower(b, d)
	end)
	d.equipped = {}
	for i = 1, math.min(Util.petSlots(d), #sorted) do
		table.insert(d.equipped, sorted[i].uid)
	end
	return true, "Best pets equipped"
end

function actions.delete_pet(player, d, uid)
	local p, i = Game.findPet(d, uid)
	if not p then
		return false, "Not found"
	end
	local e = table.find(d.equipped, uid)
	if e then
		table.remove(d.equipped, e)
	end
	table.remove(d.pets, i)
	return true, "Released"
end

-- luck multiplies the weight of the rare entries in the pool (lighter than Config.LUCK_RARE_WEIGHT)
local function rollEgg(egg, luck: number?)
	local l = luck or 1
	local function weight(w)
		return w < Config.LUCK_RARE_WEIGHT and w * l or w
	end
	local total = 0
	for _, w in egg.pool do
		total += weight(w)
	end
	local r = rng:NextNumber(0, total)
	for id, w in egg.pool do
		r -= weight(w)
		if r <= 0 then
			return id
		end
	end
	return next(egg.pool)
end

function Game.hatch(player, d, egg)
	local id = rollEgg(egg, Util.luck(d))
	local evo = Util.hasElementPerk(d, "hatchEvo") and 1 or 0
	local uid = Game.addPet(d, id, evo)
	local n = 1
	if Util.hasElementPerk(d, "doubleHatch") and #d.pets < Util.petStorage(d) then
		Game.addPet(d, id, evo)
		n = 2
	end
	Game.stat(d, "hatched", n)
	if #d.equipped < Util.petSlots(d) then
		table.insert(d.equipped, uid)
	end
	R.Hatch:FireClient(player, id, uid, egg.id, evo, n)
	if d.tut == 5 then
		Game.tut(player, d, 6)
	end
	return id, uid
end

function actions.hatch(player, d, eggId)
	local egg = Config.eggById[eggId]
	if not egg then
		return false, "Unknown egg"
	end
	if not found(d, egg.island) then
		return false, "Reach " .. Config.islands[egg.island].name .. " first"
	end
	if #d.pets >= Util.petStorage(d) then
		return false, "Pet storage full. Evolve or release some!"
	end
	if egg.premium then
		-- Gems can be bought, so this egg counts as a paid random item: respect the player's region policy
		local okP, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
		if not okP or (info and info.ArePaidRandomItemsRestricted) then
			return false, "This egg is not available in your region"
		end
	end
	local ok, msg = pay(d, egg.currency, egg.price)
	if not ok then
		return false, msg
	end
	Game.hatch(player, d, egg)
	return true, ""
end

-- evolve: EVOLVE_COUNT pets of the same kind and form become one of the next form
function actions.evolve(player, d, uid)
	local base = Game.findPet(d, uid)
	if not base then
		return false, "Not found"
	end
	if (base.evo or 0) >= #Config.EVOS then
		return false, "Already Eternal"
	end
	local picks = { base }
	for _, p in d.pets do
		if p ~= base and p.id == base.id and (p.evo or 0) == (base.evo or 0) and #picks < Config.EVOLVE_COUNT then
			table.insert(picks, p)
		end
	end
	if #picks < Config.EVOLVE_COUNT then
		return false, ("Need %d %s"):format(Config.EVOLVE_COUNT, Util.petName(base))
	end
	local lvl = 1
	for _, p in picks do
		lvl = math.max(lvl, p.lvl)
	end
	for i = 2, #picks do
		local _, idx = Game.findPet(d, picks[i].uid)
		table.remove(d.pets, idx)
		local e = table.find(d.equipped, picks[i].uid)
		if e then
			table.remove(d.equipped, e)
		end
	end
	base.evo = (base.evo or 0) + 1
	base.lvl = lvl
	Game.stat(d, "evolves", 1)
	R.Hatch:FireClient(player, base.id, base.uid, "evolve", base.evo, 1)
	return true, ""
end

function actions.clone(player, d, uid)
	local p = Game.findPet(d, uid)
	if not p then
		return false, "Not found"
	end
	local n = Util.has(d, "clones") and 3 or 1
	if #d.pets + n > Util.petStorage(d) then
		return false, "Pet storage full"
	end
	local ok, msg = pay(d, "gems", Util.clonePrice(d, p))
	if not ok then
		return false, msg
	end
	for _ = 1, n do
		Game.addPet(d, p.id, p.evo)
	end
	Game.stat(d, "clones", n)
	R.Hatch:FireClient(player, p.id, p.uid, "clone", p.evo, n)
	return true, ""
end

-- ===== chests
function actions.chest(player, d, id)
	local chest = Config.chestById[id]
	if not chest then
		return false, "Unknown chest"
	end
	if chest.sky then
		-- a sky chest sits halfway up a climb: you have to be standing next to it
		local spot, h = World.skyChests[id], root(player)
		if not spot or not h or (h.Position - spot).Magnitude > 45 then
			return false, "That chest is on the sky climb above " .. Config.islands[chest.island].name
		end
	elseif d.island ~= chest.island then
		return false, "That chest is on " .. Config.islands[chest.island].name
	end
	if chest.group then
		if Config.GROUP_ID == 0 then
			return false, "The group chest opens when our group launches"
		end
		local _, member = inGroup(player)
		if not member then
			return false, "Join the group to open this chest"
		end
	end
	if chest.path and d.path ~= chest.path then
		return false, d.path == "" and "Choose a karma path at the Karma Shrine first" or ("Only the " .. Config.karma[chest.path].name .. " can open this")
	end
	local wait = (d.chests[id] or 0) + Util.chestEvery(d, chest) - os.time()
	if wait > 0 then
		return false, "Opens in " .. Util.time(wait)
	end
	local scale = d.kskills.blessing and 1.25 or 1
	if chest.streak then
		local day, last = os.time() // 86400, (d.chests[id] or 0) // 86400
		d.streak = (day == last + 1) and math.min(d.streak + 1, 30) or 1
		scale *= 1 + (d.streak - 1) * 0.15
	end
	d.chests[id] = os.time()
	local text = Game.grant(player, d, { coinScale = chest.coins, chiScale = chest.chi, gems = chest.gems, souls = chest.souls }, scale)
	if chest.karma then
		Game.addKarma(player, d, chest.karma)
		text = "+" .. chest.karma .. " Karma"
	end
	R.Fx:FireClient(player, "chest", id)
	return true, chest.name .. (chest.streak and (" (day %d)"):format(d.streak) or "") .. ": " .. text
end

-- ===== daily rewards calendar
function actions.daily(player, d)
	local s = Util.dailyState(d, os.time())
	if not s.canClaim then
		return false, "Already claimed today. Come back tomorrow!"
	end
	local reward = Config.daily[s.next]
	d.dailyDay = s.next
	d.dailyLast = os.time() // 86400
	R.Fx:FireClient(player, "chest", "daily")
	return true, ("Day %d reward: %s"):format(s.next, Game.grant(player, d, reward))
end
function actions.daily_restore(player, d)
	local s = Util.dailyState(d, os.time())
	if not s.broken then
		return false, "Your streak is not broken"
	end
	return actions.store(player, d, "streak_restore")
end

-- ===== daily quests: three a day, the same three for a player all day (seeded by day and UserId)
function Game.rollQuests(player: Player, d)
	local today = os.time() // 86400
	if d.questDay == today and type(d.quests) == "table" and #d.quests > 0 then
		return false
	end
	local pool = table.clone(Config.quests)
	local rng = Random.new(today * 7919 + player.UserId % 100000)
	for i = #pool, 2, -1 do
		local j = rng:NextInteger(1, i)
		pool[i], pool[j] = pool[j], pool[i]
	end
	d.quests = {}
	for i = 1, math.min(Config.QUESTS_PER_DAY, #pool) do
		local def = pool[i]
		table.insert(d.quests, { id = def.id, base = d.stats[def.stat] or 0, claimed = false })
	end
	d.questDay = today
	return true
end
function actions.quests(player, d)
	Game.rollQuests(player, d)
	return true
end
function actions.quest_claim(player, d, i)
	Game.rollQuests(player, d)
	local q = type(i) == "number" and d.quests[i]
	if not q then
		return false, "No such quest"
	end
	if q.claimed then
		return false, "Already claimed"
	end
	local p, g = Util.questProgress(d, q)
	if p < g then
		return false, ("Not done yet: %d / %d"):format(p, g)
	end
	q.claimed = true
	local def = Util.questDef(q.id)
	R.Fx:FireClient(player, "chest", "daily")
	local text = Game.grant(player, d, def.reward)
	Game.seasonAdd(player, d, Config.SEASON.questXp)
	return true, ("Quest done! %s, +%d Season XP"):format(text, Config.SEASON.questXp)
end
function actions.quest_bonus(player, d)
	Game.rollQuests(player, d)
	local s = Util.questBonusState(d, os.time())
	if s.claimed then
		return false, "Today's bonus is claimed. New quests tomorrow!"
	elseif not s.ready then
		return false, "Finish all three quests first"
	end
	local reward = Config.questBonus[s.day]
	d.questStreak = s.streak + 1
	d.questLast = os.time() // 86400
	R.Fx:FireClient(player, "chest", "daily")
	local text = Game.grant(player, d, reward)
	Game.seasonAdd(player, d, Config.SEASON.bonusXp)
	return true, ("Quest streak day %d: %s, +%d Season XP"):format(d.questStreak, text, Config.SEASON.bonusXp)
end

-- ===== v35 Season Pass: XP from play and Daily Quests fills tiers on a free and a premium track
-- a new season (Config.SEASON.id changed) starts everyone again at tier 0; the stat snapshot means only play
-- from now on counts
local function seasonFresh(d)
	local base = {}
	for stat in Config.SEASON.play do
		base[stat] = d.stats[stat] or 0
	end
	return { id = Config.SEASON.id, xp = 0, premium = false, free = {}, prem = {}, base = base, day = 0, dayXp = 0, extra = 0 }
end
function Game.seasonCheck(player: Player, d)
	if type(d.season) ~= "table" or d.season.id ~= Config.SEASON.id then
		d.season = seasonFresh(d)
		return true
	end
	return false
end
-- add Season XP (only while the season runs, unless force: bought tiers always land) and announce new tiers
function Game.seasonAdd(player: Player, d, n: number, force: boolean?)
	Game.seasonCheck(player, d)
	if n <= 0 or not (force or Util.seasonActive(os.time())) then
		return 0
	end
	local before, extraBefore = Util.seasonTier(d)
	d.season.xp += n
	player:SetAttribute("sxp", d.season.xp)
	local after, extraAfter = Util.seasonTier(d)
	if after > before then
		Game.notify(player, ("Season tier %d reached! Claim it in SEASON."):format(after), "good")
		R.Fx:FireClient(player, "chest", "daily")
		Game.sync(player)
	elseif extraAfter > extraBefore then
		Game.notify(player, "Season bonus chest ready! Claim it in SEASON.", "good")
		Game.sync(player)
	end
	return n
end
-- once a second: turn stat growth into Season XP, up to the daily play cap
function Game.seasonTick(player: Player, d)
	Game.seasonCheck(player, d)
	local s = d.season
	local today = os.time() // 86400
	if s.day ~= today then
		s.day = today
		s.dayXp = 0
	end
	local gain = 0
	for stat, rule in Config.SEASON.play do
		local cur = d.stats[stat] or 0
		local base = s.base[stat]
		if base == nil or base > cur then
			s.base[stat] = cur
		else
			local units = (cur - base) // rule.per
			if units > 0 then
				s.base[stat] = base + units * rule.per
				gain += units * rule.xp
			end
		end
	end
	gain = math.min(gain, math.max(0, Config.SEASON.dayCap - s.dayXp))
	if gain > 0 and Util.seasonActive(os.time()) then
		s.dayXp += gain
		Game.seasonAdd(player, d, gain)
	end
end
local function seasonGrant(player, d, tier: number): (number, { string })
	local free, prem = Util.seasonClaimable(d, tier)
	local def = Config.SEASON.rewards[tier]
	local got, parts = 0, {}
	local k = tostring(tier)
	if free then
		d.season.free[k] = true
		table.insert(parts, Game.grant(player, d, def.free))
		got += 1
	end
	if prem then
		d.season.prem[k] = true
		table.insert(parts, Game.grant(player, d, def.premium))
		got += 1
	end
	return got, parts
end
function actions.season(player, d)
	Game.seasonCheck(player, d)
	player:SetAttribute("sxp", d.season.xp)
	return true
end
function actions.season_claim(player, d, tier)
	Game.seasonCheck(player, d)
	tier = type(tier) == "number" and math.floor(tier) or 0
	if not Config.SEASON.rewards[tier] then
		return false, "No such tier"
	end
	if tier > (Util.seasonTier(d)) then
		return false, "Reach tier " .. tier .. " first"
	end
	local got, parts = seasonGrant(player, d, tier)
	if got == 0 then
		return false, Util.seasonPremium(d) and "Already claimed" or "Unlock the Premium Pass for this reward"
	end
	R.Fx:FireClient(player, "chest", "daily")
	return true, ("Tier %d: %s"):format(tier, table.concat(parts, ", "))
end
function actions.season_claim_all(player, d)
	Game.seasonCheck(player, d)
	local tier = Util.seasonTier(d)
	local total = 0
	for t = 1, tier do
		total += (seasonGrant(player, d, t))
	end
	if total == 0 then
		return false, "Nothing to claim yet. Keep training!"
	end
	R.Fx:FireClient(player, "chest", "daily")
	return true, ("Claimed %d season reward%s!"):format(total, total == 1 and "" or "s")
end
function actions.season_extra(player, d)
	Game.seasonCheck(player, d)
	local _, earned = Util.seasonTier(d)
	local n = earned - (d.season.extra or 0)
	if n <= 0 then
		return false, "Fill the bar again for another bonus chest"
	end
	d.season.extra = earned
	local r = Util.seasonPremium(d) and Config.SEASON.extra.premium or Config.SEASON.extra.free
	local parts = {}
	for _ = 1, n do
		table.insert(parts, Game.grant(player, d, r))
	end
	R.Fx:FireClient(player, "chest", "daily")
	return true, ("Bonus chest%s: %s"):format(n == 1 and "" or (" x" .. n), table.concat(parts, ", "))
end

-- ===== one-time reward for joining the game's Roblox group (Roblox cannot see likes, so likes are never rewarded)
function actions.group_reward(player, d)
	if Config.GROUP_ID == 0 then
		return false, "Our group opens soon. Check back!"
	end
	if d.flags.groupReward then
		return false, "You already got the group reward. Thanks for joining!"
	end
	local ok, member = inGroup(player)
	if not ok then
		return false, "Could not check the group right now. Try again soon."
	elseif not member then
		return false, "Join the group first, then press JOIN GROUP again"
	end
	d.flags.groupReward = true
	R.Fx:FireClient(player, "chest", "group")
	return true, "Thanks for joining! " .. Game.grant(player, d, Config.GROUP_REWARD)
end

-- ===== boss arena pads
function actions.arena_tp(player, d, back)
	local c = player.Character
	local h = root(player)
	if not c or not h then
		return false, "Not ready"
	end
	-- from a higher island the pad trip starts with the hop home, so a boss call is never out of reach
	if d.island ~= 1 then
		Game.teleport(player, 1, true)
	end
	local slot = back == 2 and "high" or "low"
	local to = back == 1 and (World.spawnPoint(1) + Vector3.new(0, 0, -6)) or World.arenaSpot(slot)
	c:PivotTo(CFrame.lookAt(to, back == 1 and (to + Vector3.new(0, 0, -1)) or Vector3.new(World.arenas[slot].pos.X, to.Y, World.arenas[slot].pos.Z)))
	h.AssemblyLinearVelocity = Vector3.zero
	return true, back == 1 and "Back in the plaza" or (World.arenas[slot].name .. "! No safe zone here.")
end

-- ===== fortune wheel
local function spinsLeft(d): number
	local day = os.time() // 86400
	if d.spinDay ~= day then
		d.spinDay = day
		d.spinsUsed = 0
	end
	local free = 1 + (Util.has(d, "premium") and Config.PREMIUM.spins or 0)
	return math.max(0, free - d.spinsUsed) + d.extraSpins
end
Game.spinsLeft = spinsLeft

function actions.spin(player, d)
	if spinsLeft(d) <= 0 then
		return false, "No spins left. Come back tomorrow!"
	end
	local free = 1 + (Util.has(d, "premium") and Config.PREMIUM.spins or 0)
	if d.spinsUsed < free then
		d.spinsUsed += 1
	else
		d.extraSpins -= 1
	end
	local total = 0
	for _, p in Config.wheel do
		total += p.w
	end
	local r = rng:NextNumber(0, total)
	local pick = 1
	for i, p in Config.wheel do
		r -= p.w
		if r <= 0 then
			pick = i
			break
		end
	end
	local prize = Config.wheel[pick]
	local text = Game.grant(player, d, prize)
	return true, { index = pick, text = text }
end

-- ===== karma
function actions.karma_path(player, d, path)
	if not Config.karma[path] then
		return false, "Unknown path"
	end
	if d.path == path then
		return false, "Already on this path"
	end
	d.path = path
	d.karma = 0
	d.kskills = {}
	return true, "You walk the " .. Config.karma[path].name
end

function actions.karma_skill(player, d, id)
	local path = Config.karma[d.path]
	if not path then
		return false, "Choose a path first"
	end
	local def = Util.byId(path.skills, id)
	if not def or d.kskills[id] then
		return false, def and "Already learned" or "Not on your path"
	end
	if d.karma < def.karma then
		return false, "Needs " .. def.karma .. " Karma"
	end
	local ok, msg = pay(d, "souls", def.souls)
	if not ok then
		return false, msg
	end
	d.kskills[id] = true
	return true, "Learned " .. def.name
end

-- ===== Master's gem trades
function actions.master(player, d, id)
	local def = Util.byId(Config.trades, id)
	if not def then
		return false, "Unknown trade"
	end
	local ok, msg = pay(d, "gems", def.gems)
	if not ok then
		return false, msg
	end
	return true, Game.grant(player, d, { auto = def.auto, boost = def.boost, secs = def.secs, spin = def.spin, souls = def.souls })
end

-- ===== codes
local DEV_CODE = "SENSEIMAX"
local DEV_USERS = { [12170733368] = true }
function actions.code(player, d, text)
	text = string.upper(tostring(text or "")):gsub("%s", "")
	-- developer code: maxes the whole account. Server-only (not in the replicated Config), works in Studio
	-- or for the owner's account, and looks like a wrong code to everyone else.
	if text == DEV_CODE then
		if not (RunService:IsStudio() or DEV_USERS[player.UserId]) then
			return false, "That code does not exist"
		end
		d.rank = #Config.ranks
		d.star = #Config.stars
		for _, s in Config.swords do d.swords[s.id] = true end
		for _, s in Config.belts do d.belts[s.id] = true end
		for _, s in Config.styles do d.styles[s.id] = true end
		for _, s in Config.auras do d.auras[s.id] = true end
		d.sword = Config.swords[#Config.swords].id
		d.belt = Config.belts[#Config.belts].id
		d.style = Config.styles[#Config.styles].id
		d.aura = Config.auras[#Config.auras].id
		for _, e in Config.elementOrder do d.elements[e] = true end
		for id in Config.islands do d.found[tostring(id)] = true end
		for k, s in Config.skills do
			if type(s) == "table" and s.max then d.skills[k] = s.max end
		end
		for _, p in Config.passes do d.testFlags[p.id] = true end
		Game.refreshFlags(player, d)
		Game.seasonCheck(player, d)
		d.season.premium = true
		d.coins, d.chi, d.gems, d.souls = 1e30, 1e30, 1e9, 1e6
		d.auto = math.max(d.auto, 86400)
		-- strongest pets at the top evolution, one per slot
		local best = table.clone(Config.pets)
		table.sort(best, function(a, b) return a.boost > b.boost end)
		d.equipped = {}
		for i = 1, math.min(Util.petSlots(d), #best) do
			table.insert(d.equipped, Game.addPet(d, best[i].id, #Config.EVOS))
		end
		Game.applyHumanoid(player)
		return true, "DEV: everything maxed"
	end
	local c = Config.codes[text]
	if not c then
		return false, "That code does not exist"
	end
	if d.codes[text] then
		return false, "Already redeemed"
	end
	-- optional: ends = os.time({ year = 2027, month = 1, day = 31 }) on a code makes it expire
	if c.ends and os.time() > c.ends then
		return false, "That code has expired"
	end
	d.codes[text] = true
	return true, "Code redeemed! " .. Game.grant(player, d, c, nil, true)
end

-- ===== auto-train switch (timed, from codes, wheel and the Master)
function actions.auto(player, d, on)
	local st = state[player]
	if on == 1 and d.auto <= 0 and not Util.has(d, "autoswing") then
		st.auto = false
		return false, "No auto-train time. Spin the wheel or use a code!"
	end
	st.auto = on == 1
	return true, st.auto and "Auto-train on" or "Auto-train off"
end

-- ===== store
function actions.store(player, d, id)
	local pass = Util.byId(Config.passes, id)
	local product = Util.byId(Config.products, id)
	if pass then
		if pass.passId == 0 then
			return false, "The store opens when the game launches"
		end
		MarketplaceService:PromptGamePassPurchase(player, pass.passId)
		return true, ""
	elseif product then
		if product.productId == 0 then
			return false, "The store opens when the game launches"
		end
		if product.seasonPremium or product.seasonTiers then
			Game.seasonCheck(player, d)
			if not Util.seasonActive(os.time()) then
				return false, "This season is over. A new one starts soon!"
			elseif product.seasonPremium and Util.seasonPremium(d) then
				return false, "You already have this season's Premium Pass"
			elseif product.seasonTiers and not product.seasonPremium and (Util.seasonTier(d)) >= #Config.SEASON.rewards then
				return false, "You have every tier already!"
			end
		end
		MarketplaceService:PromptProductPurchase(player, product.productId)
		return true, ""
	end
	return false, "Unknown item"
end

MarketplaceService.ProcessReceipt = function(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local d = player and Data.get(player)
	if not d then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	for _, product in Config.products do
		if product.productId ~= 0 and product.productId == info.ProductId then
			Game.notify(player, "Thank you! " .. Game.grant(player, d, product, nil, true), "good")
			Game.sync(player)
			Data.saveSoon(player, true)
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

-- passes bought during this visit. Roblox's ownership check can keep answering "not owned" for a while
-- after a purchase (and always does for Studio test purchases), so a finished purchase counts at once.
local boughtNow = setmetatable({}, { __mode = "k" })
function Game.refreshFlags(player: Player, d)
	d.flags = d.flags or {}
	local roblox = player.MembershipType == Enum.MembershipType.Premium or d.testFlags.premium == true
	for _, pass in Config.passes do
		local owned = d.testFlags[pass.id] == true or (boughtNow[player] ~= nil and boughtNow[player][pass.passId] == true)
		-- Roblox counts the creator as owning every pass they make. Skip that for the owner so
		-- they see the game the way a new player does (the dev code still switches passes on).
		if not owned and pass.passId ~= 0 and player.UserId ~= game.CreatorId then
			local ok, res = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.passId)
			owned = ok and res
		end
		d.flags[pass.id] = owned
	end
	-- the VIP pass gives the Premium perks to anyone
	d.flags.premium = roblox or d.flags.vip == true
end
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, bought)
	local d = Data.get(player)
	if bought and d then
		boughtNow[player] = boughtNow[player] or {}
		boughtNow[player][passId] = true
		for _, pass in Config.passes do
			if pass.passId == passId then
				Game.notify(player, "Thank you! " .. pass.name .. " is now active", "good")
			end
		end
		Game.refreshFlags(player, d)
		Game.sync(player)
	end
end)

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
	if ok and action ~= "auto" and action ~= "boards" and action ~= "arena_tp" and action ~= "travel" and action ~= "sell_tp" and action ~= "store" then
		Data.saveSoon(player, action == "rankup" or action == "element" or action == "code")
	end
	return ok, msg
end

-- ===== lifecycle
local function onChar(player: Player, char: Model)
	local d = Data.get(player)
	if not d then
		return
	end
	task.wait(0.15)
	applyHumanoid(player)
	if char.Parent then
		char:PivotTo(CFrame.new(World.spawnPoint(d.island or 1)) * CFrame.Angles(0, math.pi, 0))
	end
end

-- Offline gains: a fifth of the Chi income for the time away, up to 8 hours, shown on a welcome-back card
function Game.offline(player: Player, d, awaySecs: number, delay: number?)
	local away = math.min(awaySecs, 8 * 3600)
	if away <= 120 then
		return 0
	end
	local gain = math.floor(Util.chiIncome(d) * away * 0.2)
	if gain < 1 then
		return 0
	end
	d.chi += gain
	task.delay(delay or 0, function()
		if player.Parent then
			R.Fx:FireClient(player, "welcome", away, gain)
		end
	end)
	return gain
end

function Game.join(player: Player)
	local d = Data.load(player)
	if not d or not player.Parent then
		return
	end
	state[player] = { tokens = 3, tokenT = now(), lastT = 0, combo = 0, moveI = 0, lastKind = nil, starT = 0, fullT = 0, auto = false }
	Game.refreshFlags(player, d)
	Game.seasonCheck(player, d)
	player:SetAttribute("sxp", d.season.xp)
	if d.rank > #Config.ranks then
		d.rank = #Config.ranks
	end
	player:SetAttribute("tut", d.tut)
	-- offline Chi: your dojo keeps breathing while you are away
	if d.lastSeen > 0 then
		Game.offline(player, d, os.time() - d.lastSeen, 6)
	end
	Game.sync(player)
	if Data.didFailLoad(player) then
		Game.notify(player, "Cloud save failed to load. Rejoin before playing so your saved rank stays safe.", "bad")
	end
	player.CharacterAdded:Connect(function(c)
		onChar(player, c)
	end)
	if player.Character then
		task.spawn(onChar, player, player.Character)
	end
end

function Game.leave(player: Player)
	Data.release(player)
	state[player] = nil
end

-- ===== zones, once a second: island discovery and rank gates, the hill, pet training ground, auto-train
-- clock, time played, highest jump, falling off the world
task.spawn(function()
	while true do
		task.wait(1)
		for _, p in Players:GetPlayers() do
			local h = root(p)
			local d = Data.get(p)
			local st = state[p]
			if h and d and st then
				local pos = h.Position
				local isl = World.islandAt(pos)
				if isl and isl.id ~= d.island and not st.duel then
					if false then
						Game.notify(p, ("%s needs rank %s"):format(isl.name, Config.ranks[isl.rank].name), "bad")
						Game.teleport(p, d.island, true)
					else
						d.island = isl.id
						p:SetAttribute("island", isl.id)
						local isNew, bonus = not found(d, isl.id), 0
						if isNew then
							d.found[tostring(isl.id)] = true
							-- a discovery bonus the first time a player climbs to a new island
							bonus = 50 * (isl.id - 1)
							d.gems += bonus
							Game.notify(p, ("Discovered %s! +%d Gems. You can now travel here."):format(isl.name, bonus), "good")
							Game.sync(p)
						end
						R.Fx:FireClient(p, "arrive", isl.id, isNew, bonus)
					end
				end
				local here = Config.islands[d.island]
				-- falling off an island is not undone: you drop back down towards the first island. Only the
				-- empty sky under the first island puts you back on it.
				if pos.Y < Config.islands[1].pos.Y - 110 and not st.duel then
					Game.teleport(p, 1, true)
				end
				-- zones
				local zone, zoneMult = World.zoneAt(pos)
				st.petZone = zone == "petxp" and (zoneMult or 4) or nil
				if zone == "hill" then
					local gain = Util.chiIncome(d) * 4
					d.chi += gain
					Game.stat(d, "chi", gain)
					p:SetAttribute("chi", d.chi)
					R.Fx:FireClient(p, "hill", gain)
				elseif zone == "petxp" then
					petXp(p, d, (zoneMult or 4) * 1.5) -- standing still: x4 ground gives 6 a tick, x6 gives 9
				end
				if World.sellAt(pos) and d.might > 0 then
					Game.sell(p, d)
				end
				if st.auto and not Util.has(d, "autoswing") then
					d.auto = math.max(0, d.auto - 1)
					p:SetAttribute("auto", d.auto)
					if d.auto <= 0 then
						st.auto = false
						R.Fx:FireClient(p, "autooff")
					end
				end
				d.stats.time = (d.stats.time or 0) + 1
				d.stats.jump = math.max(d.stats.jump or 0, math.floor(pos.Y - here.pos.Y))
				Game.seasonTick(p, d)
				-- daily quests: roll at midnight, and say so the moment one is finished
				if Game.rollQuests(p, d) then
					Game.sync(p)
				end
				for _, q in d.quests do
					if not q.claimed and not q.told then
						local prog, goal = Util.questProgress(d, q)
						if prog >= goal then
							q.told = true
							Game.notify(p, "Quest done: " .. Util.questDef(q.id).text .. "! Claim it in REWARDS > QUESTS.", "good")
							Game.sync(p)
						end
					end
				end
			end
		end
	end
end)

return Game
