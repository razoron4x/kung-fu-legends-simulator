-- All the windows: blades, kung fu styles, auras, pets (+eggs, fusion), islands, rank/rebirth, rewards, settings,
-- trading, and the hatch reveal. Each window has refresh() rebuilding its list from ctx.state (the last Sync).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local Ui = require(script.Parent.Ui)
local Gear = require(script.Parent.Gear)
local Pets = require(script.Parent.Pets)
local Vfx = require(script.Parent.Vfx)

local Panels = {}
local C = Color3.fromRGB
local new = Ui.new

local ELEM_COLOR = function(e)
	return Config.elements[e].c1
end

-- ===== icon models for viewports
local function swordModel(def)
	return Gear.buildSword(def)
end

local function fistModel(def)
	local el = Config.elements[def.element]
	local m = Instance.new("Model")
	local function p(shape, size, cf, color, mat, tr)
		local x = Instance.new("Part")
		x.Anchored = true
		x.Shape = shape
		x.Size = size
		x.CFrame = cf
		x.Color = color
		x.Material = mat or Enum.Material.SmoothPlastic
		x.Transparency = tr or 0
		x.TopSurface, x.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		x.Parent = m
		return x
	end
	local skin = C(240, 190, 150)
	p(Enum.PartType.Block, Vector3.new(2.2, 1.7, 1.8), CFrame.new(0, 0, 0), skin)
	for i = -1.5, 1.5 do
		p(Enum.PartType.Ball, Vector3.new(0.8, 0.8, 0.8), CFrame.new(i * 0.55, 0.15, -1.0), skin)
	end
	p(Enum.PartType.Ball, Vector3.new(0.85, 0.85, 0.85), CFrame.new(1.25, -0.4, -0.7), skin)
	p(Enum.PartType.Block, Vector3.new(2.3, 0.7, 1.9), CFrame.new(0, -1.2, 0.1), C(30, 24, 44))
	p(Enum.PartType.Ball, Vector3.new(4.4, 4.4, 4.4), CFrame.new(0, 0, 0.8), el.c1, Enum.Material.Neon, 0.65)
	local ring = p(Enum.PartType.Cylinder, Vector3.new(0.18, 5, 5), CFrame.new(0, 0, 1.2) * CFrame.Angles(0, math.rad(90), 0), el.c2, Enum.Material.Neon, 0.3)
	m.PrimaryPart = ring
	return m
end

local function auraModel(def)
	local el = Config.elements[def.element]
	local m = Instance.new("Model")
	local function p(shape, size, cf, color, mat, tr)
		local x = Instance.new("Part")
		x.Anchored = true
		x.Shape = shape
		x.Size = size
		x.CFrame = cf
		x.Color = color
		x.Material = mat or Enum.Material.Neon
		x.Transparency = tr or 0
		x.Parent = m
		return x
	end
	p(Enum.PartType.Ball, Vector3.one * 2.2, CFrame.new(), el.c2)
	p(Enum.PartType.Ball, Vector3.one * 3.2, CFrame.new(), el.c1, nil, 0.6)
	p(Enum.PartType.Cylinder, Vector3.new(0.14, 4.6, 4.6), CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(math.rad(90), 0, 0), el.c1, nil, 0.25)
	p(Enum.PartType.Cylinder, Vector3.new(0.14, 3.8, 3.8), CFrame.Angles(math.rad(60), 0, 0) * CFrame.Angles(0, 0, math.rad(90)), el.c2, nil, 0.3)
	for i = 1, def.tier + 1 do
		local a = i / (def.tier + 1) * math.pi * 2
		p(Enum.PartType.Ball, Vector3.one * 0.6, CFrame.new(math.cos(a) * 2.8, math.sin(a * 2) * 0.8, math.sin(a) * 2.8), el.c2)
	end
	m.PrimaryPart = m:FindFirstChildWhichIsA("Part")
	return m
end

local function eggModel(egg)
	local m = Instance.new("Model")
	local e = Instance.new("Part")
	e.Anchored = true
	e.Shape = Enum.PartType.Ball
	e.Size = Vector3.new(3.4, 4.4, 3.4)
	e.Color = egg.color
	e.Material = Enum.Material.SmoothPlastic
	e.Parent = m
	for i = 1, 6 do
		local s = Instance.new("Part")
		s.Anchored = true
		s.Shape = Enum.PartType.Ball
		s.Size = Vector3.one * 0.7
		local a = i / 6 * math.pi * 2
		s.CFrame = CFrame.new(math.cos(a) * 1.55, math.sin(i * 1.7) * 1.2, math.sin(a) * 1.55)
		s.Color = egg.color:Lerp(C(255, 255, 255), 0.6)
		s.Material = Enum.Material.Neon
		s.Parent = m
	end
	m.PrimaryPart = e
	return m
end

function Panels.build(gui, ctx)
	local P = {}
	local st = function()
		return ctx.state
	end
	local function attr(name)
		return ctx.player:GetAttribute(name) or 0
	end

	-- ============================================================ generic grid card
	local function tag(parent, text, color, x)
		local t = Ui.pill(parent, { Size = UDim2.fromOffset(78, 20), Position = UDim2.new(0, x or 8, 0, 8) })
		Ui.fill(t, color, false)
		Ui.text(t, { Size = UDim2.fromScale(1, 1), Text = text, TextSize = 11, Outline = 1.2 })
		return t
	end

	local function card(parent, opts)
		local f = Ui.card(parent, { Size = UDim2.fromOffset(196, 262), BackgroundColor3 = Ui.PANEL2 }, Ui.PANEL2)
		local ec = opts.rarity and Config.rarity[opts.rarity].color or ELEM_COLOR(opts.element or "spirit")
		local stroke = f:FindFirstChildOfClass("UIStroke")
		stroke.Color = opts.owned and ec or Ui.INK
		stroke.Thickness = opts.equipped and 4 or 2.5
		local top = new("Frame", { Size = UDim2.new(1, -12, 0, 118), Position = UDim2.fromOffset(6, 6), BackgroundColor3 = Ui.WHITE }, f)
		Ui.corner(top, 10)
		Ui.fill(top, ec:Lerp(C(30, 20, 50), 0.62), false)
		if opts.model then
			local holder = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true }, top)
			Ui.preview(holder, opts.model, { Spin = opts.spin, Tilt = opts.tilt })
		end
		if opts.tag then
			tag(f, opts.tag, opts.tagColor or "violet", 10)
		end
		Ui.text(f, { Size = UDim2.new(1, -12, 0, 24), Position = UDim2.fromOffset(6, 128), Text = opts.name, TextSize = 17, TextScaled = false, TextWrapped = true })
		for i, line in opts.lines or {} do
			Ui.text(f, { Size = UDim2.new(1, -12, 0, 17), Position = UDim2.fromOffset(6, 152 + (i - 1) * 17), Text = line, TextSize = 13, Font = Ui.BODY, TextColor3 = C(220, 212, 250), Outline = 1.2 })
		end
		if opts.btn then
			Ui.button(f, { Text = opts.btn, Color = opts.btnColor or "gold", Size = UDim2.new(1, -20, 0, 40), Position = UDim2.new(0, 10, 1, -50), TextSize = 16, Click = opts.click })
		end
		if opts.equipped then
			local e = Ui.pill(f, { Size = UDim2.fromOffset(78, 22), Position = UDim2.new(1, -86, 0, 8) })
			Ui.fill(e, "jade", true)
			Ui.text(e, { Size = UDim2.fromScale(1, 1), Text = "EQUIPPED", TextSize = 11, Outline = 1.2 })
		end
		return f
	end

	local function grid(win)
		local sc = Ui.scroll(win.body, { Size = UDim2.new(1, 0, 1, 0), Position = UDim2.new() })
		new("UIGridLayout", { CellSize = UDim2.fromOffset(196, 262), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, sc)
		new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 12) }, sc)
		return sc
	end

	local function clearGrid(sc)
		for _, c in sc:GetChildren() do
			if not c:IsA("UIGridLayout") and not c:IsA("UIPadding") and not c:IsA("UIListLayout") then
				c:Destroy()
			end
		end
	end

	local function act(action, arg)
		local ok, msg = ctx.call(action, arg)
		if msg and msg ~= "" then
			ctx.hud.toast(msg, ok and "good" or "bad")
		end
		return ok
	end

	local function bigWindow(title, color)
		local w = Ui.window(gui, title, UDim2.fromOffset(700, 560), color)
		return w
	end

	-- ============================================================ blades / styles / auras
	local function shopPanel(title, color, list, ownKey, equipKey, buyAction, equipAction, currency, builder, linesFn, tagColorFn)
		local win = bigWindow(title, color)
		local sc = grid(win)
		local function refresh()
			clearGrid(sc)
			local s = st()
			for i, def in list do
				local owned = s[ownKey][def.id]
				local equipped = s[equipKey] == def.id
				local btn, bc, click
				if equipped then
					btn, bc = "EQUIPPED", "slate"
				elseif owned then
					btn, bc, click = "EQUIP", "jade", function() act(equipAction, def.id) end
				else
					btn, bc, click = Util.fmt(def.price) .. (currency == "coins" and " Coins" or " Chi"), (attr(currency) >= def.price) and "gold" or "red", function() act(buyAction, def.id) end
				end
				local c = card(sc, {
					name = def.name, element = def.element, owned = owned, equipped = equipped, model = builder(def),
					lines = linesFn(def), btn = btn, btnColor = bc, click = click, tag = Config.elements[def.element].name, tagColor = tagColorFn(def),
					spin = 0.7,
				})
				c.LayoutOrder = i
			end
		end
		win.refresh = refresh
		win.onOpen = refresh
		return win
	end

	P.blades = shopPanel("BLADES  -  swing for Coins", "red", Config.swords, "swords", "sword", "buy_sword", "equip_sword", "coins", swordModel, function(def)
		return { "Coins x" .. Util.fmt(def.mult), Config.rarity[def.tier].name .. " blade" }
	end, function(def)
		return "red"
	end)
	P.styles = shopPanel("KUNG FU STYLES  -  train for Chi", "azure", Config.styles, "styles", "style", "buy_style", "equip_style", "chi", fistModel, function(def)
		local m = {}
		for _, mv in def.moves do
			table.insert(m, mv[1])
		end
		return { "Chi x" .. Util.fmt(def.mult), table.concat(m, " / ") }
	end, function()
		return "azure"
	end)
	P.auras = shopPanel("AURAS  -  bonus + element harmony", "violet", Config.auras, "auras", "aura", "buy_aura", "equip_aura", "chi", auraModel, function(def)
		return { ("+%d%% all gains"):format(def.bonus * 100), "Tier " .. def.tier }
	end, function()
		return "violet"
	end)
	do
		local win = P.auras
		local oldRefresh = win.refresh
		local off = Ui.button(win.header, { Text = "AURA OFF", Color = "slate", Size = UDim2.fromOffset(120, 40), Position = UDim2.new(1, -190, 0, 8), TextSize = 15, ZIndex = 22, Click = function()
			act("equip_aura", "none")
			oldRefresh()
		end })
	end

	-- ============================================================ pets
	do
		local win = bigWindow("PETS  -  helpers that boost Chi", "jade")
		P.pets = win
		local tabs = { "Pets", "Eggs", "Fuse" }
		local current = "Pets"
		local tabBar = new("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1 }, win.body)
		local tabButtons = {}
		for i, name in tabs do
			tabButtons[name] = Ui.button(tabBar, { Text = name:upper(), Color = "slate", Size = UDim2.fromOffset(120, 36), Position = UDim2.fromOffset((i - 1) * 128, 0), TextSize = 16, Click = function()
				current = name
				win.refresh()
			end })
		end
		local info = Ui.text(tabBar, { Size = UDim2.fromOffset(300, 36), Position = UDim2.new(1, -300, 0, 0), Text = "", TextSize = 16, Font = Ui.BODY, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Ui.GOLD })
		local sc = Ui.scroll(win.body, { Size = UDim2.new(1, 0, 1, -48), Position = UDim2.fromOffset(0, 48) })
		new("UIGridLayout", { CellSize = UDim2.fromOffset(196, 262), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, sc)
		new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 12) }, sc)

		local function oddsLine(egg)
			local total, parts = 0, {}
			for _, w in egg.pool do
				total += w
			end
			local keys = {}
			for id in egg.pool do
				table.insert(keys, id)
			end
			table.sort(keys, function(a, b)
				return egg.pool[a] > egg.pool[b]
			end)
			for _, id in keys do
				table.insert(parts, ("%s %.0f%%"):format(Config.petById[id].name:match("^(%S+)"), egg.pool[id] / total * 100))
			end
			return parts
		end

		function win.refresh()
			clearGrid(sc)
			for name, b in tabButtons do
				b.setColor(name == current and "jade" or "slate")
			end
			local s = st()
			local slots = Util.petSlots(s)
			info.Text = ("Equipped %d / %d    Boost +%d%% Chi"):format(#s.equipped, slots, Util.petBoost(s) * 100)
			if current == "Pets" then
				if #s.pets == 0 then
					Ui.text(sc, { Size = UDim2.new(1, 0, 0, 40), Text = "No pets yet - open the Eggs tab!", TextSize = 20 })
				end
				-- group display: sort by rarity desc
				local sorted = table.clone(s.pets)
				table.sort(sorted, function(a, b)
					local ra, rb = Config.petById[a.id].rarity, Config.petById[b.id].rarity
					return ra == rb and a.uid < b.uid or ra > rb
				end)
				for i, p in sorted do
					local def = Config.petById[p.id]
					local eq = table.find(s.equipped, p.uid) ~= nil
					local c = card(sc, {
						name = def.name, rarity = def.rarity, owned = true, equipped = eq, model = (Pets.build(def)), spin = 0.9, tilt = 0.1,
						lines = { ("Chi +%d%%"):format(def.boost * 100), Config.rarity[def.rarity].name }, tag = Config.rarity[def.rarity].name,
						tagColor = Ui.shade(Config.rarity[def.rarity].color), btn = eq and "PUT AWAY" or "EQUIP", btnColor = eq and "slate" or "jade",
						click = function()
							act("equip_pet", p.uid)
							win.refresh()
						end,
					})
					c.LayoutOrder = i
				end
			elseif current == "Eggs" then
				local free = os.time() - (s.lastFreeEgg or 0) >= 3600
				local fc = card(sc, {
					name = "Free Meadow Egg", element = "spirit", owned = true, model = eggModel(Config.eggs[1]), lines = { free and "Ready to hatch!" or "Ready every hour", "Always free" },
					btn = free and "HATCH FREE" or "WAIT", btnColor = free and "jade" or "slate", tag = "FREE", tagColor = "jade",
					click = function()
						if free then
							act("freeegg")
						end
					end,
				})
				fc.LayoutOrder = 0
				for i, egg in Config.eggs do
					local locked = (s.rank or 1) < Config.islands[egg.island].rank
					local odds = oddsLine(egg)
					local cur = egg.currency
					local c = card(sc, {
						name = egg.name, element = "spirit", owned = not locked, model = eggModel(egg),
						lines = { odds[1] or "", odds[2] or "", odds[3] or "", odds[4] or "" }, tag = locked and "LOCKED" or "x1", tagColor = locked and "red" or "azure",
						btn = locked and ("Rank: " .. Config.ranks[Config.islands[egg.island].rank].name) or (Util.fmt(egg.price) .. (cur == "coins" and " Coins" or " Chi")),
						btnColor = locked and "slate" or (attr(cur) >= egg.price and "gold" or "red"),
						click = function()
							if not locked then
								act("hatch", egg.id)
							end
						end,
					})
					c.LayoutOrder = i
				end
			else
				Ui.text(sc, { Size = UDim2.new(1, 0, 0, 36), Text = ("Fuse %d of the same pet (not equipped) into a random pet of the next rarity"):format(Config.FUSE_COUNT), TextSize = 16, Font = Ui.BODY, TextWrapped = true })
				local counts = {}
				for _, p in s.pets do
					if not table.find(s.equipped, p.uid) then
						counts[p.id] = (counts[p.id] or 0) + 1
					end
				end
				local i = 0
				for _, def in Config.pets do
					local n = counts[def.id] or 0
					if n > 0 and def.rarity < 5 then
						i += 1
						local ready = n >= Config.FUSE_COUNT
						local c = card(sc, {
							name = def.name, rarity = def.rarity, owned = true, model = (Pets.build(def)), spin = 0.6, tilt = 0.1,
							lines = { ("Owned (spare): %d"):format(n), "-> " .. Config.rarity[def.rarity + 1].name }, tag = Config.rarity[def.rarity].name, tagColor = Ui.shade(Config.rarity[def.rarity].color),
							btn = ready and "FUSE x3" or ("Need " .. Config.FUSE_COUNT), btnColor = ready and "violet" or "slate",
							click = function()
								if ready then
									act("fuse", def.id)
								end
							end,
						})
						c.LayoutOrder = i
					end
				end
			end
		end
		win.onOpen = win.refresh
	end

	-- ============================================================ islands
	do
		local win = Ui.window(gui, "SKY ISLANDS", UDim2.fromOffset(640, 560), "azure")
		P.islands = win
		local sc = Ui.scroll(win.body, { Size = UDim2.new(1, 0, 1, 0) })
		new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, sc)
		function win.refresh()
			for _, c in sc:GetChildren() do
				if c:IsA("Frame") then
					c:Destroy()
				end
			end
			local rank = st().rank or 1
			for i, def in Config.islands do
				local open = rank >= def.rank
				local f = Ui.card(sc, { Size = UDim2.new(1, -12, 0, 92), LayoutOrder = i }, Ui.PANEL2)
				local sw = new("Frame", { Size = UDim2.fromOffset(78, 78), Position = UDim2.fromOffset(7, 7), BackgroundColor3 = Ui.WHITE }, f)
				Ui.corner(sw, 12)
				Ui.fill(sw, def.accent, true)
				Ui.text(sw, { Size = UDim2.fromScale(1, 1), Text = tostring(i), TextSize = 40 })
				Ui.text(f, { Size = UDim2.new(1, -330, 0, 28), Position = UDim2.fromOffset(96, 10), Text = def.name, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = def.accent })
				Ui.text(f, { Size = UDim2.new(1, -330, 0, 20), Position = UDim2.fromOffset(96, 40), Text = def.blurb, TextSize = 14, Font = Ui.BODY, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C(220, 212, 250), Outline = 1 })
				Ui.text(f, { Size = UDim2.new(1, -330, 0, 20), Position = UDim2.fromOffset(96, 62), Text = ("Ring x%d   |   needs %s"):format(def.mult, Config.ranks[def.rank].name), TextSize = 14, Font = Ui.BODY, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = open and C(130, 255, 190) or C(255, 130, 130), Outline = 1 })
				Ui.button(f, { Text = open and "TRAVEL" or "LOCKED", Color = open and "jade" or "slate", Size = UDim2.fromOffset(140, 50), Position = UDim2.new(1, -152, 0.5, -25), TextSize = 20, Click = function()
					if open then
						win.close()
						act("travel", def.id)
					else
						ctx.hud.toast("Reach " .. Config.ranks[def.rank].name .. " to unlock " .. def.name, "bad")
					end
				end })
			end
		end
		win.onOpen = win.refresh
	end

	-- ============================================================ rank + rebirth
	do
		local win = Ui.window(gui, "RANK & REBIRTH", UDim2.fromOffset(560, 520), "violet")
		P.rank = win
		local body = win.body
		local rankT = Ui.text(body, { Size = UDim2.new(1, 0, 0, 36), Text = "", TextSize = 30, TextColor3 = Ui.GOLD })
		local reqT = Ui.text(body, { Size = UDim2.new(1, 0, 0, 60), Position = UDim2.fromOffset(0, 44), Text = "", TextSize = 17, Font = Ui.BODY, TextWrapped = true })
		local rankBtn = Ui.button(body, { Text = "RANK UP", Color = "jade", Size = UDim2.fromOffset(240, 54), Position = UDim2.new(0.5, -120, 0, 112), TextSize = 24 })
		local div = new("Frame", { Size = UDim2.new(1, 0, 0, 2), Position = UDim2.fromOffset(0, 184), BackgroundColor3 = Ui.GOLD, BackgroundTransparency = 0.6 }, body)
		local rbT = Ui.text(body, { Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 196), Text = "REBIRTH", TextSize = 26, TextColor3 = C(255, 130, 130) })
		local rbInfo = Ui.text(body, { Size = UDim2.new(1, 0, 0, 100), Position = UDim2.fromOffset(0, 230), Text = "", TextSize = 16, Font = Ui.BODY, TextWrapped = true })
		local rbBtn = Ui.button(body, { Text = "REBIRTH", Color = "red", Size = UDim2.fromOffset(240, 54), Position = UDim2.new(0.5, -120, 0, 344), TextSize = 24 })
		function win.refresh()
			local s = st()
			local rank = s.rank or 1
			rankT.Text = Config.ranks[rank].name
			local nxt = Config.ranks[rank + 1]
			if nxt then
				reqT.Text = ("Next: %s\nMastery %s / %s    Chi %s / %s"):format(nxt.name, Util.fmt(attr("mastery")), Util.fmt(nxt.need), Util.fmt(attr("chi")), Util.fmt(nxt.chi))
				local ready = attr("mastery") >= nxt.need and attr("chi") >= nxt.chi
				rankBtn.setColor(ready and "jade" or "slate")
				rankBtn.Activated:Connect(function() end)
			else
				reqT.Text = "You reached the final rank. Rebirth to climb again, stronger."
			end
			local r = s.rebirths or 0
			rbInfo.Text = ("Rebirths: %d   (x%.1f permanent)\nNext: x%.1f gains, +1 pet slot every 2 rebirths.\nResets Coins, Chi, Mastery, Rank, Blades and Styles. You KEEP pets, auras and codes.\nRequires rank: %s"):format(r, Util.rebirthMult(s), 1 + (r + 1) * 0.5, Config.ranks[Config.REBIRTH_RANK].name)
			rbBtn.setColor(rank >= Config.REBIRTH_RANK and "red" or "slate")
		end
		rankBtn.Activated:Connect(function()
			act("rankup")
			win.refresh()
		end)
		rbBtn.Activated:Connect(function()
			if (st().rank or 1) >= Config.REBIRTH_RANK then
				if act("rebirth") then
					win.close()
				end
			else
				ctx.hud.toast("Reach " .. Config.ranks[Config.REBIRTH_RANK].name .. " first", "bad")
			end
		end)
		win.onOpen = win.refresh
		ctx.onSync(function()
			if win.root.Visible then
				win.refresh()
			end
		end)
	end

	-- ============================================================ rewards (daily, free egg, codes)
	do
		local win = Ui.window(gui, "REWARDS", UDim2.fromOffset(520, 440), "gold")
		P.rewards = win
		local b = win.body
		local streakT = Ui.text(b, { Size = UDim2.new(1, 0, 0, 30), Text = "", TextSize = 20, TextColor3 = Ui.GOLD })
		local daily = Ui.button(b, { Text = "CLAIM DAILY REWARD", Color = "jade", Size = UDim2.fromOffset(320, 54), Position = UDim2.new(0.5, -160, 0, 40), TextSize = 20, Click = function() act("daily") end })
		local egg = Ui.button(b, { Text = "FREE EGG", Color = "violet", Size = UDim2.fromOffset(320, 54), Position = UDim2.new(0.5, -160, 0, 104), TextSize = 20, Click = function()
			act("freeegg")
			win.close()
		end })
		Ui.text(b, { Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 184), Text = "PROMO CODE", TextSize = 20 })
		local box = new("TextBox", { Size = UDim2.fromOffset(320, 46), Position = UDim2.new(0.5, -160, 0, 214), BackgroundColor3 = C(14, 8, 26), TextColor3 = Ui.WHITE, PlaceholderText = "Enter code", PlaceholderColor3 = C(150, 140, 190), Font = Ui.TITLE, TextSize = 22, ClearTextOnFocus = false, Text = "" }, b)
		Ui.corner(box, 10)
		Ui.stroke(box, 2, Ui.GOLD)
		Ui.button(b, { Text = "REDEEM", Color = "gold", Size = UDim2.fromOffset(200, 48), Position = UDim2.new(0.5, -100, 0, 272), TextSize = 20, Click = function()
			act("code", box.Text)
			box.Text = ""
		end })
		Ui.text(b, { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 332), Text = "New codes drop with every video. Follow for more!", TextSize = 14, Font = Ui.BODY, TextWrapped = true, TextColor3 = C(220, 212, 250) })
		function win.refresh()
			local s = st()
			streakT.Text = ("Daily streak: %d day(s)"):format(s.streak or 0)
			local free = os.time() - (s.lastFreeEgg or 0) >= 3600
			egg.setText(free and "FREE EGG READY" or ("Free egg in %d min"):format(math.ceil((3600 - (os.time() - s.lastFreeEgg)) / 60)))
			egg.setColor(free and "violet" or "slate")
			local day = os.time() // 86400
			local can = day ~= (s.lastDaily or 0) // 86400
			daily.setColor(can and "jade" or "slate")
			daily.setText(can and "CLAIM DAILY REWARD" or "Come back tomorrow")
		end
		win.onOpen = win.refresh
	end

	-- ============================================================ settings
	do
		local win = Ui.window(gui, "SETTINGS", UDim2.fromOffset(440, 440), "slate")
		P.settings = win
		local y = 0
		local function toggle(label, get, set)
			local row = new("Frame", { Size = UDim2.new(1, 0, 0, 52), Position = UDim2.fromOffset(0, y), BackgroundTransparency = 1 }, win.body)
			y += 60
			Ui.text(row, { Size = UDim2.new(1, -150, 1, 0), Text = label, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left })
			local b
			b = Ui.button(row, { Text = get() and "ON" or "OFF", Color = get() and "jade" or "slate", Size = UDim2.fromOffset(120, 44), Position = UDim2.new(1, -120, 0.5, -22), TextSize = 20, Click = function()
				set(not get())
				b.setText(get() and "ON" or "OFF")
				b.setColor(get() and "jade" or "slate")
			end })
		end
		toggle("Sound effects", function() return Vfx.soundOn end, function(v) Vfx.soundOn = v end)
		toggle("Auto-train (free from Disciple)", function() return ctx.auto end, function(v) ctx.toggleAuto() end)
		toggle("Camera shake", function() return ctx.shakeOn end, function(v) ctx.shakeOn = v end)
		toggle("Clip mode (hides the UI)", function() return ctx.clipMode end, function(v) ctx.setClipMode(v) end)
		Ui.text(win.body, { Size = UDim2.new(1, 0, 0, 60), Position = UDim2.fromOffset(0, y + 4), Text = "Hold the mouse (or the STRIKE button) to train. Q swaps Blade / Kung Fu. Alternate both for Dual Flow x1.5!", TextSize = 14, Font = Ui.BODY, TextWrapped = true, TextColor3 = C(220, 212, 250) })
	end

	-- ============================================================ trade
	do
		local win = Ui.window(gui, "TRADING", UDim2.fromOffset(820, 600), "jade")
		P.trade = win
		local body = win.body
		local pick = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, body)
		local session = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, body)
		local plist = Ui.scroll(pick, { Size = UDim2.new(1, 0, 1, 0) })
		new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, plist)
		function win.refreshPick()
			for _, c in plist:GetChildren() do
				if c:IsA("Frame") then
					c:Destroy()
				end
			end
			local n = 0
			for _, p in Players:GetPlayers() do
				if p ~= ctx.player then
					n += 1
					local f = Ui.card(plist, { Size = UDim2.new(1, -12, 0, 64), LayoutOrder = n }, Ui.PANEL2)
					Ui.text(f, { Size = UDim2.new(1, -200, 1, 0), Position = UDim2.fromOffset(16, 0), Text = p.DisplayName, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left })
					Ui.button(f, { Text = "TRADE", Color = "jade", Size = UDim2.fromOffset(130, 44), Position = UDim2.new(1, -144, 0.5, -22), TextSize = 20, Click = function()
						act("trade_request", p.UserId)
					end })
				end
			end
			if n == 0 then
				Ui.text(plist, { Size = UDim2.new(1, 0, 0, 60), Text = "No other players here yet. Invite a friend!", TextSize = 20 })
			end
		end

		-- session UI
		local titleT = Ui.text(session, { Size = UDim2.new(1, 0, 0, 28), Text = "", TextSize = 22 })
		local function side(x, w, title)
			local f = Ui.card(session, { Size = UDim2.new(0, w, 0, 210), Position = UDim2.fromOffset(x, 34) }, Ui.PANEL2)
			Ui.text(f, { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 4), Text = title, TextSize = 16, TextColor3 = Ui.GOLD })
			local sc = Ui.scroll(f, { Size = UDim2.new(1, -12, 1, -64), Position = UDim2.fromOffset(6, 28) })
			new("UIGridLayout", { CellSize = UDim2.fromOffset(110, 40), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, sc)
			local coinT = Ui.text(f, { Size = UDim2.new(1, 0, 0, 26), Position = UDim2.new(0, 0, 1, -30), Text = "", TextSize = 16, TextColor3 = C(255, 214, 80) })
			local lockT = Ui.text(f, { Size = UDim2.fromOffset(100, 20), Position = UDim2.new(1, -106, 0, 6), Text = "", TextSize = 13, TextColor3 = C(130, 255, 190) })
			return { frame = f, scroll = sc, coin = coinT, lock = lockT }
		end
		local mine = side(0, 400, "YOUR OFFER")
		local theirs = side(412, 372, "THEIR OFFER")
		local fairBack = new("Frame", { Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 252), BackgroundColor3 = C(14, 8, 26) }, session)
		Ui.corner(fairBack, UDim.new(0.5, 0))
		local fairFill = new("Frame", { Size = UDim2.fromScale(0.5, 1), BackgroundColor3 = Ui.WHITE }, fairBack)
		Ui.corner(fairFill, UDim.new(0.5, 0))
		Ui.fill(fairFill, "jade", false)
		local fairT = Ui.text(session, { Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 268), Text = "", TextSize = 14, Font = Ui.BODY })
		local coinBox = new("TextBox", { Size = UDim2.fromOffset(180, 38), Position = UDim2.fromOffset(0, 298), BackgroundColor3 = C(14, 8, 26), TextColor3 = Ui.WHITE, PlaceholderText = "Coins to add", PlaceholderColor3 = C(150, 140, 190), Font = Ui.TITLE, TextSize = 16, Text = "", ClearTextOnFocus = false }, session)
		Ui.corner(coinBox, 8)
		Ui.stroke(coinBox, 2, Ui.GOLD)
		coinBox.FocusLost:Connect(function()
			act("trade_coins", tonumber(coinBox.Text) or 0)
		end)
		local lockBtn = Ui.button(session, { Text = "LOCK OFFER", Color = "gold", Size = UDim2.fromOffset(170, 44), Position = UDim2.fromOffset(196, 294), TextSize = 18, Click = function() act("trade_lock") end })
		local confBtn = Ui.button(session, { Text = "CONFIRM", Color = "jade", Size = UDim2.fromOffset(170, 44), Position = UDim2.fromOffset(378, 294), TextSize = 18, Click = function() act("trade_confirm") end })
		Ui.button(session, { Text = "CANCEL", Color = "red", Size = UDim2.fromOffset(130, 44), Position = UDim2.fromOffset(560, 294), TextSize = 18, Click = function() act("trade_cancel") end })
		-- inventory picker
		local inv = Ui.scroll(session, { Size = UDim2.new(1, 0, 0, 166), Position = UDim2.fromOffset(0, 346) })
		new("UIGridLayout", { CellSize = UDim2.fromOffset(150, 40), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, inv)

		local function chip(parent, text, color, click, order)
			local b = Ui.button(parent, { Text = text, Color = color, Size = UDim2.fromOffset(110, 40), TextSize = 12, Click = click, LayoutOrder = order or 0 })
			b.Label.TextScaled = true
			return b
		end
		local function itemName(it)
			if it.kind == "pet" then
				local d = Config.petById[it.petId]
				return d and d.name or "Pet"
			end
			local list = it.kind == "sword" and Config.swords or it.kind == "style" and Config.styles or Config.auras
			local d = Util.byId(list, it.id)
			return d and d.name or it.id
		end

		function win.showSession(v)
			pick.Visible, session.Visible = false, true
			titleT.Text = "Trading with " .. v.partner
			for _, s in { mine, theirs } do
				for _, c in s.scroll:GetChildren() do
					if c:IsA("GuiObject") then
						c:Destroy()
					end
				end
			end
			for i, it in v.mine.items do
				chip(mine.scroll, itemName(it), "violet", function() act("trade_remove", it.kind .. ":" .. tostring(it.id)) end, i)
			end
			for i, it in v.theirs.items do
				chip(theirs.scroll, itemName(it), "azure", function() end, i)
			end
			mine.coin.Text = "Coins: " .. Util.fmt(v.mine.coins)
			theirs.coin.Text = "Coins: " .. Util.fmt(v.theirs.coins)
			mine.lock.Text = v.mine.confirmed and "CONFIRMED" or v.mine.locked and "LOCKED" or ""
			theirs.lock.Text = v.theirs.confirmed and "CONFIRMED" or v.theirs.locked and "LOCKED" or ""
			lockBtn.setText(v.mine.locked and "UNLOCK" or "LOCK OFFER")
			confBtn.setColor((v.mine.locked and v.theirs.locked) and "jade" or "slate")
			-- fairness meter: what you give vs what you get
			local give, get = math.max(1, v.mine.value), v.theirs.value
			local ratio = (get + 1) / (give + get + 2)
			fairFill.Size = UDim2.fromScale(math.clamp(ratio, 0.04, 1), 1)
			local verdict = (get == 0 and give == 0) and "Add items to start" or (math.abs(ratio - 0.5) < 0.12 and "Fair trade") or (ratio > 0.5 and "In your favour" or "Heavily in their favour")
			fairT.Text = "Fairness: " .. verdict
			fairFill.Fill.Color = ColorSequence.new(math.abs(ratio - 0.5) < 0.12 and C(90, 230, 150) or ratio > 0.5 and C(100, 190, 255) or C(255, 120, 100))
			-- inventory
			for _, c in inv:GetChildren() do
				if c:IsA("GuiObject") then
					c:Destroy()
				end
			end
			local s = st()
			local n = 0
			for _, p in s.pets do
				if not table.find(s.equipped, p.uid) then
					n += 1
					local d = Config.petById[p.id]
					chip(inv, "+ " .. d.name, Ui.shade(Config.rarity[d.rarity].color), function() act("trade_add", "pet:" .. p.uid) end, n)
				end
			end
			for _, kind in { { "sword", Config.swords, s.swords }, { "style", Config.styles, s.styles }, { "aura", Config.auras, s.auras } } do
				for _, d in kind[2] do
					if kind[3][d.id] and d.price > 0 then
						n += 1
						chip(inv, "+ " .. d.name, "slate", function() act("trade_add", kind[1] .. ":" .. d.id) end, n)
					end
				end
			end
		end

		win.onOpen = function()
			if not session.Visible then
				win.refreshPick()
			end
		end

		-- incoming request card
		local reqCard = Ui.card(gui, { Size = UDim2.fromOffset(340, 120), Position = UDim2.new(0.5, 0, 0, 130), AnchorPoint = Vector2.new(0.5, 0), Visible = false, ZIndex = 40 }, Ui.PANEL)
		local reqT = Ui.text(reqCard, { Size = UDim2.new(1, 0, 0, 50), Position = UDim2.fromOffset(0, 8), Text = "", TextSize = 20, TextWrapped = true, ZIndex = 41 })
		local fromId
		Ui.button(reqCard, { Text = "ACCEPT", Color = "jade", Size = UDim2.fromOffset(140, 44), Position = UDim2.fromOffset(18, 64), TextSize = 18, ZIndex = 41, Click = function()
			reqCard.Visible = false
			act("trade_accept", fromId)
		end })
		Ui.button(reqCard, { Text = "DECLINE", Color = "red", Size = UDim2.fromOffset(140, 44), Position = UDim2.fromOffset(182, 64), TextSize = 18, ZIndex = 41, Click = function()
			reqCard.Visible = false
			act("trade_decline")
		end })

		ctx.R.TradeSync.OnClientEvent:Connect(function(v)
			if v.type == "request" then
				fromId = v.fromId
				reqT.Text = v.from .. " wants to trade!"
				reqCard.Visible = true
				task.delay(30, function()
					reqCard.Visible = false
				end)
			elseif v.type == "session" then
				win.root.Visible = true
				win.showSession(v)
			elseif v.type == "closed" then
				session.Visible = false
				pick.Visible = true
				ctx.hud.toast(v.text or "Trade closed", "info")
				win.refreshPick()
			end
		end)
		function win.demoSession(v)
			win.root.Visible = true
			win.showSession(v)
		end
	end

	-- ============================================================ hatch reveal
	do
		local overlay = new("Frame", { Name = "Hatch", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(8, 4, 18), BackgroundTransparency = 0.25, Visible = false, ZIndex = 60 }, gui)
		local stage = new("Frame", { Size = UDim2.fromOffset(360, 360), Position = UDim2.fromScale(0.5, 0.42), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 61 }, overlay)
		local nameT = Ui.text(overlay, { Size = UDim2.fromOffset(600, 50), Position = UDim2.fromScale(0.5, 0.68), AnchorPoint = Vector2.new(0.5, 0), Text = "", TextSize = 44, ZIndex = 62 })
		local subT = Ui.text(overlay, { Size = UDim2.fromOffset(600, 30), Position = UDim2.fromScale(0.5, 0.75), AnchorPoint = Vector2.new(0.5, 0), Text = "", TextSize = 22, Font = Ui.BODY, ZIndex = 62 })
		local cont = Ui.button(overlay, { Text = "NICE!", Color = "jade", Size = UDim2.fromOffset(200, 54), Position = UDim2.fromScale(0.5, 0.84), AnchorPoint = Vector2.new(0.5, 0), TextSize = 24, ZIndex = 62 })
		cont.Visible = false
		local busy = false
		local flash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.WHITE, BackgroundTransparency = 1, ZIndex = 70 }, overlay)
		cont.Activated:Connect(function()
			overlay.Visible = false
			busy = false
			if P.pets.root.Visible then
				P.pets.refresh()
			end
		end)
		function P.hatch(petId, uid, eggId)
			local def = Config.petById[petId]
			if not def then
				return
			end
			if busy then
				-- queue next reveal
				task.wait(3)
			end
			busy = true
			overlay.Visible = true
			cont.Visible = false
			nameT.Text, subT.Text = "", ""
			for _, c in stage:GetChildren() do
				c:Destroy()
			end
			local egg = Config.eggById[eggId] or { color = C(220, 160, 255) }
			local em = eggModel(egg)
			local vp = Ui.preview(stage, em, { Spin = 0, Tilt = 0.1 })
			local entry
			-- shake the egg faster, then burst
			local t0 = os.clock()
			local cam = vp.CurrentCamera
			local base = cam.CFrame
			local conn
			conn = RunService.RenderStepped:Connect(function()
				local t = os.clock() - t0
				if t > 1.7 or not vp.Parent then
					conn:Disconnect()
					return
				end
				local k = t / 1.7
				stage.Rotation = math.sin(t * (10 + k * 40)) * (4 + k * 14)
				stage.Size = UDim2.fromOffset(360 + k * 30, 360 + k * 30)
			end)
			Vfx.sound("rbxasset://sounds/impact_water.mp3", 0.3, 1.2)
			task.wait(1.7)
			stage.Rotation = 0
			Ui.tween(flash, 0.12, { BackgroundTransparency = 0 })
			task.wait(0.14)
			vp:Destroy()
			local model = Pets.build(def)
			Ui.preview(stage, model, { Spin = 1.2, Tilt = 0.1 })
			stage.Size = UDim2.fromOffset(380, 380)
			local col = Config.rarity[def.rarity].color
			Ui.tween(flash, 0.5, { BackgroundTransparency = 1 })
			nameT.Text = def.name
			nameT.TextColor3 = col
			subT.Text = ("%s   |   Chi +%d%%"):format(Config.rarity[def.rarity].name, def.boost * 100)
			cont.Visible = true
			Vfx.sound("rbxasset://sounds/unsheath.wav", 0.5, 0.8)
		end
	end

	return P
end

return Panels
