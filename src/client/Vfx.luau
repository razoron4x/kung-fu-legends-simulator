-- Combat visuals: slash arcs (curved beams), shockwaves, element impact bursts, floating gain numbers,
-- dummy reactions, rank-up / rebirth / boss cinematics and camera shake. All client-side, all cleaned up by Debris.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local Anims = require(script.Parent.Anims)
local Gear = require(script.Parent.Gear)
local Pets = require(script.Parent.Pets)
local Poser = require(script.Parent.Poser)

local Vfx = {}
local C = Color3.fromRGB
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local rng = Random.new()
local localPlayer = Players.LocalPlayer
Vfx.musicVol = 0.3 -- music slider in the menu, 0 to 1
Vfx.soundOn = not RunService:IsStudio() -- Studio test runs are silent unless a clip session turns sound on

local fx = Instance.new("Folder")
fx.Name = "CombatFx"
fx.Parent = workspace

local function tween(inst, secs, props, style, dir)
	local t = TweenService:Create(inst, TweenInfo.new(secs, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end
Vfx.tween = tween

local function anchor(cf)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.one
	p.CFrame = cf
	p.Parent = fx
	return p
end

function Vfx.sound(id: string, vol: number?, pitch: number?, parent: Instance?)
	if not Vfx.soundOn then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = vol or 0.5
	s.PlaybackSpeed = pitch or 1
	s.RollOffMaxDistance = 90
	s.Parent = parent or workspace
	s:Play()
	Debris:AddItem(s, 3)
end

-- ===== camera shake (local player only), a decaying offset applied each render step
local shakeAmt, shakeT = 0, 0
Vfx.shakeOn = true
function Vfx.shake(amount: number, secs: number?)
	if not Vfx.shakeOn then
		return
	end
	shakeAmt = math.max(shakeAmt, amount)
	shakeT = math.max(shakeT, secs or 0.25)
end
RunService:BindToRenderStep("CamShake", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if shakeAmt > 0.001 then
		local cam = workspace.CurrentCamera
		local a = shakeAmt
		cam.CFrame = cam.CFrame * CFrame.Angles(rng:NextNumber(-a, a) * 0.02, rng:NextNumber(-a, a) * 0.02, rng:NextNumber(-a, a) * 0.01)
		shakeAmt = math.max(0, shakeAmt - dt * (shakeAmt / math.max(0.05, shakeT)) * 3)
	end
end)

-- ===== primitives
function Vfx.ring(cf: CFrame, color: Color3, from: number, to: number, secs: number, thick: number?)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Shape = Enum.PartType.Cylinder
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = 0.15
	p.Size = Vector3.new(thick or 0.25, from, from)
	p.CFrame = cf * CFrame.Angles(0, 0, math.pi / 2)
	p.Parent = fx
	tween(p, secs, { Size = Vector3.new(thick or 0.25, to, to), Transparency = 1 }, Enum.EasingStyle.Quint)
	Debris:AddItem(p, secs + 0.1)
end

function Vfx.burst(pos: Vector3, c1: Color3, c2: Color3, count: number, speed: number?, size: number?)
	local a = anchor(CFrame.new(pos))
	local e = Instance.new("ParticleEmitter")
	e.Texture = SPARK
	e.LightEmission = 1
	e.Color = ColorSequence.new(c2, c1)
	e.Lifetime = NumberRange.new(0.35, 0.8)
	e.Speed = NumberRange.new((speed or 22) * 0.5, speed or 22)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size or 1.2), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new(0, 1)
	e.Drag = 4
	e.Rate = 0
	e.Parent = a
	e:Emit(count)
	Debris:AddItem(a, 1.2)
end

-- curved slash ribbon between two points in front of the character
function Vfx.arc(cf: CFrame, a: Vector3, b: Vector3, bend: number, c1: Color3, c2: Color3, width: number, secs: number)
	local p = anchor(cf)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = a, b
	a0.Parent, a1.Parent = p, p
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a0, a1
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.Segments = 24
	beam.CurveSize0, beam.CurveSize1 = bend, -bend
	beam.Width0, beam.Width1 = width, width
	beam.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, c1), ColorSequenceKeypoint.new(0.5, c2), ColorSequenceKeypoint.new(1, c1) })
	beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.1), NumberSequenceKeypoint.new(0.85, 0.1), NumberSequenceKeypoint.new(1, 1) })
	beam.Parent = p
	tween(beam, secs, { Width0 = 0, Width1 = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(p, secs + 0.1)
end

local function fxPart(props)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	for k, v in props do
		p[k] = v
	end
	p.Parent = fx
	return p
end

-- A crescent slash: an arc of tapered neon segments (coloured outside, white-hot core) that sweeps forward
-- and fades. The arc lies in cf's flat plane and is centred on cf's forward direction.
function Vfx.crescent(cf: CFrame, radius: number, sweep: number, thick: number, c1: Color3, c2: Color3, secs: number, travel: number?)
	local N = 9
	local go = travel or 2.2
	local segLen = radius * sweep / N * 1.1
	for i = 1, N do
		local k = (i - 0.5) / N
		local w = thick * (0.12 + 0.88 * math.sin(k * math.pi))
		local at = cf * CFrame.Angles(0, (0.5 - k) * sweep, 0)
		local outer = fxPart({ Size = Vector3.new(segLen, 0.14, w), Color = c1, Transparency = 0.1, CFrame = at * CFrame.new(0, 0, -(radius - w / 2)) })
		tween(outer, secs, { CFrame = at * CFrame.new(0, 0, -(radius + go - w * 0.2)), Size = Vector3.new(segLen * 1.25, 0.1, w * 0.4), Transparency = 1 }, Enum.EasingStyle.Quad)
		Debris:AddItem(outer, secs + 0.05)
		if i > 1 and i < N then
			local core = fxPart({ Size = Vector3.new(segLen, 0.2, w * 0.38), Color = c2, CFrame = at * CFrame.new(0, 0, -(radius - w * 0.22)) })
			tween(core, secs * 0.8, { CFrame = at * CFrame.new(0, 0, -(radius + go + 0.2)), Size = Vector3.new(segLen * 1.25, 0.12, w * 0.1), Transparency = 1 }, Enum.EasingStyle.Quad)
			Debris:AddItem(core, secs)
		end
	end
end

-- A hit: a white flash, two shock rings facing the attacker and streaks flying outward from the point of impact
function Vfx.impact(at: CFrame, c1: Color3, c2: Color3, scale: number)
	local flash = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 1.1 * scale, Color = c2, Transparency = 0.15, CFrame = at })
	tween(flash, 0.2, { Size = Vector3.one * 3.4 * scale, Transparency = 1 }, Enum.EasingStyle.Quad)
	Debris:AddItem(flash, 0.25)
	local facing = at * CFrame.Angles(math.pi / 2, 0, 0)
	Vfx.ring(facing, c1, 1, 7.5 * scale, 0.32, 0.16)
	Vfx.ring(facing * CFrame.new(0, 0.6, 0), c2, 0.5, 4.5 * scale, 0.24, 0.12)
	local n = 7
	local spin = rng:NextNumber(0, math.pi * 2)
	for i = 1, n do
		local dir = at * CFrame.Angles(0, 0, spin + i / n * math.pi * 2) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(rng:NextNumber(-0.35, 0.35), rng:NextNumber(-0.2, 0.5), 0)
		local len = rng:NextNumber(1.2, 2.2) * scale
		local streak = fxPart({ Size = Vector3.new(0.14, 0.14, len), Color = i % 2 == 0 and c1 or c2, CFrame = dir * CFrame.new(0, 0, -(0.8 + len / 2)) })
		tween(streak, 0.26, { CFrame = dir * CFrame.new(0, 0, -(3.2 * scale + len)), Size = Vector3.new(0.05, 0.05, len * 0.5), Transparency = 1 }, Enum.EasingStyle.Quad)
		Debris:AddItem(streak, 0.3)
	end
end

-- A pillar of light that shoots up from a point and thins away
function Vfx.pillar(pos: Vector3, c1: Color3, c2: Color3, height: number, width: number)
	for i, c in { c1, c2 } do
		local w = width * (i == 1 and 1 or 0.45)
		local p = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, w, w), Color = c, Transparency = i == 1 and 0.45 or 0.05, CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2) })
		tween(p, 0.14, { Size = Vector3.new(height, w, w), CFrame = CFrame.new(pos + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2) }, Enum.EasingStyle.Quad)
		task.delay(0.14, function()
			tween(p, 0.3, { Size = Vector3.new(height * 1.15, 0.05, 0.05), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		Debris:AddItem(p, 0.5)
	end
end

-- Shards of light that burst out of the ground in a ring
function Vfx.spikes(pos: Vector3, c1: Color3, c2: Color3, n: number, radius: number)
	local spin = rng:NextNumber(0, math.pi * 2)
	for i = 1, n do
		local h = rng:NextNumber(2.2, 4.2)
		local base = CFrame.new(pos) * CFrame.Angles(0, spin + i / n * math.pi * 2, 0) * CFrame.new(0, 0, -radius) * CFrame.Angles(-0.45, 0, 0)
		local p = fxPart({ Size = Vector3.new(0.5, 0.2, 0.5), Color = i % 2 == 0 and c1 or c2, CFrame = base })
		tween(p, 0.12, { Size = Vector3.new(0.5, h, 0.5), CFrame = base * CFrame.new(0, h / 2, 0) }, Enum.EasingStyle.Back)
		task.delay(0.3, function()
			tween(p, 0.25, { Size = Vector3.new(0.05, h, 0.05), Transparency = 1 })
		end)
		Debris:AddItem(p, 0.6)
	end
end

function Vfx.floatText(adorn: Instance, text: string, color: Color3, size: number?)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(200, 50)
	bb.StudsOffset = Vector3.new(rng:NextNumber(-1.5, 1.5), 4, 0)
	bb.AlwaysOnTop = true
	bb.Adornee = adorn
	bb.Parent = adorn
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.GothamBlack
	t.TextSize = size or 26
	t.Text = text
	t.TextColor3 = color
	t.Parent = bb
	local s = Instance.new("UIStroke")
	s.Thickness = 2
	s.Color = C(20, 10, 30)
	s.Parent = t
	tween(bb, 0.9, { StudsOffset = bb.StudsOffset + Vector3.new(0, 4.5, 0) }, Enum.EasingStyle.Quad)
	task.delay(0.45, function()
		if t.Parent then
			tween(t, 0.45, { TextTransparency = 1 })
			tween(s, 0.45, { Transparency = 1 })
		end
	end)
	Debris:AddItem(bb, 1.1)
end

-- floating text at a spot in the world (PVP damage numbers)
function Vfx.textAt(pos: Vector3, text: string, color: Color3, size: number?)
	local at = Instance.new("Attachment")
	at.WorldPosition = pos
	at.Parent = workspace.Terrain
	Vfx.floatText(at, text, color, size)
	Debris:AddItem(at, 1.2)
end

-- ===== animation driver: keeps a Poser rig alive while strikes keep coming, then hands the body back
local rigTimers: { [Model]: number } = {}
local function play(char: Model, clip, speed: number?)
	local rig = Poser.rig(char)
	rig:play(clip, { fade = 0.04, speed = speed or 1 })
	local until_ = os.clock() + clip.len / (speed or 1) + 0.25
	rigTimers[char] = until_
	task.delay(clip.len / (speed or 1) + 0.28, function()
		if rigTimers[char] == until_ then
			rigTimers[char] = nil
			if char.Parent then
				Poser.rig(char):destroy(0.25)
			end
		end
	end)
end
Vfx.play = play

local dummies, dummiesAt = {}, -100
local function dummyShake(pos: Vector3)
	local best, bd = nil, 22
	-- the list of training dummies is rebuilt every few seconds, not on every strike
	if os.clock() - dummiesAt > 5 then
		dummiesAt = os.clock()
		dummies = {}
		for _, d in workspace.World:GetDescendants() do
			if d.Name == "Dummy" and d:IsA("Model") then
				table.insert(dummies, d)
			end
		end
	end
	for _, d in dummies do
		if d.Parent then
			local home = d:GetAttribute("Home")
			if home and (home - pos).Magnitude < bd then
				best, bd = d, (home - pos).Magnitude
			end
		end
	end
	if best then
		local target = best:FindFirstChild("Target")
		if target and not target:GetAttribute("Busy") then
			target:SetAttribute("Busy", true)
			local cf = target.CFrame
			tween(target, 0.07, { CFrame = cf * CFrame.Angles(0.35, rng:NextNumber(-0.5, 0.5), 0) }, Enum.EasingStyle.Quad)
			task.delay(0.07, function()
				tween(target, 0.4, { CFrame = cf }, Enum.EasingStyle.Elastic)
				task.delay(0.4, function()
					target:SetAttribute("Busy", false)
				end)
			end)
		end
	end
end

-- ===== the main strike effect (all clients draw it for any player in range)
-- how the slash plane is rolled for each swing (0 = flat, 90 degrees = straight down)
local BLADE_ROLL = { slashR = math.rad(-38), slashL = math.rad(28), overhead = math.rad(88) }

-- every Kung Fu style has its own colours, a glow on the fists and its own strike effect
local function styleGlow(char: Model, st)
	local want = st and st.id or ""
	if char:GetAttribute("glowStyle") == want then
		return
	end
	char:SetAttribute("glowStyle", want)
	for _, n in { "RightHand", "LeftHand" } do
		local h = char:FindFirstChild(n)
		if h then
			local old = h:FindFirstChild("StyleGlow")
			if old then
				old:Destroy()
			end
			if st then
				local a = Instance.new("Attachment")
				a.Name = "StyleGlow"
				a.Parent = h
				local e = Instance.new("ParticleEmitter")
				e.Texture = st.index % 2 == 0 and "rbxasset://textures/particles/sparkles_main.dds" or "rbxasset://textures/particles/fire_main.dds"
				e.Color = ColorSequence.new(st.c1, st.c2)
				e.LightEmission = 0.8
				e.Rate = 10 + st.tier * 3
				e.Lifetime = NumberRange.new(0.3, 0.6)
				e.Speed = NumberRange.new(0.5, 2)
				e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7 + st.tier * 0.08), NumberSequenceKeypoint.new(1, 0) })
				e.SpreadAngle = Vector2.new(180, 180)
				e.Parent = a
				local l = Instance.new("PointLight")
				l.Color, l.Range, l.Brightness, l.Shadows = st.c1, 6, 0.8, false
				l.Parent = a
			end
		end
	end
end
local function styleFx(st, at: CFrame, hrp: BasePart, heavy: boolean)
	local k, c1, c2 = st.fx, st.c1, st.c2
	local s = heavy and 1.5 or 1
	local feet = hrp.Position - Vector3.new(0, 2.8, 0)
	if k == "ring" then
		Vfx.ring(CFrame.new(at.Position), c1, 1, 9 * s, 0.3, 0.25)
	elseif k == "crescent" then
		Vfx.crescent(hrp.CFrame * CFrame.new(0, 0.6, -1.5), 3.5 * s, math.rad(120), 1.4, c1, c2, 0.35, 14)
	elseif k == "burst" then
		Vfx.burst(at.Position, c1, c2, math.floor(16 * s), 26, 1)
	elseif k == "pillar" then
		Vfx.pillar(Vector3.new(at.Position.X, feet.Y, at.Position.Z), c1, c2, 12 * s, 1.4)
	elseif k == "spikes" then
		Vfx.spikes(Vector3.new(at.Position.X, feet.Y, at.Position.Z), c1, c2, 5, 2.2 * s)
	-- ===== v34 signature strikes for the island 6 and 7 styles (bigger and busier the higher the island)
	elseif k == "moon" then
		Vfx.crescent(hrp.CFrame * CFrame.new(0, 0.6, -1.5), 3.8 * s, math.rad(160), 1.5, c1, c2, 0.4, 16)
		Vfx.ring(CFrame.new(feet), c2, 1, 8 * s, 0.35, 0.2)
	elseif k == "starfall" then
		for i = 1, 4 do
			local a = i / 4 * math.pi * 2
			task.delay(i * 0.04, function()
				Vfx.pillar(Vector3.new(at.Position.X + math.cos(a) * 3, feet.Y, at.Position.Z + math.sin(a) * 3), c1, c2, 9 * s, 0.7)
			end)
		end
		Vfx.burst(at.Position, c2, c1, math.floor(10 * s), 22, 0.8)
	elseif k == "vortex" then
		for i = 1, 4 do
			task.delay(i * 0.04, function()
				Vfx.ring(CFrame.new(feet + Vector3.new(0, i * 1.3, 0)) * CFrame.Angles(0, 0, (i % 2 == 0 and 0.25 or -0.25)), i % 2 == 0 and c1 or c2, 1, (4 + i * 1.5) * s, 0.3, 0.18)
			end)
		end
		Vfx.burst(at.Position, c1, c2, math.floor(14 * s), 18, 1)
	elseif k == "mantis" then
		Vfx.crescent(hrp.CFrame * CFrame.new(-0.8, 0.8, -1.4) * CFrame.Angles(0, 0, 0.6), 3 * s, math.rad(110), 1.1, c1, c2, 0.3, 12)
		Vfx.crescent(hrp.CFrame * CFrame.new(0.8, 0.8, -1.4) * CFrame.Angles(0, 0, -0.6), 3 * s, math.rad(110), 1.1, c2, c1, 0.3, 12)
	elseif k == "dragon" then
		Vfx.pillar(Vector3.new(at.Position.X, feet.Y, at.Position.Z), c1, c2, 14 * s, 1.6)
		for i = 1, 3 do
			task.delay(i * 0.06, function()
				Vfx.ring(CFrame.new(feet + Vector3.new(0, i * 2.2, 0)), c2, 2, 5 * s, 0.3, 0.2)
			end)
		end
	elseif k == "nova" then
		Vfx.impact(at, c1, c2, 1.3 * s)
		Vfx.ring(CFrame.new(feet), c1, 2, 13 * s, 0.4, 0.3)
		Vfx.burst(at.Position, c2, c1, math.floor(22 * s), 30, 1.2)
	elseif k == "lotus" then
		Vfx.spikes(Vector3.new(at.Position.X, feet.Y, at.Position.Z), c2, c1, 8, 2.6 * s)
		Vfx.ring(CFrame.new(feet), c1, 1, 10 * s, 0.35, 0.25)
		Vfx.burst(at.Position, c2, c1, math.floor(10 * s), 14, 0.9)
	elseif k == "serpent" then
		for i = 1, 5 do
			task.delay(i * 0.035, function()
				local side = i % 2 == 0 and 1 or -1
				Vfx.burst((hrp.CFrame * CFrame.new(side * 0.9, 0.4, -1.2 - i * 1.1)).Position, c1, c2, 5, 10, 0.7)
			end)
		end
		Vfx.crescent(hrp.CFrame * CFrame.new(0, 0.4, -2) * CFrame.Angles(0, 0, math.pi / 2), 2.6 * s, math.rad(140), 1, c2, c1, 0.35, 14)
	elseif k == "crane" then
		for _, side in { -1, 1 } do
			Vfx.crescent(hrp.CFrame * CFrame.new(side * 1.2, 1.4, -0.8) * CFrame.Angles(0, 0, side * 1.1), 4 * s, math.rad(130), 1.4, c1, c2, 0.4, 10)
		end
		Vfx.ring(CFrame.new(feet), c2, 2, 11 * s, 0.35, 0.2)
	elseif k == "phoenix" then
		Vfx.pillar(Vector3.new(at.Position.X, feet.Y, at.Position.Z), c1, c2, 16 * s, 2)
		Vfx.crescent(hrp.CFrame * CFrame.new(0, 1.5, -1.2), 4.5 * s, math.rad(170), 1.6, c2, c1, 0.4, 12)
		Vfx.burst(at.Position, c1, c2, math.floor(18 * s), 26, 1.2)
	elseif k == "eclipse" then
		Vfx.ring(CFrame.new(at.Position) * CFrame.Angles(math.pi / 2, 0, 0), c1, 1, 7 * s, 0.4, 0.5)
		Vfx.ring(CFrame.new(at.Position) * CFrame.Angles(math.pi / 2, 0, 0), c2, 2, 9 * s, 0.35, 0.18)
		Vfx.ring(CFrame.new(feet), c2, 2, 14 * s, 0.4, 0.25)
		Vfx.burst(at.Position, c2, c1, math.floor(20 * s), 28, 1.1)
	elseif k == "sun" then
		-- the last style in the game: a pillar of sunlight, a ring of spikes, a shockwave and a crescent sweep at once
		Vfx.pillar(Vector3.new(at.Position.X, feet.Y, at.Position.Z), c1, c2, 20 * s, 2.4)
		Vfx.spikes(Vector3.new(at.Position.X, feet.Y, at.Position.Z), c1, c2, 10, 3.2 * s)
		Vfx.ring(CFrame.new(feet), c1, 2, 16 * s, 0.45, 0.35)
		Vfx.crescent(hrp.CFrame * CFrame.new(0, 0.8, -1.6), 4.5 * s, math.rad(200), 1.7, c2, c1, 0.4, 16)
		Vfx.burst(at.Position, c2, c1, math.floor(26 * s), 34, 1.3)
	elseif k == "twin" then
		Vfx.ring(CFrame.new(feet), c1, 2, 12 * s, 0.35, 0.2)
		Vfx.ring(CFrame.new(feet + Vector3.new(0, 0.1, 0)), c2, 1, 7 * s, 0.3, 0.2)
	else
		for i = 1, 3 do
			task.delay(i * 0.05, function()
				Vfx.ring(CFrame.new(feet + Vector3.new(0, i * 1.6, 0)), i % 2 == 0 and c1 or c2, 2, 6 * s, 0.3, 0.15)
			end)
		end
	end
end

function Vfx.strike(player: Player, kind: string, anim: string, moveName: string, combo: number, flow: boolean)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not char or not hrp then
		return
	end
	local isLocal = player == localPlayer
	local swordId, styleId = player:GetAttribute("sword"), player:GetAttribute("style")
	local sw = swordId and Util.byId(Config.swords, swordId)
	local st = styleId and Util.byId(Config.styles, styleId)
	local clip = Anims[anim]
	if clip then
		-- Swift blades swing quicker, Heavy ones slower (Config.FIGHT)
		local pace = kind == "blade" and Config.FIGHT[(sw and sw.fight) or "balanced"].speed or 1
		play(char, clip, (1 + math.min(combo, 40) * 0.006) * pace)
	end
	local def = kind == "blade" and sw or st
	local el = Config.elements[(def and def.element) or "spirit"]
	if kind ~= "blade" and st and st.c1 then
		el = { c1 = st.c1, c2 = st.c2 }
	end
	styleGlow(char, kind ~= "blade" and st or nil)
	local cf = hrp.CFrame
	local front = cf * CFrame.new(0, 0, -5.5)
	local heavy = combo > 0 and combo % 10 == 0

	Gear.sheath(char, kind ~= "blade")
	if kind == "blade" then
		Gear.swingTrail(char, true)
		task.delay(0.35, function()
			Gear.swingTrail(char, false)
		end)
		local roll = BLADE_ROLL[anim]
		if roll then
			local tier = sw and sw.tier or 1
			task.delay(0.1, function()
				if hrp.Parent then
					local plane = hrp.CFrame * CFrame.new(0, 0.6, 0.5) * CFrame.Angles(0, 0, roll)
					Vfx.crescent(plane, 4.6 + tier * 0.3, math.rad(150), 1.3 + tier * 0.22, el.c1, C(255, 255, 255):Lerp(el.c2, 0.35), 0.24)
					-- sparks where the edge lands
					Vfx.impact(hrp.CFrame * CFrame.new(0, 0.9, -4.6), el.c1, C(255, 255, 255), 0.5 + tier * 0.04)
					if heavy then
						Vfx.crescent(plane * CFrame.Angles(0, 0, math.rad(70)), 5.4 + tier * 0.3, math.rad(165), 1.6 + tier * 0.22, el.c2, C(255, 255, 255), 0.3)
						-- a blade wave that flies on ahead
						Vfx.crescent(hrp.CFrame * CFrame.new(0, 0.6, -2), 4, math.rad(110), 2.2 + tier * 0.2, el.c1, C(255, 255, 255), 0.5, 20)
					end
				end
			end)
		end
		Vfx.sound("rbxasset://sounds/swordslash.wav", 0.35, 0.9 + rng:NextNumber() * 0.3, hrp)
	else
		-- fist/kick: element shockwave at the point of impact
		local at = cf * CFrame.new(0, anim == "kick" and 0.5 or 0.8, -4.2)
		task.delay(0.1, function()
			Vfx.impact(at, el.c1, C(255, 255, 255):Lerp(el.c2, 0.4), (heavy and 1.5 or 1) * (0.85 + (st and st.tier or 1) * 0.12))
			if st and st.fx and hrp.Parent then
				styleFx(st, at, hrp, heavy)
			end
			if heavy then
				local ground = (at * CFrame.new(0, 0, -1.2)).Position - Vector3.new(0, 3.4, 0)
				Vfx.pillar(ground, el.c1, C(255, 255, 255), 22, 2.2)
				Vfx.spikes(ground, el.c1, el.c2, 9, 3.4)
			end
		end)
		Vfx.sound("rbxasset://sounds/swordlunge.wav", 0.28, 1.15 + rng:NextNumber() * 0.3, hrp)
		if anim == "slam" then
			task.delay(0.28, function()
				Vfx.ring(CFrame.new(hrp.Position - Vector3.new(0, 2.9, 0)), el.c1, 2, 24, 0.6, 0.3)
				Vfx.ring(CFrame.new(hrp.Position - Vector3.new(0, 2.8, 0)), el.c2, 1, 16, 0.45, 0.3)
				if isLocal then
					Vfx.shake(0.9, 0.3)
				end
			end)
		end
		if anim == "spinkick" then
			task.delay(0.2, function()
				for i = 1, 3 do
					task.delay(i * 0.05, function()
						if hrp.Parent then
							Vfx.ring(CFrame.new(hrp.Position - Vector3.new(0, 1.2, 0)), el.c1, 3, 14, 0.3, 0.12)
						end
					end)
				end
			end)
		end
	end
	task.delay(0.16, function()
		Vfx.burst(front.Position + Vector3.new(0, 1.5, 0), el.c1, el.c2, heavy and 30 or 7, heavy and 34 or 20, heavy and 1.5 or 0.8)
		dummyShake(front.Position)
	end)
	if heavy then
		task.delay(0.16, function()
			Vfx.ring(CFrame.new(hrp.Position - Vector3.new(0, 2.8, 0)), el.c2, 2, 30, 0.55, 0.3)
			if isLocal then
				Vfx.shake(1.2, 0.35)
			end
			Vfx.sound("rbxasset://sounds/unsheath.wav", 0.4, 0.7, hrp)
		end)
	end
	if isLocal then
		Vfx.shake(heavy and 0.8 or 0.18, 0.12)
	end
	Pets.hop(player)
end

-- gain popup + pet chi sparks for the local player
function Vfx.gain(kind: string, amount: number, mult: number?)
	local char = localPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	local col = kind == "blade" and C(255, 214, 80) or C(120, 240, 255)
	Vfx.floatText(hrp, "+" .. Util.fmt(amount), col, mult and mult > 1 and 30 or 24)
	if kind ~= "blade" then
		Pets.chiSpark(localPlayer, col)
	end
end

-- ===== big moments
function Vfx.rankUp(player: Player, rankName: string, rankIndex: number, element)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	local el = element or Config.elements[Config.islands[math.clamp(math.floor((rankIndex + 1) / 2), 1, #Config.islands)].element]
	play(char, Anims.triumph)
	for i = 1, 4 do
		task.delay(i * 0.12, function()
			if hrp.Parent then
				Vfx.ring(CFrame.new(hrp.Position - Vector3.new(0, 2.8, 0)), i % 2 == 0 and el.c1 or el.c2, 3, 26 + i * 6, 0.9, 0.25)
			end
		end)
	end
	-- pillar of light
	local pillar = Instance.new("Part")
	pillar.Anchored, pillar.CanCollide, pillar.CanQuery, pillar.CastShadow = true, false, false, false
	pillar.Shape = Enum.PartType.Cylinder
	pillar.Material = Enum.Material.Neon
	pillar.Color = el.c2
	pillar.Transparency = 0.3
	pillar.Size = Vector3.new(200, 4, 4)
	pillar.CFrame = CFrame.new(hrp.Position + Vector3.new(0, 96, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	pillar.Parent = fx
	tween(pillar, 1.4, { Size = Vector3.new(200, 0.4, 0.4), Transparency = 1 }, Enum.EasingStyle.Quint)
	Debris:AddItem(pillar, 1.5)
	Vfx.burst(hrp.Position, el.c1, el.c2, 80, 40, 1.8)
	Vfx.sound("rbxasset://sounds/unsheath.wav", 0.6, 0.6, hrp)
	if player == localPlayer then
		Vfx.shake(1.0, 0.5)
	end
end

function Vfx.bossSlam(pos: Vector3, el)
	for i = 1, 3 do
		task.delay(i * 0.1, function()
			Vfx.ring(CFrame.new(pos + Vector3.new(0, 0.6, 0)), i % 2 == 0 and el.c1 or el.c2, 4, 64, 0.8, 0.5)
		end)
	end
	Vfx.shake(1.3, 0.4)
end

-- throwing star: a spinning star flies out ahead of the player and bursts
function Vfx.star(player: Player, index: number)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local def = Config.stars[index]
	if not hrp or not def then
		return
	end
	if Anims.jab then
		play(char, Anims.jab, 1.2)
	end
	local star = Instance.new("Part")
	star.Anchored, star.CanCollide, star.CanQuery, star.CanTouch, star.CastShadow = true, false, false, false, false
	star.Size = Vector3.new(2.2, 0.3, 2.2)
	star.Color = def.col
	star.Material = Enum.Material.Neon
	local second = star:Clone()
	local from = hrp.CFrame * CFrame.new(0.8, 0.6, -2)
	local dir = hrp.CFrame.LookVector
	star.Parent, second.Parent = fx, fx
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local u = (os.clock() - t0) / 0.45
		local pos = from.Position + dir * (u * 42)
		star.CFrame = CFrame.new(pos) * CFrame.Angles(0, u * 28, 0)
		second.CFrame = star.CFrame * CFrame.Angles(0, math.pi / 4, 0)
		if u >= 1 then
			conn:Disconnect()
			star:Destroy()
			second:Destroy()
			Vfx.burst(pos, def.col, C(255, 255, 255), 16, 24, 1.2)
			Vfx.ring(CFrame.new(pos) * CFrame.Angles(math.pi / 2, 0, 0), def.col, 1, 9, 0.3, 0.15)
			dummyShake(pos)
		end
	end)
	Vfx.sound("rbxasset://sounds/swordlunge.wav", 0.3, 1.6, hrp)
end

-- selling: a fountain of coins around the player
function Vfx.sell(player: Player)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	Vfx.burst(hrp.Position + Vector3.new(0, 1, 0), C(255, 214, 60), C(255, 250, 200), 40, 30, 1.5)
	Vfx.ring(CFrame.new(hrp.Position - Vector3.new(0, 2.8, 0)), C(255, 214, 60), 2, 22, 0.5, 0.3)
	for i = 1, 10 do
		local coin = Instance.new("Part")
		coin.Anchored, coin.CanCollide, coin.CanQuery, coin.CanTouch, coin.CastShadow = true, false, false, false, false
		coin.Shape = Enum.PartType.Cylinder
		coin.Size = Vector3.new(0.25, 1.3, 1.3)
		coin.Color = C(255, 205, 50)
		coin.Material = Enum.Material.Neon
		local a = i / 10 * math.pi * 2
		local start = hrp.Position + Vector3.new(math.cos(a) * 2, 0, math.sin(a) * 2)
		coin.CFrame = CFrame.new(start) * CFrame.Angles(0, a, 0)
		coin.Parent = fx
		tween(coin, 0.5, { CFrame = CFrame.new(start + Vector3.new(math.cos(a) * 3, 7, math.sin(a) * 3)) * CFrame.Angles(0, a + 6, 0), Transparency = 0.2 }, Enum.EasingStyle.Quad)
		task.delay(0.5, function()
			tween(coin, 0.3, { CFrame = CFrame.new(hrp.Position + Vector3.new(0, 2, 0)), Size = Vector3.new(0.1, 0.3, 0.3) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		Debris:AddItem(coin, 0.85)
	end
	Vfx.sound("rbxasset://sounds/electronicpingshort.wav", 0.4, 1.4, hrp)
end

-- hatch / reveal sparkle
function Vfx.revealBurst(pos: Vector3, color: Color3)
	Vfx.burst(pos, color, C(255, 255, 255), 50, 30, 1.6)
	Vfx.ring(CFrame.new(pos), color, 2, 20, 0.6, 0.2)
end

return Vfx
