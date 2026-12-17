-- "Candy Dojo" UI kit: bright saturated blocks, thick navy outlines, chunky rounded lettering, glossy lipped
-- buttons, windows with an overhanging title tab. Every screen is built from these helpers so it reads as one style.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Icons = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Icons"))

local Ui = {}
local C = Color3.fromRGB

Ui.INK = C(24, 30, 66)
Ui.PANEL = C(120, 190, 255)
Ui.PANEL2 = C(236, 244, 255)
Ui.GOLD = C(255, 222, 70)
Ui.WHITE = Color3.new(1, 1, 1)
Ui.TITLE = Enum.Font.FredokaOne
Ui.BODY = Enum.Font.FredokaOne

-- { light, main, dark }
Ui.colors = {
	green = { C(160, 250, 120), C(86, 214, 60), C(40, 146, 34) },
	blue = { C(140, 212, 255), C(46, 150, 255), C(24, 92, 204) },
	yellow = { C(255, 240, 140), C(255, 204, 40), C(214, 142, 6) },
	purple = { C(216, 168, 255), C(164, 92, 255), C(104, 44, 198) },
	red = { C(255, 156, 156), C(250, 74, 84), C(174, 30, 52) },
	orange = { C(255, 204, 130), C(255, 140, 40), C(204, 86, 10) },
	pink = { C(255, 180, 222), C(255, 100, 180), C(190, 44, 124) },
	teal = { C(150, 250, 238), C(34, 206, 196), C(12, 136, 138) },
	grey = { C(222, 228, 242), C(150, 158, 188), C(92, 98, 132) },
	white = { C(255, 255, 255), C(238, 243, 255), C(186, 198, 228) },
	navy = { C(84, 100, 170), C(48, 58, 118), C(26, 32, 74) },
}
-- names used by older call sites
Ui.colors.gold = Ui.colors.yellow
Ui.colors.jade = Ui.colors.green
Ui.colors.azure = Ui.colors.blue
Ui.colors.violet = Ui.colors.purple
Ui.colors.slate = Ui.colors.grey
Ui.colors.night = Ui.colors.navy

function Ui.new(class, props, parent)
	local i = Instance.new(class)
	for k, v in props do
		i[k] = v
	end
	i.Parent = parent
	return i
end
local new = Ui.new

function Ui.tween(inst, secs, props, style, dir)
	local t = TweenService:Create(inst, TweenInfo.new(secs, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

function Ui.corner(parent, r)
	return new("UICorner", { CornerRadius = typeof(r) == "UDim" and r or UDim.new(0, r or 12) }, parent)
end

function Ui.stroke(parent, thick, color, transparency)
	return new("UIStroke", { Color = color or Ui.INK, Thickness = thick or 3, Transparency = transparency or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }, parent)
end

function Ui.shade(color)
	if typeof(color) == "string" then
		return Ui.colors[color] or Ui.colors.yellow
	elseif typeof(color) == "table" then
		return color
	end
	local h, s, v = color:ToHSV()
	return { Color3.fromHSV(h, s * 0.45, math.min(1, v * 1.2 + 0.1)), color, Color3.fromHSV(h, math.min(1, s * 1.1), v * 0.62) }
end

-- flat fill with a light top band and (optionally) a darker lip along the bottom edge
function Ui.fill(parent, color, lip)
	local c = Ui.shade(color)
	local seq
	if lip then
		seq = ColorSequence.new({
			ColorSequenceKeypoint.new(0, c[1]), ColorSequenceKeypoint.new(0.12, c[1]:Lerp(c[2], 0.6)), ColorSequenceKeypoint.new(0.13, c[2]), ColorSequenceKeypoint.new(0.8, c[2]),
			ColorSequenceKeypoint.new(0.81, c[3]), ColorSequenceKeypoint.new(1, c[3]),
		})
	else
		seq = ColorSequence.new({ ColorSequenceKeypoint.new(0, c[1]:Lerp(c[2], 0.5)), ColorSequenceKeypoint.new(1, c[2]) })
	end
	local g = parent:FindFirstChild("Fill") or new("UIGradient", { Name = "Fill", Rotation = 90 }, parent)
	g.Color = seq
	parent.BackgroundColor3 = Ui.WHITE
	return g
end

function Ui.text(parent, props)
	props.BackgroundTransparency = 1
	props.Font = props.Font or Ui.TITLE
	props.TextColor3 = props.TextColor3 or Ui.WHITE
	local thick = props.Outline
	props.Outline = nil
	local l = new("TextLabel", props, parent)
	if thick ~= false then
		new("UIStroke", { Color = Ui.INK, Thickness = thick or 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, LineJoinMode = Enum.LineJoinMode.Round }, l)
	end
	return l
end

-- a soft white shine across the top of a button or pill
function Ui.gloss(parent, radius, z)
	local g = new("Frame", { Name = "Gloss", Position = UDim2.new(0, 5, 0, 4), Size = UDim2.new(1, -10, 0.42, 0), BackgroundColor3 = Ui.WHITE, BorderSizePixel = 0, ZIndex = z or parent.ZIndex }, parent)
	Ui.corner(g, math.max(4, (radius or 14) - 4))
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0.95) }) }, g)
	return g
end

-- chunky button. opts: Text, Icon, Color, Size, Position, AnchorPoint, TextSize, Click, Radius, ZIndex
function Ui.button(parent, opts)
	local b = new("TextButton", {
		Name = opts.Name or "Button", Text = "", AutoButtonColor = false, Size = opts.Size or UDim2.fromOffset(140, 48),
		Position = opts.Position or UDim2.new(), AnchorPoint = opts.AnchorPoint or Vector2.zero, BackgroundColor3 = Ui.WHITE,
		LayoutOrder = opts.LayoutOrder or 0, ZIndex = opts.ZIndex or 1,
	}, parent)
	Ui.corner(b, opts.Radius or 14)
	Ui.stroke(b, 3, Ui.INK)
	Ui.fill(b, opts.Color or "yellow", true)
	Ui.gloss(b, opts.Radius or 14, opts.ZIndex or 1)
	local scale = new("UIScale", {}, b)
	local z = (opts.ZIndex or 1) + 1
	local label = Ui.text(b, {
		Name = "Label", Size = opts.Icon and UDim2.new(1, -46, 0.8, 0) or UDim2.new(1, -10, 0.8, 0), Position = opts.Icon and UDim2.new(0, 42, 0.44, 0) or UDim2.fromScale(0.5, 0.44),
		AnchorPoint = opts.Icon and Vector2.new(0, 0.5) or Vector2.new(0.5, 0.5), Text = opts.Text or "", TextSize = opts.TextSize or 20, TextScaled = opts.TextScaled, ZIndex = z,
		TextXAlignment = opts.Icon and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center,
	})
	if opts.TextScaled then
		new("UITextSizeConstraint", { MaxTextSize = opts.TextSize or 24 }, label)
	end
	if opts.Icon then
		Ui.text(b, { Name = "Icon", Size = UDim2.fromOffset(34, 34), Position = UDim2.new(0, 6, 0.44, 0), AnchorPoint = Vector2.new(0, 0.5), Text = opts.Icon, TextSize = 26, ZIndex = z, Outline = false })
	end
	b.MouseEnter:Connect(function()
		Ui.tween(scale, 0.12, { Scale = 1.07 })
	end)
	b.MouseLeave:Connect(function()
		Ui.tween(scale, 0.12, { Scale = 1 })
	end)
	b.MouseButton1Down:Connect(function()
		Ui.tween(scale, 0.06, { Scale = 0.93 })
	end)
	b.MouseButton1Up:Connect(function()
		Ui.tween(scale, 0.14, { Scale = 1.05 }, Enum.EasingStyle.Back)
	end)
	if opts.Click then
		b.Activated:Connect(opts.Click)
	end
	local fns = {
		inst = b,
		setColor = function(c)
			Ui.fill(b, c, true)
		end,
		setText = function(t)
			label.Text = t
		end,
	}
	return setmetatable({}, {
		__index = function(_, k)
			return fns[k] or b[k]
		end,
		__newindex = function(_, k, v)
			b[k] = v
		end,
	})
end

-- rounded cell with ink outline
function Ui.card(parent, props, color)
	local radius = props.Radius
	props.Radius = nil
	local f = new("Frame", props, parent)
	f.BackgroundColor3 = color or Ui.PANEL2
	Ui.corner(f, radius or 14)
	Ui.stroke(f, 3, Ui.INK)
	return f
end

function Ui.pill(parent, props)
	local f = new("Frame", props, parent)
	f.BackgroundColor3 = Ui.WHITE
	Ui.corner(f, UDim.new(0.5, 0))
	Ui.stroke(f, 3, Ui.INK)
	return f
end

-- window: bright body, overhanging title tab, red close square
function Ui.window(gui, title, size, color)
	local c = Ui.shade(color or "blue")
	local root = new("Frame", {
		Name = "Window_" .. title, Size = size, Position = UDim2.fromScale(0.5, 0.52), AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = c[2], Visible = false, ZIndex = 20,
	}, gui)
	Ui.corner(root, 22)
	Ui.stroke(root, 4, Ui.INK)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(c[1]:Lerp(c[2], 0.35), c[2]) }, root)
	local scale = new("UIScale", { Scale = 0.9 }, root)
	-- title tab overhangs the top-left corner
	local tab = new("Frame", { Name = "Header", Size = UDim2.fromOffset(math.clamp(#title * 19 + 60, 200, 640), 58), Position = UDim2.fromOffset(18, -30), BackgroundColor3 = Ui.WHITE, ZIndex = 22 }, root)
	Ui.corner(tab, 16)
	Ui.stroke(tab, 4, Ui.INK)
	Ui.fill(tab, { c[1], c[3]:Lerp(c[2], 0.35), c[3] }, true)
	Ui.text(tab, { Size = UDim2.new(1, -20, 0.84, 0), Position = UDim2.fromOffset(10, 0), Text = title, TextSize = 30, ZIndex = 23, Outline = 3 })
	local win = { root = root, header = tab }
	function win.open()
		root.Visible = true
		scale.Scale = 0.86
		Ui.tween(scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		if win.onOpen then
			win.onOpen()
		end
	end
	function win.close()
		Ui.tween(scale, 0.1, { Scale = 0.9 })
		task.delay(0.1, function()
			root.Visible = false
		end)
		if win.onClose then
			win.onClose()
		end
	end
	function win.toggle()
		if root.Visible then
			win.close()
		else
			win.open()
		end
	end
	Ui.button(root, { Text = "X", Color = "red", Size = UDim2.fromOffset(54, 54), Position = UDim2.new(1, -40, 0, -22), TextSize = 30, ZIndex = 24, Click = win.close })
	local inner = new("Frame", { Name = "Inner", Size = UDim2.new(1, -24, 1, -52), Position = UDim2.fromOffset(12, 40), BackgroundColor3 = Ui.WHITE, BackgroundTransparency = 0.72, ZIndex = 20 }, root)
	Ui.corner(inner, 16)
	local body = new("Frame", { Name = "Body", Size = UDim2.new(1, -44, 1, -72), Position = UDim2.fromOffset(22, 50), BackgroundTransparency = 1, ZIndex = 21 }, root)
	win.body = body
	return win
end

function Ui.scroll(parent, props)
	local s = new("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, ScrollBarImageColor3 = Ui.INK, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
	}, parent)
	for k, v in props do
		s[k] = v
	end
	return s
end

-- ===== 3D previews inside ViewportFrames (spin slowly while visible)
local previews = {}
function Ui.preview(parent, model: Model, props)
	local vp = new("ViewportFrame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = C(200, 200, 215), LightColor = C(255, 250, 240), LightDirection = Vector3.new(-1, -1, -1) }, parent)
	local spin, tilt, zoom = 0.8, 0.25, 1
	for k, v in props or {} do
		if k == "Spin" then
			spin = v
		elseif k == "Tilt" then
			tilt = v
		elseif k == "Zoom" then
			zoom = v
		else
			vp[k] = v
		end
	end
	local cam = new("Camera", { FieldOfView = 40 }, vp)
	vp.CurrentCamera = cam
	model.Parent = vp
	local cf, size = model:GetBoundingBox()
	local radius = math.max(size.X, size.Y, size.Z)
	local entry = { vp = vp, cam = cam, center = cf.Position, radius = radius, spin = spin, tilt = tilt, zoom = zoom, t = 0.6 }
	local d = radius * 1.25 * zoom + 1
	cam.CFrame = CFrame.new(entry.center + Vector3.new(math.sin(entry.t) * d, radius * tilt, math.cos(entry.t) * d), entry.center)
	if spin ~= 0 then
		table.insert(previews, entry)
		vp.Destroying:Connect(function()
			local i = table.find(previews, entry)
			if i then
				table.remove(previews, i)
			end
		end)
	end
	return vp
end

-- ===== icons drawn from simple shapes (no image assets): { shape, x, y, w, h, color, rotation }
local ICONS = {
	might = { { "c", 0, 0, 1, 1, C(255, 110, 60) }, { "r", 0.43, 0.1, 0.14, 0.8, C(255, 255, 255), 45 }, { "r", 0.2, 0.56, 0.36, 0.12, C(255, 222, 70), 45 } },
	coins = { { "c", 0, 0, 1, 1, C(255, 196, 30) }, { "c", 0.16, 0.16, 0.68, 0.68, C(255, 236, 130) }, { "r", 0.43, 0.3, 0.14, 0.4, C(214, 142, 6) } },
	chi = { { "c", 0, 0, 1, 1, C(34, 206, 196) }, { "c", 0.36, 0.12, 0.28, 0.28, C(255, 255, 255) }, { "c", 0.36, 0.58, 0.28, 0.28, C(20, 60, 110) } },
	gems = { { "r", 0.16, 0.16, 0.68, 0.68, C(170, 96, 255), 45 }, { "r", 0.34, 0.24, 0.26, 0.26, C(232, 204, 255), 45 } },
	souls = { { "c", 0.08, 0.2, 0.84, 0.8, C(200, 232, 255) }, { "c", 0.3, 0, 0.4, 0.5, C(200, 232, 255) }, { "c", 0.28, 0.5, 0.16, 0.16, C(24, 30, 66) }, { "c", 0.56, 0.5, 0.16, 0.16, C(24, 30, 66) } },
	karma = { { "c", 0, 0, 1, 1, C(255, 130, 200) }, { "c", 0.25, 0.25, 0.5, 0.5, C(255, 255, 255) } },
	blade = { { "r", 0.42, 0.02, 0.16, 0.8, C(240, 246, 255), 45 }, { "r", 0.16, 0.58, 0.4, 0.13, C(255, 222, 70), 45 }, { "r", 0.2, 0.72, 0.14, 0.24, C(120, 70, 50), 45 } },
	fist = { { "r", 0.12, 0.26, 0.76, 0.56, C(255, 204, 150) }, { "r", 0.3, 0.26, 0.05, 0.3, C(24, 30, 66) }, { "r", 0.48, 0.26, 0.05, 0.3, C(24, 30, 66) }, { "r", 0.66, 0.26, 0.05, 0.3, C(24, 30, 66) } },
	paw = { { "c", 0.24, 0.42, 0.52, 0.5, C(255, 255, 255) }, { "c", 0.06, 0.22, 0.26, 0.26, C(255, 255, 255) }, { "c", 0.37, 0.06, 0.26, 0.26, C(255, 255, 255) }, { "c", 0.68, 0.22, 0.26, 0.26, C(255, 255, 255) } },
	aura = { { "c", 0, 0, 1, 1, C(255, 255, 255) }, { "c", 0.16, 0.16, 0.68, 0.68, C(190, 120, 255) }, { "c", 0.34, 0.34, 0.32, 0.32, C(255, 240, 150) } },
	cloud = { { "c", 0.04, 0.4, 0.46, 0.46, C(255, 255, 255) }, { "c", 0.28, 0.18, 0.5, 0.56, C(255, 255, 255) }, { "c", 0.54, 0.42, 0.42, 0.42, C(255, 255, 255) } },
	chest = { { "r", 0.08, 0.26, 0.84, 0.6, C(186, 110, 60) }, { "r", 0.08, 0.44, 0.84, 0.12, C(255, 222, 70) }, { "r", 0.42, 0.4, 0.16, 0.24, C(255, 240, 150) } },
	trade = { { "r", 0.1, 0.24, 0.66, 0.16, C(255, 255, 255) }, { "r", 0.6, 0.14, 0.3, 0.3, C(255, 255, 255), 45 }, { "r", 0.24, 0.62, 0.66, 0.16, C(255, 240, 150) }, { "r", 0.1, 0.52, 0.3, 0.3, C(255, 240, 150), 45 } },
	crown = { { "r", 0.12, 0.5, 0.76, 0.34, C(255, 222, 70) }, { "c", 0.06, 0.24, 0.28, 0.28, C(255, 222, 70) }, { "c", 0.36, 0.12, 0.28, 0.28, C(255, 222, 70) }, { "c", 0.66, 0.24, 0.28, 0.28, C(255, 222, 70) } },
	gear = { { "c", 0.04, 0.04, 0.92, 0.92, C(230, 236, 250) }, { "c", 0.3, 0.3, 0.4, 0.4, C(92, 98, 132) } },
	star = { { "r", 0.22, 0.22, 0.56, 0.56, C(255, 240, 150) }, { "r", 0.22, 0.22, 0.56, 0.56, C(255, 240, 150), 45 } },
	lock = { { "c", 0.26, 0.04, 0.48, 0.56, C(230, 236, 250) }, { "r", 0.14, 0.4, 0.72, 0.54, C(255, 204, 40) } },
	check = { { "c", 0, 0, 1, 1, C(86, 214, 60) }, { "r", 0.42, 0.2, 0.14, 0.56, C(255, 255, 255), 40 }, { "r", 0.2, 0.52, 0.3, 0.14, C(255, 255, 255), 40 } },
	clock = { { "c", 0, 0, 1, 1, C(255, 255, 255) }, { "r", 0.45, 0.2, 0.1, 0.34, C(24, 30, 66) }, { "r", 0.45, 0.45, 0.3, 0.1, C(24, 30, 66) } },
}
function Ui.icon(parent, kind: string, size: number, props)
	local f = new("Frame", { Name = "Icon", Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1 }, parent)
	for k, v in props or {} do
		f[k] = v
	end
	local image = Icons.image(kind)
	if image then
		new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = image, ScaleType = Enum.ScaleType.Fit, ZIndex = f.ZIndex }, f)
		return f
	end
	for _, s in ICONS[kind] or ICONS.star do
		local p = new("Frame", { Position = UDim2.fromScale(s[2], s[3]), Size = UDim2.fromScale(s[4], s[5]), BackgroundColor3 = s[6], Rotation = s[7] or 0, BorderSizePixel = 0, ZIndex = f.ZIndex }, f)
		Ui.corner(p, s[1] == "c" and UDim.new(0.5, 0) or UDim.new(0.18, 0))
		Ui.stroke(p, math.max(1.5, size / 16), Ui.INK)
	end
	return f
end

-- row of tab buttons; returns select(id)
function Ui.tabs(parent, list, onPick, props)
	local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44) }, parent)
	for k, v in props or {} do
		row[k] = v
	end
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	local buttons = {}
	local function select(id)
		for bid, b in buttons do
			b.setColor(bid == id and "yellow" or "white")
		end
		onPick(id)
	end
	for i, t in list do
		buttons[t[1]] = Ui.button(row, { Text = t[2], Color = "white", Size = UDim2.fromOffset(t[3] or 120, 42), TextSize = 19, LayoutOrder = i, Click = function()
			select(t[1])
		end })
	end
	return select
end

-- true when the gui and every gui above it are shown (a closed window keeps its size, so size alone says nothing)
function Ui.onScreen(gui: Instance): boolean
	local g = gui
	while g do
		if g:IsA("GuiObject") then
			if not g.Visible then
				return false
			end
		elseif g:IsA("LayerCollector") then
			return g.Enabled
		else
			return false
		end
		g = g.Parent
	end
	return false
end

-- spinning 3D previews: only the ones on screen re-render, and the on-screen check runs a few times a second
-- instead of every frame, which matters on phones
local live, liveCheck = {}, 0
RunService.RenderStepped:Connect(function(dt)
	liveCheck -= dt
	if liveCheck <= 0 then
		liveCheck = 0.25
		table.clear(live)
		for _, p in previews do
			if p.vp.Parent and Ui.onScreen(p.vp) then
				table.insert(live, p)
			end
		end
	end
	for _, p in live do
		if p.vp.Parent then
			p.t += dt * p.spin
			local d = p.radius * 1.25 * p.zoom + 1
			p.cam.CFrame = CFrame.new(p.center + Vector3.new(math.sin(p.t) * d, p.radius * p.tilt, math.cos(p.t) * d), p.center)
		end
	end
end)

return Ui
