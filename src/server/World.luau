-- Builds the sky world from code: seven floating islands (each with its own theme, training ring, pagoda,
-- trees, lanterns, ambient particles), portal arches to the next island, the cloud sea and the lighting.
-- Full texturing comes later; this pass is blocky-but-stylised and cheap (all anchored, no collisions on decor).
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local World = {}
local rng = Random.new(7)
local C = Color3.fromRGB

local function P(props, parent)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanQuery = false
	p.CastShadow = props.CastShadow == true
	for k, v in props do
		if k ~= "CastShadow" then
			p[k] = v
		end
	end
	p.Parent = parent
	return p
end

local function disc(parent, pos, diameter, thick, color, mat, extra)
	local props = {
		Shape = Enum.PartType.Cylinder, Size = Vector3.new(thick, diameter, diameter),
		CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2), Color = color, Material = mat or Enum.Material.SmoothPlastic,
	}
	for k, v in extra or {} do
		props[k] = v
	end
	return P(props, parent)
end

local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	for k, v in props do
		e[k] = v
	end
	e.Parent = parent
	return e
end

-- ===== lighting
function World.lighting()
	Lighting.ClockTime = 17.2
	Lighting.Brightness = 3
	Lighting.Ambient = C(120, 100, 130)
	Lighting.OutdoorAmbient = C(150, 125, 150)
	Lighting.ColorShift_Top = C(255, 200, 150)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.5
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.3
	for _, c in Lighting:GetChildren() do
		if c:IsA("Atmosphere") or c:IsA("BloomEffect") or c:IsA("ColorCorrectionEffect") or c:IsA("SunRaysEffect") or c:IsA("DepthOfFieldEffect") then
			c:Destroy()
		end
	end
	local a = Instance.new("Atmosphere")
	a.Density = 0.28
	a.Offset = 0.2
	a.Color = C(255, 190, 170)
	a.Decay = C(120, 90, 150)
	a.Glare = 0.35
	a.Haze = 1.4
	a.Parent = Lighting
	local b = Instance.new("BloomEffect")
	b.Intensity = 0.7
	b.Size = 36
	b.Threshold = 1.1
	b.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Saturation = 0.18
	cc.Contrast = 0.1
	cc.TintColor = C(255, 240, 235)
	cc.Parent = Lighting
	local s = Instance.new("SunRaysEffect")
	s.Intensity = 0.12
	s.Spread = 0.8
	s.Parent = Lighting
end

-- ===== decor pieces
local function tree(parent, pos, theme)
	local h = rng:NextNumber(10, 17)
	local trunkCol = theme.trunk
	P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 1.6, 1.6), CFrame = CFrame.new(pos + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = trunkCol, Material = Enum.Material.Wood, CanCollide = true }, parent)
	if theme.pine then
		for i = 0, 3 do
			local d = (6.5 - i * 1.5) * rng:NextNumber(0.9, 1.1)
			disc(parent, pos + Vector3.new(0, h - 2 + i * 2.6, 0), d * 2, 0.8, theme.leaf, Enum.Material.Grass, { CanCollide = false })
		end
	else
		for i = 1, 3 do
			local d = rng:NextNumber(6, 9)
			P({ Shape = Enum.PartType.Ball, Size = Vector3.one * d, Position = pos + Vector3.new(rng:NextNumber(-2.2, 2.2), h + rng:NextNumber(-1, 3), rng:NextNumber(-2.2, 2.2)),
				Color = theme.leaf:Lerp(theme.leaf2, rng:NextNumber()), Material = Enum.Material.Grass, CanCollide = false }, parent)
		end
	end
end

local function lantern(parent, pos, color, light)
	P({ Size = Vector3.new(0.6, 6, 0.6), Position = pos + Vector3.new(0, 3, 0), Color = C(60, 40, 40), Material = Enum.Material.Wood }, parent)
	local g = P({ Size = Vector3.new(1.8, 2.4, 1.8), Position = pos + Vector3.new(0, 6.6, 0), Color = color, Material = Enum.Material.Neon, CastShadow = false }, parent)
	P({ Size = Vector3.new(2.6, 0.5, 2.6), Position = pos + Vector3.new(0, 8, 0), Color = C(50, 30, 34), Material = Enum.Material.Wood }, parent)
	if light then
		local l = Instance.new("PointLight")
		l.Color = color
		l.Range = 22
		l.Brightness = 1.6
		l.Shadows = false
		l.Parent = g
	end
end

local function pagoda(parent, pos, theme, tiers)
	local w = 22
	for i = 1, tiers do
		local y = (i - 1) * 9
		P({ Size = Vector3.new(w - i * 3, 6, w - i * 3), Position = pos + Vector3.new(0, y + 3, 0), Color = C(250, 238, 220), Material = Enum.Material.SmoothPlastic, CanCollide = i == 1 }, parent)
		P({ Size = Vector3.new(w - i * 3 + 1, 0.7, w - i * 3 + 1), Position = pos + Vector3.new(0, y + 6.2, 0), Color = theme.accent, Material = Enum.Material.Wood }, parent)
		-- flared roof: wedge-ish stack
		for k = 0, 2 do
			P({ Size = Vector3.new(w - i * 3 + 9 - k * 3.4, 0.9, w - i * 3 + 9 - k * 3.4), Position = pos + Vector3.new(0, y + 7 + k * 0.9, 0), Color = C(60, 44, 58), Material = Enum.Material.Slate }, parent)
		end
		for _, dx in { -1, 1 } do
			for _, dz in { -1, 1 } do
				P({ Size = Vector3.new(0.8, 6, 0.8), Position = pos + Vector3.new(dx * (w - i * 3) / 2, y + 3, dz * (w - i * 3) / 2), Color = theme.accent, Material = Enum.Material.Wood }, parent)
			end
		end
	end
	P({ Size = Vector3.new(0.5, 6, 0.5), Position = pos + Vector3.new(0, tiers * 9 + 3.4, 0), Color = C(255, 214, 120), Material = Enum.Material.Metal }, parent)
end

local function torii(parent, cf, color, width)
	local function piece(size, off)
		P({ Size = size, CFrame = cf * CFrame.new(off), Color = color, Material = Enum.Material.Wood, CanCollide = false }, parent)
	end
	piece(Vector3.new(2, 20, 2), Vector3.new(-width / 2, 10, 0))
	piece(Vector3.new(2, 20, 2), Vector3.new(width / 2, 10, 0))
	piece(Vector3.new(width + 8, 2, 2.6), Vector3.new(0, 20, 0))
	piece(Vector3.new(width + 3, 1.4, 1.8), Vector3.new(0, 16.5, 0))
	return cf
end

local function ambient(part, theme)
	local el = theme.element
	local tex = "rbxasset://textures/particles/sparkles_main.dds"
	local c1, c2 = Config.elements[el].c1, Config.elements[el].c2
	local props = {
		Texture = tex, Color = ColorSequence.new(c1, c2), Lifetime = NumberRange.new(6, 10), Rate = 14,
		Speed = NumberRange.new(1, 4), SpreadAngle = Vector2.new(180, 180), LightEmission = 0.8, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.7), NumberSequenceKeypoint.new(1, 0) }),
		Transparency = NumberSequence.new(0.3), Acceleration = Vector3.new(0, 0.6, 0), Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
	}
	if el == "fire" then
		props.Acceleration = Vector3.new(0, 4, 0)
		props.Rate = 22
		props.Lifetime = NumberRange.new(4, 7)
	elseif el == "water" then
		props.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		props.Acceleration = Vector3.new(0, -3, 0)
		props.Color = ColorSequence.new(C(255, 255, 255), C(190, 230, 255))
		props.Rate = 30
		props.LightEmission = 0.4
	elseif el == "earth" or el == "wind" then
		props.Acceleration = Vector3.new(3, -0.8, 1)
		props.Rate = 12
	end
	emitter(part, props)
end

-- ===== island
local function buildIsland(world, def)
	local m = Instance.new("Model")
	m.Name = "Island" .. def.id
	m.Parent = world
	local c = def.pos
	local R = def.id == 1 and 120 or 100
	local theme = {
		element = def.element, accent = def.accent,
		trunk = C(100, 70, 56),
		leaf = def.id == 3 and C(230, 245, 255) or def.id == 2 and C(120, 70, 60) or def.id == 4 and C(90, 80, 130) or def.id == 5 and C(60, 170, 100) or def.id == 6 and C(150, 120, 230) or def.id == 7 and C(255, 190, 90) or C(255, 170, 190),
		pine = def.id == 3 or def.id == 4,
	}
	theme.leaf2 = theme.leaf:Lerp(C(255, 255, 255), 0.25)

	-- rock body: tapering stack, rough slate with hanging stalactites
	disc(m, c - Vector3.new(0, 3, 0), R * 2, 6, def.ground, Enum.Material.Grass, { CanCollide = true })
	disc(m, c - Vector3.new(0, 7.5, 0), R * 2 - 4, 4, C(96, 76, 70), Enum.Material.Slate, { CanCollide = false })
	local y, d = 10, R * 1.8
	for i = 1, 6 do
		d *= 0.72
		disc(m, c - Vector3.new(0, y, 0), d, 9, C(86 - i * 6, 70 - i * 5, 74 - i * 4), Enum.Material.Slate, { CanCollide = false })
		y += 8
	end
	for _ = 1, 9 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(0.3, 0.8) * R
		local h = rng:NextNumber(14, 30)
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, rng:NextNumber(3, 7), rng:NextNumber(3, 7)),
			CFrame = CFrame.new(c + Vector3.new(math.cos(a) * r, -10 - h / 2, math.sin(a) * r)) * CFrame.Angles(0, 0, math.pi / 2),
			Color = C(80, 66, 70), Material = Enum.Material.Slate, CanCollide = false }, m)
	end
	-- stone path ring + edge lip
	disc(m, c + Vector3.new(0, 0.1, 0), 76, 0.4, C(214, 200, 184), Enum.Material.Cobblestone, { CanCollide = false })
	disc(m, c + Vector3.new(0, 0.2, 0), 60, 0.4, def.ground:Lerp(C(255, 255, 255), 0.15), Enum.Material.Grass, { CanCollide = false })

	-- training ring: glowing disc with spoke glyphs and a billboard with the multiplier
	local ring = disc(m, c + Vector3.new(0, 0.5, 0), 62, 0.3, def.accent, Enum.Material.Neon, { CanCollide = false, Transparency = 0.45, Name = "TrainRing" })
	disc(m, c + Vector3.new(0, 0.6, 0), 56, 0.3, C(30, 22, 44), Enum.Material.SmoothPlastic, { CanCollide = false })
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		P({ Size = Vector3.new(1.2, 0.2, 24), CFrame = CFrame.new(c + Vector3.new(math.cos(a) * 14, 0.8, math.sin(a) * 14)) * CFrame.Angles(0, -a + math.pi / 2, 0),
			Color = def.accent, Material = Enum.Material.Neon, CanCollide = false, Transparency = 0.2 }, m)
	end
	disc(m, c + Vector3.new(0, 0.9, 0), 14, 0.3, def.accent, Enum.Material.Neon, { CanCollide = false })
	disc(m, c + Vector3.new(0, 1.0, 0), 10, 0.3, C(30, 22, 44), Enum.Material.SmoothPlastic, { CanCollide = false })
	ring:SetAttribute("Island", def.id)
	local bp = P({ Size = Vector3.one, Position = c + Vector3.new(0, 16, 0), Transparency = 1, CanCollide = false }, m)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(300, 90)
	bb.StudsOffset = Vector3.new(0, 0, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 140
	bb.Parent = bp
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 0.55)
	t.Font = Enum.Font.FredokaOne
	t.Text = def.name
	t.TextScaled = true
	t.TextColor3 = C(255, 255, 255)
	t.Parent = bb
	local s1 = Instance.new("UIStroke")
	s1.Thickness = 2.5
	s1.Color = C(30, 14, 40)
	s1.Parent = t
	local t2 = t:Clone()
	t2.Position = UDim2.fromScale(0, 0.55)
	t2.Size = UDim2.fromScale(1, 0.4)
	t2.Text = "Training Ring  x" .. def.mult
	t2.TextColor3 = def.accent
	t2.Parent = bb

	-- pagoda behind the ring
	local ang = (def.id * 1.7) % (math.pi * 2)
	local pg = c + Vector3.new(math.cos(ang) * 62, 0, math.sin(ang) * 62)
	pagoda(m, pg, theme, def.id == 1 and 3 or 2 + (def.id % 3))

	-- trees on the outer band
	for _ = 1, 18 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(0.6, 0.92) * R
		local pos = c + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		if (pos - pg).Magnitude > 26 then
			tree(m, pos, theme)
		end
	end
	-- lanterns around the ring
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2 + 0.2
		lantern(m, c + Vector3.new(math.cos(a) * 36, 0, math.sin(a) * 36), def.accent, i % 2 == 0)
	end
	-- ambient particles over the whole island
	local sky = P({ Size = Vector3.new(R * 1.6, 2, R * 1.6), Position = c + Vector3.new(0, 18, 0), Transparency = 1, CanCollide = false }, m)
	ambient(sky, theme)
	-- training dummies (client hit-react when strikes land nearby)
	for i = 1, 4 do
		local a = i / 4 * math.pi * 2 + 0.8
		local dm = Instance.new("Model")
		dm.Name = "Dummy"
		local base = c + Vector3.new(math.cos(a) * 24, 0, math.sin(a) * 24)
		P({ Size = Vector3.new(1.2, 9, 1.2), Position = base + Vector3.new(0, 4.5, 0), Color = C(110, 74, 54), Material = Enum.Material.Wood, CanCollide = true }, dm).Name = "Post"
		P({ Size = Vector3.new(5.4, 1.2, 1.2), Position = base + Vector3.new(0, 6.4, 0), Color = C(110, 74, 54), Material = Enum.Material.Wood }, dm)
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(4.4, 2.6, 2.6), CFrame = CFrame.new(base + Vector3.new(0, 7.6, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = C(232, 205, 150), Material = Enum.Material.Fabric }, dm).Name = "Target"
		dm:SetAttribute("Home", base)
		dm.Parent = m
	end
	-- Spawn pad + sensei marker on island 1
	if def.id == 1 then
		local sp = Instance.new("SpawnLocation")
		sp.Size = Vector3.new(12, 1, 12)
		sp.Position = c + Vector3.new(0, 0.7, 40)
		sp.Anchored = true
		sp.Neutral = true
		sp.Transparency = 1
		sp.CanCollide = false
		sp.CanQuery = false
		sp.TopSurface = Enum.SurfaceType.Smooth
		sp.Duration = 0
		sp.Parent = m
		for _, x in { -1, 1 } do
			torii(m, CFrame.new(c + Vector3.new(0, 0, 100)) * CFrame.Angles(0, math.pi, 0), C(220, 60, 52), 18)
			break
		end
	end
	return m
end

local function portals(world)
	for i, def in Config.islands do
		local nxt = Config.islands[i + 1]
		if nxt then
			local dir = Vector3.new(nxt.pos.X - def.pos.X, 0, nxt.pos.Z - def.pos.Z).Unit
			local pos = def.pos + dir * 86 + Vector3.new(0, 0, 0)
			local cf = CFrame.lookAt(pos, pos + dir)
			local m = Instance.new("Model")
			m.Name = "Portal" .. i
			m.Parent = world
			torii(m, cf, def.accent:Lerp(C(255, 255, 255), 0.1), 14)
			local gate = P({ Size = Vector3.new(14, 17, 0.6), CFrame = cf * CFrame.new(0, 9, 0), Color = nxt.accent, Material = Enum.Material.Neon, Transparency = 0.55, CanCollide = false, CanQuery = true, Name = "Gate" }, m)
			gate:SetAttribute("To", nxt.id)
			emitter(gate, {
				Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(nxt.accent, C(255, 255, 255)), Rate = 30, Lifetime = NumberRange.new(1, 2),
				Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(25, 25), LightEmission = 1, Size = NumberSequence.new(0.8, 0), EmissionDirection = Enum.NormalId.Front,
			})
			local bp = P({ Size = Vector3.one, CFrame = cf * CFrame.new(0, 24, 0), Transparency = 1, CanCollide = false }, m)
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(260, 50)
			bb.MaxDistance = 120
			bb.Parent = bp
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency = 1
			t.Size = UDim2.fromScale(1, 1)
			t.Font = Enum.Font.FredokaOne
			t.TextScaled = true
			t.Text = ("To %s  (%s)"):format(nxt.name, Config.ranks[nxt.rank].name)
			t.TextColor3 = C(255, 255, 255)
			t.Parent = bb
			local s = Instance.new("UIStroke")
			s.Thickness = 2
			s.Color = C(30, 14, 40)
			s.Parent = t
		end
	end
end

local function cloudSea(world)
	local f = Instance.new("Folder")
	f.Name = "CloudSea"
	f.Parent = world
	for _ = 1, 90 do
		local d = rng:NextNumber(90, 260)
		local pos = Vector3.new(rng:NextNumber(-1800, 1800), rng:NextNumber(-60, 120), rng:NextNumber(-1800, 1800))
		P({ Shape = Enum.PartType.Ball, Size = Vector3.new(d, d * rng:NextNumber(0.18, 0.3), d * rng:NextNumber(0.7, 1.2)), Position = pos,
			Color = C(255, 236, 240), Material = Enum.Material.SmoothPlastic, Transparency = rng:NextNumber(0.1, 0.4), CanCollide = false }, f)
	end
end

function World.build()
	local old = workspace:FindFirstChild("World")
	if old then
		old:Destroy()
	end
	for _, c in workspace:GetChildren() do
		if c:IsA("Terrain") == false and (c.Name == "Baseplate" or c:IsA("SpawnLocation")) then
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
	portals(world)
	cloudSea(world)
	return world
end

-- Which island ring is the player standing in? Returns island def or nil.
function World.ringAt(pos: Vector3)
	for _, def in Config.islands do
		local dx, dz = pos.X - def.pos.X, pos.Z - def.pos.Z
		if dx * dx + dz * dz <= 31 * 31 and math.abs(pos.Y - def.pos.Y) < 14 then
			return def
		end
	end
	return nil
end

function World.spawnPoint(id: number): Vector3
	local def = Config.islands[id]
	return def.pos + Vector3.new(0, 6, 44)
end

return World
