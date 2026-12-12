-- Visible gear for every player, built on each client from replicated attributes (sword, aura): blade models,
-- element particles + trails on the blade, and layered auras (glow, wisps, element orbiters, spinning ground
-- sigil, halo). Built locally so quality can scale with distance and nothing extra replicates.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)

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
function Gear.buildSword(def)
	local el = Config.elements[def.element]
	local m = Instance.new("Model")
	m.Name = "BladeGear"
	local handle = part({ Name = "Handle", Size = Vector3.new(0.34, 1.5, 0.34), Color = C(40, 28, 34), Material = Enum.Material.Fabric, Shape = Enum.PartType.Block }, m)
	handle.CFrame = CFrame.new(0, 0, 0)
	m.PrimaryPart = handle
	-- grip wrap rings
	for i = -2, 2 do
		local r = part({ Size = Vector3.new(0.4, 0.12, 0.4), Color = def.glow, Material = Enum.Material.Neon }, m)
		r.CFrame = handle.CFrame * CFrame.new(0, i * 0.3, 0)
		weld(handle, r)
	end
	local pommel = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.55, Color = def.glow, Material = Enum.Material.Neon }, m)
	pommel.CFrame = handle.CFrame * CFrame.new(0, -0.85, 0)
	weld(handle, pommel)
	-- guard (tsuba): round for katana, wider cross for heavier tiers
	local guard = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.18, 1.2 + def.tier * 0.18, 1.2 + def.tier * 0.18), Color = C(255, 214, 120), Material = Enum.Material.Metal }, m)
	guard.CFrame = handle.CFrame * CFrame.new(0, 0.82, 0) * CFrame.Angles(0, 0, math.pi / 2)
	weld(handle, guard)
	-- blade built from tapered, slightly curved segments with a glowing edge strip
	local N = 7
	local seg = def.len / N
	local cf = handle.CFrame * CFrame.new(0, 0.9, 0)
	local first, last
	for i = 1, N do
		local k = (i - 1) / (N - 1)
		local w = def.w * (1 - k * 0.45)
		cf = cf * CFrame.Angles((def.curve or 0) * (i == 1 and 0 or 1), 0, 0)
		local s = part({ Size = Vector3.new(w, seg + 0.02, 0.1), Color = def.col, Material = Enum.Material.Metal, Reflectance = 0.15 }, m)
		s.CFrame = cf * CFrame.new(0, seg / 2, 0)
		weld(handle, s)
		local e = part({ Size = Vector3.new(w * 0.55, seg + 0.02, 0.13), Color = def.glow, Material = Enum.Material.Neon, Transparency = 0.15 }, m)
		e.CFrame = s.CFrame
		weld(handle, e)
		cf = cf * CFrame.new(0, seg, 0)
		first = first or s
		last = s
	end
	-- tip
	local tip = part({ Size = Vector3.new(def.w * 0.4, 0.5, 0.1), Color = def.glow, Material = Enum.Material.Neon }, m)
	tip.CFrame = cf * CFrame.new(0, 0.2, 0)
	weld(handle, tip)
	-- trail anchors + element particles
	local a0 = Instance.new("Attachment")
	a0.Name = "TrailBase"
	a0.CFrame = CFrame.new(0, 1.1, 0)
	a0.Parent = handle
	local a1 = Instance.new("Attachment")
	a1.Name = "TrailTip"
	a1.CFrame = handle.CFrame:ToObjectSpace(cf * CFrame.new(0, 0.4, 0))
	a1.Parent = handle
	local trail = Instance.new("Trail")
	trail.Name = "SlashTrail"
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = 0.28
	trail.MinLength = 0.05
	trail.LightEmission = 1
	trail.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, el.c2), ColorSequenceKeypoint.new(0.4, el.c1), ColorSequenceKeypoint.new(1, el.c1:Lerp(C(0, 0, 0), 0.4)) })
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 1) })
	trail.WidthScale = NumberSequence.new(1, 0.2)
	trail.FaceCamera = true
	trail.Enabled = false
	trail.Parent = handle
	-- ambient blade effect by element
	local emit = Instance.new("Attachment")
	emit.CFrame = handle.CFrame:ToObjectSpace(cf * CFrame.new(0, -def.len / 2, 0))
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
	local old = char:FindFirstChild("BladeGear")
	if old then
		old:Destroy()
	end
	local def = id and Util.byId(Config.swords, id)
	local h = hand(char)
	if not def or not h then
		return
	end
	local m = Gear.buildSword(def)
	local grip = h:FindFirstChild("RightGripAttachment")
	local w = Instance.new("Weld")
	w.Part0 = h
	w.Part1 = m.PrimaryPart
	-- grip is at the fist; rotate so the blade extends forward from the hand (the arm points along -Y of the hand)
	w.C0 = (grip and grip.CFrame or CFrame.new(0, -0.5, 0)) * CFrame.Angles(math.rad(-90), 0, 0) * CFrame.new(0, 0.2, 0)
	w.Parent = m.PrimaryPart
	m.Parent = char
end

function Gear.swingTrail(char: Model, on: boolean)
	local m = char:FindFirstChild("BladeGear")
	local t = m and m.PrimaryPart and m.PrimaryPart:FindFirstChild("SlashTrail")
	if t then
		t.Enabled = on
	end
end

-- ============================================================ aura
local live: { [Model]: any } = {}

local function limb(char, ...)
	for _, n in { ... } do
		local p = char:FindFirstChild(n)
		if p then
			return p
		end
	end
end

local function clearAura(char)
	local a = live[char]
	if a then
		a.folder:Destroy()
		for _, o in a.extra do
			o:Destroy()
		end
		live[char] = nil
	end
end

local ORBITER_SHAPE = {
	fire = function(c1, c2)
		return Enum.PartType.Ball, Vector3.one * 0.6, Enum.Material.Neon, c2
	end,
	water = function(c1, c2)
		return Enum.PartType.Ball, Vector3.one * 0.7, Enum.Material.Glass, c1
	end,
	wind = function(c1, c2)
		return Enum.PartType.Block, Vector3.new(0.12, 0.12, 1.8), Enum.Material.Neon, c2
	end,
	earth = function(c1, c2)
		return Enum.PartType.Block, Vector3.new(0.8, 0.8, 0.8), Enum.Material.Slate, c2
	end,
	lightning = function(c1, c2)
		return Enum.PartType.Block, Vector3.new(0.14, 1.2, 0.14), Enum.Material.Neon, c2
	end,
	spirit = function(c1, c2)
		return Enum.PartType.Block, Vector3.new(0.5, 0.5, 0.5), Enum.Material.Neon, c1
	end,
}

function Gear.applyAura(char: Model, id: string?)
	clearAura(char)
	local def = id and Util.byId(Config.auras, id)
	if not def then
		return
	end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	local torso = limb(char, "UpperTorso", "Torso")
	local lower = limb(char, "LowerTorso", "Torso")
	if not hrp or not torso then
		return
	end
	local el = Config.elements[def.element]
	local t = def.tier
	local c1, c2 = el.c1, el.c2
	local folder = Instance.new("Folder")
	folder.Name = "AuraGear"
	folder.Parent = char
	local a = { folder = folder, extra = {}, orbiters = {}, t = t, def = def }
	live[char] = a

	-- body glow on the main limbs
	for _, n in { "UpperTorso", "LowerTorso", "Head", "RightUpperArm", "LeftUpperArm", "RightUpperLeg", "LeftUpperLeg", "Torso" } do
		local p = char:FindFirstChild(n)
		if p then
			local big = n == "UpperTorso" or n == "Torso" or n == "LowerTorso"
			local e = emitter(p, {
				Color = ColorSequence.new(c2, c1), Rate = big and (5 + t * 3) or (2 + t), Lifetime = NumberRange.new(0.8, 1.5), Speed = NumberRange.new(0.3, 1.6),
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9 + t * 0.15), NumberSequenceKeypoint.new(1, 0) }),
				Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, Acceleration = Vector3.new(0, 2, 0),
			})
			e.Name = "AuraGlow"
			table.insert(a.extra, e)
		end
	end	-- rising wisps / smoke (element flavoured)
	local wisp = emitter(lower, {
		Texture = def.element == "fire" and FIRE or SMOKE, Color = ColorSequence.new(c1, c2), Rate = 4 + t * 2.5, Lifetime = NumberRange.new(1.0, 1.7),
		Speed = NumberRange.new(0.5, 2), EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, 7, 0), ZOffset = -1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2 + t * 0.4), NumberSequenceKeypoint.new(1, 0.2) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.75), NumberSequenceKeypoint.new(0.5, 0.7), NumberSequenceKeypoint.new(1, 1) }),
		SpreadAngle = Vector2.new(25, 25), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40),
	})
	wisp.Name = "AuraWisp"
	table.insert(a.extra, wisp)

	-- light
	if t >= 2 then
		local l = Instance.new("PointLight")
		l.Name = "AuraLight"
		l.Color, l.Range, l.Brightness, l.Shadows = c1, 10 + t * 3, 1 + t * 0.3, false
		l.Parent = torso
		table.insert(a.extra, l)
	end

	-- hand/foot trails for motion
	if t >= 3 then
		for _, n in { "RightHand", "LeftHand", "RightFoot", "LeftFoot" } do
			local p = char:FindFirstChild(n)
			if p then
				local at0, at1 = Instance.new("Attachment"), Instance.new("Attachment")
				at0.Position, at1.Position = Vector3.new(0, 0.3, 0), Vector3.new(0, -0.3, 0)
				at0.Parent, at1.Parent = p, p
				local tr = Instance.new("Trail")
				tr.Attachment0, tr.Attachment1 = at0, at1
				tr.Lifetime = 0.5
				tr.LightEmission = 1
				tr.Color = ColorSequence.new(c2, c1)
				tr.Transparency = NumberSequence.new(0.2, 1)
				tr.WidthScale = NumberSequence.new(1.6, 0)
				tr.Parent = p
				table.insert(a.extra, tr)
				table.insert(a.extra, at0)
				table.insert(a.extra, at1)
			end
		end
	end

	-- orbiters circling the body (client-animated each frame)
	local count = ({ 0, 3, 4, 6, 8 })[t]
	local shape, size, mat, col = ORBITER_SHAPE[def.element](c1, c2)
	for i = 1, count do
		local o = part({ Anchored = true, Shape = shape, Size = size, Material = mat, Color = col, Transparency = 0.05 }, folder)
		if def.element == "wind" then
			o.Shape = Enum.PartType.Block
		end
		local at0, at1 = Instance.new("Attachment"), Instance.new("Attachment")
		at0.Position, at1.Position = Vector3.new(0.2, 0, 0), Vector3.new(-0.2, 0, 0)
		at0.Parent, at1.Parent = o, o
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = at0, at1
		tr.Lifetime = 0.45
		tr.LightEmission = 1
		tr.Color = ColorSequence.new(c2, c1)
		tr.Transparency = NumberSequence.new(0.1, 1)
		tr.WidthScale = NumberSequence.new(1, 0)
		tr.Parent = o
		table.insert(a.orbiters, { part = o, phase = i / count * math.pi * 2, rise = i % 2 == 0 and 1 or -1, radius = 3.2 + (i % 3) * 0.5 })
	end

	-- ground sigil + halo (anchored, positioned per frame, parented to workspace folder)
	local sigil = Instance.new("Model")
	sigil.Name = "Sigil"
	local ring = part({ Anchored = true, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 8 + t, 8 + t), Color = c1, Material = Enum.Material.Neon, Transparency = 0.35 }, sigil)
	local ring2 = part({ Anchored = true, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.14, 6.6 + t * 0.8, 6.6 + t * 0.8), Color = C(10, 6, 20), Material = Enum.Material.SmoothPlastic, Transparency = 0.45 }, sigil)
	local spokes = {}
	for i = 1, 4 + t do
		spokes[i] = part({ Anchored = true, Size = Vector3.new(0.3, 0.15, 6 + t * 0.7), Color = c2, Material = Enum.Material.Neon, Transparency = 0.25 }, sigil)
	end
	sigil.Parent = fx
	table.insert(a.extra, sigil)
	a.sigil = { model = sigil, ring = ring, ring2 = ring2, spokes = spokes }
	if t >= 3 then
		local halo = part({ Anchored = true, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.14, 4.2, 4.2), Color = c2, Material = Enum.Material.Neon, Transparency = 0.2 }, folder)
		a.halo = halo
	end
	if t >= 4 then
		local h = Instance.new("Highlight")
		h.Name = "AuraRim"
		h.FillColor, h.OutlineColor = c1, c2
		h.FillTransparency, h.OutlineTransparency = 0.82, 0.25
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = char
		table.insert(a.extra, h)
	end
end

local clock = 0
RunService.Heartbeat:Connect(function(dt)
	clock += dt
	local cam = workspace.CurrentCamera
	for char, a in live do
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if not hrp or not char.Parent then
			clearAura(char)
			continue
		end
		local near = cam and (cam.CFrame.Position - hrp.Position).Magnitude < 160
		local want = near and char or nil
		if a.folder.Parent ~= want then
			a.folder.Parent = want
		end
		if not near then
			continue
		end
		local base = hrp.CFrame
		for _, o in a.orbiters do
			local ang = clock * (1.6 + a.t * 0.2) * o.rise + o.phase
			local y = math.sin(clock * 1.3 + o.phase) * 1.4 + 0.2
			local pos = base.Position + Vector3.new(math.cos(ang) * o.radius, y, math.sin(ang) * o.radius)
			o.part.CFrame = CFrame.lookAt(pos, pos + Vector3.new(-math.sin(ang), 0.2, math.cos(ang)) * o.rise)
		end
		local s = a.sigil
		if s then
			local g = base.Position - Vector3.new(0, 2.95, 0)
			local spin = clock * 0.9
			local flat = CFrame.new(g) * CFrame.Angles(0, spin, math.pi / 2)
			s.ring.CFrame = flat
			s.ring2.CFrame = CFrame.new(g + Vector3.new(0, 0.02, 0)) * CFrame.Angles(0, -spin * 0.5, math.pi / 2)
			local n = #s.spokes
			for i, sp in s.spokes do
				sp.CFrame = CFrame.new(g + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, spin * 1.4 + i / n * math.pi, 0)
			end
			local pulse = 0.3 + math.sin(clock * 3) * 0.08
			s.ring.Transparency = pulse
		end
		if a.halo then
			a.halo.CFrame = base * CFrame.new(0, 1.2, 1.1) * CFrame.Angles(0, math.rad(90), clock * 1.5)
			a.halo.CFrame = a.halo.CFrame * CFrame.Angles(0, 0, 0)
		end
	end
end)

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
			Gear.applySword(c, player:GetAttribute("sword"))
			Gear.applyAura(c, player:GetAttribute("aura"))
			Gear.applyBelt(c, player:GetAttribute("belt"))
		end
	end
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
	player:GetAttributeChangedSignal("aura"):Connect(function()
		local c = player.Character
		if c then
			Gear.applyAura(c, player:GetAttribute("aura"))
		end
	end)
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
