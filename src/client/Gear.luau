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
	local guard = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.14, 0.7 + def.tier * 0.05, 0.7 + def.tier * 0.05), Color = C(255, 214, 120), Material = Enum.Material.Metal }, m)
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
	if def.goofy and first then
		-- two googly eyes and a grin on the fat end of the log
		for _, side in { 1, -1 } do
			local eye = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.34, Color = C(255, 255, 255), Material = Enum.Material.SmoothPlastic }, m)
			eye.CFrame = last.CFrame * CFrame.new(side * 0.2, -0.3, -0.1)
			weld(handle, eye)
			local pupil = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.16, Color = C(20, 20, 30), Material = Enum.Material.SmoothPlastic }, m)
			pupil.CFrame = eye.CFrame * CFrame.new(side * -0.03, 0.04, -0.12)
			weld(handle, pupil)
		end
		local grin = part({ Size = Vector3.new(0.4, 0.08, 0.06), Color = C(60, 30, 20), Material = Enum.Material.SmoothPlastic }, m)
		grin.CFrame = last.CFrame * CFrame.new(0, -0.62, -0.08)
		weld(handle, grin)
	end
	-- tip
	local tip = part({ Size = Vector3.new(def.w * 0.4, 0.5, 0.1), Color = def.glow, Material = Enum.Material.Neon }, m)
	tip.CFrame = cf * CFrame.new(0, 0.2, 0)
	weld(handle, tip)
	-- trail anchors + element particles
	local a0 = Instance.new("Attachment")
	a0.Name = "TrailBase"
	a0.CFrame = CFrame.new(0, 1.1 + def.len * 0.45, 0) -- the trail follows the outer half of the blade
	a0.Parent = handle
	local a1 = Instance.new("Attachment")
	a1.Name = "TrailTip"
	a1.CFrame = handle.CFrame:ToObjectSpace(cf * CFrame.new(0, 0.4, 0))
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
end

function Gear.swingTrail(char: Model, on: boolean)
	local m = char:FindFirstChild("BladeGear")
	local t = m and m.PrimaryPart and m.PrimaryPart:FindFirstChild("SlashTrail")
	if t then
		t.Enabled = on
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
