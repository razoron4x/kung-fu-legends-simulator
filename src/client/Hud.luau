-- HUD: currency cards, rank banner with mastery bar, left/right menu buttons, mode switch + strike button,
-- combo meter with Dual Flow badge, toasts, island banner.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local Ui = require(script.Parent.Ui)

local Hud = {}
local C = Color3.fromRGB

function Hud.build(gui, ctx)
	local h = { buttons = {} }
	local root = Ui.new("Frame", { Name = "Hud", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
	h.root = root

	-- ===== currency cards (top left)
	local function currency(name, y, color, icon)
		local pill = Ui.pill(root, { Name = name, Size = UDim2.fromOffset(250, 54), Position = UDim2.fromOffset(18, y), BackgroundColor3 = Ui.WHITE })
		Ui.fill(pill, "night", true)
		local orb = Ui.pill(pill, { Size = UDim2.fromOffset(52, 52), Position = UDim2.fromOffset(-8, -2) })
		Ui.fill(orb, color, true)
		Ui.text(orb, { Size = UDim2.fromScale(1, 1), Text = icon, TextSize = 26 })
		local val = Ui.text(pill, { Name = "Value", Size = UDim2.new(1, -66, 0.6, 0), Position = UDim2.fromOffset(52, 3), Text = "0", TextSize = 28, TextXAlignment = Enum.TextXAlignment.Left })
		local sub = Ui.text(pill, { Name = "Sub", Size = UDim2.new(1, -66, 0.3, 0), Position = UDim2.new(0, 54, 0.66, 0), Text = name, TextSize = 12, Font = Ui.BODY, TextColor3 = C(190, 180, 230), Outline = 1, TextXAlignment = Enum.TextXAlignment.Left })
		return { pill = pill, val = val, sub = sub, last = 0 }
	end
	h.coins = currency("COINS", 18, "gold", "$")
	h.chi = currency("CHI", 82, "azure", "~")
	local function bindNumber(c, attr, fmt)
		local function upd()
			local v = ctx.player:GetAttribute(attr) or 0
			c.val.Text = Util.fmt(v)
			if v > c.last then
				Ui.tween(c.pill, 0.08, { Size = UDim2.fromOffset(258, 56) })
				task.delay(0.08, function()
					Ui.tween(c.pill, 0.18, { Size = UDim2.fromOffset(250, 54) })
				end)
			end
			c.last = v
		end
		ctx.player:GetAttributeChangedSignal(attr):Connect(upd)
		upd()
	end
	bindNumber(h.coins, "coins")
	bindNumber(h.chi, "chi")

	-- ===== rank banner (top centre)
	local banner = Ui.pill(root, { Name = "Rank", Size = UDim2.fromOffset(470, 62), Position = UDim2.new(0.5, 0, 0, 16), AnchorPoint = Vector2.new(0.5, 0) })
	Ui.fill(banner, "night", true)
	h.rankName = Ui.text(banner, { Size = UDim2.new(1, -150, 0, 26), Position = UDim2.fromOffset(18, 4), Text = "Initiate", TextSize = 24, TextColor3 = Ui.GOLD, TextXAlignment = Enum.TextXAlignment.Left })
	local barBack = Ui.new("Frame", { Size = UDim2.new(1, -170, 0, 16), Position = UDim2.fromOffset(18, 36), BackgroundColor3 = C(14, 8, 26) }, banner)
	Ui.corner(barBack, UDim.new(0.5, 0))
	Ui.stroke(barBack, 2, Ui.INK)
	h.bar = Ui.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.WHITE }, barBack)
	Ui.corner(h.bar, UDim.new(0.5, 0))
	Ui.fill(h.bar, "jade", false)
	h.barText = Ui.text(barBack, { Size = UDim2.fromScale(1, 1), Text = "0 / 60 Mastery", TextSize = 12, Font = Ui.BODY, Outline = 1.5 })
	h.rankBtn = Ui.button(banner, { Text = "RANK", Color = "violet", Size = UDim2.fromOffset(120, 44), Position = UDim2.new(1, -130, 0.5, -22), TextSize = 20, Click = function()
		ctx.panels.rank.toggle()
	end })

	local function refreshRank()
		local rank = ctx.player:GetAttribute("rank") or 1
		local m = ctx.player:GetAttribute("mastery") or 0
		local nxt = Config.ranks[rank + 1]
		h.rankName.Text = Config.ranks[rank].name .. (((ctx.player:GetAttribute("rebirths") or 0) > 0) and ("  R" .. ctx.player:GetAttribute("rebirths")) or "")
		if nxt then
			local lo = Config.ranks[rank].need
			local frac = math.clamp((m - lo) / (nxt.need - lo), 0, 1)
			h.bar.Size = UDim2.fromScale(frac, 1)
			h.barText.Text = ("%s / %s Mastery"):format(Util.fmt(m), Util.fmt(nxt.need))
			local ready = m >= nxt.need and (ctx.player:GetAttribute("chi") or 0) >= nxt.chi
			h.ready = ready
			h.rankBtn.setColor(ready and "jade" or "violet")
			h.rankBtn.setText(ready and "RANK UP!" or "RANK")
		else
			h.bar.Size = UDim2.fromScale(1, 1)
			h.barText.Text = "MAX RANK - Rebirth available"
			h.rankBtn.setText("REBIRTH")
		end
	end
	for _, a in { "rank", "mastery", "chi", "rebirths" } do
		ctx.player:GetAttributeChangedSignal(a):Connect(refreshRank)
	end
	refreshRank()
	-- pulse the rank button when ready
	RunService.RenderStepped:Connect(function()
		if h.ready then
			local s = 1 + math.sin(os.clock() * 7) * 0.06
			h.rankBtn.Size = UDim2.fromOffset(120 * s, 44 * s)
		end
	end)

	-- ===== menu buttons
	local function menu(side, index, text, color, onClick)
		local xs = side == "L" and 0 or 1
		local b = Ui.button(root, {
			Text = text, Color = color, Size = UDim2.fromOffset(104, 46), AnchorPoint = Vector2.new(xs, 0),
			Position = UDim2.new(xs, side == "L" and 18 or -18, 0.5, -170 + (index - 1) * 54), TextSize = 17, Click = onClick,
		})
		h.buttons[text] = b
		return b
	end
	menu("L", 1, "BLADES", "red", function() ctx.panels.blades.toggle() end)
	menu("L", 2, "STYLES", "gold", function() ctx.panels.styles.toggle() end)
	menu("L", 3, "AURAS", "violet", function() ctx.panels.auras.toggle() end)
	menu("L", 4, "PETS", "jade", function() ctx.panels.pets.toggle() end)
	menu("L", 5, "ISLANDS", "azure", function() ctx.panels.islands.toggle() end)
	menu("L", 6, "REWARDS", "gold", function() ctx.panels.rewards.toggle() end)
	menu("R", 1, "TRADE", "jade", function() ctx.panels.trade.toggle() end)
	menu("R", 2, "REBIRTH", "red", function() ctx.panels.rank.toggle() end)
	menu("R", 3, "SETTINGS", "slate", function() ctx.panels.settings.toggle() end)

	-- ===== bottom: mode switch, strike button, combo meter
	local bottom = Ui.new("Frame", { Name = "Bottom", Size = UDim2.fromOffset(520, 180), Position = UDim2.new(0.5, 0, 1, -12), AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1 }, root)
	h.bottom = bottom
	local combo = Ui.pill(bottom, { Size = UDim2.fromOffset(330, 34), Position = UDim2.new(0.5, 0, 0, 0), AnchorPoint = Vector2.new(0.5, 0) })
	Ui.fill(combo, "night", false)
	h.comboFill = Ui.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.WHITE }, combo)
	Ui.corner(h.comboFill, UDim.new(0.5, 0))
	Ui.fill(h.comboFill, "gold", false)
	h.comboText = Ui.text(combo, { Size = UDim2.fromScale(1, 1), Text = "COMBO", TextSize = 16, ZIndex = 3 })
	h.flow = Ui.text(bottom, { Size = UDim2.fromOffset(300, 28), Position = UDim2.new(0.5, 0, 0, 38), AnchorPoint = Vector2.new(0.5, 0), Text = "", TextSize = 20, TextColor3 = C(255, 130, 60) })
	h.moveText = Ui.text(bottom, { Size = UDim2.fromOffset(300, 22), Position = UDim2.new(0.5, 0, 0, 64), AnchorPoint = Vector2.new(0.5, 0), Text = "", TextSize = 16, Font = Ui.BODY, TextColor3 = C(220, 210, 255) })

	h.modeBlade = Ui.button(bottom, { Text = "BLADE  [1]", Color = "red", Size = UDim2.fromOffset(150, 52), Position = UDim2.new(0.5, -190, 1, -62), TextSize = 20, Click = function() ctx.setMode("blade") end })
	h.modeFist = Ui.button(bottom, { Text = "KUNG FU  [2]", Color = "azure", Size = UDim2.fromOffset(150, 52), Position = UDim2.new(0.5, 40, 1, -62), TextSize = 20, Click = function() ctx.setMode("fist") end })
	h.strike = Ui.button(bottom, { Text = "STRIKE", Color = "gold", Size = UDim2.fromOffset(112, 112), Position = UDim2.new(0.5, -56, 1, -128), Radius = 56, TextSize = 24, Name = "StrikeButton" })
	h.auto = Ui.button(bottom, { Text = "AUTO", Color = "slate", Size = UDim2.fromOffset(80, 36), Position = UDim2.new(0.5, 124, 1, -118), TextSize = 16, Click = function() ctx.toggleAuto() end })
	h.rate = Ui.text(bottom, { Size = UDim2.fromOffset(240, 20), Position = UDim2.new(0.5, 0, 1, 2), AnchorPoint = Vector2.new(0.5, 1), Text = "", TextSize = 14, Font = Ui.BODY, TextColor3 = C(255, 240, 200) })

	function h.setMode(mode)
		h.modeBlade.setColor(mode == "blade" and "red" or "slate")
		h.modeFist.setColor(mode == "fist" and "azure" or "slate")
		h.strike.setColor(mode == "blade" and "red" or "azure")
		h.strike.setText(mode == "blade" and "SLASH" or "STRIKE")
	end
	function h.setAuto(on)
		h.auto.setColor(on and "jade" or "slate")
	end

	function h.updateCombo(count, frac, flow, gain, kind, ringMult, moveName)
		h.comboFill.Size = UDim2.fromScale(frac, 1)
		h.comboText.Text = ("COMBO x%d   (+%d%%)"):format(count, math.floor(frac * 100))
		h.flow.Text = flow and "DUAL FLOW  x1.5" or ""
		h.moveText.Text = moveName or ""
		h.rate.Text = ("+%s %s%s"):format(Util.fmt(gain), kind == "blade" and "Coins" or "Chi", ringMult > 1 and ("   (ring x" .. ringMult .. ")") or "")
		h.lastCombo = os.clock()
		if frac >= 1 then
			h.comboFill.Fill.Color = ColorSequence.new(C(255, 255, 255), C(255, 120, 60))
		else
			Ui.fill(h.comboFill, "gold", false)
		end
	end
	RunService.Heartbeat:Connect(function()
		if h.lastCombo and os.clock() - h.lastCombo > 1.3 then
			h.lastCombo = nil
			h.comboFill.Size = UDim2.fromScale(0, 1)
			h.comboText.Text = "COMBO"
			h.flow.Text = ""
			h.rate.Text = ""
			h.moveText.Text = ""
		end
	end)

	-- ===== toasts
	local toastHolder = Ui.new("Frame", { Size = UDim2.fromOffset(420, 300), Position = UDim2.new(0.5, 0, 0, 92), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1 }, root)
	Ui.new("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, toastHolder)
	local order = 0
	function h.toast(text, kind)
		order += 1
		local col = kind == "good" and "jade" or kind == "bad" and "red" or kind == "event" and "violet" or "night"
		local t = Ui.pill(toastHolder, { Size = UDim2.fromOffset(400, 40), LayoutOrder = order, BackgroundTransparency = 0 })
		Ui.fill(t, col, true)
		local l = Ui.text(t, { Size = UDim2.new(1, -20, 1, 0), Position = UDim2.fromOffset(10, 0), Text = text, TextSize = 15, Font = Ui.BODY, TextWrapped = true })
		t.Position = UDim2.fromOffset(0, -20)
		local scale = Ui.new("UIScale", { Scale = 0.6 }, t)
		Ui.tween(scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		task.delay(4.2, function()
			Ui.tween(scale, 0.25, { Scale = 0.01 })
			task.delay(0.26, function()
				t:Destroy()
			end)
		end)
	end

	-- ===== island banner
	local ib = Ui.new("Frame", { Size = UDim2.fromOffset(620, 110), Position = UDim2.new(0.5, 0, 0.22, 0), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Visible = false }, root)
	h.ibName = Ui.text(ib, { Size = UDim2.new(1, 0, 0.6, 0), Text = "", TextSize = 56, Outline = 4 })
	h.ibSub = Ui.text(ib, { Size = UDim2.new(1, 0, 0.3, 0), Position = UDim2.fromScale(0, 0.62), Text = "", TextSize = 20, Font = Ui.BODY, TextColor3 = Ui.GOLD })
	function h.islandBanner(def)
		h.ibName.Text = def.name
		h.ibSub.Text = def.blurb .. "   Training ring x" .. def.mult
		h.ibName.TextColor3 = def.accent
		ib.Visible = true
		h.ibName.TextTransparency, h.ibSub.TextTransparency = 1, 1
		Ui.tween(h.ibName, 0.4, { TextTransparency = 0 })
		Ui.tween(h.ibSub, 0.4, { TextTransparency = 0 })
		task.delay(3, function()
			Ui.tween(h.ibName, 0.6, { TextTransparency = 1 })
			Ui.tween(h.ibSub, 0.6, { TextTransparency = 1 })
			task.delay(0.7, function()
				ib.Visible = false
			end)
		end)
	end

	-- UIScale so the whole HUD fits any screen
	local sc = Ui.new("UIScale", {}, gui)
	local function resize()
		local v = gui.Parent.AbsoluteSize
		sc.Scale = math.clamp(math.min(v.X / 1500, v.Y / 820), 0.55, 1.35)
		gui.Size = UDim2.fromScale(1 / sc.Scale, 1 / sc.Scale)
	end
	gui.Parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	resize()
	h.scale = sc
	return h
end

return Hud
