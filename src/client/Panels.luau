-- Every window in the game, built from the Ui kit: tabbed shop (grid + detail pane), Kung Fu styles, auras,
-- pets and eggs, travel, Altar of Elements, fortune wheel, rewards and codes, karma, the Old Master, store,
-- leaderboards, duels, trading, settings, plus the hatch reveal and yes/no prompts.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local Ui = require(script.Parent.Ui)
local Gear = require(script.Parent.Gear)
local Pets = require(script.Parent.Pets)
local Icons = require(ReplicatedStorage.Shared.Icons)

local Panels = {}
local C = Color3.fromRGB
local new = Ui.new
local LEFT, TOP = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top

-- ===== little pieces of art for cells and rows
local Art = {}
function Art.sword(def, spin)
	return function(parent)
		Ui.preview(parent, Gear.buildSword(def), { Spin = spin or 0, Tilt = 0.15, Zoom = 0.62 })
	end
end
function Art.pet(def, spin, evo)
	return function(parent)
		local col = evo and evo > 0 and Config.EVOS[evo].col
		if col then
			local glow = new("Frame", { Size = UDim2.fromScale(0.9, 0.9), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = col, BackgroundTransparency = 0.35 }, parent)
			Ui.corner(glow, UDim.new(0.5, 0))
		end
		local model = Pets.build(def)
		Pets.pose(model)
		Ui.preview(parent, model, { Spin = spin or 0, Tilt = 0.25, Zoom = 1.05 })
	end
end
function Art.belt(def)
	return function(parent)
		local function piece(x, y, w, h, col, rot)
			local f = new("Frame", { Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(w, h), BackgroundColor3 = col, Rotation = rot or 0 }, parent)
			Ui.corner(f, UDim.new(0.3, 0))
			Ui.stroke(f, 2.5, Ui.INK)
		end
		local dark = def.col:Lerp(C(0, 0, 0), 0.25)
		piece(0.36, 0.5, 0.1, 0.4, dark, 18)
		piece(0.54, 0.5, 0.1, 0.4, dark, -18)
		piece(0.06, 0.34, 0.88, 0.24, def.col)
		piece(0.41, 0.28, 0.18, 0.36, dark)
	end
end
function Art.orb(c1, c2, icon)
	return function(parent)
		local a = new("Frame", { Size = UDim2.fromScale(0.86, 0.86), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Ui.WHITE }, parent)
		Ui.corner(a, UDim.new(0.5, 0))
		Ui.stroke(a, 3, Ui.INK)
		new("UIGradient", { Rotation = 60, Color = ColorSequence.new(c2, c1) }, a)
		new("UIAspectRatioConstraint", {}, a)
		if icon then
			local s = new("Frame", { Size = UDim2.fromScale(0.56, 0.56), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1 }, a)
			local ic = Ui.icon(s, icon, 10)
			ic.Size = UDim2.fromScale(1, 1)
		else
			local b = new("Frame", { Size = UDim2.fromScale(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = c2 }, a)
			Ui.corner(b, UDim.new(0.5, 0))
			Ui.stroke(b, 2.5, Ui.INK)
		end
	end
end
function Art.egg(egg)
	return function(parent)
		local e = new("Frame", { Size = UDim2.fromScale(0.62, 0.84), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = egg.color }, parent)
		Ui.corner(e, UDim.new(0.5, 0))
		Ui.stroke(e, 3, Ui.INK)
		for _, s in { { 0.2, 0.25 }, { 0.55, 0.45 }, { 0.3, 0.65 } } do
			local d = new("Frame", { Size = UDim2.fromScale(0.24, 0.16), Position = UDim2.fromScale(s[1], s[2]), BackgroundColor3 = egg.color:Lerp(Ui.WHITE, 0.6) }, e)
			Ui.corner(d, UDim.new(0.5, 0))
		end
	end
end
function Art.icon(kind)
	return function(parent)
		local ic = Ui.icon(parent, kind, 10)
		ic.Size = UDim2.fromScale(0.8, 0.8)
		ic.Position = UDim2.fromScale(0.1, 0.1)
	end
end
-- the uploaded picture for an item when there is one, otherwise the drawn fallback
function Art.image(group, id, fallback, scale)
	local image = Icons.item(group, id)
	if not image then
		return fallback
	end
	return function(parent)
		local s = scale or 0.94
		new("ImageLabel", { Size = UDim2.fromScale(s, s), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Image = image, ScaleType = Enum.ScaleType.Fit }, parent)
	end
end
function Art.text(text, color)
	return function(parent)
		Ui.text(parent, { Size = UDim2.fromScale(1, 1), Text = text, TextScaled = true, TextColor3 = color or Ui.GOLD, Outline = 3 })
	end
end

function Panels.build(app, ctx)
	local P = {}
	local player = ctx.player
	local windows = {}
	local function S()
		return ctx.state
	end
	local function toast(text, kind)
		ctx.hud.toast(text, kind)
	end
	local function act(action, arg)
		local ok, msg = ctx.call(action, arg)
		if type(msg) == "string" and msg ~= "" then
			toast(msg, ok and "good" or "bad")
		end
		return ok, msg
	end
	local function found(island)
		return S().found[tostring(island)] == true
	end
	local function window(name, title, size, color)
		local w = Ui.window(app, title, size, color)
		w.onOpen = function()
			if w.refresh then
				w.refresh()
			end
		end
		P[name] = w
		table.insert(windows, w)
		return w
	end

	-- ===== scrolling list of row cards
	local function rows(parent, props)
		local sc = Ui.scroll(parent, props)
		new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, sc)
		new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 14), PaddingBottom = UDim.new(0, 4) }, sc)
		local self = {}
		function self.set(list)
			for _, c in sc:GetChildren() do
				if c:IsA("Frame") then
					c:Destroy()
				end
			end
			for i, r in list do
				local h = r.height or 74
				local card = Ui.card(sc, { Size = UDim2.new(1, 0, 0, h), LayoutOrder = i }, r.color or C(96, 150, 232))
				local x = 12
				if r.art then
					local box = new("Frame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(h - 16, h - 16), BackgroundTransparency = 1 }, card)
					r.art(box)
					x = h + 4
				end
				-- a short row cannot stack the price above the button, so the price sits beside it
				local beside = r.button and r.price and h < 80
				local right = beside and 292 or (r.button or r.price) and 172 or 12
				Ui.text(card, { Position = UDim2.fromOffset(x, 6), Size = UDim2.new(1, -x - right, 0, 26), Text = r.title, TextSize = 21, TextXAlignment = LEFT, TextColor3 = r.titleColor or Ui.WHITE, TextTruncate = Enum.TextTruncate.AtEnd })
				if r.sub then
					Ui.text(card, { Position = UDim2.fromOffset(x, 33), Size = UDim2.new(1, -x - right, 0, h - 38), Text = r.sub, TextSize = 15, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = TOP, TextColor3 = r.subColor or C(255, 244, 190), Outline = 2 })
				end
				if r.price then
					local pr = new("Frame", { Position = beside and UDim2.new(1, -282, 0, h / 2 - 12) or UDim2.new(1, -162, 0, r.button and 6 or (h / 2 - 12)), Size = UDim2.fromOffset(beside and 112 or 152, 24), BackgroundTransparency = 1 }, card)
					Ui.icon(pr, r.price[2], 22)
					Ui.text(pr, { Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -28, 1, 0), Text = type(r.price[1]) == "number" and Util.fmt(r.price[1]) or r.price[1], TextSize = 18, TextXAlignment = LEFT })
				end
				if r.button then
					Ui.button(card, { Text = r.button[1], Color = r.button[2], Size = UDim2.fromOffset(152, 36), Position = beside and UDim2.new(1, -162, 0.5, -18) or UDim2.new(1, -162, 1, -44), TextSize = 17, TextScaled = true, Click = r.button[3] })
				end
			end
		end
		return self
	end

	-- ===== catalog: grid of cells on the left, detail pane on the right
	-- spec: list() -> entries; key(e); art(e) -> fn(parent); cell(e) -> { tag, state }; detail(e, D)
	local function catalog(parent, spec)
		local frame = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, parent)
		local grid = Ui.scroll(frame, { Size = UDim2.new(0.6, -6, 1, 0) })
		new("UIGridLayout", { CellSize = UDim2.fromOffset(spec.cellW or 112, spec.cellH or 122), CellPadding = UDim2.fromOffset(9, 9), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
		new("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingLeft = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5) }, grid)
		local pane = Ui.card(frame, { Position = UDim2.new(0.6, 6, 0, 0), Size = UDim2.new(0.4, -6, 1, 0) }, C(70, 120, 214))
		local holder
		local cells, sig, selected = {}, nil, nil
		local self = { frame = frame }

		local function drawPane()
			if holder then
				holder:Destroy()
			end
			holder = new("Frame", { Size = UDim2.new(1, -20, 1, -16), Position = UDim2.fromOffset(10, 8), BackgroundTransparency = 1 }, pane)
			new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, holder)
			local entry
			for _, e in spec.list() do
				if tostring(spec.key(e)) == selected then
					entry = e
				end
			end
			if not entry then
				Ui.text(holder, { Size = UDim2.new(1, 0, 0, 60), Text = spec.empty or "Pick an item", TextSize = 20, TextWrapped = true })
				return
			end
			local order = 0
			local D = {}
			local function nxt()
				order += 1
				return order
			end
			function D.title(text, color)
				Ui.text(holder, { Size = UDim2.new(1, 0, 0, 30), Text = text, TextScaled = true, TextColor3 = color or Ui.WHITE, LayoutOrder = nxt(), Outline = 3 })
			end
			function D.sub(text, color)
				Ui.text(holder, { Size = UDim2.new(1, 0, 0, 20), Text = text, TextSize = 16, TextColor3 = color or Ui.GOLD, LayoutOrder = nxt(), Outline = 2 })
			end
			function D.art(fn, h)
				local box = Ui.card(holder, { Size = UDim2.new(1, -30, 0, h or 130), LayoutOrder = nxt() }, C(40, 60, 130))
				fn(box)
			end
			function D.line(k, v, color)
				local row = new("Frame", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, LayoutOrder = nxt() }, holder)
				Ui.text(row, { Size = UDim2.fromScale(0.5, 1), Text = k, TextSize = 16, TextXAlignment = LEFT, TextColor3 = C(214, 230, 255), Outline = 2 })
				Ui.text(row, { Position = UDim2.fromScale(0.36, 0), Size = UDim2.fromScale(0.64, 1), Text = v, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = color or Ui.WHITE, Outline = 2 })
			end
			function D.note(text, color)
				Ui.text(holder, { Size = UDim2.new(1, 0, 0, 36), Text = text, TextSize = 14, TextWrapped = true, TextColor3 = color or C(255, 244, 190), LayoutOrder = nxt(), Outline = 2 })
			end
			function D.price(amount, cur)
				local row = new("Frame", { Size = UDim2.fromOffset(190, 30), BackgroundColor3 = Ui.INK, LayoutOrder = nxt() }, holder)
				Ui.corner(row, 15)
				Ui.icon(row, cur, 28, { Position = UDim2.fromOffset(2, 1) })
				local afford = (S()[cur] or 0) >= amount
				Ui.text(row, { Position = UDim2.fromOffset(34, 0), Size = UDim2.new(1, -42, 1, 0), Text = Util.fmt(amount), TextSize = 20, TextColor3 = afford and C(150, 255, 150) or C(255, 150, 150), Outline = false })
			end
			function D.button(text, color, fn, small)
				return Ui.button(holder, { Text = text, Color = color, Size = UDim2.new(1, -30, 0, small and 32 or 44), TextSize = small and 16 or 22, LayoutOrder = nxt(), Click = fn })
			end
			spec.detail(entry, D)
		end

		local function select(key)
			selected = key
			for k, c in cells do
				c.stroke.Color = k == key and Ui.GOLD or Ui.INK
				c.stroke.Thickness = k == key and 5 or 3
			end
			drawPane()
		end
		self.select = select

		function self.refresh()
			local list = spec.list()
			local keys = {}
			for i, e in list do
				keys[i] = tostring(spec.key(e))
			end
			local newSig = table.concat(keys, ",")
			if newSig ~= sig then
				sig = newSig
				for _, c in cells do
					c.button:Destroy()
				end
				cells = {}
				for i, e in list do
					local key = keys[i]
					local b = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = C(214, 232, 255), LayoutOrder = i }, grid)
					Ui.corner(b, 14)
					local stroke = Ui.stroke(b, 3, Ui.INK)
					local box = new("Frame", { Size = UDim2.new(1, -8, 1, -30), Position = UDim2.fromOffset(4, 2), BackgroundTransparency = 1 }, b)
					spec.art(e)(box)
					local tagBack = new("Frame", { Size = UDim2.new(1, 0, 0, 26), Position = UDim2.new(0, 0, 1, -26), BackgroundColor3 = Ui.INK }, b)
					Ui.corner(tagBack, 12)
					local tag = Ui.text(tagBack, { Size = UDim2.new(1, -6, 1, 0), Position = UDim2.fromOffset(3, 0), Text = "", TextScaled = true, Outline = false })
					new("UITextSizeConstraint", { MaxTextSize = 16 }, tag)
					local check = Ui.icon(b, "check", 26, { Position = UDim2.new(1, -24, 0, -4), Visible = false })
					local shade = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.45, Visible = false }, b)
					Ui.corner(shade, 14)
					Ui.icon(shade, "lock", 40, { Position = UDim2.fromScale(0.5, 0.42), AnchorPoint = Vector2.new(0.5, 0.5) })
					b.Activated:Connect(function()
						select(key)
					end)
					cells[key] = { button = b, stroke = stroke, tag = tag, check = check, shade = shade, back = tagBack }
				end
				if not selected or not cells[selected] then
					selected = spec.default and spec.default(list) or keys[1]
				end
			end
			for i, e in list do
				local c = cells[keys[i]]
				local st = spec.cell(e)
				c.tag.Text = st.tag or ""
				c.tag.TextColor3 = st.tagColor or Ui.WHITE
				c.check.Visible = st.state == "owned" or st.state == "equipped"
				c.shade.Visible = st.state == "locked"
				c.button.BackgroundColor3 = st.state == "equipped" and C(170, 255, 150) or (st.back or C(214, 232, 255))
				c.back.BackgroundColor3 = st.state == "equipped" and C(40, 146, 34) or Ui.INK
			end
			select(selected)
		end
		return self
	end

	-- ===================================================================== SHOP (blades, belts, skills, ranks)
	local shop = window("shop", "SHOP", UDim2.fromOffset(900, 560), "blue")
	local shopTab = "blades"
	local shopPages = {}
	for _, id in { "blades", "belts", "skills", "ranks" } do
		shopPages[id] = new("Frame", { Position = UDim2.fromOffset(0, 52), Size = UDim2.new(1, 0, 1, -52), BackgroundTransparency = 1, Visible = false }, shop.body)
	end
	local function gearCatalog(page, kind)
		local list = kind == "sword" and Config.swords or Config.belts
		local ownKey = kind == "sword" and "swords" or "belts"
		return catalog(page, {
			list = function()
				return list
			end,
			key = function(e)
				return e.id
			end,
			art = function(e)
				return kind == "sword" and Art.image("sword", e.id, Art.sword(e)) or Art.belt(e)
			end,
			default = function()
				-- first thing you do not own yet
				for _, e in list do
					if not S()[ownKey][e.id] then
						return e.id
					end
				end
				return list[#list].id
			end,
			cell = function(e)
				local d = S()
				if d[kind] == e.id then
					return { tag = "EQUIPPED", state = "equipped" }
				elseif d[ownKey][e.id] then
					return { tag = "OWNED", state = "owned" }
				elseif not found(e.island) then
					return { tag = Config.islands[e.island].name, state = "locked" }
				end
				local price = kind == "sword" and Util.swordPrice(d, e) or e.price
				return { tag = Util.fmt(price), tagColor = d.coins >= price and C(150, 255, 150) or Ui.GOLD }
			end,
			detail = function(e, D)
				local d = S()
				D.title(e.name)
				D.sub(Config.islands[e.island].name .. (kind == "sword" and ("   " .. Config.elements[e.element].name) or ""), kind == "sword" and Config.elements[e.element].c1 or Ui.GOLD)
				D.art(kind == "sword" and Art.sword(e, 0.9) or Art.belt(e), 150)
				if kind == "sword" then
					D.line("Might per swing", "+" .. Util.fmt(e.might * Util.G(d)))
					D.line("Base power", "x" .. Util.fmt(e.might))
				else
					D.line("Holds", Util.fmt(e.cap * Util.G(d)) .. " Might")
					D.line("Base size", Util.fmt(e.cap))
				end
				local price = kind == "sword" and Util.swordPrice(d, e) or e.price
				if d[kind] == e.id then
					D.button("EQUIPPED", "grey", function() end)
				elseif d[ownKey][e.id] then
					D.button("EQUIP", "blue", function()
						act("equip_" .. kind, e.id)
					end)
				elseif not found(e.island) then
					D.note("Climb to " .. Config.islands[e.island].name .. " to unlock this.")
					D.button("LOCKED", "grey", function() end)
				else
					D.price(price, "coins")
					D.button("BUY", "green", function()
						act("buy_" .. kind, e.id)
					end)
				end
			end,
		})
	end
	local bladeCat = gearCatalog(shopPages.blades, "sword")
	local beltCat = gearCatalog(shopPages.belts, "belt")
	local skillRows = rows(shopPages.skills, { Size = UDim2.fromScale(1, 1) })
	local rankRows = rows(shopPages.ranks, { Size = UDim2.fromScale(1, 1) })
	local function drawSkills()
		local d = S()
		local list = {}
		for _, name in { "jump", "speed" } do
			local def = Config.skills[name]
			local lvl = d.skills[name]
			local maxed = lvl >= def.max
			table.insert(list, {
				art = Art.orb(name == "jump" and C(120, 220, 255) or C(150, 255, 200), Ui.WHITE, name == "jump" and "cloud" or "star"), height = 86,
				title = ("%s   %s"):format(def.name, def.label(lvl)), sub = def.desc .. (maxed and "" or ("\nNext: " .. def.label(lvl + 1))),
				price = not maxed and { def.price(lvl + 1), "coins" } or nil,
				button = { maxed and "MAXED" or "UPGRADE", maxed and "grey" or "green", function()
					if not maxed then
						act("buy_skill", name)
					end
				end },
			})
		end
		local cur = Config.stars[d.star]
		local nextStar = Config.stars[d.star + 1]
		table.insert(list, {
			art = Art.orb((nextStar or cur).col, C(60, 70, 110), "star"), height = 86,
			title = "Throwing Stars   " .. (cur and cur.name or "none yet"),
			sub = "Press E to throw a star: a ranged strike that also fills your belt." .. (nextStar and ("\nNext: " .. nextStar.name .. (found(nextStar.island) and "" or ("  (reach " .. Config.islands[nextStar.island].name .. ")"))) or ""),
			price = nextStar and { nextStar.price, "coins" } or nil,
			button = { nextStar and "BUY" or "BEST", nextStar and "green" or "grey", function()
				if nextStar then
					act("buy_star")
				end
			end },
		})
		skillRows.set(list)
	end
	local function drawRanks()
		local d = S()
		local list = {}
		local nextDef = Config.ranks[d.rank + 1]
		table.insert(list, {
			art = Art.text(tostring(d.rank), Ui.GOLD), height = 96, color = C(255, 170, 60),
			title = "You are a " .. Config.ranks[d.rank].name .. "   (everything x" .. tostring(Config.ranks[d.rank].mult) .. ")",
			sub = nextDef and ("Rank up to " .. nextDef.name .. " for x" .. tostring(nextDef.mult) .. " everything.\nResets Might, Coins, blades and belts" .. ((Util.has(d, "islands") or not Config.RELOCK_ISLANDS) and "." or " and sends you back to the first island.") .. " Chi, styles, pets and auras stay.") or "You reached the top rank!",
			price = nextDef and { Util.rankPrice(d, d.rank + 1), "coins" } or nil,
			button = nextDef and { "RANK UP", d.coins >= Util.rankPrice(d, d.rank + 1) and "green" or "grey", function()
				act("rankup")
			end } or nil,
		})
		for i = d.rank + 2, math.min(#Config.ranks, d.rank + 6) do
			local r = Config.ranks[i]
			table.insert(list, { art = Art.text(tostring(i), C(214, 230, 255)), height = 56, title = r.name, sub = "x" .. tostring(r.mult) .. " everything", price = { Util.rankPrice(d, i), "coins" } })
		end
		rankRows.set(list)
	end
	local shopSelect
	local buyAll = Ui.button(shop.body, { Text = "BUY ALL", Color = "green", Size = UDim2.fromOffset(130, 42), Position = UDim2.new(1, -134, 0, 0), TextSize = 19, Click = function()
		act("buy_all", shopTab == "belts" and "belts" or "swords")
	end })
	function shop.refresh()
		if shopTab == "blades" then
			bladeCat.refresh()
		elseif shopTab == "belts" then
			beltCat.refresh()
		elseif shopTab == "skills" then
			drawSkills()
		else
			drawRanks()
		end
	end
	shopSelect = Ui.tabs(shop.body, { { "blades", "BLADES" }, { "belts", "BELTS" }, { "skills", "SKILLS", 130 }, { "ranks", "RANKS" } }, function(id)
		shopTab = id
		for pid, page in shopPages do
			page.Visible = pid == id
		end
		buyAll.Visible = id == "blades" or id == "belts"
		shop.refresh()
	end)
	shop.tab = shopSelect
	shopSelect("blades")

	-- ===================================================================== KUNG FU STYLES
	local styles = window("styles", "KUNG FU DOJO", UDim2.fromOffset(900, 540), "teal")
	local styleCat = catalog(styles.body, {
		list = function()
			return Config.styles
		end,
		key = function(e)
			return e.id
		end,
		art = function(e)
			local el = Config.elements[e.element]
			return Art.image("style", e.id, Art.orb(el.c1, el.c2, "fist"))
		end,
		default = function()
			return S().style
		end,
		cell = function(e)
			local d = S()
			if d.style == e.id then
				return { tag = "EQUIPPED", state = "equipped" }
			elseif d.styles[e.id] then
				return { tag = "LEARNED", state = "owned" }
			elseif not found(e.island) then
				return { tag = Config.islands[e.island].name, state = "locked" }
			end
			return { tag = Util.fmt(e.price), tagColor = d.chi >= e.price and C(150, 255, 150) or C(150, 240, 255) }
		end,
		detail = function(e, D)
			local d = S()
			local el = Config.elements[e.element]
			D.title(e.name)
			D.sub(Config.islands[e.island].name .. "   " .. el.name, el.c1)
			D.art(Art.image("style", e.id, Art.orb(el.c1, el.c2, "fist")), 96)
			D.line("Chi per strike", "+" .. Util.fmt(e.chi * Util.G(d)))
			D.line("Attacks", e.moves[1][1] .. ", " .. e.moves[2][1])
			D.line("Finisher", e.moves[3][1])
			local lvl = Util.styleLevel(d, e.id)
			if d.styles[e.id] then
				local need = lvl < Config.STYLE_MASTERY_MAX and Config.masteryNeed(lvl + 1) or nil
				D.line("Mastery " .. lvl .. " (+" .. lvl * 10 .. "% Chi)", need and ((d.styleXp[e.id] or 0) .. " / " .. need .. " strikes") or "MAX", Ui.GOLD)
			end
			if d.style == e.id then
				D.button("EQUIPPED", "grey", function() end)
			elseif d.styles[e.id] then
				D.button("EQUIP", "blue", function()
					act("equip_style", e.id)
				end)
			elseif not found(e.island) then
				D.note("Climb to " .. Config.islands[e.island].name .. " to learn this style.")
				D.button("LOCKED", "grey", function() end)
			else
				D.price(e.price, "chi")
				D.button("LEARN", "green", function()
					act("buy_style", e.id)
				end)
			end
		end,
	})
	styles.refresh = styleCat.refresh

	-- ===================================================================== AURAS
	local auras = window("auras", "AURA SHRINE", UDim2.fromOffset(900, 540), "purple")
	local auraCat = catalog(auras.body, {
		list = function()
			return Config.auras
		end,
		key = function(e)
			return e.id
		end,
		art = function(e)
			local el = Config.elements[e.element]
			return Art.image("aura", e.id, Art.orb(el.c1, el.c2, "aura"))
		end,
		default = function()
			return S().aura or Config.auras[1].id
		end,
		cell = function(e)
			local d = S()
			if d.aura == e.id then
				return { tag = "ON", state = "equipped" }
			elseif d.auras[e.id] then
				return { tag = "OWNED", state = "owned" }
			elseif e.path and d.path ~= e.path then
				return { tag = e.path == "light" and "Light path" or "Shadow path", state = "locked" }
			end
			return { tag = Util.fmt(e.price) .. " " .. (e.cur == "chi" and "Chi" or e.cur == "gems" and "Gems" or "Souls"), tagColor = d[e.cur] >= e.price and C(150, 255, 150) or Ui.WHITE }
		end,
		detail = function(e, D)
			local d = S()
			local el = Config.elements[e.element]
			D.title(e.name)
			D.sub(el.name .. " aura   tier " .. e.tier, el.c1)
			D.art(Art.image("aura", e.id, Art.orb(el.c1, el.c2, "aura")), 120)
			D.line("Bonus", "+" .. e.bonus * 100 .. "% everything", C(150, 255, 150))
			D.note("Match your blade, style and aura elements for Elemental Harmony: +20% each.")
			if d.aura == e.id then
				D.button("TAKE OFF", "orange", function()
					act("equip_aura", "none")
				end)
			elseif d.auras[e.id] then
				D.button("PUT ON", "blue", function()
					act("equip_aura", e.id)
				end)
			elseif e.path and d.path ~= e.path then
				D.note("Only for the " .. Config.karma[e.path].name .. ". Visit the Karma Shrine on " .. Config.islands[2].name .. ".")
				D.button("LOCKED", "grey", function() end)
			else
				D.price(e.price, e.cur)
				D.button("BUY", "green", function()
					act("buy_aura", e.id)
				end)
			end
		end,
	})
	auras.refresh = auraCat.refresh

	-- ===================================================================== PETS (my pets, eggs)
	local pets = window("pets", "PETS", UDim2.fromOffset(900, 560), "green")
	local petTab = "mine"
	local petPages = {
		mine = new("Frame", { Position = UDim2.fromOffset(0, 52), Size = UDim2.new(1, 0, 1, -52), BackgroundTransparency = 1 }, pets.body),
		eggs = new("Frame", { Position = UDim2.fromOffset(0, 52), Size = UDim2.new(1, 0, 1, -52), BackgroundTransparency = 1, Visible = false }, pets.body),
	}
	local petInfo = Ui.text(pets.body, { Position = UDim2.fromOffset(270, 0), Size = UDim2.new(1, -430, 0, 42), Text = "", TextSize = 17, TextXAlignment = LEFT })
	Ui.button(pets.body, { Text = "EQUIP BEST", Color = "blue", Size = UDim2.fromOffset(150, 42), Position = UDim2.new(1, -154, 0, 0), TextSize = 18, Click = function()
		act("equip_best")
	end })
	local function sortedPets()
		local list = table.clone(S().pets)
		local eq = {}
		for _, uid in S().equipped do
			eq[uid] = true
		end
		table.sort(list, function(a, b)
			if (eq[a.uid] or false) ~= (eq[b.uid] or false) then
				return eq[a.uid] == true
			end
			local pa, pb = Util.petPower(a), Util.petPower(b)
			if pa ~= pb then
				return pa > pb
			end
			return a.uid < b.uid
		end)
		return list
	end
	local releaseArmed
	local petCat = catalog(petPages.mine, {
		empty = "No pets yet. Hatch an egg with Chi!",
		list = sortedPets,
		key = function(p)
			return p.uid .. "/" .. p.id .. "/" .. (p.evo or 0)
		end,
		art = function(p)
			return Art.pet(Config.petById[p.id], 0, p.evo)
		end,
		cell = function(p)
			local def = Config.petById[p.id]
			local equipped = table.find(S().equipped, p.uid) ~= nil
			return { tag = "Lv " .. p.lvl .. "  +" .. Util.fmt(Util.petPower(p) * 100) .. "%", state = equipped and "equipped" or "none", tagColor = Config.rarity[def.rarity].color, back = Config.rarity[def.rarity].color:Lerp(Ui.WHITE, 0.55) }
		end,
		detail = function(p, D)
			local d = S()
			local def = Config.petById[p.id]
			local rar = Config.rarity[def.rarity]
			local evo = p.evo or 0
			D.title(Util.petName(p), evo > 0 and Config.EVOS[evo].col or Ui.WHITE)
			D.sub(rar.name, rar.color)
			D.art(Art.pet(def, 0.9, evo), 126)
			D.line("Power", "+" .. Util.fmt(Util.petPower(p) * 100) .. "% Might and Chi", C(150, 255, 150))
			D.line("Level " .. p.lvl, p.lvl >= Config.PET_MAX_LEVEL and "MAX" or (math.floor(p.xp) .. " / " .. Config.petXpNeed(p.lvl) .. " XP"))
			local equipped = table.find(d.equipped, p.uid) ~= nil
			D.button(equipped and "PUT AWAY" or "EQUIP", equipped and "orange" or "blue", function()
				act("equip_pet", p.uid)
			end, true)
			if evo < #Config.EVOS then
				local have = 0
				for _, o in d.pets do
					if o.id == p.id and (o.evo or 0) == evo then
						have += 1
					end
				end
				D.button(("EVOLVE to %s  (%d/%d)"):format(Config.EVOS[evo + 1].name, math.min(have, Config.EVOLVE_COUNT), Config.EVOLVE_COUNT), have >= Config.EVOLVE_COUNT and "pink" or "grey", function()
					act("evolve", p.uid)
				end, true)
			end
			D.button(("CLONE  %s Gems%s"):format(Util.fmt(Util.clonePrice(d, p)), Util.has(d, "clones") and " (x3)" or ""), d.gems >= Util.clonePrice(d, p) and "purple" or "grey", function()
				act("clone", p.uid)
			end, true)
			D.button(releaseArmed == p.uid and "SURE? CLICK AGAIN" or "RELEASE", "red", function()
				if releaseArmed == p.uid then
					releaseArmed = nil
					act("delete_pet", p.uid)
				else
					releaseArmed = p.uid
					pets.refresh()
				end
			end, true)
		end,
	})
	local eggRows = rows(petPages.eggs, { Size = UDim2.fromScale(1, 1) })
	local function drawEggs()
		local d = S()
		local list = {}
		for _, egg in Config.eggs do
			local odds, total = {}, 0
			for _, w in egg.pool do
				total += w
			end
			local ids = {}
			for id in egg.pool do
				table.insert(ids, id)
			end
			table.sort(ids, function(a, b)
				return egg.pool[a] > egg.pool[b]
			end)
			for _, id in ids do
				local w = egg.pool[id]
				local def = Config.petById[id]
				table.insert(odds, ("%s %s%%"):format(def.name, tostring(math.floor(w / total * 1000 + 0.5) / 10)))
			end
			local open = found(egg.island)
			table.insert(list, {
				art = Art.image("egg", egg.id, Art.egg(egg)), height = 92, title = egg.name .. "   (" .. Config.islands[egg.island].name .. ")",
				sub = "Odds: " .. table.concat(odds, ",  "), price = { egg.price, "chi" },
				button = { open and "HATCH" or "LOCKED", open and (d.chi >= egg.price and "green" or "grey") or "grey", function()
					if open then
						act("hatch", egg.id)
					else
						toast("Climb to " .. Config.islands[egg.island].name .. " first", "bad")
					end
				end },
			})
		end
		eggRows.set(list)
	end
	function pets.refresh()
		local d = S()
		petInfo.Text = ("Equipped %d/%d     Storage %d/%d"):format(#d.equipped, Util.petSlots(d), #d.pets, Util.petStorage(d))
		if petTab == "mine" then
			petCat.refresh()
		else
			drawEggs()
		end
	end
	local petSelect = Ui.tabs(pets.body, { { "mine", "MY PETS" }, { "eggs", "EGGS" } }, function(id)
		petTab = id
		petPages.mine.Visible = id == "mine"
		petPages.eggs.Visible = id == "eggs"
		pets.refresh()
	end)
	pets.tab = petSelect
	petSelect("mine")

	-- ===================================================================== TRAVEL
	local travel = window("travel", "ISLANDS", UDim2.fromOffset(700, 520), "teal")
	local travelRows = rows(travel.body, { Size = UDim2.fromScale(1, 1) })
	function travel.refresh()
		local d = S()
		local list = {}
		for _, isl in Config.islands do
			local here = d.island == isl.id
			local known = found(isl.id)
			local rankOk = d.rank >= isl.rank
			local need = {}
			if not rankOk then
				table.insert(need, "Rank " .. Config.ranks[isl.rank].name)
			end
			if d.skills.jump < isl.jumps then
				table.insert(need, "x" .. isl.jumps .. " Sky Jump")
			end
			table.insert(list, {
				art = Art.orb(isl.accent, Config.elements[isl.element].c2, "cloud"), height = 82, titleColor = isl.accent:Lerp(Ui.WHITE, 0.5),
				title = isl.name .. "   ring x" .. tostring(isl.ring),
				sub = isl.blurb .. "\n" .. (known and (here and "You are here." or "Discovered: travel any time.") or ("Climb the sky path to discover it." .. (#need > 0 and ("  Needs " .. table.concat(need, " and ") .. ".") or ""))),
				button = { here and "HERE" or known and (rankOk and "TRAVEL" or "RANK") or "CLIMB", here and "grey" or (known and rankOk) and "green" or "grey", function()
					if known and not here then
						if act("travel", isl.id) then
							travel.close()
						end
					elseif not known then
						toast("Find the red gate on the island below and climb the clouds.", "info")
					end
				end },
			})
		end
		travelRows.set(list)
	end

	-- ===================================================================== ALTAR OF ELEMENTS
	local altar = window("altar", "ALTAR OF ELEMENTS", UDim2.fromOffset(720, 540), "purple")
	local altarRows = rows(altar.body, { Size = UDim2.fromScale(1, 1) })
	function altar.refresh()
		local d = S()
		local list = {}
		for _, id in Config.elementOrder do
			local el = Config.elements[id]
			local has = d.elements[id] == true
			local ok = d.rank >= el.rank
			table.insert(list, {
				art = Art.orb(el.c1, el.c2), height = 78, titleColor = el.c1:Lerp(Ui.WHITE, 0.3),
				title = el.name .. "   (rank " .. Config.ranks[el.rank].name .. ")", sub = table.concat(el.perks, ",  "),
				button = { has and "MASTERED" or ok and "MASTER" or "LOCKED", has and "blue" or ok and "green" or "grey", function()
					if not has then
						act("element", id)
					end
				end },
			})
		end
		altarRows.set(list)
	end

	-- ===================================================================== FORTUNE WHEEL
	local wheel = window("wheel", "FORTUNE WHEEL", UDim2.fromOffset(560, 600), "yellow")
	local disc = new("Frame", { Size = UDim2.fromOffset(400, 400), Position = UDim2.new(0.5, 0, 0, 212), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C(255, 250, 235) }, wheel.body)
	Ui.corner(disc, UDim.new(0.5, 0))
	Ui.stroke(disc, 5, Ui.INK)
	for i, prize in Config.wheel do
		local a = (i - 1) / #Config.wheel * math.pi * 2
		local b = new("Frame", { Size = UDim2.fromOffset(104, 104), Position = UDim2.new(0.5, math.sin(a) * 140, 0.5, -math.cos(a) * 140), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = prize.col, Rotation = math.deg(a) }, disc)
		Ui.corner(b, UDim.new(0.5, 0))
		Ui.stroke(b, 3, Ui.INK)
		Ui.text(b, { Size = UDim2.fromScale(0.8, 0.7), Position = UDim2.fromScale(0.1, 0.15), Text = prize.name, TextScaled = true, TextWrapped = true, Outline = 2 })
	end
	local hub = new("Frame", { Size = UDim2.fromOffset(80, 80), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C(250, 74, 84) }, disc)
	Ui.corner(hub, UDim.new(0.5, 0))
	Ui.stroke(hub, 4, Ui.INK)
	local pointer = new("Frame", { Size = UDim2.fromOffset(34, 34), Position = UDim2.new(0.5, 0, 0, 6), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C(250, 74, 84), Rotation = 45 }, wheel.body)
	Ui.corner(pointer, 6)
	Ui.stroke(pointer, 4, Ui.INK)
	local spinsText = Ui.text(wheel.body, { Position = UDim2.new(0, 0, 1, -84), Size = UDim2.new(1, 0, 0, 24), Text = "", TextSize = 18 })
	local spinning = false
	local function spinsLeft()
		local d = S()
		local day = ctx.now() // 86400
		local used = d.spinDay == day and d.spinsUsed or 0
		return math.max(0, 1 + (Util.has(d, "premium") and Config.PREMIUM.spins or 0) - used) + d.extraSpins
	end
	local spinBtn
	spinBtn = Ui.button(wheel.body, { Text = "SPIN!", Color = "green", Size = UDim2.fromOffset(220, 54), Position = UDim2.new(0.5, 0, 1, -56), AnchorPoint = Vector2.new(0.5, 0), TextSize = 28, Click = function()
		if spinning then
			return
		end
		local ok, res = ctx.call("spin")
		if not ok then
			toast(tostring(res), "bad")
			return
		end
		spinning = true
		local target = disc.Rotation - disc.Rotation % 360 + 360 * 5 - (res.index - 1) * (360 / #Config.wheel)
		Ui.tween(disc, 3.4, { Rotation = target }, Enum.EasingStyle.Quart)
		task.delay(3.5, function()
			spinning = false
			toast("Wheel: " .. res.text, "good")
			ctx.hud.bigText(Config.wheel[res.index].name .. "!", Config.wheel[res.index].col:Lerp(Ui.WHITE, 0.3))
			wheel.refresh()
		end)
	end })
	function wheel.refresh()
		local n = spinsLeft()
		spinsText.Text = n > 0 and (n .. " spin" .. (n == 1 and "" or "s") .. " ready") or "Free spin every day. The Old Master sells more."
		spinBtn.setColor(n > 0 and "green" or "grey")
	end

	-- ===================================================================== REWARDS (chests + codes)
	local rewards = window("rewards", "REWARDS", UDim2.fromOffset(900, 540), "yellow")
	local chestRows = rows(rewards.body, { Size = UDim2.new(0.62, -6, 1, 0) })
	local codeCard = Ui.card(rewards.body, { Position = UDim2.new(0.62, 6, 0, 0), Size = UDim2.new(0.38, -6, 1, 0) }, C(255, 190, 70))
	Ui.text(codeCard, { Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 30), Text = "PROMO CODES", TextSize = 24 })
	Ui.text(codeCard, { Position = UDim2.fromOffset(14, 42), Size = UDim2.new(1, -28, 0, 56), Text = "Codes drop in our videos. Type one here for free Chi, Gems, eggs and boosts!", TextSize = 15, TextWrapped = true, Outline = 2 })
	local codeBox = new("TextBox", { Position = UDim2.fromOffset(14, 108), Size = UDim2.new(1, -28, 0, 48), BackgroundColor3 = Ui.WHITE, Text = "", PlaceholderText = "ENTER CODE", Font = Ui.TITLE, TextSize = 22, TextColor3 = Ui.INK, ClearTextOnFocus = false }, codeCard)
	Ui.corner(codeBox, 12)
	Ui.stroke(codeBox, 3, Ui.INK)
	Ui.button(codeCard, { Text = "REDEEM", Color = "green", Size = UDim2.new(1, -28, 0, 48), Position = UDim2.fromOffset(14, 166), TextSize = 22, Click = function()
		if act("code", codeBox.Text) then
			codeBox.Text = ""
		end
	end })
	local streakText = Ui.text(codeCard, { Position = UDim2.fromOffset(14, 230), Size = UDim2.new(1, -28, 0, 80), Text = "", TextSize = 16, TextWrapped = true, Outline = 2 })
	function rewards.refresh()
		local d = S()
		local list = {}
		for _, chest in Config.chests do
			local wait = (d.chests[chest.id] or 0) + Util.chestEvery(d, chest) - ctx.now()
			local status
			if chest.group and Config.GROUP_ID == 0 then
				status = "Opens when our group launches."
			elseif chest.path and d.path ~= chest.path then
				status = "Only for the " .. Config.karma[chest.path].name .. "."
			elseif wait > 0 then
				status = "Opens in " .. Util.time(wait)
			else
				status = "READY! Step on its pad."
			end
			local what = {}
			for _, k in { { "coins", "Coins" }, { "chi", "Chi" }, { "gems", "Gems" }, { "souls", "Souls" }, { "karma", "Karma" } } do
				if chest[k[1]] then
					table.insert(what, k[2])
				end
			end
			local here = d.island == chest.island
			table.insert(list, {
				art = Art.orb(chest.col, chest.col:Lerp(C(0, 0, 0), 0.3), "chest"), height = 78,
				title = chest.name, sub = Config.islands[chest.island].name .. ": " .. table.concat(what, ", ") .. "\n" .. status,
				subColor = wait <= 0 and C(170, 255, 170) or nil,
				button = { here and "OPEN" or "GO THERE", here and (wait <= 0 and "green" or "grey") or "blue", function()
					if here then
						act("chest", chest.id)
					elseif act("travel", chest.island) then
						rewards.close()
					end
				end },
			})
		end
		chestRows.set(list)
		streakText.Text = ("Daily chest streak: day %d\nEach day in a row adds +15%%."):format(d.streak or 0)
	end

	-- ===================================================================== KARMA
	local karma = window("karma", "KARMA SHRINE", UDim2.fromOffset(720, 520), "pink")
	local karmaRows = rows(karma.body, { Size = UDim2.fromScale(1, 1) })
	local switchArmed = false
	function karma.refresh()
		local d = S()
		local list = {}
		if d.path == "" then
			for _, id in { "light", "dark" } do
				local path = Config.karma[id]
				local names = {}
				for _, s in path.skills do
					table.insert(names, s.name .. ": " .. s.desc)
				end
				table.insert(list, {
					art = Art.orb(path.col, id == "light" and Ui.WHITE or C(60, 20, 60)), height = 150, color = id == "light" and C(255, 206, 90) or C(120, 50, 110),
					title = path.name, sub = table.concat(names, "\n") .. "\nYou can only walk one path.",
					button = { "CHOOSE", "green", function()
						act("karma_path", id)
					end },
				})
			end
		else
			local path = Config.karma[d.path]
			table.insert(list, { art = Art.icon("karma"), height = 70, color = d.path == "light" and C(255, 206, 90) or C(120, 50, 110), title = path.name, sub = ("Karma: %s     Souls: %s\nEarn Karma from duels, bosses and karma chests."):format(Util.fmt(d.karma), Util.fmt(d.souls)) })
			for _, s in path.skills do
				local has = d.kskills[s.id] == true
				local ok = d.karma >= s.karma
				table.insert(list, {
					art = Art.orb(path.col, Ui.WHITE, "star"), height = 78, title = s.name, sub = s.desc .. "\nNeeds " .. s.karma .. " Karma",
					price = not has and { s.souls, "souls" } or nil,
					button = { has and "LEARNED" or ok and "LEARN" or "LOCKED", has and "blue" or (ok and d.souls >= s.souls) and "green" or "grey", function()
						if not has then
							act("karma_skill", s.id)
						end
					end },
				})
			end
			local other = d.path == "light" and "dark" or "light"
			table.insert(list, {
				height = 62, color = C(150, 158, 188), title = "Switch to the " .. Config.karma[other].name, sub = "Resets your Karma and karma skills.",
				button = { switchArmed and "SURE?" or "SWITCH", "red", function()
					if switchArmed then
						switchArmed = false
						act("karma_path", other)
					else
						switchArmed = true
						karma.refresh()
					end
				end },
			})
		end
		karmaRows.set(list)
	end

	-- ===================================================================== THE OLD MASTER (gem trades)
	local master = window("master", "THE OLD MASTER", UDim2.fromOffset(680, 520), "purple")
	local masterRows = rows(master.body, { Size = UDim2.fromScale(1, 1) })
	function master.refresh()
		local list = {}
		for _, t in Config.trades do
			table.insert(list, {
				art = Art.icon(t.souls and "souls" or t.spin and "star" or t.auto and "clock" or (t.boost == "coins" and "coins" or t.boost == "chi" and "chi" or "might")), height = 66,
				title = t.name, price = { t.gems, "gems" },
				button = { "TRADE", S().gems >= t.gems and "green" or "grey", function()
					act("master", t.id)
				end },
			})
		end
		masterRows.set(list)
	end

	-- ===================================================================== STORE
	local store = window("store", "STORE", UDim2.fromOffset(720, 540), "yellow")
	local storeRows = rows(store.body, { Size = UDim2.fromScale(1, 1) })
	function store.refresh()
		local d = S()
		local list = {}
		for _, p in Config.passes do
			local has = Util.has(d, p.id)
			table.insert(list, {
				art = Art.icon("crown"), height = 70, color = C(255, 170, 60), title = p.name, sub = p.desc,
				button = { has and "OWNED" or (p.robux .. " R$"), has and "blue" or "green", function()
					if not has then
						act("store", p.id)
					end
				end },
			})
		end
		for _, p in Config.products do
			table.insert(list, {
				art = Art.icon(p.gems and "gems" or p.chiScale and "chi" or p.coinScale and "coins" or "paw"), height = 70, title = p.name .. (p.limited and "   LIMITED" or ""),
				sub = p.pets and "Three exclusive launch pets." or p.gems and "Gems for clones, the Old Master and auras." or "Scales with your power.",
				button = { p.robux .. " R$", "green", function()
					act("store", p.id)
				end },
			})
		end
		table.insert(list, { art = Art.icon("star"), height = 66, color = C(150, 158, 188), title = "Roblox Premium perks", sub = "x1.2 everything, +1 pet slot and +1 daily wheel spin." .. (Util.has(d, "premium") and "  Active!" or "") })
		storeRows.set(list)
	end

	-- ===================================================================== LEADERBOARDS
	local boards = window("boards", "TOP NINJAS", UDim2.fromOffset(620, 560), "pink")
	local boardI = 1
	local boardTitle = Ui.text(boards.body, { Position = UDim2.fromOffset(60, 0), Size = UDim2.new(1, -120, 0, 44), Text = "", TextSize = 26, TextColor3 = Ui.GOLD })
	local boardRows = rows(boards.body, { Position = UDim2.fromOffset(0, 52), Size = UDim2.new(1, 0, 1, -52) })
	local boardReq = 0
	function boards.refresh()
		local b = Config.boards[boardI]
		boardTitle.Text = b[2]
		boardReq += 1
		local req = boardReq
		task.spawn(function()
			local ok, data = ctx.call("boards", b[1])
			if req ~= boardReq or not boards.root.Visible then
				return
			end
			local list = {}
			if ok and type(data) == "table" then
				for i, r in data do
					table.insert(list, {
						art = Art.text("#" .. i, i == 1 and Ui.GOLD or i == 2 and C(230, 236, 250) or i == 3 and C(255, 170, 110) or Ui.WHITE), height = 46,
						color = r.name == player.DisplayName and C(86, 190, 90) or nil, title = r.name, price = { r.text, b[1] == "coins" and "coins" or b[1] == "chi" and "chi" or b[1] == "might" and "might" or "crown" },
					})
				end
			end
			boardRows.set(list)
		end)
	end
	Ui.button(boards.body, { Text = "<", Color = "white", Size = UDim2.fromOffset(48, 44), TextSize = 26, Click = function()
		boardI = (boardI - 2) % #Config.boards + 1
		boards.refresh()
	end })
	Ui.button(boards.body, { Text = ">", Color = "white", Size = UDim2.fromOffset(48, 44), Position = UDim2.new(1, -48, 0, 0), TextSize = 26, Click = function()
		boardI = boardI % #Config.boards + 1
		boards.refresh()
	end })

	-- ===================================================================== DUELS
	local duel = window("duel", "DUEL ARENA", UDim2.fromOffset(620, 500), "red")
	local duelRows = rows(duel.body, { Size = UDim2.fromScale(1, 1) })
	function duel.refresh()
		local list = { {
			art = Art.icon("blade"), height = 74, color = C(255, 150, 90), title = "Training Rival", sub = "Practice duel against the dojo's rival. Win for Souls.",
			button = { "FIGHT", "green", function()
				if act("duel_npc") then
					duel.close()
				end
			end },
		} }
		for _, p in Players:GetPlayers() do
			if p ~= player then
				table.insert(list, {
					art = Art.icon("fist"), height = 66, title = p.DisplayName, sub = "Rank " .. Config.ranks[p:GetAttribute("rank") or 1].name,
					button = { "CHALLENGE", "red", function()
						act("duel_request", p.UserId)
					end },
				})
			end
		end
		duelRows.set(list)
	end

	-- ===================================================================== SETTINGS
	local settings = window("settings", "MENU", UDim2.fromOffset(460, 420), "blue")
	local setRows = rows(settings.body, { Size = UDim2.fromScale(1, 1) })
	function settings.refresh()
		local Vfx = require(script.Parent.Vfx)
		local function toggle(title, sub, on, fn)
			return { height = 62, title = title, sub = sub, button = { on and "ON" or "OFF", on and "green" or "grey", function()
				fn()
				settings.refresh()
			end } }
		end
		setRows.set({
			toggle("Sound", "Swings, hits and chimes.", Vfx.soundOn, function()
				Vfx.soundOn = not Vfx.soundOn
			end),
			toggle("Camera shake", "Shake on heavy hits.", Vfx.shakeOn, function()
				Vfx.shakeOn = not Vfx.shakeOn
			end),
			toggle("Clip mode", "Hides the screen buttons for recording. Type /clip to bring them back.", ctx.clipMode, function()
				settings.close()
				ctx.setClipMode(not ctx.clipMode)
			end),
			{ height = 62, title = "Promo codes", sub = "Got a code from a video?", button = { "ENTER", "yellow", function()
				ctx.open("rewards")
			end } },
			{ height = 62, title = "Altar, wheel and more", sub = "Fortune wheel, Old Master and duels are on the first island.", button = { "WHEEL", "yellow", function()
				ctx.open("wheel")
			end } },
		})
	end

	-- ===================================================================== TRADE
	local trade = window("trade", "TRADE", UDim2.fromOffset(900, 560), "orange")
	local pick = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, trade.body)
	local pickRows = rows(pick, { Size = UDim2.fromScale(1, 1) })
	local sess = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, trade.body)
	local session, demo, lockAt = nil, false, nil
	local function tradeAct(action, arg)
		if demo then
			return true
		end
		return act(action, arg)
	end
	local sideUi = {}
	for i, who in { "mine", "theirs" } do
		local card = Ui.card(sess, { Position = UDim2.new(i == 1 and 0 or 0.5, i == 1 and 0 or 5, 0, 0), Size = UDim2.new(0.5, -5, 0, 236) }, i == 1 and C(86, 170, 240) or C(240, 150, 90))
		local title = Ui.text(card, { Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 26), Text = "", TextSize = 20, TextXAlignment = LEFT })
		local status = Ui.text(card, { Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 26), Text = "", TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right })
		local grid = new("Frame", { Position = UDim2.fromOffset(8, 34), Size = UDim2.new(1, -16, 0, 160), BackgroundTransparency = 1 }, card)
		new("UIGridLayout", { CellSize = UDim2.fromOffset(74, 74), CellPadding = UDim2.fromOffset(6, 6) }, grid)
		local gems = Ui.text(card, { Position = UDim2.fromOffset(40, 200), Size = UDim2.new(1, -50, 0, 28), Text = "", TextSize = 18, TextXAlignment = LEFT })
		Ui.icon(card, "gems", 26, { Position = UDim2.fromOffset(10, 201) })
		sideUi[who] = { title = title, status = status, grid = grid, gems = gems }
	end
	local invLabel = Ui.text(sess, { Position = UDim2.fromOffset(0, 242), Size = UDim2.new(0.6, 0, 0, 22), Text = "Your pets (click to offer; put equipped pets away first)", TextSize = 15, TextXAlignment = LEFT, Outline = 2 })
	local inv = Ui.scroll(sess, { Position = UDim2.fromOffset(0, 266), Size = UDim2.new(1, -250, 1, -330) })
	new("UIGridLayout", { CellSize = UDim2.fromOffset(70, 70), CellPadding = UDim2.fromOffset(6, 6) }, inv)
	local gemBox = new("TextBox", { Position = UDim2.new(1, -240, 0, 270), Size = UDim2.fromOffset(130, 40), BackgroundColor3 = Ui.WHITE, Text = "", PlaceholderText = "Gems", Font = Ui.TITLE, TextSize = 20, TextColor3 = Ui.INK }, sess)
	Ui.corner(gemBox, 10)
	Ui.stroke(gemBox, 3, Ui.INK)
	Ui.button(sess, { Text = "OFFER", Color = "purple", Size = UDim2.fromOffset(100, 40), Position = UDim2.new(1, -102, 0, 270), TextSize = 17, Click = function()
		tradeAct("trade_gems", tonumber(gemBox.Text) or 0)
	end })
	local fair = Ui.text(sess, { Position = UDim2.new(1, -240, 0, 318), Size = UDim2.fromOffset(238, 44), Text = "", TextSize = 16, TextWrapped = true, Outline = 2 })
	local lockBtn = Ui.button(sess, { Text = "LOCK IN", Color = "yellow", Size = UDim2.fromOffset(170, 50), Position = UDim2.new(0, 0, 1, -52), TextSize = 22, Click = function()
		tradeAct("trade_lock")
	end })
	local confirmBtn = Ui.button(sess, { Text = "CONFIRM", Color = "grey", Size = UDim2.fromOffset(220, 50), Position = UDim2.new(0, 180, 1, -52), TextSize = 22, Click = function()
		tradeAct("trade_confirm")
	end })
	Ui.button(sess, { Text = "CANCEL", Color = "red", Size = UDim2.fromOffset(140, 50), Position = UDim2.new(1, -140, 1, -52), TextSize = 20, Click = function()
		tradeAct("trade_cancel")
		if demo then
			trade.close()
		end
	end })
	local function petCell(parent, petId, evo, lvl, click)
		local def = Config.petById[petId]
		if not def then
			return
		end
		local b = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = Config.rarity[def.rarity].color:Lerp(Ui.WHITE, 0.5) }, parent)
		Ui.corner(b, 12)
		Ui.stroke(b, 3, Ui.INK)
		Art.pet(def, 0, evo)(b)
		Ui.text(b, { Position = UDim2.new(0, 0, 1, -18), Size = UDim2.new(1, 0, 0, 16), Text = "Lv " .. (lvl or 1), TextSize = 13, Outline = 2 })
		if click then
			b.Activated:Connect(click)
		end
	end
	local function drawSession()
		local s = session
		if not s then
			return
		end
		for who, ui in sideUi do
			local side = s[who]
			ui.title.Text = who == "mine" and "YOU OFFER" or (s.partner .. " OFFERS")
			ui.status.Text = side.confirmed and "CONFIRMED" or side.locked and "LOCKED" or "choosing..."
			ui.status.TextColor3 = side.locked and C(150, 255, 150) or Ui.WHITE
			ui.gems.Text = Util.fmt(side.gems or 0) .. " Gems"
			for _, c in ui.grid:GetChildren() do
				if c:IsA("TextButton") then
					c:Destroy()
				end
			end
			for _, it in side.items do
				petCell(ui.grid, it.petId, it.evo, it.lvl, who == "mine" and function()
					tradeAct("trade_remove", "pet:" .. tostring(it.id))
				end or nil)
			end
		end
		for _, c in inv:GetChildren() do
			if c:IsA("TextButton") then
				c:Destroy()
			end
		end
		local offered = {}
		for _, it in s.mine.items do
			offered[it.id] = true
		end
		for _, p in sortedPets() do
			if not offered[p.uid] and not table.find(S().equipped, p.uid) then
				petCell(inv, p.id, p.evo, p.lvl, function()
					tradeAct("trade_add", "pet:" .. p.uid)
				end)
			end
		end
		local a, b = s.mine.value or 0, s.theirs.value or 0
		local ratio = (a + 1) / (b + 1)
		fair.Text = (ratio > 1.6 and "You are giving a lot more." or ratio < 0.625 and "You are getting a lot more." or "Looks fair.") .. ("\nYours %s  /  Theirs %s"):format(Util.fmt(a), Util.fmt(b))
		fair.TextColor3 = ratio > 1.6 and C(255, 170, 150) or Ui.WHITE
		lockBtn.setText(s.mine.locked and "UNLOCK" or "LOCK IN")
		lockBtn.setColor(s.mine.locked and "orange" or "yellow")
		lockAt = (s.mine.locked and s.theirs.locked) and (os.clock() + (s.wait or 0)) or nil
	end
	task.spawn(function()
		while true do
			task.wait(0.25)
			if session and sess.Visible then
				if not lockAt then
					confirmBtn.setText("CONFIRM")
					confirmBtn.setColor("grey")
				elseif os.clock() < lockAt then
					confirmBtn.setText(("CONFIRM IN %d"):format(math.ceil(lockAt - os.clock())))
					confirmBtn.setColor("grey")
				else
					confirmBtn.setText(session.mine.confirmed and "WAITING..." or "CONFIRM")
					confirmBtn.setColor("green")
				end
			end
		end
	end)
	function trade.refresh()
		pick.Visible = session == nil
		sess.Visible = session ~= nil
		if session then
			drawSession()
			return
		end
		local list = {}
		for _, p in Players:GetPlayers() do
			if p ~= player then
				table.insert(list, {
					art = Art.icon("trade"), height = 66, title = p.DisplayName, sub = "Rank " .. Config.ranks[p:GetAttribute("rank") or 1].name,
					button = { "TRADE", "green", function()
						act("trade_request", p.UserId)
					end },
				})
			end
		end
		if #list == 0 then
			table.insert(list, { art = Art.icon("trade"), height = 80, title = "Nobody else is here yet", sub = "Trade pets and Gems with other players. Both sides lock in, wait 5 seconds, then confirm." })
		end
		pickRows.set(list)
	end
	trade.onClose = function()
		if session and not demo then
			task.spawn(ctx.call, "trade_cancel")
		end
		session, demo = nil, false
	end
	function trade.demoSession(data)
		demo = true
		session = data
		if not trade.root.Visible then
			trade.open()
		else
			trade.refresh()
		end
	end
	ctx.R.TradeSync.OnClientEvent:Connect(function(data)
		if data.type == "request" then
			P.ask(data.from .. " wants to trade", function()
				act("trade_accept", data.fromId)
			end, function()
				ctx.call("trade_decline")
			end)
		elseif data.type == "session" then
			demo = false
			session = data
			if not trade.root.Visible then
				ctx.open("trade")
			else
				trade.refresh()
			end
		elseif data.type == "closed" then
			session = nil
			if trade.root.Visible then
				trade.close()
			end
			if data.text and data.text ~= "Trade complete" then
				toast(data.text, "info")
			end
		end
	end)

	-- ===================================================================== yes / no prompt
	local askN = 0
	function P.ask(text, yes, no)
		askN += 1
		local card = Ui.card(app, { Position = UDim2.new(0.5, 0, 0, 170 + (askN % 3) * 12), AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(440, 110), ZIndex = 50 }, C(255, 190, 70))
		Ui.text(card, { Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 0, 40), Text = text, TextScaled = true, ZIndex = 51 })
		local done = false
		local function finish(fn)
			if done then
				return
			end
			done = true
			card:Destroy()
			if fn then
				task.spawn(fn)
			end
		end
		Ui.button(card, { Text = "ACCEPT", Color = "green", Size = UDim2.fromOffset(190, 44), Position = UDim2.fromOffset(20, 56), ZIndex = 51, Click = function()
			finish(yes)
		end })
		Ui.button(card, { Text = "NO THANKS", Color = "red", Size = UDim2.fromOffset(190, 44), Position = UDim2.fromOffset(230, 56), ZIndex = 51, Click = function()
			finish(no)
		end })
		task.delay(30, function()
			finish(no)
		end)
	end

	-- ===================================================================== hatch / evolve / clone reveal
	local hatchBusy = false
	function P.hatch(petId, _, source, evo, n)
		local def = Config.petById[petId]
		if not def then
			return
		end
		local waited = 0
		while hatchBusy and waited < 12 do
			waited += task.wait(0.1)
		end
		hatchBusy = true
		local rar = Config.rarity[def.rarity]
		local egg = Config.eggById[source]
		local dim = new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.INK, BackgroundTransparency = 1, ZIndex = 60 }, app)
		Ui.tween(dim, 0.2, { BackgroundTransparency = 0.3 })
		local skip = false
		dim.Activated:Connect(function()
			skip = true
		end)
		local stage = new("Frame", { Size = UDim2.fromOffset(520, 520), Position = UDim2.fromScale(0.5, 0.48), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 61 }, dim)
		if egg then
			local e = new("Frame", { Size = UDim2.fromOffset(170, 220), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = egg.color, ZIndex = 62 }, stage)
			Ui.corner(e, UDim.new(0.5, 0))
			Ui.stroke(e, 5, Ui.INK)
			for i = 1, 7 do
				Ui.tween(e, 0.11, { Rotation = (i % 2 == 0 and -1 or 1) * (5 + i * 2.5) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				task.wait(0.12)
				if skip then
					break
				end
			end
			local flash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.WHITE, ZIndex = 70 }, dim)
			Ui.tween(flash, 0.45, { BackgroundTransparency = 1 })
			task.delay(0.5, function()
				flash:Destroy()
			end)
			e:Destroy()
		end
		local glow = new("Frame", { Size = UDim2.fromOffset(330, 330), Position = UDim2.fromScale(0.5, 0.46), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = rar.color, BackgroundTransparency = 0.25, ZIndex = 61 }, stage)
		Ui.corner(glow, UDim.new(0.5, 0))
		Ui.stroke(glow, 6, Ui.WHITE)
		local gs = new("UIScale", { Scale = 0.2 }, glow)
		Ui.tween(gs, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
		local box = new("Frame", { Size = UDim2.fromOffset(300, 300), Position = UDim2.fromScale(0.5, 0.46), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 62 }, stage)
		Art.pet(def, 1.4, evo)(box)
		Ui.text(stage, { Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 46), Text = source == "evolve" and "EVOLVED!" or source == "clone" and "CLONED!" or "YOU HATCHED", TextSize = 38, TextColor3 = Ui.GOLD, Outline = 4, ZIndex = 63 })
		Ui.text(stage, { Position = UDim2.new(0, 0, 1, -104), Size = UDim2.new(1, 0, 0, 48), Text = Util.petName({ id = petId, evo = evo or 0 }) .. ((n or 1) > 1 and ("  x" .. n) or ""), TextSize = 40, TextColor3 = (evo or 0) > 0 and Config.EVOS[evo].col or Ui.WHITE, Outline = 4, ZIndex = 63 })
		Ui.text(stage, { Position = UDim2.new(0, 0, 1, -54), Size = UDim2.new(1, 0, 0, 34), Text = rar.name:upper() .. "   +" .. Util.fmt(def.boost * Config.EVOS[evo or 0].mult * 100) .. "% power", TextSize = 26, TextColor3 = rar.color, Outline = 3, ZIndex = 63 })
		local t0 = os.clock()
		skip = false
		while os.clock() - t0 < 2.4 and not skip do
			task.wait(0.05)
		end
		Ui.tween(dim, 0.15, { BackgroundTransparency = 1 })
		stage:Destroy()
		task.wait(0.15)
		dim:Destroy()
		hatchBusy = false
		if pets.root.Visible then
			pets.refresh()
		end
	end

	-- ===================================================================== open / refresh plumbing
	function P.anyOpen()
		for _, w in windows do
			if w.root.Visible then
				return true
			end
		end
		return false
	end
	function P.refreshVisible()
		for _, w in windows do
			if w.root.Visible and w.refresh then
				w.refresh()
			end
		end
	end
	function ctx.open(name, tab)
		if string.sub(name, 1, 6) == "chest:" then
			act("chest", string.sub(name, 7))
			return
		end
		if name == "clone" then
			name, tab = "pets", "mine"
			toast("Pick a pet and press CLONE.", "info")
		end
		local w = P[name]
		if type(w) ~= "table" or not w.root then
			return
		end
		for _, o in windows do
			if o ~= w and o.root.Visible then
				o.close()
			end
		end
		if tab and w.tab then
			w.tab(tab)
		end
		if not w.root.Visible then
			w.open()
		end
	end
	-- chest timers tick while the rewards window is open
	task.spawn(function()
		while true do
			task.wait(1)
			if rewards.root.Visible then
				rewards.refresh()
			end
		end
	end)

	return P
end

return Panels
