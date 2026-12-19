-- The always-on screen: stat stack on the left edge, square menu buttons on the right edge, rank banner on
-- top, training buttons and combo meter at the bottom, plus toasts, flying "+N" popups, boost timers, the
-- tutorial hint, island banner and the duel bar.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local Ui = require(script.Parent.Ui)
local Icons = require(ReplicatedStorage.Shared.Icons)

local Hud = {}
local C = Color3.fromRGB
local new = Ui.new

local STATS = {
	{ key = "might", name = "MIGHT", color = "orange" },
	{ key = "coins", name = "COINS", color = "yellow" },
	{ key = "chi", name = "CHI", color = "teal" },
	{ key = "gems", name = "GEMS", color = "purple" },
	{ key = "souls", name = "SOULS", color = "navy" },
}
local MENU = {
	{ "shop", "SHOP", "red", "blade" }, { "styles", "KUNG FU", "blue", "fist" },
	{ "pets", "PETS", "green", "paw" }, { "auras", "AURAS", "purple", "aura" },
	{ "travel", "TRAVEL", "teal", "cloud" }, { "rewards", "REWARDS", "yellow", "chest" },
	{ "trade", "TRADE", "orange", "trade" }, { "boards", "TOP", "pink", "crown" },
	{ "store", "STORE", "yellow", "gems" }, { "settings", "MENU", "grey", "gear" },
}
-- menu buttons left off the compact (phone) layout; they are still reachable from the SHOP and MENU windows
local MOBILE_HIDDEN = { styles = true, pets = true, auras = true, boards = true }
local HINTS = {
	"Click to swing your blade and fill your belt with Might!",
	"Belt full! Press SELL NOW to turn Might into Coins.",
	"Open the SHOP and buy a stronger blade.",
	"Press 2 for Kung Fu, then strike to earn Chi.",
	"You have enough Chi! Hatch a pet at the Pet Hatchery.",
}

function Hud.build(app, ctx)
	local player = ctx.player
	local hud = {}
	local scale = new("UIScale", {}, app)
	local function fit()
		local cam = workspace.CurrentCamera
		local v = cam and cam.ViewportSize or Vector2.new(1280, 720)
		scale.Scale = math.clamp(math.min(v.X / 1280, v.Y / 720), 0.55, 1.6)
		-- UIScale also scales the frame itself, so shrink it back to exactly the screen
		app.Size = UDim2.fromScale(1 / scale.Scale, 1 / scale.Scale)
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

	local root = new("Frame", { Name = "Hud", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, app)
	hud.root = root

	-- phones and small windows get a compact layout; PC stays as it was
	local UIS = game:GetService("UserInputService")
	local camV = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	local compact = (UIS.TouchEnabled and not UIS.KeyboardEnabled) or camV.Y < 520
	hud.compact = compact
	local function shrink(inst, s)
		if compact then
			new("UIScale", { Scale = s }, inst)
		end
	end

	-- ===== left: stat stack
	local blocks = {}
	local stack = new("Frame", { Name = "Stats", Position = UDim2.new(0, 12, 0.5, -150), Size = UDim2.fromOffset(230, 300), BackgroundTransparency = 1 }, root)
	new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, stack)
	shrink(stack, 1.1)
	if compact then
		stack.Position = UDim2.new(0, 2, 0.5, -170) -- hard against the left edge
	end
	for i, s in STATS do
		local b = new("Frame", { Name = s.key, Size = UDim2.fromOffset(i == 1 and 230 or 200, i == 1 and 58 or 46), LayoutOrder = i, BackgroundColor3 = Ui.WHITE }, stack)
		Ui.corner(b, 14)
		Ui.stroke(b, 3, Ui.INK)
		Ui.fill(b, s.color, true)
		Ui.gloss(b, 14)
		Ui.icon(b, s.key, i == 1 and 46 or 38, { Position = UDim2.new(0, -6, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), ZIndex = 3 })
		local value = Ui.text(b, { Name = "Value", Position = UDim2.fromOffset(46, i == 1 and 2 or 0), Size = UDim2.new(1, -56, 0, i == 1 and 30 or 38), Text = "0", TextSize = i == 1 and 22 or 24, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 2 })
		local entry = { frame = b, value = value, scale = new("UIScale", {}, b) }
		if i == 1 then
			local bar = new("Frame", { Position = UDim2.new(0, 46, 1, -22), Size = UDim2.new(1, -56, 0, 12), BackgroundColor3 = Ui.INK }, b)
			Ui.corner(bar, 6)
			entry.fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C(255, 255, 255) }, bar)
			Ui.corner(entry.fill, 6)
		end
		blocks[s.key] = entry
	end

	local shown = {}
	local function setStat(key, v)
		local e = blocks[key]
		if not e then
			return
		end
		if key == "might" then
			local cap = player:GetAttribute("cap") or 60
			e.value.Text = Util.fmt(v) .. " / " .. Util.fmt(cap)
			local frac = math.clamp(v / math.max(1, cap), 0, 1)
			e.fill.Size = UDim2.fromScale(frac, 1)
			e.fill.BackgroundColor3 = frac >= 1 and C(255, 90, 90) or C(255, 255, 255)
		else
			e.value.Text = Util.fmt(v)
		end
		if shown[key] and v > shown[key] then
			e.scale.Scale = 1.1
			Ui.tween(e.scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		end
		shown[key] = v
	end
	for _, s in STATS do
		player:GetAttributeChangedSignal(s.key):Connect(function()
			setStat(s.key, player:GetAttribute(s.key) or 0)
		end)
		setStat(s.key, player:GetAttribute(s.key) or 0)
	end
	player:GetAttributeChangedSignal("cap"):Connect(function()
		setStat("might", player:GetAttribute("might") or 0)
	end)

	-- ===== right: menu buttons, two columns
	-- Phones get six buttons instead of ten so the column stays clear of Roblox's jump button: Kung Fu, Pets
	-- and Auras are tabs inside the SHOP, and TOP moved into the MENU window.
	local list = MENU
	if compact then
		list = {}
		for _, m in MENU do
			if not MOBILE_HIDDEN[m[1]] then
				table.insert(list, m)
			end
		end
	end
	local menu = new("Frame", { Name = "Menu", Position = UDim2.new(1, -12, 0.5, -36), AnchorPoint = Vector2.new(1, 0.5), Size = UDim2.fromOffset(170, 430), BackgroundTransparency = 1 }, root)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(78, 78), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Right }, menu)
	hud.menu = {}
	if compact then
		-- three rows, sitting in the upper half of the right edge, well above the jump button
		menu.Size = UDim2.fromOffset(170, 254)
		menu.Position = UDim2.new(1, -2, 0.5, -120)
		shrink(menu, 1.1) -- a touch smaller than before (1.15), still an easy thumb target
	end
	for i, m in list do
		local b = Ui.button(menu, { Name = m[1], Text = "", Color = m[3], LayoutOrder = i, Radius = 18, Click = function()
			ctx.open(m[1])
		end })
		local art = Icons.image("menu_" .. m[1]) and ("menu_" .. m[1])
		Ui.icon(b.inst, art or m[4], art and 50 or 40, { Position = UDim2.new(0.5, 0, 0.4, 0), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 2 })
		Ui.text(b.inst, { Position = UDim2.new(0, 0, 1, -24), Size = UDim2.new(1, 0, 0, 18), Text = m[2], TextSize = 14, ZIndex = 3 })
		hud.menu[m[1]] = b
	end

	-- ===== top: rank banner
	local rank = Ui.button(root, { Name = "Rank", Text = "", Color = "navy", Size = UDim2.fromOffset(270, 42), Position = UDim2.new(0.5, 0, 0, 6), AnchorPoint = Vector2.new(0.5, 0), Radius = 13, Click = function()
		ctx.open("shop", "ranks")
	end })
	shrink(rank.inst, 1.25)
	local rankName = Ui.text(rank.inst, { Position = UDim2.fromOffset(12, 1), Size = UDim2.new(1, -24, 0, 22), Text = "", TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2 })
	local rankMult = Ui.text(rank.inst, { Position = UDim2.fromOffset(12, 1), Size = UDim2.new(1, -24, 0, 22), Text = "", TextSize = 14, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Ui.GOLD, ZIndex = 2 })
	local rbar = new("Frame", { Position = UDim2.new(0, 12, 1, -19), Size = UDim2.new(1, -24, 0, 11), BackgroundColor3 = Ui.INK, ZIndex = 2 }, rank.inst)
	Ui.corner(rbar, 8)
	local rfill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.GOLD, ZIndex = 2 }, rbar)
	Ui.corner(rfill, 8)
	local rtext = Ui.text(rbar, { Size = UDim2.fromScale(1, 1), Text = "", TextSize = 10, ZIndex = 3, Outline = 2 })
	local rankBadge = new("ImageLabel", { Position = UDim2.new(0, -22, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(56, 56), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 4 }, rank.inst)
	local function drawRank()
		local d = ctx.state
		local r = player:GetAttribute("rank") or 1
		rankBadge.Image = Icons.rank(r) or ""
		local def = Config.ranks[math.clamp(r, 1, #Config.ranks)]
		rankName.Text = ("RANK %d  %s"):format(r, def.name:upper())
		local g = Util.G(d)
		rankMult.Text = "x" .. (g < 100 and (string.format("%.1f", g):gsub("%.0$", "")) or Util.fmt(g))
		local price = Util.rankPrice(d, r + 1)
		if price == math.huge then
			rfill.Size = UDim2.fromScale(1, 1)
			rtext.Text = "MAX RANK"
		else
			local frac = math.clamp((player:GetAttribute("coins") or 0) / math.max(1, price), 0, 1)
			rfill.Size = UDim2.fromScale(frac, 1)
			rfill.BackgroundColor3 = frac >= 1 and C(120, 255, 120) or Ui.GOLD
			rtext.Text = frac >= 1 and "RANK UP READY! CLICK" or (Util.fmt(player:GetAttribute("coins") or 0) .. " / " .. Util.fmt(price) .. " Coins")
		end
	end
	player:GetAttributeChangedSignal("coins"):Connect(drawRank)
	player:GetAttributeChangedSignal("rank"):Connect(drawRank)

	-- boost timers under the rank banner
	local boosts = new("Frame", { Name = "Boosts", Position = UDim2.new(0.5, 0, 0, 53), AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(600, 30), BackgroundTransparency = 1 }, root)
	shrink(boosts, 1.1)
	-- phones: the rank bar and the zone tag sit at the very top of the screen, pulled up over Roblox's top bar strip
	-- (the top-left buttons are far to the left of the centred bar)
	local function placeTop()
		if not compact then
			return
		end
		local inset = game:GetService("GuiService"):GetGuiInset().Y / math.max(0.01, scale.Scale)
		rank.inst.Position = UDim2.new(0.5, 0, 0, 2 - inset)
		boosts.Position = UDim2.new(0.5, 0, 0, 2 - inset + 57)
	end
	placeTop()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(placeTop)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) }, boosts)
	local boostPills = {}
	for _, b in { { "coins", "x2 COINS", "yellow" }, { "chi", "x2 CHI", "teal" }, { "autosell", "AUTO-SELL", "green" }, { "auto", "AUTO-TRAIN", "blue" }, { "luck", "x2 LUCK", "purple" } } do
		local pill = new("Frame", { Size = UDim2.fromOffset(142, 28), Visible = false, BackgroundColor3 = Ui.WHITE }, boosts)
		Ui.corner(pill, 14)
		Ui.stroke(pill, 3, Ui.INK)
		Ui.fill(pill, b[3], true)
		boostPills[b[1]] = { pill = pill, label = Ui.text(pill, { Size = UDim2.fromScale(1, 0.86), Text = "", TextSize = 14 }), name = b[2] }
	end
	-- Friend Boost pill: shows while Roblox friends share the server
	local friendPill = new("Frame", { Name = "FriendBoost", LayoutOrder = 5, Size = UDim2.fromOffset(150, 28), Visible = false, BackgroundColor3 = Ui.WHITE }, boosts)
	Ui.corner(friendPill, 14)
	Ui.stroke(friendPill, 3, Ui.INK)
	Ui.fill(friendPill, "pink", true)
	local friendText = Ui.text(friendPill, { Size = UDim2.fromScale(1, 0.86), Text = "", TextSize = 14 })
	local function drawFriends()
		local n = math.min(player:GetAttribute("friends") or 0, Config.FRIEND_MAX)
		friendPill.Visible = n > 0
		friendText.Text = ("FRIENDS +%d%%"):format(math.floor(n * Config.FRIEND_BOOST * 100 + 0.5))
	end
	player:GetAttributeChangedSignal("friends"):Connect(drawFriends)
	drawFriends()
	-- v35 Season Pass button: always on, shows the tier and lights up when a reward is waiting
	local seasonBtn = Ui.button(boosts, { Name = "Season", Text = "SEASON", Color = "teal", Size = UDim2.fromOffset(150, 28), LayoutOrder = 10, Radius = 14, TextSize = 14, TextScaled = true, Click = function()
		ctx.open("season")
	end })
	local function drawSeason()
		local d = ctx.state
		if not d or not d.season then
			return
		end
		local xp = player:GetAttribute("sxp") or d.season.xp or 0
		local tier = math.min(math.floor(xp / Config.SEASON.tierXp), #Config.SEASON.rewards)
		local waiting = false
		for t = 1, tier do
			local free, prem = Util.seasonClaimable(d, t)
			if free or prem then
				waiting = true
				break
			end
		end
		seasonBtn.setText(("SEASON  T%d%s"):format(tier, waiting and "  !" or ""))
		seasonBtn.setColor(waiting and "green" or "teal")
	end
	local serverOffset = 0
	function hud.setClock(serverTime)
		serverOffset = serverTime - os.time()
	end
	task.spawn(function()
		while true do
			local d = ctx.state
			local now = os.time() + serverOffset
			for key, p in boostPills do
				local left
				if key == "auto" then
					left = Util.has(d, "autoswing") and 0 or (player:GetAttribute("auto") or 0)
					p.pill.Visible = ctx.auto and left > 0
				else
					left = ((d.boosts and d.boosts[key]) or 0) - now
					p.pill.Visible = left > 0
				end
				if p.pill.Visible then
					p.label.Text = p.name .. "  " .. Util.time(left)
				end
			end
			drawSeason()
			task.wait(1)
		end
	end)

	-- ===== bottom: training buttons + combo meter
	-- Hotbar: slot 1 is the blade, slot 2 the Kung Fu style. Press the key (or click) to take it out, press it
	-- again to put it away. Small AUTO and AURA toggles sit either side; touch screens also get a STRIKE button.
	local bar = new("Frame", { Name = "Actions", Position = UDim2.new(0.5, 0, 1, -12), AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(420, 84), BackgroundTransparency = 1 }, root)
	shrink(bar, 1.3)
	local slots = {}
	for i, s in { { "blade", "sword", "orange" }, { "fist", "style", "teal" } } do
		local b = Ui.button(bar, { Text = "", Color = "navy", Size = UDim2.fromOffset(76, 76), Position = UDim2.fromOffset(i == 1 and 128 or 216, 4), Radius = 16, Click = function()
			ctx.setMode(s[1], true)
		end })
		local pic = new("ImageLabel", { Size = UDim2.fromScale(0.82, 0.82), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 2 }, b.inst)
		local alt = Ui.icon(b.inst, s[1], 44, { Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 2 })
		Ui.text(b.inst, { Position = UDim2.fromOffset(6, 2), Size = UDim2.fromOffset(18, 18), Text = tostring(i), TextSize = 16, ZIndex = 4 })
		local function draw()
			local image = Icons.item(s[2], player:GetAttribute(s[2]) or "")
			pic.Image = image or ""
			alt.Visible = image == nil
		end
		player:GetAttributeChangedSignal(s[2]):Connect(draw)
		draw()
		slots[s[1]] = { btn = b, on = s[3], scale = new("UIScale", {}, pic) }
	end
	local autoBtn = Ui.button(bar, { Text = "AUTO", Color = "grey", Size = UDim2.fromOffset(84, 40), Position = UDim2.fromOffset(304, 38), TextSize = 16, Click = function()
		ctx.toggleAuto()
	end })
	local auraBtn = Ui.button(bar, { Text = "AURA ON", Color = "purple", Size = UDim2.fromOffset(96, 40), Position = UDim2.fromOffset(20, 38), TextSize = 15, Click = function()
		-- with no aura on the button does nothing but say so, in small red text above the hotbar
		if player:GetAttribute("aura") == nil then
			local note = root:FindFirstChild("NoAuraNote")
			if not note then
				note = Instance.new("TextLabel")
				note.Name = "NoAuraNote"
				note.BackgroundTransparency = 1
				note.AnchorPoint = Vector2.new(0.5, 1)
				note.Position = UDim2.new(0.5, 0, 1, -156)
				note.Size = UDim2.fromOffset(520, 28)
				note.Font = Enum.Font.GothamBold
				note.TextSize = 22
				note.TextColor3 = Color3.fromRGB(255, 70, 70)
				note.TextStrokeTransparency = 0.25
				note.Text = "No aura. Buy one at the Aura Shrine."
				note.ZIndex = 20
				note.Parent = root
			end
			note.Visible = true
			local stamp = os.clock()
			note:SetAttribute("stamp", stamp)
			task.delay(2.5, function()
				if note:GetAttribute("stamp") == stamp then
					note.Visible = false
				end
			end)
			return
		end
		local ok, msg = ctx.call("aura_toggle")
		if not ok and msg then
			hud.toast(msg, "info")
		end
	end })
	local auraPic = Icons.image("aura_on") and new("ImageLabel", { Size = UDim2.fromOffset(34, 34), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 4 }, auraBtn.inst)
	local function drawAura()
		local has = player:GetAttribute("aura") ~= nil
		local hidden = player:GetAttribute("auraHide") == true
		hidden = hidden or not has
		auraBtn.setColor(hidden and "grey" or "purple")
		local pic = Icons.image(hidden and "aura_off" or "aura_on")
		if auraPic and pic then
			auraPic.Image = pic
			auraBtn.setText("")
		else
			auraBtn.setText(hidden and "AURA OFF" or "AURA ON")
		end
	end
	player:GetAttributeChangedSignal("aura"):Connect(drawAura)
	player:GetAttributeChangedSignal("auraHide"):Connect(drawAura)
	drawAura()
	local touch = game:GetService("UserInputService").TouchEnabled
	hud.strike = Ui.button(root, { Text = "STRIKE!", Color = "red", Size = UDim2.fromOffset(130, 130), Position = UDim2.new(1, -210, 1, -150), AnchorPoint = Vector2.new(1, 1), TextSize = 24, Radius = 65 })
	hud.strike.inst.Visible = touch
	if compact then
		-- keep it left of Roblox's jump button and clear of the menu column
		hud.strike.inst.Size = UDim2.fromOffset(120, 120)
		hud.strike.inst.Position = UDim2.new(1, -250, 1, -24)
	end
	-- BLOCK: only shows where other players can hit you (sparring zones and duels). PC also has the G key.
	-- touch: just left of STRIKE. PC: where the touch STRIKE button would be (it is hidden there).
	hud.block = Ui.button(root, { Text = touch and "BLOCK" or "BLOCK [G]", Color = "blue", Size = UDim2.fromOffset(touch and 90 or 120, touch and 90 or 56), Position = touch and UDim2.new(1, -350, 1, -150) or UDim2.new(1, -24, 1, -150), AnchorPoint = Vector2.new(1, 1), TextSize = touch and 18 or 17, Radius = touch and 45 or 16 })
	hud.block.inst.Visible = false
	if compact then
		-- phones: stacked right above STRIKE, so it stays clear of the hotbar and the jump button
		hud.block.inst.Size = UDim2.fromOffset(80, 80)
		hud.block.inst.Position = UDim2.new(1, -270, 1, -152)
	end
	function hud.setBlocking(on)
		hud.block.setColor(on and "green" or "blue")
		hud.block.setText(on and "BLOCKING" or (touch and "BLOCK" or "BLOCK [G]"))
	end
	-- the zone tag and the duel bar call this
	local inSpar, inDuel = false, false
	local function showBlock()
		hud.block.inst.Visible = inSpar or inDuel
	end
	function hud.setMode(m)
		for key, s in slots do
			local on = key == m
			s.btn.setColor(on and s.on or "navy")
			Ui.tween(s.scale, 0.15, { Scale = on and 1.12 or 0.9 }, Enum.EasingStyle.Back)
		end
		hud.strike.setColor(m == "fist" and "blue" or "red")
	end
	function hud.setAuto(on)
		autoBtn.setColor(on and "green" or "grey")
		autoBtn.setText(on and "AUTO ON" or "AUTO")
	end

	-- zone tag: tells you whether other players can hit you where you stand
	local zone = new("Frame", { Name = "Zone", LayoutOrder = -1, Size = UDim2.fromOffset(130, 22), BackgroundColor3 = C(70, 200, 110) }, boosts)
	Ui.corner(zone, 13)
	Ui.stroke(zone, 2.5, Ui.INK)
	local zoneText = Ui.text(zone, { Size = UDim2.fromScale(1, 1), Text = "SAFE ZONE", TextSize = 11 })
	task.spawn(function()
		local last
		while true do
			task.wait(0.3)
			local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if hrp then
				local safe = false
				for _, def in Config.islands do
					local dx, dz = hrp.Position.X - def.pos.X, hrp.Position.Z - def.pos.Z
					if dx * dx + dz * dz <= Config.SAFE_RADIUS ^ 2 and math.abs(hrp.Position.Y - def.pos.Y) < 40 then
						safe = true
					end
				end
				-- the boss isles have no PVP either (same test as World.arenaAt)
				local home = Config.islands[1].pos
				for _, a in Config.ARENAS do
					local dx = hrp.Position.X - (home.X + math.cos(a.angle) * a.dist)
					local dz = hrp.Position.Z - (home.Z + math.sin(a.angle) * a.dist)
					if dx * dx + dz * dz <= (a.r + 4) ^ 2 and math.abs(hrp.Position.Y - home.Y) < 70 then
						safe = true
					end
				end
				if safe ~= last then
					last = safe
					zone.BackgroundColor3 = safe and C(70, 200, 110) or C(240, 80, 90)
					zoneText.Text = safe and "SAFE ZONE" or "SPARRING ZONE"
					inSpar = not safe
					showBlock()
				end
			end
		end
	end)

	-- SELL NOW: shows while the belt is full. One press asks to confirm, the second teleports to the SELL ring.
	local sellBtn = Ui.button(root, { Text = "BELT FULL  -  SELL NOW", Color = "yellow", Size = UDim2.fromOffset(270, 44), Position = UDim2.new(0.5, 0, 1, -236), ZIndex = 5, AnchorPoint = Vector2.new(0.5, 1), TextSize = 17 })
	sellBtn.inst.Visible = false
	local sellArmed = 0
	sellBtn.inst.Activated:Connect(function()
		if os.clock() - sellArmed < 4 then
			sellArmed = 0
			sellBtn.setText("BELT FULL  -  SELL NOW")
			sellBtn.setColor("yellow")
			local ok, msg = ctx.call("sell_tp")
			if not ok and msg and msg ~= "" then
				hud.toast(msg, "info")
			end
		else
			sellArmed = os.clock()
			sellBtn.setText("CONFIRM: TELEPORT AND SELL")
			sellBtn.setColor("green")
			task.delay(4, function()
				if sellArmed ~= 0 and os.clock() - sellArmed >= 3.9 then
					sellArmed = 0
					sellBtn.setText("BELT FULL  -  SELL NOW")
					sellBtn.setColor("yellow")
				end
			end)
		end
	end)
	local function drawSell()
		local full = (player:GetAttribute("might") or 0) >= (player:GetAttribute("cap") or 60) and (player:GetAttribute("might") or 0) > 0
		sellBtn.inst.Visible = full
	end
	player:GetAttributeChangedSignal("might"):Connect(drawSell)
	player:GetAttributeChangedSignal("cap"):Connect(drawSell)
	drawSell()

	local combo = new("Frame", { Position = UDim2.new(0.5, 0, 1, -116), AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(360, 56), BackgroundTransparency = 1, Visible = false }, root)
	shrink(combo, 1.0)
	local comboText = Ui.text(combo, { Size = UDim2.new(1, 0, 0, 34), Text = "", TextSize = 30, TextColor3 = Ui.GOLD, Outline = 3 })
	local comboScale = new("UIScale", {}, comboText)
	local cbar = new("Frame", { Position = UDim2.new(0.5, 0, 0, 38), AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(260, 14), BackgroundColor3 = Ui.INK }, combo)
	Ui.corner(cbar, 7)
	Ui.stroke(cbar, 3, Ui.INK)
	local cfill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.GOLD }, cbar)
	Ui.corner(cfill, 7)
	local moveText = Ui.text(combo, { Position = UDim2.fromOffset(0, -22), Size = UDim2.new(1, 0, 0, 20), Text = "", TextSize = 17 })
	local comboT = 0
	function hud.updateCombo(count, frac, flow, _, kind, ringMult, moveName)
		comboT = os.clock()
		combo.Visible = count >= 3
		comboText.Text = ("COMBO x%d%s"):format(count, flow and "  DUAL FLOW!" or "")
		comboText.TextColor3 = flow and C(255, 130, 220) or Ui.GOLD
		cfill.Size = UDim2.fromScale(frac, 1)
		moveText.Text = (moveName or "") .. (ringMult and ringMult > 1 and ("   RING x" .. ringMult) or "")
		comboScale.Scale = 1.18
		Ui.tween(comboScale, 0.15, { Scale = 1 })
	end
	RunService.Heartbeat:Connect(function()
		if combo.Visible and os.clock() - comboT > 1.3 then
			combo.Visible = false
		end
	end)

	-- ===== flying "+N" popups: pop near the middle, then fly to their stat block
	local pops = 0
	function hud.pop(kind: string, text: string)
		if pops > 14 or not root.Visible then
			return
		end
		pops += 1
		local block = blocks[kind]
		local f = new("Frame", { Size = UDim2.fromOffset(170, 40), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 8,
			Position = UDim2.new(0.5, math.random(-190, 190), 0.5, math.random(-150, 10)) }, root)
		Ui.icon(f, kind, 34, { Position = UDim2.fromOffset(0, 3), ZIndex = 8 })
		local label = Ui.text(f, { Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -40, 1, 0), Text = text, TextSize = 28, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8, Outline = 3 })
		local s = new("UIScale", { Scale = 0.3 }, f)
		Ui.tween(s, 0.16, { Scale = 1.1 }, Enum.EasingStyle.Back)
		task.delay(0.42, function()
			local target = block and UDim2.fromOffset(block.frame.AbsolutePosition.X / scale.Scale + 110, block.frame.AbsolutePosition.Y / scale.Scale + 24) or UDim2.new(0.5, 0, 0.3, 0)
			Ui.tween(f, 0.38, { Position = target }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Ui.tween(s, 0.38, { Scale = 0.5 })
			Ui.tween(label, 0.38, { TextTransparency = 0.4 })
			task.delay(0.4, function()
				f:Destroy()
				pops -= 1
			end)
		end)
	end

	-- ===== toasts
	local toasts = new("Frame", { Name = "Toasts", Position = UDim2.new(0.5, 0, 0, 86), AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(640, 200), BackgroundTransparency = 1, ZIndex = 40 }, app)
	shrink(toasts, 0.95)
	new("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, toasts)
	local toastN = 0
	function hud.toast(text, kind)
		if not text or text == "" then
			return
		end
		toastN += 1
		local color = kind == "good" and "green" or kind == "bad" and "red" or kind == "event" and "purple" or "navy"
		local f = new("Frame", { Size = UDim2.fromOffset(math.clamp(#text * 10 + 50, 220, 640), 40), LayoutOrder = toastN, BackgroundColor3 = Ui.WHITE, ZIndex = 40 }, toasts)
		Ui.corner(f, 14)
		Ui.stroke(f, 3, Ui.INK)
		Ui.fill(f, color, true)
		Ui.text(f, { Size = UDim2.new(1, -16, 0.86, 0), Position = UDim2.fromOffset(8, 0), Text = text, TextScaled = true, ZIndex = 41 })
		local s = new("UIScale", { Scale = 0.6 }, f)
		Ui.tween(s, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
		task.delay(kind == "event" and 6 or 3.6, function()
			Ui.tween(s, 0.15, { Scale = 0 })
			task.wait(0.16)
			f:Destroy()
		end)
		local kids = toasts:GetChildren()
		if #kids > 5 then
			for _, k in kids do
				if k:IsA("Frame") then
					k:Destroy()
					break
				end
			end
		end
	end

	-- ===== tutorial hint
	-- Small and quiet: a hint shows for a few seconds when the next step changes, hides as soon as the player is
	-- doing things, and comes back only after 90 seconds of doing nothing.
	local hint = new("Frame", { Position = UDim2.new(0.5, 0, 1, -152), AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(400, 30), BackgroundColor3 = Ui.WHITE, Visible = false }, root)
	Ui.corner(hint, 12)
	Ui.stroke(hint, 2.5, Ui.INK)
	Ui.fill(hint, "yellow", true)
	local hintText = Ui.text(hint, { Size = UDim2.new(1, -20, 0.86, 0), Position = UDim2.fromOffset(10, 0), Text = "", TextScaled = true })
	local hintScale = new("UIScale", {}, hint)
	local showUntil, quietUntil = os.clock() + 12, os.clock() + 90
	function hud.activity()
		quietUntil = os.clock() + 90
	end
	local function drawHint()
		local step = player:GetAttribute("tut") or 6
		local t = os.clock()
		hint.Visible = HINTS[step] ~= nil and (t < showUntil or t > quietUntil)
		hintText.Text = HINTS[step] or ""
	end
	player:GetAttributeChangedSignal("tut"):Connect(function()
		showUntil = os.clock() + 7
		drawHint()
	end)
	drawHint()
	task.spawn(function()
		while true do
			drawHint()
			Ui.tween(hintScale, 0.6, { Scale = 1.04 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			task.wait(0.6)
			Ui.tween(hintScale, 0.6, { Scale = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			task.wait(0.6)
		end
	end)

	-- ===== island banner
	local banner = new("Frame", { Position = UDim2.fromScale(0.5, 0.26), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(620, 110), BackgroundTransparency = 1, Visible = false, ZIndex = 30 }, app)
	local bTitle = Ui.text(banner, { Size = UDim2.new(1, 0, 0, 64), Text = "", TextSize = 56, Outline = 5, ZIndex = 30 })
	local bSub = Ui.text(banner, { Position = UDim2.fromOffset(0, 66), Size = UDim2.new(1, 0, 0, 30), Text = "", TextSize = 22, TextColor3 = Ui.GOLD, ZIndex = 30 })
	local bScale = new("UIScale", {}, banner)
	local bannerN = 0
	function hud.islandBanner(def)
		bannerN += 1
		local n = bannerN
		bTitle.Text = def.name:upper()
		bTitle.TextColor3 = def.accent:Lerp(Ui.WHITE, 0.35)
		bSub.Text = def.blurb .. "   Training ring x" .. tostring(def.ring)
		banner.Visible = true
		bScale.Scale = 0.5
		Ui.tween(bScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		task.delay(3, function()
			if n == bannerN then
				Ui.tween(bScale, 0.2, { Scale = 0 })
				task.wait(0.2)
				banner.Visible = n ~= bannerN
			end
		end)
	end

	-- ===== duel bar
	local duel = new("Frame", { Position = UDim2.new(0.5, 0, 0, 86), AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(620, 60), BackgroundTransparency = 1, Visible = false, ZIndex = 10 }, root)
	local sides = {}
	for i = 1, 2 do
		local f = new("Frame", { Position = UDim2.fromOffset(i == 1 and 0 or 330, 24), Size = UDim2.fromOffset(290, 26), BackgroundColor3 = Ui.INK, ZIndex = 10 }, duel)
		Ui.corner(f, 12)
		Ui.stroke(f, 3, Ui.INK)
		local fill = new("Frame", { Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(i == 1 and 0 or 1, 0), Position = UDim2.fromScale(i == 1 and 0 or 1, 0), BackgroundColor3 = i == 1 and C(86, 214, 60) or C(250, 74, 84), ZIndex = 10 }, f)
		Ui.corner(fill, 12)
		local name = Ui.text(duel, { Position = UDim2.fromOffset(i == 1 and 0 or 330, 0), Size = UDim2.fromOffset(290, 22), Text = "", TextSize = 18, TextXAlignment = i == 1 and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right, ZIndex = 10 })
		sides[i] = { fill = fill, name = name }
	end
	Ui.text(duel, { Position = UDim2.fromOffset(290, 20), Size = UDim2.fromOffset(40, 34), Text = "VS", TextSize = 24, TextColor3 = Ui.GOLD, ZIndex = 11 })
	-- each side has its own max HP (better belts and ranks bring more, see Util.pvpHp)
	local duelMax = { 100, 100 }
	local names = { "", "" }
	local function duelLabels(a, b)
		sides[1].name.Text = ("%s  %d/%d"):format(names[1], a, duelMax[1])
		sides[2].name.Text = ("%d/%d  %s"):format(b, duelMax[2], names[2])
	end
	function hud.duelStart(a, b, hpA, hpB)
		duelMax = { hpA or 100, hpB or hpA or 100 }
		names = { a, b }
		duelLabels(duelMax[1], duelMax[2])
		sides[1].fill.Size, sides[2].fill.Size = UDim2.fromScale(1, 1), UDim2.fromScale(1, 1)
		duel.Visible = true
		inDuel = true
		showBlock()
		hud.bigText("DUEL!", C(255, 120, 120))
	end
	function hud.duelHp(a, b)
		Ui.tween(sides[1].fill, 0.15, { Size = UDim2.fromScale(a / duelMax[1], 1) })
		Ui.tween(sides[2].fill, 0.15, { Size = UDim2.fromScale(b / duelMax[2], 1) })
		duelLabels(a, b)
	end
	function hud.duelEnd(winner)
		hud.bigText(winner .. " WINS!", Ui.GOLD)
		task.delay(2.5, function()
			duel.Visible = false
			inDuel = false
			showBlock()
		end)
	end

	-- big centre text for moments (rank up, duel start, sell)
	function hud.bigText(text, color, plate)
		local t = Ui.text(app, { Position = UDim2.fromScale(0.5, 0.36), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(900, 90), Text = text, TextSize = 64, TextColor3 = color or Ui.WHITE, Outline = 5, ZIndex = 35 })
		-- optional scroll banner behind the text (island unlock); skipped if the art is missing
		local banner = plate and Icons.image("unlock_banner")
		if banner then
			-- the scroll stays hidden until its picture has fully loaded, then fades in, so a phone never shows a
			-- blurry half-loaded banner. The art is also fetched at start-up (Preload), so normally it is instant.
			local img = new("ImageLabel", { Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(820, 294), BackgroundTransparency = 1, Image = banner, ImageTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 34 }, t)
			local function reveal()
				Ui.tween(img, 0.15, { ImageTransparency = 0 })
			end
			if img.IsLoaded then
				img.ImageTransparency = 0
			else
				local c
				c = img:GetPropertyChangedSignal("IsLoaded"):Connect(function()
					if img.IsLoaded then
						c:Disconnect()
						reveal()
					end
				end)
			end
		end
		local s = new("UIScale", { Scale = 0.3 }, t)
		Ui.tween(s, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		-- the unlock moment holds a little longer than a plain message so the banner can be read
		task.delay(plate and 2.6 or 1.6, function()
			Ui.tween(s, 0.2, { Scale = 0 })
			task.wait(0.2)
			t:Destroy()
		end)
	end

	-- welcome-back card: what the dojo earned while the player was away
	function hud.welcomeBack(awaySecs: number, gain: number)
		local card = Ui.card(app, { Position = UDim2.fromScale(0.5, 0.42), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(460, 230), ZIndex = 40 }, C(88, 70, 214))
		local s = new("UIScale", { Scale = 0.4 }, card)
		Ui.text(card, { Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, 0, 0, 44), Text = "WELCOME BACK!", TextSize = 38, TextColor3 = Ui.GOLD, Outline = 4, ZIndex = 41 })
		Ui.text(card, { Position = UDim2.fromOffset(20, 62), Size = UDim2.new(1, -40, 0, 26), Text = "Your dojo kept training for " .. Util.time(awaySecs), TextSize = 19, ZIndex = 41 })
		local row = new("Frame", { Position = UDim2.new(0.5, -110, 0, 96), Size = UDim2.fromOffset(220, 44), BackgroundTransparency = 1, ZIndex = 41 }, card)
		Ui.icon(row, "chi", 40)
		Ui.text(row, { Position = UDim2.fromOffset(50, 0), Size = UDim2.new(1, -50, 1, 0), Text = "+" .. Util.fmt(gain) .. " Chi", TextSize = 34, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C(150, 255, 240), Outline = 4, ZIndex = 41 })
		local closed = false
		local function close()
			if closed then
				return
			end
			closed = true
			Ui.tween(s, 0.15, { Scale = 0 })
			task.wait(0.15)
			card:Destroy()
			hud.pop("chi", "+" .. Util.fmt(gain))
		end
		Ui.button(card, { Text = "COLLECT", Color = "green", Size = UDim2.fromOffset(200, 50), Position = UDim2.new(0.5, -100, 1, -66), TextSize = 24, ZIndex = 42, Click = close })
		Ui.tween(s, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		task.delay(12, close)
	end

	ctx.onSync(function()
		drawRank()
		setStat("might", player:GetAttribute("might") or 0)
	end)
	drawRank()
	return hud
end

return Hud
