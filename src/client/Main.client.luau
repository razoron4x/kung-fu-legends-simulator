local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local R = require(Shared.Remotes)

local Ui = require(script.Parent.Ui)
local Hud = require(script.Parent.Hud)
local Panels = require(script.Parent.Panels)
local Gear = require(script.Parent.Gear)
local Pets = require(script.Parent.Pets)
local Vfx = require(script.Parent.Vfx)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local ctx = { player = player, R = R, auto = false, shakeOn = true, clipMode = false }
ctx.state = {
	swords = { bokken = true }, styles = { wanderer = true }, auras = {}, pets = {}, equipped = {}, sword = "bokken", style = "wanderer",
	rank = 1, rebirths = 0, lastFreeEgg = 0, streak = 0, lastDaily = 0, codes = {}, coins = 0, chi = 0, mastery = 0,
}
local syncHandlers = {}
function ctx.onSync(fn)
	table.insert(syncHandlers, fn)
end
function ctx.call(action, arg)
	local ok, a, b = pcall(function()
		return R.Do:InvokeServer(action, arg)
	end)
	if not ok then
		return false, "Server busy, try again"
	end
	return a, b
end

-- ===== gui shell
local screen = Instance.new("ScreenGui")
screen.Name = "ChiUI"
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = true
screen.DisplayOrder = 5
screen.Parent = playerGui
local app = Instance.new("Frame")
app.Name = "App"
app.Size = UDim2.fromScale(1, 1)
app.BackgroundTransparency = 1
app.Parent = screen
-- keep the default backpack/health/chat-less look clean
pcall(function()
	game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
end)

ctx.hud = Hud.build(app, ctx)
local hud = ctx.hud
ctx.panels = Panels.build(app, ctx)

-- ===== mode, auto, clip mode
local mode = "blade"
local holding = false
local lastStrike = 0
local moveI = 0
function ctx.setMode(m)
	mode = m
	hud.setMode(m)
end
ctx.setMode("blade")
function ctx.toggleAuto()
	if (player:GetAttribute("rank") or 1) < 3 and not ctx.auto then
		hud.toast("Auto-train unlocks at Disciple rank", "bad")
		return
	end
	ctx.auto = not ctx.auto
	hud.setAuto(ctx.auto)
end
function ctx.setClipMode(on)
	ctx.clipMode = on
	hud.root.Visible = not on
	if on then
		hud.toast("Clip mode on (toggle in Settings or type /clip)", "info")
	end
end
local function anyWindowOpen()
	for _, p in ctx.panels do
		if typeof(p) == "table" and p.root and p.root.Visible then
			return true
		end
	end
	return false
end

local function strikeOnce(force)
	local now = os.clock()
	if now - lastStrike < 0.15 then
		return
	end
	lastStrike = now
	local char = player.Character
	if not char or not char:FindFirstChild("HumanoidRootPart") then
		return
	end
	R.Train:FireServer(mode)
	moveI = moveI % 3 + 1
	local anim, name
	if mode == "fist" then
		local style = Util.byId(Config.styles, player:GetAttribute("style") or "wanderer")
		local mv = style.moves[moveI]
		name, anim = mv[1], mv[2]
	else
		anim = ({ "slashR", "slashL", "overhead" })[moveI]
		name = ({ "Rising Cut", "Crosswind", "Heaven Splitter" })[moveI]
	end
	Vfx.strike(player, mode, anim, name, ctx.lastCombo or 0, false)
end
ctx.strikeOnce = strikeOnce

UserInputService.InputBegan:Connect(function(input, processed)
	if input.UserInputType == Enum.UserInputType.MouseButton1 and not processed and not anyWindowOpen() then
		holding = true
	elseif not processed and input.UserInputType == Enum.UserInputType.Keyboard then
		if input.KeyCode == Enum.KeyCode.One then
			ctx.setMode("blade")
		elseif input.KeyCode == Enum.KeyCode.Two then
			ctx.setMode("fist")
		elseif input.KeyCode == Enum.KeyCode.Q then
			ctx.setMode(mode == "blade" and "fist" or "blade")
		elseif input.KeyCode == Enum.KeyCode.F then
			holding = true
		end
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.F then
		holding = false
	end
end)
hud.strike.MouseButton1Down:Connect(function()
	holding = true
end)
hud.strike.MouseButton1Up:Connect(function()
	holding = false
end)
hud.strike.MouseLeave:Connect(function()
	holding = false
end)

RunService.RenderStepped:Connect(function()
	if (holding or ctx.auto) and not ctx.demoBusy then
		if os.clock() - lastStrike >= (holding and 0.17 or 0.22) then
			strikeOnce()
		end
	end
end)

-- ===== remotes
R.Sync.OnClientEvent:Connect(function(data)
	ctx.state = data
	for _, fn in syncHandlers do
		fn(data)
	end
	for _, p in { "blades", "styles", "auras", "pets" } do
		local w = ctx.panels[p]
		if w.root.Visible and w.refresh then
			w.refresh()
		end
	end
	if ctx.panels.rewards.root.Visible then
		ctx.panels.rewards.refresh()
	end
	if ctx.panels.islands.root.Visible then
		ctx.panels.islands.refresh()
	end
end)
R.Notify.OnClientEvent:Connect(function(text, kind)
	hud.toast(text, kind)
end)
R.Combo.OnClientEvent:Connect(function(count, frac, flow, gain, kind, ringMult, moveName)
	ctx.lastCombo = count
	hud.updateCombo(count, frac, flow, gain, kind, ringMult, moveName)
	Vfx.gain(kind, gain, ringMult)
end)
R.Hatch.OnClientEvent:Connect(function(petId, uid, eggId)
	task.spawn(ctx.panels.hatch, petId, uid, eggId)
end)
R.Fx.OnClientEvent:Connect(function(kind, a, b, c, d, e)
	if kind == "strike" then
		if a ~= player then
			Vfx.strike(a, b, c, d, e, false)
		end
	elseif kind == "rankup" then
		Vfx.rankUp(a, b, c)
		if a == player then
			hud.toast("RANK UP: " .. b, "good")
		end
	elseif kind == "rebirth" then
		Vfx.rankUp(a, "Rebirth " .. b, 12)
	elseif kind == "arrive" then
		hud.islandBanner(Config.islands[a])
		Vfx.sound("rbxasset://sounds/unsheath.wav", 0.4, 0.8)
	elseif kind == "orb" then
		Vfx.revealBurst(a, c)
		Vfx.floatText(player.Character and player.Character:FindFirstChild("HumanoidRootPart") or workspace.Terrain, "+" .. Util.fmt(b) .. " Chi", Color3.fromRGB(120, 240, 255), 28)
	elseif kind == "bossSlam" then
		Vfx.bossSlam(b, Config.elements[Config.islands[a].element])
	elseif kind == "bossSpawn" then
		Vfx.bossSlam(b, Config.elements[Config.islands[a].element])
	elseif kind == "bossDeath" then
		Vfx.revealBurst(b + Vector3.new(0, 14, 0), Color3.fromRGB(255, 220, 120))
		Vfx.shake(1.5, 0.6)
	elseif kind == "tradeDone" then
		Vfx.sound("rbxasset://sounds/unsheath.wav", 0.4, 1.3)
	end
end)

-- ===== chat commands handled locally (/clip)
player.Chatted:Connect(function(msg)
	if string.lower(msg) == "/clip" then
		ctx.setClipMode(not ctx.clipMode)
	end
end)

-- ===== start gear + pets
Gear.start()
Pets.start()

-- ===== camera helpers for /demo clips
local camera = workspace.CurrentCamera
local function cinematic(fn)
	if ctx.demoBusy then
		return
	end
	ctx.demoBusy = true
	local prevClip = ctx.clipMode
	camera.CameraType = Enum.CameraType.Scriptable
	local ok, err = pcall(fn)
	if not ok then
		warn("demo error", err)
	end
	camera.CameraType = Enum.CameraType.Custom
	ctx.demoBusy = false
end

local function hrp()
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
end

-- orbit the player for `secs`, easing radius/height/angle
local function orbit(secs, r0, r1, h0, h1, a0, a1, focus)
	local t0 = os.clock()
	while true do
		local u = (os.clock() - t0) / secs
		if u >= 1 then
			break
		end
		local s = u * u * (3 - 2 * u)
		local root = hrp()
		if not root then
			break
		end
		local ang = a0 + (a1 - a0) * s
		local r = r0 + (r1 - r0) * s
		local h = h0 + (h1 - h0) * s
		local center = root.Position + (focus or Vector3.new(0, 1.5, 0))
		camera.CFrame = CFrame.lookAt(center + Vector3.new(math.sin(ang) * r, h, math.cos(ang) * r), center)
		RunService.RenderStepped:Wait()
	end
end

local function autoStrikeFor(secs, m1, m2)
	task.spawn(function()
		local t0 = os.clock()
		local flip = false
		while os.clock() - t0 < secs do
			if m2 then
				flip = not flip
			end
			ctx.setMode(flip and m2 or m1)
			ctx.demoBusy = false
			strikeOnce()
			ctx.demoBusy = true
			task.wait(0.19)
		end
	end)
end

local OPEN = { blades = "blades", styles = "styles", auras = "auras", pets = "pets", islands = "islands", rank = "rank", rewards = "rewards", settings = "settings", trade = "trade" }

R.Demo.OnClientEvent:Connect(function(what, args)
	task.spawn(function()
		args = args or {}
		task.wait(0.4)
		if what == "sword" then
			cinematic(function()
				ctx.setClipMode(true)
				ctx.setMode("blade")
				autoStrikeFor(9, "blade")
				orbit(3, 11, 9, 3, 2, 0.2, 1.4)
				orbit(3, 7, 5, 1.5, 1, 1.4, 2.8, Vector3.new(0, 1, 0))
				orbit(3, 4.5, 4, 2, 1.4, 2.8, 3.6)
				ctx.setClipMode(false)
			end)
		elseif what == "fist" then
			cinematic(function()
				ctx.setClipMode(true)
				ctx.setMode("fist")
				autoStrikeFor(9, "fist")
				orbit(3, 12, 9, 3, 2, 3.6, 4.8)
				orbit(3, 8, 6, 1.2, 1.4, 4.8, 6.0)
				orbit(3, 6, 5, 2.5, 1.5, 6.0, 7.4)
				ctx.setClipMode(false)
			end)
		elseif what == "aura" then
			cinematic(function()
				ctx.setClipMode(true)
				task.spawn(function()
					Vfx.play(player.Character, require(script.Parent.Anims).triumph)
				end)
				orbit(3.5, 16, 10, 5, 2.5, 0, 1.6)
				orbit(3.5, 10, 6, 2.5, 1.2, 1.6, 3.4)
				orbit(3, 6, 12, 1.2, 3.5, 3.4, 5.0)
				ctx.setClipMode(false)
			end)
		elseif what == "pet" or what == "pets" then
			cinematic(function()
				ctx.setClipMode(true)
				for i = 1, 6 do
					task.delay(i * 1.4, function()
						Pets.hop(player)
					end)
				end
				orbit(5, 13, 8, 4, 2.5, 3.14, 5.0, Vector3.new(0, 0, 3))
				orbit(5, 8, 11, 2.5, 5, 5.0, 7.0, Vector3.new(0, 0, 3))
				ctx.setClipMode(false)
			end)
		elseif what == "island" or what == "orbs" or what == "boss" then
			cinematic(function()
				ctx.setClipMode(true)
				local root = hrp()
				if root then
					local c = root.Position
					local t0 = os.clock()
					while os.clock() - t0 < 9 do
						local u = (os.clock() - t0) / 9
						local ang = 0.5 + u * 1.6
						local r = 260 - u * 150
						camera.CFrame = CFrame.lookAt(c + Vector3.new(math.sin(ang) * r, 90 - u * 70, math.cos(ang) * r), c + Vector3.new(0, 5, 0))
						RunService.RenderStepped:Wait()
					end
				end
				ctx.setClipMode(false)
			end)
		elseif what == "rank" then
			cinematic(function()
				ctx.setClipMode(true)
				orbit(5, 18, 7, 3, 1.5, 0, 2.6)
				ctx.setClipMode(false)
			end)
		elseif what == "combo" then
			ctx.demoBusy = true
			autoStrikeFor(10, "blade", "fist")
			task.wait(10.5)
			ctx.demoBusy = false
		elseif what == "hatch" then
			-- server fired the Hatch remote already
		elseif what == "trade" then
			ctx.panels.trade.demoSession({
				type = "session", partner = "Hana",
				mine = { items = { { kind = "pet", id = 1, petId = "kirin" }, { kind = "sword", id = "emberfang" } }, coins = 25000, locked = true, confirmed = false, value = 400000 },
				theirs = { items = { { kind = "pet", id = 2, petId = "phoenix" } }, coins = 0, locked = true, confirmed = false, value = 540000 },
			})
			task.wait(6)
			ctx.panels.trade.close()
		elseif what == "ui" then
			local p = ctx.panels[OPEN[string.lower(tostring(args[1] or "pets"))] or "pets"]
			p.open()
			task.wait(5)
			p.close()
		elseif what == "clip" then
			ctx.setClipMode(not ctx.clipMode)
		elseif what == "intro" then
			hud.islandBanner(Config.islands[1])
		end
	end)
end)

hud.toast("Click or hold to train. Q swaps Blade / Kung Fu. Alternate for Dual Flow!", "info")
