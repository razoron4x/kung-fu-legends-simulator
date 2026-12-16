-- Server events: Chi and Coin orbs lying around every island (pets fetch them), orb showers, and Spirit
-- Guardian bosses with hit tracking.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local ArtIds = require(ReplicatedStorage.Shared.ArtIds)
local R = require(ReplicatedStorage.Shared.Remotes)
local Data = require(script.Parent.Data)
local Game = require(script.Parent.Game)

local Events = {}
local rng = Random.new()
local C = Color3.fromRGB

local function root(p: Player): BasePart?
	return p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function playersOn(id: number): number
	local n = 0
	for _, p in Players:GetPlayers() do
		local d = Data.get(p)
		if d and d.island == id then
			n += 1
		end
	end
	return n
end

local function topIsland(): number
	local top = 1
	for _, p in Players:GetPlayers() do
		local d = Data.get(p)
		if d then
			top = math.max(top, d.island)
		end
	end
	return top
end

-- ===== orbs
local orbs = {}
local folder
local function orbFolder()
	if not folder or not folder.Parent then
		folder = Instance.new("Folder")
		folder.Name = "Orbs"
		folder.Parent = workspace
	end
	return folder
end

local function spawnOrb(id: number, kind: string, scale: number, life: number?)
	local def = Config.islands[id]
	local a = rng:NextNumber(0, math.pi * 2)
	local r = rng:NextNumber(36, 92)
	local o = Instance.new("Part")
	o.Shape = Enum.PartType.Ball
	o.Size = Vector3.one * (kind == "coins" and 2 or 2.4)
	o.Anchored, o.CanCollide, o.CanQuery, o.CanTouch, o.CastShadow = true, false, false, false, false
	o.Material = Enum.Material.Neon
	o.Color = kind == "coins" and C(255, 214, 70) or C(90, 230, 255)
	o.Position = def.pos + Vector3.new(math.cos(a) * r, rng:NextNumber(3, 5), math.sin(a) * r)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(o.Color:Lerp(C(255, 255, 255), 0.5))
	e.LightEmission = 1
	e.Rate = 6
	e.Lifetime = NumberRange.new(0.6, 1)
	e.Speed = NumberRange.new(0.5, 2)
	e.Size = NumberSequence.new(0.9, 0)
	e.Parent = o
	-- Chi orbs wear the painted orb picture; the glowing ball stays underneath as its light
	if kind ~= "coins" and ArtIds.pickup_chi_orb then
		o.Transparency = 0.6
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromScale(3.4, 3.4)
		bb.MaxDistance = 160
		bb.LightInfluence = 0
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.Size = UDim2.fromScale(1, 1)
		img.Image = ArtIds.pickup_chi_orb
		img.Parent = bb
		bb.Parent = o
	end
	o.Parent = orbFolder()
	table.insert(orbs, { part = o, born = os.clock(), life = life or 600, island = id, kind = kind, scale = scale, ambient = life == nil })
end

function Events.orbs(islandId: number?)
	local id = islandId or rng:NextInteger(1, topIsland())
	R.Notify:FireAllClients(("Chi Orb shower over %s! Grab them before they fade."):format(Config.islands[id].name), "event")
	for _ = 1, 40 do
		spawnOrb(id, "chi", 25, 70)
	end
end

task.spawn(function()
	local tick = 0
	while true do
		task.wait(0.2)
		tick += 1
		local t = os.clock()
		for i = #orbs, 1, -1 do
			local orb = orbs[i]
			local gone = t - orb.born > orb.life
			if not gone then
				for _, p in Players:GetPlayers() do
					local h = root(p)
					local d = Data.get(p)
					if h and d then
						-- helper pets fetch orbs from further away
						local reach = 7 + #d.equipped * 5
						local dist = (h.Position - orb.part.Position).Magnitude
						if dist < reach then
							local v
							if orb.kind == "coins" then
								v = Util.income(d) * orb.scale
								d.coins += v
								Game.stat(d, "coins", v)
								p:SetAttribute("coins", d.coins)
							else
								v = Util.chiIncome(d) * orb.scale
								d.chi += v
								Game.stat(d, "chi", v)
								p:SetAttribute("chi", d.chi)
							end
							R.Fx:FireClient(p, "orb", orb.part.Position, v, orb.part.Color, orb.kind, dist > 8)
							gone = true
							break
						end
					end
				end
			end
			if gone then
				orb.part:Destroy()
				table.remove(orbs, i)
			end
		end
		-- keep a few orbs lying around every island that has players on it
		if tick % 10 == 0 then
			for id in Config.islands do
				if playersOn(id) > 0 then
					local n = 0
					for _, orb in orbs do
						if orb.island == id and orb.ambient then
							n += 1
						end
					end
					if n < Config.AMBIENT_ORBS then
						spawnOrb(id, rng:NextNumber() < 0.5 and "coins" or "chi", 12)
					end
				end
			end
		end
	end
end)

-- ===== boss
local boss
local function box(parent, size, cf, color, mat)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery = true, false, false
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, mat or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function buildBoss(def)
	local m = Instance.new("Model")
	m.Name = "SpiritGuardian"
	local base = def.bossCF or CFrame.new(def.pos + Vector3.new(0, 0, -44))
	local el = Config.elements[def.element]
	local stone = C(104, 96, 128)
	local light = C(140, 130, 168)
	box(m, Vector3.new(9, 11, 6), base * CFrame.new(0, 13, 0), stone)
	box(m, Vector3.new(7, 6, 5), base * CFrame.new(0, 21, 0), light)
	box(m, Vector3.new(3, 5, 3), base * CFrame.new(0, 7, 0), stone)
	box(m, Vector3.new(4, 12, 4), base * CFrame.new(-8, 13, 0), stone)
	box(m, Vector3.new(4, 12, 4), base * CFrame.new(8, 13, 0), stone)
	box(m, Vector3.new(5, 5, 5), base * CFrame.new(-8, 6, 0), light)
	box(m, Vector3.new(5, 5, 5), base * CFrame.new(8, 6, 0), light)
	box(m, Vector3.new(1.4, 6, 1.4), base * CFrame.new(-2.6, 26, 0) * CFrame.Angles(0, 0, 0.3), C(240, 230, 210))
	box(m, Vector3.new(1.4, 6, 1.4), base * CFrame.new(2.6, 26, 0) * CFrame.Angles(0, 0, -0.3), C(240, 230, 210))
	local core = box(m, Vector3.new(4, 4, 1.4), base * CFrame.new(0, 14, 3.2), el.c1, Enum.Material.Neon)
	box(m, Vector3.new(1.5, 0.8, 0.6), base * CFrame.new(-1.6, 21.4, 2.7), el.c2, Enum.Material.Neon)
	box(m, Vector3.new(1.5, 0.8, 0.6), base * CFrame.new(1.6, 21.4, 2.7), el.c2, Enum.Material.Neon)
	-- armour and detail: a samurai-style guardian in the island's element colours
	local dark = C(52, 46, 74)
	local gold = C(255, 205, 80)
	local NEON = Enum.Material.Neon
	for _, sx in { -1, 1 } do
		box(m, Vector3.new(3.4, 7, 3.8), base * CFrame.new(sx * 2.6, 3.5, 0), stone) -- legs
		box(m, Vector3.new(4, 1.6, 4.6), base * CFrame.new(sx * 2.6, 0.8, 0.5), dark) -- boots
		box(m, Vector3.new(3.8, 1, 4.2), base * CFrame.new(sx * 2.6, 5.4, 0), gold) -- knee bands
		box(m, Vector3.new(7, 2.2, 7), base * CFrame.new(sx * 8, 19.8, 0) * CFrame.Angles(0, 0, sx * -0.18), dark) -- pauldrons
		box(m, Vector3.new(7.4, 0.7, 7.4), base * CFrame.new(sx * 8, 18.6, 0) * CFrame.Angles(0, 0, sx * -0.18), gold)
		box(m, Vector3.new(2.2, 3.4, 2.2), base * CFrame.new(sx * 9.4, 22, 0) * CFrame.Angles(0, 0, sx * -0.5), el.c1, NEON) -- shoulder spikes
		box(m, Vector3.new(4.4, 1.2, 4.4), base * CFrame.new(sx * 8, 9.4, 0), gold) -- bracers
		box(m, Vector3.new(0.7, 9, 0.5), base * CFrame.new(sx * 8, 13.5, 2.1), el.c1, NEON) -- glowing arm veins
		box(m, Vector3.new(0.6, 8, 0.5), base * CFrame.new(sx * 3, 13, 3.1), el.c2, NEON) -- chest veins
		box(m, Vector3.new(1.2, 7, 1.2), base * CFrame.new(sx * 4.4, 27.5, 0) * CFrame.Angles(0, 0, sx * -0.75), gold) -- helmet horns
		box(m, Vector3.new(1.6, 4, 0.8), base * CFrame.new(sx * 2.4, 19.2, 2.6), dark) -- cheek guards
	end
	box(m, Vector3.new(8, 2.4, 6), base * CFrame.new(0, 24.8, 0), dark) -- helmet
	box(m, Vector3.new(8.6, 0.8, 6.6), base * CFrame.new(0, 23.8, 0), gold)
	box(m, Vector3.new(3, 4.4, 0.6), base * CFrame.new(0, 27, 2.6), gold) -- crest
	box(m, Vector3.new(1.6, 1.6, 0.8), base * CFrame.new(0, 27.4, 2.8), el.c1, NEON)
	box(m, Vector3.new(9.8, 1.8, 6.8), base * CFrame.new(0, 8.4, 0), el.c1:Lerp(C(0, 0, 0), 0.35)) -- sash
	box(m, Vector3.new(3.2, 6, 0.6), base * CFrame.new(0, 5, 3.3), el.c1:Lerp(C(0, 0, 0), 0.2)) -- front cloth
	box(m, Vector3.new(3.4, 0.6, 0.7), base * CFrame.new(0, 2.4, 3.3), gold)
	box(m, Vector3.new(10, 14, 0.6), base * CFrame.new(0, 12, -3.4) * CFrame.Angles(-0.12, 0, 0), el.c1:Lerp(C(0, 0, 0), 0.5)) -- cape
	box(m, Vector3.new(6.4, 6.4, 0.8), base * CFrame.new(0, 14, 3) * CFrame.Angles(0, 0, math.pi / 4), gold) -- chest emblem frame
	-- giant blade planted point-down in the right hand
	local blade = base * CFrame.new(8, 12, 5.4) * CFrame.Angles(0.12, 0, 0)
	box(m, Vector3.new(2.4, 22, 0.7), blade * CFrame.new(0, -2, 0), C(214, 224, 240))
	box(m, Vector3.new(1, 22, 0.9), blade * CFrame.new(0, -2, 0), el.c1, NEON)
	box(m, Vector3.new(7, 1.2, 1.6), blade * CFrame.new(0, 9.6, 0), gold)
	box(m, Vector3.new(1.2, 5, 1.2), blade * CFrame.new(0, 12.6, 0), dark)
	-- halo of floating shards behind the shoulders
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		box(m, Vector3.new(1.4, 4.2, 0.6), base * CFrame.new(math.cos(a) * 13, 19 + math.sin(a) * 13, -4.6) * CFrame.Angles(0, 0, a - math.pi / 2), i % 2 == 0 and el.c1 or el.c2, NEON)
	end
	local pl = Instance.new("PointLight")
	pl.Color = el.c1
	pl.Range = 40
	pl.Brightness = 3
	pl.Parent = core
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(el.c1, el.c2)
	e.Rate = 40
	e.Lifetime = NumberRange.new(1, 2)
	e.Speed = NumberRange.new(4, 9)
	e.SpreadAngle = Vector2.new(180, 180)
	e.LightEmission = 1
	e.Size = NumberSequence.new(1.6, 0)
	e.Parent = core
	m.PrimaryPart = core
	-- health bar
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(300, 64)
	bb.StudsOffset = Vector3.new(0, 20, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 700
	bb.Parent = core
	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.Size = UDim2.fromScale(1, 0.55)
	name.Font = Enum.Font.FredokaOne
	name.TextScaled = true
	name.Text = def.bossTitle or (def.name .. " Guardian")
	name.TextColor3 = C(255, 255, 255)
	name.Parent = bb
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Color = C(24, 30, 66)
	st.Parent = name
	local back = Instance.new("Frame")
	back.Position = UDim2.fromScale(0.05, 0.62)
	back.Size = UDim2.fromScale(0.9, 0.3)
	back.BackgroundColor3 = C(24, 30, 66)
	back.Parent = bb
	Instance.new("UICorner", back).CornerRadius = UDim.new(0.5, 0)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = C(250, 74, 84)
	fill.Parent = back
	Instance.new("UICorner", fill).CornerRadius = UDim.new(0.5, 0)
	m.Parent = workspace
	return m, base, fill
end

-- ===== bosses. Three slots can be awake at once:
--   low  : the Lantern Guardian on its own arena island beside the home island. Anyone can fight it.
--   high : the Demon Warlord on the second arena island. Only rank BOSS_HIGH_RANK and up can hurt it, and
--          its slam drops anyone weaker.
--   isle : the guardian of a random upper island.
-- Rewards follow damage share exactly (1% of the damage = 1% of the pool); the top two get a bonus on top.
local bosses = {}
local lastWarn = {}
-- v34: boss Gems cut by about a third (were 150 / 1600 / 60)
local POOLS = {
	low = { chi = 12000, coins = 12000, gems = 100, souls = 6, life = 200, hp = 160 },
	high = { chi = 160000, coins = 160000, gems = 1000, souls = 60, life = 320, hp = 1300 },
	isle = { chi = 9000, coins = 0, gems = 40, souls = 4, life = 150, hp = 120 },
}

-- a reward line under the boss's health bar, so players know what the fight pays before they start
local function addRewardTag(m, pool, slot: string)
	local core = m.PrimaryPart
	local bb = core and core:FindFirstChildOfClass("BillboardGui")
	if not bb then
		return
	end
	bb.Size = UDim2.fromOffset(340, 100)
	for _, ch in bb:GetChildren() do
		if ch:IsA("TextLabel") then
			ch.Size = UDim2.fromScale(1, 0.34)
		elseif ch:IsA("Frame") then
			ch.Position = UDim2.fromScale(0.05, 0.4)
			ch.Size = UDim2.fromScale(0.9, 0.16)
		end
	end
	local parts = { Util.fmt(pool.chi) .. " Chi" }
	if pool.coins > 0 then
		table.insert(parts, Util.fmt(pool.coins) .. " Coins")
	end
	table.insert(parts, math.floor(pool.gems * Config.PROGRESSION) .. " Gems")
	table.insert(parts, pool.souls .. " Souls")
	local r = Instance.new("TextLabel")
	r.Name = "Rewards"
	r.BackgroundTransparency = 1
	r.Position = UDim2.fromScale(0, 0.6)
	r.Size = UDim2.fromScale(1, 0.4)
	r.Font = Enum.Font.FredokaOne
	r.TextScaled = true
	r.TextWrapped = true
	r.RichText = true
	r.Text = ("<font color='#FFE066'>Rewards:</font> %s\nTop damage x3 + free egg%s"):format(table.concat(parts, "  "), slot == "high" and "s" or "")
	r.TextColor3 = C(255, 255, 255)
	r.Parent = bb
	local st = Instance.new("UIStroke")
	st.Thickness = 2
	st.Color = C(24, 30, 66)
	st.Parent = r
end

local function spawn(slot: string, def)
	if bosses[slot] then
		return
	end
	local m, base, fill = buildBoss(def)
	addRewardTag(m, POOLS[slot], slot)
	if def.bossScale then
		m:ScaleTo(def.bossScale)
	end
	local pool = POOLS[slot]
	local n = math.max(1, slot == "isle" and playersOn(def.id) or #Players:GetPlayers())
	local maxHp = pool.hp * (slot == "isle" and def.id or 1) * (1 + (n - 1) * 0.6)
	bosses[slot] = { slot = slot, model = m, pivot = m:GetPivot(), base = base, fill = fill, hp = maxHp, max = maxHp, def = def, dmg = {}, t0 = os.clock(), lastSlam = os.clock(), pool = pool, title = def.bossTitle or (def.name .. " Guardian") }
	local text = slot == "low" and "The Lantern Guardian wakes on Guardian Isle! Everyone can fight it. Use the red pad in the plaza."
		or slot == "high" and ("The Demon Warlord rises on Warlord Isle! Rank %s and up only: its slam drops anyone weaker."):format(Config.ranks[Config.BOSS_HIGH_RANK].name)
		or ("The %s Guardian awakens! Strike it for Chi, Gems, Souls and eggs."):format(def.name)
	R.Notify:FireAllClients(text, "event")
	R.Fx:FireAllClients("bossSpawn", def.fxId or def.id, base.Position)
end

local function arenaDef(slot: string)
	local World = require(script.Parent.World)
	local a = World.arenas[slot]
	local home = Config.islands[1]
	if slot == "low" then
		return { id = 1, fxId = 1, element = home.element, name = home.name, bossTitle = "Lantern Guardian", bossCF = a.cf }
	end
	return { id = 1, fxId = 2, element = "fire", name = "Demon", bossTitle = "Demon Warlord", bossCF = a.cf, bossScale = 1.5 }
end

-- islandId: nil or 1 = the Lantern Guardian, "high" = the Demon Warlord, 2+ = that island's guardian
function Events.spawnBoss(which)
	if which == "high" then
		spawn("high", arenaDef("high"))
	elseif which == nil or which == 1 or which == "low" then
		spawn("low", arenaDef("low"))
	else
		-- regular islands have no guardians any more: bosses only wake on the two arena islands
		spawn("low", arenaDef("low"))
	end
end

local function bestEgg(pd, cap: number?)
	local eggDef = Config.eggs[1]
	for _, e in Config.eggs do
		if not e.premium and pd.found[tostring(e.island)] and e.island <= (cap or 99) then
			eggDef = e
		end
	end
	return eggDef
end

local function payOut(b)
	local list, total = {}, 0
	for p, v in b.dmg do
		if p.Parent and Data.get(p) then
			table.insert(list, { p = p, v = v })
			total += v
		end
	end
	table.sort(list, function(x, y)
		return x.v > y.v
	end)
	if total <= 0 then
		return
	end
	local pool = b.pool
	local k = (b.slot == "isle" and b.def.id or 1) * (1 + (#list - 1) * 0.5) -- more fighters, bigger pool
	local names = {}
	for i, e in list do
		local p, pd = e.p, Data.get(e.p)
		local share = e.v / total
		local bonus = i == 1 and 3 or i == 2 and 1.75 or 1 -- only the top two get extra
		local bless = pd.kskills.blessing and 1.25 or 1
		local mult = share * k * bonus * bless
		local text = Game.grant(p, pd, {
			chiScale = pool.chi * mult, coinScale = pool.coins * mult,
			gems = math.max(1, math.floor(pool.gems * mult * Config.PROGRESSION)), souls = math.max(i <= 2 and 1 or 0, math.floor(pool.souls * mult)),
		})
		Game.addKarma(p, pd, 10)
		Game.stat(pd, "bossKills", 1)
		local place = i == 1 and "TOP DAMAGE! x3 bonus. " or i == 2 and "2nd place! x1.75 bonus. " or ""
		-- eggs: the top damage dealer always hatches one (two from the Warlord); second place usually does
		local eggs = i == 1 and (b.slot == "high" and 2 or 1) or (i == 2 and rng:NextNumber() < 0.6 and 1 or 0)
		local hatched = 0
		for _ = 1, eggs do
			if #pd.pets < Util.petStorage(pd) then
				Game.hatch(p, pd, bestEgg(pd, b.slot == "isle" and b.def.id or nil))
				hatched += 1
			end
		end
		-- the toast lists everything earned: Chi, Coins, Gems, Souls and any eggs
		Game.notify(p, ("%s defeated! %sYou dealt %d%% of the damage. You earned: %s%s"):format(b.title, place, math.floor(share * 100 + 0.5), text, hatched > 0 and (", " .. hatched .. " pet egg" .. (hatched > 1 and "s" or "")) or ""), "good")
		Game.sync(p)
		if i <= 3 then
			table.insert(names, ("%s %d%%"):format(p.DisplayName, math.floor(share * 100 + 0.5)))
		end
	end
	R.Notify:FireAllClients(("%s fell! Top damage: %s"):format(b.title, table.concat(names, ", ")), "event")
end

-- damage per hit grows with your rank and your helper pets (1 for a new player, 6+ for a strong one)
function Events.damageBoss(player: Player, d)
	local h = root(player)
	if not h then
		return
	end
	for slot, b in bosses do
		if (h.Position - b.base.Position).Magnitude <= (slot == "high" and 75 or 60) then
			if slot == "high" and d.rank < Config.BOSS_HIGH_RANK then
				if os.clock() - (lastWarn[player] or 0) > 5 then
					lastWarn[player] = os.clock()
					Game.notify(player, ("Your strikes bounce off! Reach rank %s to hurt the Demon Warlord."):format(Config.ranks[Config.BOSS_HIGH_RANK].name), "bad")
				end
				return
			end
			local dmg = 1 + d.rank // 4 + #d.equipped * 0.5
			if d.kskills.wrath then
				dmg *= 2
			end
			-- the Blade of Legends fells the Lantern Guardian in a single blow
			if b.slot == "low" and d.sword == Config.swords[#Config.swords].id then
				dmg = math.max(dmg, b.hp)
			end
			b.hp -= dmg
			b.dmg[player] = (b.dmg[player] or 0) + dmg
			Game.stat(d, "bossHits", 1)
			b.fill.Size = UDim2.fromScale(math.max(0, b.hp / b.max), 1)
			R.Fx:FireClient(player, "bossHit", b.base.Position + Vector3.new(0, 14, 0), dmg)
			if b.hp <= 0 then
				bosses[slot] = nil
				R.Fx:FireAllClients("bossDeath", b.def.fxId or b.def.id, b.base.Position)
				payOut(b)
				task.delay(1.2, function()
					b.model:Destroy()
				end)
			end
			return
		end
	end
end
table.insert(Game.hooks.strike, function(player, d)
	Events.damageBoss(player, d)
end)
Players.PlayerRemoving:Connect(function(p)
	lastWarn[p] = nil
end)

task.spawn(function()
	local bob = 0
	while true do
		task.wait(1 / 12)
		bob += 1 / 12
		for slot, b in bosses do
			local y = math.sin(bob * 1.6 + (slot == "high" and 1 or 0)) * 1.2
			b.model:PivotTo(b.pivot * CFrame.new(0, y, 0))
			-- ground slam every 7s: shockwave ring and knockback. The Warlord's slam drops anyone under-ranked.
			if os.clock() - b.lastSlam > 7 then
				b.lastSlam = os.clock()
				R.Fx:FireAllClients("bossSlam", b.def.fxId or b.def.id, b.base.Position)
				for _, p in Players:GetPlayers() do
					local h = root(p)
					local reach = slot == "high" and 46 or 30
					if h and (h.Position - b.base.Position).Magnitude < reach then
						local pd = Data.get(p)
						local hum = h.Parent:FindFirstChildOfClass("Humanoid")
						if slot == "high" and pd and pd.rank < Config.BOSS_HIGH_RANK and hum then
							hum.Health = 0
							Game.notify(p, ("The Demon Warlord crushed you. Come back at rank %s."):format(Config.ranks[Config.BOSS_HIGH_RANK].name), "bad")
						else
							local away = (h.Position - b.base.Position) * Vector3.new(1, 0, 1)
							if away.Magnitude < 0.1 then
								away = Vector3.new(1, 0, 0)
							end
							-- near the rim the slam only pops you up, so nobody is thrown off the arena island
							local arena = Config.ARENAS[slot]
							local push = (arena and away.Magnitude > arena.r - 30) and 0 or 45
							h.AssemblyLinearVelocity = away.Unit * push + Vector3.new(0, 45, 0)
						end
					end
				end
			end
			if os.clock() - b.t0 > b.pool.life then
				bosses[slot] = nil
				b.model:Destroy()
				-- whoever fought still gets their share of what was knocked off
				R.Notify:FireAllClients(("The %s slipped away."):format(b.title), "info")
			end
		end
	end
end)

function Events.start()
	task.spawn(function()
		task.wait(90)
		while true do
			Events.orbs()
			task.wait(Config.ORB_EVERY)
		end
	end)
	local function cycle(slot, first, gap)
		task.spawn(function()
			task.wait(first)
			while true do
				if #Players:GetPlayers() > 0 then
					Events.spawnBoss(slot)
					while bosses[slot] do
						task.wait(2)
					end
				end
				task.wait(gap)
			end
		end)
	end
	cycle("low", 45, 150)
	cycle("high", 120, 270)
	-- (the old third cycle woke a guardian on a random upper island; bosses now live only on the arena islands)
end
Game.events = Events
return Events
