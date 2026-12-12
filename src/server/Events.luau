-- Server events: Chi Orb showers (improvement #5) and Spirit Guardian bosses (improvement #4).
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

local function topIsland(): number
	local top = 1
	for _, p in Players:GetPlayers() do
		local d = Data.get(p)
		if d then
			for i, def in Config.islands do
				if d.rank >= def.rank then
					top = math.max(top, i)
				end
			end
		end
	end
	return top
end

local function root(p: Player): BasePart?
	return p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- ===== orbs
local orbs = {}
function Events.orbs(islandId: number?)
	local id = islandId or rng:NextInteger(1, topIsland())
	local def = Config.islands[id]
	local el = Config.elements[def.element]
	R.Notify:FireAllClients(("Chi Orb shower over %s! Grab them before they fade."):format(def.name), "event")
	local folder = workspace:FindFirstChild("Orbs") or Instance.new("Folder")
	folder.Name = "Orbs"
	folder.Parent = workspace
	for _ = 1, 40 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(12, 88)
		local o = Instance.new("Part")
		o.Shape = Enum.PartType.Ball
		o.Size = Vector3.one * 2.2
		o.Anchored, o.CanCollide, o.CanQuery, o.CanTouch, o.CastShadow = true, false, false, false, false
		o.Material = Enum.Material.Neon
		o.Color = el.c1:Lerp(el.c2, rng:NextNumber())
		o.Position = def.pos + Vector3.new(math.cos(a) * r, rng:NextNumber(4, 9), math.sin(a) * r)
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(el.c2)
		e.LightEmission = 1
		e.Rate = 8
		e.Lifetime = NumberRange.new(0.6, 1)
		e.Speed = NumberRange.new(0.5, 2)
		e.Size = NumberSequence.new(0.9, 0)
		e.Parent = o
		o:SetAttribute("Island", id)
		o.Parent = folder
		table.insert(orbs, { part = o, born = os.clock() })
	end
end

task.spawn(function()
	while true do
		task.wait(0.2)
		local t = os.clock()
		for i = #orbs, 1, -1 do
			local orb = orbs[i]
			local gone = t - orb.born > 70
			if not gone then
				for _, p in Players:GetPlayers() do
					local h = root(p)
					if h and (h.Position - orb.part.Position).Magnitude < 7 then
						local d = Data.get(p)
						if d then
							local def = Config.islands[orb.part:GetAttribute("Island")]
							local v = Util.chiGain(d, def.mult, 0, false) * 14
							d.chi += v
							p:SetAttribute("chi", d.chi)
							R.Fx:FireClient(p, "orb", orb.part.Position, v, orb.part.Color)
						end
						gone = true
						break
					end
				end
			end
			if gone then
				orb.part:Destroy()
				table.remove(orbs, i)
			end
		end
	end
end)

-- ===== boss
local boss
local function box(parent, size, cf, color, mat)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery = true, false, false
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, mat or Enum.Material.Slate
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function buildBoss(def)
	local m = Instance.new("Model")
	m.Name = "SpiritGuardian"
	local base = CFrame.new(def.pos + Vector3.new(0, 0, -46))
	local el = Config.elements[def.element]
	local stone = C(90, 82, 100)
	box(m, Vector3.new(9, 11, 6), base * CFrame.new(0, 13, 0), stone)
	box(m, Vector3.new(7, 6, 5), base * CFrame.new(0, 21, 0), C(110, 100, 120))
	box(m, Vector3.new(3, 5, 3), base * CFrame.new(0, 7, 0), stone):SetAttribute("Part", "leg")
	box(m, Vector3.new(4, 12, 4), base * CFrame.new(-8, 13, 0), stone)
	box(m, Vector3.new(4, 12, 4), base * CFrame.new(8, 13, 0), stone)
	box(m, Vector3.new(5, 5, 5), base * CFrame.new(-8, 6, 0), C(120, 110, 130))
	box(m, Vector3.new(5, 5, 5), base * CFrame.new(8, 6, 0), C(120, 110, 130))
	box(m, Vector3.new(1.4, 6, 1.4), base * CFrame.new(-2.6, 26, 0) * CFrame.Angles(0, 0, 0.3), C(220, 210, 190))
	box(m, Vector3.new(1.4, 6, 1.4), base * CFrame.new(2.6, 26, 0) * CFrame.Angles(0, 0, -0.3), C(220, 210, 190))
	local core = box(m, Vector3.new(4, 4, 1.4), base * CFrame.new(0, 14, -3.2), el.c1, Enum.Material.Neon)
	local eyeL = box(m, Vector3.new(1.5, 0.8, 0.6), base * CFrame.new(-1.6, 21.4, -2.7), el.c2, Enum.Material.Neon)
	local eyeR = box(m, Vector3.new(1.5, 0.8, 0.6), base * CFrame.new(1.6, 21.4, -2.7), el.c2, Enum.Material.Neon)
	local light = Instance.new("PointLight")
	light.Color = el.c1
	light.Range = 40
	light.Brightness = 3
	light.Parent = core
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
	bb.Size = UDim2.fromOffset(280, 60)
	bb.StudsOffset = Vector3.new(0, 34, 0)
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
	st.Thickness = 2
	st.Color = C(20, 10, 30)
	st.Parent = name
	local back = Instance.new("Frame")
	back.Position = UDim2.fromScale(0.05, 0.62)
	back.Size = UDim2.fromScale(0.9, 0.3)
	back.BackgroundColor3 = C(30, 14, 40)
	back.Parent = bb
	Instance.new("UICorner", back).CornerRadius = UDim.new(0.5, 0)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = el.c1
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
	local nPlayers = math.max(1, #Players:GetPlayers())
	local maxHp = 900 * id * (1 + (nPlayers - 1) * 0.6)
	boss = { model = m, pivot = m:GetPivot(), base = base, fill = fill, hp = maxHp, max = maxHp, def = def, dmg = {}, t0 = os.clock(), lastSlam = os.clock() }
	R.Notify:FireAllClients(("The %s Guardian awakens! Strike it to claim Chi and eggs."):format(def.name), "event")
	R.Fx:FireAllClients("bossSpawn", def.id, base.Position)
end

function Events.damageBoss(player: Player, dmg: number)
	if not boss then
		return
	end
	local h = root(player)
	if not h or (h.Position - boss.base.Position).Magnitude > 70 then
		return
	end
	boss.hp -= dmg
	boss.dmg[player] = (boss.dmg[player] or 0) + dmg
	boss.fill.Size = UDim2.fromScale(math.max(0, boss.hp / boss.max), 1)
	if boss.hp <= 0 then
		local b = boss
		boss = nil
		R.Fx:FireAllClients("bossDeath", b.def.id, b.base.Position)
		local total = 0
		for _, v in b.dmg do
			total += v
		end
		for p, v in b.dmg do
			local d = Data.get(p)
			if d and p.Parent then
				local share = v / total
				local chi = Util.chiGain(d, b.def.mult, 0, false) * 3000 * (0.4 + share)
				d.chi += chi
				d.bossKills += 1
				Game.notify(p, ("Guardian defeated! +%s Chi"):format(Util.fmt(chi)), "good")
				if rng:NextNumber() < 0.35 + share * 0.6 then
					local eggDef
					for _, e in Config.eggs do
						if e.island <= b.def.id then
							eggDef = e
						end
					end
					Game.hatch(p, d, eggDef or Config.eggs[1])
				end
				Game.sync(p)
			end
		end
		task.delay(1.2, function()
			b.model:Destroy()
		end)
	end
end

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
					if h and (h.Position - boss.base.Position).Magnitude < 34 then
						local away = (h.Position - boss.base.Position) * Vector3.new(1, 0, 1)
						h.AssemblyLinearVelocity = away.Unit * 55 + Vector3.new(0, 55, 0)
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
		task.wait(60)
		while true do
			Events.orbs()
			task.wait(Config.ORB_EVERY)
		end
	end)
	task.spawn(function()
		task.wait(120)
		while true do
			Events.spawnBoss()
			task.wait(Config.BOSS_EVERY)
		end
	end)
end

Game.events = Events
return Events
