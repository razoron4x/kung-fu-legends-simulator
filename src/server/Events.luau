-- Server events: Chi and Coin orbs lying around every island (pets fetch them), orb showers, and Spirit
-- Guardian bosses with hit tracking.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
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
	local base = CFrame.new(def.pos + Vector3.new(0, 0, -44))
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
	bb.MaxDistance = 400
	bb.Parent = core
	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.Size = UDim2.fromScale(1, 0.55)
	name.Font = Enum.Font.FredokaOne
	name.TextScaled = true
	name.Text = def.name .. " Guardian"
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

function Events.spawnBoss(islandId: number?)
	if boss then
		return
	end
	local id = islandId or rng:NextInteger(1, topIsland())
	local def = Config.islands[id]
	local m, base, fill = buildBoss(def)
	local nPlayers = math.max(1, playersOn(id))
	local maxHp = 120 * id * (1 + (nPlayers - 1) * 0.6)
	boss = { model = m, pivot = m:GetPivot(), base = base, fill = fill, hp = maxHp, max = maxHp, def = def, dmg = {}, t0 = os.clock(), lastSlam = os.clock() }
	R.Notify:FireAllClients(("The %s Guardian awakens! Strike it for Chi, Gems, Souls and eggs."):format(def.name), "event")
	R.Fx:FireAllClients("bossSpawn", def.id, base.Position)
end

-- damage per hit grows with your rank and your helper pets (1 for a new player, 6+ for a strong one)
function Events.damageBoss(player: Player, d)
	if not boss then
		return
	end
	local h = root(player)
	if not h or (h.Position - boss.base.Position).Magnitude > 60 then
		return
	end
	local dmg = 1 + d.rank // 4 + #d.equipped * 0.5
	if d.kskills.wrath then
		dmg *= 2
	end
	boss.hp -= dmg
	boss.dmg[player] = (boss.dmg[player] or 0) + dmg
	Game.stat(d, "bossHits", 1)
	boss.fill.Size = UDim2.fromScale(math.max(0, boss.hp / boss.max), 1)
	R.Fx:FireClient(player, "bossHit", boss.base.Position + Vector3.new(0, 14, 0), dmg)
	if boss.hp <= 0 then
		local b = boss
		boss = nil
		R.Fx:FireAllClients("bossDeath", b.def.id, b.base.Position)
		local total = 0
		for _, v in b.dmg do
			total += v
		end
		for p, v in b.dmg do
			local pd = Data.get(p)
			if pd and p.Parent then
				local share = v / total
				local bless = pd.kskills.blessing and 1.25 or 1
				local text = Game.grant(p, pd, { chiScale = 2500 * (0.4 + share) * bless, gems = math.floor(15 * b.def.id * (0.5 + share) * bless), souls = b.def.id + 1 })
				Game.addKarma(p, pd, 10)
				Game.stat(pd, "bossKills", 1)
				Game.notify(p, "Guardian defeated! " .. text, "good")
				if rng:NextNumber() < 0.35 + share * 0.6 and #pd.pets < Util.petStorage(pd) then
					local eggDef
					for _, e in Config.eggs do
						if e.island <= b.def.id then
							eggDef = e
						end
					end
					Game.hatch(p, pd, eggDef or Config.eggs[1])
				end
				Game.sync(p)
			end
		end
		task.delay(1.2, function()
			b.model:Destroy()
		end)
	end
end
table.insert(Game.hooks.strike, function(player, d)
	Events.damageBoss(player, d)
end)

task.spawn(function()
	local bob = 0
	while true do
		task.wait(1 / 12)
		if boss then
			bob += 1 / 12
			local y = math.sin(bob * 1.6) * 1.2
			boss.model:PivotTo(boss.pivot * CFrame.new(0, y, 0))
			-- ground slam every 7s: shockwave ring, harmless knockback
			if os.clock() - boss.lastSlam > 7 then
				boss.lastSlam = os.clock()
				R.Fx:FireAllClients("bossSlam", boss.def.id, boss.base.Position)
				for _, p in Players:GetPlayers() do
					local h = root(p)
					if h and (h.Position - boss.base.Position).Magnitude < 30 then
						local away = (h.Position - boss.base.Position) * Vector3.new(1, 0, 1)
						h.AssemblyLinearVelocity = away.Unit * 45 + Vector3.new(0, 45, 0)
					end
				end
			end
			if os.clock() - boss.t0 > 150 then
				boss.model:Destroy()
				boss = nil
				R.Notify:FireAllClients("The Guardian slipped back into the stone.", "info")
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
	task.spawn(function()
		task.wait(150)
		while true do
			Events.spawnBoss()
			task.wait(Config.BOSS_EVERY)
		end
	end)
end

Game.events = Events
return Events
