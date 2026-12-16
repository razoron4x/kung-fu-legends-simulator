-- Skins: a full outfit worn over the avatar. Every client dresses every character it can see (like blades and
-- belts), so nothing here touches the server copy of the character. Taking a skin off puts the avatar back
-- exactly as it was. Capes, ribbons, tails, halos and orbiting pieces move every frame in one loop below.
local RunService = game:GetService("RunService")

local Skins = {}
local C = Color3.fromRGB
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local TAU = math.pi * 2
local SMOOTH = Enum.Material.SmoothPlastic
local NEON = Enum.Material.Neon

-- cloth = gi / robe, trim = armour and edging, glow = neon accents; the avatar's own head and skin tone stay
local SPEC = {
	student_gi = { cloth = C(244, 244, 238), trim = C(40, 40, 46), glow = C(255, 220, 120), sash = C(40, 40, 46), wraps = true, emblem = true },
	bamboo_wanderer = { cloth = C(70, 150, 90), trim = C(214, 190, 120), glow = C(190, 255, 160), kasa = C(214, 190, 120), sash = C(214, 190, 120), wraps = true, bracers = true, scarf = C(214, 190, 120), fx = "leaves" },
	lotus_dancer = { cloth = C(224, 70, 138), trim = C(255, 238, 246), glow = C(255, 176, 218), robe = true, sash = C(92, 28, 82), beads = C(255, 244, 250), bracers = true, scarf = C(255, 238, 246), emblem = true, fx = "petals" },
	ember_monk = { cloth = C(208, 76, 28), trim = C(52, 26, 22), glow = C(255, 206, 90), robe = true, sash = C(255, 190, 70), wraps = true, beads = C(255, 180, 80), bracers = true, pad1 = true, emblem = true, fx = "embers" },
	glacier_knight = { cloth = C(150, 200, 235), trim = C(235, 248, 255), glow = C(120, 230, 255), helm = true, crest = true, plate = true, pads = true, skirt = true, bracers = true, greaves = true, crystals = true, cape = C(90, 150, 210), capeLen = 3, emblem = true, fx = "frost", hideHair = true },
	night_phantom = { cloth = C(22, 20, 30), trim = C(120, 120, 140), glow = C(150, 255, 120), plate = true, pads = true, spikes = true, bracers = true, greaves = true, hood = true, mask = true, cape = C(16, 14, 22), capeLen = 5, runes = true, emblem = true, kunai = true, fx = "shade", hideHair = true },
	moonfire_sorcerer = { cloth = C(60, 30, 110), trim = C(255, 150, 60), glow = C(255, 120, 220), robe = true, sash = C(255, 150, 60), cape = C(40, 18, 80), capeLen = 4, hood = true, hideHair = true, crown = true, beads = C(255, 190, 120), runes = true, emblem = true, orbit = { n = 4, r = 2.7, y = 1.2, size = Vector3.one * 0.5, speed = 1.2, ball = true }, fx = "stars" },
	soul_warden = { cloth = C(16, 34, 46), trim = C(36, 96, 110), glow = C(140, 255, 235), sash = C(226, 240, 240), plate = true, pads = true, skirt = true, bracers = true, greaves = true, hood = true, halo = true, wings = true, cape = C(20, 44, 54), capeLen = 4, emblem = true, orbit = { n = 6, r = 2.9, y = 0.6, size = Vector3.new(0.26, 0.8, 0.26), speed = 1, glass = true }, fx = "void", hideHair = true },
	shadow_ninja = { cloth = C(26, 26, 34), trim = C(58, 58, 76), glow = C(235, 44, 54), hood = true, mask = true, scarf = C(220, 36, 46), wraps = true, bracers = true, kunai = true, pad1 = true, hideHair = true, fx = "shade" },
	crimson_ronin = { cloth = C(156, 26, 32), trim = C(40, 30, 32), glow = C(255, 196, 80), kasa = C(218, 184, 112), plate = true, pads = true, skirt = true, bracers = true, greaves = true, cape = C(96, 16, 22), capeLen = 3, emblem = true, hideHair = true, fx = "petals" },
	frost_monk = { cloth = C(236, 246, 255), trim = C(112, 196, 255), glow = C(170, 240, 255), robe = true, sash = C(90, 170, 240), crystals = true, beads = C(200, 240, 255), hood = true, orbit = { n = 5, r = 2.6, y = 0.4, size = Vector3.new(0.3, 0.9, 0.3), speed = 0.9, glass = true }, emblem = true, fx = "frost" },
	storm_samurai = { cloth = C(44, 40, 104), trim = C(255, 206, 80), glow = C(255, 250, 140), helm = true, crest = true, plate = true, pads = true, skirt = true, bracers = true, greaves = true, banner = true, emblem = true, fx = "sparks", hideHair = true },
	jade_dragon = { cloth = C(30, 144, 98), trim = C(255, 208, 90), glow = C(140, 255, 200), robe = true, sash = C(255, 208, 90), pads = true, bracers = true, horns = "dragon", scales = true, tail = true, emblem = true, orbit = { n = 2, r = 2.4, y = 1, size = Vector3.one * 0.5, speed = 1.4, ball = true }, fx = "leaves" },
	celestial_sage = { cloth = C(252, 250, 244), trim = C(255, 212, 110), glow = C(255, 240, 170), robe = true, sash = C(255, 212, 110), cape = C(246, 206, 120), capeLen = 4, halo = true, beads = C(255, 226, 130), wings = true, emblem = true, orbit = { n = 6, r = 2.8, y = 1.6, size = Vector3.one * 0.28, speed = 0.7, ball = true }, fx = "stars" },
	oni_warlord = { cloth = C(104, 14, 22), trim = C(26, 20, 24), glow = C(255, 96, 40), plate = true, pads = true, spikes = true, skirt = true, bracers = true, greaves = true, mask = true, oni = true, horns = "oni", cape = C(44, 10, 16), capeLen = 4, emblem = true, fx = "embers", hideHair = true },
	void_emperor = { cloth = C(18, 12, 36), trim = C(96, 44, 180), glow = C(80, 255, 235), plate = true, pads = true, spikes = true, skirt = true, bracers = true, greaves = true, hood = true, cape = C(36, 16, 74), capeLen = 5, crown = true, runes = true, emblem = true, orbit = { n = 7, r = 3, y = 0.6, size = Vector3.new(0.24, 0.8, 0.24), speed = -1.1 }, fx = "void", hideHair = true },
	-- v35 Season Pass outfits
	winter_wanderer = { cloth = C(240, 246, 252), trim = C(120, 90, 70), glow = C(150, 255, 210), kasa = C(226, 206, 150), sash = C(40, 170, 120), wraps = true, bracers = true, scarf = C(40, 170, 120), cape = C(210, 225, 240), capeLen = 3, emblem = true, fx = "frost" },
	frostjade_emperor = { cloth = C(26, 120, 92), trim = C(225, 245, 255), glow = C(140, 255, 220), plate = true, pads = true, skirt = true, bracers = true, greaves = true, horns = "dragon", scales = true, crystals = true, cape = C(170, 220, 245), capeLen = 5, crown = true, emblem = true, orbit = { n = 6, r = 2.9, y = 0.8, size = Vector3.new(0.28, 0.9, 0.28), speed = 1, glass = true }, fx = "frost", hideHair = true },
}
Skins.SPEC = SPEC

local function part(props, parent)
	local p = Instance.new("Part")
	p.Anchored = false
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material = SMOOTH
	for k, v in props do
		p[k] = v
	end
	p.Parent = parent
	return p
end
-- weld a new piece onto a body part; the weld lives in the piece so removing the skin removes it too
local function on(body: BasePart, props, cf: CFrame, parent)
	local p = part(props, parent)
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0 = body, p, cf
	w.Parent = p
	return p, w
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

-- ===== moving pieces: SkinGear model -> list of { kind, w, base, ... }
local moving = {}
RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for m, list in moving do
		local char = m.Parent
		if not char then
			moving[m] = nil
			continue
		end
		local root = char:FindFirstChild("HumanoidRootPart")
		local v = root and root.AssemblyLinearVelocity or Vector3.zero
		local run = math.clamp(Vector3.new(v.X, 0, v.Z).Magnitude / 26, 0, 1)
		local fall = math.clamp(-v.Y / 60, -0.6, 1)
		for _, a in list do
			if a.kind == "ribbon" then
				-- each link bends back a little more the faster you move, and ripples
				local bend = a.rest + (run * a.lift + fall * a.lift * 0.8) * (0.5 + a.i * 0.25)
				local wave = math.sin(t * (2.2 + run * 6) - a.i * 0.9 + a.phase) * (a.sway + run * a.sway * 1.6)
				a.w.C0 = a.base * CFrame.Angles(-math.rad(bend + wave), 0, math.rad(math.sin(t * 1.4 + a.i + a.phase) * a.twist))
			elseif a.kind == "orbit" then
				local ang = t * a.speed + a.phase
				a.w.C0 = CFrame.new(math.cos(ang) * a.r, a.y + math.sin(t * 2 + a.phase * 3) * 0.25, math.sin(ang) * a.r) * CFrame.Angles(ang * 1.7, ang, 0.4)
			elseif a.kind == "bob" then
				a.w.C0 = a.base * CFrame.new(0, math.sin(t * 2.2 + a.phase) * a.amp, 0) * CFrame.Angles(0, t * a.speed, 0)
			elseif a.kind == "flap" then
				a.w.C0 = a.base * CFrame.Angles(0, a.sgn * math.rad(math.sin(t * 2.4) * 9 + run * 16), 0)
			end
		end
	end
end)

local saved = setmetatable({}, { __mode = "k" }) -- char -> what the avatar looked like before

local CLOTH_PARTS = { "UpperTorso", "LowerTorso", "RightUpperArm", "LeftUpperArm", "RightLowerArm", "LeftLowerArm", "RightUpperLeg", "LeftUpperLeg", "RightLowerLeg", "LeftLowerLeg", "Torso", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }
local TRIM_PARTS = { "RightHand", "LeftHand", "RightFoot", "LeftFoot" }

local function restore(char: Model)
	local s = saved[char]
	if not s then
		return
	end
	saved[char] = nil
	for inst, v in s.color do
		if inst.Parent then
			inst.Color = v
		end
	end
	for inst, v in s.tex do
		if inst.Parent then
			inst.TextureID = v
		end
	end
	for inst, v in s.trans do
		if inst.Parent then
			inst.Transparency = v
		end
	end
	for inst, v in s.cloth do
		if inst.Parent then
			if inst:IsA("Shirt") then
				inst.ShirtTemplate = v
			elseif inst:IsA("Pants") then
				inst.PantsTemplate = v
			else
				inst.Graphic = v
			end
		end
	end
end

function Skins.clear(char: Model)
	local old = char:FindFirstChild("SkinGear")
	if old then
		moving[old] = nil
		old:Destroy()
	end
	restore(char)
end

function Skins.apply(char: Model, id: string?)
	Skins.clear(char)
	local sp = id and SPEC[id]
	local head = char:FindFirstChild("Head")
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	if not sp or not head or not torso then
		return
	end
	local r15 = torso.Name == "UpperTorso"
	local hips = char:FindFirstChild("LowerTorso") or torso
	local s = { color = {}, tex = {}, trans = {}, cloth = {} }
	saved[char] = s
	local function paint(name: string, col: Color3)
		local p = char:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			s.color[p] = p.Color
			p.Color = col
			if p:IsA("MeshPart") and p.TextureID ~= "" then
				s.tex[p] = p.TextureID
				p.TextureID = ""
			end
		end
	end
	for _, n in CLOTH_PARTS do
		paint(n, sp.cloth)
	end
	for _, n in TRIM_PARTS do
		paint(n, sp.trim)
	end
	for _, c in char:GetChildren() do
		if c:IsA("Shirt") then
			s.cloth[c] = c.ShirtTemplate
			c.ShirtTemplate = ""
		elseif c:IsA("Pants") then
			s.cloth[c] = c.PantsTemplate
			c.PantsTemplate = ""
		elseif c:IsA("ShirtGraphic") then
			s.cloth[c] = c.Graphic
			c.Graphic = ""
		elseif c:IsA("Accessory") then
			-- headwear and hair go under a hood or helmet; everything on the body goes under the outfit
			local h = c:FindFirstChild("Handle")
			local onHead = h and (h:FindFirstChild("HatAttachment") or h:FindFirstChild("HairAttachment") or h:FindFirstChild("FaceFrontAttachment") or h:FindFirstChild("FaceCenterAttachment"))
			if h and (not onHead or sp.hideHair) then
				s.trans[h] = h.Transparency
				h.Transparency = 1
			end
		end
	end

	local m = Instance.new("Model")
	m.Name = "SkinGear"
	local list = {}
	local tw, th, td = torso.Size.X, torso.Size.Y, torso.Size.Z
	local hw = head.Size.X
	local front = -td / 2 -- characters face -Z
	local back = td / 2
	local dark = sp.cloth:Lerp(C(0, 0, 0), 0.3)
	local mid = sp.cloth:Lerp(sp.trim, 0.5)
	local function limb(a, b)
		return char:FindFirstChild(a) or char:FindFirstChild(b)
	end
	local upperArms = { limb("RightUpperArm", "Right Arm"), limb("LeftUpperArm", "Left Arm") }
	local lowerArms = { limb("RightLowerArm", "Right Arm"), limb("LeftLowerArm", "Left Arm") }
	local lowerLegs = { limb("RightLowerLeg", "Right Leg"), limb("LeftLowerLeg", "Left Leg") }

	-- a chain of hinged panels that trails behind and ripples: capes, scarves, tails, banners
	local function ribbon(host: BasePart, cf: CFrame, o)
		local prev, prevLen = host, nil
		local thick = o.thick or 0.09
		for i = 1, o.n do
			local w = o.w0 + (o.w1 - o.w0) * (i - 1) / math.max(1, o.n - 1)
			local seg = part({ Size = Vector3.new(w, o.len, thick), Color = o.color:Lerp(o.color2 or o.color, (i - 1) / o.n) }, m)
			local weld = Instance.new("Weld")
			weld.Part0, weld.Part1 = prev, seg
			weld.C1 = CFrame.new(0, o.len / 2, 0)
			local base = i == 1 and cf or CFrame.new(0, -prevLen / 2, 0)
			weld.C0 = base
			weld.Parent = seg
			table.insert(list, { kind = "ribbon", w = weld, base = base, i = i, rest = i == 1 and (o.rest or 10) or (o.curl or 3), lift = o.lift or 16, sway = o.sway or 3, twist = o.twist or 2, phase = o.phase or 0 })
			if o.lining then
				on(seg, { Size = Vector3.new(w - 0.12, o.len, 0.03), Color = o.lining }, CFrame.new(0, 0, -thick / 2 - 0.01), m)
			end
			if o.edge then
				for _, sgn in { -1, 1 } do
					on(seg, { Size = Vector3.new(0.08, o.len, thick + 0.03), Color = o.edge, Material = NEON }, CFrame.new(sgn * w / 2, 0, 0), m)
				end
				if i == o.n then
					on(seg, { Size = Vector3.new(w + 0.08, 0.1, thick + 0.03), Color = o.edge, Material = NEON }, CFrame.new(0, -o.len / 2, 0), m)
				end
			end
			prev, prevLen = seg, o.len
		end
		return prev
	end

	-- ===== chest: crossed lapels, collar, and for armour a layered cuirass
	on(torso, { Size = Vector3.new(tw * 0.5, th * 0.9, 0.08), Color = sp.trim }, CFrame.new(-tw * 0.16, 0, front - 0.03) * CFrame.Angles(0, 0, math.rad(-24)), m)
	on(torso, { Size = Vector3.new(tw * 0.5, th * 0.9, 0.08), Color = sp.trim:Lerp(sp.cloth, 0.35) }, CFrame.new(tw * 0.16, 0, front - 0.05) * CFrame.Angles(0, 0, math.rad(24)), m)
	on(torso, { Size = Vector3.new(tw * 0.62, 0.22, td + 0.14), Color = sp.trim }, CFrame.new(0, th / 2 - 0.02, 0), m)
	if sp.plate then
		-- three overlapping bands front and back, each with a bright lower edge, and a raised gorget
		for k = 0, 2 do
			local y = th * 0.3 - k * th * 0.26
			local w = tw + 0.18 - k * 0.14
			for _, side in { front - 0.07 - (2 - k) * 0.03, back + 0.07 + (2 - k) * 0.03 } do
				on(torso, { Size = Vector3.new(w, th * 0.3, 0.14), Color = k % 2 == 0 and sp.trim or mid }, CFrame.new(0, y, side), m)
				on(torso, { Size = Vector3.new(w + 0.02, 0.05, 0.16), Color = sp.glow, Material = NEON }, CFrame.new(0, y - th * 0.15, side), m)
			end
		end
		for _, sgn in { -1, 1 } do
			on(torso, { Size = Vector3.new(0.16, th * 0.84, td + 0.2), Color = sp.trim }, CFrame.new(sgn * (tw / 2 + 0.03), 0, 0), m)
			on(torso, { Size = Vector3.new(tw * 0.42, 0.34, 0.16), Color = mid }, CFrame.new(sgn * tw * 0.2, th / 2 + 0.06, front + 0.1) * CFrame.Angles(math.rad(-28), 0, sgn * math.rad(-14)), m)
		end
	end
	if sp.emblem then
		-- a glowing gem set in a diamond frame on the chest
		local cf = CFrame.new(0, th * 0.16, front - (sp.plate and 0.2 or 0.1))
		on(torso, { Size = Vector3.new(0.52, 0.52, 0.08), Color = sp.trim }, cf * CFrame.Angles(0, 0, math.pi / 4), m)
		local gem = on(torso, { Size = Vector3.new(0.3, 0.3, 0.12), Color = sp.glow, Material = NEON }, cf * CFrame.new(0, 0, -0.02) * CFrame.Angles(0, 0, math.pi / 4), m)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = sp.glow, 7, 0.8, false
		l.Parent = gem
	end
	-- ===== shoulders: three lames stepping down the arm
	local function pauldron(arm, sgn)
		local top = arm.Size.Y / 2
		for k = 0, 2 do
			local cf = CFrame.new(sgn * (0.12 + k * 0.17), top + 0.16 - k * 0.27, 0) * CFrame.Angles(0, 0, sgn * -math.rad(14 + k * 16))
			on(arm, { Size = Vector3.new(1.16 - k * 0.06, 0.24, 1.42 - k * 0.1), Color = k % 2 == 0 and sp.trim or mid }, cf, m)
			on(arm, { Size = Vector3.new(1.2 - k * 0.06, 0.06, 1.46 - k * 0.1), Color = sp.glow, Material = NEON }, cf * CFrame.new(0, -0.13, 0), m)
		end
		on(arm, { Shape = Enum.PartType.Ball, Size = Vector3.one * 0.34, Color = sp.glow, Material = NEON }, CFrame.new(sgn * 0.1, top + 0.3, 0), m)
		if sp.spikes then
			for k = -1, 1 do
				local sc = CFrame.new(sgn * 0.2, top + 0.36, k * 0.42) * CFrame.Angles(math.rad(k * 16), 0, sgn * -math.rad(30))
				on(arm, { Size = Vector3.new(0.2, 0.5, 0.2), Color = sp.trim }, sc, m)
				on(arm, { Size = Vector3.new(0.12, 0.36, 0.12), Color = sp.glow, Material = NEON }, sc * CFrame.new(0, 0.4, 0), m)
			end
		end
	end
	if sp.pads then
		for i, arm in upperArms do
			if arm then
				pauldron(arm, i == 1 and 1 or -1)
			end
		end
	elseif sp.pad1 and upperArms[2] then
		pauldron(upperArms[2], -1)
	end
	-- ===== forearms and shins
	if sp.bracers then
		for _, arm in lowerArms do
			local y = arm.Name:find("Lower") and 0 or -0.5
			on(arm, { Size = Vector3.new(arm.Size.X + 0.16, 0.62, arm.Size.Z + 0.16), Color = sp.trim }, CFrame.new(0, y, 0), m)
			on(arm, { Size = Vector3.new(arm.Size.X + 0.2, 0.07, arm.Size.Z + 0.2), Color = sp.glow, Material = NEON }, CFrame.new(0, y + 0.3, 0), m)
			on(arm, { Size = Vector3.new(arm.Size.X + 0.2, 0.07, arm.Size.Z + 0.2), Color = sp.glow, Material = NEON }, CFrame.new(0, y - 0.3, 0), m)
			-- a fin along the outside of the bracer
			on(arm, { Size = Vector3.new(0.1, 0.7, 0.5), Color = mid }, CFrame.new(0, y + 0.06, arm.Size.Z / 2 + 0.2) * CFrame.Angles(math.rad(24), 0, 0), m)
		end
	end
	if sp.greaves then
		for _, leg in lowerLegs do
			local y = leg.Name:find("Lower") and 0 or -0.5
			on(leg, { Size = Vector3.new(leg.Size.X + 0.16, 0.8, leg.Size.Z + 0.16), Color = sp.trim }, CFrame.new(0, y - 0.05, 0), m)
			on(leg, { Size = Vector3.new(leg.Size.X + 0.2, 0.07, leg.Size.Z + 0.2), Color = sp.glow, Material = NEON }, CFrame.new(0, y - 0.44, 0), m)
			-- knee guard
			on(leg, { Size = Vector3.new(leg.Size.X * 0.8, 0.5, 0.18), Color = mid }, CFrame.new(0, y + 0.44, -leg.Size.Z / 2 - 0.1) * CFrame.Angles(math.rad(14), 0, 0), m)
			on(leg, { Size = Vector3.new(0.2, 0.2, 0.2), Color = sp.glow, Material = NEON }, CFrame.new(0, y + 0.46, -leg.Size.Z / 2 - 0.18) * CFrame.Angles(0, 0, math.pi / 4), m)
		end
	end
	if sp.skirt then
		-- two rows of tassets hanging from the waist, each with a bright hem
		for row = 0, 1 do
			for i = 0, 7 do
				local a = i / 8 * TAU + row * TAU / 16
				local cf = CFrame.new(math.cos(a) * (tw / 2 + 0.04 + row * 0.06), -0.3 - row * 0.5, math.sin(a) * (td / 2 + 0.1 + row * 0.06)) * CFrame.Angles(0, -a + math.pi / 2, 0) * CFrame.Angles(math.rad(-12 - row * 6), 0, 0)
				on(hips, { Size = Vector3.new(0.6, 0.62, 0.1), Color = (i + row) % 2 == 0 and sp.trim or mid }, cf, m)
				on(hips, { Size = Vector3.new(0.62, 0.06, 0.12), Color = sp.glow, Material = NEON }, cf * CFrame.new(0, -0.31, 0), m)
			end
		end
		on(hips, { Size = Vector3.new(tw + 0.24, 0.3, td + 0.24), Color = mid }, CFrame.new(0, r15 and 0.14 or -0.72, 0), m)
		on(hips, { Size = Vector3.new(0.5, 0.42, 0.14), Color = sp.glow, Material = NEON }, CFrame.new(0, r15 and 0.14 or -0.72, front - 0.14), m)
	end
	if sp.robe then
		-- layered robe: hinged panels front and back that sway, with wide trimmed sleeves
		for k, z in { front - 0.04, back + 0.04 } do
			local isBack = k == 2
			ribbon(hips, CFrame.new(0, -0.05, z), { n = 3, len = 0.64, w0 = tw * 0.86, w1 = tw * 1.08, color = sp.cloth, color2 = sp.cloth:Lerp(sp.trim, 0.25), edge = sp.trim, rest = isBack and 7 or -7, curl = 1, lift = isBack and 10 or 2, sway = 1.5, phase = k })
		end
		on(hips, { Size = Vector3.new(tw * 0.22, 1.5, 0.06), Color = sp.trim }, CFrame.new(0, -0.8, front - 0.12) * CFrame.Angles(math.rad(-7), 0, 0), m)
		for _, low in lowerArms do
			if low.Name:find("Lower") then
				on(low, { Size = Vector3.new(1.2, low.Size.Y * 0.95, 1.36), Color = sp.cloth }, CFrame.new(0, -0.05, 0.08), m)
				on(low, { Size = Vector3.new(1.26, 0.16, 1.42), Color = sp.trim }, CFrame.new(0, -low.Size.Y * 0.44, 0.08), m)
				on(low, { Size = Vector3.new(1.28, 0.05, 1.44), Color = sp.glow, Material = NEON }, CFrame.new(0, -low.Size.Y * 0.44 + 0.12, 0.08), m)
				-- the hanging point of the sleeve
				on(low, { Size = Vector3.new(1.1, 0.7, 0.5), Color = sp.cloth:Lerp(sp.trim, 0.15) }, CFrame.new(0, -low.Size.Y * 0.3, 0.8) * CFrame.Angles(math.rad(-30), 0, 0), m)
			end
		end
	end
	if sp.sash then
		local y = r15 and 0.16 or -0.7
		on(hips, { Size = Vector3.new(tw + 0.22, 0.44, td + 0.22), Color = sp.sash }, CFrame.new(0, y, 0), m)
		on(hips, { Size = Vector3.new(0.46, 0.46, 0.16), Color = sp.sash:Lerp(C(0, 0, 0), 0.2) }, CFrame.new(-tw * 0.24, y, front - 0.12) * CFrame.Angles(0, 0, math.pi / 4), m)
		for k = 0, 1 do
			ribbon(hips, CFrame.new(-tw * 0.24 + (k - 0.5) * 0.26, y - 0.1, front - 0.14), { n = 3, len = 0.42, w0 = 0.24, w1 = 0.18, color = sp.sash, rest = -6, curl = 1, lift = -10, sway = 4, twist = 5, phase = k * 2 })
		end
	end
	if sp.wraps then
		for _, n in { "RightLowerLeg", "LeftLowerLeg" } do
			local leg = char:FindFirstChild(n)
			if leg then
				for k = -2, 2 do
					on(leg, { Size = Vector3.new(leg.Size.X + 0.05, 0.1, leg.Size.Z + 0.05), Color = k % 2 == 0 and sp.glow:Lerp(C(0, 0, 0), 0.35) or sp.trim }, CFrame.new(0, k * 0.17, 0) * CFrame.Angles(0, 0, math.rad(k % 2 == 0 and 7 or -7)), m)
				end
			end
		end
	end
	if sp.scales then
		-- rows of gold scales down the back and a ridge of fins along the spine
		for row = 0, 3 do
			for k = -1, 1 do
				on(torso, { Size = Vector3.new(0.42, 0.34, 0.08), Color = row % 2 == 0 and sp.trim or sp.trim:Lerp(sp.cloth, 0.3) }, CFrame.new(k * 0.44 + (row % 2) * 0.22 - 0.11, th * 0.3 - row * 0.3, back + 0.05) * CFrame.Angles(0, 0, math.pi / 4), m)
			end
		end
		for k = 0, 3 do
			on(torso, { Size = Vector3.new(0.1, 0.4, 0.34), Color = sp.glow, Material = NEON }, CFrame.new(0, th * 0.38 - k * 0.36, back + 0.22) * CFrame.Angles(math.rad(-34), 0, 0), m)
		end
	end
	if sp.tail then
		ribbon(hips, CFrame.new(0, -0.1, back + 0.05) * CFrame.Angles(math.rad(-58), 0, 0), { n = 6, len = 0.56, w0 = 0.56, w1 = 0.14, thick = 0.4, color = sp.cloth, color2 = sp.trim, rest = 0, curl = -9, lift = 4, sway = 7, twist = 9 })
	end
	if sp.cape then
		-- a clasped mantle over the shoulders with a long cape that lifts and ripples as you move
		on(torso, { Size = Vector3.new(tw + 0.7, 0.34, 0.6), Color = sp.trim }, CFrame.new(0, th / 2 - 0.02, back + 0.1), m)
		on(torso, { Size = Vector3.new(tw + 0.74, 0.06, 0.64), Color = sp.glow, Material = NEON }, CFrame.new(0, th / 2 - 0.2, back + 0.1), m)
		for _, sgn in { -1, 1 } do
			on(torso, { Shape = Enum.PartType.Ball, Size = Vector3.one * 0.36, Color = sp.glow, Material = NEON }, CFrame.new(sgn * tw * 0.42, th / 2 - 0.04, front + 0.02), m)
		end
		ribbon(torso, CFrame.new(0, th / 2 - 0.16, back + 0.3), { n = sp.capeLen or 4, len = 0.82, w0 = tw + 0.5, w1 = tw + 1.5, color = sp.cape, color2 = sp.cape:Lerp(C(0, 0, 0), 0.25), lining = sp.cape:Lerp(sp.glow, 0.3), edge = sp.glow, rest = 9, curl = 3, lift = 15, sway = 2.5, twist = 2 })
	end
	if sp.scarf then
		on(torso, { Size = Vector3.new(tw * 0.8, 0.4, td + 0.36), Color = sp.scarf }, CFrame.new(0, th / 2 + 0.06, 0), m)
		on(torso, { Size = Vector3.new(tw * 0.6, 0.3, 0.2), Color = sp.scarf:Lerp(C(0, 0, 0), 0.2) }, CFrame.new(0, th / 2 - 0.12, front - 0.1) * CFrame.Angles(0, 0, math.rad(8)), m)
		-- two long tails streaming from the back of the neck
		for k = 0, 1 do
			ribbon(torso, CFrame.new(0.25 + k * 0.3, th / 2, back + 0.2) * CFrame.Angles(0, 0, math.rad(8 + k * 10)), { n = 6, len = 0.5, w0 = 0.4, w1 = 0.22, color = sp.scarf, color2 = sp.scarf:Lerp(C(0, 0, 0), 0.3), rest = 24, curl = 5, lift = 14, sway = 6, twist = 7, phase = k * 1.7 })
		end
	end
	if sp.kunai then
		-- crossed blades strapped to the back and a bandolier of throwing stars
		for _, sgn in { -1, 1 } do
			local cf = CFrame.new(0, 0.1, back + 0.18) * CFrame.Angles(0, 0, sgn * math.rad(38))
			on(torso, { Size = Vector3.new(0.16, 2.3, 0.1), Color = sp.trim }, cf, m)
			on(torso, { Size = Vector3.new(0.18, 0.5, 0.14), Color = sp.glow:Lerp(C(0, 0, 0), 0.3) }, cf * CFrame.new(0, 1.3, 0), m)
			on(torso, { Size = Vector3.new(0.5, 0.1, 0.16), Color = C(190, 190, 204) }, cf * CFrame.new(0, 1.02, 0), m)
		end
		on(torso, { Size = Vector3.new(0.24, th * 1.24, 0.1), Color = sp.trim }, CFrame.new(0, 0, front - 0.1) * CFrame.Angles(0, 0, math.rad(40)), m)
		for k = -1, 1 do
			on(torso, { Size = Vector3.new(0.22, 0.22, 0.06), Color = C(200, 200, 214) }, CFrame.new(k * 0.34, k * 0.4, front - 0.17) * CFrame.Angles(0, 0, math.pi / 4), m)
		end
	end
	if sp.banner then
		-- a war banner on a pole rising from the back
		on(torso, { Size = Vector3.new(0.12, 3.4, 0.12), Color = sp.trim }, CFrame.new(0.5, 1.5, back + 0.2), m)
		on(torso, { Shape = Enum.PartType.Ball, Size = Vector3.one * 0.3, Color = sp.glow, Material = NEON }, CFrame.new(0.5, 3.25, back + 0.2), m)
		ribbon(torso, CFrame.new(0.5, 3.1, back + 0.3), { n = 3, len = 0.6, w0 = 0.9, w1 = 0.9, color = sp.cloth, color2 = sp.cloth:Lerp(sp.glow, 0.25), edge = sp.trim, rest = 4, curl = 2, lift = 8, sway = 4, twist = 3 })
	end
	if sp.wings then
		-- wings of light: five feathers a side that beat slowly
		for _, sgn in { -1, 1 } do
			local hub, hubWeld = on(torso, { Size = Vector3.one * 0.2, Transparency = 1 }, CFrame.new(sgn * 0.3, th * 0.25, back + 0.25), m)
			table.insert(list, { kind = "flap", w = hubWeld, base = hubWeld.C0, sgn = sgn })
			for k = 0, 4 do
				local len = 2.6 - k * 0.36
				on(hub, { Size = Vector3.new(len, 0.34, 0.06), Color = k % 2 == 0 and sp.glow or C(255, 255, 255), Material = NEON, Transparency = 0.25 }, CFrame.Angles(0, 0, sgn * math.rad(34 - k * 22)) * CFrame.new(sgn * (len / 2 + 0.1), 0, 0), m)
			end
		end
	end
	if sp.beads then
		for i = 0, 11 do
			local a = i / 12 * TAU
			on(torso, { Shape = Enum.PartType.Ball, Size = Vector3.one * (i == 9 and 0.36 or 0.22), Color = sp.beads, Material = i % 3 == 0 and NEON or SMOOTH }, CFrame.new(math.cos(a) * tw * 0.38, th / 2 - 0.14 - math.max(0, -math.sin(a)) * 0.5, math.sin(a) * (td / 2 + 0.1)), m)
		end
	end
	if sp.crystals then
		for i, arm in upperArms do
			if arm then
				for k = 1, 4 do
					on(arm, { Size = Vector3.new(0.24, 0.5 + (k % 3) * 0.3, 0.24), Color = sp.glow, Material = Enum.Material.Glass, Transparency = 0.15 }, CFrame.new((i == 1 and 1 or -1) * 0.1 + (k - 2.5) * 0.26, arm.Size.Y / 2 + 0.14, (k % 2) * 0.3 - 0.15) * CFrame.Angles(math.rad((k - 2.5) * 14), 0, math.rad((k - 2.5) * -20)), m)
				end
				on(arm, { Size = Vector3.new(1.2, 0.2, 1.3), Color = sp.trim }, CFrame.new(0, arm.Size.Y / 2 - 0.06, 0), m)
			end
		end
	end
	if sp.runes then
		for k = -2, 2 do
			on(torso, { Size = Vector3.new(0.14, 0.14, 0.06), Color = sp.glow, Material = NEON }, CFrame.new(k * 0.3, -th * 0.18 - math.abs(k) * 0.1, front - 0.24) * CFrame.Angles(0, 0, math.pi / 4), m)
		end
		for _, arm in upperArms do
			if arm then
				on(arm, { Size = Vector3.new(arm.Size.X + 0.06, 0.06, arm.Size.Z + 0.06), Color = sp.glow, Material = NEON }, CFrame.new(0, -arm.Size.Y * 0.2, 0), m)
			end
		end
	end

	-- ===== head
	if sp.hood then
		on(head, { Shape = Enum.PartType.Ball, Size = Vector3.one * hw * 1.36, Color = sp.cloth }, CFrame.new(0, 0.1, 0.2), m)
		on(head, { Size = Vector3.new(hw * 1.22, 0.2, hw * 0.6), Color = sp.trim }, CFrame.new(0, 0.54, -0.36) * CFrame.Angles(math.rad(-14), 0, 0), m)
		on(head, { Size = Vector3.new(hw * 1.24, 0.05, hw * 0.62), Color = sp.glow, Material = NEON }, CFrame.new(0, 0.44, -0.4) * CFrame.Angles(math.rad(-14), 0, 0), m)
		for _, sgn in { -1, 1 } do
			on(head, { Size = Vector3.new(0.16, 0.9, hw * 0.5), Color = sp.trim }, CFrame.new(sgn * hw * 0.6, 0, -0.3), m)
		end
		-- the point of the hood
		on(head, { Size = Vector3.new(hw * 0.6, 0.5, 0.5), Color = dark }, CFrame.new(0, 0.2, hw * 0.75) * CFrame.Angles(math.rad(40), 0, 0), m)
	end
	if sp.mask then
		on(head, { Size = Vector3.new(hw * 1.06, 0.52, 0.18), Color = sp.oni and sp.cloth or dark }, CFrame.new(0, -0.3, -hw / 2 + 0.02), m)
		if sp.oni then
			-- a snarling oni face: heavy brow, glowing eyes, fangs and two tusks
			on(head, { Size = Vector3.new(hw * 1.1, 0.22, 0.22), Color = sp.trim }, CFrame.new(0, 0.22, -hw / 2 - 0.02) * CFrame.Angles(math.rad(-8), 0, 0), m)
			on(head, { Size = Vector3.new(0.22, 0.3, 0.26), Color = sp.cloth:Lerp(C(0, 0, 0), 0.2) }, CFrame.new(0, -0.02, -hw / 2 - 0.08), m)
			for _, sgn in { -1, 1 } do
				on(head, { Size = Vector3.new(0.3, 0.12, 0.08), Color = sp.glow, Material = NEON }, CFrame.new(sgn * 0.27, 0.04, -hw / 2 - 0.06) * CFrame.Angles(0, 0, sgn * math.rad(-18)), m)
				on(head, { Size = Vector3.new(0.13, 0.4, 0.13), Color = C(250, 244, 226) }, CFrame.new(sgn * 0.32, -0.34, -hw / 2 - 0.1) * CFrame.Angles(0, 0, sgn * math.rad(14)), m)
				on(head, { Size = Vector3.new(0.09, 0.16, 0.08), Color = C(250, 244, 226) }, CFrame.new(sgn * 0.1, -0.42, -hw / 2 - 0.1), m)
			end
			on(head, { Size = Vector3.new(0.5, 0.06, 0.06), Color = sp.glow, Material = NEON }, CFrame.new(0, -0.36, -hw / 2 - 0.09), m)
		else
			-- a metal brow plate above the mask
			on(head, { Size = Vector3.new(hw * 0.7, 0.2, 0.1), Color = C(170, 172, 190) }, CFrame.new(0, 0.38, -hw / 2 - 0.02), m)
			on(head, { Size = Vector3.new(0.14, 0.14, 0.12), Color = sp.glow, Material = NEON }, CFrame.new(0, 0.38, -hw / 2 - 0.04) * CFrame.Angles(0, 0, math.pi / 4), m)
		end
	end
	if sp.kasa then
		-- a wide straw hat stepped to a point, with cords and a bright rim
		for k, r in { 3.3, 2.7, 2.1, 1.5, 0.9, 0.4 } do
			on(head, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.14, r, r), Color = k % 2 == 1 and sp.kasa or sp.kasa:Lerp(C(0, 0, 0), 0.14) }, CFrame.new(0, 0.5 + k * 0.12, 0) * CFrame.Angles(0, 0, math.pi / 2), m)
		end
		on(head, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.06, 3.36, 3.36), Color = sp.glow, Material = NEON }, CFrame.new(0, 0.57, 0) * CFrame.Angles(0, 0, math.pi / 2), m)
		for _, sgn in { -1, 1 } do
			on(head, { Size = Vector3.new(0.06, 1, 0.06), Color = sp.trim }, CFrame.new(sgn * hw * 0.52, 0.1, 0) * CFrame.Angles(0, 0, sgn * math.rad(-8)), m)
		end
		-- a cloth wrap over the lower face
		on(head, { Size = Vector3.new(hw * 1.06, 0.46, 0.16), Color = dark }, CFrame.new(0, -0.32, -hw / 2 + 0.02), m)
	end
	if sp.helm then
		on(head, { Shape = Enum.PartType.Ball, Size = Vector3.one * hw * 1.32, Color = sp.cloth }, CFrame.new(0, 0.26, 0.04), m)
		on(head, { Size = Vector3.new(hw * 1.56, 0.14, hw * 1.56), Color = sp.trim }, CFrame.new(0, 0.12, 0.06), m)
		on(head, { Size = Vector3.new(hw * 1.1, 0.16, 0.5), Color = sp.trim }, CFrame.new(0, 0.2, -hw / 2 - 0.16) * CFrame.Angles(math.rad(18), 0, 0), m)
		-- flared neck guard in three lames, and cheek guards
		for k = 0, 2 do
			on(head, { Size = Vector3.new(hw * (1.4 + k * 0.16), 0.26, 0.12), Color = k % 2 == 0 and sp.cloth:Lerp(sp.trim, 0.25) or sp.trim }, CFrame.new(0, -k * 0.22, hw / 2 + 0.12 + k * 0.1) * CFrame.Angles(math.rad(-18 - k * 8), 0, 0), m)
		end
		for _, sgn in { -1, 1 } do
			on(head, { Size = Vector3.new(0.12, 0.7, hw * 0.7), Color = sp.cloth:Lerp(sp.trim, 0.25) }, CFrame.new(sgn * (hw / 2 + 0.12), -0.22, 0.1) * CFrame.Angles(0, 0, sgn * math.rad(12)), m)
		end
		on(head, { Size = Vector3.new(hw * 1.02, 0.4, 0.14), Color = dark }, CFrame.new(0, -0.34, -hw / 2 + 0.02), m)
	end
	if sp.crest then
		-- a tall crescent crest with a jewel at its root
		for _, sgn in { -1, 1 } do
			for k = 0, 2 do
				on(head, { Size = Vector3.new(0.18 - k * 0.03, 0.56, 0.1), Color = sp.trim }, CFrame.new(sgn * (0.24 + k * 0.3), 0.78 + k * 0.42, -hw / 2 - 0.02) * CFrame.Angles(0, 0, sgn * math.rad(-34 + k * 10)), m)
			end
		end
		on(head, { Shape = Enum.PartType.Ball, Size = Vector3.one * 0.34, Color = sp.glow, Material = NEON }, CFrame.new(0, 0.52, -hw / 2 - 0.06), m)
	end
	if sp.horns then
		local oni = sp.horns == "oni"
		for _, sgn in { -1, 1 } do
			local cf = CFrame.new(sgn * 0.44, 0.54, oni and -0.2 or 0.1) * CFrame.Angles(math.rad(oni and -20 or 26), 0, sgn * math.rad(-28))
			for k = 0, 2 do
				local sz = 0.34 - k * 0.09
				on(head, { Size = Vector3.new(sz, 0.5, sz), Color = k == 2 and sp.glow or (oni and C(240, 232, 214) or sp.trim), Material = k == 2 and NEON or SMOOTH }, cf, m)
				cf = cf * CFrame.new(0, 0.42, 0) * CFrame.Angles(math.rad(oni and -16 or 18), 0, sgn * math.rad(-12))
			end
		end
	end
	if sp.halo then
		-- a ring of light that turns and drifts above the head, with a smaller ring inside it
		local hub, hubWeld = on(head, { Size = Vector3.one * 0.2, Transparency = 1 }, CFrame.new(0, 1.2, 0), m)
		table.insert(list, { kind = "bob", w = hubWeld, base = hubWeld.C0, amp = 0.09, speed = 0.8, phase = 0 })
		for ring, r in { 1.05, 0.62 } do
			local n = ring == 1 and 18 or 10
			for i = 1, n do
				local a = i / n * TAU
				on(hub, { Size = Vector3.new(TAU * r / n + 0.04, ring == 1 and 0.1 or 0.06, 0.12), Color = ring == 1 and sp.glow or C(255, 255, 255), Material = NEON }, CFrame.new(math.cos(a) * r, 0, math.sin(a) * r) * CFrame.Angles(0, -a + math.pi / 2, 0), m)
			end
		end
		for i = 1, 6 do
			local a = i / 6 * TAU
			on(hub, { Size = Vector3.new(0.5, 0.1, 0.1), Color = sp.trim, Material = NEON }, CFrame.new(math.cos(a) * 1.36, 0, math.sin(a) * 1.36) * CFrame.Angles(0, -a, 0), m)
		end
	end
	if sp.crown then
		-- a crown of shards that floats and slowly turns
		local hub, hubWeld = on(head, { Size = Vector3.one * 0.2, Transparency = 1 }, CFrame.new(0, 1.15, 0), m)
		table.insert(list, { kind = "bob", w = hubWeld, base = hubWeld.C0, amp = 0.07, speed = -0.6, phase = 1 })
		for i = 1, 8 do
			local a = i / 8 * TAU
			local tall = i % 2 == 0
			on(hub, { Size = Vector3.new(0.16, tall and 0.74 or 0.42, 0.16), Color = tall and sp.glow or sp.trim, Material = NEON }, CFrame.new(math.cos(a) * 0.64, tall and 0.16 or 0, math.sin(a) * 0.64) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, math.rad(-12)), m)
		end
		for i = 1, 12 do
			local a = i / 12 * TAU
			on(hub, { Size = Vector3.new(0.36, 0.1, 0.1), Color = sp.trim }, CFrame.new(math.cos(a) * 0.64, -0.2, math.sin(a) * 0.64) * CFrame.Angles(0, -a + math.pi / 2, 0), m)
		end
	end
	if sp.orbit then
		local o = sp.orbit
		for i = 1, o.n do
			local p, w = on(torso, { Shape = o.ball and Enum.PartType.Ball or Enum.PartType.Block, Size = o.size, Color = i % 2 == 0 and sp.glow or sp.glow:Lerp(sp.trim, 0.5), Material = o.glass and Enum.Material.Glass or NEON, Transparency = o.glass and 0.15 or 0 }, CFrame.new(o.r, o.y, 0), m)
			table.insert(list, { kind = "orbit", w = w, r = o.r * (0.85 + (i % 3) * 0.12), y = o.y + (i % 2) * 0.7 - 0.6, speed = o.speed, phase = i / o.n * TAU })
			if not o.glass then
				local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
				a0.Position, a1.Position = Vector3.new(0, o.size.Y / 2, 0), Vector3.new(0, -o.size.Y / 2, 0)
				a0.Parent, a1.Parent = p, p
				local tr = Instance.new("Trail")
				tr.Attachment0, tr.Attachment1 = a0, a1
				tr.Color = ColorSequence.new(sp.glow)
				tr.Transparency = NumberSequence.new(0.3, 1)
				tr.Lifetime = 0.3
				tr.LightEmission = 1
				tr.Parent = p
			end
		end
	end

	-- ===== effects, kept close to the body
	local host = on(torso, { Size = Vector3.new(tw, th * 1.6, td), Transparency = 1 }, CFrame.new(0, -0.4, 0), m)
	local fx = sp.fx
	local function bolts(rate)
		emitter(host, { Color = ColorSequence.new(C(255, 255, 255), sp.glow), Rate = rate, Lifetime = NumberRange.new(0.1, 0.22), Speed = NumberRange.new(6, 11), SpreadAngle = Vector2.new(180, 180), Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NumberSequence.new(2.4), Size = NumberSequence.new(0.45, 0.1) })
	end
	local function smoke(c1, rate)
		emitter(host, { Texture = SMOKE, LightEmission = 0, Color = ColorSequence.new(c1, C(6, 4, 12)), Rate = rate, Lifetime = NumberRange.new(0.9, 1.4), Speed = NumberRange.new(0.3, 1), SpreadAngle = Vector2.new(180, 180), LockedToPart = true, ZOffset = -1, Size = NumberSequence.new(1.4, 2.6), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.6), NumberSequenceKeypoint.new(1, 1) }) })
	end
	if fx == "sparks" then
		bolts(10)
	elseif fx == "embers" then
		emitter(host, { Texture = FIRE, Color = ColorSequence.new(sp.glow, C(255, 220, 120)), Rate = 14, Lifetime = NumberRange.new(0.7, 1.3), Speed = NumberRange.new(1.5, 3.5), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(40, 40), Acceleration = Vector3.new(0, 3, 0), Size = NumberSequence.new(0.5, 0) })
		smoke(C(40, 14, 14), 4)
	elseif fx == "stars" then
		emitter(host, { Color = ColorSequence.new(sp.glow, C(255, 255, 255)), Rate = 9, Lifetime = NumberRange.new(1, 1.6), Speed = NumberRange.new(0.4, 1.2), SpreadAngle = Vector2.new(180, 180), RotSpeed = NumberRange.new(-120, 120), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.5), NumberSequenceKeypoint.new(1, 0) }) })
	elseif fx == "frost" then
		emitter(host, { Color = ColorSequence.new(C(255, 255, 255), sp.glow), Rate = 10, Lifetime = NumberRange.new(1.2, 1.8), Speed = NumberRange.new(0.3, 0.9), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -1.5, 0), Size = NumberSequence.new(0.28, 0) })
	elseif fx == "leaves" or fx == "petals" then
		emitter(host, { Color = ColorSequence.new(fx == "petals" and C(255, 170, 190) or sp.glow, fx == "petals" and C(255, 230, 236) or sp.trim), Rate = 6, Lifetime = NumberRange.new(1.2, 1.8), Speed = NumberRange.new(0.8, 1.8), SpreadAngle = Vector2.new(180, 180), RotSpeed = NumberRange.new(-200, 200), Acceleration = Vector3.new(0, -1.2, 0), Size = NumberSequence.new(0.3, 0) })
	elseif fx == "shade" then
		smoke(C(16, 16, 22), 5)
	elseif fx == "void" then
		smoke(C(30, 14, 60), 9)
		bolts(12)
	end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = sp.glow, 10, 0.6, false
	light.Parent = host
	moving[m] = list
	m.Parent = char
end

return Skins
