-- Auras. Each aura is a stack of pieces built on the client: an energy flame that rises behind the body, a
-- spinning magic circle on the ground, rising motes and streaks, and one signature piece of its own (lotus
-- petals, wind ribbons, ice shards, gems, a lightning crown, atom rings, wings, an orbiting dragon).
-- The body itself is never covered by bright particles, so the character and gear stay readable.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)

local Aura = {}
local C = Color3.fromRGB
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local TAU = math.pi * 2
local rng = Random.new()

local fx = Instance.new("Folder")
fx.Name = "AuraFx"
fx.Parent = workspace

-- what makes each aura its own. c1/c2 override the element colours.
local SPEC = {
	lotus = { c1 = C(255, 130, 190), c2 = C(255, 226, 240), petals = true, bloom = true, orbit = { kind = "petal", n = 6, radius = 2.8, speed = 1.1 } },
	gale = { c1 = C(90, 235, 170), c2 = C(225, 255, 240), ribbons = 4, orbit = { kind = "leaf", n = 5, radius = 3.0, speed = 2.0 } },
	ember = { embers = true, orbit = { kind = "fireball", n = 4, radius = 2.9, speed = 2.2 } },
	tidal = { c1 = C(90, 190, 255), c2 = C(225, 248, 255), spikes = "ice", ribbons = 2, orbit = { kind = "shard", n = 8, radius = 3.1, speed = 1.2 } },
	stone = { c1 = C(110, 225, 255), c2 = C(245, 255, 255), spikes = "gem", orbit = { kind = "gem", n = 6, radius = 3.2, speed = 1.0 }, halo = "gem" },
	storm = { c1 = C(170, 110, 255), c2 = C(255, 250, 150), arcs = 5, halo = "crown", orbit = { kind = "bolt", n = 4, radius = 3.0, speed = 2.6 } },
	starfall = { c1 = C(70, 245, 225), c2 = C(200, 130, 255), atom = 3, arcs = 3, halo = "plain", orbit = { kind = "gem", n = 4, radius = 3.9, speed = 1.8 } },
	angelic = { c1 = C(255, 214, 110), c2 = C(255, 255, 250), wings = "angel", halo = "plain" },
	demon = { c1 = C(255, 40, 60), c2 = C(255, 150, 60), wings = "demon", horns = true, smoke = true, orbit = { kind = "fireball", n = 4, radius = 3.2, speed = 2.6 } },
	dragonsoul = { c1 = C(255, 196, 60), c2 = C(120, 235, 255), dragons = { {} }, arcs = 4 },
	-- earned auras
	resolve = { c1 = C(236, 176, 70), c2 = C(255, 238, 190), spikes = "rock", halo = "plain", orbit = { kind = "shield", n = 4, radius = 3.0, speed = 1.4 } },
	thousand = { c1 = C(120, 240, 190), c2 = C(240, 255, 250), ribbons = 3, orbit = { kind = "fist", n = 8, radius = 2.8, speed = 3.2, punch = true } },
	grandmaster = { c1 = C(255, 110, 30), c2 = C(255, 226, 110), embers = true, wings = "flame", halo = "crown", orbit = { kind = "fireball", n = 6, radius = 3.3, speed = 2.4 } },
	sage = { c1 = C(90, 200, 255), c2 = C(235, 250, 255), atom = 3, ribbons = 4, halo = "gem", bloom = true, spikes = "gem", orbit = { kind = "elem", n = 6, radius = 3.8, speed = 1.3 } },
	-- the last aura in the game has everything: great golden wings, a sunburst, a crown, twin dragons
	legend = {
		c1 = C(255, 210, 80), c2 = C(255, 250, 235), wings = "legend", wingScale = 1.35, halo = "crown", rays = true, arcs = 6,
		orbit = { kind = "elem", n = 6, radius = 4.3, speed = 1.6 },
		-- one dragon circles the legs and one circles over the head, so neither crosses the face
		dragons = { { y = -1.3, sway = 0.6, r = 3.8 }, { phase = math.pi, y = 4.0, sway = 0.6, r = 3.0, c1 = C(120, 225, 255), c2 = C(255, 140, 225) } },
	},
	-- v34 auras, each a clear step up from the one before
	-- a great crescent moon rocks behind the head while starlight gems drift round
	moonwell = { c1 = C(170, 150, 255), c2 = C(170, 255, 250), moon = true, halo = "gem", atom = 2, orbit = { kind = "star", n = 8, radius = 3.5, speed = 0.9 } },
	-- black-and-pink void fire: torn void wings, void orbs, and dark flame licking up from the ground ring
	voidflame = { c1 = C(255, 70, 180), c2 = C(120, 60, 230), wings = "void", wingScale = 1.15, smoke = true, voidfire = true, arcs = 4, orbit = { kind = "void", n = 6, radius = 3.4, speed = 2.2 } },
	-- a golden lotus throne opens under the feet, with a sunburst, a crown, a floating lotus and orbiting suns
	sunlotus = { c1 = C(255, 205, 70), c2 = C(255, 175, 205), throne = true, rays = true, halo = "crown", bloom = true, orbit = { kind = "sun", n = 6, radius = 3.8, speed = 1.3 } },
	-- the strongest aura: two pairs of radiant white-gold wings, the sunburst, a crown, the lotus throne, all nine
	-- elements in orbit and a sun dragon circling overhead
	heaven_wings = {
		c1 = C(255, 215, 90), c2 = C(255, 255, 245), wings = "heaven", wingScale = 1.6, wings2 = 0.95, halo = "crown", rays = true, throne = true, arcs = 4,
		orbit = { kind = "elem", n = 9, radius = 4.5, speed = 1.4 },
		dragons = { { y = 4.2, sway = 0.5, r = 3.2, c1 = C(255, 220, 110), c2 = C(255, 255, 255) } },
	},
}

-- ============================================================ building blocks
local function newPart(props, parent, anchored: boolean?)
	local p = Instance.new("Part")
	p.Anchored = anchored == true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material = Enum.Material.Neon
	for k, v in props do
		p[k] = v
	end
	p.Parent = parent
	return p
end

-- make a part and weld it to root at the offset cf (root's space)
local function attach(root: BasePart, props, cf: CFrame)
	local p = newPart(props, nil)
	p.CFrame = root.CFrame * cf
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0 = root, p, cf
	w.Parent = p
	p.Parent = root.Parent
	return p, w
end

local function emitter(parent: Instance, props)
	local e = Instance.new("ParticleEmitter")
	e.Texture = SPARK
	e.LightEmission = 0.8
	e.LightInfluence = 0
	for k, v in props do
		e[k] = v
	end
	e.Parent = parent
	return e
end

local function seq(...)
	local pts = {}
	local args = { ... }
	for i = 1, #args, 2 do
		table.insert(pts, NumberSequenceKeypoint.new(args[i], args[i + 1]))
	end
	return NumberSequence.new(pts)
end

local function trail(p: BasePart, half: Vector3, c1: Color3, c2: Color3, life: number)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = half, -half
	a0.Parent, a1.Parent = p, p
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Lifetime = life
	tr.LightEmission = 0.7
	tr.FaceCamera = true
	tr.Color = ColorSequence.new(c2, c1)
	tr.Transparency = seq(0, 0.2, 1, 1)
	tr.WidthScale = seq(0, 1, 1, 0)
	tr.Parent = p
	return tr
end

-- n neon segments around a circle in the root's flat plane. fill = how much of each arc is solid.
local function segRing(root: BasePart, radius: number, n: number, width: number, height: number, color: Color3, fill: number, y: number?)
	local arc = TAU * radius / n
	for i = 1, n do
		attach(root, { Size = Vector3.new(arc * fill, height, width), Color = color }, CFrame.new(0, y or 0, 0) * CFrame.Angles(0, i / n * TAU, 0) * CFrame.new(0, 0, radius))
	end
end

-- straight lines joining every `skip`-th point of a polygon: 6 points with skip 2 draws a six-pointed star
local function starLines(root: BasePart, radius: number, points: number, skip: number, width: number, color: Color3, y: number)
	for i = 0, points - 1 do
		local a1, a2 = i / points * TAU, (i + skip) / points * TAU
		local p1 = Vector3.new(math.sin(a1) * radius, y, math.cos(a1) * radius)
		local p2 = Vector3.new(math.sin(a2) * radius, y, math.cos(a2) * radius)
		attach(root, { Size = Vector3.new(width, 0.08, (p2 - p1).Magnitude), Color = color }, CFrame.lookAt((p1 + p2) / 2, p2))
	end
end

-- ============================================================ pieces
-- each piece adds a step(clock, s) to a.steps; s = { base = root CFrame, center, ground, head }

local function buildGround(a)
	local t, c1, c2 = a.t, a.c1, a.c2
	-- kept small and light on purpose: one thin ring just wider than the feet, no disc, star or outer bands
	local R = 2.1 + t * 0.12
	local rootA = newPart({ Size = Vector3.new(R * 1.5, 0.2, R * 1.5), Transparency = 1 }, a.world, true)
	local rootB = newPart({ Size = Vector3.one, Transparency = 1 }, a.world, true)
	segRing(rootA, R, 10 + t, 0.12, 0.06, c1, 0.5)
	if t >= 4 then
		segRing(rootB, R - 0.45, 6, 0.08, 0.06, c2, 0.3, 0.02)
	end
	-- a dark disc under the lines so the circle reads on bright floors
	if false then
		starLines(rootA, R - 0.2, 6, 2, 0.14, c2, 0.04)
	end
	if false then
		for i = 1, 6 do
			attach(rootB, { Size = Vector3.new(0.55, 0.1, 0.55), Color = c1 }, CFrame.Angles(0, (i + 0.5) / 6 * TAU, 0) * CFrame.new(0, 0.05, R - 0.4) * CFrame.Angles(0, math.pi / 4, 0))
		end
	end
	if false then
		segRing(rootB, R + 0.95, 30, 0.14, 0.08, c2, 0.5, 0.01)
		for i = 1, 8 do
			attach(rootA, { Size = Vector3.new(0.24, 0.1, 1.5), Color = c1 }, CFrame.Angles(0, i / 8 * TAU, 0) * CFrame.new(0, 0.03, R + 1.5))
		end
	end
	if a.spec.petals then
		for i = 1, 8 do
			attach(rootB, { Size = Vector3.new(0.7, 0.05, 0.7), Color = c1, Transparency = 0.25 }, CFrame.Angles(0, i / 8 * TAU, 0) * CFrame.new(0, 0.05, R) * CFrame.Angles(0, math.pi / 4, 0))
		end
	end
	if a.spec.spikes then
		-- a ring of rock, ice or crystal spikes that leans out of the circle and turns with it
		local kind = a.spec.spikes
		for i = 1, 8 do
			local h = (i % 2 == 0 and 1.5 or 0.95) + t * 0.08
			local props = { Size = Vector3.new(0.5, h, 0.5), Color = c1 }
			if kind == "rock" then
				props.Color, props.Material = C(124, 104, 86):Lerp(c1, i % 2 == 0 and 0.35 or 0), Enum.Material.Slate
			elseif kind == "ice" then
				props.Color, props.Material, props.Transparency = c1:Lerp(C(255, 255, 255), 0.4), Enum.Material.Ice, 0.1
			else
				props.Material, props.Reflectance, props.Transparency = Enum.Material.Glass, 0.3, 0.15
			end
			local sp = attach(rootB, props, CFrame.Angles(0, i / 8 * TAU, 0) * CFrame.new(0, h / 2 - 0.15, R + 0.35) * CFrame.Angles(0.35, math.pi / 4, 0))
			if kind ~= "rock" then
				attach(sp, { Size = Vector3.new(0.2, h * 0.7, 0.2), Color = c2 }, CFrame.identity)
			end
		end
	end
	-- motes that drift up through the circle, and fast thin streaks from tier 2
	emitter(rootA, {
		Color = ColorSequence.new(c2, c1), Rate = 5 + t * 3, Lifetime = NumberRange.new(1.1, 1.9), Speed = NumberRange.new(2, 4.5),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(5, 5), Size = seq(0, 0, 0.2, 0.3 + t * 0.05, 1, 0),
		Transparency = seq(0, 0.1, 0.8, 0.3, 1, 1), Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		RotSpeed = NumberRange.new(-90, 90),
	})
	if t >= 2 then
		emitter(rootA, {
			Color = ColorSequence.new(c2, c1), LightEmission = 1, Rate = 1 + t * 2, Lifetime = NumberRange.new(0.35, 0.6), Speed = NumberRange.new(12, 18),
			EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(2, 2), Size = seq(0, 1.3, 1, 0.3), Squash = NumberSequence.new(2.4),
			Transparency = seq(0, 0.3, 1, 1), Orientation = Enum.ParticleOrientation.FacingCameraWorldUp,
			Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		})
	end
	-- a soft wave that rolls out from the feet every couple of seconds
	local wave = newPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.06, 1, 1), Color = c2, Transparency = 1 }, a.world, true)
	if a.spec.embers then
		-- a low wall of flame round the circle and sparks that climb past the body
		for i = 1, 8 do
			local at = Instance.new("Attachment")
			at.CFrame = CFrame.Angles(0, i / 8 * TAU, 0) * CFrame.new(0, 0.2, R - 0.2)
			at.Parent = rootB
			emitter(at, { Texture = FIRE, Color = ColorSequence.new(c2, c1), Rate = 7, Lifetime = NumberRange.new(0.3, 0.5), Speed = NumberRange.new(2, 3.5), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(8, 8), Size = seq(0, 1.1, 1, 0.1), Transparency = seq(0, 0.2, 1, 1), LockedToPart = false })
		end
		emitter(rootA, { Color = ColorSequence.new(C(255, 240, 170), c1), LightEmission = 1, Rate = 22, Lifetime = NumberRange.new(1.2, 2.2), Speed = NumberRange.new(4, 8), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(12, 12), Acceleration = Vector3.new(0, 2, 0), Size = seq(0, 0.22, 1, 0), Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume })
	end
	table.insert(a.steps, function(clock, s)
		local u = (clock % 2.2) / 1.0
		if u < 1 then
			local d = R * (0.8 + u * 1.3)
			wave.Size = Vector3.new(0.06, d, d)
			wave.Transparency = 0.9 + u * 0.1
			wave.CFrame = CFrame.new(s.ground + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		elseif wave.Transparency < 1 then
			wave.Transparency = 1
		end
		local pulse = 1 + math.sin(clock * 2.4) * 0.02
		rootA.CFrame = CFrame.new(s.ground) * CFrame.Angles(0, clock * 0.7 * pulse, 0)
		rootB.CFrame = CFrame.new(s.ground + Vector3.new(0, 0.03, 0)) * CFrame.Angles(0, -clock * 1.1, 0)
	end)
end

-- the energy flame: drawn behind the body (ZOffset) so it frames the character instead of covering it
local function buildFlame(a, hrp: BasePart)
	local t, c1, c2 = a.t, a.c1, a.c2
	local at = Instance.new("Attachment")
	at.Name = "AuraFlame"
	at.Position = Vector3.new(0, -2.4, 0)
	at.Parent = hrp
	table.insert(a.extra, at)
	emitter(at, {
		Texture = SMOKE, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, c2), ColorSequenceKeypoint.new(0.35, c1), ColorSequenceKeypoint.new(1, c1) }),
		LightEmission = 0.6, Brightness = 1.7, Rate = 10 + t * 4, Lifetime = NumberRange.new(0.55, 0.95), Speed = NumberRange.new(5 + t * 0.6, 8 + t),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(9, 9), Acceleration = Vector3.new(0, 3, 0), ZOffset = -2.2,
		Size = seq(0, 3 + t * 0.5, 0.5, 2.3 + t * 0.3, 1, 0.4), Transparency = seq(0, 1, 0.15, 0.5, 0.7, 0.7, 1, 1),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40),
	})
	if a.spec.smoke then
		emitter(at, {
			Texture = SMOKE, Color = ColorSequence.new(C(26, 4, 12)), LightEmission = 0, Rate = 9, Lifetime = NumberRange.new(0.9, 1.5), Speed = NumberRange.new(3, 6),
			EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(16, 16), ZOffset = -3.2, Size = seq(0, 3.6, 1, 5.5),
			Transparency = seq(0, 1, 0.2, 0.55, 1, 1), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-30, 30),
		})
	end
end

local ORB = {
	fireball = function(a)
		local p = newPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.75, Color = a.c2 }, a.world, true)
		emitter(p, { Texture = FIRE, Color = ColorSequence.new(a.c2, a.c1), Rate = 16, Lifetime = NumberRange.new(0.25, 0.45), Speed = NumberRange.new(0.5, 1.5), Size = seq(0, 1, 1, 0) })
		return p
	end,
	petal = function(a)
		local p = newPart({ Size = Vector3.new(0.75, 0.07, 0.42), Color = a.c1, Transparency = 0.05 }, a.world, true)
		attach(p, { Size = Vector3.new(0.4, 0.09, 0.2), Color = a.c2 }, CFrame.new(-0.12, 0, 0))
		return p
	end,
	leaf = function(a)
		local p = newPart({ Size = Vector3.new(0.85, 0.06, 0.36), Color = a.c1 }, a.world, true)
		attach(p, { Size = Vector3.new(0.85, 0.08, 0.06), Color = a.c2 }, CFrame.identity)
		return p
	end,
	shard = function(a)
		return newPart({ Size = Vector3.new(0.3, 1.5, 0.3), Color = a.c1:Lerp(C(255, 255, 255), 0.35), Material = Enum.Material.Ice, Transparency = 0.05 }, a.world, true)
	end,
	gem = function(a)
		local p = newPart({ Size = Vector3.one * 0.75, Color = a.c1, Material = Enum.Material.Glass, Reflectance = 0.25, Transparency = 0.2 }, a.world, true)
		attach(p, { Size = Vector3.one * 0.36, Color = a.c2 }, CFrame.identity)
		return p
	end,
	bolt = function(a)
		return newPart({ Size = Vector3.new(0.14, 1.3, 0.14), Color = a.c2 }, a.world, true)
	end,
	shield = function(a)
		local p = newPart({ Size = Vector3.new(0.95, 1.2, 0.16), Color = C(120, 96, 76), Material = Enum.Material.Metal }, a.world, true)
		attach(p, { Size = Vector3.new(1.05, 0.14, 0.2), Color = a.c1 }, CFrame.new(0, 0.55, 0))
		attach(p, { Size = Vector3.new(1.05, 0.14, 0.2), Color = a.c1 }, CFrame.new(0, -0.55, 0))
		attach(p, { Shape = Enum.PartType.Ball, Size = Vector3.one * 0.5, Color = a.c2 }, CFrame.identity)
		return p
	end,
	fist = function(a)
		local p = newPart({ Size = Vector3.new(0.62, 0.58, 0.72), Color = a.c2, Material = Enum.Material.SmoothPlastic }, a.world, true)
		attach(p, { Size = Vector3.new(0.66, 0.18, 0.2), Color = a.c1 }, CFrame.new(0, 0.12, -0.3))
		attach(p, { Size = Vector3.new(0.2, 0.3, 0.4), Color = a.c2, Material = Enum.Material.SmoothPlastic }, CFrame.new(0.38, -0.1, -0.05))
		return p
	end,
	-- a small four-point star
	star = function(a)
		local p = newPart({ Size = Vector3.new(0.18, 0.9, 0.18), Color = a.c2 }, a.world, true)
		attach(p, { Size = Vector3.new(0.9, 0.18, 0.18), Color = a.c2 }, CFrame.identity)
		attach(p, { Shape = Enum.PartType.Ball, Size = Vector3.one * 0.36, Color = C(255, 255, 255) }, CFrame.identity)
		return p
	end,
	-- a black void orb in a pink ring
	void = function(a)
		local p = newPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.7, Color = C(12, 6, 24), Material = Enum.Material.SmoothPlastic }, a.world, true)
		attach(p, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.08, 1.05, 1.05), Color = a.c1, Transparency = 0.1 }, CFrame.Angles(0, 0, math.pi / 2))
		emitter(p, { Texture = FIRE, Color = ColorSequence.new(a.c1, a.c2), Rate = 10, Lifetime = NumberRange.new(0.25, 0.45), Speed = NumberRange.new(0.3, 1), Size = seq(0, 0.7, 1, 0) })
		return p
	end,
	-- a tiny sun with rays
	sun = function(a)
		local p = newPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.7, Color = C(255, 245, 200) }, a.world, true)
		for i = 1, 6 do
			attach(p, { Size = Vector3.new(0.1, 0.55, 0.1), Color = a.c1 }, CFrame.Angles(0, 0, i / 6 * TAU) * CFrame.new(0, 0.55, 0))
		end
		return p
	end,
	-- one orb for each of the six elements
	elem = function(a, i: number)
		local el = Config.elements[Config.elementOrder[(i - 1) % #Config.elementOrder + 1]]
		local p = newPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.8, Color = el.c1 }, a.world, true)
		emitter(p, { Color = ColorSequence.new(el.c2, el.c1), Rate = 14, Lifetime = NumberRange.new(0.3, 0.6), Speed = NumberRange.new(0.5, 1.5), Size = seq(0, 0.7, 1, 0), SpreadAngle = Vector2.new(180, 180) })
		return p
	end,
}

local function buildOrbit(a, o)
	local list = {}
	for i = 1, o.n do
		local p = ORB[o.kind](a, i)
		trail(p, Vector3.new(0, 0.3, 0), a.c1, a.c2, 0.4)
		list[i] = { part = p, phase = i / o.n * TAU, dir = 1, y = (i % 2 == 0) and 0.9 or -0.3 }
	end
	local spin = (o.kind == "shard" or o.kind == "gem") and 1.6 or (o.kind == "petal" or o.kind == "leaf") and 2.6 or 0
	table.insert(a.steps, function(clock, s)
		for _, it in list do
			local ang = clock * o.speed + it.phase
			-- punch: each one jabs outwards in turn
			local r = o.radius + (o.punch and math.max(0, math.sin(clock * 7 + it.phase * 3)) * 1.3 or 0)
			local pos = s.center + Vector3.new(math.cos(ang) * r, it.y + math.sin(clock * 1.3 + it.phase) * 0.9, math.sin(ang) * r)
			it.part.CFrame = CFrame.new(pos) * CFrame.Angles(clock * spin + it.phase, -ang, 0.6)
		end
	end)
end

-- wind ribbons that spiral up from the feet to above the head, again and again
local function buildRibbons(a, n: number)
	local list = {}
	for i = 1, n do
		local p = newPart({ Size = Vector3.one * 0.2, Transparency = 1 }, a.world, true)
		local tr = trail(p, Vector3.new(0, 0.38, 0), a.c1, a.c2, 0.75)
		list[i] = { part = p, trail = tr, off = i / n, last = 0 }
	end
	table.insert(a.steps, function(clock, s)
		for _, it in list do
			local u = (clock * 0.42 + it.off) % 1
			if u < it.last then
				it.trail.Enabled = false -- wrapped back to the feet: break the ribbon instead of drawing a line down
			elseif not it.trail.Enabled then
				it.trail.Enabled = true
			end
			it.last = u
			local ang = clock * 3.6 + it.off * TAU
			local r = 2.7 - u * 1.1
			it.part.CFrame = CFrame.new(s.ground + Vector3.new(math.cos(ang) * r, 0.3 + u * 6.6, math.sin(ang) * r))
		end
	end)
end

local function buildWings(a, torso: BasePart, style: string, scale: number?, yOff: number?)
	local L = scale or 1
	local Y = yOff or 0.5
	local wings = {}
	for _, side in { 1, -1 } do
		local root = newPart({ Size = Vector3.one * 0.3, Transparency = 1 }, a.body)
		local joint = Instance.new("Weld")
		joint.Part0, joint.Part1 = torso, root
		joint.Parent = root
		-- a fan of overlapping feathers: longest at the top, each one a wide inner half and a narrow outer half
		-- so the wing has a solid base and a tapered, feathered edge
		local n = 9
		for i = 1, n do
			local k = (i - 1) / (n - 1)
			local ang = math.rad(64 - k * 96)
			local len = (4.7 - 2.5 * k ^ 1.15) * L
			local wide = 0.95 * L
			local base = CFrame.new(0, 0, i * 0.025) * CFrame.Angles(0, 0, side * ang)
			local inner = base * CFrame.new(side * (len * 0.3 + 0.1), 0, 0)
			local outer = base * CFrame.new(side * (len * 0.78 + 0.1), 0, 0)
			if style == "flame" then
				-- wings of fire: glowing feathers that fade from gold at the root to red at the tips
				attach(root, { Size = Vector3.new(len * 0.6, wide, 0.08), Color = a.c2:Lerp(a.c1, k * 0.6), Transparency = 0.1 }, inner)
				local tipPart = attach(root, { Size = Vector3.new(len * 0.44, wide * 0.55, 0.08), Color = a.c1, Transparency = 0.15 }, outer)
				if i % 3 == 1 then
					emitter(tipPart, { Texture = FIRE, Color = ColorSequence.new(a.c2, a.c1), Rate = 9, Lifetime = NumberRange.new(0.4, 0.7), Speed = NumberRange.new(1, 2.5), Acceleration = Vector3.new(0, 4, 0), Size = seq(0, 1.2, 1, 0), Transparency = seq(0, 0.3, 1, 1) })
				end
			elseif style == "legend" then
				local goldc = a.c1:Lerp(C(255, 255, 255), 0.55 - k * 0.4)
				attach(root, { Size = Vector3.new(len * 0.6, wide, 0.08), Color = goldc, Material = Enum.Material.SmoothPlastic }, inner)
				attach(root, { Size = Vector3.new(len * 0.44, wide * 0.58, 0.08), Color = goldc, Material = Enum.Material.SmoothPlastic }, outer)
				attach(root, { Size = Vector3.new(len * 0.3, wide * 0.3, 0.1), Color = a.c1 }, base * CFrame.new(side * (len * 0.5), 0, -0.03))
				attach(root, { Size = Vector3.new(len * 0.16, wide * 0.42, 0.1), Color = i % 2 == 0 and C(255, 140, 225) or C(120, 225, 255) }, base * CFrame.new(side * (len + 0.05), 0, 0))
			elseif style == "void" then
				-- torn void wings: dark violet membranes with gaps and glowing pink edges
				local hide = C(30, 10, 50):Lerp(C(90, 30, 140), k * 0.6)
				attach(root, { Size = Vector3.new(len * 0.6, wide * 0.85, 0.08), Color = hide, Material = Enum.Material.SmoothPlastic, Transparency = 0.15 }, inner)
				if i % 2 == 1 then
					attach(root, { Size = Vector3.new(len * 0.44, wide * 0.4, 0.08), Color = hide, Material = Enum.Material.SmoothPlastic, Transparency = 0.15 }, outer)
				end
				attach(root, { Size = Vector3.new(len * 0.2, 0.08, 0.1), Color = a.c1 }, base * CFrame.new(side * (len * 0.9), wide * 0.25, 0))
			elseif style == "heaven" then
				-- radiant feathers: white at the root, gold at the tip, each tipped with light
				local feather = C(255, 255, 255):Lerp(a.c1, 0.15 + k * 0.35)
				attach(root, { Size = Vector3.new(len * 0.6, wide, 0.08), Color = feather, Material = Enum.Material.SmoothPlastic }, inner)
				attach(root, { Size = Vector3.new(len * 0.44, wide * 0.6, 0.08), Color = a.c1:Lerp(C(255, 255, 255), 0.4 - k * 0.3), Material = Enum.Material.SmoothPlastic }, outer)
				attach(root, { Size = Vector3.new(len * 0.36, wide * 0.2, 0.1), Color = a.c2 }, base * CFrame.new(side * (len * 0.55), 0, -0.03))
				local tipPart = attach(root, { Size = Vector3.new(len * 0.14, wide * 0.4, 0.1), Color = a.c1 }, base * CFrame.new(side * (len + 0.05), 0, 0))
				if i % 3 == 1 then
					emitter(tipPart, { Color = ColorSequence.new(a.c2, a.c1), Rate = 6, Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(0.3, 1), Size = seq(0, 0.5, 1, 0) })
				end
			elseif style == "angel" then
				local white = C(250, 252, 255):Lerp(a.c1, k * 0.25)
				attach(root, { Size = Vector3.new(len * 0.6, wide, 0.08), Color = white, Material = Enum.Material.SmoothPlastic }, inner)
				attach(root, { Size = Vector3.new(len * 0.44, wide * 0.58, 0.08), Color = white, Material = Enum.Material.SmoothPlastic }, outer)
				attach(root, { Size = Vector3.new(len * 0.14, wide * 0.4, 0.1), Color = a.c1 }, base * CFrame.new(side * (len + 0.05), 0, 0))
			else
				local hide = C(40, 8, 20):Lerp(C(120, 10, 30), k * 0.5)
				attach(root, { Size = Vector3.new(len * 0.6, wide, 0.08), Color = hide, Material = Enum.Material.SmoothPlastic }, inner)
				attach(root, { Size = Vector3.new(len * 0.44, wide * 0.5, 0.08), Color = hide, Material = Enum.Material.SmoothPlastic }, outer)
				attach(root, { Size = Vector3.new(0.34, 0.34, 0.1), Color = a.c1 }, base * CFrame.new(side * (len + 0.1), 0, 0) * CFrame.Angles(0, 0, math.pi / 4))
			end
		end
		-- the leading edge: one bright bone along the top feather
		local top = CFrame.Angles(0, 0, side * math.rad(64)) * CFrame.new(side * 2.45 * L, 0.5 * L, -0.03)
		attach(root, { Size = Vector3.new(4.9 * L, 0.16, 0.14), Color = a.c1 }, top)
		table.insert(wings, { joint = joint, side = side })
	end
	table.insert(a.steps, function(clock)
		for _, w in wings do
			local flap = 0.32 + math.sin(clock * 2.3) * 0.2
			w.joint.C0 = CFrame.new(w.side * 0.35, Y, 0.6) * CFrame.Angles(0, -w.side * flap, 0)
		end
	end)
end

local function buildHorns(a, head: BasePart)
	for _, side in { 1, -1 } do
		local root = newPart({ Size = Vector3.new(0.24, 0.55, 0.24), Color = C(34, 8, 18), Material = Enum.Material.SmoothPlastic }, a.body)
		local w = Instance.new("Weld")
		w.Part0, w.Part1 = head, root
		w.C0 = CFrame.new(side * 0.42, 0.72, -0.05) * CFrame.Angles(0, 0, -side * 0.45)
		w.Parent = root
		attach(root, { Size = Vector3.new(0.18, 0.5, 0.18), Color = a.c1 }, CFrame.new(side * 0.1, 0.45, 0) * CFrame.Angles(0, 0, side * 0.5))
	end
end

-- a ring that floats over the head: plain, set with gems, or a spiked crown
local function buildHalo(a, head: BasePart, style: string)
	local root = newPart({ Size = Vector3.one * 0.2, Transparency = 1 }, a.body)
	local joint = Instance.new("Weld")
	joint.Part0, joint.Part1 = head, root
	joint.Parent = root
	local r = style == "crown" and 0.85 or 1.0
	segRing(root, r, 14, 0.16, 0.12, style == "plain" and a.c1 or a.c2, 0.94)
	if style == "gem" then
		for i = 1, 4 do
			attach(root, { Size = Vector3.one * 0.34, Color = a.c1, Material = Enum.Material.Glass, Reflectance = 0.3 }, CFrame.Angles(0, i / 4 * TAU, 0) * CFrame.new(0, 0, r) * CFrame.Angles(math.pi / 4, 0, math.pi / 4))
		end
	elseif style == "crown" then
		for i = 1, 5 do
			attach(root, { Size = Vector3.new(0.14, i % 2 == 0 and 0.55 or 0.85, 0.14), Color = a.c2 }, CFrame.Angles(0, i / 5 * TAU, 0) * CFrame.new(0, 0.35, r))
		end
	end
	local y = style == "crown" and 0.85 or 1.25
	table.insert(a.steps, function(clock)
		joint.C0 = CFrame.new(0, y + math.sin(clock * 2) * 0.06, 0) * CFrame.Angles(0.1, clock * 1.2, 0)
	end)
end

-- jagged lightning that jumps between points around the body
local function buildArcs(a, n: number)
	local bolts = {}
	for i = 1, n do
		local segs = {}
		for j = 1, 4 do
			segs[j] = newPart({ Size = Vector3.new(0.09, 0.09, 1), Color = j % 2 == 0 and a.c2 or C(255, 255, 255), Transparency = 1 }, a.world, true)
		end
		bolts[i] = segs
	end
	local nextT = 0
	local function point(center: Vector3)
		local ang, r = rng:NextNumber(0, TAU), rng:NextNumber(1.3, 2.7)
		return center + Vector3.new(math.cos(ang) * r, rng:NextNumber(-2.4, 2.9), math.sin(ang) * r)
	end
	table.insert(a.steps, function(clock, s)
		if clock < nextT then
			return
		end
		nextT = clock + 0.07
		for _, segs in bolts do
			if rng:NextNumber() < 0.45 then
				for _, p in segs do
					p.Transparency = 1
				end
			else
				local p0, p1 = point(s.center), point(s.center)
				local prev = p0
				for j, p in segs do
					local goal = j == 4 and p1 or (p0:Lerp(p1, j / 4) + Vector3.new(rng:NextNumber(-0.5, 0.5), rng:NextNumber(-0.5, 0.5), rng:NextNumber(-0.5, 0.5)))
					local len = (goal - prev).Magnitude
					if len > 0.05 then
						p.Size = Vector3.new(0.09, 0.09, len)
						p.CFrame = CFrame.lookAt((prev + goal) / 2, goal)
						p.Transparency = 0
					end
					prev = goal
				end
			end
		end
	end)
end

-- a lotus flower that floats and turns above the head
local function buildBloom(a, head: BasePart)
	local root = newPart({ Size = Vector3.one * 0.3, Color = C(255, 226, 110), Shape = Enum.PartType.Ball }, a.body)
	local joint = Instance.new("Weld")
	joint.Part0, joint.Part1 = head, root
	joint.Parent = root
	for ring = 1, 2 do
		local n = ring == 1 and 6 or 8
		for i = 1, n do
			attach(root, { Size = Vector3.new(0.3, 0.06, ring == 1 and 0.6 or 0.8), Color = ring == 1 and a.c2 or a.c1 }, CFrame.Angles(0, (i + ring * 0.5) / n * TAU, 0) * CFrame.Angles(ring == 1 and 0.75 or 0.3, 0, 0) * CFrame.new(0, 0, -(ring == 1 and 0.32 or 0.5)))
		end
	end
	table.insert(a.steps, function(clock)
		joint.C0 = CFrame.new(0, 1.45 + math.sin(clock * 1.8) * 0.1, 0) * CFrame.Angles(0, clock * 0.9, 0)
	end)
end

-- three tilted rings, each with a bright mote racing round it
local function buildAtom(a, n: number)
	local rings = {}
	for i = 1, n do
		local root = newPart({ Size = Vector3.one * 0.2, Transparency = 1 }, a.world, true)
		segRing(root, 3.1, 30, 0.08, 0.08, a.c2, 0.8)
		local mote = attach(root, { Size = Vector3.one * 0.5, Color = a.c1 }, CFrame.new(0, 0, 3.1))
		trail(mote, Vector3.new(0, 0.22, 0), a.c1, a.c2, 0.35)
		rings[i] = root
	end
	table.insert(a.steps, function(clock, s)
		for i, root in rings do
			local dir = i % 2 == 0 and -1 or 1
			root.CFrame = CFrame.new(s.center) * CFrame.Angles(0, i / n * TAU + clock * 0.3, 0) * CFrame.Angles(math.rad(62), 0, 0) * CFrame.Angles(0, clock * 2.4 * dir, 0)
		end
	end)
end

-- a small dragon that winds round the player: a long tapering body of overlapping scales with a fin ridge,
-- a horned head with whiskers, and a glowing tail tuft
-- a sunburst behind the shoulders: long and short rays of light that turn slowly
local function buildRays(a, torso: BasePart)
	local root = newPart({ Size = Vector3.one * 0.3, Transparency = 1 }, a.body)
	local joint = Instance.new("Weld")
	joint.Part0, joint.Part1 = torso, root
	joint.Parent = root
	for i = 1, 16 do
		local len = i % 2 == 0 and 4.4 or 2.8
		attach(root, { Size = Vector3.new(i % 2 == 0 and 0.3 or 0.2, len, 0.06), Color = i % 2 == 0 and a.c1 or a.c2, Transparency = 0.6 }, CFrame.Angles(0, 0, i / 16 * TAU) * CFrame.new(0, 1.7 + len / 2, 0))
	end
	table.insert(a.steps, function(clock)
		joint.C0 = CFrame.new(0, 0.6, 1.9) * CFrame.Angles(0, 0, clock * 0.5) -- behind the wings
	end)
end

local function buildDragon(a, o)
	local base = a
	a = { c1 = o.c1 or base.c1, c2 = o.c2 or base.c2, world = base.world, steps = base.steps }
	local gold, dark = a.c1, a.c1:Lerp(C(110, 40, 0), 0.45)
	local segs = {}
	local head = newPart({ Size = Vector3.new(1.25, 1.05, 1.6), Color = gold, Material = Enum.Material.SmoothPlastic }, a.world, true)
	attach(head, { Size = Vector3.new(0.9, 0.55, 1.1), Color = gold:Lerp(C(255, 255, 255), 0.3), Material = Enum.Material.SmoothPlastic }, CFrame.new(0, -0.02, -1.25))
	attach(head, { Size = Vector3.new(0.8, 0.2, 1.0), Color = dark, Material = Enum.Material.SmoothPlastic }, CFrame.new(0, -0.5, -1.1) * CFrame.Angles(0.22, 0, 0))
	attach(head, { Size = Vector3.new(1.5, 0.75, 0.2), Color = a.c2, Transparency = 0.1 }, CFrame.new(0, 0.15, 0.85))
	for _, side in { 1, -1 } do
		attach(head, { Shape = Enum.PartType.Ball, Size = Vector3.one * 0.38, Color = a.c2 }, CFrame.new(side * 0.54, 0.25, -0.6))
		attach(head, { Size = Vector3.new(0.18, 0.18, 1.5), Color = C(255, 250, 235), Material = Enum.Material.SmoothPlastic }, CFrame.new(side * 0.42, 0.85, 0.6) * CFrame.Angles(0.55, side * 0.3, 0))
		attach(head, { Size = Vector3.new(0.07, 0.07, 2.0), Color = a.c2 }, CFrame.new(side * 0.66, -0.15, -1.6) * CFrame.Angles(0.15, side * 1.0, 0))
	end
	emitter(head, { Color = ColorSequence.new(a.c2, a.c1), Rate = 12, Lifetime = NumberRange.new(0.3, 0.6), Speed = NumberRange.new(0.5, 2), Size = seq(0, 0.45, 1, 0), SpreadAngle = Vector2.new(180, 180) })
	segs[1] = head
	local N = 17
	for i = 2, N do
		local k = (i - 2) / (N - 2)
		local w = 0.95 - k * 0.75
		local p = newPart({ Size = Vector3.new(w, w * 0.9, 0.95), Color = i % 2 == 0 and gold or dark, Material = Enum.Material.SmoothPlastic }, a.world, true)
		attach(p, { Size = Vector3.new(w * 0.55, 0.08, 0.9), Color = a.c2 }, CFrame.new(0, -w * 0.45, 0)) -- glowing belly
		if i % 2 == 0 and i < N - 1 then
			attach(p, { Size = Vector3.new(0.08, w * 0.7, w * 0.7), Color = a.c2 }, CFrame.new(0, w * 0.55, 0) * CFrame.Angles(math.pi / 4, 0, 0)) -- ridge fin
		end
		if i == N then
			for j = -1, 1 do
				attach(p, { Size = Vector3.new(0.1, 0.1, 1.1), Color = a.c2 }, CFrame.Angles(j * 0.4, 0, 0) * CFrame.new(0, 0, 0.8))
			end
		end
		segs[i] = p
	end
	local function at(u: number, center: Vector3)
		local r = o.r or 3.4
		return center + Vector3.new(math.cos(u) * r, (o.y or 1.0) + math.sin(u * 2) * (o.sway or 1.2), math.sin(u) * r)
	end
	table.insert(a.steps, function(clock, s)
		for i, p in segs do
			local u = clock * 1.7 - (i - 1) * 0.17 + (o.phase or 0)
			local pos = at(u, s.center)
			p.CFrame = CFrame.lookAt(pos, at(u + 0.1, s.center))
		end
	end)
end

-- a great crescent moon behind the head that rocks gently, with three stars hanging off its points
local function buildMoon(a, head: BasePart)
	local root = newPart({ Size = Vector3.one * 0.3, Transparency = 1 }, a.body)
	local joint = Instance.new("Weld")
	joint.Part0, joint.Part1 = head, root
	joint.Parent = root
	local n, R = 14, 2.1
	for i = 0, n - 1 do
		local u = (i + 0.5) / n
		local ang = math.rad(-150) + u * math.rad(300)
		local thick = 0.2 + math.sin(u * math.pi) * 0.5 -- fat in the middle, sharp at the horns
		attach(root, { Size = Vector3.new(thick, R * math.rad(300) / n * 1.15, 0.12), Color = i % 2 == 0 and a.c2 or a.c2:Lerp(C(255, 255, 255), 0.4) }, CFrame.new(math.cos(ang) * R, math.sin(ang) * R, 0) * CFrame.Angles(0, 0, ang))
	end
	for j = 1, 3 do
		attach(root, { Size = Vector3.new(0.12, 0.6, 0.12), Color = C(255, 255, 255) }, CFrame.new(-0.6 + j * 0.4, -R - 0.4 - (j % 2) * 0.3, 0))
	end
	table.insert(a.steps, function(clock)
		joint.C0 = CFrame.new(0, 0.6, 1.4) * CFrame.Angles(0, 0, math.sin(clock * 0.8) * 0.15)
	end)
end

-- dark void flames licking up round the feet
local function buildVoidfire(a)
	local list = {}
	for i = 1, 5 do
		local p = newPart({ Size = Vector3.one * 0.3, Transparency = 1 }, a.world, true)
		emitter(p, { Texture = FIRE, Color = ColorSequence.new(a.c1, C(40, 10, 70)), Rate = 14, Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(2, 4), Size = seq(0, 1.1, 1, 0), Acceleration = Vector3.new(0, 3, 0), LightEmission = 0.4 })
		list[i] = { part = p, phase = i / 5 * TAU }
	end
	table.insert(a.steps, function(clock, s)
		for _, it in list do
			local ang = it.phase + clock * 0.6
			it.part.CFrame = CFrame.new(s.ground + Vector3.new(math.cos(ang) * 2.4, 0.2, math.sin(ang) * 2.4))
		end
	end)
end

-- an open lotus throne under the feet: two rings of big petals that follow the ground and turn slowly
local function buildThrone(a)
	local root = newPart({ Size = Vector3.one * 0.3, Transparency = 1 }, a.world, true)
	for ring = 1, 2 do
		local n = ring == 1 and 8 or 10
		local len = ring == 1 and 1.6 or 2.3
		for i = 1, n do
			attach(root, { Size = Vector3.new(0.9, 0.08, len), Color = ring == 1 and a.c2 or a.c1, Transparency = 0.15, Material = Enum.Material.Neon }, CFrame.Angles(0, (i + ring * 0.5) / n * TAU, 0) * CFrame.new(0, 0, -(ring == 1 and 1.0 or 1.7)) * CFrame.Angles(ring == 1 and -0.6 or -0.25, 0, 0) * CFrame.new(0, 0, -len / 2))
		end
	end
	table.insert(a.steps, function(clock, s)
		root.CFrame = CFrame.new(s.ground + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, clock * 0.25, 0)
	end)
end

-- ============================================================ apply / clear
local live: { [Model]: any } = {}

function Aura.clear(char: Model)
	local a = live[char]
	if a then
		a.world:Destroy()
		a.body:Destroy()
		for _, o in a.extra do
			o:Destroy()
		end
		live[char] = nil
	end
end

function Aura.apply(char: Model, id: string?)
	Aura.clear(char)
	local def = id and Util.byId(Config.auras, id)
	local hrp = char:FindFirstChild("HumanoidRootPart")
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	local head = char:FindFirstChild("Head")
	if not def or not hrp or not torso or not head then
		return
	end
	local spec = SPEC[def.id] or {}
	local el = Config.elements[def.element]
	local world = Instance.new("Folder")
	world.Name = "Aura"
	world.Parent = fx
	local body = Instance.new("Model")
	body.Name = "AuraGear"
	body.Parent = char
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char, fx }
	local a = { def = def, spec = spec, t = def.tier, c1 = spec.c1 or el.c1, c2 = spec.c2 or el.c2, world = world, body = body, extra = {}, steps = {}, params = params }
	live[char] = a

	buildFlame(a, hrp)
	buildGround(a)
	if spec.orbit then
		buildOrbit(a, spec.orbit)
	end
	if spec.ribbons then
		buildRibbons(a, spec.ribbons)
	end
	if spec.rays then
		buildRays(a, torso)
	end
	if spec.wings then
		buildWings(a, torso, spec.wings, spec.wingScale)
	end
	if spec.wings2 then
		buildWings(a, torso, spec.wings, spec.wings2, -0.7) -- a second, lower pair
	end
	if spec.moon then
		buildMoon(a, head)
	end
	if spec.voidfire then
		buildVoidfire(a)
	end
	if spec.throne then
		buildThrone(a)
	end
	if spec.horns then
		buildHorns(a, head)
	end
	if spec.halo then
		buildHalo(a, head, spec.halo)
	end
	if spec.bloom then
		buildBloom(a, head)
	end
	if spec.arcs then
		buildArcs(a, spec.arcs)
	end
	if spec.atom then
		buildAtom(a, spec.atom)
	end
	for _, o in spec.dragons or {} do
		buildDragon(a, o)
	end
	if a.t >= 2 then
		local l = Instance.new("PointLight")
		l.Name = "AuraLight"
		l.Color, l.Range, l.Brightness, l.Shadows = a.c1, 8 + a.t, 0.25 + a.t * 0.05, false
		l.Parent = torso
		table.insert(a.extra, l)
	end
	if a.t >= 4 then
		local h = Instance.new("Highlight")
		h.Name = "AuraRim"
		h.OutlineColor = a.c1
		h.FillTransparency, h.OutlineTransparency = 1, 0.1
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
			Aura.clear(char)
			continue
		end
		local near = cam and (cam.CFrame.Position - hrp.Position).Magnitude < 170
		local want = near and fx or nil
		if a.world.Parent ~= want then
			a.world.Parent = want
		end
		if not near then
			continue
		end
		-- the circle sits on whatever is under the player, so it stays on the floor during a jump
		local hit = workspace:Raycast(hrp.Position, Vector3.new(0, -40, 0), a.params)
		local s = {
			base = hrp.CFrame,
			center = hrp.Position,
			ground = hit and (hit.Position + Vector3.new(0, 0.28, 0)) or (hrp.Position - Vector3.new(0, 2.9, 0)),
		}
		for _, step in a.steps do
			step(clock, s)
		end
	end
end)

return Aura
