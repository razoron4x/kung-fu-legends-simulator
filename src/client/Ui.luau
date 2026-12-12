-- "Midnight Lacquer" UI kit: deep indigo panels with a gold hairline, cinnabar / jade / azure buttons with a lipped
-- bottom edge, bold white lettering. Everything in the game's UI is built from these helpers so it reads as one style.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Ui = {}
local C = Color3.fromRGB

Ui.INK = C(16, 10, 30)
Ui.PANEL = C(32, 22, 56)
Ui.PANEL2 = C(46, 33, 78)
Ui.GOLD = C(255, 204, 92)
Ui.WHITE = Color3.new(1, 1, 1)
Ui.TITLE = Enum.Font.GothamBlack
Ui.BODY = Enum.Font.GothamBold

-- { light, main, dark }
Ui.colors = {
	gold = { C(255, 232, 140), C(255, 190, 54), C(196, 120, 12) },
	red = { C(255, 140, 130), C(232, 62, 74), C(150, 24, 46) },
	jade = { C(150, 255, 190), C(50, 205, 130), C(16, 120, 82) },
	azure = { C(150, 220, 255), C(50, 140, 250), C(24, 70, 190) },
	violet = { C(206, 160, 255), C(140, 80, 240), C(80, 36, 172) },
	slate = { C(150, 150, 182), C(92, 90, 128), C(52, 50, 82) },
	night = { C(84, 70, 130), C(52, 40, 92), C(30, 22, 60) },
}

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
	return new("UICorner", { CornerRadius = typeof(r) == "UDim" and r or UDim.new(0, r or 10) }, parent)
end

function Ui.stroke(parent, thick, color, transparency)
	return new("UIStroke", { Color = color or Ui.INK, Thickness = thick or 2, Transparency = transparency or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }, parent)
end

function Ui.shade(color)
	if typeof(color) == "string" then
		return Ui.colors[color] or Ui.colors.gold
	elseif typeof(color) == "table" then
		return color
	end
	local h, s, v = color:ToHSV()
	return { Color3.fromHSV(h, s * 0.5, math.min(1, v * 1.2 + 0.1)), color, Color3.fromHSV(h, math.min(1, s * 1.1), v * 0.6) }
end

function Ui.fill(parent, color, lip)
	local c = Ui.shade(color)
	local seq
	if lip then
		seq = ColorSequence.new({
			ColorSequenceKeypoint.new(0, c[1]), ColorSequenceKeypoint.new(0.18, c[2]), ColorSequenceKeypoint.new(0.8, c[2]:Lerp(c[3], 0.3)),
			ColorSequenceKeypoint.new(0.82, c[3]), ColorSequenceKeypoint.new(1, c[3]),
		})
	else
		seq = ColorSequence.new({ ColorSequenceKeypoint.new(0, c[1]), ColorSequenceKeypoint.new(0.4, c[2]), ColorSequenceKeypoint.new(1, c[3]) })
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
		new("UIStroke", { Color = Ui.INK, Thickness = thick or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, LineJoinMode = Enum.LineJoinMode.Round }, l)
	end
	return l
end

-- raised lacquer button. opts: Text, Color, Size, Position, AnchorPoint, TextSize, Click, Parent
function Ui.button(parent, opts)
	local b = new("TextButton", {
		Name = opts.Name or "Button", Text = "", AutoButtonColor = false, Size = opts.Size or UDim2.fromOffset(140, 48),
		Position = opts.Position or UDim2.new(), AnchorPoint = opts.AnchorPoint or Vector2.zero, BackgroundColor3 = Ui.WHITE,
		LayoutOrder = opts.LayoutOrder or 0, ZIndex = opts.ZIndex or 1,
	}, parent)
	Ui.corner(b, opts.Radius or 12)
	Ui.stroke(b, 2.5, Ui.INK)
	Ui.fill(b, opts.Color or "gold", true)
	local scale = new("UIScale", {}, b)
	local label = Ui.text(b, {
		Name = "Label", Size = UDim2.new(1, -10, 0.82, 0), Position = UDim2.fromScale(0.5, 0.42), AnchorPoint = Vector2.new(0.5, 0.5),
		Text = opts.Text or "", TextSize = opts.TextSize or 20, TextScaled = opts.TextScaled, ZIndex = (opts.ZIndex or 1) + 1,
	})
	if opts.TextScaled then
		new("UITextSizeConstraint", { MaxTextSize = opts.TextSize or 24 }, label)
	end
	b.MouseEnter:Connect(function()
		Ui.tween(scale, 0.12, { Scale = 1.06 })
	end)
	b.MouseLeave:Connect(function()
		Ui.tween(scale, 0.12, { Scale = 1 })
	end)
	b.MouseButton1Down:Connect(function()
		Ui.tween(scale, 0.06, { Scale = 0.94 })
	end)
	b.MouseButton1Up:Connect(function()
		Ui.tween(scale, 0.1, { Scale = 1.04 })
	end)
	if opts.Click then
		b.Activated:Connect(opts.Click)
	end
	local fns = {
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
	})end

-- dark panel with gold hairline. Returns frame
function Ui.card(parent, props, color)
	local f = new("Frame", props, parent)
	f.BackgroundColor3 = color or Ui.PANEL
	Ui.corner(f, props.Radius or 14)
	Ui.stroke(f, 2, Ui.INK)
	return f
end

function Ui.pill(parent, props)
	local f = new("Frame", props, parent)
	f.BackgroundColor3 = Ui.WHITE
	Ui.corner(f, UDim.new(0.5, 0))
	Ui.stroke(f, 2.5, Ui.INK)
	return f
end

-- modal window: header with title + close, scrolling or plain body
function Ui.window(gui, title, size, color)
	local root = new("Frame", {
		Name = "Window_" .. title, Size = size, Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Ui.PANEL, Visible = false, ZIndex = 20,
	}, gui)
	Ui.corner(root, 18)
	Ui.stroke(root, 3, Ui.INK)
	local inner = new("UIStroke", { Color = Ui.GOLD, Thickness = 1.5, Transparency = 0.45, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, new("Frame", {
		Size = UDim2.new(1, -10, 1, -10), Position = UDim2.fromOffset(5, 5), BackgroundTransparency = 1, ZIndex = 20,
	}, root))
	inner.Parent.Parent = root
	Ui.corner(inner.Parent, 14)
	local grad = new("UIGradient", { Rotation = 90, Color = ColorSequence.new(C(48, 34, 84), C(26, 18, 48)) }, root)
	local scale = new("UIScale", { Scale = 0.9 }, root)
	local header = new("Frame", { Name = "Header", Size = UDim2.new(1, 0, 0, 56), BackgroundColor3 = Ui.WHITE, ZIndex = 21 }, root)
	Ui.corner(header, 18)
	Ui.fill(header, color or "violet", true)
	Ui.stroke(header, 3, Ui.INK)
	Ui.text(header, { Size = UDim2.new(1, -80, 0.9, 0), Position = UDim2.fromOffset(20, 0), Text = title, TextSize = 28, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 22 })
	local win = { root = root, header = header }
	function win.open()
		root.Visible = true
		scale.Scale = 0.9
		Ui.tween(scale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
		if win.onOpen then
			win.onOpen()
		end
	end
	function win.close()
		Ui.tween(scale, 0.12, { Scale = 0.92 })
		task.delay(0.12, function()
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
	Ui.button(header, {
		Text = "X", Color = "red", Size = UDim2.fromOffset(42, 40), Position = UDim2.new(1, -52, 0, 8), TextSize = 22, ZIndex = 22, Click = win.close,
	})
	local body = new("Frame", { Name = "Body", Size = UDim2.new(1, -28, 1, -78), Position = UDim2.fromOffset(14, 66), BackgroundTransparency = 1, ZIndex = 21 }, root)
	win.body = body
	return win
end

function Ui.scroll(parent, props)
	local s = new("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = Ui.GOLD, CanvasSize = UDim2.new(),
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
	local vp = new("ViewportFrame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = C(180, 170, 200), LightColor = C(255, 240, 220), LightDirection = Vector3.new(-1, -1, -1) }, parent)
	for k, v in props or {} do
		vp[k] = v
	end
	local cam = new("Camera", {}, vp)
	vp.CurrentCamera = cam
	model.Parent = vp
	local cf, size = model:GetBoundingBox()
	local radius = math.max(size.X, size.Y, size.Z)
	local entry = { vp = vp, cam = cam, center = cf.Position, radius = radius, spin = (props and props.Spin) or 0.8, tilt = (props and props.Tilt) or 0.25, model = model, t = math.random() * 6 }
	table.insert(previews, entry)
	vp.Destroying:Connect(function()
		local i = table.find(previews, entry)
		if i then
			table.remove(previews, i)
		end
	end)
	return vp
end

RunService.RenderStepped:Connect(function(dt)
	for _, p in previews do
		if p.vp.Parent and p.vp.AbsoluteSize.X > 0 and p.vp.Visible then
			p.t += dt * p.spin
			local d = p.radius * 1.35 + 1
			p.cam.CFrame = CFrame.new(p.center + Vector3.new(math.sin(p.t) * d, p.radius * p.tilt, math.cos(p.t) * d), p.center)
		end
	end
end)

-- count-up tween helper for numbers on labels
function Ui.countTo(label: TextLabel, from: number, to: number, fmt, secs)
	local t0 = os.clock()
	local id = (label:GetAttribute("cid") or 0) + 1
	label:SetAttribute("cid", id)
	task.spawn(function()
		while label.Parent and label:GetAttribute("cid") == id do
			local u = math.clamp((os.clock() - t0) / (secs or 0.35), 0, 1)
			label.Text = fmt(from + (to - from) * (1 - (1 - u) ^ 3))
			if u >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end
	end)
end

return Ui
