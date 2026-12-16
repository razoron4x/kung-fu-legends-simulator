-- Tiny polished helper pets. Models are built from primitives with welded details (eyes with shine, ears, tails,
-- wings, horns), then follow their owner with springy motion, blink, hop on strikes and send Chi sparks.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

local Pets = {}
local C = Color3.fromRGB
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"

local folder = Instance.new("Folder")
folder.Name = "PetsFx"
folder.Parent = workspace

local function part(props, parent)
	local p = Instance.new("Part")
	p.Anchored = false
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		p[k] = v
	end
	p.Parent = parent
	return p
end

-- ============================================================ models
-- Returns model, anim table { ears = {weld...}, tail = {weld...}, eyes = {part...}, wings = {...}, root = part }
-- v34 pets: a signature piece on each one, so no two share a look and the rarer ones carry more
-- (crowns, halos, sun discs, orbiting stars). Kinds are built at the end of Pets.build.
local DECOR = {
	moon_bunny = { "crescent" },
	spore_owl = { "moonhalo", "spots" },
	astral_fox = { "startips", "gem" },
	nebula_kirin = { "nebula", "horn" },
	starlight_phoenix = { "crest", "orbit" },
	cosmic_dragon = { "crown", "orbit", "spikes" },
	moonwell_spirit = { "crescent", "orbit", "halo" },
	lotus_koi = { "lotus" },
	dawn_crane = { "sun" },
	void_panda = { "lotus", "voidring" },
	sun_kirin = { "sun", "horn" },
	eclipse_fox = { "eclipse", "startips", "crown" },
	heaven_phoenix = { "halo", "crest", "sun", "orbit" },
	sun_emperor_dragon = { "suncrown", "sun", "halo", "orbit", "spikes" },
}

function Pets.build(def, scale: number?)
	-- Divine pets are a little bigger and the Transcendent one bigger still
	local s = (scale or 1) * ((def.rarity or 1) >= 9 and 1.3 or (def.rarity or 1) >= 8 and 1.12 or 1)
	local m = Instance.new("Model")
	m.Name = def.id
	local c1, c2 = def.c1, def.c2
	local shape = def.shape
	local anim = { ears = {}, tails = {}, eyes = {}, wings = {}, bobAmp = 0.35 }

	local rootSize = (shape == "wisp" or shape == "koi") and 1.3 or 1.5
	local root = part({ Name = "Root", Shape = Enum.PartType.Ball, Size = Vector3.one * rootSize * s, Color = c1, Anchored = true }, m)
	m.PrimaryPart = root
	anim.root = root
	local function attach(p, off, rot)
		local w = Instance.new("Weld")
		w.Part0, w.Part1 = root, p
		w.C0 = CFrame.new(off * s) * (rot or CFrame.identity)
		w.Parent = root
		return w
	end
	local function ball(size, off, color, mat)
		local p = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * size * s, Color = color, Material = mat or Enum.Material.SmoothPlastic }, m)
		return p, attach(p, off)
	end
	local function block(size, off, color, rot, mat)
		local p = part({ Size = size * s, Color = color, Material = mat or Enum.Material.SmoothPlastic }, m)
		return p, attach(p, off, rot)
	end

	-- head
	local headSize = (shape == "wisp" or shape == "koi") and 0 or 1.2
	local headY = 0.95
	if headSize > 0 then
		local head = ball(headSize, Vector3.new(0, headY, -0.12), c1)
		head.Name = "Head"
	end
	local face = Vector3.new(0, headY, -0.12)
	-- belly patch
	if shape ~= "wisp" and shape ~= "koi" then
		ball(1.0, Vector3.new(0, -0.1, -0.35), c2).Transparency = 0.05
	end
	-- eyes (black bead + shine)
	if shape ~= "wisp" and shape ~= "koi" then
		for _, x in { -0.28, 0.28 } do
			local e = ball(0.28, face + Vector3.new(x, 0.05, -0.5), C(20, 14, 28))
			ball(0.1, face + Vector3.new(x + 0.05, 0.14, -0.62), C(255, 255, 255), Enum.Material.Neon)
			table.insert(anim.eyes, e)
		end
		ball(0.14, face + Vector3.new(0, -0.14, -0.58), shape == "panda" and C(30, 30, 40) or C(255, 140, 150))
	else
		for _, x in { -0.2, 0.2 } do
			local e = ball(0.26, Vector3.new(x, 0.1, -0.58), C(20, 14, 28))
			ball(0.09, Vector3.new(x + 0.04, 0.17, -0.7), C(255, 255, 255), Enum.Material.Neon)
			table.insert(anim.eyes, e)
		end
	end

	local function ear(x, h, w, tilt, color)
		local p, wd = block(Vector3.new(w, h, 0.22), face + Vector3.new(x, 0.55 + h * 0.3, 0), color, CFrame.Angles(0, 0, tilt))
		table.insert(anim.ears, { weld = wd, base = wd.C0, side = x > 0 and 1 or -1 })
		return p
	end
	local function tail(size, off, color, shapeType)
		local p = ball(size, off, color)
		local wd = p:FindFirstChildOfClass("Weld") or root:FindFirstChildWhichIsA("Weld")
		return p
	end

	if shape == "bunny" then
		for _, x in { -0.3, 0.3 } do
			ear(x, 1.5, 0.38, x * -0.35, c1)
			block(Vector3.new(0.2, 1.0, 0.1), face + Vector3.new(x, 1.0, -0.08), c2, CFrame.Angles(0, 0, x * -0.35))
		end
		ball(0.5, Vector3.new(0, -0.1, 0.72), C(255, 255, 255))
	elseif shape == "fox" or shape == "fox9" then
		for _, x in { -0.4, 0.4 } do
			ear(x, 0.7, 0.4, x * -0.5, c1)
			ear(x, 0.38, 0.22, x * -0.5, c2).Transparency = 0
		end
		local count = shape == "fox9" and 9 or 1
		for i = 1, count do
			local ang = count == 1 and 0 or (i - 5) / 8 * 2.2
			local p, wd = ball(0.95, Vector3.new(math.sin(ang) * 0.9, 0.1 + math.abs(ang) * 0.1, 0.8 + math.cos(ang) * 0.1), i % 2 == 0 and c2 or c1)
			p.Size = Vector3.new(0.5, 0.5, 1.35) * s
			wd.C0 = CFrame.new(Vector3.new(math.sin(ang) * 0.75, 0.15 + math.abs(ang) * 0.15, 0.85) * s) * CFrame.Angles(-0.4, ang * 0.9, 0)
			table.insert(anim.tails, { weld = wd, base = wd.C0, phase = i })
		end
		if shape == "fox9" then
			anim.glow = true
		end
	elseif shape == "tanuki" then
		for _, x in { -0.45, 0.45 } do
			ball(0.45, face + Vector3.new(x, 0.62, 0.05), c2)
		end
		ball(0.7, face + Vector3.new(0, -0.05, -0.38), c2).Transparency = 0.35
		local p, wd = ball(0.7, Vector3.new(0, 0.1, 0.8), c1)
		p.Size = Vector3.new(0.5, 0.5, 1.2) * s
		table.insert(anim.tails, { weld = wd, base = wd.C0, phase = 0 })
	elseif shape == "owl" then
		for _, x in { -0.42, 0.42 } do
			block(Vector3.new(0.3, 0.5, 0.3), face + Vector3.new(x, 0.7, 0), c2, CFrame.Angles(0, 0, x * -1.2))
			ball(0.6, face + Vector3.new(x * 0.65, 0.1, -0.35), C(255, 245, 210))
		end
		for _, x in { -1, 1 } do
			local p, wd = block(Vector3.new(0.18, 0.9, 0.9), Vector3.new(x * 0.82, 0, 0.1), c2, CFrame.Angles(0, 0, x * 0.35))
			table.insert(anim.wings, { weld = wd, base = wd.C0, side = x })
		end
		anim.bobAmp = 0.5
	elseif shape == "panda" then
		for _, x in { -0.5, 0.5 } do
			ball(0.5, face + Vector3.new(x, 0.55, 0.08), c2)
			ball(0.32, face + Vector3.new(x * 0.62, 0.06, -0.52), c2).Transparency = 0.0
		end
		for _, x in { -0.5, 0.5 } do
			ball(0.5, Vector3.new(x, -0.45, -0.1), c2)
		end
		ball(0.34, Vector3.new(0, -0.05, 0.78), C(255, 255, 255))
		block(Vector3.new(0.12, 1.3, 0.12), Vector3.new(0.9, 0.1, -0.5), C(110, 170, 70), CFrame.Angles(0, 0, 0.3))
	elseif shape == "wisp" then
		for i = 1, 3 do
			local p, wd = ball(0.9 - i * 0.18, Vector3.new(0, -0.55 - i * 0.28, 0.1 + i * 0.12), c1)
			p.Transparency = 0.15 * i
			p.Material = Enum.Material.Neon
			table.insert(anim.tails, { weld = wd, base = wd.C0, phase = i })
		end
		root.Material = Enum.Material.Neon
		root.Transparency = 0.12
		anim.bobAmp = 0.55
	elseif shape == "dragon" or shape == "kirin" then
		for _, x in { -1, 1 } do
			block(Vector3.new(0.18, 0.7, 0.18), face + Vector3.new(x * 0.4, 0.75, 0.05), c2, CFrame.Angles(0.4, 0, x * -0.25))
		end
		if shape == "dragon" then
			for _, x in { -1, 1 } do
				local p, wd = block(Vector3.new(0.12, 0.9, 1.2), Vector3.new(x * 0.82, 0.25, 0.1), c2, CFrame.Angles(0, 0, x * 0.5))
				p.Material = Enum.Material.Neon
				p.Transparency = 0.3
				table.insert(anim.wings, { weld = wd, base = wd.C0, side = x })
			end
			for i = 1, 4 do
				local p, wd = ball(0.65 - i * 0.1, Vector3.new(0, 0.05 - i * 0.05, 0.55 + i * 0.5), i % 2 == 0 and c2 or c1)
				table.insert(anim.tails, { weld = wd, base = wd.C0, phase = i })
			end
		else
			ball(0.28, face + Vector3.new(0, 0.05, -0.58), c2).Material = Enum.Material.Neon
			for i = 1, 3 do
				local p, wd = ball(0.55 - i * 0.08, Vector3.new(0, 0.2 + i * 0.12, 0.6 + i * 0.35), c2)
				p.Material = Enum.Material.Neon
				table.insert(anim.tails, { weld = wd, base = wd.C0, phase = i })
			end
			for _, z in { -0.5, 0.5 } do
				ball(0.42, Vector3.new(-0.55, -0.55, z * 0.9), c2)
				ball(0.42, Vector3.new(0.55, -0.55, z * 0.9), c2)
			end
		end
		anim.glow = true
	elseif shape == "bird" then
		for _, x in { -1, 1 } do
			local p, wd = block(Vector3.new(0.14, 1.6, 1.0), Vector3.new(x * 0.9, 0.2, 0.15), c2, CFrame.Angles(0, 0, x * 0.7))
			p.Material = Enum.Material.Neon
			table.insert(anim.wings, { weld = wd, base = wd.C0, side = x })
		end
		block(Vector3.new(0.2, 0.2, 0.5), face + Vector3.new(0, -0.1, -0.7), C(255, 200, 60), nil)
		for i = 1, 4 do
			local p, wd = block(Vector3.new(0.14, 0.14, 1.2 + i * 0.3), Vector3.new((i - 2.5) * 0.28, 0.1, 1.0 + i * 0.15), i % 2 == 0 and c2 or c1, CFrame.Angles(0, (i - 2.5) * 0.12, 0), Enum.Material.Neon)
			table.insert(anim.tails, { weld = wd, base = wd.C0, phase = i })
		end
		anim.glow = true
		anim.bobAmp = 0.6
	elseif shape == "koi" then
		-- a floating koi: long body, flowing tail fin, side fins and whiskers
		root.Size = Vector3.new(1.1, 1.0, 2.0) * s
		root.Shape = Enum.PartType.Block
		ball(1.15, Vector3.new(0, 0, -0.55), c1)
		for _, x in { -1, 1 } do
			block(Vector3.new(0.5, 0.06, 0.4), Vector3.new(x * 0.65, -0.25, -0.2), c2, CFrame.Angles(0, 0, x * -0.5), Enum.Material.Neon)
			block(Vector3.new(0.05, 0.05, 0.7), Vector3.new(x * 0.3, -0.1, -1.4), c2, CFrame.Angles(0.3, x * 0.4, 0), Enum.Material.Neon)
		end
		block(Vector3.new(0.08, 0.5, 0.9), Vector3.new(0, 0.6, 0.1), c2, nil, Enum.Material.Neon) -- dorsal fin
		for i = 1, 3 do
			local p, wd = block(Vector3.new(0.1, 0.9 - i * 0.15, 0.6), Vector3.new(0, 0, 0.95 + i * 0.32), i % 2 == 0 and c1 or c2, CFrame.Angles(0, 0, 0), Enum.Material.Neon)
			table.insert(anim.tails, { weld = wd, base = wd.C0, phase = i })
		end
		for i = 1, 4 do
			ball(0.32, Vector3.new((i % 2 == 0 and 0.35 or -0.35), 0.28, -0.3 + i * 0.3), C(255, 120, 60)) -- koi spots
		end
		anim.glow = true
		anim.bobAmp = 0.5
	elseif shape == "crane" then
		-- a tall crane: long neck, red crown, wide wings and long legs
		block(Vector3.new(0.3, 1.1, 0.3), Vector3.new(0, 0.55, -0.35), c1, CFrame.Angles(-0.35, 0, 0))
		ball(0.4, face + Vector3.new(0, 0.6, -0.1), C(230, 40, 50))
		block(Vector3.new(0.12, 0.12, 0.8), face + Vector3.new(0, -0.05, -0.85), C(255, 200, 60), nil)
		for _, x in { -1, 1 } do
			local p, wd = block(Vector3.new(0.12, 2.0, 1.1), Vector3.new(x * 1.0, 0.25, 0.2), c1, CFrame.Angles(0, 0, x * 0.85))
			block(Vector3.new(0.14, 0.7, 1.1), Vector3.new(x * 1.7, 0.95, 0.2), C(30, 30, 40), CFrame.Angles(0, 0, x * 0.85))
			table.insert(anim.wings, { weld = wd, base = wd.C0, side = x })
			block(Vector3.new(0.1, 1.2, 0.1), Vector3.new(x * 0.25, -1.2, 0), C(60, 50, 50), nil)
		end
		for i = 1, 3 do
			local p, wd = block(Vector3.new(0.14, 0.14, 1.0 + i * 0.2), Vector3.new((i - 2) * 0.22, 0.1, 0.95), c2, CFrame.Angles(0.2, (i - 2) * 0.2, 0), Enum.Material.Neon)
			table.insert(anim.tails, { weld = wd, base = wd.C0, phase = i })
		end
		anim.glow = true
		anim.bobAmp = 0.55
	end

	-- ===== signature pieces (v34 pets)
	local gold, white, neon = C(255, 214, 90), C(255, 255, 255), Enum.Material.Neon
	local top = Vector3.new(0, headSize > 0 and headY + 0.75 or 0.85, -0.12)
	local function ringOf(center: Vector3, r: number, n: number, color: Color3, tilt: number?)
		for i = 1, n do
			local a = i / n * math.pi * 2
			block(Vector3.new(0.1, 0.1, r * 6.4 / n), center + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r), color, CFrame.Angles(tilt or 0, -a, 0), neon)
		end
	end
	for _, kind in DECOR[def.id] or {} do
		if kind == "crescent" then
			for i = 0, 6 do
				local a = math.rad(-120) + i / 6 * math.rad(240)
				block(Vector3.new(0.16 + math.sin(i / 6 * math.pi) * 0.18, 0.3, 0.1), top + Vector3.new(math.cos(a) * 0.5, 0.5 + math.sin(a) * 0.5, 0.25), c2, CFrame.Angles(0, 0, a), neon)
			end
		elseif kind == "moonhalo" or kind == "halo" then
			ringOf(top + Vector3.new(0, 0.35, 0), 0.6, 12, kind == "halo" and gold or c2)
		elseif kind == "spots" then
			for i = 1, 6 do
				local a = i / 6 * math.pi * 2
				ball(0.22, Vector3.new(math.cos(a) * 0.72, 0.1 + math.sin(a * 2) * 0.2, math.sin(a) * 0.72), c2, neon)
			end
		elseif kind == "startips" then
			for _, t in anim.tails do
				local p = t.weld.Part1
				local tip = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.32 * s, Color = white, Material = neon }, m)
				local w = Instance.new("Weld")
				w.Part0, w.Part1, w.C0 = p, tip, CFrame.new(0, 0, p.Size.Z * 0.5)
				w.Parent = p
			end
		elseif kind == "gem" then
			block(Vector3.new(0.3, 0.3, 0.3), face + Vector3.new(0, 0.42, -0.55), c2, CFrame.Angles(0.6, 0.6, 0), Enum.Material.Glass)
		elseif kind == "nebula" then
			for i = 1, 5 do
				local p = ball(0.6, Vector3.new(math.sin(i * 1.3) * 0.7, 0.2 + math.cos(i * 1.7) * 0.4, 0.3 + math.cos(i) * 0.4), i % 2 == 0 and c1 or c2, neon)
				p.Transparency = 0.5
			end
		elseif kind == "horn" then
			block(Vector3.new(0.14, 0.75, 0.14), face + Vector3.new(0, 0.85, -0.25), gold, CFrame.Angles(-0.4, 0, 0), neon)
		elseif kind == "crest" then
			for i = -2, 2 do
				block(Vector3.new(0.1, 0.7 - math.abs(i) * 0.12, 0.1), top + Vector3.new(i * 0.12, 0.1, 0.1), i % 2 == 0 and c2 or gold, CFrame.Angles(-0.4, 0, i * 0.25), neon)
			end
		elseif kind == "orbit" then
			for i = 1, 3 do
				local a = i / 3 * math.pi * 2
				local p = ball(0.26, Vector3.new(math.cos(a) * 1.35, 0.4, math.sin(a) * 1.35), i == 1 and white or c2, neon)
				p.Name = "Orbit"
			end
			anim.orbit = true
		elseif kind == "crown" or kind == "suncrown" then
			ringOf(top, 0.42, 10, gold)
			for i = 1, 5 do
				local a = i / 5 * math.pi * 2
				block(Vector3.new(0.1, kind == "suncrown" and 0.55 or 0.4, 0.1), top + Vector3.new(math.cos(a) * 0.42, 0.22, math.sin(a) * 0.42), gold, nil, neon)
			end
			if kind == "suncrown" then
				ball(0.3, top + Vector3.new(0, 0.2, -0.42), C(255, 120, 60), neon)
			end
		elseif kind == "spikes" then
			for i = 1, 4 do
				block(Vector3.new(0.1, 0.5, 0.3), Vector3.new(0, 0.7, 0.1 + i * 0.3), c2, CFrame.Angles(-0.5, 0, 0), neon)
			end
		elseif kind == "lotus" then
			for i = 1, 8 do
				local a = i / 8 * math.pi * 2
				block(Vector3.new(0.34, 0.06, 0.6), Vector3.new(math.cos(a) * 0.75, -0.95, math.sin(a) * 0.75), i % 2 == 0 and C(255, 170, 200) or C(255, 236, 160), CFrame.Angles(0, -a + math.pi / 2, 0) * CFrame.Angles(-0.35, 0, 0))
			end
		elseif kind == "voidring" then
			ringOf(Vector3.new(0, 0.1, 0), 1.25, 14, c2, 0.3)
		elseif kind == "sun" then
			-- a sun disc with rays behind the body
			local back = Vector3.new(0, 0.7, 0.9)
			ball(0.8, back, gold, neon).Transparency = 0.15
			for i = 1, 10 do
				local a = i / 10 * math.pi * 2
				block(Vector3.new(0.08, i % 2 == 0 and 0.55 or 0.35, 0.05), back + Vector3.new(math.cos(a) * 0.65, math.sin(a) * 0.65, 0.05), white, CFrame.Angles(0, 0, a - math.pi / 2), neon)
			end
		elseif kind == "eclipse" then
			local back = Vector3.new(0, 0.8, 0.85)
			ball(0.95, back, c2, neon).Transparency = 0.1
			ball(0.8, back + Vector3.new(0, 0, -0.08), C(10, 6, 20))
		end
	end
	return m, anim
end

-- ============================================================ following
-- welds do not move parts inside a ViewportFrame, so previews place every part by hand
function Pets.pose(model: Model, cf: CFrame?)
	model.PrimaryPart.CFrame = cf or CFrame.Angles(0, math.pi, 0)
	for _ = 1, 3 do
		for _, w in model:GetDescendants() do
			if w:IsA("Weld") and w.Part0 and w.Part1 then
				w.Part1.CFrame = w.Part0.CFrame * w.C0 * w.C1:Inverse()
			end
		end
	end
end

local owners: { [Player]: any } = {} -- player -> { list of {def, model, anim, pos, vel}, key }

local SLOTS = {
	Vector3.new(-3.2, 0, 3.2), Vector3.new(3.2, 0, 3.2), Vector3.new(0, 0, 5.8),
	Vector3.new(-5.4, 0, 5.8), Vector3.new(5.4, 0, 5.8), Vector3.new(0, 0, 9),
}

local function rarityFx(model, def)
	local col = Config.rarity[def.rarity].color
	local root = model.PrimaryPart
	local e = Instance.new("ParticleEmitter")
	e.Texture = SPARK
	e.Color = ColorSequence.new(col, C(255, 255, 255))
	e.LightEmission = 1
	e.Rate = 2 + def.rarity * 2
	e.Lifetime = NumberRange.new(0.6, 1.2)
	e.Speed = NumberRange.new(0.5, 1.5)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new(0.1, 1)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Parent = root
	if def.rarity >= 5 then
		-- Legendary pets carry a small, soft aura that stays close to the body so a full team never hides the screen
		local a = Instance.new("ParticleEmitter")
		a.Name = "LegendAura"
		a.Texture = SPARK
		a.Color = ColorSequence.new(col:Lerp(C(255, 255, 255), 0.3), col)
		a.LightEmission = 0.9
		a.Rate = 5
		a.Lifetime = NumberRange.new(0.7, 1)
		a.Speed = NumberRange.new(0, 0.2)
		a.LockedToPart = true
		a.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.3), NumberSequenceKeypoint.new(1, 2) })
		a.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.72), NumberSequenceKeypoint.new(1, 1) })
		a.Parent = root
	end
	if def.rarity >= 6 then
		-- Mythic and Ultra Mythic: a low shadow haze with lightning crackling through it, kept close to the body
		local sh = Instance.new("ParticleEmitter")
		sh.Name = "ShadowHaze"
		sh.Texture = "rbxasset://textures/particles/smoke_main.dds"
		sh.Color = ColorSequence.new(C(30, 14, 50), C(10, 6, 20))
		sh.LightEmission = 0
		sh.Rate = def.rarity >= 7 and 9 or 6
		sh.Lifetime = NumberRange.new(0.8, 1.3)
		sh.Speed = NumberRange.new(0.2, 0.8)
		sh.SpreadAngle = Vector2.new(180, 180)
		sh.RotSpeed = NumberRange.new(-40, 40)
		sh.LockedToPart = true
		sh.ZOffset = -1
		sh.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.1), NumberSequenceKeypoint.new(1, 2.2) })
		sh.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(1, 1) })
		sh.Parent = root
		local bolt = Instance.new("ParticleEmitter")
		bolt.Name = "ShadowBolts"
		bolt.Texture = SPARK
		bolt.Color = ColorSequence.new(C(255, 255, 255), col)
		bolt.LightEmission = 1
		bolt.Rate = def.rarity >= 7 and 22 or 13
		bolt.Lifetime = NumberRange.new(0.08, 0.2)
		bolt.Speed = NumberRange.new(7, 13)
		bolt.SpreadAngle = Vector2.new(180, 180)
		bolt.Orientation = Enum.ParticleOrientation.VelocityParallel
		bolt.Squash = NumberSequence.new(2.6)
		bolt.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 0.1) })
		bolt.Transparency = NumberSequence.new(0, 0.6)
		bolt.Parent = root
	end
	if def.rarity >= 4 then
		local l = Instance.new("PointLight")
		l.Color = col
		l.Range = 7 + def.rarity
		l.Brightness = 0.8
		l.Shadows = false
		l.Parent = root
	end
end

local function rebuild(player: Player)
	local o = owners[player]
	if o then
		for _, p in o.list do
			p.model:Destroy()
		end
	end
	o = { list = {}, key = player:GetAttribute("pets") or "" }
	owners[player] = o
	local i = 0
	-- only the strongest pets are drawn (one per follow slot); the rest stay equipped, so their bonuses
	-- still count, but are not shown. Keeps the formation tidy and the game lighter.
	local shown = {}
	for token in string.gmatch(o.key, "[^,]+") do
		local id, evoText = string.match(token, "^([^:]+):?(%d*)$")
		local d = Config.petById[id]
		if d then
			table.insert(shown, { token = token, power = d.boost * (1 + (tonumber(evoText) or 0)) })
		end
	end
	if #shown > #SLOTS then
		table.sort(shown, function(a, b) return a.power > b.power end)
		for n = #shown, #SLOTS + 1, -1 do
			shown[n] = nil
		end
	end
	for _, entry in shown do
		local token = entry.token
		local id, evoText = string.match(token, "^([^:]+):?(%d*)$")
		local def = Config.petById[id]
		if def then
			i += 1
			local evo = tonumber(evoText) or 0
			-- evolved pets are a little bigger and glow in their form's colour
			local model, anim = Pets.build(def, 0.7 * (1 + evo * 0.14))
			rarityFx(model, def)
			if evo > 0 then
				local col = Config.EVOS[evo].col
				local glow = Instance.new("ParticleEmitter")
				glow.Texture = SPARK
				glow.Color = ColorSequence.new(col, C(255, 255, 255))
				glow.LightEmission = 1
				glow.Rate = 6 + evo * 5
				glow.Lifetime = NumberRange.new(0.5, 1)
				glow.Speed = NumberRange.new(1, 2.5)
				glow.SpreadAngle = Vector2.new(180, 180)
				glow.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5 + evo * 0.15), NumberSequenceKeypoint.new(1, 0) })
				glow.Parent = model.PrimaryPart
				local hl = Instance.new("Highlight")
				hl.FillTransparency = 1
				hl.OutlineColor = col
				hl.OutlineTransparency = 0.15
				hl.DepthMode = Enum.HighlightDepthMode.Occluded
				hl.Parent = model
			end
			model.Parent = folder
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local start = hrp and (hrp.Position + Vector3.new(0, 1, 0)) or Vector3.zero
			table.insert(o.list, { def = def, model = model, anim = anim, pos = start, vel = Vector3.zero, slot = i, hop = 0, snap = true, blink = os.clock() + math.random() * 3 })
		end
	end
end

function Pets.hop(player: Player)
	local o = owners[player]
	if o then
		for _, p in o.list do
			p.hop = 1
		end
	end
end

-- Pets fight alongside their owner: on each strike the next pet in line darts to the target, bonks it and
-- flies back to its place
function Pets.attack(player: Player, at: Vector3, onHit: ((Vector3) -> ())?)
	local o = owners[player]
	if not o or #o.list == 0 then
		return
	end
	o.turn = ((o.turn or 0) % #o.list) + 1
	local p = o.list[o.turn]
	if not p.atk then
		p.atk = { at = at, from = p.pos, t = 0, onHit = onHit }
	end
end

-- little flying chi orbs from each pet to its owner
function Pets.chiSpark(player: Player, color: Color3)
	local o = owners[player]
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not o or not hrp then
		return
	end
	for _, p in o.list do
		local orb = part({ Anchored = true, Shape = Enum.PartType.Ball, Size = Vector3.one * 0.5, Color = color, Material = Enum.Material.Neon }, folder)
		local a, b = p.model.PrimaryPart.Position, hrp.Position
		orb.Position = a
		local t0 = os.clock()
		local conn
		conn = RunService.Heartbeat:Connect(function()
			local u = (os.clock() - t0) / 0.38
			if u >= 1 or not hrp.Parent then
				conn:Disconnect()
				orb:Destroy()
				return
			end
			local target = hrp.Position + Vector3.new(0, 0.5, 0)
			local mid = a:Lerp(target, u) + Vector3.new(0, math.sin(u * math.pi) * 2.2, 0)
			orb.Position = mid
			orb.Size = Vector3.one * (0.5 * (1 - u * 0.6))
		end)
	end
end

local clock = 0
RunService.RenderStepped:Connect(function(dt)
	clock += dt
	local cam = workspace.CurrentCamera
	for player, o in owners do
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not hrp or not player.Parent then
			if not player.Parent then
				for _, p in o.list do
					p.model:Destroy()
				end
				owners[player] = nil
			end
			continue
		end
		local near = cam and (cam.CFrame.Position - hrp.Position).Magnitude < 140
		local cf = hrp.CFrame
		local vel = hrp.AssemblyLinearVelocity
		for _, p in o.list do
			local slotOff = SLOTS[p.slot] or SLOTS[1]
			-- trail behind the owner (moving) or settle at the slot (still)
			local target = cf.Position + cf:VectorToWorldSpace(Vector3.new(slotOff.X, -1.2, slotOff.Z))
			local bob = math.sin(clock * 3 + p.slot * 1.7) * p.anim.bobAmp
			p.hop = math.max(0, p.hop - dt * 3)
			local hopY = math.sin((1 - p.hop) * math.pi) * (p.hop > 0 and 1.6 or 0)
			target += Vector3.new(0, 1.8 + bob + hopY, 0)
			if p.snap then
				p.pos, p.vel, p.snap = target, Vector3.zero, nil
			end
			local atk = p.atk
			if atk then
				-- dart out to the target and back along a small arc; the spring takes over again afterwards
				atk.t += dt
				local u = atk.t / 0.46
				if u >= 1 then
					p.atk = nil
					p.vel = Vector3.zero
				else
					local k = math.sin(u * math.pi)
					p.pos = atk.from:Lerp(target, u):Lerp(atk.at, k) + Vector3.new(0, math.max(0, math.sin(u * math.pi * 2)) * 1.6, 0)
					if u > 0.5 and atk.onHit then
						local hit = atk.onHit
						atk.onHit = nil
						hit(p.pos)
					end
				end
			else
				-- critically-damped-ish spring
				local to = target - p.pos
				p.vel += to * (60 * dt)
				p.vel *= math.exp(-9 * dt)
				p.pos += p.vel * dt
			end
			local lookAt = cf.Position + cf.LookVector * 20
			local root = p.model.PrimaryPart
			if near then
				root.CFrame = CFrame.lookAt(p.pos, Vector3.new(lookAt.X, p.pos.Y, lookAt.Z)) * CFrame.Angles(math.clamp(-vel.Y * 0.004, -0.3, 0.3) + hopY * -0.12 - (atk and math.sin(math.min(1, atk.t / 0.46) * math.pi) * 0.7 or 0), 0, math.sin(clock * 2 + p.slot) * 0.06)
				local a = p.anim
				for _, e in a.ears do
					e.weld.C0 = e.base * CFrame.Angles(math.sin(clock * 4 + p.slot) * 0.08 * e.side, 0, math.sin(clock * 3 + p.slot) * 0.1)
				end
				for _, t in a.tails do
					t.weld.C0 = t.base * CFrame.Angles(0, math.sin(clock * 5 + t.phase * 0.8) * 0.28, 0)
				end
				for _, w in a.wings do
					w.weld.C0 = w.base * CFrame.Angles(0, 0, w.side * math.sin(clock * 9 + p.slot) * 0.35)
				end
				if os.clock() > p.blink then
					p.blink = os.clock() + 2 + math.random() * 3
					for _, e in a.eyes do
						e.Size = Vector3.new(e.Size.X, e.Size.Y * 0.15, e.Size.Z)
						task.delay(0.1, function()
							if e.Parent then
								e.Size = Vector3.one * e.Size.X
							end
						end)
					end
				end
			end
		end
	end
end)

local function hook(player: Player)
	local function sync()
		local key = player:GetAttribute("pets") or ""
		local o = owners[player]
		if not o or o.key ~= key then
			rebuild(player)
		end
	end
	player:GetAttributeChangedSignal("pets"):Connect(sync)
	player.CharacterAdded:Connect(function()
		task.wait(0.5)
		rebuild(player)
	end)
	sync()
end

function Pets.start()
	for _, p in Players:GetPlayers() do
		hook(p)
	end
	Players.PlayerAdded:Connect(hook)
	Players.PlayerRemoving:Connect(function(p)
		local o = owners[p]
		if o then
			for _, x in o.list do
				x.model:Destroy()
			end
			owners[p] = nil
		end
	end)
end

return Pets
