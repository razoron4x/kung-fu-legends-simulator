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
local Skins = require(script.Parent.Skins)
local Icons = require(ReplicatedStorage.Shared.Icons)
local ArtIds = require(ReplicatedStorage.Shared.ArtIds)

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
		-- painted 2D icon when the art set has one; the 3D model is the fallback (and still follows the player)
		local img = ArtIds["pet_" .. def.id]
		if img then
			new("ImageLabel", { Size = UDim2.fromScale(0.94, 0.94), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Image = img, ScaleType = Enum.ScaleType.Fit, ZIndex = 2 }, parent)
			return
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
-- a plain picture from an image id, or the fallback when there is none
function Art.pic(image, fallback, scale)
	if not image then
		return fallback
	end
	return function(parent)
		local s = scale or 0.94
		new("ImageLabel", { Size = UDim2.fromScale(s, s), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Image = image, ScaleType = Enum.ScaleType.Fit }, parent)
	end
end
-- chest picture by rarity; falls back to the drawn orb
function Art.chestArt(chest, streak)
	local image = Icons.chest(chest.id, streak)
	if not image then
		return Art.orb(chest.col, chest.col:Lerp(C(0, 0, 0), 0.3), "chest")
	end
	return function(parent)
		new("ImageLabel", { Size = UDim2.fromScale(0.96, 0.96), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Image = image, ScaleType = Enum.ScaleType.Fit }, parent)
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
	-- ===== like / favorite / group support (likes cannot be detected or rewarded, so they are only asked for)
	function Panels.promptFavorite()
		if game.PlaceId == 0 then
			toast("Favorite works in the live game", "bad")
			return
		end
		local ok = pcall(function()
			game:GetService("AvatarEditorService"):PromptSetFavorite(game.PlaceId, Enum.AvatarItemType.Asset, true)
		end)
		if not ok then
			toast("Tap the star on the game page to favorite!", "good")
		end
	end
	function Panels.joinGroup()
		if Config.GROUP_ID == 0 then
			toast("Our group opens soon. Check back!", "bad")
			return
		end
		local d = S()
		if d.flags and d.flags.groupReward then
			toast("You already got the group reward. Thanks for joining!", "good")
			return
		end
		local inGroup = select(2, pcall(player.IsInGroup, player, Config.GROUP_ID)) == true
		if not inGroup then
			-- PromptJoinAsync yields until the prompt closes and returns how it went
			local ok, status = pcall(function()
				return game:GetService("GroupService"):PromptJoinAsync(Config.GROUP_ID)
			end)
			if not ok then
				toast("Could not open the group prompt. Try again soon.", "bad")
				return
			elseif status == Enum.GroupMembershipStatus.JoinRequestPending then
				toast("Join request sent! Claim your Gems here once you are accepted.", "good")
				return
			elseif status ~= Enum.GroupMembershipStatus.Joined and status ~= Enum.GroupMembershipStatus.AlreadyMember then
				return -- closed the prompt without joining
			end
		end
		act("group_reward")
	end
	task.spawn(function()
		local tips = {
			("Enjoying Kung Fu Legends? Press LIKE and FAVORITE! A new code drops at %s likes."):format(Config.LIKE_GOAL),
			("Join our Roblox group for %d free Gems and the Group Chest! Find it in Rewards > Daily Rewards."):format(Config.GROUP_REWARD.gems),
			"New codes drop in our videos and at every like goal. Type them in REWARDS.",
		}
		if Config.GROUP_ID == 0 then
			table.remove(tips, 2) -- no group yet
		end
		local i = 0
		task.wait(90)
		while true do
			i = i % #tips + 1
			pcall(function()
				local tcs = game:GetService("TextChatService")
				local channel = tcs:FindFirstChild("TextChannels") and tcs.TextChannels:FindFirstChild("RBXGeneral")
				if channel then
					channel:DisplaySystemMessage('<font color="#FFD23C"><b>[Kung Fu Legends]</b></font> ' .. tips[i])
				end
			end)
			task.wait(Config.SUPPORT_CHAT_EVERY)
		end
	end)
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
	-- ===== rarity backgrounds for catalog cells: a tinted gradient from Uncommon up, a glowing rim from Rare,
	-- a gradient that turns from Epic, a pulse from Legendary and a colour cycle for Ultra Mythic
	local tiered = {} -- { frame = catalog frame, items = { { grad, rim, r, col } } }
	local function tierFx(b, r: number, bucket)
		local col = Config.rarity[r].color
		local grad = new("UIGradient", { Rotation = 55, Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, col:Lerp(Ui.WHITE, r == 1 and 0.9 or 0.72)),
			ColorSequenceKeypoint.new(0.5, col:Lerp(Ui.WHITE, r >= 6 and 0.85 or (r == 1 and 0.8 or 0.35))),
			ColorSequenceKeypoint.new(1, col:Lerp(Ui.WHITE, r == 1 and 0.7 or 0.08)),
		}) }, b)
		local rim
		if r >= 3 then
			local glow = new("Frame", { Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4), BackgroundTransparency = 1 }, b)
			Ui.corner(glow, 11)
			rim = new("UIStroke", { Color = col:Lerp(Ui.WHITE, 0.25), Thickness = math.min(1 + (r - 2), 4), Transparency = 0.15 }, glow)
		end
		if r >= 4 then
			table.insert(bucket, { grad = grad, rim = rim, r = r, col = col })
		end
	end
	local function shown(gui)
		local g = gui
		while g and g:IsA("GuiObject") do
			if not g.Visible then
				return false
			end
			g = g.Parent
		end
		return true
	end
	game:GetService("RunService").Heartbeat:Connect(function()
		local now = os.clock()
		for _, cat in tiered do
			if #cat.items > 0 and shown(cat.frame) then
				for _, it in cat.items do
					it.grad.Rotation = (now * (20 + it.r * 14)) % 360
					if it.rim and it.r >= 5 then
						it.rim.Transparency = 0.1 + (math.sin(now * (2 + it.r * 0.5)) * 0.5 + 0.5) * 0.55
					end
					if it.r >= 9 then
						-- Transcendent: a slow sweep of molten gold into white
						local k = math.sin(now * 1.6) * 0.5 + 0.5
						local c = Color3.fromRGB(255, 196, 60):Lerp(Color3.fromRGB(255, 120, 60), k * 0.4)
						it.grad.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, c), ColorSequenceKeypoint.new(0.5, Ui.WHITE), ColorSequenceKeypoint.new(1, c:Lerp(Ui.WHITE, 0.3)) })
						it.rim.Color = Color3.fromRGB(255, 240, 170):Lerp(c, k)
					elseif it.r >= 7 then
						local c = Color3.fromHSV((now * 0.25) % 1, 0.55, 1)
						it.grad.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, c:Lerp(Ui.WHITE, 0.6)), ColorSequenceKeypoint.new(0.5, Ui.WHITE), ColorSequenceKeypoint.new(1, c) })
						it.rim.Color = c
					end
				end
			end
		end
	end)

	local function catalog(parent, spec)
		local frame = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, parent)
		local grid = Ui.scroll(frame, { Size = UDim2.new(0.6, -6, 1, 0) })
		new("UIGridLayout", { CellSize = UDim2.fromOffset(spec.cellW or 112, spec.cellH or 122), CellPadding = UDim2.fromOffset(9, 9), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
		new("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingLeft = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5) }, grid)
		local pane = Ui.card(frame, { Position = UDim2.new(0.6, 6, 0, 0), Size = UDim2.new(0.4, -6, 1, 0) }, C(70, 120, 214))
		local holder
		local cells, sig, selected = {}, nil, nil
		local lastList -- the list from the last refresh, so picking a cell does not rebuild (and re-sort) it
		local self = { frame = frame }
		local bucket = { frame = frame, items = {} }
		table.insert(tiered, bucket)

		local function drawPane()
			if holder then
				holder:Destroy()
			end
			holder = new("Frame", { Size = UDim2.new(1, -20, 1, -16), Position = UDim2.fromOffset(10, 8), BackgroundTransparency = 1 }, pane)
			new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, holder)
			local entry
			for _, e in lastList or spec.list() do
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

		-- one grid cell. Cells are kept by key and reused, so a re-sort (new pet, level up) only moves them
		local function makeCell(e, key)
			local b = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = C(214, 232, 255) }, grid)
			Ui.corner(b, 14)
			local stroke = Ui.stroke(b, 3, Ui.INK)
			local rar = spec.rarity and spec.rarity(e)
			local fx
			if rar then
				local before = #bucket.items
				tierFx(b, rar, bucket.items)
				if #bucket.items > before then
					fx = bucket.items[#bucket.items]
				end
			end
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
			return { button = b, stroke = stroke, tag = tag, check = check, shade = shade, back = tagBack, rar = rar, fx = fx }
		end

		local function paint(c, e, key)
			local st = spec.cell(e)
			c.tag.Text = st.tag or ""
			c.tag.TextColor3 = st.tagColor or Ui.WHITE
			c.check.Visible = st.state == "owned" or st.state == "equipped"
			c.shade.Visible = st.state == "locked"
			c.button.BackgroundColor3 = st.state == "equipped" and C(170, 255, 150) or (st.back or (c.rar and Ui.WHITE) or C(214, 232, 255))
			c.back.BackgroundColor3 = st.state == "equipped" and C(40, 146, 34) or Ui.INK
			c.stroke.Color = key == selected and Ui.GOLD or Ui.INK
			c.stroke.Thickness = key == selected and 5 or 3
		end

		local building = 0
		function self.refresh()
			local list = spec.list()
			lastList = list
			local keys = {}
			for i, e in list do
				keys[i] = tostring(spec.key(e))
			end
			local newSig = table.concat(keys, ",")
			if newSig ~= sig then
				sig = newSig
				building += 1
				local token = building
				-- drop the cells that left the list, keep the rest
				local keep = {}
				for _, k in keys do
					keep[k] = true
				end
				for k, c in cells do
					if not keep[k] then
						c.button:Destroy()
						if c.fx then
							local at = table.find(bucket.items, c.fx)
							if at then
								table.remove(bucket.items, at)
							end
						end
						cells[k] = nil
					end
				end
				if not selected or not keep[selected] then
					selected = spec.default and spec.default(list) or keys[1]
				end
				-- the first screenful is made now; the rest follow a batch per frame so a long list opens at once
				local made = 0
				for i, e in list do
					local key = keys[i]
					local c = cells[key]
					if not c then
						if made >= 24 then
							break
						end
						made += 1
						c = makeCell(e, key)
						cells[key] = c
					end
					c.button.LayoutOrder = i
					paint(c, e, key)
				end
				if made >= 24 then
					task.defer(function()
						local n = 0
						for i, e in list do
							if token ~= building then
								return
							end
							local key = keys[i]
							if not cells[key] then
								cells[key] = makeCell(e, key)
								n += 1
								if n % 12 == 0 then
									task.wait()
									if token ~= building then
										-- a newer refresh took over; it will make whatever is still missing
										return
									end
								end
							end
							local c = cells[key]
							c.button.LayoutOrder = i
							paint(c, e, key)
						end
					end)
				end
			else
				for i, e in list do
					local c = cells[keys[i]]
					if c then
						paint(c, e, keys[i])
					end
				end
			end
			select(selected)
		end
		return self
	end

	-- the best belt you own, as a place on the belt ladder: blades and Kung Fu styles each need one
	local function beltIndex()
		local best = 1
		for _, b in Config.belts do
			if S().belts[b.id] then
				best = b.index
			end
		end
		return best
	end
	local styleSpec = {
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
		rarity = function(e)
			return e.rarity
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
			elseif beltIndex() < e.needBelt then
				return { tag = "Needs belt", state = "locked" }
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
			D.line("Rarity", Config.rarity[e.rarity].name, Config.rarity[e.rarity].color)
			D.line("Finisher", e.moves[#e.moves][1])
			D.line("PVP hit", tostring(Util.pvpDamage({ sword = d.sword, style = e.id, belt = d.belt, rank = d.rank }, "fist")) .. " damage", Config.FIGHT.kungfu.col)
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
			elseif beltIndex() < e.needBelt then
				D.note("Upgrade your belt to the " .. Config.belts[e.needBelt].name .. " to learn this Kung Fu.", C(255, 150, 150))
				D.button("NEEDS BELT", "grey", function() end)
			else
				D.price(e.price, "chi")
				D.button("LEARN", "green", function()
					act("buy_style", e.id)
				end)
			end
		end,
	}

	-- ===================================================================== CLOTHES (shop tab, and the wardrobe tab of the Aura Shrine)
	local CUR_NAME = { coins = "Coins", chi = "Chi", souls = "Souls" }
	local function skinArt(e)
		local sp = Skins.SPEC[e.id]
		return Art.image("skin", e.id, Art.orb(sp.cloth, sp.glow))
	end
	local skinSpec = {
		list = function()
			return Config.skins
		end,
		key = function(e)
			return e.id
		end,
		rarity = function(e)
			return e.rarity
		end,
		art = skinArt,
		default = function()
			return S().skin or Config.skins[1].id
		end,
		cell = function(e)
			local d = S()
			if d.skin == e.id then
				return { tag = "ON", state = "equipped" }
			elseif d.skins[e.id] then
				return { tag = "OWNED", state = "owned" }
			elseif e.product then
				return { tag = Util.byId(Config.products, e.product).robux .. " R$", tagColor = C(150, 255, 150) }
			elseif e.season then
				return { tag = "SEASON", tagColor = C(150, 255, 220) }
			elseif not found(e.island) then
				return { tag = Config.islands[e.island].name, state = "locked" }
			end
			return { tag = Util.fmt(e.price) .. " " .. CUR_NAME[e.cur], tagColor = (d[e.cur] or 0) >= e.price and C(150, 255, 150) or Ui.WHITE }
		end,
		detail = function(e, D)
			local d = S()
			local rar = Config.rarity[e.rarity]
			D.title(e.name)
			D.sub(rar.name .. " outfit" .. (e.product and "   Premium" or e.season and "   Season Pass" or ("   " .. Config.islands[e.island].name .. " shop")), rar.color)
			D.art(skinArt(e), 120)
			D.note(e.desc)
			D.note("Clothes change your look for everyone to see. Your aura, blade and belt still show.")
			if d.skin == e.id then
				D.button("TAKE OFF", "orange", function()
					act("equip_skin", "none")
				end)
			elseif d.skins[e.id] then
				D.button("WEAR", "blue", function()
					act("equip_skin", e.id)
				end)
			elseif e.product then
				D.button(Util.byId(Config.products, e.product).robux .. " R$", "green", function()
					act("buy_skin", e.id)
				end)
			elseif e.season then
				for t, r in Config.SEASON.rewards do
					local track = (r.free.skin == e.id and "free") or (r.premium.skin == e.id and "premium") or nil
					if track then
						D.note(("Earned on the Season Pass: tier %d, %s track."):format(t, track))
					end
				end
				D.button("SEASON PASS", "purple", function()
					ctx.open("season")
				end)
			elseif not found(e.island) then
				D.note("Climb to " .. Config.islands[e.island].name .. " to buy this outfit.")
				D.button("LOCKED", "grey", function() end)
			else
				D.price(e.price, e.cur)
				D.button("BUY", "green", function()
					act("buy_skin", e.id)
				end)
			end
		end,
	}

	-- ===================================================================== SHOP (blades, belts, skills, ranks)
	local shop = window("shop", "SHOP", UDim2.fromOffset(900, 560), "blue")
	local shopTab = "blades"
	local shopAuraCat
	local shopPages = {}
	for _, id in { "blades", "belts", "kungfu", "clothes", "auras", "skills", "ranks" } do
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
				return kind == "sword" and Art.image("sword", e.id, Art.sword(e)) or Art.pic(Icons.belt(e.id), Art.belt(e))
			end,
			rarity = function(e)
				return e.rarity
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
				elseif kind == "sword" and beltIndex() < e.needBelt then
					return { tag = "Needs belt", state = "locked" }
				end
				local price = kind == "sword" and Util.swordPrice(d, e) or e.price
				return { tag = Util.fmt(price), tagColor = d.coins >= price and C(150, 255, 150) or Ui.GOLD }
			end,
			detail = function(e, D)
				local d = S()
				D.title(e.name)
				D.sub(Config.islands[e.island].name .. (kind == "sword" and ("   " .. Config.elements[e.element].name) or ""), kind == "sword" and Config.elements[e.element].c1 or Ui.GOLD)
				D.art(kind == "sword" and Art.sword(e, 0.9) or Art.pic(Icons.belt(e.id), Art.belt(e)), kind == "sword" and 130 or 120)
				D.line("Rarity", Config.rarity[e.rarity].name, Config.rarity[e.rarity].color)
				if kind == "sword" then
					D.line("Might per swing", "+" .. Util.fmt(e.might * Util.G(d)))
					D.line("Needs belt", Config.belts[e.needBelt].name, beltIndex() >= e.needBelt and C(150, 255, 150) or C(255, 150, 150))
					local fight = Config.FIGHT[e.fight]
					D.line("Fighting style", fight.name, fight.col)
					D.line("PVP hit", tostring(Util.pvpDamage({ sword = e.id, style = d.style, belt = d.belt, rank = d.rank }, "blade")) .. " damage", fight.col)
					D.note(fight.desc)
				else
					D.line("Carries", Util.fmt(e.cap * Util.G(d)) .. " Might")
					D.line("PVP health", tostring(Util.pvpHp({ belt = e.id, rank = d.rank })) .. " HP", C(150, 255, 150))
					D.note("How much Might you can carry before you sell. Better belts also unlock better blades and Kung Fu.")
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
				elseif kind == "sword" and beltIndex() < e.needBelt then
					D.note("Upgrade your belt to the " .. Config.belts[e.needBelt].name .. " to swing this blade.", C(255, 150, 150))
					D.button("NEEDS BELT", "grey", function() end)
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
	local kungfuCat = catalog(shopPages.kungfu, styleSpec)
	local clothesCat = catalog(shopPages.clothes, skinSpec)
	local skillRows = rows(shopPages.skills, { Size = UDim2.fromScale(1, 1) })
	local rankRows = rows(shopPages.ranks, { Size = UDim2.fromScale(1, 1) })
	local function drawSkills()
		local d = S()
		local list = {}
		for _, name in { "jump", "speed" } do
			local def = Config.skills[name]
			local lvl = d.skills[name]
			local maxed = lvl >= def.max
			local needIsland = not maxed and def.needIsland and def.needIsland[lvl + 1]
			local locked = needIsland and not found(needIsland)
			table.insert(list, {
				art = Art.orb(name == "jump" and C(120, 220, 255) or C(150, 255, 200), Ui.WHITE, name == "jump" and "cloud" or "star"), height = 86,
				title = ("%s   %s"):format(def.name, def.label(lvl)), sub = def.desc .. (maxed and "" or ("\nNext: " .. def.label(lvl + 1) .. (locked and ("  (reach " .. Config.islands[needIsland].name .. ")") or ""))),
				price = not maxed and { def.price(lvl + 1), "coins" } or nil,
				button = { maxed and "MAXED" or locked and "LOCKED" or "UPGRADE", (maxed or locked) and "grey" or "green", function()
					if not maxed and not locked then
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
		elseif shopTab == "kungfu" then
			kungfuCat.refresh()
		elseif shopTab == "clothes" then
			clothesCat.refresh()
		elseif shopTab == "auras" then
			if shopAuraCat then
				shopAuraCat.refresh()
			end
		elseif shopTab == "skills" then
			drawSkills()
		else
			drawRanks()
		end
	end
	-- phones have no PETS button on the HUD, so the shop gets a PETS tab that opens the pets window; the tabs are
	-- a little narrower there to make room for it
	local compact = ctx.hud and ctx.hud.compact
	local shopTabs = { { "blades", "BLADES", 100 }, { "belts", "BELTS", 92 }, { "kungfu", "KUNG FU", 110 }, { "clothes", "CLOTHES", 112 }, { "auras", "AURAS", 92 }, { "skills", "SKILLS", 100 }, { "ranks", "RANKS", 92 } }
	if compact then
		shopTabs = { { "blades", "BLADES", 86 }, { "belts", "BELTS", 76 }, { "kungfu", "KUNG FU", 96 }, { "clothes", "CLOTHES", 98 }, { "auras", "AURAS", 80 }, { "pets", "PETS", 70 }, { "skills", "SKILLS", 84 }, { "ranks", "RANKS", 78 } }
		buyAll.Size = UDim2.fromOffset(100, 42)
		buyAll.Position = UDim2.new(1, -104, 0, 0)
	end
	shopSelect = Ui.tabs(shop.body, shopTabs, function(id)
		if id == "pets" then
			-- keep the shop's own tab lit for next time, then hand over to the pets window
			local back = shopTab
			task.defer(function()
				shopSelect(back)
				ctx.open("pets")
			end)
			return
		end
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
	local styleCat = catalog(styles.body, styleSpec)
	styles.refresh = styleCat.refresh

	-- ===================================================================== AURAS
	local auras = window("auras", "AURA SHRINE", UDim2.fromOffset(900, 540), "purple")
	local auraPages = {
		auras = new("Frame", { Position = UDim2.fromOffset(0, 52), Size = UDim2.new(1, 0, 1, -52), BackgroundTransparency = 1 }, auras.body),
		skins = new("Frame", { Position = UDim2.fromOffset(0, 52), Size = UDim2.new(1, 0, 1, -52), BackgroundTransparency = 1, Visible = false }, auras.body),
	}
	local auraTab = "auras"
	local skinCat = catalog(auraPages.skins, skinSpec)
	local auraSpec = {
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
			elseif e.rank or e.mastery then
				local met = Util.auraEarned(d, e)
				return { tag = met and "CLAIM!" or (e.rank and "Rank " .. e.rank or "Mastery " .. e.mastery), tagColor = met and C(150, 255, 150) or Ui.WHITE, state = not met and "locked" or nil }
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
			elseif e.rank or e.mastery then
				local met, need = Util.auraEarned(d, e)
				D.note("Earned, never bought. " .. need .. ".")
				D.button(met and "CLAIM" or "LOCKED", met and "green" or "grey", function()
					if met then
						act("buy_aura", e.id)
					end
				end)
			else
				D.price(e.price, e.cur)
				D.button("BUY", "green", function()
					act("buy_aura", e.id)
				end)
			end
		end,
	}
	local auraCat = catalog(auraPages.auras, auraSpec)
	shopAuraCat = catalog(shopPages.auras, auraSpec)
	function auras.refresh()
		if auraTab == "auras" then
			auraCat.refresh()
		else
			skinCat.refresh()
		end
	end
	local auraSelect = Ui.tabs(auras.body, { { "auras", "AURAS" }, { "skins", "CLOTHES" } }, function(id)
		auraTab = id
		auraPages.auras.Visible = id == "auras"
		auraPages.skins.Visible = id == "skins"
		auras.refresh()
	end)
	auras.tab = auraSelect
	auraSelect("auras")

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
		local d = S()
		local list = table.clone(d.pets)
		local eq = {}
		for _, uid in d.equipped do
			eq[uid] = true
		end
		-- work each pet's power out once, not on every comparison (a big pet list sorts thousands of times)
		local power = {}
		for _, p in list do
			power[p] = Util.petPower(p, d)
		end
		table.sort(list, function(a, b)
			if (eq[a.uid] or false) ~= (eq[b.uid] or false) then
				return eq[a.uid] == true
			end
			local pa, pb = power[a], power[b]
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
			return { tag = "Lv " .. p.lvl .. "  +" .. Util.fmt(Util.petPower(p, S()) * 100) .. "%", state = equipped and "equipped" or "none", tagColor = Config.rarity[def.rarity].color, back = Config.rarity[def.rarity].color:Lerp(Ui.WHITE, 0.55) }
		end,
		detail = function(p, D)
			local d = S()
			local def = Config.petById[p.id]
			local rar = Config.rarity[def.rarity]
			local evo = p.evo or 0
			D.title(Util.petName(p), evo > 0 and Config.EVOS[evo].col or Ui.WHITE)
			D.sub(rar.name, rar.color)
			D.art(Art.pet(def, 0.9, evo), 126)
			D.line("Power", "+" .. Util.fmt(Util.petPower(p, d) * 100) .. "% Might and Chi", C(150, 255, 150))
			if def.islandBoost then
				D.note("Season pet: grows stronger with every new island you discover.")
			end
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
				local pct = w / total * 100
				table.insert(odds, ("%s %s%%"):format(def.name, pct < 1 and tostring(math.floor(pct * 100 + 0.5) / 100) or tostring(math.floor(pct * 10 + 0.5) / 10)))
			end
			local open = found(egg.island)
			table.insert(list, {
				art = Art.image("egg", egg.id, Art.egg(egg)), height = 92, title = egg.name .. "   (" .. Config.islands[egg.island].name .. ")",
				sub = "Odds: " .. table.concat(odds, ",  "), price = { egg.price, egg.currency },
				button = { open and "HATCH" or "LOCKED", open and ((d[egg.currency] or 0) >= egg.price and "green" or "grey") or "grey", function()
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
			local known = isl.id == 1 or found(isl.id) -- discovered by climbing there; no rank needed
			local rankOk = true
			local need = {}
			if not rankOk then
				table.insert(need, "Rank " .. Config.ranks[isl.rank].name)
			end
			if d.skills.jump < isl.jumps then
				table.insert(need, "x" .. isl.jumps .. " Sky Jump")
			end
			table.insert(list, {
				art = Art.pic(Icons.island(isl.id), Art.orb(isl.accent, Config.elements[isl.element].c2, "cloud")), height = 82, titleColor = isl.accent:Lerp(Ui.WHITE, 0.5),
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
				art = Art.pic(Icons.element(id), Art.orb(el.c1, el.c2)), height = 78, titleColor = el.c1:Lerp(Ui.WHITE, 0.3),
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
	local streakText = Ui.text(codeCard, { Position = UDim2.fromOffset(14, 226), Size = UDim2.new(1, -28, 0, 60), Text = "", TextSize = 16, TextWrapped = true, Outline = 2 })
	local giftArt = Icons.image("reward_gift")
	if giftArt then
		new("ImageLabel", { Position = UDim2.new(0.5, 0, 0, 292), AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.new(1, -28, 1, -420), BackgroundTransparency = 1, Image = giftArt, ScaleType = Enum.ScaleType.Fit }, codeCard)
	end
	Ui.button(codeCard, { Name = "QuestBtn", Text = "DAILY QUESTS", Color = "green", Size = UDim2.new(1, -28, 0, 48), Position = UDim2.new(0, 14, 1, -116), TextSize = 20, TextScaled = true, Click = function()
		ctx.open("quests")
	end })
	Ui.button(codeCard, { Name = "DailyBtn", Text = "DAILY REWARDS", Color = "purple", Size = UDim2.new(1, -28, 0, 48), Position = UDim2.new(0, 14, 1, -60), TextSize = 20, TextScaled = true, Click = function()
		ctx.open("daily")
	end })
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
				art = Art.chestArt(chest, d.streak), height = 78,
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

	-- ===================================================================== DAILY REWARDS (seven day calendar)
	local daily = window("daily", "DAILY REWARDS", UDim2.fromOffset(940, 580), "yellow")
	local dayHolder = new("Frame", { Size = UDim2.new(1, 0, 0, 270), BackgroundTransparency = 1 }, daily.body)
	local dailyInfo = Ui.text(daily.body, { Position = UDim2.new(0, 10, 0, 276), Size = UDim2.new(1, -20, 0, 52), Text = "", TextSize = 18, TextWrapped = true, Outline = 2 })
	local claimBtn = Ui.button(daily.body, { Text = "CLAIM", Color = "green", Size = UDim2.fromOffset(280, 58), Position = UDim2.new(0.5, 0, 1, -64), AnchorPoint = Vector2.new(0.5, 0), TextSize = 26, Click = function()
		if act("daily") then
			daily.refresh()
		end
	end })
	local restoreBtn = Ui.button(daily.body, { Text = "RESTORE STREAK", Color = "purple", Size = UDim2.fromOffset(280, 58), Position = UDim2.new(0.5, 10, 1, -64), TextSize = 20, TextScaled = true, Click = function()
		act("daily_restore")
	end })
	local restoreDef = Util.byId(Config.products, "streak_restore")
	-- support strip: like / favorite / group. Roblox cannot see likes, so only the group join is rewarded.
	-- with no group (GROUP_ID 0) the group button is hidden and FAVORITE takes the whole right side
	local hasGroup = Config.GROUP_ID ~= 0
	local support = Ui.card(daily.body, { Position = UDim2.fromOffset(10, 334), Size = UDim2.new(1, -20, 0, 74) }, C(255, 120, 150))
	Ui.text(support, { Position = UDim2.fromOffset(14, 6), Size = UDim2.new(hasGroup and 0.52 or 0.66, -14, 1, -12), Text = ("Enjoying the game? Hit LIKE and FAVORITE! A new code drops at %s likes.%s"):format(Config.LIKE_GOAL, hasGroup and (" Join our group for %d free Gems."):format(Config.GROUP_REWARD.gems) or ""), TextSize = 15, TextWrapped = true, TextXAlignment = LEFT, Outline = 2 })
	Ui.button(support, { Name = "FavBtn", Text = "FAVORITE", Color = "yellow", Size = hasGroup and UDim2.new(0.2, -8, 0, 50) or UDim2.new(0.34, -14, 0, 50), Position = UDim2.new(hasGroup and 0.52 or 0.66, 4, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), TextSize = 20, TextScaled = true, Click = function()
		Panels.promptFavorite()
	end })
	local groupBtn = Ui.button(support, { Name = "GroupBtn", Text = "JOIN GROUP", Color = "green", Size = UDim2.new(0.28, -14, 0, 50), Position = UDim2.new(0.72, 4, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), TextSize = 20, TextScaled = true, Click = function()
		Panels.joinGroup()
		daily.refresh()
	end })
	groupBtn.Visible = hasGroup
	function daily.refreshSupport()
		local d = S()
		local got = d.flags and d.flags.groupReward
		groupBtn.setColor((Config.GROUP_ID == 0 or got) and "grey" or "green")
		groupBtn.setText(Config.GROUP_ID == 0 and "GROUP SOON" or got and "GROUP REWARD CLAIMED" or ("JOIN GROUP: %d GEMS"):format(Config.GROUP_REWARD.gems))
	end
	function daily.refresh()
		daily.refreshSupport()
		local d = S()
		local s = Util.dailyState(d, ctx.now())
		local n = #Config.daily
		local today = ctx.now() // 86400
		local claimed = s.broken and 0 or ((d.dailyDay or 0) == n and ((d.dailyLast or 0) == today and n or 0) or (d.dailyDay or 0))
		for _, c in dayHolder:GetChildren() do
			c:Destroy()
		end
		for i, r in Config.daily do
			local done, now = i <= claimed, i == s.next and s.canClaim
			local col = done and C(110, 150, 120) or now and C(255, 196, 60) or i == n and C(170, 100, 240) or C(96, 150, 232)
			local card = Ui.card(dayHolder, { Position = UDim2.new((i - 1) / n, 4, 0, i == n and 0 or 10), Size = UDim2.new(1 / n, -8, 1, i == n and 0 or -20) }, col)
			Ui.text(card, { Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 26), Text = "DAY " .. i, TextSize = 22, TextColor3 = now and Ui.WHITE or Ui.GOLD })
			local box = new("Frame", { Position = UDim2.new(0.5, -40, 0, 38), Size = UDim2.fromOffset(80, 80), BackgroundTransparency = 1 }, card)
			if i == n and Icons.chest("sanctum") then
				Art.pic(Icons.chest("sanctum"), nil)(box) -- last day: legendary chest
			elseif r.pets then
				Art.pet(Config.petById[r.pets[1]])(box)
			elseif Icons.image(r.eggBest and "reward_key" or r.spin and "reward_daily" or r.auto and "clock" or r.coinScale and "reward_coin_sack" or "reward_gift") then
				Art.icon(r.eggBest and "reward_key" or r.spin and "reward_daily" or r.auto and "clock" or r.coinScale and "reward_coin_sack" or "reward_gift")(box)
			else
				Art.icon(r.eggBest and "paw" or r.spin and "star" or r.auto and "clock" or "gems")(box)
			end
			Ui.text(card, { Position = UDim2.new(0, 6, 0, 124), Size = UDim2.new(1, -12, 1, -160), Text = r.text, TextSize = 14, TextWrapped = true, TextYAlignment = TOP, Outline = 2 })
			Ui.text(card, { Position = UDim2.new(0, 0, 1, -30), Size = UDim2.new(1, 0, 0, 24), Text = done and "CLAIMED" or now and "READY!" or "", TextSize = 17, TextColor3 = done and C(200, 255, 200) or Ui.WHITE })
		end
		if s.broken then
			dailyInfo.Text = ("You missed a day, so the calendar is back on day 1. Restore your streak (%d R$) to carry on from day %d."):format(restoreDef and restoreDef.robux or 0, s.lost)
		elseif s.canClaim then
			dailyInfo.Text = ("Day %d is ready! Come back every day: day 7 gives 2,500 Gems and an Epic pet."):format(s.next)
		else
			dailyInfo.Text = ("Claimed today. Day %d unlocks in %s."):format(s.next, Util.time((today + 1) * 86400 - ctx.now()))
		end
		claimBtn.setColor(s.canClaim and "green" or "grey")
		claimBtn.setText(s.canClaim and ("CLAIM DAY " .. s.next) or "CLAIMED")
		claimBtn.Position = s.broken and UDim2.new(0.5, -145, 1, -64) or UDim2.new(0.5, 0, 1, -64)
		restoreBtn.Visible = s.broken == true
	end
	-- pops up once after joining when today's reward is waiting
	task.delay(8, function()
		local d = S()
		if Util.dailyState(d, ctx.now()).canClaim and ((d.dailyDay or 0) > 0 or (d.rank or 1) > 1 or (d.tut or 0) >= 6) and not P.anyOpen() then
			ctx.open("daily")
		end
	end)

	-- ===================================================================== DAILY QUESTS (three a day + streak bonus)
	local quests = window("quests", "DAILY QUESTS", UDim2.fromOffset(720, 470), "green")
	local questRows = rows(quests.body, { Size = UDim2.fromScale(1, 1) })
	local QUEST_ICON = { strikes = "fist", sold = "coins", hatched = "paw", boss = "crown", time = "clock" }
	local openQuests = quests.onOpen
	quests.onOpen = function()
		openQuests()
		-- the server rolls today's quests (and syncs, which refreshes this window)
		task.spawn(ctx.call, "quests")
	end
	function quests.refresh()
		local d = S()
		local today = ctx.now() // 86400
		local list = {}
		if (d.questDay or 0) ~= today then
			table.insert(list, { art = Art.icon("clock"), height = 70, title = "New quests are on the way...", sub = "" })
		else
			for i, q in d.quests or {} do
				local def = Util.questDef(q.id)
				if def then
					local p, g = Util.questProgress(d, q)
					local done = p >= g
					table.insert(list, {
						art = Art.icon(QUEST_ICON[q.id] or "star"), height = 78,
						title = def.text, sub = ("%s / %s\nReward: %d Gems + more"):format(Util.fmt(p), Util.fmt(g), def.reward.gems or 0),
						subColor = done and C(170, 255, 170) or nil,
						button = { q.claimed and "CLAIMED" or done and "CLAIM" or "GO!", q.claimed and "grey" or done and "green" or "blue", function()
							if not q.claimed and done then
								act("quest_claim", i)
							elseif not q.claimed then
								quests.close()
							end
						end },
					})
				end
			end
		end
		local s = Util.questBonusState(d, ctx.now())
		local bonus = Config.questBonus[s.day]
		table.insert(list, {
			art = Art.pic(Icons.chest("sanctum"), Art.icon("chest")), height = 96, color = C(170, 100, 240),
			title = ("STREAK BONUS: DAY %d of 7"):format(s.day),
			sub = (s.claimed and ("Claimed! Streak: %d day%s. New quests in %s.\n"):format(s.streak, s.streak == 1 and "" or "s", Util.time((today + 1) * 86400 - ctx.now())) or "Finish all three quests:\n") .. bonus.text,
			button = { s.claimed and "CLAIMED" or "CLAIM", s.ready and "green" or "grey", function()
				act("quest_bonus")
			end },
		})
		-- support line: likes cannot be detected, so only the group join is rewarded
		local groupOpen = Config.GROUP_ID ~= 0 and not (d.flags and d.flags.groupReward)
		table.insert(list, {
			art = Art.pic(Icons.chest("group"), Art.icon("star")), height = 70, color = C(255, 120, 150),
			title = "Enjoying the game? LIKE and FAVORITE!",
			sub = ("A new code drops at %s likes.%s"):format(Config.LIKE_GOAL, groupOpen and (" Join our group for %d free Gems!"):format(Config.GROUP_REWARD.gems) or ""),
			button = { groupOpen and "JOIN GROUP" or "FAVORITE", groupOpen and "green" or "yellow", function()
				if groupOpen then
					Panels.joinGroup()
					quests.refresh()
				else
					Panels.promptFavorite()
				end
			end },
		})
		questRows.set(list)
	end

	-- ===================================================================== SEASON PASS (v35)
	local season = window("season", "SEASON PASS", UDim2.fromOffset(820, 560), "green")
	local sHead = Ui.card(season.body, { Size = UDim2.new(1, 0, 0, 128) }, C(40, 150, 120))
	local sArt = new("Frame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(112, 112), BackgroundTransparency = 1 }, sHead)
	Art.image("product", "season_premium", Art.icon("crown"))(sArt)
	local sTitle = Ui.text(sHead, { Position = UDim2.fromOffset(130, 6), Size = UDim2.new(1, -330, 0, 30), Text = Config.SEASON.name, TextSize = 24, TextXAlignment = LEFT, TextColor3 = Ui.GOLD })
	local sInfo = Ui.text(sHead, { Position = UDim2.fromOffset(130, 36), Size = UDim2.new(1, -330, 0, 40), Text = "", TextSize = 15, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = TOP, Outline = 2 })
	local sBar = new("Frame", { Position = UDim2.fromOffset(130, 84), Size = UDim2.new(1, -330, 0, 26), BackgroundColor3 = Ui.INK }, sHead)
	Ui.corner(sBar, 10)
	local sFill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C(120, 255, 200) }, sBar)
	Ui.corner(sFill, 10)
	local sBarText = Ui.text(sBar, { Size = UDim2.fromScale(1, 1), Text = "", TextSize = 15, ZIndex = 3, Outline = 2 })
	local sPremBtn = Ui.button(sHead, { Text = "", Color = "yellow", Size = UDim2.fromOffset(186, 52), Position = UDim2.new(1, -194, 0, 8), TextSize = 18, TextScaled = true, Click = function()
		if not Util.seasonPremium(S()) then
			act("store", "season_premium")
		end
	end })
	local sPlusBtn = Ui.button(sHead, { Text = "", Color = "purple", Size = UDim2.fromOffset(90, 52), Position = UDim2.new(1, -194, 0, 68), TextSize = 15, TextScaled = true, Click = function()
		act("store", Util.seasonPremium(S()) and "season_tiers5" or "season_plus")
	end })
	Ui.button(sHead, { Text = "CLAIM ALL", Color = "green", Size = UDim2.fromOffset(90, 52), Position = UDim2.new(1, -98, 0, 68), TextSize = 15, TextScaled = true, Click = function()
		act("season_claim_all")
	end })
	local seasonRows = rows(season.body, { Position = UDim2.fromOffset(0, 136), Size = UDim2.new(1, 0, 1, -136) })
	local function productPrice(id)
		local pr = Util.byId(Config.products, id)
		return pr and (pr.robux .. " R$") or ""
	end
	-- the header bar follows the live XP attribute; the rows only change on a sync
	local function drawSeasonHead()
		local d = S()
		local xp = player:GetAttribute("sxp") or (d.season and d.season.xp) or 0
		local tierXp = Config.SEASON.tierXp
		local max = #Config.SEASON.rewards
		local filled = math.floor(xp / tierXp)
		local now = ctx.now()
		local timeText
		if now < Config.SEASON.starts then
			timeText = "Starts in " .. Util.time(Config.SEASON.starts - now)
		elseif now < Config.SEASON.ends then
			local left = Config.SEASON.ends - now
			timeText = left > 86400 and ("Ends in " .. left // 86400 .. " days") or ("Ends in " .. Util.time(left))
		else
			timeText = "Season over. Claim what you earned!"
		end
		local dayLeft = math.max(0, Config.SEASON.dayCap - ((d.season and d.season.day == now // 86400 and d.season.dayXp) or 0))
		sInfo.Text = ("%s   Tier %d / %d\nEarn XP by training, selling, hatching and hitting bosses (%s left today), and from every Daily Quest."):format(timeText, math.min(filled, max), max, Util.fmt(dayLeft))
		if filled >= max then
			sFill.Size = UDim2.fromScale((xp % tierXp) / tierXp, 1)
			sBarText.Text = ("BONUS CHEST  %s / %s XP"):format(Util.fmt(xp % tierXp), Util.fmt(tierXp))
		else
			sFill.Size = UDim2.fromScale((xp % tierXp) / tierXp, 1)
			sBarText.Text = ("TIER %d  %s / %s XP"):format(filled + 1, Util.fmt(xp % tierXp), Util.fmt(tierXp))
		end
		local prem = Util.seasonPremium(d)
		sPremBtn.setText(prem and "PREMIUM ACTIVE" or ("UNLOCK PREMIUM  " .. productPrice("season_premium")))
		sPremBtn.setColor(prem and "blue" or "yellow")
		sPlusBtn.setText(prem and ("+5 TIERS " .. productPrice("season_tiers5")) or ("PASS +10 TIERS " .. productPrice("season_plus")))
	end
	player:GetAttributeChangedSignal("sxp"):Connect(function()
		if season.root.Visible then
			drawSeasonHead()
		end
	end)
	local openSeason = season.onOpen
	season.onOpen = function()
		openSeason()
		task.spawn(ctx.call, "season")
	end
	local function rewardArt(r)
		if r.pets then
			return Art.pet(Config.petById[r.pets[1]], 0.6, 0)
		elseif r.skin then
			local sp = Skins.SPEC[r.skin]
			return Art.image("skin", r.skin, Art.orb(sp.cloth, sp.glow))
		elseif r.eggBest then
			return Art.pic(ArtIds.egg_cosmic, Art.icon("paw"))
		end
		return Art.icon(r.gems and "gems" or r.souls and "souls" or r.spin and "star" or r.auto and "clock" or r.boost == "luck" and "star" or r.chiScale and "chi" or "coins")
	end
	function season.refresh()
		local d = S()
		drawSeasonHead()
		local tier, extra = Util.seasonTier(d)
		local prem = Util.seasonPremium(d)
		local list = {}
		local max = #Config.SEASON.rewards
		if tier >= max then
			local ready = extra - ((d.season and d.season.extra) or 0)
			local r = prem and Config.SEASON.extra.premium or Config.SEASON.extra.free
			table.insert(list, {
				art = Art.pic(Icons.chest("sanctum"), Art.icon("chest")), height = 78, color = C(170, 100, 240),
				title = "BONUS CHEST" .. (ready > 0 and ("  x" .. ready) or ""),
				sub = "Every " .. Util.fmt(Config.SEASON.tierXp) .. " XP past the last tier: " .. Util.rewardText(r) .. (prem and "" or "  (Premium gets more)"),
				button = { ready > 0 and "CLAIM" or "FILL THE BAR", ready > 0 and "green" or "grey", function()
					act("season_extra")
				end },
			})
		end
		for t, r in Config.SEASON.rewards do
			local free, premLeft = Util.seasonClaimable(d, t)
			local reached = t <= tier
			local freeDone = d.season and d.season.free and d.season.free[tostring(t)]
			local premDone = d.season and d.season.prem and d.season.prem[tostring(t)]
			local special = r.premium.pets or r.premium.skin or r.free.pets or r.free.skin
			local label, color
			if free or premLeft then
				label, color = "CLAIM", "green"
			elseif reached and not prem then
				label, color = "UNLOCK", "yellow"
			elseif reached then
				label, color = "CLAIMED", "grey"
			else
				label, color = "TIER " .. t, "grey"
			end
			table.insert(list, {
				art = rewardArt(special and (r.premium.pets or r.premium.skin) and r.premium or r.free), height = 86,
				color = special and C(255, 190, 70) or (reached and C(60, 200, 150) or C(96, 150, 232)),
				title = "TIER " .. t .. (special and "   EXCLUSIVE" or ""),
				sub = ("FREE: %s%s\nPREMIUM: %s%s"):format(Util.rewardText(r.free), freeDone and "  (claimed)" or "", Util.rewardText(r.premium), premDone and "  (claimed)" or (prem and "" or "  (locked)")),
				button = { label, color, function()
					if label == "CLAIM" then
						act("season_claim", t)
					elseif label == "UNLOCK" then
						act("store", "season_premium")
					end
				end },
			})
		end
		seasonRows.set(list)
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
					art = Art.pic(Icons.karma(id), Art.orb(path.col, id == "light" and Ui.WHITE or C(60, 20, 60))), height = 150, color = id == "light" and C(255, 206, 90) or C(120, 50, 110),
					title = path.name, sub = table.concat(names, "\n") .. "\nYou can only walk one path.",
					button = { "CHOOSE", "green", function()
						act("karma_path", id)
					end },
				})
			end
		else
			local path = Config.karma[d.path]
			table.insert(list, { art = Art.pic(Icons.karma(d.path), Art.icon("karma")), height = 70, color = d.path == "light" and C(255, 206, 90) or C(120, 50, 110), title = path.name, sub = ("Karma: %s     Souls: %s\nEarn Karma from duels, bosses and karma chests."):format(Util.fmt(d.karma), Util.fmt(d.souls)) })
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
				art = Art.image("pass", p.id, Art.icon("crown")), height = 70, color = C(255, 170, 60), title = p.name, sub = p.desc,
				button = { has and "OWNED" or (p.robux .. " R$"), has and "blue" or "green", function()
					if not has then
						act("store", p.id)
					end
				end },
			})
		end
		-- the Season Pass sits at the top of the products
		table.insert(list, {
			art = Art.image("product", "season_premium", Art.icon("crown")), height = 78, color = C(60, 200, 150),
			title = Config.SEASON.name, sub = Util.seasonPremium(d) and "Premium Pass active! Claim your rewards." or "30 tiers of rewards: free track for everyone, Premium track with exclusive pets and outfits.",
			button = { "OPEN", "purple", function()
				ctx.open("season")
			end },
		})
		for _, p in Config.products do
			if p.hidden then
				continue
			end
			local fallback = (p.pets or p.eggBest or p.egg) and Art.pic(ArtIds.egg_cosmic, Art.icon("paw")) or Art.icon(p.boost == "luck" and "star" or p.boosts and "clock" or p.gems and "gems" or p.chiScale and "chi" or p.coinScale and "coins" or "paw")
			table.insert(list, {
				art = Art.image("product", p.id, fallback), height = 70, title = p.name .. (p.limited and "   LIMITED" or ""),
				sub = p.desc or (p.pets and "Three exclusive launch pets." or p.gems and "Gems for clones, the Old Master and auras." or "Scales with your power."),
				button = { p.robux .. " R$", "green", function()
					act("store", p.id)
				end },
			})
		end
		table.insert(list, { art = Art.pic(Icons.image("premium_star"), Art.icon("star")), height = 66, color = C(150, 158, 188), title = "Roblox Premium perks", sub = "Premium members get the VIP perks free: x1.2 everything, +1 pet slot and +1 daily wheel spin." .. (Util.has(d, "premium") and "  Active!" or "") })
		storeRows.set(list)
	end

	-- ===================================================================== LEADERBOARDS
	local boards = window("boards", "TOP NINJAS", UDim2.fromOffset(620, 560), "pink")
	local boardI = 1
	local boardTitle = Ui.text(boards.body, { Position = UDim2.fromOffset(60, 0), Size = UDim2.new(1, -120, 0, 44), Text = "", TextSize = 26, TextColor3 = Ui.GOLD })
	local boardRows = rows(boards.body, { Position = UDim2.fromOffset(0, 52), Size = UDim2.new(1, 0, 1, -52) })
	local boardReq = 0
	local boardEmpty = Ui.text(boards.body, { Position = UDim2.fromOffset(20, 120), Size = UDim2.new(1, -40, 0, 70), Text = "No scores yet. Train hard and be the first name on this board!", TextSize = 22, TextWrapped = true, Visible = false })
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
						art = Art.pic(Icons.medal(i), Art.text("#" .. i, i == 1 and Ui.GOLD or i == 2 and C(230, 236, 250) or i == 3 and C(255, 170, 110) or Ui.WHITE)), height = 46,
						color = r.name == player.DisplayName and C(86, 190, 90) or nil, title = r.name, price = { r.text, b[1] == "coins" and "coins" or b[1] == "chi" and "chi" or b[1] == "might" and "might" or "crown" },
					})
				end
			end
			boardRows.set(list)
			boardEmpty.Visible = #list == 0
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
	local settings = window("settings", "MENU", UDim2.fromOffset(460, 500), "blue")
	local setRows = rows(settings.body, { Size = UDim2.new(1, 0, 1, -84) })
	-- music volume slider (mouse and touch). 50% by default, 100% = the loudest the music gets
	do
		local UIS = game:GetService("UserInputService")
		local VfxM = require(script.Parent.Vfx)
		local mus = new("Frame", { Position = UDim2.new(0, 0, 1, -78), Size = UDim2.new(1, 0, 0, 74), BackgroundTransparency = 1 }, settings.body)
		local label = Ui.text(mus, { Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -16, 0, 28), Text = "", TextSize = 18, Outline = 2 })
		local hit = new("TextButton", { Position = UDim2.fromOffset(12, 32), Size = UDim2.new(1, -24, 0, 40), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, mus)
		local bar = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.new(1, 0, 0, 12), BackgroundColor3 = C(24, 32, 60), BorderSizePixel = 0 }, hit)
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, bar)
		local fill = new("Frame", { Size = UDim2.fromScale(0.5, 1), BackgroundColor3 = C(255, 200, 70), BorderSizePixel = 0 }, bar)
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, fill)
		local knob = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = C(255, 255, 255), BorderSizePixel = 0 }, bar)
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, knob)
		local function show()
			local v = VfxM.musicVol
			fill.Size = UDim2.fromScale(v, 1)
			knob.Position = UDim2.new(v, 0, 0.5, 0)
			label.Text = ("Music volume: %d%%"):format(math.floor(v * 100 + 0.5))
		end
		local function setFrom(x)
			local w = math.max(1, bar.AbsoluteSize.X)
			VfxM.musicVol = math.clamp((x - bar.AbsolutePosition.X) / w, 0, 1)
			show()
		end
		local dragging = false
		hit.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				setFrom(input.Position.X)
			end
		end)
		UIS.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				setFrom(input.Position.X)
			end
		end)
		UIS.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end)
		show()
	end
	function settings.refresh()
		local Vfx = require(script.Parent.Vfx)
		local function toggle(title, sub, on, fn)
			return { height = 62, title = title, sub = sub, button = { on and "ON" or "OFF", on and "green" or "grey", function()
				fn()
				settings.refresh()
			end } }
		end
		local list = {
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
		}
		-- phones have no TOP button on the HUD, so the leaderboards open from here
		if ctx.hud and ctx.hud.compact then
			table.insert(list, 1, { height = 62, title = "Top Ninjas", sub = "Leaderboards for the whole game.", button = { "TOP", "pink", function()
				ctx.open("boards")
			end } })
		end
		setRows.set(list)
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
		local skip, skipAll = false, false
		dim.Activated:Connect(function()
			skip = true
		end)
		-- a double-tap of any key (or a double-tap on a phone) skips the whole reveal
		local skipConn = ctx.skipped.Event:Connect(function()
			skip, skipAll = true, true
		end)
		Ui.text(dim, { Position = UDim2.new(0, 0, 1, -40), Size = UDim2.new(1, 0, 0, 24), Text = "Double-tap any key to skip", TextSize = 16, TextColor3 = Ui.WHITE, TextTransparency = 0.35, ZIndex = 71 })
		local stage = new("Frame", { Size = UDim2.fromOffset(520, 520), Position = UDim2.fromScale(0.5, 0.48), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 61 }, dim)
		if egg then
			local e = new("Frame", { Size = UDim2.fromOffset(170, 220), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = egg.color, ZIndex = 62 }, stage)
			Ui.corner(e, UDim.new(0.5, 0))
			Ui.stroke(e, 5, Ui.INK)
			for i = 1, 4 do
				Ui.tween(e, 0.11, { Rotation = (i % 2 == 0 and -1 or 1) * (5 + i * 2.5) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				task.wait(0.12)
				if skip then
					break
				end
			end
			-- the reel: pets from this egg fly past and slow down onto the one you hatched
			if not skip then
				Ui.tween(e, 0.2, { Position = UDim2.fromScale(0.5, 0.16), Size = UDim2.fromOffset(84, 108), Rotation = 0 })
				local total = 0
				for _, w in egg.pool do
					total += w
				end
				local function pick()
					local r = math.random() * total
					for id, w in egg.pool do
						r -= w
						if r <= 0 then
							return id
						end
					end
					return petId
				end
				local N, WIN, STEP = 26, 22, 144
				local reel = new("Frame", { Size = UDim2.fromOffset(640, 156), Position = UDim2.fromScale(0.5, 0.52), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C(24, 28, 60), ClipsDescendants = true, ZIndex = 62 }, stage)
				Ui.corner(reel, 18)
				Ui.stroke(reel, 5, Ui.INK)
				local strip = new("Frame", { Size = UDim2.fromOffset(N * STEP, 132), Position = UDim2.fromOffset(660, 12), BackgroundTransparency = 1, ZIndex = 62 }, reel)
				local winCard
				for i = 1, N do
					local pd = Config.petById[i == WIN and petId or pick()]
					local pr = Config.rarity[pd.rarity]
					local card = new("Frame", { Size = UDim2.fromOffset(132, 132), Position = UDim2.fromOffset((i - 1) * STEP + 6, 0), BackgroundColor3 = pr.color:Lerp(C(20, 20, 40), 0.25), ZIndex = 63 }, strip)
					Ui.corner(card, 14)
					Ui.stroke(card, 3, Ui.INK)
					local inner = new("Frame", { Size = UDim2.fromOffset(108, 108), Position = UDim2.fromOffset(12, 4), BackgroundTransparency = 1, ZIndex = 64 }, card)
					Art.pet(pd)(inner)
					Ui.text(card, { Position = UDim2.new(0, 2, 1, -24), Size = UDim2.new(1, -4, 0, 20), Text = pr.name, TextSize = 14, TextColor3 = Ui.WHITE, Outline = 2, ZIndex = 65 })
					if i == WIN then
						winCard = card
					end
				end
				local pointer = new("Frame", { Size = UDim2.fromOffset(8, 176), Position = UDim2.fromScale(0.5, 0.52), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Ui.GOLD, ZIndex = 66 }, stage)
				Ui.corner(pointer, 4)
				Ui.stroke(pointer, 2, Ui.INK)
				-- big pulls crawl to a stop and only just make it onto the card
				local big = def.rarity >= 4
				local spinT = big and 5 or 3.4
				local endX = 320 - ((WIN - 1) * STEP + 6 + 66) + (big and 54 or math.random(-44, 44))
				local tw = game:GetService("TweenService"):Create(strip, TweenInfo.new(spinT, big and Enum.EasingStyle.Quint or Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(endX, 12) })
				tw:Play()
				local t0 = os.clock()
				while os.clock() - t0 < spinT + 0.05 and not skip do
					task.wait(0.03)
				end
				tw:Cancel()
				strip.Position = UDim2.fromOffset(endX, 12)
				if winCard then
					local sc = new("UIScale", {}, winCard)
					winCard.ZIndex = 67
					Ui.tween(sc, 0.18, { Scale = 1.14 }, Enum.EasingStyle.Back)
					Ui.stroke(winCard, 5, Ui.GOLD)
				end
				task.wait(skip and 0.1 or 0.55)
				reel:Destroy()
				pointer:Destroy()
			end
			local flash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.WHITE, ZIndex = 70 }, dim)
			Ui.tween(flash, 0.45, { BackgroundTransparency = 1 })
			task.delay(0.5, function()
				flash:Destroy()
			end)
			e:Destroy()
		end
		-- ===== the reveal gets louder with rarity: Rare and up get a coloured flash, spinning rays and a shake;
		-- Legendary gets a blackout and a build-up first
		local hype = (source == "evolve" or source == "clone") and 0 or def.rarity
		if hype >= 5 and not skip then
			Ui.tween(dim, 0.25, { BackgroundTransparency = 0.02 })
			local tease = Ui.text(stage, { Position = UDim2.fromScale(0, 0.38), Size = UDim2.new(1, 0, 0, 70), Text = "SOMETHING " .. rar.name:upper() .. "...", TextSize = 44, TextColor3 = rar.color, Outline = 4, ZIndex = 68 })
			local ts = new("UIScale", { Scale = 0.6 }, tease)
			for i = 1, 3 do
				Ui.tween(ts, 0.16, { Scale = 1 + i * 0.12 }, Enum.EasingStyle.Back)
				task.wait(0.2)
				Ui.tween(ts, 0.14, { Scale = 0.8 + i * 0.1 })
				task.wait(0.18)
			end
			tease:Destroy()
			for i = 1, 2 do
				local f2 = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.WHITE, ZIndex = 70 }, dim)
				Ui.tween(f2, 0.22, { BackgroundTransparency = 1 })
				task.delay(0.3, function()
					f2:Destroy()
				end)
				task.wait(0.14)
			end
		end
		if hype >= 3 then
			local fl = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rar.color, BackgroundTransparency = 0.05, ZIndex = 69 }, dim)
			Ui.tween(fl, hype >= 5 and 1 or 0.55, { BackgroundTransparency = 1 })
			task.delay(1.1, function()
				fl:Destroy()
			end)
			local rays = new("Frame", { Size = UDim2.fromOffset(10, 10), Position = UDim2.fromScale(0.5, 0.46), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 60 }, stage)
			local nRays = hype >= 6 and 13 or hype >= 5 and 9 or hype >= 4 and 7 or 5
			for i = 1, nRays do
				local ray = new("Frame", { Size = UDim2.fromOffset(hype >= 5 and 70 or 46, 1500), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = i / nRays * 180, BackgroundColor3 = i % 2 == 0 and rar.color or Ui.WHITE, BorderSizePixel = 0, ZIndex = 60 }, rays)
				new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(1, 1) }) }, ray)
			end
			local rsc = new("UIScale", { Scale = 0.1 }, rays)
			Ui.tween(rsc, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
			task.spawn(function()
				local t = os.clock()
				while rays.Parent do
					local now = os.clock()
					rays.Rotation += (now - t) * (hype >= 5 and 70 or 40)
					t = now
					task.wait()
				end
			end)
			-- shake
			task.spawn(function()
				local home = stage.Position
				local amp = hype >= 5 and 22 or hype >= 4 and 14 or 8
				for i = 1, hype >= 5 and 22 or 12 do
					if not stage.Parent then
						return
					end
					local k = 1 - i / 24
					stage.Position = home + UDim2.fromOffset(math.random(-amp, amp) * k, math.random(-amp, amp) * k)
					task.wait(0.03)
				end
				if stage.Parent then
					stage.Position = home
				end
			end)
			if hype >= 4 then
				local shout = Ui.text(stage, { Position = UDim2.new(0, -200, 0, -70), Size = UDim2.new(1, 400, 0, 70), Text = rar.name:upper() .. (hype >= 5 and "!!!" or "!"), TextSize = hype >= 5 and 64 or 52, TextColor3 = rar.color, Outline = 5, ZIndex = 68 })
				local ss = new("UIScale", { Scale = 3 }, shout)
				Ui.tween(ss, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
			end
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
		Ui.text(stage, { Position = UDim2.new(0, 0, 1, -54), Size = UDim2.new(1, 0, 0, 34), Text = rar.name:upper() .. "   +" .. Util.fmt(Util.petBase(def, S()) * Config.EVOS[evo or 0].mult * 100) .. "% power", TextSize = 26, TextColor3 = rar.color, Outline = 3, ZIndex = 63 })
		local t0 = os.clock()
		skip = false
		while os.clock() - t0 < (skipAll and 0.9 or 2.4 + (hype >= 5 and 2 or hype >= 4 and 1 or 0)) and not skip do
			task.wait(0.05)
		end
		skipConn:Disconnect()
		Ui.tween(dim, 0.15, { BackgroundTransparency = 1 })
		stage:Destroy()
		task.wait(0.15)
		dim:Destroy()
		hatchBusy = false
		if pets.root.Visible then
			pets.refresh()
		end
	end

	-- builds the big catalogs while their windows are still closed, one per frame-gap, so the first open is
	-- instant. Later opens only touch the cells that changed.
	function P.warm()
		for _, cat in { petCat, beltCat, bladeCat, kungfuCat, shopAuraCat, clothesCat, styleCat, auraCat, skinCat } do
			if cat then
				pcall(cat.refresh)
				task.wait(0.2)
			end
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
		if name == "home" then
			act("travel", 1)
			return
		end
		local tp = ({ arena_low = 0, arena_high = 2, arena_back = 1 })[name]
		if tp then
			act("arena_tp", tp)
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
