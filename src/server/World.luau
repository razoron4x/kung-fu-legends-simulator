-- Builds the sky world from code in a bright low-poly style: seven floating islands, each with its own
-- theme (ground, trees, props, ambient particles), a training ring, shop huts with walk-up pads, a hatchery,
-- portal arches to the next island, landmark props and a cloud sea. Everything is anchored; decor has no
-- collisions or queries so it costs almost nothing.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)

local World = {}
local rng = Random.new(7)
local C = Color3.fromRGB
local SMOOTH = Enum.Material.SmoothPlastic
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"

local function P(props, parent)
	local p = Instance.new(props.Class or "Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanQuery = false
	p.CanCollide = false
	p.CastShadow = false
	p.Material = SMOOTH
	for k, v in props do
		if k ~= "Class" then
			p[k] = v
		end
	end
	-- anything solid-looking is solid: chunky, opaque, non-ball parts collide unless the caller said otherwise
	if props.CanCollide == nil and p.Transparency < 0.5 and props.Shape ~= Enum.PartType.Ball then
		local s = p.Size
		if math.min(s.X, s.Y, s.Z) >= 0.9 and s.X * s.Y * s.Z >= 12 then
			p.CanCollide = true
		end
	end
	p.Parent = parent
	return p
end

local function disc(parent, pos, diameter, thick, color, extra)
	local props = { Shape = Enum.PartType.Cylinder, Size = Vector3.new(thick, diameter, diameter), CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2), Color = color }
	for k, v in extra or {} do
		props[k] = v
	end
	return P(props, parent)
end

-- square pyramid from four corner wedges (the low-poly roof / pine tier)
local function pyramid(parent, base: CFrame, width: number, height: number, color: Color3, extra)
	for i = 0, 3 do
		local props = {
			Class = "CornerWedgePart", Size = Vector3.new(width / 2, height, width / 2), Color = color,
			CFrame = base * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(width / 4, height / 2, width / 4) * CFrame.Angles(0, math.pi / 2, 0),
		}
		for k, v in extra or {} do
			props[k] = v
		end
		P(props, parent)
	end
end

local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Texture = SPARK
	e.LightEmission = 1
	for k, v in props do
		e[k] = v
	end
	e.Parent = parent
	return e
end

local function sign(parent, pos: Vector3, text: string, sub: string?, color: Color3?, width: number?, maxDist: number?)
	local bp = P({ Size = Vector3.one, Position = pos, Transparency = 1 }, parent)
	local bb = Instance.new("BillboardGui")
	local studs = (width or 300) / 11
	bb.Size = UDim2.new(studs, 0, studs * (sub and 0.32 or 0.2), 0)
	bb.MaxDistance = (maxDist or 170) * 1.6
	bb.Parent = bp
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, sub and 0.6 or 1)
	t.Font = Enum.Font.FredokaOne
	t.Text = text
	t.TextScaled = true
	t.TextColor3 = C(255, 255, 255)
	t.Parent = bb
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = C(22, 28, 60)
	s.Parent = t
	if sub then
		local t2 = t:Clone()
		t2.Position = UDim2.fromScale(0, 0.6)
		t2.Size = UDim2.fromScale(1, 0.4)
		t2.Text = sub
		t2.TextColor3 = color or C(255, 230, 90)
		t2.Parent = bb
	end
	return bp
end

-- ===== lighting: bright midday, saturated, light haze
function World.lighting()
	Lighting.ClockTime = 13.2
	Lighting.GeographicLatitude = 28
	Lighting.Brightness = 1.7
	Lighting.ExposureCompensation = -0.25
	Lighting.Ambient = C(150, 158, 178)
	Lighting.OutdoorAmbient = C(170, 178, 196)
	Lighting.ColorShift_Top = C(255, 244, 224)
	Lighting.EnvironmentDiffuseScale = 0.8
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.25
	for _, c in Lighting:GetChildren() do
		if c:IsA("Atmosphere") or c:IsA("PostEffect") then
			c:Destroy()
		end
	end
	local a = Instance.new("Atmosphere")
	a.Density = 0.2
	a.Offset = 0.1
	a.Color = C(205, 228, 255)
	a.Decay = C(120, 170, 235)
	a.Glare = 0
	a.Haze = 0.6
	a.Parent = Lighting
	local b = Instance.new("BloomEffect")
	b.Intensity = 0.3
	b.Size = 20
	b.Threshold = 1.7
	b.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Saturation = 0.14
	cc.Contrast = 0.06
	cc.Parent = Lighting
end

-- ===== props
local function pine(parent, pos, leaf, snow)
	local s = rng:NextNumber(1.5, 2.4)
	local h = rng:NextNumber(5, 8) * s
	P({ Size = Vector3.new(1.8 * s, h, 1.8 * s), Position = pos + Vector3.new(0, h / 2, 0), Color = C(126, 84, 56), CanCollide = true }, parent)
	local w = rng:NextNumber(9, 12) * s
	for i = 0, 2 do
		local tw = w * (1 - i * 0.24)
		pyramid(parent, CFrame.new(pos + Vector3.new(0, h - 1 + i * 4.2 * s, 0)) * CFrame.Angles(0, i * 0.5, 0), tw, 6.5 * s, (snow and i == 2) and C(245, 250, 255) or leaf:Lerp(C(255, 255, 255), i * 0.06))
	end
end

local function blossom(parent, pos, leaf, leaf2, s)
	s = s or rng:NextNumber(1.3, 2)
	local h = rng:NextNumber(9, 13) * s
	P({ Size = Vector3.new(2 * s, h, 2 * s), CFrame = CFrame.new(pos + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Color = C(110, 74, 60), CanCollide = true }, parent)
	for i = 1, 3 do
		local a = i * 2.1 + rng:NextNumber(0, 1)
		P({ Size = Vector3.new(1 * s, 6 * s, 1 * s), CFrame = CFrame.new(pos + Vector3.new(0, h * 0.8, 0)) * CFrame.Angles(0, a, 0.8) * CFrame.new(0, 3 * s, 0), Color = C(110, 74, 60) }, parent)
	end
	local first
	for i = 1, 6 do
		local d = rng:NextNumber(7, 10) * s
		local b = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(d, d * 0.8, d), Position = pos + Vector3.new(rng:NextNumber(-4, 4) * s, h + rng:NextNumber(0, 4) * s, rng:NextNumber(-4, 4) * s), Color = leaf:Lerp(leaf2, rng:NextNumber()) }, parent)
		first = first or b
	end
	emitter(first, { Color = ColorSequence.new(leaf2), LightEmission = 0.2, Rate = 2.5, Lifetime = NumberRange.new(5, 7), Speed = NumberRange.new(1, 2), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(1, -2.2, 0.6), Size = NumberSequence.new(0.5), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90) })
end

local function crystal(parent, pos, color, scale)
	for i = 1, 3 do
		local h = rng:NextNumber(5, 11) * scale
		local w = rng:NextNumber(1.6, 2.8) * scale
		local cf = CFrame.new(pos + Vector3.new(rng:NextNumber(-2, 2), 0, rng:NextNumber(-2, 2))) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 3), rng:NextNumber(-0.3, 0.3))
		P({ Size = Vector3.new(w, h, w), CFrame = cf * CFrame.new(0, h / 2, 0), Color = color, Material = Enum.Material.Neon, Transparency = 0.15 }, parent)
		pyramid(parent, cf * CFrame.new(0, h, 0), w, w * 1.3, color, { Material = Enum.Material.Neon, Transparency = 0.15 })
	end
end

local function bamboo(parent, pos)
	for i = 1, 4 do
		local h = rng:NextNumber(18, 30)
		local o = Vector3.new(rng:NextNumber(-2.5, 2.5), 0, rng:NextNumber(-2.5, 2.5))
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 1.1, 1.1), CFrame = CFrame.new(pos + o + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = C(120, 210, 90) }, parent)
		P({ Shape = Enum.PartType.Ball, Size = Vector3.new(5, 3, 5), Position = pos + o + Vector3.new(0, h, 0), Color = C(70, 190, 100) }, parent)
	end
end

local function mushroom(parent, pos, color)
	local h = rng:NextNumber(4, 9)
	P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 1.6, 1.6), CFrame = CFrame.new(pos + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = C(240, 235, 255) }, parent)
	P({ Shape = Enum.PartType.Ball, Size = Vector3.new(h * 1.2, h * 0.5, h * 1.2), Position = pos + Vector3.new(0, h, 0), Color = color, Material = Enum.Material.Neon, Transparency = 0.1 }, parent)
end

local function rock(parent, pos, color, s)
	P({ Size = Vector3.new(rng:NextNumber(3, 6), rng:NextNumber(2, 5), rng:NextNumber(3, 6)) * s, CFrame = CFrame.new(pos + Vector3.new(0, 1, 0)) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 3), rng:NextNumber(-0.4, 0.4)), Color = color, CanCollide = true }, parent)
end

local function lantern(parent, pos, color)
	local dark = C(70, 50, 60)
	P({ Size = Vector3.new(1.6, 1, 1.6), Position = pos + Vector3.new(0, 0.5, 0), Color = dark }, parent)
	P({ Size = Vector3.new(0.9, 16, 0.9), Position = pos + Vector3.new(0, 8, 0), Color = dark, CanCollide = true }, parent)
	P({ Size = Vector3.new(5.4, 0.6, 0.9), Position = pos + Vector3.new(1.4, 15.6, 0), Color = dark }, parent)
	P({ Size = Vector3.new(0.2, 1.6, 0.2), Position = pos + Vector3.new(3.4, 14.6, 0), Color = dark }, parent)
	local glow = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(3, 3.6, 3), Position = pos + Vector3.new(3.4, 12.2, 0), Color = color, Material = Enum.Material.Neon }, parent)
	P({ Size = Vector3.new(2, 0.5, 2), Position = pos + Vector3.new(3.4, 14, 0), Color = dark }, parent)
	P({ Size = Vector3.new(1.6, 0.4, 1.6), Position = pos + Vector3.new(3.4, 10.3, 0), Color = dark }, parent)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, 22, 0.9, false
	l.Parent = glow
end

local function torii(parent, cf, color, width)
	local function piece(size, off, col)
		P({ Size = size, CFrame = cf * CFrame.new(off), Color = col or color }, parent)
	end
	piece(Vector3.new(2.2, 20, 2.2), Vector3.new(-width / 2, 10, 0))
	piece(Vector3.new(2.2, 20, 2.2), Vector3.new(width / 2, 10, 0))
	piece(Vector3.new(width + 10, 2.2, 3), Vector3.new(0, 20.5, 0), C(40, 40, 60))
	piece(Vector3.new(width + 7, 1.6, 2.4), Vector3.new(0, 19, 0))
	piece(Vector3.new(width + 3, 1.4, 1.8), Vector3.new(0, 15.5, 0))
end

-- giant pagoda: stone platform, stacked cream tiers with red pillars, flared roofs with corner lanterns, a
-- glowing doorway, sign and a walk-up pad that opens a shop
local CREAM, WOOD, STONE = C(255, 244, 222), C(92, 58, 52), C(156, 156, 172)
local function pagoda(parent, cf: CFrame, roof: Color3, title: string, sub: string, open: string?, tiers: number, s: number)
	local w, h = 30 * s, 13 * s
	local trim = roof:Lerp(C(0, 0, 0), 0.3)
	P({ Size = Vector3.new(w + 12 * s, 2, w + 12 * s), CFrame = cf * CFrame.new(0, 1, 0), Color = STONE, CanCollide = true }, parent)
	P({ Size = Vector3.new(14 * s, 1, 6 * s), CFrame = cf * CFrame.new(0, 0.5, -(w / 2 + 8 * s)), Color = STONE, CanCollide = true }, parent)
	local y = 2
	for t = 1, tiers do
		local tw = w * (1 - (t - 1) * math.min(0.26, 0.8 / tiers))
		local th = t == 1 and h or h * 0.8
		P({ Size = Vector3.new(tw, th, tw), CFrame = cf * CFrame.new(0, y + th / 2, 0), Color = CREAM, CanCollide = t == 1 }, parent)
		P({ Size = Vector3.new(tw + 2 * s, 1.4 * s, tw + 2 * s), CFrame = cf * CFrame.new(0, y + th - 0.7 * s, 0), Color = WOOD }, parent)
		if t > 1 then
			P({ Size = Vector3.new(tw + 0.5, th * 0.36, tw * 0.62), CFrame = cf * CFrame.new(0, y + th * 0.46, 0), Color = C(255, 232, 150), Material = Enum.Material.Neon }, parent)
			P({ Size = Vector3.new(tw * 0.62, th * 0.36, tw + 0.5), CFrame = cf * CFrame.new(0, y + th * 0.46, 0), Color = C(255, 232, 150), Material = Enum.Material.Neon }, parent)
		end
		local rw = tw + 12 * s
		P({ Size = Vector3.new(rw + 2 * s, s, rw + 2 * s), CFrame = cf * CFrame.new(0, y + th + 0.5 * s, 0), Color = trim }, parent)
		pyramid(parent, cf * CFrame.new(0, y + th + s, 0), rw, (t == tiers and 12 or 7.5) * s, roof)
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				P({ Size = Vector3.new(1.8 * s, th, 1.8 * s), CFrame = cf * CFrame.new(sx * tw / 2, y + th / 2, sz * tw / 2), Color = C(214, 60, 64) }, parent)
				P({ Size = Vector3.new(3.4 * s, 1.8 * s, 3.4 * s), CFrame = cf * CFrame.new(sx * (rw / 2 + s * 0.4), y + th + 1.7 * s, sz * (rw / 2 + s * 0.4)) * CFrame.Angles(0, math.pi / 4, 0), Color = roof:Lerp(C(255, 255, 255), 0.3) }, parent)
				P({ Size = Vector3.new(0.3, 2.2 * s, 0.3), CFrame = cf * CFrame.new(sx * rw / 2, y + th - 0.4 * s, sz * rw / 2), Color = WOOD }, parent)
				P({ Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2.6, 2) * s, CFrame = cf * CFrame.new(sx * rw / 2, y + th - 2.4 * s, sz * rw / 2), Color = C(255, 180, 80), Material = Enum.Material.Neon }, parent)
			end
		end
		y += th
	end
	local top = y + 12.6 * s
	P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(8 * s, 1.2 * s, 1.2 * s), CFrame = cf * CFrame.new(0, top + 3 * s, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = C(255, 205, 80) }, parent)
	for i = 0, 2 do
		P({ Shape = Enum.PartType.Ball, Size = Vector3.one * (3 - i * 0.6) * s, CFrame = cf * CFrame.new(0, top + (1 + i * 2.6) * s, 0), Color = C(255, 214, 90), Material = i == 2 and Enum.Material.Neon or SMOOTH }, parent)
	end
	-- front (-Z): glowing doorway, cloth banner in the roof colour, round lattice windows
	local fz = -w / 2 - 0.2
	P({ Size = Vector3.new(10 * s, 10.4 * s, 0.8), CFrame = cf * CFrame.new(0, 2 + 5.2 * s, fz), Color = WOOD }, parent)
	P({ Size = Vector3.new(8 * s, 9 * s, 1), CFrame = cf * CFrame.new(0, 2 + 4.5 * s, fz), Color = C(255, 220, 130), Material = Enum.Material.Neon }, parent)
	for i = -1, 1 do
		P({ Size = Vector3.new(2.5 * s, 3.2 * s, 0.5), CFrame = cf * CFrame.new(i * 2.7 * s, 2 + 8 * s, fz - 0.6), Color = i == 0 and roof:Lerp(C(255, 255, 255), 0.25) or roof }, parent)
	end
	for _, x in { -10 * s, 10 * s } do
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 6 * s, 6 * s), CFrame = cf * CFrame.new(x, 2 + 6.5 * s, fz) * CFrame.Angles(0, math.pi / 2, 0), Color = roof }, parent)
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 4.6 * s, 4.6 * s), CFrame = cf * CFrame.new(x, 2 + 6.5 * s, fz) * CFrame.Angles(0, math.pi / 2, 0), Color = C(255, 236, 150), Material = Enum.Material.Neon }, parent)
		P({ Size = Vector3.new(4.6 * s, 0.5, 1.2), CFrame = cf * CFrame.new(x, 2 + 6.5 * s, fz), Color = roof }, parent)
		P({ Size = Vector3.new(0.5, 4.6 * s, 1.2), CFrame = cf * CFrame.new(x, 2 + 6.5 * s, fz), Color = roof }, parent)
	end
	if title ~= "" then
		sign(parent, (cf * CFrame.new(0, h + 9 * s, -(w / 2 + 9 * s))).Position, title, sub, roof:Lerp(C(255, 255, 255), 0.4), 330, 170)
	end
	-- wide stone steps up to the door
	for i = 0, 2 do
		P({ Size = Vector3.new((16 - i * 2) * s, 0.7, 3 * s), CFrame = cf * CFrame.new(0, 0.35 + i * 0.6, -(w / 2 + (10 - i * 2.2) * s)), Color = STONE:Lerp(C(255, 255, 255), i * 0.08), CanCollide = true }, parent)
	end
	if not open then
		return
	end
	local padPos = (cf * CFrame.new(0, 0.35, -(w / 2 + 17 * s))).Position
	local pad = disc(parent, padPos, 13, 0.5, roof, { Material = Enum.Material.Neon, Transparency = 0.2, Name = "Pad" })
	disc(parent, padPos + Vector3.new(0, 0.05, 0), 10.5, 0.5, C(255, 255, 255), { Transparency = 0.3 })
	pad:SetAttribute("Open", open)
	pad:AddTag("Pad")
	emitter(pad, { Color = ColorSequence.new(roof, C(255, 255, 255)), Rate = 10, Lifetime = NumberRange.new(1, 1.6), Speed = NumberRange.new(3, 5), EmissionDirection = Enum.NormalId.Right, Size = NumberSequence.new(0.8, 0), SpreadAngle = Vector2.new(10, 10), Shape = Enum.ParticleEmitterShape.Cylinder })
end

-- low-poly mountain: a main peak with a cap, green foothill and two or three shoulders
local function mountain(parent, pos: Vector3, w: number, h: number, rockCol: Color3, capCol: Color3, hillCol: Color3)
	local function peak(p, pw, ph, col)
		local cf = CFrame.new(p) * CFrame.Angles(0, rng:NextNumber(0, 1.5), 0)
		pyramid(parent, cf, pw, ph, col, { CanCollide = true })
		pyramid(parent, cf * CFrame.new(0, ph * 0.66, 0), pw * 0.36, ph * 0.35, capCol)
	end
	pyramid(parent, CFrame.new(pos) * CFrame.Angles(0, 0.6, 0), w * 1.35, h * 0.3, hillCol, { CanCollide = true })
	pyramid(parent, CFrame.new(pos) * CFrame.Angles(0, 1.4, 0), w * 1.15, h * 0.48, hillCol:Lerp(rockCol, 0.5), { CanCollide = true })
	peak(pos, w, h, rockCol)
	-- a lighter face and a darker face give the peak some shape
	pyramid(parent, CFrame.new(pos + Vector3.new(w * 0.05, 0, w * 0.05)) * CFrame.Angles(0, 0.3, 0), w * 0.8, h * 0.9, rockCol:Lerp(C(255, 255, 255), 0.14))
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local far = i % 2 == 0 and 0.46 or 0.3
		peak(pos + Vector3.new(math.cos(a) * w * far, 0, math.sin(a) * w * far), w * rng:NextNumber(0.34, 0.6), h * rng:NextNumber(0.3, 0.66), rockCol:Lerp(C(0, 0, 0), 0.05 * i))
	end
	-- boulders and little pines around the foot
	for i = 1, 9 do
		local a = i / 9 * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local p = pos + Vector3.new(math.cos(a) * w * 0.66, 0, math.sin(a) * w * 0.66)
		if i % 3 == 0 then
			local th = rng:NextNumber(7, 11)
			P({ Size = Vector3.new(1, th * 0.4, 1), Position = p + Vector3.new(0, th * 0.2, 0), Color = C(110, 76, 60) }, parent)
			pyramid(parent, CFrame.new(p + Vector3.new(0, th * 0.3, 0)), th * 0.7, th * 0.5, hillCol:Lerp(C(30, 120, 70), 0.5))
			pyramid(parent, CFrame.new(p + Vector3.new(0, th * 0.6, 0)), th * 0.5, th * 0.45, hillCol:Lerp(C(40, 140, 80), 0.5))
		else
			local s = rng:NextNumber(3, 6)
			P({ Size = Vector3.new(s, s * 0.7, s * 0.9), CFrame = CFrame.new(p + Vector3.new(0, s * 0.25, 0)) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 3), rng:NextNumber(-0.3, 0.3)), Color = rockCol:Lerp(C(0, 0, 0), rng:NextNumber(0, 0.2)), CanCollide = true }, parent)
		end
	end
end

-- stone lantern (toro)
local function stoneLamp(parent, pos: Vector3, glow: Color3)
	P({ Size = Vector3.new(4, 1, 4), Position = pos + Vector3.new(0, 0.5, 0), Color = STONE }, parent)
	P({ Size = Vector3.new(3, 0.8, 3), Position = pos + Vector3.new(0, 1.4, 0), Color = STONE:Lerp(C(0, 0, 0), 0.12) }, parent)
	P({ Size = Vector3.new(1.5, 9, 1.5), Position = pos + Vector3.new(0, 6.3, 0), Color = STONE, CanCollide = true }, parent)
	P({ Size = Vector3.new(4.2, 0.7, 4.2), Position = pos + Vector3.new(0, 11.1, 0), Color = STONE }, parent)
	local lamp = P({ Size = Vector3.new(2.8, 2.8, 2.8), Position = pos + Vector3.new(0, 12.8, 0), Color = glow, Material = Enum.Material.Neon }, parent)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			P({ Size = Vector3.new(0.5, 2.8, 0.5), Position = pos + Vector3.new(sx * 1.4, 12.8, sz * 1.4), Color = STONE }, parent)
		end
	end
	pyramid(parent, CFrame.new(pos + Vector3.new(0, 14.2, 0)), 6.4, 2.8, STONE:Lerp(C(0, 0, 0), 0.25))
	P({ Shape = Enum.PartType.Ball, Size = Vector3.one * 1.2, Position = pos + Vector3.new(0, 17.2, 0), Color = STONE }, parent)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = glow, 26, 1, false
	l.Parent = lamp
end

local FLOWERS = { C(255, 120, 170), C(255, 222, 90), C(255, 255, 255), C(196, 136, 255), C(255, 150, 90), C(120, 200, 255) }
local function flowers(parent, pos: Vector3)
	local col = FLOWERS[rng:NextInteger(1, #FLOWERS)]
	P({ Shape = Enum.PartType.Ball, Size = Vector3.new(5, 1.4, 5), Position = pos + Vector3.new(0, 0.3, 0), Color = C(60, 170, 70) }, parent)
	for _ = 1, 4 do
		P({ Shape = Enum.PartType.Ball, Size = Vector3.one * rng:NextNumber(0.9, 1.4), Position = pos + Vector3.new(rng:NextNumber(-2, 2), 1.1, rng:NextNumber(-2, 2)), Color = col }, parent)
	end
end

local function pond(parent, pos: Vector3, d: number, from: Vector3?)
	disc(parent, pos + Vector3.new(0, 0.12, 0), d + 5, 0.4, STONE)
	local water = disc(parent, pos + Vector3.new(0, 0.3, 0), d, 0.4, C(70, 180, 255), { Reflectance = 0.15 })
	for _ = 1, 6 do
		local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(0.1, 0.42) * d
		disc(parent, pos + Vector3.new(math.cos(a) * r, 0.55, math.sin(a) * r), rng:NextNumber(2, 3.4), 0.2, C(90, 210, 110))
	end
	if from then
		local mid = (from + pos) / 2
		P({ Size = Vector3.new(7, 0.8, (from - pos).Magnitude), CFrame = CFrame.lookAt(mid, pos), Color = C(150, 220, 255), Material = Enum.Material.Neon, Transparency = 0.25 }, parent)
		emitter(water, { Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(C(255, 255, 255)), Rate = 10, Lifetime = NumberRange.new(1, 1.6), Speed = NumberRange.new(2, 4), Size = NumberSequence.new(3, 6), Transparency = NumberSequence.new(0.5, 1), EmissionDirection = Enum.NormalId.Right, LightEmission = 0.4 })
	end
end

local function eggStand(parent, cf: CFrame, egg)
	P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 6, 6), CFrame = cf * CFrame.new(0, 1.5, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = C(250, 250, 255) }, parent)
	local e = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(4.2, 5.4, 4.2), CFrame = cf * CFrame.new(0, 5.6, 0), Color = egg.color }, parent)
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2
		P({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.9, CFrame = cf * CFrame.new(math.cos(a) * 1.9, 5.6 + math.sin(i * 2) * 1.4, math.sin(a) * 1.9), Color = egg.color:Lerp(C(255, 255, 255), 0.6), Material = Enum.Material.Neon }, parent)
	end
	emitter(e, { Color = ColorSequence.new(egg.color, C(255, 255, 255)), Rate = 6, Lifetime = NumberRange.new(1, 1.6), Speed = NumberRange.new(1, 2), Size = NumberSequence.new(0.7, 0), SpreadAngle = Vector2.new(180, 180) })
	sign(parent, (cf * CFrame.new(0, 11, 0)).Position, egg.name, ("%s %s"):format(Util.fmt(egg.price), egg.currency == "coins" and "Coins" or egg.currency == "gems" and "Gems" or "Chi"), C(255, 230, 90), 220, 90)
end

-- ===== themes: ground colour, trees, extra props, ambient particle look
local THEMES = {
	[1] = { ground = C(104, 172, 84), path = C(176, 170, 162), flowers = true, tree2 = C(60, 150, 90), tree = "blossom", leaf = C(255, 150, 190), leaf2 = C(255, 205, 225), rock = C(170, 170, 185) },
	[2] = { ground = C(92, 70, 74), path = C(60, 50, 56), tree = "dead", leaf = C(255, 130, 40), leaf2 = C(255, 200, 60), rock = C(60, 48, 52), lava = true },
	[3] = { ground = C(240, 248, 255), path = C(190, 220, 245), tree = "pine", leaf = C(70, 150, 140), leaf2 = C(245, 250, 255), rock = C(190, 215, 240), snow = true },
	[4] = { ground = C(98, 104, 160), path = C(66, 70, 120), tree = "crystal", leaf = C(200, 140, 255), leaf2 = C(255, 255, 140), rock = C(70, 72, 120) },
	[5] = { ground = C(86, 62, 128), path = C(136, 112, 186), tree = "dead", leaf = C(190, 90, 255), leaf2 = C(255, 90, 200), rock = C(50, 40, 80) },
	[6] = { ground = C(126, 104, 220), path = C(180, 160, 250), flowers = true, tree = "mushroom", leaf = C(255, 120, 220), leaf2 = C(140, 255, 245), rock = C(90, 70, 170) },
	[7] = { ground = C(255, 208, 96), path = C(255, 246, 220), flowers = true, tree = "blossom", leaf = C(255, 244, 200), leaf2 = C(255, 200, 90), rock = C(255, 250, 235) },
}

local function plant(m, pos, th)
	if th.tree == "blossom" then
		blossom(m, pos, th.leaf, th.leaf2)
	elseif th.tree == "pine" then
		pine(m, pos, th.leaf, th.snow)
	elseif th.tree == "crystal" then
		crystal(m, pos, rng:NextNumber() < 0.5 and th.leaf or th.leaf2, 1)
	elseif th.tree == "bamboo" then
		bamboo(m, pos)
	elseif th.tree == "mushroom" then
		mushroom(m, pos, rng:NextNumber() < 0.5 and th.leaf or th.leaf2)
	elseif th.tree == "dead" then
		local h = rng:NextNumber(9, 14)
		P({ Size = Vector3.new(1.6, h, 1.6), CFrame = CFrame.new(pos + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, rng:NextNumber(-0.15, 0.15)), Color = C(50, 36, 40), CanCollide = true }, m)
		for i = 1, 3 do
			P({ Size = Vector3.new(0.8, 5, 0.8), CFrame = CFrame.new(pos + Vector3.new(0, h * (0.5 + i * 0.14), 0)) * CFrame.Angles(0, i * 2.1, 0.9) * CFrame.new(0, 2.5, 0), Color = C(50, 36, 40) }, m)
		end
		local glow = P({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2, Position = pos + Vector3.new(0, h + 1, 0), Color = th.leaf, Material = Enum.Material.Neon }, m)
		emitter(glow, { Texture = "rbxasset://textures/particles/fire_main.dds", Color = ColorSequence.new(th.leaf2, th.leaf), Rate = 8, Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(2, 4), Size = NumberSequence.new(2.2, 0), Acceleration = Vector3.new(0, 4, 0) })
	end
end

-- ===== stations: small landmark builds with a walk-up pad that opens a panel
local function padAt(parent, pos: Vector3, color: Color3, open: string, size: number?)
	local pad = disc(parent, pos + Vector3.new(0, -0.07, 0), size or 11, 0.5, color, { Material = Enum.Material.Neon, Transparency = 0.2, Name = "Pad" })
	disc(parent, pos + Vector3.new(0, -0.04, 0), (size or 11) - 2.5, 0.5, C(255, 255, 255), { Transparency = 0.3 })
	pad:SetAttribute("Open", open)
	pad:AddTag("Pad")
	return pad
end

local function pavilion(parent, cf: CFrame, roof: Color3, w: number)
	P({ Size = Vector3.new(w + 4, 1, w + 4), CFrame = cf * CFrame.new(0, 0.5, 0), Color = STONE, CanCollide = true }, parent)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			P({ Size = Vector3.new(1.2, 10, 1.2), CFrame = cf * CFrame.new(sx * w / 2, 6, sz * w / 2), Color = C(214, 60, 64), CanCollide = true }, parent)
		end
	end
	P({ Size = Vector3.new(w + 6, 0.8, w + 6), CFrame = cf * CFrame.new(0, 11.4, 0), Color = roof:Lerp(C(0, 0, 0), 0.3) }, parent)
	pyramid(parent, cf * CFrame.new(0, 11.8, 0), w + 5, 6, roof)
end

local function blockNpc(parent, cf: CFrame, robe: Color3, hat: Color3)
	P({ Size = Vector3.new(3, 4.4, 2), CFrame = cf * CFrame.new(0, 3.2, 0), Color = robe }, parent)
	P({ Size = Vector3.new(3.2, 0.7, 2.2), CFrame = cf * CFrame.new(0, 3, 0), Color = C(40, 40, 50) }, parent)
	P({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2.6, CFrame = cf * CFrame.new(0, 6.6, 0), Color = C(255, 214, 170) }, parent)
	P({ Size = Vector3.new(0.9, 3.6, 0.9), CFrame = cf * CFrame.new(-2, 3.4, 0), Color = robe }, parent)
	P({ Size = Vector3.new(0.9, 3.6, 0.9), CFrame = cf * CFrame.new(2, 3.4, 0), Color = robe }, parent)
	-- long white beard, moustache, brows and eyes
	P({ Size = Vector3.new(1.3, 2.6, 0.5), CFrame = cf * CFrame.new(0, 5, -1.15), Color = C(250, 250, 250) }, parent)
	P({ Size = Vector3.new(0.8, 1.2, 0.4), CFrame = cf * CFrame.new(0, 3.5, -1.2), Color = C(250, 250, 250) }, parent)
	for _, sx in { -1, 1 } do
		P({ Size = Vector3.new(1, 0.3, 0.3), CFrame = cf * CFrame.new(sx * 0.7, 6.15, -1.25) * CFrame.Angles(0, 0, sx * -0.35), Color = C(250, 250, 250) }, parent)
		P({ Size = Vector3.new(0.8, 0.25, 0.3), CFrame = cf * CFrame.new(sx * 0.6, 7.25, -1.2) * CFrame.Angles(0, 0, sx * 0.3), Color = C(250, 250, 250) }, parent)
		P({ Size = Vector3.new(0.45, 0.2, 0.2), CFrame = cf * CFrame.new(sx * 0.6, 6.9, -1.25), Color = C(30, 30, 40) }, parent)
		-- wide sleeves and sandals
		P({ Size = Vector3.new(1.5, 1.6, 1.5), CFrame = cf * CFrame.new(sx * 2, 2.2, 0), Color = robe:Lerp(C(0, 0, 0), 0.1) }, parent)
		P({ Size = Vector3.new(1.1, 0.5, 1.8), CFrame = cf * CFrame.new(sx * 0.8, 0.75, -0.2), Color = C(110, 76, 60) }, parent)
	end
	-- robe skirt, gold trim and a sash in the hat colour
	P({ Size = Vector3.new(3.6, 1.6, 2.6), CFrame = cf * CFrame.new(0, 1.6, 0), Color = robe }, parent)
	P({ Size = Vector3.new(0.7, 4.4, 0.2), CFrame = cf * CFrame.new(0, 3.2, -1.05), Color = hat }, parent)
	P({ Size = Vector3.new(0.5, 2, 0.3), CFrame = cf * CFrame.new(0.9, 2, -1.15) * CFrame.Angles(0, 0, 0.15), Color = hat }, parent)
	-- wide straw hat with a tip, and a tall staff with a glowing orb
	pyramid(parent, cf * CFrame.new(0, 7.5, 0), 6.6, 2, hat)
	P({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.8, CFrame = cf * CFrame.new(0, 9.6, 0), Color = hat:Lerp(C(255, 255, 255), 0.4) }, parent)
	P({ Size = Vector3.new(0.5, 10.5, 0.5), CFrame = cf * CFrame.new(2.9, 5.6, -0.8), Color = C(110, 76, 60) }, parent)
	local orb = P({ Shape = Enum.PartType.Ball, Size = Vector3.one * 1.7, CFrame = cf * CFrame.new(2.9, 11.6, -0.8), Color = hat:Lerp(C(255, 255, 255), 0.3), Material = Enum.Material.Neon }, parent)
	emitter(orb, { Color = ColorSequence.new(hat, C(255, 255, 255)), Rate = 8, Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(1, 2), Size = NumberSequence.new(0.7, 0), SpreadAngle = Vector2.new(180, 180) })
end

-- a person: a real avatar rig (so it reads as human and breathes with the idle animation) dressed with a
-- straw hat, sash, and for elders a beard, plus a staff. Falls back to the block figure if the rig fails.
local Players = game:GetService("Players")
local function npc(parent, cf: CFrame, robe: Color3, hat: Color3, elder: boolean?)
	task.spawn(function()
		local skin = C(240, 196, 150)
		local ok, rig = pcall(function()
			local desc = Instance.new("HumanoidDescription")
			desc.HeadColor, desc.LeftArmColor, desc.RightArmColor = skin, robe, robe
			desc.TorsoColor = robe
			desc.LeftLegColor, desc.RightLegColor = robe:Lerp(C(0, 0, 0), 0.25), robe:Lerp(C(0, 0, 0), 0.25)
			return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
		end)
		local hum = ok and rig and rig:FindFirstChildOfClass("Humanoid")
		local root = rig and rig:FindFirstChild("HumanoidRootPart")
		local head = rig and rig:FindFirstChild("Head")
		if not hum or not root or not head then
			blockNpc(parent, cf, robe, hat)
			return
		end
		rig.Name = "Villager"
		rig:ScaleTo(1.55)
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		root.Anchored = true
		rig:PivotTo(cf * CFrame.new(0, hum.HipHeight + root.Size.Y / 2 - 0.9, 0))
		for _, hand in { "LeftHand", "RightHand" } do
			local hp = rig:FindFirstChild(hand)
			if hp then
				hp.Color = skin
			end
		end
		rig.Parent = parent
		local function attach(p: BasePart, to: BasePart)
			p.Anchored, p.CanCollide, p.Massless = false, false, true
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = to, p
			w.Parent = p
		end
		local hs = head.Size
		-- straw hat
		for i = 0, 3 do
			local wdg = P({ Class = "CornerWedgePart", Size = Vector3.new(2.5, 1.5, 2.5), Color = hat, CanCollide = false,
				CFrame = head.CFrame * CFrame.new(0, hs.Y / 2 - 0.25, 0) * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(1.25, 0.75, 1.25) * CFrame.Angles(0, math.pi / 2, 0) }, rig)
			attach(wdg, head)
		end
		attach(P({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.6, CFrame = head.CFrame * CFrame.new(0, hs.Y / 2 + 1.35, 0), Color = hat:Lerp(C(255, 255, 255), 0.4) }, rig), head)
		if elder then
			attach(P({ Size = Vector3.new(hs.X * 0.62, 1.5, 0.35), CFrame = head.CFrame * CFrame.new(0, -hs.Y / 2 - 0.35, -hs.Z / 2 + 0.05), Color = C(250, 250, 250), CanCollide = false }, rig), head)
			attach(P({ Size = Vector3.new(hs.X * 0.36, 0.9, 0.3), CFrame = head.CFrame * CFrame.new(0, -hs.Y / 2 - 1.3, -hs.Z / 2 + 0.05), Color = C(250, 250, 250), CanCollide = false }, rig), head)
			for _, sx in { -1, 1 } do
				attach(P({ Size = Vector3.new(0.7, 0.2, 0.2), CFrame = head.CFrame * CFrame.new(sx * 0.42, hs.Y * 0.2, -hs.Z / 2 - 0.05) * CFrame.Angles(0, 0, sx * 0.3), Color = C(250, 250, 250), CanCollide = false }, rig), head)
			end
		end
		local torso = rig:FindFirstChild("LowerTorso")
		if torso then
			attach(P({ Size = Vector3.new(torso.Size.X + 0.3, 0.6, torso.Size.Z + 0.3), CFrame = torso.CFrame * CFrame.new(0, torso.Size.Y / 2, 0), Color = hat, CanCollide = false }, rig), torso)
			attach(P({ Size = Vector3.new(0.5, 1.9, 0.25), CFrame = torso.CFrame * CFrame.new(0.5, -0.5, -torso.Size.Z / 2 - 0.15) * CFrame.Angles(0, 0, 0.12), Color = hat, CanCollide = false }, rig), torso)
			-- robe skirt
			attach(P({ Size = Vector3.new(torso.Size.X + 0.5, 2.6, torso.Size.Z + 0.5), CFrame = torso.CFrame * CFrame.new(0, -1.5, 0), Color = robe, CanCollide = false }, rig), torso)
		end
		-- staff with a glowing orb, standing beside them
		P({ Size = Vector3.new(0.45, 9.5, 0.45), CFrame = cf * CFrame.new(2.7, 4.75, -0.6), Color = C(110, 76, 60) }, parent)
		local orb = P({ Shape = Enum.PartType.Ball, Size = Vector3.one * 1.5, CFrame = cf * CFrame.new(2.7, 10, -0.6), Color = hat:Lerp(C(255, 255, 255), 0.3), Material = Enum.Material.Neon }, parent)
		emitter(orb, { Color = ColorSequence.new(hat, C(255, 255, 255)), Rate = 6, Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(1, 2), Size = NumberSequence.new(0.6, 0), SpreadAngle = Vector2.new(180, 180) })
		-- breathe
		pcall(function()
			local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
			local anim = Instance.new("Animation")
			anim.AnimationId = "rbxassetid://507766388"
			local track = animator:LoadAnimation(anim)
			track.Looped = true
			track:Play()
		end)
	end)
end

-- the waterfall mountain on the home island: a cliff with a cave behind the falls (the hidden training spot),
-- a tall peak behind it, a plunge pool in front. F faces the island centre (-Z).
local secretSpot
local function fallsMountain(m, F: CFrame, hillCol: Color3)
	local rockC, white = C(128, 132, 152), C(250, 252, 255)
	local dark = rockC:Lerp(C(0, 0, 0), 0.18)
	local function blk(size, off, col, rot)
		return P({ Size = size, CFrame = F * CFrame.new(off) * (rot or CFrame.new()), Color = col or rockC, CanCollide = true }, m)
	end
	-- cliff with the cave mouth
	blk(Vector3.new(38, 74, 34), Vector3.new(-35, 37, -25))
	blk(Vector3.new(38, 74, 34), Vector3.new(35, 37, -25))
	blk(Vector3.new(32, 46, 34), Vector3.new(0, 51, -25), dark)
	blk(Vector3.new(32, 28, 4), Vector3.new(0, 14, -9), dark)
	blk(Vector3.new(30, 52, 30), Vector3.new(-66, 26, -18), dark, CFrame.Angles(0, 0.3, 0))
	blk(Vector3.new(30, 46, 30), Vector3.new(66, 23, -18), dark, CFrame.Angles(0, -0.3, 0))
	blk(Vector3.new(26, 30, 26), Vector3.new(-90, 15, -8), rockC, CFrame.Angles(0, 0.5, 0))
	blk(Vector3.new(26, 26, 26), Vector3.new(90, 13, -8), rockC, CFrame.Angles(0, -0.5, 0))
	-- break up the flat faces: jutting boulders in three shades, grassy ledges with bushes, hanging vines
	local crng = Random.new(77)
	local light = rockC:Lerp(C(255, 255, 255), 0.16)
	local moss = C(96, 190, 96)
	for _, sx in { -1, 1 } do
		for i = 1, 11 do
			local w, h = crng:NextNumber(7, 15), crng:NextNumber(6, 16)
			local x, y = sx * crng:NextNumber(19, 52), crng:NextNumber(5, 68)
			blk(Vector3.new(w, h, 5), Vector3.new(x, y, -42.5), ({ rockC, dark, light })[i % 3 + 1], CFrame.Angles(crng:NextNumber(-0.08, 0.08), crng:NextNumber(-0.25, 0.25), crng:NextNumber(-0.12, 0.12)))
		end
		for i, y in { 22, 44, 62 } do
			local x = sx * (30 + i * 5)
			local len = 26 - i * 4
			blk(Vector3.new(len, 2.4, 8), Vector3.new(x, y, -45), light)
			blk(Vector3.new(len - 1, 0.8, 7.4), Vector3.new(x, y + 1.6, -45), moss)
			local bush = P({ Shape = Enum.PartType.Ball, Size = Vector3.one * (4.5 - i * 0.6), CFrame = F * CFrame.new(x + sx * 4, y + 3.6, -45), Color = moss:Lerp(C(0, 0, 0), 0.12) }, m)
			bush.Name = "Bush"
			if i == 1 then
				pine(m, (F * CFrame.new(x - sx * 5, y + 2, -45)).Position, C(70, 160, 90), false)
			end
		end
		-- vines beside the water
		for i = 1, 4 do
			local len = crng:NextNumber(14, 30)
			P({ Size = Vector3.new(0.9, len, 0.5), CFrame = F * CFrame.new(sx * (16.6 + i * 1.5), 74 - len / 2, -42.6 - i * 0.2), Color = moss:Lerp(C(0, 0, 0), i * 0.06), CanCollide = false }, m)
		end
		-- mossy cap along the cliff top
		blk(Vector3.new(38, 1.2, 34.6), Vector3.new(sx * 35, 74.4, -25), moss)
	end
	-- stone arch framing the cave mouth
	blk(Vector3.new(4, 30, 4), Vector3.new(-17, 15, -43.5), light)
	blk(Vector3.new(4, 30, 4), Vector3.new(17, 15, -43.5), light)
	pyramid(m, F * CFrame.new(-35, 75, -25), 38, 42, rockC)
	pyramid(m, F * CFrame.new(35, 75, -25), 38, 34, rockC)
	pyramid(m, F * CFrame.new(-66, 52, -18) * CFrame.Angles(0, 0.3, 0), 30, 26, dark)
	pyramid(m, F * CFrame.new(66, 46, -18) * CFrame.Angles(0, -0.3, 0), 30, 22, dark)
	pyramid(m, F * CFrame.new(-35, 74 + 42 * 0.6, -25), 38 * 0.42, 42 * 0.42, white)
	-- the peak behind, with snow, shoulders and green foothills
	pyramid(m, F * CFrame.new(0, 0, 45), 120, 178, rockC:Lerp(white, 0.06), { CanCollide = true })
	pyramid(m, F * CFrame.new(0, 178 * 0.66, 45), 120 * 0.36, 178 * 0.35, white)
	pyramid(m, F * CFrame.new(-62, 0, 40) * CFrame.Angles(0, 0.4, 0), 82, 112, dark, { CanCollide = true })
	pyramid(m, F * CFrame.new(-62, 112 * 0.66, 40) * CFrame.Angles(0, 0.4, 0), 82 * 0.36, 112 * 0.35, white)
	pyramid(m, F * CFrame.new(66, 0, 38) * CFrame.Angles(0, 0.9, 0), 76, 96, rockC:Lerp(C(0, 0, 0), 0.1), { CanCollide = true })
	pyramid(m, F * CFrame.new(66, 96 * 0.66, 38) * CFrame.Angles(0, 0.9, 0), 76 * 0.36, 96 * 0.35, white)
	pyramid(m, F * CFrame.new(-100, 0, 26) * CFrame.Angles(0, 0.2, 0), 70, 34, hillCol, { CanCollide = true })
	pyramid(m, F * CFrame.new(102, 0, 24) * CFrame.Angles(0, 0.7, 0), 66, 30, hillCol, { CanCollide = true })
	-- the falls: a sheet of water over the cave mouth, white streaks, falling spray and mist
	P({ Size = Vector3.new(30, 76, 1.2), CFrame = F * CFrame.new(0, 38, -43), Color = C(120, 205, 255), Material = Enum.Material.Neon, Transparency = 0.4, CanCollide = false, Name = "Waterfall" }, m)
	for i = -2, 2 do
		P({ Size = Vector3.new(2.2, 76, 0.4), CFrame = F * CFrame.new(i * 5.6 + (i % 2) * 1.2, 38, -43.9), Color = white, Material = Enum.Material.Neon, Transparency = 0.45, CanCollide = false }, m)
	end
	blk(Vector3.new(34, 4, 10), Vector3.new(0, 76, -38), white:Lerp(C(120, 205, 255), 0.4))
	local top = P({ Size = Vector3.new(28, 1, 2), CFrame = F * CFrame.new(0, 74, -44.5), Transparency = 1 }, m)
	emitter(top, { Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(white, C(170, 225, 255)), LightEmission = 0.5, Rate = 30, Lifetime = NumberRange.new(1.8, 2.2), Speed = NumberRange.new(16, 22), EmissionDirection = Enum.NormalId.Bottom, Acceleration = Vector3.new(0, -22, 0), Size = NumberSequence.new(3.5, 6), Transparency = NumberSequence.new(0.55, 1), Shape = Enum.ParticleEmitterShape.Box })
	local foot = P({ Size = Vector3.new(30, 1, 10), CFrame = F * CFrame.new(0, 1, -48), Transparency = 1 }, m)
	emitter(foot, { Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(white), LightEmission = 0.4, Rate = 12, Lifetime = NumberRange.new(1.4, 2.2), Speed = NumberRange.new(2, 5), EmissionDirection = Enum.NormalId.Top, Size = NumberSequence.new(5, 10), Transparency = NumberSequence.new(0.6, 1), Shape = Enum.ParticleEmitterShape.Box })
	-- plunge pool
	local pool = (F * CFrame.new(0, 0, -66)).Position
	disc(m, pool + Vector3.new(0, 0.1, 0), 52, 0.4, STONE)
	disc(m, pool + Vector3.new(0, 0.28, 0), 46, 0.4, C(70, 180, 255), { Reflectance = 0.15 })
	for i = 1, 7 do
		local a, r = i * 0.9, 10 + (i % 3) * 5
		disc(m, pool + Vector3.new(math.cos(a) * r, 0.52, math.sin(a) * r), 2.6 + i % 2, 0.2, C(90, 210, 110))
	end
	for _, sx in { -1, 1 } do
		stoneLamp(m, (F * CFrame.new(sx * 30, 0, -70)).Position, C(150, 230, 255))
		rock(m, (F * CFrame.new(sx * 22, 0, -50)).Position, rockC, 1.6)
	end
	-- inside the cave: the hidden dojo ring
	local cave = (F * CFrame.new(0, 0, -27)).Position
	disc(m, cave + Vector3.new(0, 0.1, 0), 24, 0.4, C(255, 205, 80), { Material = Enum.Material.Neon, Name = "SecretRing" })
	disc(m, cave + Vector3.new(0, 0.14, 0), 20, 0.4, C(70, 60, 90))
	disc(m, cave + Vector3.new(0, 0.18, 0), 8, 0.4, C(255, 230, 140), { Material = Enum.Material.Neon })
	local lamp = P({ Size = Vector3.one, Position = cave + Vector3.new(0, 18, 0), Transparency = 1 }, m)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = C(255, 220, 150), 46, 2, false
	l.Parent = lamp
	emitter(lamp, { Color = ColorSequence.new(C(255, 220, 120), white), Rate = 8, Lifetime = NumberRange.new(2, 3), Speed = NumberRange.new(1, 2), SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new(0.6, 0) })
	for _, sx in { -1, 1 } do
		crystal(m, (F * CFrame.new(sx * 12, 0, -15)).Position, C(120, 230, 255), 0.7)
		crystal(m, (F * CFrame.new(sx * 12, 0, -37)).Position, C(255, 200, 110), 0.5)
	end
	sign(m, cave + Vector3.new(0, 19, 0), "Hidden Dojo", "TRAINING x" .. Config.SECRET_RING, C(255, 230, 90), 150, 14)
	secretSpot = cave
	return pool
end

local stations = {}
-- island teleporter: a glowing gate that opens the travel list
function stations.portal(m, cf)
	disc(m, cf.Position + Vector3.new(0, 0.5, 0), 20, 1, STONE, { CanCollide = true })
	for _, x in { -6.5, 6.5 } do
		P({ Size = Vector3.new(2.4, 16, 2.4), CFrame = cf * CFrame.new(x, 9, 2), Color = C(60, 70, 120), CanCollide = true }, m)
		P({ Shape = Enum.PartType.Ball, Size = Vector3.one * 3, CFrame = cf * CFrame.new(x, 18.4, 2), Color = C(120, 230, 255), Material = Enum.Material.Neon }, m)
	end
	P({ Size = Vector3.new(18, 2.2, 2.8), CFrame = cf * CFrame.new(0, 17.6, 2), Color = C(40, 46, 90) }, m)
	local swirl = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 13, 13), CFrame = cf * CFrame.new(0, 9, 2) * CFrame.Angles(0, math.pi / 2, 0), Color = C(90, 220, 255), Material = Enum.Material.Neon, Transparency = 0.25 }, m)
	P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 8, 8), CFrame = cf * CFrame.new(0, 9, 2) * CFrame.Angles(0, math.pi / 2, 0), Color = C(235, 250, 255), Material = Enum.Material.Neon, Transparency = 0.2 }, m)
	emitter(swirl, { Color = ColorSequence.new(C(90, 220, 255), C(255, 255, 255)), Rate = 14, Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(2, 4), Size = NumberSequence.new(0.9, 0), SpreadAngle = Vector2.new(180, 180) })
	sign(m, cf.Position + Vector3.new(0, 25, 0), "Island Teleporter", "Travel to islands you have found", C(150, 240, 255), 210, 95)
	padAt(m, (cf * CFrame.new(0, 0, -9)).Position, C(90, 220, 255), "travel")
end
function stations.altar(m, cf)
	disc(m, cf.Position + Vector3.new(0, 0.6, 0), 26, 1.2, STONE, { CanCollide = true })
	disc(m, cf.Position + Vector3.new(0, 1.3, 0), 20, 0.4, C(60, 60, 90))
	for i, id in Config.elementOrder do
		local el = Config.elements[id]
		local a = i / 6 * math.pi * 2
		local p = cf.Position + Vector3.new(math.cos(a) * 9.5, 0, math.sin(a) * 9.5)
		P({ Size = Vector3.new(2, 9, 2), Position = p + Vector3.new(0, 5.7, 0), Color = STONE, CanCollide = true }, m)
		local orb = P({ Shape = Enum.PartType.Ball, Size = Vector3.one * 3, Position = p + Vector3.new(0, 12, 0), Color = el.c1, Material = Enum.Material.Neon }, m)
		emitter(orb, { Color = ColorSequence.new(el.c1, el.c2), Rate = 8, Lifetime = NumberRange.new(0.8, 1.3), Speed = NumberRange.new(1, 3), Size = NumberSequence.new(1, 0), SpreadAngle = Vector2.new(180, 180) })
	end
	crystal(m, cf.Position + Vector3.new(0, 1.2, 0), C(255, 255, 255), 1.1)
	sign(m, cf.Position + Vector3.new(0, 22, 0), "Altar of Elements", "Master the six elements", C(160, 255, 220), 190, 95)
	padAt(m, (cf * CFrame.new(0, 0, -19)).Position, C(160, 255, 220), "altar")
end
function stations.wheel(m, cf)
	P({ Size = Vector3.new(2, 14, 2), CFrame = cf * CFrame.new(0, 7, 1.4), Color = WOOD, CanCollide = true }, m)
	P({ Size = Vector3.new(10, 1.4, 6), CFrame = cf * CFrame.new(0, 0.7, 1.4), Color = STONE }, m)
	local wc = cf * CFrame.new(0, 14, 0)
	P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 21, 21), CFrame = wc * CFrame.Angles(0, math.pi / 2, 0), Color = C(255, 205, 80) }, m)
	P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, 18.5, 18.5), CFrame = wc * CFrame.Angles(0, math.pi / 2, 0), Color = C(250, 250, 255) }, m)
	for i, prize in Config.wheel do
		local a = i / #Config.wheel * math.pi * 2
		P({ Shape = Enum.PartType.Ball, Size = Vector3.new(4.4, 4.4, 1.2), CFrame = wc * CFrame.new(math.cos(a) * 6.4, math.sin(a) * 6.4, -0.5), Color = prize.col }, m)
	end
	P({ Shape = Enum.PartType.Ball, Size = Vector3.new(4, 4, 2.4), CFrame = wc * CFrame.new(0, 0, -0.6), Color = C(240, 70, 80), Material = Enum.Material.Neon }, m)
	P({ Size = Vector3.new(1.6, 3, 1.6), CFrame = wc * CFrame.new(0, 11.4, -0.6) * CFrame.Angles(0, 0, math.pi / 4), Color = C(240, 70, 80) }, m)
	sign(m, cf.Position + Vector3.new(0, 29, 0), "Fortune Wheel", "Free spin every day", C(255, 230, 90), 190, 95)
	padAt(m, (cf * CFrame.new(0, 0, -11)).Position, C(255, 205, 80), "wheel")
end
function stations.karma(m, cf)
	disc(m, cf.Position + Vector3.new(0, 0.5, 0), 22, 1, STONE, { CanCollide = true })
	P({ Size = Vector3.new(5, 12, 5), CFrame = cf * CFrame.new(-5.5, 7, 0), Color = C(255, 250, 225), Material = Enum.Material.Neon, Transparency = 0.1 }, m)
	P({ Size = Vector3.new(5, 12, 5), CFrame = cf * CFrame.new(5.5, 7, 0), Color = C(60, 20, 60) }, m)
	pyramid(m, cf * CFrame.new(-5.5, 13, 0), 6.5, 4, C(255, 226, 130))
	pyramid(m, cf * CFrame.new(5.5, 13, 0), 6.5, 4, C(200, 40, 90))
	local orb = P({ Shape = Enum.PartType.Ball, Size = Vector3.one * 3.4, CFrame = cf * CFrame.new(0, 9, 0), Color = C(255, 255, 255), Material = Enum.Material.Neon }, m)
	emitter(orb, { Color = ColorSequence.new(C(255, 250, 200), C(200, 60, 120)), Rate = 12, Lifetime = NumberRange.new(1, 1.6), Speed = NumberRange.new(1, 3), Size = NumberSequence.new(1.2, 0), SpreadAngle = Vector2.new(180, 180) })
	sign(m, cf.Position + Vector3.new(0, 24, 0), "Karma Shrine", "Light or Shadow?", C(255, 200, 230), 190, 95)
	padAt(m, (cf * CFrame.new(0, 0, -16)).Position, C(255, 170, 220), "karma")
end
function stations.master(m, cf)
	pavilion(m, cf, C(255, 190, 60), 12)
	npc(m, cf * CFrame.new(0, 1, 1), C(250, 240, 220), C(255, 190, 60), true)
	P({ Size = Vector3.new(8, 2.6, 2.4), CFrame = cf * CFrame.new(0, 2.3, -3.4), Color = WOOD, CanCollide = true }, m)
	for i = -1, 1 do
		P({ Shape = Enum.PartType.Ball, Size = Vector3.one * 1.5, CFrame = cf * CFrame.new(i * 2.4, 4.3, -3.4), Color = C(190, 110, 255), Material = Enum.Material.Neon }, m)
	end
	sign(m, cf.Position + Vector3.new(0, 24, 0), "The Old Master", "Trades for Gems", C(210, 150, 255), 190, 95)
	padAt(m, (cf * CFrame.new(0, 0, -13)).Position, C(190, 110, 255), "master")
end
function stations.clone(m, cf)
	disc(m, cf.Position + Vector3.new(0, 0.5, 0), 20, 1, STONE, { CanCollide = true })
	for _, x in { -5, 5 } do
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(11, 6, 6), CFrame = cf * CFrame.new(x, 6.5, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = C(120, 255, 190), Material = Enum.Material.Neon, Transparency = 0.55 }, m)
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 7, 7), CFrame = cf * CFrame.new(x, 12.4, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = C(70, 80, 110) }, m)
		P({ Shape = Enum.PartType.Ball, Size = Vector3.new(2.6, 3, 2.6), CFrame = cf * CFrame.new(x, 6, 0), Color = C(255, 255, 255) }, m)
	end
	npc(m, cf * CFrame.new(0, 1, 2), C(90, 200, 160), C(60, 120, 110))
	sign(m, cf.Position + Vector3.new(0, 22, 0), "Cloning Altar", "Copy a pet for Gems", C(150, 255, 210), 190, 95)
	padAt(m, (cf * CFrame.new(0, 0, -14)).Position, C(120, 255, 190), "clone")
end
function stations.duel(m, cf)
	for _, x in { -6, 6 } do
		P({ Size = Vector3.new(1.4, 14, 1.4), CFrame = cf * CFrame.new(x, 7, 0), Color = C(214, 60, 64), CanCollide = true }, m)
	end
	P({ Size = Vector3.new(16, 1.6, 1.8), CFrame = cf * CFrame.new(0, 14, 0), Color = C(40, 40, 60) }, m)
	for _, r in { 0.7, -0.7 } do
		P({ Size = Vector3.new(1, 13, 0.5), CFrame = cf * CFrame.new(0, 8, 0) * CFrame.Angles(0, 0, r), Color = C(220, 230, 245) }, m)
		P({ Size = Vector3.new(3.4, 0.8, 0.8), CFrame = cf * CFrame.new(0, 8, 0) * CFrame.Angles(0, 0, r) * CFrame.new(0, -4.4, 0), Color = C(255, 205, 80) }, m)
	end
	sign(m, cf.Position + Vector3.new(0, 24, 0), "Duel Arena", "Challenge a player", C(255, 150, 150), 190, 95)
	padAt(m, (cf * CFrame.new(0, 0, -10)).Position, C(250, 74, 84), "duel")
end
function stations.boards(m, cf)
	for i = -1, 1 do
		local bcf = cf * CFrame.Angles(0, -i * 0.5, 0) * CFrame.new(i * 15, 0, i ~= 0 and -3 or 0)
		P({ Size = Vector3.new(13, 17, 1), CFrame = bcf * CFrame.new(0, 10.5, 0), Color = C(40, 48, 100), CanCollide = true }, m)
		P({ Size = Vector3.new(14.4, 1.4, 1.6), CFrame = bcf * CFrame.new(0, 19.6, 0), Color = C(255, 205, 80) }, m)
		pyramid(m, bcf * CFrame.new(0, 20.3, 0), 15, 2.6, C(240, 70, 80))
		for _, x in { -6, 6 } do
			P({ Size = Vector3.new(1.2, 4, 1.2), CFrame = bcf * CFrame.new(x, 2, 0), Color = WOOD }, m)
		end
		local face = P({ Size = Vector3.new(12, 16, 0.2), CFrame = bcf * CFrame.new(0, 10.5, -0.6), Color = C(30, 36, 80), Name = "Board" }, m)
		face:SetAttribute("Slot", i + 2)
		face:AddTag("Board")
	end
	padAt(m, (cf * CFrame.new(0, 0, -12)).Position, C(255, 205, 80), "boards")
end
-- King of the Hill: a stepped stone hill; stand on the glowing top for passive Chi
function stations.hill(m, cf)
	for i = 0, 3 do
		disc(m, cf.Position + Vector3.new(0, 1.5 + i * 3, 0), 34 - i * 7, 3, i % 2 == 0 and STONE or C(120, 126, 150), { CanCollide = true })
	end
	local top = disc(m, cf.Position + Vector3.new(0, 12.2, 0), 11, 0.4, C(90, 230, 255), { Material = Enum.Material.Neon, Name = "Hill" })
	emitter(top, { Color = ColorSequence.new(C(90, 230, 255), C(255, 255, 255)), Rate = 20, Lifetime = NumberRange.new(1.5, 2.5), Speed = NumberRange.new(4, 8), EmissionDirection = Enum.NormalId.Right, Size = NumberSequence.new(1.2, 0), Shape = Enum.ParticleEmitterShape.Cylinder })
	sign(m, cf.Position + Vector3.new(0, 26, 0), "King of the Hill", "Stand on top for free Chi", C(150, 240, 255), 190, 95)
end
function stations.petxp(m, cf)
	local ring = disc(m, cf.Position + Vector3.new(0, 0.3, 0), 30, 0.4, C(255, 150, 210), { Material = Enum.Material.Neon, Transparency = 0.2 })
	disc(m, cf.Position + Vector3.new(0, 0.4, 0), 26, 0.4, C(255, 236, 246))
	for i = 0, 3 do
		local a = i / 4 * math.pi + 0.4
		disc(m, cf.Position + Vector3.new(math.cos(a) * 7, 0.6, -math.sin(a) * 7), 4, 0.4, C(255, 150, 210))
	end
	disc(m, cf.Position + Vector3.new(0, 0.6, 3), 9, 0.4, C(255, 150, 210))
	emitter(ring, { Color = ColorSequence.new(C(255, 150, 210), C(255, 255, 255)), Rate = 14, Lifetime = NumberRange.new(1.5, 2.5), Speed = NumberRange.new(3, 6), EmissionDirection = Enum.NormalId.Right, Size = NumberSequence.new(1, 0), Shape = Enum.ParticleEmitterShape.Cylinder })
	sign(m, cf.Position + Vector3.new(0, 16, 0), "Pet Training Ground", "x4 pet XP", C(255, 190, 230), 190, 95)
end

local function chestStand(parent, cf: CFrame, chest)
	local col = chest.col
	P({ Size = Vector3.new(7, 4, 5), CFrame = cf * CFrame.new(0, 2, 0), Color = col:Lerp(C(0, 0, 0), 0.25), CanCollide = true }, parent)
	P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(7, 5, 5), CFrame = cf * CFrame.new(0, 4, 0), Color = col }, parent)
	for _, x in { -2.6, 0, 2.6 } do
		P({ Size = Vector3.new(0.7, 4.2, 5.2), CFrame = cf * CFrame.new(x, 2, 0), Color = C(255, 226, 120) }, parent)
	end
	local lock = P({ Size = Vector3.new(1.4, 1.6, 0.6), CFrame = cf * CFrame.new(0, 3.6, -2.7), Color = C(255, 240, 150), Material = Enum.Material.Neon }, parent)
	emitter(lock, { Color = ColorSequence.new(col, C(255, 255, 255)), Rate = 8, Lifetime = NumberRange.new(1, 1.5), Speed = NumberRange.new(2, 4), Size = NumberSequence.new(0.8, 0), SpreadAngle = Vector2.new(180, 180) })
	local s = sign(parent, (cf * CFrame.new(0, 10, 0)).Position, chest.name, "Step on the pad", C(255, 230, 90), 240, 110)
	s.Name = "ChestSign"
	s:SetAttribute("Chest", chest.id)
	s:AddTag("ChestSign")
	padAt(parent, (cf * CFrame.new(0, 0, -8)).Position, col, "chest:" .. chest.id, 9)
end

local sellSpots, zones = {}, {}

-- ===== island
local function buildIsland(world, def)
	local m = Instance.new("Model")
	m.Name = "Island" .. def.id
	m.Parent = world
	local c = def.pos
	local R = def.r
	local big = def.id == 1
	local th = THEMES[def.id]
	local el = Config.elements[def.element]

	-- ground + rim + rock body
	disc(m, c - Vector3.new(0, 3, 0), R * 2, 6, th.ground, { CanCollide = true })
	disc(m, c - Vector3.new(0, 4.5, 0), R * 2 + 5, 4, th.ground:Lerp(C(0, 0, 0), 0.18))
	for i, lb in def.lobes or {} do
		local lc = c + Vector3.new(math.cos(lb[1]) * lb[2], 0, math.sin(lb[1]) * lb[2])
		disc(m, lc - Vector3.new(0, 3 + i * 0.012, 0), lb[3] * 2, 6, th.ground, { CanCollide = true })
		disc(m, lc - Vector3.new(0, 4.5 + i * 0.012, 0), lb[3] * 2 + 5, 4, th.ground:Lerp(C(0, 0, 0), 0.18))
		disc(m, lc - Vector3.new(0, 11, 0), lb[3] * 1.5, 12, th.rock:Lerp(C(0, 0, 0), 0.22))
		disc(m, lc - Vector3.new(0, 22, 0), lb[3] * 0.95, 12, th.rock:Lerp(C(0, 0, 0), 0.3))
		pyramid(m, CFrame.new(lc - Vector3.new(0, 26, 0)) * CFrame.Angles(math.pi, 0, 0), lb[3] * 0.6, lb[3] * 0.5, th.rock:Lerp(C(0, 0, 0), 0.36))
	end
	local y, d = 9, R * 1.9
	for i = 1, 5 do
		d *= 0.7
		disc(m, c - Vector3.new(0, y, 0), d, 10, th.rock:Lerp(C(0, 0, 0), 0.15 + i * 0.06))
		y += 9
	end
	for _ = 1, 10 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(0.25, 0.8) * R
		local w = rng:NextNumber(8, 16)
		pyramid(m, CFrame.new(c + Vector3.new(math.cos(a) * r, -8, math.sin(a) * r)) * CFrame.Angles(math.pi, 0, 0), w, rng:NextNumber(18, 36), th.rock:Lerp(C(0, 0, 0), 0.3))
	end

	-- plaza: light path disc, the training ring in the centre
	disc(m, c + Vector3.new(0, -0.12, 0), 96, 0.4, th.path)
	disc(m, c + Vector3.new(0, -0.09, 0), 66, 0.4, def.accent, { Material = Enum.Material.Neon, Transparency = 0.15, Name = "TrainRing" })
	disc(m, c + Vector3.new(0, -0.06, 0), 61, 0.4, th.path:Lerp(C(255, 255, 255), 0.12))
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		P({ Size = Vector3.new(1.4, 0.3, 20), CFrame = CFrame.new(c + Vector3.new(math.cos(a) * 18, 0.03, math.sin(a) * 18)) * CFrame.Angles(0, -a + math.pi / 2, 0), Color = def.accent, Material = Enum.Material.Neon, Transparency = 0.2 }, m)
	end
	disc(m, c + Vector3.new(0, -0.02, 0), 14, 0.4, def.accent, { Material = Enum.Material.Neon })
	disc(m, c + Vector3.new(0, 0.01, 0), 10.5, 0.4, th.path:Lerp(C(255, 255, 255), 0.3))
	local glowAnchor = P({ Size = Vector3.new(56, 1, 56), Position = c + Vector3.new(0, 1, 0), Transparency = 1, Name = "RingGlow" }, m)
	emitter(glowAnchor, { Color = ColorSequence.new(el.c1, el.c2), Rate = 17, Lifetime = NumberRange.new(2, 3), Speed = NumberRange.new(2, 4), EmissionDirection = Enum.NormalId.Top, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.7), NumberSequenceKeypoint.new(1, 0) }), Shape = Enum.ParticleEmitterShape.Box })
	sign(m, c + Vector3.new(0, 30, 0), def.name, "TRAINING RING  x" .. tostring(def.ring), def.accent:Lerp(C(255, 255, 255), 0.3), 300, 200)

	-- paths out to the four diagonals
	for i = 0, 3 do
		local a = i * math.pi / 2 + math.pi / 4
		P({ Size = Vector3.new(12, 0.4, R - 50), CFrame = CFrame.new(c + Vector3.new(math.cos(a) * (R + 46) / 2, -0.13, math.sin(a) * (R + 46) / 2)) * CFrame.Angles(0, -a + math.pi / 2, 0), Color = th.path }, m)
	end

	local function at(a, dist)
		return c + Vector3.new(math.cos(a) * dist, 0, math.sin(a) * dist)
	end
	local function facing(a, dist)
		local pos = at(a, dist)
		return CFrame.lookAt(pos, Vector3.new(c.X, pos.Y, c.Z))
	end
	-- which way the sky path to the next island leaves (kept clear of mountains, trees and buildings)
	local nxt = Config.islands[def.id + 1]
	local pa = nxt and math.atan2(nxt.pos.Z - c.Z, nxt.pos.X - c.X) or 0.3
	local function angDist(a, b)
		return math.abs((a - b + math.pi) % (math.pi * 2) - math.pi)
	end
	local blocked = {} -- { pos, radius } footprints that trees and flowers avoid

	-- sell ring on the plaza, next to the training ring
	do
		local sp = at(math.pi / 2 + 0.5, 41)
		disc(m, sp + Vector3.new(0, -0.04, 0), 14, 0.4, C(255, 196, 40), { Name = "SellRing" })
		disc(m, sp + Vector3.new(0, -0.01, 0), 11, 0.4, C(255, 244, 190))
		local coin = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 3.4, 3.4), CFrame = CFrame.new(sp + Vector3.new(0, 7, 0)) * CFrame.Angles(0, 0.6, 0), Color = C(255, 205, 60), Material = Enum.Material.Neon }, m)
		emitter(coin, { Color = ColorSequence.new(C(255, 230, 120)), Rate = 10, Lifetime = NumberRange.new(0.8, 1.2), Speed = NumberRange.new(1, 3), Size = NumberSequence.new(0.9, 0), SpreadAngle = Vector2.new(180, 180) })
		sign(m, sp + Vector3.new(0, 12, 0), "SELL", "Might into Coins", C(255, 230, 90), 150, 120)
		table.insert(sellSpots, sp)
	end

	-- shops
	if def.id == 1 then
		pagoda(m, facing(math.pi * 0.25, 152), C(240, 70, 80), "BLADE FORGE", "Blades, belts, Kung Fu, skills, ranks", "shop", 3, 1.2)
		pagoda(m, facing(math.pi * 0.75, 152), C(50, 150, 255), "KUNG FU DOJO", "Fighting styles", "styles", 3, 1.2)
		pagoda(m, facing(math.pi * 1.25, 152), C(170, 90, 255), "AURA SHRINE", "Glow up", "auras", 3, 1.2)
		pagoda(m, facing(math.pi * 1.75, 152), C(70, 210, 110), "PET HATCHERY", "Eggs, evolving, cloning", "pets", 3, 1.2)
		for i = 0, 3 do
			table.insert(blocked, { at(math.pi * 0.25 + i * math.pi / 2, 152), 34 })
		end
		-- showpiece: the Great Temple on the north bulge, behind a grand gate
		pagoda(m, facing(math.pi * 0.5, 176), C(255, 196, 60), "TEMPLE OF LEGENDS", "Home of the masters", nil, 4, 1.5)
		torii(m, facing(math.pi * 0.5, 122), C(240, 64, 64), 26)
		for _, sgn in { -1, 1 } do
			for _, dist in { 112, 128 } do
				stoneLamp(m, (facing(math.pi * 0.5, dist) * CFrame.new(sgn * 17, 0, 0)).Position, C(255, 214, 120))
			end
		end
		table.insert(blocked, { at(math.pi * 0.5, 176), 46 })
		table.insert(blocked, { at(math.pi * 0.5, 124), 22 })
		-- the waterfall mountain on the west bulge, with the two decorative towers standing either side of it
		local F = facing(math.pi, 235)
		local pool = fallsMountain(m, F, th.ground:Lerp(C(0, 0, 0), 0.22))
		pagoda(m, F * CFrame.new(-100, 0, -62), C(240, 90, 110), "", "", nil, 6, 0.75)
		pagoda(m, F * CFrame.new(100, 0, -62), C(110, 130, 255), "", "", nil, 6, 0.75)
		table.insert(blocked, { F.Position, 100 })
		table.insert(blocked, { (F * CFrame.new(0, 0, 60)).Position, 80 })
		table.insert(blocked, { pool, 34 })
		table.insert(blocked, { (F * CFrame.new(-100, 0, -62)).Position, 26 })
		table.insert(blocked, { (F * CFrame.new(100, 0, -62)).Position, 26 })
		-- a stream from the plunge pool down to the garden pond
		local gp = at(math.pi + 0.35, 106)
		P({ Size = Vector3.new(6, 0.5, (pool - gp).Magnitude - 34), CFrame = CFrame.lookAt((pool + gp) / 2 + Vector3.new(0, 0.05, 0), gp + Vector3.new(0, 0.05, 0)), Color = C(110, 200, 255), Material = Enum.Material.Neon, Transparency = 0.25, CanCollide = false }, m)
		-- boss arena pads, inside the safe plaza: one per arena island
		for slot, a in Config.ARENAS do
			local pp = at(a.pad, 46)
			padAt(m, pp, a.col, slot == "high" and "arena_high" or "arena_low", 9)
			sign(m, pp + Vector3.new(0, 9, 0), a.name, slot == "high" and ("Boss pad: rank " .. Config.ranks[Config.BOSS_HIGH_RANK].name .. "+") or "Boss pad: everyone", a.col:Lerp(C(255, 255, 255), 0.4), 150, 60)
			for _, sx in { -1, 1 } do
				local side = CFrame.lookAt(pp, Vector3.new(c.X, pp.Y, c.Z)) * CFrame.new(sx * 5.6, 0, 0)
				P({ Size = Vector3.new(0.6, 9, 0.6), CFrame = side * CFrame.new(0, 4.5, 0), Color = C(60, 44, 60), CanCollide = true }, m)
				P({ Size = Vector3.new(2.4, 4.4, 0.3), CFrame = side * CFrame.new(0, 6.4, 0), Color = a.col }, m)
			end
		end
	else
		local ba = math.pi / 4 + (def.id % 4) * math.pi / 2
		if angDist(ba, pa) < 0.6 then
			ba += math.pi / 2
		end
		pagoda(m, facing(ba, 80), def.accent, def.name:upper() .. " SHOP", "Blades, belts, Kung Fu, skills, ranks", "shop", 3, 0.85)
		table.insert(blocked, { at(ba, 80), 32 })
		-- a pad that drops you back to the first island, beside where the climb from below arrives
		local prev = Config.islands[def.id - 1]
		local ha = math.atan2(prev.pos.Z - c.Z, prev.pos.X - c.X) + 0.42
		padAt(m, at(ha, def.r - 26), C(120, 230, 140), "home", 9)
		sign(m, at(ha, def.r - 26) + Vector3.new(0, 11, 0), "BACK TO " .. Config.islands[1].name:upper(), "Step on the pad", C(190, 255, 200), 260, 110)
		table.insert(blocked, { at(ha, def.r - 26), 12 })
		-- showpiece: a tall tower in the island's colours on the far side from the sky path, behind a grand gate
		local ta = pa + math.pi
		if angDist(ta, ba) < 0.75 then
			ta += angDist(ta + 0.1, ba) > angDist(ta, ba) and 0.8 or -0.8
		end
		pagoda(m, facing(ta, 84), def.accent:Lerp(el.c1, 0.5), def.name:upper(), def.blurb, nil, 6, 0.7)
		torii(m, facing(ta, 56), def.accent, 20)
		for _, sgn in { -1, 1 } do
			stoneLamp(m, (facing(ta, 60) * CFrame.new(sgn * 14, 0, 0)).Position, el.c1)
		end
		table.insert(blocked, { at(ta, 84), 24 })
	end
	-- egg stand + chests
	local eggN = 0
	for _, egg in Config.eggs do
		if egg.island == def.id then
			eggN += 1
			local a = (def.id == 1 and (math.pi * 1.75 + 0.3) or (math.pi * 0.5 + 0.62)) + (eggN - 1) * 0.2
			local dist = def.id == 1 and 122 or 70
			eggStand(m, facing(a, dist), egg)
			padAt(m, at(a, dist - 9), egg.color, "pets", 9)
			table.insert(blocked, { at(a, dist), 12 })
		end
	end
	local chests = {}
	for _, chest in Config.chests do
		if chest.island == def.id and not chest.sky then
			table.insert(chests, chest)
		end
	end
	for j, chest in chests do
		chestStand(m, facing(math.pi * 0.5 + (j - (#chests + 1) / 2) * (big and 0.34 or 0.24), big and 80 or 74), chest)
	end
	table.insert(blocked, { at(math.pi * 0.5, 74), 22 })

	-- stations in the gaps between paths and cardinals
	local function station(kind, k, dist)
		local a = math.pi / 8 + k * math.pi / 4
		if angDist(a, pa) < 0.35 then
			a += (angDist(a + 0.1, pa) > angDist(a, pa)) and 0.25 or -0.25
		end
		stations[kind](m, facing(a, dist))
		table.insert(blocked, { at(a, dist), 20 })
		if kind == "hill" or kind == "petxp" then
			table.insert(zones, { kind = kind, pos = at(a, dist) + Vector3.new(0, kind == "hill" and 12 or 0, 0), r = kind == "hill" and 7 or 14 })
		end
	end
	if def.id == 1 then
		station("altar", 0, 68)
		station("wheel", 0.9, 72)
		station("duel", 3, 64)
		station("portal", 4, 62)
		station("master", 5, 66)
		station("boards", 5.5, 88) -- the leaderboard banners stand between the Old Master and the Cloning Altar
		station("clone", 6, 66)
	elseif def.id == 2 then
		station("karma", 1, 60)
	end
	if def.id == Config.HILL_ISLAND then
		station("hill", 3, 58)
	end
	if def.id == Config.PETXP_ISLAND then
		station("petxp", 3, 58)
	end

	-- mountains on the rim (cardinal directions that are not the sky path's), with a waterfall pond
	local hill = th.ground:Lerp(C(0, 0, 0), 0.22)
	local cap = (th.lava and C(255, 140, 40)) or C(250, 252, 255)
	local first = true
	for _, ma in (big and { math.pi * 1.5 } or { math.pi, math.pi * 1.5, 0 }) do
		local md = big and 196 or R * 0.84
		local mfree = true
		for _, b in blocked do
			if b[2] >= 24 and (at(ma, md) - b[1]).Magnitude < b[2] + 34 then
				mfree = false
			end
		end
		if mfree and angDist(ma, pa) > 0.75 then
			local mw = (def.id == 1 and 78 or 56) * rng:NextNumber(0.9, 1.1)
			local mh = (def.id == 1 and 128 or 92) * rng:NextNumber(0.85, 1.15)
			local mp = at(ma, md)
			mountain(m, mp, mw, mh, th.rock:Lerp(C(120, 130, 150), 0.5), cap, hill)
			table.insert(blocked, { mp, mw * 0.7 })
			if (first and def.id == 3) or big then
				local pp = big and at(math.pi + 0.35, 106) or at(ma + 0.35, R * 0.47)
				pond(m, pp, big and 34 or 26, (not big) and (mp + Vector3.new(0, mh * 0.5, 0) + (pp - mp).Unit * mw * 0.22) or nil)
				table.insert(blocked, { pp, big and 30 or 18 })
				if big then
					-- garden around the pond: an arched red bridge, blossom trees, tall lamps and flower beds
					local bcf = CFrame.lookAt(pp, Vector3.new(c.X, pp.Y, c.Z)) * CFrame.Angles(0, math.pi / 2, 0)
					for i = -3, 3 do
						P({ Size = Vector3.new(7, 0.8, 5.6), CFrame = bcf * CFrame.new(0, 3.4 - i * i * 0.3, i * 5) * CFrame.Angles(i * 0.12, 0, 0), Color = C(214, 60, 64), CanCollide = true }, m)
						for _, sx in { -1, 1 } do
							P({ Size = Vector3.new(0.6, 2.6, 0.6), CFrame = bcf * CFrame.new(sx * 3.4, 5 - i * i * 0.3, i * 5), Color = C(170, 40, 46) }, m)
						end
					end
					for i = 1, 8 do
						local a = i / 8 * math.pi * 2
						local gp = pp + Vector3.new(math.cos(a) * 27, 0, math.sin(a) * 27)
						if i % 2 == 0 then
							blossom(m, gp, th.leaf, th.leaf2, 0.8)
						else
							stoneLamp(m, gp, C(255, 190, 220))
						end
						flowers(m, pp + Vector3.new(math.cos(a + 0.4) * 22, 0, math.sin(a + 0.4) * 22))
					end
				end
			end
			first = false
		end
	end
	local function clear(pos, pad)
		for _, b in blocked do
			if (pos - b[1]).Magnitude < b[2] + pad then
				return false
			end
		end
		return true
	end

	-- big trees on the outer band, clear of paths, buildings, mountains and the sky path
	for _ = 1, def.id == 1 and 80 or 30 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(0.5, 0.92) * R
		local diag = math.abs(((a - math.pi / 4) % (math.pi / 2)) - math.pi / 4)
		local pos = at(a, r)
		local nearPath = diag > (def.id == 1 and 0.47 or 0.68)
		if not nearPath and clear(pos, 6) and not (angDist(a, pa) < 0.3 and r > R * 0.55) and not (angDist(a, math.pi / 2) < 0.5 and r < R * 0.66) then
			if th.tree2 and rng:NextNumber() < 0.3 then
				pine(m, pos, th.tree2, false)
			else
				plant(m, pos, th)
			end
			table.insert(blocked, { pos, 4 })
		end
	end
	-- the bulges get their own trees and flowers
	for _, lb in def.lobes or {} do
		local lc = at(lb[1], lb[2])
		for i = 1, 30 do
			local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(0.15, 0.9) * lb[3]
			local pos = lc + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			if (pos - c).Magnitude > R * 0.9 and clear(pos, i <= 12 and 8 or 3) then
				if i <= 12 then
					if rng:NextNumber() < 0.4 then
						pine(m, pos, th.tree2 or th.leaf, false)
					else
						plant(m, pos, th)
					end
					table.insert(blocked, { pos, 4 })
				elseif th.flowers then
					flowers(m, pos)
				end
			end
		end
	end
	-- stone lanterns along the four paths
	for i = 0, 3 do
		local a = i * math.pi / 2 + math.pi / 4
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local side = Vector3.new(-dir.Z, 0, dir.X)
		for _, dist in (def.id == 1 and { 54, 70, 86, 102, 118 } or { 54, 66 }) do
			for _, sgn in { -1, 1 } do
				stoneLamp(m, c + dir * dist + side * sgn * 8.5, C(255, 214, 120))
			end
		end
	end
	-- flowers and bushes
	if th.flowers then
		for _ = 1, def.id == 1 and 130 or 40 do
			local a = rng:NextNumber(0, math.pi * 2)
			local r = rng:NextNumber(0.4, 0.95) * R
			local diag = math.abs(((a - math.pi / 4) % (math.pi / 2)) - math.pi / 4)
			local pos = at(a, r)
			if diag < 0.66 and clear(pos, 2) then
				flowers(m, pos)
			end
		end
	end
	for _ = 1, 10 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(0.5, 0.95) * R
		local pos = at(a, r)
		if clear(pos, 3) then
			rock(m, pos, th.rock, rng:NextNumber(0.7, 1.4))
		end
	end
	if th.lava then
		for _ = 1, 7 do
			local a = rng:NextNumber(0, math.pi * 2)
			local r = rng:NextNumber(0.55, 0.85) * R
			if clear(at(a, r), 8) then
				local pool = disc(m, at(a, r) + Vector3.new(0, 0.15, 0), rng:NextNumber(10, 22), 0.3, C(255, 120, 30), { Material = Enum.Material.Neon })
				emitter(pool, { Texture = "rbxasset://textures/particles/fire_main.dds", Color = ColorSequence.new(C(255, 220, 90), C(255, 90, 20)), Rate = 6, Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(2, 5), EmissionDirection = Enum.NormalId.Right, Size = NumberSequence.new(3, 0) })
			end
		end
	end
	-- lanterns around the ring
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2 + 0.2
		lantern(m, at(a, 40), def.accent:Lerp(C(255, 255, 255), 0.2))
	end
	-- ambient motes
	local sky = P({ Size = Vector3.new(R * 1.6, 2, R * 1.6), Position = c + Vector3.new(0, 22, 0), Transparency = 1 }, m)
	emitter(sky, {
		Color = th.snow and ColorSequence.new(C(255, 255, 255)) or ColorSequence.new(el.c1, el.c2), Lifetime = NumberRange.new(6, 9), Rate = th.snow and 40 or 12, Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.6), NumberSequenceKeypoint.new(1, 0) }),
		Acceleration = Vector3.new(0, th.snow and -2.5 or (th.lava and 3 or 0.4), 0), Shape = Enum.ParticleEmitterShape.Box, LightEmission = th.snow and 0.3 or 1,
	})
	-- training dummies
	for i = 1, 4 do
		local a = i / 4 * math.pi * 2 + 0.4
		local dm = Instance.new("Model")
		dm.Name = "Dummy"
		local base = at(a, 22) + Vector3.new(0, 0.6, 0)
		P({ Size = Vector3.new(1.2, 8, 1.2), Position = base + Vector3.new(0, 4, 0), Color = C(150, 100, 70), CanCollide = true, Name = "Post" }, dm)
		P({ Size = Vector3.new(5.4, 1.1, 1.1), Position = base + Vector3.new(0, 5.6, 0), Color = C(150, 100, 70) }, dm)
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(4.2, 2.8, 2.8), CFrame = CFrame.new(base + Vector3.new(0, 6.8, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = C(250, 226, 170), Name = "Target" }, dm)
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 2.9, 2.9), CFrame = CFrame.new(base + Vector3.new(0, 7.4, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = C(240, 70, 80) }, dm)
		dm:SetAttribute("Home", base)
		dm.Parent = m
	end
	-- landmark: a giant blade planted in the ground on the first island; element crystals elsewhere
	local lp = def.id == 1 and at(math.pi / 8 + 7 * math.pi / 4, 62) or at(math.pi * 1.5, 72)
	if def.id == 1 then
		local cf = CFrame.new(lp) * CFrame.Angles(0, 0.4, 0.12)
		P({ Size = Vector3.new(7, 44, 1.6), CFrame = cf * CFrame.new(0, 22, 0), Color = C(214, 224, 240) }, m)
		P({ Size = Vector3.new(3.2, 44, 1.8), CFrame = cf * CFrame.new(0, 22, 0), Color = C(120, 220, 255), Material = Enum.Material.Neon, Transparency = 0.2 }, m)
		P({ Size = Vector3.new(18, 2.4, 3.4), CFrame = cf * CFrame.new(0, 45, 0), Color = C(255, 205, 80) }, m)
		P({ Size = Vector3.new(3, 12, 2.4), CFrame = cf * CFrame.new(0, 52, 0), Color = C(60, 44, 70) }, m)
		P({ Shape = Enum.PartType.Ball, Size = Vector3.one * 5, CFrame = cf * CFrame.new(0, 60, 0), Color = C(255, 205, 80), Material = Enum.Material.Neon }, m)
		sign(m, lp + Vector3.new(0, 70, 0), "The First Blade", nil, nil, 260, 220)
	else
		crystal(m, lp, el.c1, 2.6)
	end
	-- spawn
	if def.id == 1 then
		local sp = Instance.new("SpawnLocation")
		sp.Size = Vector3.new(12, 1, 12)
		sp.Position = c + Vector3.new(0, 0.7, 44)
		sp.Anchored, sp.Neutral, sp.Transparency, sp.CanCollide, sp.CanQuery = true, true, 1, false, false
		sp.Duration = 0
		sp.Parent = m
	end
	return m
end

-- ===== sky paths: a climb of clouds from each island up to the next. Two tall "gate" steps need the
-- next island's jump level. Cloud kinds: normal, moving, vanishing, ash (sinks under you).
local clouds = {}
local function cloud(parent, pos: Vector3, size: number, kind: string)
	local col = kind == "bomb" and C(255, 196, 140) or kind == "ash" and C(96, 92, 110) or kind == "vanish" and C(255, 214, 236) or kind == "moving" and C(190, 232, 255) or C(255, 255, 255)
	local p = disc(parent, pos, size, 1.6, col, { CanCollide = true, CanTouch = true, Name = "Cloud" })
	-- one-way platform: every client lets its own character rise through it from below (see Main.client)
	p:SetAttribute("TopOff", 0.8)
	p:AddTag("OneWay")
	local puffs = {}
	for i = 1, 4 do
		local a = i / 4 * math.pi * 2 + rng:NextNumber(0, 1)
		local b = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(size * 0.6, size * 0.34, size * 0.6), Position = pos + Vector3.new(math.cos(a) * size * 0.34, -0.9, math.sin(a) * size * 0.34), Color = col }, parent)
		table.insert(puffs, { part = b, off = b.Position - pos })
	end
	if kind ~= "normal" then
		table.insert(clouds, { part = p, puffs = puffs, home = pos, kind = kind, base = col, t = rng:NextNumber(0, 6) })
	end
	return p
end

World.skyChests = {} -- chest id -> where it stands
local function skyPaths(world)
	-- measured in play: a first jump lifts the feet 8.8 studs; an air jump adds AIR_JUMP.speed squared over twice the
	-- gravity left after the float (13.2 studs at speed 58, float 0.35)
	local airRise = Config.AIR_JUMP.speed ^ 2 / (2 * workspace.Gravity * (1 - Config.AIR_JUMP.float))
	for i, def in Config.islands do
		local nxt = Config.islands[i + 1]
		local m = Instance.new("Model")
		m.Name = "SkyPath" .. i
		m.Parent = world
		if not nxt then
			-- nothing past the last island yet: a closed gate on the rim and a few clouds trailing off into the sky
			local dir = Vector3.new(math.cos(0.3), 0, math.sin(0.3))
			local gcf = CFrame.lookAt(def.pos + dir * (def.r - 16), def.pos + dir * def.r)
			torii(m, gcf, C(120, 110, 130), 16)
			sign(m, (gcf * CFrame.new(0, 27, 0)).Position, "COMING SOON", "A new island is on its way", C(255, 230, 90), 340, 220)
			for k = 1, 3 do
				local c = cloud(m, def.pos + dir * (def.r + 6 + k * 26) + Vector3.new(0, k * 13 - 0.8, 0), 16 - k * 2, "normal")
				c.Transparency = 0.25 + k * 0.2
				c.CanCollide = false
				c.Name = "SoonCloud"
			end
			continue
		end
		local RA, RB = def.r, nxt.r
		local flat = Vector3.new(nxt.pos.X - def.pos.X, 0, nxt.pos.Z - def.pos.Z)
		-- an island straight above (the Shadow Demon Palace climb) has no horizontal direction: start at a set angle
		local spiral = flat.Magnitude < 1
		local dir = spiral and Vector3.new(math.cos(4), 0, math.sin(4)) or flat.Unit
		local side = Vector3.new(-dir.Z, 0, dir.X)
		local rise = nxt.pos.Y - def.pos.Y
		-- the gate sits 6.5 studs above what one jump fewer can reach, and well below the full reach. A platform
		-- catches you from 1 stud below.
		local gate = 8.8 + airRise * (nxt.jumps - 2) + 6.5
		-- entrance gate on the rim
		local gcf = CFrame.lookAt(def.pos + dir * (RA - 16), def.pos + dir * RA)
		torii(m, gcf, C(240, 64, 64), 16)
		sign(m, (gcf * CFrame.new(0, 27, 0)).Position, "Sky Path to " .. nxt.name, ("Rank %s  +  x%d Jump"):format(Config.ranks[nxt.rank].name, nxt.jumps), C(255, 230, 90), 340, 220)
		local kinds = { "normal", "normal", "moving", "normal", "vanish", "normal", "ash", "normal" }
		local skyChest = Config.chestById["sky" .. i]
		local function restIsle(pos: Vector3, size: number, row: number, withChest: boolean?, plain: boolean?)
			-- a small rest island with a marker; one-way like the clouds, so jumping up from underneath works
			local rest = disc(m, pos - Vector3.new(0, 0.4, 0), size, 2.4, C(150, 200, 120), { CanCollide = true, Name = "GateRest" })
			rest:SetAttribute("TopOff", 1.2)
			rest:SetAttribute("Row", row)
			rest:AddTag("OneWay")
			disc(m, pos - Vector3.new(0, 3.4, 0), size - 5, 4, C(120, 110, 130), { CanCollide = false })
			pyramid(m, CFrame.new(pos - Vector3.new(0, 5.4, 0)) * CFrame.Angles(math.pi, 0, 0), size - 7, size - 7, C(100, 92, 112), { CanCollide = false })
			stoneLamp(m, pos + side * (size / 2 - 2.6) + Vector3.new(0, 0.8, 0), nxt.accent)
			if not plain then
				sign(m, pos + Vector3.new(0, 12, 0), "x" .. nxt.jumps .. " Jump needed", nil, nil, 220, 120)
			end
			if withChest and skyChest then
				-- a daily chest on the far edge of the rest island; its pad lands in the middle
				local top = pos + Vector3.new(0, 0.8, 0)
				chestStand(m, CFrame.lookAt(top - side * (size / 2 - 5), top), skyChest)
				World.skyChests[skyChest.id] = top
			end
		end
		if i <= 2 then
			-- ===== the first two climbs: one line of wide clouds that weaves side to side (run speed 23). The
			-- second is the longer one.
			local start = def.pos + dir * (RA - 4)
			local run = flat.Magnitude - RA - RB + 12
			local steps = i == 1 and 28 or 36
			local g1, g2 = i == 1 and 10 or 13, i == 1 and 22 or 29
			local normal = (rise - gate * 2) / (steps - 2)
			local y = def.pos.Y
			for s = 1, steps do
				local isGate = s == g1 or s == g2
				y += isGate and gate or normal
				local wob = math.sin(s) * 13
				local pos = start + dir * (run * s / (steps + 1)) + side * wob + Vector3.new(0, y - def.pos.Y - 0.8, 0)
				if isGate then
					restIsle(pos, s == g2 and 28 or 18, s, s == g2)
				else
					-- the first clouds of the first climb, and the cloud under each gate, never move or sink: a rising
					-- cloud would add height to the jump
					local steady = (i == 1 and s < 4) or s == g1 - 1 or s == g2 - 1
					cloud(m, pos, 13, steady and "normal" or kinds[(s + i) % #kinds + 1]):SetAttribute("Row", s)
					-- a second route running beside the first, so there is always a choice of path
					local wob2 = wob + (wob >= 0 and -24 or 24)
					local pos2 = start + dir * (run * s / (steps + 1)) + side * wob2 + Vector3.new(0, y - def.pos.Y - 0.8, 0)
					cloud(m, pos2, 13, steady and "normal" or kinds[(s * 3 + i + 2) % #kinds + 1]):SetAttribute("Row", s)
				end
			end
		else
			-- ===== the upper climbs: a scattered field of clouds, three across then two across, so there is no
			-- single path. Every hop is a wide gap that takes three or four jumps; one rest island in the middle
			-- is the jump gate.
			-- v25: a hop is about 19 studs up, so the row count follows the climb height. Every few rows a small
			-- breather island; a few bomb clouds hide among the normal ones.
			local K = math.max(5, math.floor((rise - gate) / 19 + 0.5))
			local REST = K // 2 + 1
			local hop = (rise - gate) / (K - 1) -- the last row then sits level with the next island
			local function placeRow(k: number, center: Vector3, fwd: Vector3, lat: Vector3, offs)
				if k == REST then
					restIsle(center, 30, k, true)
					return
				elseif k % 12 == 0 and k < K - 2 then
					restIsle(center, 20, k, false, true)
					return
				end
				for j, off in offs do
					local steady = k == REST - 1 or k % 12 == 11 or k >= K - 2
					local jx = steady and 0 or math.sin(k * 2.3 + j * 1.7 + i) * 3
					local jy = steady and 0 or math.cos(k * 1.9 + j * 2.9 + i) * 1
					local kind = steady and "normal" or kinds[(k * 3 + j + i) % #kinds + 1]
					if not steady and j == 2 and ((i == 4 and (k == 15 or k == 35)) or (i == 3 and k == 13)) then
						kind = "bomb"
					end
					cloud(m, center + fwd * jx + lat * (off + jx * 0.5) + Vector3.new(0, jy, 0), 16, kind):SetAttribute("Row", k)
				end
			end
			if spiral then
				-- straight up: the clouds wind round the axis through both islands
				local R0 = 150
				local dth = 26 / R0
				local a0 = math.atan2(dir.Z, dir.X)
				local y = 0
				for k = 1, K do
					y += k == REST and gate or hop
					local th = a0 + k * dth
					local u = Vector3.new(math.cos(th), 0, math.sin(th))
					local R = k >= K - 2 and R0 - (k - (K - 3)) * 10 or R0
					local center = Vector3.new(def.pos.X, def.pos.Y, def.pos.Z) + u * R + Vector3.new(0, y - 0.8, 0)
					local tangent = Vector3.new(-u.Z, 0, u.X)
					local offs = k >= K - 2 and { 0, 22 } or k % 2 == 1 and { -33, -11, 11, 33 } or { -22, 0, 22 }
					placeRow(k, center, tangent, u, offs)
				end
			else
				local L = flat.Magnitude - RA - RB
				local gap = (L - 16 - 5 - 16 * (K - 1)) / K -- edge to edge, the same for every hop
				local base = def.pos + dir * RA
				local x, y = 0, 0
				for k = 1, K do
					if k == 1 then
						x += gap + 8
					elseif k == REST then
						x += 16
					elseif k == REST + 1 then
						x += gap + 21
					else
						x += gap + 16
					end
					y += k == REST and gate or hop
					local rowPos = base + dir * x + Vector3.new(0, y - 0.8, 0)
					local offs = k % 2 == 1 and { -33, -11, 11, 33 } or { -22, 0, 22 }
					placeRow(k, rowPos, dir, side, offs)
				end
			end
		end
	end
	-- cloud behaviour
	task.spawn(function()
		while true do
			local dt = task.wait(1 / 20)
			for _, cl in clouds do
				cl.t += dt
				local target = cl.home
				if cl.kind == "moving" then
					target = cl.home + Vector3.new(math.sin(cl.t * 0.9) * 6, 0, math.cos(cl.t * 0.9) * 6)
				elseif cl.kind == "ash" then
					local sink = cl.touched and math.min(9, (os.clock() - cl.touched) * 4.5) or 0
					if cl.touched and os.clock() - cl.touched > 3.5 then
						cl.touched = nil
					end
					target = cl.home - Vector3.new(0, sink, 0)
				elseif cl.kind == "bomb" then
					-- bomb cloud: the fuse starts when you touch it, it flashes red and white, then blows up and
					-- comes back a few seconds later
					local age = cl.touched and os.clock() - cl.touched
					local state = "idle"
					if age then
						if age < 1.2 then
							state = "armed"
						elseif age < 3.5 then
							state = math.floor(age * (5 + age * 2)) % 2 == 0 and "flashA" or "flashB"
						elseif age < 9 then
							state = "gone"
						else
							cl.touched = nil
						end
					end
					if state ~= cl.state then
						cl.state = state
						local gone = state == "gone"
						if gone then
							local ex = Instance.new("Explosion")
							ex.Position = cl.part.Position
							ex.BlastRadius = 14
							ex.BlastPressure = 0
							ex.DestroyJointRadiusPercent = 0
							ex.Parent = workspace
						end
						local colr = state == "flashA" and C(255, 60, 40) or state == "flashB" and C(255, 255, 255) or cl.base
						cl.part.Color = colr
						cl.part.Transparency = gone and 1 or 0
						cl.part.CanCollide = not gone
						for _, pf in cl.puffs do
							pf.part.Color = colr
							pf.part.Transparency = gone and 1 or 0
						end
					end
				elseif cl.kind == "vanish" then
					local gone = cl.touched ~= nil and os.clock() - cl.touched > 1 and os.clock() - cl.touched < 4
					if cl.touched and os.clock() - cl.touched >= 4 then
						cl.touched = nil
					end
					local tr = gone and 1 or (cl.touched and 0.5 or 0)
					if cl.part.Transparency ~= tr then
						cl.part.Transparency = tr
						cl.part.CanCollide = not gone
						for _, pf in cl.puffs do
							pf.part.Transparency = tr
						end
					end
				end
				if (cl.part.Position - target).Magnitude > 0.01 then
					cl.part.CFrame = CFrame.new(target) * CFrame.Angles(0, 0, math.pi / 2)
					for _, pf in cl.puffs do
						pf.part.Position = target + pf.off
					end
				end
			end
		end
	end)
	for _, cl in clouds do
		if cl.kind ~= "moving" then
			cl.part.Touched:Connect(function(hit)
				if not cl.touched and hit.Parent and hit.Parent:FindFirstChildOfClass("Humanoid") then
					cl.touched = os.clock()
				end
			end)
		end
	end
end

-- duel arena: a floating ring high above the first island
World.duelSpots = {}
local function duelArena(world)
	local m = Instance.new("Model")
	m.Name = "DuelArena"
	m.Parent = world
	local c = Config.islands[1].pos + Vector3.new(-260, 190, -220)
	World.duelCenter = c
	disc(m, c - Vector3.new(0, 2, 0), 80, 4, C(232, 226, 214), { CanCollide = true })
	disc(m, c + Vector3.new(0, -0.12, 0), 70, 0.4, C(240, 70, 80), { Material = Enum.Material.Neon, Transparency = 0.2 })
	disc(m, c + Vector3.new(0, -0.08, 0), 64, 0.4, C(240, 236, 226))
	disc(m, c - Vector3.new(0, 8, 0), 56, 10, C(120, 110, 130))
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		local p = c + Vector3.new(math.cos(a) * 39, 0, math.sin(a) * 39)
		P({ Size = Vector3.new(1.4, 9, 1.4), Position = p + Vector3.new(0, 4.5, 0), Color = C(214, 60, 64), CanCollide = true }, m)
		P({ Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2.6, 2), Position = p + Vector3.new(0, 10, 0), Color = C(255, 190, 90), Material = Enum.Material.Neon }, m)
	end
	sign(m, c + Vector3.new(0, 30, 0), "DUEL ARENA", "First to zero loses", C(255, 150, 150), 380, 300)
	World.duelSpots = { c + Vector3.new(-16, 4, 0), c + Vector3.new(16, 4, 0) }
end

local function cloudSea(world)
	local f = Instance.new("Folder")
	f.Name = "CloudSea"
	f.Parent = world
	for _ = 1, 120 do
		local d = rng:NextNumber(90, 240)
		local pos = Vector3.new(rng:NextNumber(-900, 1300), rng:NextNumber(-60, 200), rng:NextNumber(-800, 1200))
		P({ Shape = Enum.PartType.Ball, Size = Vector3.new(d, d * rng:NextNumber(0.2, 0.32), d * rng:NextNumber(0.7, 1.2)), Position = pos, Color = C(255, 255, 255), Transparency = rng:NextNumber(0, 0.25) }, f)
	end
end

-- ===== boss arena islands: two small islands floating beside the home island, one per boss
World.arenas = {}
local function arenaIsles(world)
	local home = Config.islands[1]
	local th = THEMES[1]
	for slot, a in Config.ARENAS do
		local m = Instance.new("Model")
		m.Name = "Arena_" .. slot
		m.Parent = world
		local high = slot == "high"
		local c = home.pos + Vector3.new(math.cos(a.angle) * a.dist, 0, math.sin(a.angle) * a.dist)
		local toHome = Vector3.new(home.pos.X - c.X, 0, home.pos.Z - c.Z).Unit
		local ground = high and C(70, 50, 66) or th.ground:Lerp(C(150, 150, 160), 0.35)
		local stone = high and C(54, 44, 60) or STONE
		disc(m, c - Vector3.new(0, 3, 0), a.r * 2, 6, ground, { CanCollide = true })
		disc(m, c - Vector3.new(0, 4.5, 0), a.r * 2 + 5, 4, ground:Lerp(C(0, 0, 0), 0.2))
		disc(m, c - Vector3.new(0, 12, 0), a.r * 1.5, 12, stone:Lerp(C(0, 0, 0), 0.25))
		disc(m, c - Vector3.new(0, 23, 0), a.r * 0.9, 12, stone:Lerp(C(0, 0, 0), 0.35))
		pyramid(m, CFrame.new(c - Vector3.new(0, 28, 0)) * CFrame.Angles(math.pi, 0, 0), a.r * 0.7, a.r * 0.8, stone:Lerp(C(0, 0, 0), 0.4))
		-- fighting ring
		disc(m, c + Vector3.new(0, -0.12, 0), a.r * 1.7, 0.4, stone)
		disc(m, c + Vector3.new(0, -0.08, 0), a.r * 1.3, 0.4, a.col, { Material = Enum.Material.Neon, Transparency = 0.15 })
		disc(m, c + Vector3.new(0, -0.04, 0), a.r * 1.3 - 5, 0.4, stone:Lerp(C(255, 255, 255), 0.12))
		disc(m, c + Vector3.new(0, 0, 0), 22, 0.4, a.col, { Material = Enum.Material.Neon, Transparency = 0.3 })
		-- pillars with braziers round the edge, taller and spiked on the Warlord island
		for i = 1, 10 do
			local ang = i / 10 * math.pi * 2
			local p = c + Vector3.new(math.cos(ang) * (a.r - 7), 0, math.sin(ang) * (a.r - 7))
			local h = high and 22 or 14
			P({ Size = Vector3.new(3, h, 3), Position = p + Vector3.new(0, h / 2, 0), Color = stone, CanCollide = true }, m)
			P({ Size = Vector3.new(4.4, 1.2, 4.4), Position = p + Vector3.new(0, h + 0.6, 0), Color = high and C(120, 30, 46) or C(214, 60, 64) }, m)
			local fire = P({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2.6, Position = p + Vector3.new(0, h + 2.4, 0), Color = a.col, Material = Enum.Material.Neon }, m)
			emitter(fire, { Texture = "rbxasset://textures/particles/fire_main.dds", Color = ColorSequence.new(C(255, 220, 120), a.col), Rate = 10, Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(2, 4), Size = NumberSequence.new(2.4, 0), Acceleration = Vector3.new(0, 5, 0) })
			if high then
				pyramid(m, CFrame.new(p + Vector3.new(0, h + 1.2, 0)), 3, 7, C(40, 30, 44))
			end
		end
		if high then
			for i = 1, 6 do
				local ang = i / 6 * math.pi * 2 + 0.5
				crystal(m, c + Vector3.new(math.cos(ang) * (a.r - 16), 0, math.sin(ang) * (a.r - 16)), C(255, 60, 80), 1.2)
			end
		else
			for i = 1, 5 do
				local ang = i / 5 * math.pi * 2 + 0.3
				blossom(m, c + Vector3.new(math.cos(ang) * (a.r - 15), 0, math.sin(ang) * (a.r - 15)), th.leaf, th.leaf2, 0.8)
			end
		end
		torii(m, CFrame.lookAt(c + toHome * (a.r - 8), c), a.col, 18)
		sign(m, c + Vector3.new(0, 52, 0), a.name:upper(), high and ("Demon Warlord: rank " .. Config.ranks[Config.BOSS_HIGH_RANK].name .. " and up") or "Lantern Guardian: everyone can fight", a.col:Lerp(C(255, 255, 255), 0.4), 420, 420)
		-- the way home
		padAt(m, c + toHome * (a.r - 16), C(120, 230, 140), "arena_back", 9)
		sign(m, c + toHome * (a.r - 16) + Vector3.new(0, 8, 0), "Back to the plaza", nil, nil, 150, 50)
		World.arenas[slot] = {
			name = a.name, pos = c, r = a.r,
			-- the boss stands in the middle, facing the home island
			cf = CFrame.lookAt(c, c - toHome),
			spot = c + toHome * (a.r - 26) + Vector3.new(0, 5, 0),
		}
	end
end
function World.arenaAt(pos: Vector3): string?
	for slot, a in World.arenas do
		local dx, dz = pos.X - a.pos.X, pos.Z - a.pos.Z
		if dx * dx + dz * dz <= (a.r + 4) ^ 2 and math.abs(pos.Y - a.pos.Y) < 70 then
			return slot
		end
	end
	return nil
end
function World.arenaSpot(slot: string): Vector3
	return World.arenas[slot].spot
end

function World.build()
	local old = workspace:FindFirstChild("World")
	if old then
		old:Destroy()
	end
	for _, c in workspace:GetChildren() do
		if c.Name == "Baseplate" or c:IsA("SpawnLocation") then
			c:Destroy()
		end
	end
	World.lighting()
	local world = Instance.new("Folder")
	world.Name = "World"
	world.Parent = workspace
	for _, def in Config.islands do
		buildIsland(world, def)
	end
	skyPaths(world)
	arenaIsles(world)
	duelArena(world)
	cloudSea(world)
	return world
end

-- Which island's training ring is the player standing in? Returns island def or nil.
function World.ringAt(pos: Vector3)
	if secretSpot and (Vector3.new(pos.X, secretSpot.Y, pos.Z) - secretSpot).Magnitude < 13 and math.abs(pos.Y - secretSpot.Y) < 14 then
		return { id = 1, ring = Config.SECRET_RING, secret = true }
	end
	for _, def in Config.islands do
		local dx, dz = pos.X - def.pos.X, pos.Z - def.pos.Z
		if dx * dx + dz * dz <= 33 * 33 and math.abs(pos.Y - def.pos.Y) < 14 then
			return def
		end
	end
	return nil
end

function World.islandAt(pos: Vector3)
	for _, def in Config.islands do
		local dx, dz = pos.X - def.pos.X, pos.Z - def.pos.Z
		local R = def.r + 2
		local inside = dx * dx + dz * dz <= R * R
		for _, lb in def.lobes or {} do
			local lx, lz = dx - math.cos(lb[1]) * lb[2], dz - math.sin(lb[1]) * lb[2]
			inside = inside or lx * lx + lz * lz <= (lb[3] + 2) ^ 2
		end
		if inside and pos.Y > def.pos.Y - 4 and pos.Y < def.pos.Y + 210 then
			return def
		end
	end
	return nil
end

function World.sellAt(pos: Vector3): boolean
	for _, sp in sellSpots do
		if (Vector3.new(pos.X, sp.Y, pos.Z) - sp).Magnitude < 8 and math.abs(pos.Y - sp.Y) < 12 then
			return true
		end
	end
	return false
end

-- the plaza in the middle of an island is safe; the rest of the island, the climbs and the duel arena are not
function World.safeAt(pos: Vector3): boolean
	for _, def in Config.islands do
		local dx, dz = pos.X - def.pos.X, pos.Z - def.pos.Z
		if dx * dx + dz * dz <= Config.SAFE_RADIUS ^ 2 and math.abs(pos.Y - def.pos.Y) < 40 then
			return true
		end
	end
	return false
end

function World.sellSpot(id: number): Vector3?
	return sellSpots[id]
end

function World.zoneAt(pos: Vector3): string?
	for _, z in zones do
		if (Vector3.new(pos.X, z.pos.Y, pos.Z) - z.pos).Magnitude < z.r and pos.Y > z.pos.Y - 2 and pos.Y < z.pos.Y + 14 then
			return z.kind
		end
	end
	return nil
end

function World.spawnPoint(id: number): Vector3
	local def = Config.islands[id]
	return def.pos + Vector3.new(0, 6, 44)
end

return World
