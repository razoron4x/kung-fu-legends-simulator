-- Visible gear for every player, built on each client from replicated attributes (sword, aura): blade models,
-- element particles + trails on the blade, and layered auras (glow, wisps, element orbiters, spinning ground
-- sigil, halo). Built locally so quality can scale with distance and nothing extra replicates.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local Aura = require(script.Parent.Aura)
local Skins = require(script.Parent.Skins)

local Gear = {}
local C = Color3.fromRGB
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"

local fx = Instance.new("Folder")
fx.Name = "GearFx"
fx.Parent = workspace

local function part(props, parent)
	local p = Instance.new("Part")
	p.Anchored = false
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	p.Parent = parent
	return p
end

local function weld(a, b, c0)
	local w = Instance.new("Weld")
	w.Part0, w.Part1 = a, b
	w.C0 = c0 or (a.CFrame:ToObjectSpace(b.CFrame))
	w.Parent = a
	return w
end

local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.LightEmission = 1
	e.Texture = SPARK
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	for k, v in props do
		e[k] = v
	end
	e.Parent = parent
	return e
end

-- ============================================================ blade
-- Blade model. Local axes: the blade points along +Y from the grip at the origin. The grip joint rotates it
-- so it points away from the fist.
-- what each blade is built as. Anything not listed is a katana. Scythes, the glaive and the staffblade are
-- real polearms: a long shaft held in the fist with the blade at the top.
local FORMS = {
	bokken = "wood", bonk_log = "log", bamboo_blade = "bamboo", grassreed = "leaf",
	lavafang = "cleaver", obsidian_fang = "jagged", forgeheart = "great", sunfall = "great", magma_king = "great",
	frostthorn = "crystal", glacier = "crystal", permafrost = "crystal", diamond_edge = "crystal", aurora_rapier = "rapier",
	thunderfang = "jagged", tempest_glaive = "glaive", skysplitter = "great", dragonedge = "great",
	shadowfang = "kris", voidreaver = "scythe", sorcerer_staffblade = "staff", demon_king = "great", eclipse_scythe = "scythe",
	angelic = "wing", legend = "great",
	-- v34: every blade on islands 6 and 7 has its own build, and each island's last blade is a pair
	moonwell_katana = "crescent", starfall_rapier = "star_rapier", lunar_glaive = "moon_glaive", nebula_cleaver = "nebula",
	comet_scythe = "comet_scythe", astral_staffblade = "trident", celestial_halo = "halo", cosmic_eternity = "twin_cosmic",
	dawnpetal = "petal", lotus_glaive = "lotus_glaive", voidpetal = "shatter", phoenix_plume = "feather",
	heaven_staffblade = "double_staff", eclipse_crown = "eclipse", sunthrone = "sunburst", eternal_sun = "twin_sun",
}
-- dual-wield builds: a copy of the blade goes in the left hand too
local DUAL = { twin_cosmic = true, twin_sun = true }
function Gear.isDual(id: string?): boolean
	return id ~= nil and DUAL[FORMS[id] or ""] == true
end

function Gear.buildSword(def)
	local el = Config.elements[def.element]
	local form = FORMS[def.id] or "katana"
	local NEON, METAL = Enum.Material.Neon, Enum.Material.Metal
	local m = Instance.new("Model")
	m.Name = "BladeGear"
	local handle = part({ Name = "Handle", Size = Vector3.new(0.34, 1.5, 0.34), Color = C(40, 28, 34), Material = Enum.Material.Fabric, Shape = Enum.PartType.Block }, m)
	handle.CFrame = CFrame.new(0, 0, 0)
	m.PrimaryPart = handle
	local function add(props, cf: CFrame)
		local p = part(props, m)
		p.CFrame = cf
		weld(handle, p)
		return p
	end
	local W = math.max(def.w * 1.45, 0.42) -- blades are chunkier than their stats so they read from a distance
	local T = 0.14
	local gold = C(255, 214, 120)
	local white = def.glow:Lerp(C(255, 255, 255), 0.6)
	local function diamond(cf: CFrame, d: number, props)
		props.Size = Vector3.new(d * 0.707, d * 0.707, props.Thick or T)
		props.Thick = nil
		return add(props, cf * CFrame.Angles(0, 0, math.pi / 4))
	end
	-- a circle of small blocks in the local XZ plane (halos, orbit rings)
	local function ring(cf: CFrame, radius: number, n: number, color: Color3)
		for i = 1, n do
			add({ Size = Vector3.new(0.1, 0.1, radius * 6.4 / n), Color = color, Material = NEON }, cf * CFrame.Angles(0, i / n * math.pi * 2, 0) * CFrame.new(radius, 0, 0))
		end
	end
	-- an arc of blocks in the local XY plane (crescents, sun discs): angles in radians from +X
	local function arc(cf: CFrame, radius: number, a0: number, a1: number, n: number, width: number, color: Color3, material)
		local step = (a1 - a0) / n
		for i = 0, n - 1 do
			local a = a0 + (i + 0.5) * step
			add({ Size = Vector3.new(width, math.abs(step) * radius * 1.15, T + 0.04), Color = color, Material = material or METAL }, cf * CFrame.new(math.cos(a) * radius, math.sin(a) * radius, 0) * CFrame.Angles(0, 0, a))
		end
	end
	-- a sun disc facing +Z with spiky rays round it
	local function sunDisc(cf: CFrame, radius: number, rays: number)
		add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.14, radius * 2, radius * 2), Color = gold, Material = METAL }, cf * CFrame.Angles(0, math.pi / 2, 0))
		add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, radius * 1.4, radius * 1.4), Color = def.glow, Material = NEON }, cf * CFrame.Angles(0, math.pi / 2, 0))
		for i = 1, rays do
			local a = i / rays * math.pi * 2
			diamond(cf * CFrame.new(math.cos(a) * radius * 1.15, math.sin(a) * radius * 1.15, 0) * CFrame.Angles(0, 0, a - math.pi / 2), radius * (i % 2 == 0 and 0.55 or 0.4), { Color = i % 2 == 0 and gold or white, Material = NEON, Thick = 0.08 })
		end
	end
	-- a blade of tapered segments along +Y with a glowing fuller and a bright cutting edge. o.edge picks the
	-- side of the edge (+1 = +X), o.curve bends it towards +X. Returns the CFrame of the tip.
	local lastSeg
	local function blade(cf: CFrame, len: number, w: number, o)
		local n = o.n or 7
		local seg = len / n
		local edge = o.edge or 1
		local function width(k: number): number
			return w * (o.profile and o.profile(k) or (1 - k * (o.taper or 0.45)))
		end
		for i = 1, n do
			local k = (i - 1) / (n - 1)
			local sw = width(k)
			if i > 1 then
				cf = cf * CFrame.Angles(0, 0, -(o.curve or 0))
			end
			local wob = o.wave and (i % 2 == 0 and o.wave or -o.wave) or 0
			local scf = cf * CFrame.new(wob, seg / 2, 0) * CFrame.Angles(0, 0, wob * 1.4)
			lastSeg = add({ Size = Vector3.new(sw, seg + 0.05, T), Color = def.col, Material = o.material or METAL, Reflectance = o.material and 0 or 0.2, Transparency = o.clear or 0 }, scf)
			if not o.plain then
				add({ Size = Vector3.new(sw * 0.36, seg + 0.05, T + 0.05), Color = def.glow, Material = NEON, Transparency = 0.1 }, scf)
				for _, sx in (o.both and { -1, 1 } or { edge }) do
					add({ Size = Vector3.new(0.07, seg + 0.05, T + 0.02), Color = white, Material = NEON }, scf * CFrame.new(sx * sw / 2, 0, 0))
				end
			end
			if o.teeth and i < n then
				diamond(scf * CFrame.new(edge * sw / 2, seg * 0.15, 0) * CFrame.Angles(0, 0, edge * -0.35), sw * 0.62, { Color = def.col:Lerp(def.glow, 0.3), Material = METAL })
			end
			if o.shards then
				for _, sx in { -1, 1 } do
					if (i + (sx == 1 and 0 or 1)) % 2 == 0 then
						local sl = sw * (1.1 - k * 0.5) + 0.25
						add({ Size = Vector3.new(sw * 0.34, sl, T + 0.06), Color = def.col:Lerp(C(255, 255, 255), 0.4), Material = Enum.Material.Glass, Transparency = 0.2, Reflectance = 0.3 }, scf * CFrame.new(sx * sw * 0.45, 0, 0) * CFrame.Angles(0, 0, -sx * 0.75) * CFrame.new(0, sl * 0.4, 0))
					end
				end
			end
			cf = cf * CFrame.new(0, seg, 0)
		end
		if o.noTip then
			return cf
		end
		local d = math.max(width(1), 0.24)
		diamond(cf, d, { Color = def.col, Material = o.material or METAL, Transparency = o.clear or 0 })
		if not o.plain then
			diamond(cf * CFrame.new(0, d * 0.2, 0), d * 0.5, { Color = def.glow, Material = NEON, Thick = T + 0.05 })
		end
		return cf * CFrame.new(0, d * 0.5, 0)
	end
	local function shaft(top: number, color: Color3)
		add({ Size = Vector3.new(0.24, top + 2.2, 0.24), Color = color, Material = Enum.Material.Wood }, CFrame.new(0, (top - 2.2) / 2, 0))
		for _, f in { 0.2, 0.45, 0.7, 0.95 } do
			add({ Size = Vector3.new(0.32, 0.12, 0.32), Color = def.glow, Material = NEON }, CFrame.new(0, top * f, 0))
		end
		diamond(CFrame.new(0, -2.25, 0), 0.5, { Color = gold, Material = METAL, Thick = 0.2 })
	end

	local baseCF, tipCF -- the slash trail runs between these
	if form == "scythe" or form == "comet_scythe" then
		-- a real scythe: long shaft, a crescent blade that leaves the head sideways and hooks down
		local top = def.len * 0.9
		shaft(top, C(34, 26, 40))
		local head = CFrame.new(0, top, 0)
		baseCF = head
		tipCF = blade(head * CFrame.new(-0.2, 0.1, 0) * CFrame.Angles(0, 0, -math.pi / 2 + 0.4), def.len * 0.68, W * 2.3, { n = 9, curve = 0.21, taper = 0.9 })
		-- back spike and a collar where the blade meets the shaft
		diamond(head * CFrame.new(-0.55, 0.15, 0), 0.7, { Color = def.col, Material = METAL })
		add({ Size = Vector3.new(0.5, 0.5, 0.4), Color = gold, Material = METAL }, head)
		if form == "comet_scythe" then
			-- a blazing comet at the head with its tail streaming back down the shaft, and a second full blade
			blade(head * CFrame.new(0.2, 0.1, 0) * CFrame.Angles(0, 0, math.pi / 2 - 0.4), def.len * 0.5, W * 1.8, { n = 7, curve = -0.2, taper = 0.9, edge = -1 })
			add({ Shape = Enum.PartType.Ball, Size = Vector3.one * 1.1, Color = white, Material = NEON }, head * CFrame.new(0, 0.5, 0.15))
			for j = 1, 6 do
				add({ Shape = Enum.PartType.Ball, Size = Vector3.one * (0.9 - j * 0.12), Color = def.glow, Material = NEON, Transparency = j * 0.1 }, head * CFrame.new(-0.12 * j, 0.5 - j * 0.42, 0.15 + j * 0.04))
			end
		elseif def.id == "eclipse_scythe" then
			-- the eclipse: a black sun ringed with fire
			add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 1.7, 1.7), Color = def.glow, Material = NEON }, head * CFrame.new(0, 0.1, 0) * CFrame.Angles(0, math.pi / 2, 0))
			add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.16, 1.25, 1.25), Color = C(12, 8, 20) }, head * CFrame.new(0, 0.1, 0) * CFrame.Angles(0, math.pi / 2, 0))
		else
			-- a second, smaller blade hooking down the other side, and a soul gem
			blade(head * CFrame.new(0.2, 0.1, 0) * CFrame.Angles(0, 0, math.pi / 2 - 0.3), def.len * 0.26, W * 1.3, { n = 4, curve = -0.3, taper = 0.9, edge = -1 })
			add({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.6, Color = def.glow, Material = NEON }, head * CFrame.new(0, 0.1, 0.12))
		end
	elseif form == "glaive" then
		local top = def.len * 0.55
		shaft(top, C(70, 52, 44))
		baseCF = CFrame.new(0, top, 0)
		add({ Size = Vector3.new(0.5, 0.3, 0.4), Color = gold, Material = METAL }, baseCF)
		tipCF = blade(baseCF * CFrame.new(0, 0.1, 0), def.len * 0.5, W * 1.7, { curve = 0.1, taper = 0.6, edge = -1 })
		for _, sx in { -1, 1 } do
			add({ Size = Vector3.new(0.12, 0.9, 0.06), Color = def.glow, Material = NEON }, baseCF * CFrame.new(sx * 0.3, -0.5, 0) * CFrame.Angles(0, 0, sx * 0.25))
		end
	elseif form == "staff" then
		local top = def.len * 0.5
		shaft(top, def.col)
		baseCF = CFrame.new(0, top + 0.4, 0)
		add({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.8, Color = def.glow, Material = NEON }, CFrame.new(0, top + 0.2, 0))
		ring(CFrame.new(0, top + 0.2, 0) * CFrame.Angles(0.5, 0, 0.35), 0.95, 12, gold)
		ring(CFrame.new(0, top + 0.2, 0) * CFrame.Angles(-0.6, 0, -0.3), 0.75, 10, white)
		tipCF = blade(baseCF, def.len * 0.5, W * 1.3, { both = true, profile = function(k)
			return 0.5 + 0.6 * math.sin(k * math.pi) - k * 0.2
		end })
	elseif form == "moon_glaive" then
		-- a spear tip over a big crescent-moon axe blade
		local top = def.len * 0.55
		shaft(top, C(60, 40, 90))
		baseCF = CFrame.new(0, top, 0)
		add({ Size = Vector3.new(0.5, 0.36, 0.4), Color = gold, Material = METAL }, baseCF)
		tipCF = blade(baseCF * CFrame.new(0, 0.15, 0), def.len * 0.32, W * 1.1, { both = true, taper = 0.8 })
		local moon = baseCF * CFrame.new(0.55, -0.4, 0)
		arc(moon, 1.25, -1.3, 1.3, 10, 0.55, def.col)
		arc(moon, 1.55, -1.25, 1.25, 10, 0.08, white, NEON)
		arc(moon, 1.05, -1.1, 1.1, 8, 0.12, def.glow, NEON)
		for _, sy in { -1, 1 } do
			diamond(moon * CFrame.new(math.cos(1.3 * sy) * 1.3, math.sin(1.3 * sy) * 1.3, 0), 0.45, { Color = def.col, Material = METAL })
		end
	elseif form == "trident" then
		-- three blades over a crossbar, wrapped in an orbit of stars
		local top = def.len * 0.55
		shaft(top, C(50, 40, 90))
		baseCF = CFrame.new(0, top, 0)
		add({ Size = Vector3.new(1.5, 0.24, 0.32), Color = gold, Material = METAL }, baseCF)
		tipCF = blade(baseCF * CFrame.new(0, 0.12, 0), def.len * 0.45, W, { both = true, taper = 0.7 })
		for _, sx in { -1, 1 } do
			blade(baseCF * CFrame.new(sx * 0.68, 0.08, 0) * CFrame.Angles(0, 0, -sx * 0.32), def.len * 0.27, W * 0.8, { n = 5, curve = -sx * 0.1, taper = 0.75, edge = sx })
		end
		ring(CFrame.new(0, top + 0.7, 0) * CFrame.Angles(0.45, 0, 0.2), 1.25, 16, def.glow)
		for j = 1, 4 do
			local a = j / 4 * math.pi * 2
			diamond(CFrame.new(math.cos(a) * 1.25, top + 0.7 + math.sin(a) * 0.5, math.sin(a) * 1.1), 0.3, { Color = white, Material = NEON, Thick = 0.08 })
		end
	elseif form == "lotus_glaive" then
		-- a broad golden blade rising out of an open lotus
		local top = def.len * 0.52
		shaft(top, C(120, 70, 40))
		baseCF = CFrame.new(0, top, 0)
		add({ Size = Vector3.new(0.55, 0.3, 0.45), Color = gold, Material = METAL }, baseCF)
		for i = 1, 8 do
			local pc = i % 2 == 0 and C(255, 170, 200) or C(255, 236, 160)
			add({ Size = Vector3.new(0.34, 0.95, 0.08), Color = pc, Material = Enum.Material.SmoothPlastic }, baseCF * CFrame.Angles(0, i / 8 * math.pi * 2, 0) * CFrame.new(0, 0, 0.22) * CFrame.Angles(0.7, 0, 0) * CFrame.new(0, 0.45, 0))
		end
		tipCF = blade(baseCF * CFrame.new(0, 0.2, 0), def.len * 0.5, W * 1.9, { curve = 0.08, both = true, profile = function(k)
			return 0.55 + 0.5 * math.sin(k * math.pi) - k * 0.3
		end })
	elseif form == "double_staff" then
		-- held in the middle, with a blade and a halo at both ends
		local top = def.len * 0.42
		add({ Size = Vector3.new(0.24, top * 2, 0.24), Color = def.col, Material = Enum.Material.Wood }, CFrame.new(0, 0, 0))
		for _, f in { -0.85, -0.5, 0.5, 0.85 } do
			add({ Size = Vector3.new(0.32, 0.12, 0.32), Color = def.glow, Material = NEON }, CFrame.new(0, top * f, 0))
		end
		for _, sy in { 1, -1 } do
			local endCF = CFrame.new(0, sy * top, 0) * CFrame.Angles(0, 0, sy == 1 and 0 or math.pi)
			add({ Size = Vector3.new(0.5, 0.3, 0.4), Color = gold, Material = METAL }, endCF)
			ring(endCF * CFrame.new(0, 0.5, 0), 0.7, 12, gold)
			local tip = blade(endCF * CFrame.new(0, 0.15, 0), def.len * 0.36, W * 1.3, { both = true, taper = 0.6 })
			if sy == 1 then
				baseCF, tipCF = endCF, tip
			end
		end
	else
		-- ===== swords: grip, pommel, guard, blade
		local wooden = form == "wood" or form == "log" or form == "bamboo"
		for i = -2, 2 do
			add({ Size = Vector3.new(0.4, 0.12, 0.4), Color = wooden and C(226, 200, 150) or def.glow, Material = wooden and Enum.Material.Fabric or NEON }, CFrame.new(0, i * 0.3, 0))
		end
		if wooden then
			add({ Size = Vector3.new(0.46, 0.22, 0.46), Color = C(226, 200, 150), Material = Enum.Material.Fabric }, CFrame.new(0, 0.82, 0))
		else
			add({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.55, Color = def.glow, Material = NEON }, CFrame.new(0, -0.85, 0))
		end
		local start = CFrame.new(0, 0.9, 0)
		baseCF = CFrame.new(0, 1.1 + def.len * 0.45, 0)
		local function crossguard(span: number)
			add({ Size = Vector3.new(span, 0.26, 0.36), Color = gold, Material = METAL }, CFrame.new(0, 0.86, 0))
			for _, sx in { -1, 1 } do
				add({ Size = Vector3.new(0.2, 0.62, 0.24), Color = gold, Material = METAL }, CFrame.new(sx * (span / 2 - 0.06), 1.02, 0) * CFrame.Angles(0, 0, -sx * 0.5))
				add({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.36, Color = def.glow, Material = NEON }, CFrame.new(sx * span / 2, 0.86, 0))
			end
			for _, sz in { -1, 1 } do
				add({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.46, Color = def.glow, Material = NEON }, CFrame.new(0, 0.86, sz * 0.12))
			end
		end
		local function tsuba()
			add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.14, 0.8 + def.tier * 0.05, 0.8 + def.tier * 0.05), Color = gold, Material = METAL }, CFrame.new(0, 0.82, 0) * CFrame.Angles(0, 0, math.pi / 2))
			add({ Size = Vector3.new(W * 0.85, 0.24, T + 0.12), Color = gold, Material = METAL }, CFrame.new(0, 1.02, 0)) -- blade collar
		end
		local curve = def.curve or 0
		if form == "great" then
			crossguard(W * 1.5 + 1)
			for _, sx in { -1, 1 } do
				diamond(CFrame.new(sx * W * 0.62, 1.3, 0), 0.5, { Color = def.col, Material = METAL })
			end
			diamond(CFrame.new(0, -0.95, 0), 0.55, { Color = gold, Material = METAL, Thick = 0.24 })
			tipCF = blade(start, def.len, W * 1.25, { taper = 0.3, curve = curve * 0.3, both = true })
		elseif form == "jagged" then
			crossguard(W + 0.9)
			tipCF = blade(start, def.len, W * 1.15, { teeth = true, curve = curve * 0.4, edge = -1 })
		elseif form == "crystal" then
			crossguard(W + 0.9)
			add({ Size = Vector3.new(0.3, 0.7, 0.3), Color = def.col, Material = Enum.Material.Glass, Transparency = 0.2, Reflectance = 0.3 }, CFrame.new(0, -1.05, 0) * CFrame.Angles(0, math.pi / 4, 0))
			tipCF = blade(start, def.len, W * 1.15, { shards = true, taper = 0.4, curve = curve * 0.3, both = true, material = Enum.Material.Glass, clear = 0.12 })
		elseif form == "cleaver" then
			tsuba()
			tipCF = blade(start, def.len, W * 1.25, { n = 5, taper = 0.05, teeth = true })
		elseif form == "kris" then
			crossguard(W + 0.8)
			tipCF = blade(start, def.len, W * 1.1, { n = 9, wave = 0.1, both = true })
		elseif form == "rapier" then
			add({ Shape = Enum.PartType.Ball, Size = Vector3.new(1, 0.62, 1), Color = gold, Material = METAL }, CFrame.new(0, 0.74, 0))
			add({ Size = Vector3.new(0.1, 1.4, 0.1), Color = gold, Material = METAL }, CFrame.new(0.46, 0, 0))
			add({ Size = Vector3.new(0.5, 0.1, 0.1), Color = gold, Material = METAL }, CFrame.new(0.23, -0.7, 0))
			tipCF = blade(start, def.len, math.max(def.w * 1.2, 0.27), { taper = 0.65, both = true })
		elseif form == "wing" then
			crossguard(W + 0.7)
			for _, sx in { -1, 1 } do
				for j = 0, 3 do
					local fl = 1.5 - j * 0.26
					add({ Size = Vector3.new(0.3, fl, 0.08), Color = j % 2 == 0 and C(255, 255, 255) or gold, Material = j % 2 == 0 and Enum.Material.SmoothPlastic or NEON }, CFrame.new(sx * (0.45 + j * 0.2), 0.95 + j * 0.06, 0) * CFrame.Angles(0, 0, -sx * (0.45 + j * 0.32)) * CFrame.new(0, fl / 2, 0))
				end
			end
			ring(CFrame.new(0, 0.9 + def.len * 0.42, 0), 0.8, 14, gold) -- the halo
			tipCF = blade(start, def.len, W * 1.2, { taper = 0.35, both = true })
		elseif form == "wood" then
			tipCF = blade(start, def.len, W, { plain = true, material = Enum.Material.Wood, curve = 0.015, taper = 0.3 })
		elseif form == "bamboo" then
			tipCF = blade(start, def.len, W, { plain = true, material = Enum.Material.SmoothPlastic, taper = 0.12 })
			for i = 1, 4 do
				add({ Size = Vector3.new(W + 0.1, 0.09, T + 0.1), Color = def.col:Lerp(C(0, 0, 0), 0.35) }, CFrame.new(0, 0.9 + def.len * i / 5, 0))
			end
			for _, sx in { -1, 1 } do
				add({ Size = Vector3.new(0.3, 0.9, 0.05), Color = C(90, 190, 80) }, CFrame.new(sx * 0.3, 1.25, 0) * CFrame.Angles(0, 0, -sx * 0.8))
			end
		elseif form == "log" then
			tipCF = blade(start, def.len, W, { plain = true, noTip = true, material = Enum.Material.Wood, profile = function(k)
				return 0.72 + k * 0.4
			end })
		elseif form == "leaf" then
			tipCF = blade(start, def.len, W * 1.5, { both = true, profile = function(k)
				return 0.4 + 0.75 * math.sin(k * math.pi) - k * 0.15
			end })
			for i = 1, 5 do
				local a = i / 5 * math.pi * 2
				add({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.34, Color = C(255, 170, 200) }, CFrame.new(math.cos(a) * 0.3, 0.86 + math.sin(a) * 0.3, 0.14))
			end
			add({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.28, Color = C(255, 226, 110), Material = NEON }, CFrame.new(0, 0.86, 0.2))
		elseif form == "crescent" then
			-- a crescent-moon guard opening along the edge, a moon-disc pommel and a deep curve
			arc(CFrame.new(0, 0.86, 0), 0.72, 0.9, math.pi * 2 - 0.9, 12, 0.22, gold)
			arc(CFrame.new(0, 0.86, 0), 0.5, 1.1, math.pi * 2 - 1.1, 10, 0.08, def.glow, NEON)
			add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.16, 0.7, 0.7), Color = white, Material = NEON }, CFrame.new(0, -0.95, 0) * CFrame.Angles(0, math.pi / 2, 0))
			tipCF = blade(start, def.len, W, { curve = math.max(curve, 0.1) * 0.9, edge = -1 })
		elseif form == "star_rapier" then
			-- a five-point star for a guard and a star on the point
			add({ Size = Vector3.new(0.1, 1.4, 0.1), Color = gold, Material = METAL }, CFrame.new(0.46, 0, 0))
			for i = 0, 4 do
				diamond(CFrame.new(0, 0.8, 0.1) * CFrame.Angles(0, 0, i / 5 * math.pi * 2) * CFrame.new(0, 0.42, 0), 0.42, { Color = i % 2 == 0 and gold or def.glow, Material = NEON, Thick = 0.1 })
			end
			tipCF = blade(start, def.len, math.max(def.w * 1.2, 0.27), { taper = 0.65, both = true })
			for i = 0, 4 do
				diamond(tipCF * CFrame.Angles(0, 0, i / 5 * math.pi * 2) * CFrame.new(0, 0.22, 0), 0.24, { Color = white, Material = NEON, Thick = 0.08 })
			end
		elseif form == "nebula" then
			-- a clear crystal cleaver with glowing nebula clouds swirling inside it
			tsuba()
			tipCF = blade(start, def.len, W * 1.4, { n = 5, taper = 0.05, teeth = true, material = Enum.Material.Glass, clear = 0.3 })
			for j = 1, 6 do
				add({ Shape = Enum.PartType.Ball, Size = Vector3.one * (0.5 + (j % 3) * 0.15), Color = j % 2 == 0 and def.glow or def.col:Lerp(def.glow, 0.5), Material = NEON, Transparency = 0.35 }, CFrame.new((j % 2 == 0 and 0.18 or -0.18), 0.9 + def.len * j / 7, 0))
			end
		elseif form == "halo" then
			-- a broad holy blade through a great sun-ray halo
			crossguard(W + 0.6)
			tipCF = blade(start, def.len, W * 1.25, { taper = 0.25, both = true })
			local hc = CFrame.new(0, 0.9 + def.len * 0.32, 0)
			ring(hc * CFrame.Angles(math.pi / 2, 0, 0), 1.15, 20, gold)
			for i = 1, 10 do
				local a = i / 10 * math.pi * 2
				add({ Size = Vector3.new(0.07, 0.55, 0.06), Color = white, Material = NEON }, hc * CFrame.new(math.cos(a) * 1.55, math.sin(a) * 1.55, 0) * CFrame.Angles(0, 0, a - math.pi / 2))
			end
		elseif form == "petal" then
			-- a cherry-blossom guard and petals drifting along the blade
			for i = 1, 5 do
				local a = i / 5 * math.pi * 2
				add({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.5, 0.36, 0.12), Color = C(255, 170, 200), Material = Enum.Material.SmoothPlastic }, CFrame.new(math.cos(a) * 0.38, 0.86 + math.sin(a) * 0.38, 0) * CFrame.Angles(0, 0, a))
			end
			add({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.3, Color = C(255, 226, 110), Material = NEON }, CFrame.new(0, 0.86, 0.1))
			tipCF = blade(start, def.len, W, { curve = math.max(curve, 0.06) * 0.7, edge = -1 })
			for j = 1, 5 do
				diamond(CFrame.new((j % 2 == 0 and 1 or -1) * (0.5 + j * 0.05), 0.9 + def.len * j / 6, 0.2), 0.26, { Color = C(255, 190, 215), Material = NEON, Thick = 0.05 })
			end
		elseif form == "shatter" then
			-- a long nodachi broken into floating shards held together by void orbs
			tsuba()
			local len = def.len * 1.15
			local cf = blade(start, len * 0.4, W, { n = 4, taper = 0.12, noTip = true, edge = -1 })
			for piece = 1, 2 do
				local orb = cf * CFrame.new(0, 0.17, 0)
				add({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.38, Color = C(10, 6, 20) }, orb)
				ring(orb * CFrame.Angles(math.pi / 2, 0, 0), 0.32, 8, def.glow)
				cf = cf * CFrame.new(piece == 1 and 0.06 or -0.06, 0.34, 0)
				if piece == 1 then
					cf = blade(cf, len * 0.3, W * 0.88, { n = 3, taper = 0.12, noTip = true, edge = -1 })
				else
					tipCF = blade(cf, len * 0.3, W * 0.76, { n = 3, taper = 0.5, edge = -1 })
				end
			end
		elseif form == "feather" then
			-- a phoenix feather: flame barbs sweep up both edges
			for _, sx in { -1, 1 } do
				for j = 0, 2 do
					add({ Size = Vector3.new(0.24, 0.9 - j * 0.2, 0.06), Color = def.col:Lerp(def.glow, j / 2), Material = NEON }, CFrame.new(sx * (0.3 + j * 0.16), 0.9, 0) * CFrame.Angles(0, 0, -sx * (0.7 + j * 0.3)) * CFrame.new(0, 0.4, 0))
				end
			end
			tipCF = blade(start, def.len, W * 1.3, { both = true, profile = function(k)
				return 0.45 + 0.65 * math.sin(k * math.pi * 0.85) - k * 0.2
			end })
			for i = 1, 8 do
				local f = i / 9
				for _, sx in { -1, 1 } do
					add({ Size = Vector3.new(0.08, 0.7, 0.05), Color = def.col:Lerp(def.glow, f), Material = NEON }, CFrame.new(sx * W * 0.62, 0.9 + def.len * f, 0) * CFrame.Angles(0, 0, -sx * 0.9) * CFrame.new(0, 0.3, 0))
				end
			end
		elseif form == "eclipse" then
			-- an odachi with an eclipse for a guard (a black sun ringed with fire) and a crown of spikes
			add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 1.5, 1.5), Color = def.glow, Material = NEON }, CFrame.new(0, 0.86, 0) * CFrame.Angles(0, math.pi / 2, 0))
			add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.18, 1.1, 1.1), Color = C(12, 8, 20) }, CFrame.new(0, 0.86, 0) * CFrame.Angles(0, math.pi / 2, 0))
			for i = -2, 2 do
				diamond(CFrame.new(math.sin(i * 0.45) * 0.8, 0.86 + math.cos(i * 0.45) * 0.8, 0) * CFrame.Angles(0, 0, -i * 0.45), 0.36, { Color = gold, Material = METAL })
			end
			tipCF = blade(start, def.len * 1.12, W, { n = 9, curve = math.max(curve, 0.05) * 0.6, edge = -1 })
		elseif form == "sunburst" then
			-- a throne-sized cleaver with a blazing sun for a guard and a toothed golden spine
			sunDisc(CFrame.new(0, 0.95, 0), 0.75, 12)
			tipCF = blade(start, def.len, W * 1.8, { n = 6, taper = 0.02, edge = 1 })
			for j = 1, 5 do
				diamond(CFrame.new(-W * 0.9 - 0.05, 0.9 + def.len * j / 6, 0) * CFrame.Angles(0, 0, 0.35), 0.4, { Color = gold, Material = METAL })
			end
		elseif form == "twin_cosmic" then
			-- one of a pair: a slim curved blade with a guard of stars and a galaxy ring orbiting it
			for i = 1, 8 do
				local a = i / 8 * math.pi * 2
				diamond(CFrame.new(math.cos(a) * 0.45, 0.86 + math.sin(a) * 0.45, 0), 0.26, { Color = i % 2 == 0 and white or def.glow, Material = NEON, Thick = 0.08 })
			end
			add({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.4, Color = def.col, Material = METAL }, CFrame.new(0, 0.86, 0))
			tipCF = blade(start, def.len * 0.92, W * 0.9, { curve = math.max(curve, 0.06), edge = -1 })
			ring(CFrame.new(0, 0.9 + def.len * 0.45, 0) * CFrame.Angles(0.3, 0, 0.5), 0.75, 14, def.glow)
		elseif form == "twin_sun" then
			-- one of a pair: a broad double-edged sunblade on a sun-disc guard, crowned with a halo
			sunDisc(CFrame.new(0, 0.95, 0), 0.6, 8)
			tipCF = blade(start, def.len * 0.92, W * 1.3, { taper = 0.3, both = true, profile = function(k)
				return 0.85 + 0.3 * math.sin(k * math.pi) - k * 0.55
			end })
			ring(tipCF * CFrame.new(0, 0.6, 0), 0.55, 12, gold)
		else
			tsuba()
			tipCF = blade(start, def.len, W, { curve = curve * 0.6, edge = -1 })
		end
		if def.goofy and lastSeg then
			-- two googly eyes and a grin on the fat end of the log
			for _, side in { 1, -1 } do
				local eye = add({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.34, Color = C(255, 255, 255), Material = Enum.Material.SmoothPlastic }, lastSeg.CFrame * CFrame.new(side * 0.2, -0.3, -0.12))
				add({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.16, Color = C(20, 20, 30), Material = Enum.Material.SmoothPlastic }, eye.CFrame * CFrame.new(side * -0.03, 0.04, -0.12))
			end
			add({ Size = Vector3.new(0.4, 0.08, 0.06), Color = C(60, 30, 20), Material = Enum.Material.SmoothPlastic }, lastSeg.CFrame * CFrame.new(0, -0.62, -0.1))
		end
		-- the higher tiers carry more: a ribbon charm from tier 3, shards of light floating beside the blade from tier 4
		if def.tier >= 3 and not wooden then
			for _, sx in { -1, 1 } do
				add({ Size = Vector3.new(0.12, 0.9, 0.04), Color = def.glow, Material = NEON, Transparency = 0.15 }, CFrame.new(sx * 0.14, -1.45, 0) * CFrame.Angles(0, 0, sx * 0.3))
			end
		end
		if def.tier >= 4 then
			for j, f in { 0.3, 0.55, 0.8 } do
				diamond(CFrame.new(0, 0.9 + def.len * f, (j % 2 == 0 and -1 or 1) * 0.42), 0.34, { Color = white, Material = NEON, Thick = 0.06 })
			end
		end
	end

	-- trail anchors + element particles
	local a0 = Instance.new("Attachment")
	a0.Name = "TrailBase"
	a0.CFrame = baseCF
	a0.Parent = handle
	local a1 = Instance.new("Attachment")
	a1.Name = "TrailTip"
	a1.CFrame = tipCF
	a1.Parent = handle
	local trail = Instance.new("Trail")
	trail.Name = "SlashTrail"
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = 0.2
	trail.MinLength = 0.05
	trail.LightEmission = 1
	trail.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, el.c2), ColorSequenceKeypoint.new(0.4, el.c1), ColorSequenceKeypoint.new(1, el.c1:Lerp(C(0, 0, 0), 0.4)) })
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	trail.WidthScale = NumberSequence.new(1, 0.2)
	trail.FaceCamera = true
	trail.Enabled = false
	trail.Parent = handle
	-- ambient blade effect by element, from the middle of the blade
	local emit = Instance.new("Attachment")
	emit.CFrame = CFrame.new(baseCF.Position:Lerp(tipCF.Position, 0.4))
	emit.Parent = handle
	local bladeE
	if def.element == "fire" then
		bladeE = emitter(emit, { Texture = FIRE, Color = ColorSequence.new(el.c2, el.c1), Rate = 8 + def.tier * 5, Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(0.5, 2), Acceleration = Vector3.new(0, 5, 0), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) }), Shape = Enum.ParticleEmitterShape.Box })
	elseif def.element == "water" then
		bladeE = emitter(emit, { Color = ColorSequence.new(C(255, 255, 255), el.c1), Rate = 10 + def.tier * 4, Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(0.3, 1), Acceleration = Vector3.new(0, -3, 0), Size = NumberSequence.new(0.35, 0) })
	elseif def.element == "lightning" then
		bladeE = emitter(emit, { Color = ColorSequence.new(C(255, 255, 255), el.c1), Rate = 12 + def.tier * 5, Lifetime = NumberRange.new(0.1, 0.3), Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new(0.5, 0) })
	else
		bladeE = emitter(emit, { Color = ColorSequence.new(el.c2, el.c1), Rate = 6 + def.tier * 3, Lifetime = NumberRange.new(0.8, 1.5), Speed = NumberRange.new(0.2, 1.2), SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new(0.4, 0) })
	end
	bladeE.Shape = Enum.ParticleEmitterShape.Box
	if def.tier >= 3 then
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = el.c1, 7 + def.tier, 0.9, false
		l.Parent = handle
	end
	return m
end

local function hand(char)
	return char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
end

function Gear.applySword(char: Model, id: string?)
	for _, n in { "BladeGear", "BladeGearOff" } do
		local old = char:FindFirstChild(n)
		if old then
			old:Destroy()
		end
	end
	local def = id and Util.byId(Config.swords, id)
	local h = hand(char)
	if not def or not h then
		return
	end
	local m = Gear.buildSword(def)
	local grip = h:FindFirstChild("RightGripAttachment")
	local w = Instance.new("Weld")
	w.Name = "GripWeld"
	w.Part0 = h
	w.Part1 = m.PrimaryPart
	-- grip is at the fist; rotate so the blade extends forward from the hand (the arm points along -Y of the hand)
	-- the grip attachment already points "up" out of the front of the fist, so the blade (+Y of the handle)
	-- extends forward from the hand; a small tilt lifts the tip
	w.C0 = (grip and grip.CFrame or CFrame.new(0, -1, 0) * CFrame.Angles(math.rad(-90), 0, 0)) * CFrame.Angles(math.rad(18), 0, 0) * CFrame.new(0, 0.25, 0)
	w:SetAttribute("HandC0", w.C0)
	w.Parent = m.PrimaryPart
	m.Parent = char
	-- dual-wield blades: a matching copy in the left hand
	local lh = char:FindFirstChild("LeftHand") or char:FindFirstChild("Left Arm")
	if Gear.isDual(id) and lh then
		local off = Gear.buildSword(def)
		off.Name = "BladeGearOff"
		local lgrip = lh:FindFirstChild("LeftGripAttachment")
		local lw = Instance.new("Weld")
		lw.Name = "GripWeld"
		lw.Part0 = lh
		lw.Part1 = off.PrimaryPart
		lw.C0 = (lgrip and lgrip.CFrame or CFrame.new(0, -1, 0) * CFrame.Angles(math.rad(-90), 0, 0)) * CFrame.Angles(math.rad(18), 0, 0) * CFrame.new(0, 0.25, 0)
		lw:SetAttribute("HandC0", lw.C0)
		lw.Parent = off.PrimaryPart
		off.Parent = char
	end
	if char:GetAttribute("Sheathed") then
		char:SetAttribute("Sheathed", nil)
		Gear.sheath(char, true)
	end
end

-- Kung Fu is fought bare-handed: the blade moves to the back while fists are in use and returns to the hand
-- on the next blade swing
local lastBlade = setmetatable({}, { __mode = "k" })
function Gear.sheath(char: Model, on: boolean, now: boolean?)
	-- a blade swing draws the sword at once; it only goes back after a moment of fists alone, so a combo
	-- that mixes both does not flick it in and out
	if not on then
		lastBlade[char] = os.clock()
	elseif not now and os.clock() - (lastBlade[char] or 0) < 0.6 then
		return
	end
	if (char:GetAttribute("Sheathed") == true) == on then
		return
	end
	local m = char:FindFirstChild("BladeGear")
	local w = m and m.PrimaryPart and m.PrimaryPart:FindFirstChild("GripWeld")
	local back = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	local h = hand(char)
	if not w or not back or not h then
		return
	end
	char:SetAttribute("Sheathed", on or nil)
	if on then
		w.Part0 = back
		-- slung across the back: grip over the right shoulder, tip past the left hip
		w.C0 = CFrame.new(1.5, 1.1, 0.62) * CFrame.Angles(0, 0, math.rad(120))
	else
		w.Part0 = h
		w.C0 = w:GetAttribute("HandC0")
	end
	-- the left-hand twin crosses it on the back: grip over the left shoulder
	local off = char:FindFirstChild("BladeGearOff")
	local ow = off and off.PrimaryPart and off.PrimaryPart:FindFirstChild("GripWeld")
	local lh = char:FindFirstChild("LeftHand") or char:FindFirstChild("Left Arm")
	if ow and lh then
		if on then
			ow.Part0 = back
			ow.C0 = CFrame.new(-1.5, 1.1, 0.68) * CFrame.Angles(0, 0, math.rad(-120))
		else
			ow.Part0 = lh
			ow.C0 = ow:GetAttribute("HandC0")
		end
	end
end

function Gear.swingTrail(char: Model, on: boolean)
	for _, n in { "BladeGear", "BladeGearOff" } do
		local m = char:FindFirstChild(n)
		local t = m and m.PrimaryPart and m.PrimaryPart:FindFirstChild("SlashTrail")
		if t then
			t.Enabled = on
		end
	end
end

-- ============================================================ aura (the pieces are built in Aura.luau)
local function limb(char, ...)
	for _, n in { ... } do
		local p = char:FindFirstChild(n)
		if p then
			return p
		end
	end
end

local clearAura = Aura.clear
function Gear.applyAura(char: Model, id: string?)
	Aura.apply(char, id)
end

-- ============================================================ belt sash
function Gear.applyBelt(char: Model, id: string?)
	local old = char:FindFirstChild("BeltGear")
	if old then
		old:Destroy()
	end
	local def = id and Util.byId(Config.belts, id)
	local torso = limb(char, "LowerTorso", "Torso")
	if not def or not torso then
		return
	end
	local m = Instance.new("Model")
	m.Name = "BeltGear"
	local r15 = torso.Name == "LowerTorso"
	local y = r15 and 0.15 or -0.75
	local w, d = torso.Size.X + 0.16, torso.Size.Z + 0.16
	local dark = def.col:Lerp(Color3.new(0, 0, 0), 0.25)
	local glow = def.index > 15
	local band = part({ Size = Vector3.new(w, 0.34, d), Color = def.col, Material = glow and Enum.Material.Neon or Enum.Material.Fabric }, m)
	weld(torso, band, CFrame.new(0, y, 0))
	local knot = part({ Size = Vector3.new(0.42, 0.46, 0.2), Color = dark, Material = Enum.Material.Fabric }, m)
	weld(torso, knot, CFrame.new(0.25, y, -d / 2 - 0.05))
	for i, rot in { 0.25, -0.2 } do
		local tail = part({ Size = Vector3.new(0.2, 0.9 + def.island * 0.08, 0.08), Color = i == 1 and def.col or dark, Material = Enum.Material.Fabric }, m)
		weld(torso, tail, CFrame.new(0.25 + (i - 1.5) * 0.3, y - 0.5, -d / 2 - 0.07) * CFrame.Angles(0, 0, rot))
	end
	m.Parent = char
end

-- ============================================================ per-player hookup
local function hook(player: Player)
	local function refresh()
		local c = player.Character
		if c and c.Parent then
			Skins.apply(c, player:GetAttribute("skin"))
			Gear.applySword(c, player:GetAttribute("sword"))
			Gear.applyAura(c, not player:GetAttribute("auraHide") and player:GetAttribute("aura") or nil)
			Gear.applyBelt(c, player:GetAttribute("belt"))
		end
	end
	player:GetAttributeChangedSignal("skin"):Connect(function()
		local c = player.Character
		if c then
			Skins.apply(c, player:GetAttribute("skin"))
		end
	end)
	player:GetAttributeChangedSignal("belt"):Connect(function()
		local c = player.Character
		if c then
			Gear.applyBelt(c, player:GetAttribute("belt"))
		end
	end)
	player.CharacterAdded:Connect(function(c)
		c:WaitForChild("HumanoidRootPart", 10)
		task.wait(0.6)
		refresh()
	end)
	player:GetAttributeChangedSignal("sword"):Connect(function()
		local c = player.Character
		if c then
			Gear.applySword(c, player:GetAttribute("sword"))
		end
	end)
	local function auraChanged()
		local c = player.Character
		if c then
			Gear.applyAura(c, not player:GetAttribute("auraHide") and player:GetAttribute("aura") or nil)
		end
	end
	player:GetAttributeChangedSignal("aura"):Connect(auraChanged)
	player:GetAttributeChangedSignal("auraHide"):Connect(auraChanged)
	if player.Character then
		task.spawn(function()
			task.wait(0.6)
			refresh()
		end)
	end
end

function Gear.start()
	for _, p in Players:GetPlayers() do
		hook(p)
	end
	Players.PlayerAdded:Connect(hook)
	Players.PlayerRemoving:Connect(function(p)
		if p.Character then
			clearAura(p.Character)
		end
	end)
end

-- rebuild helper used by demos/previews on arbitrary rigs
Gear.clearAura = clearAura

return Gear
