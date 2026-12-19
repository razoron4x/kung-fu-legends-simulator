local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")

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
local Anims = require(script.Parent.Anims)
local Preload = require(script.Parent.Preload)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local C = Color3.fromRGB

local ctx = { player = player, R = R, auto = false, clipMode = false }
-- start fetching the art right away so pictures are ready before the first window opens
Preload.start()
-- double-tap of any key (or a double-tap on a touch screen) skips whatever cutscene is playing
ctx.skipped = Instance.new("BindableEvent")
do
	local lastTap = 0
	UserInputService.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.Keyboard or t == Enum.UserInputType.Touch or t == Enum.UserInputType.Gamepad1 then
			local now = os.clock()
			if now - lastTap < 0.35 then
				lastTap = 0
				ctx.cineSkip = true
				ctx.skipped:Fire()
			else
				lastTap = now
			end
		end
	end)
end
-- same shape as the server's save data; replaced by the first Sync
ctx.state = {
	might = 0, coins = 0, chi = 0, gems = 0, souls = 0, karma = 0, path = "", rank = 1, island = 1, found = { ["1"] = true },
	sword = "bokken", belt = "white", style = "wanderer", star = 0, swords = { bokken = true }, belts = { white = true }, styles = { wanderer = true }, auras = {},
	skills = { jump = 1, speed = 1 }, kskills = {}, elements = {}, styleXp = {}, skins = {}, pets = {}, equipped = {}, boosts = {}, auto = 0, chests = {}, streak = 0,
	spinDay = 0, spinsUsed = 0, extraSpins = 0, codes = {}, tut = 1, flags = {}, stats = {},
}
local clockOffset = 0
function ctx.now()
	return os.time() + clockOffset
end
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
screen.Name = "GameUI"
screen.ResetOnSpawn = false
-- phones: keep the game UI below Roblox's own top bar (menu/chat buttons)
screen.IgnoreGuiInset = not game:GetService("UserInputService").TouchEnabled
screen.DisplayOrder = 5
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screen.Parent = playerGui
local app = Instance.new("Frame")
app.Name = "App"
app.Size = UDim2.fromScale(1, 1)
app.BackgroundTransparency = 1
app.Parent = screen
pcall(function()
	game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)

ctx.hud = Hud.build(app, ctx)
local hud = ctx.hud
ctx.panels = Panels.build(app, ctx)
local panels = ctx.panels

-- phones: smaller, nearer world billboards so signs and boss bars stop piling up over the HUD
do
	local UIS = game:GetService("UserInputService")
	if UIS.TouchEnabled and not UIS.KeyboardEnabled then
		local function tune(d)
			if not d:IsA("BillboardGui") or d:GetAttribute("mobileTuned") then
				return
			end
			local s = d.Size
			local studSized = s.X.Scale > 0
			local bigPixels = s.X.Offset >= 250
			if not (studSized or bigPixels) then
				return -- small floating numbers stay as they are
			end
			d:SetAttribute("mobileTuned", true)
			d.MaxDistance = math.min(d.MaxDistance, bigPixels and 220 or 110)
			d.Size = UDim2.new(s.X.Scale * 0.6, s.X.Offset * 0.6, s.Y.Scale * 0.6, s.Y.Offset * 0.6)
		end
		for _, d in workspace:GetDescendants() do
			tune(d)
		end
		workspace.DescendantAdded:Connect(tune)
	end
end

local function hrp()
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
end

-- ===== mode, auto-train, clip mode
local mode = "blade"
local holding = false
local lastStrike = 0
local moveI = 0
-- m is "blade", "fist" or "none" (hands empty). toggle = true puts the item away if it is already out.
function ctx.setMode(m, toggle)
	if toggle and mode == m then
		m = "none"
	end
	mode = m
	hud.setMode(m)
	local c = player.Character
	if c then
		Gear.sheath(c, m ~= "blade", true)
	end
end
ctx.setMode("blade")
function ctx.toggleAuto()
	local want = not ctx.auto
	local ok, msg = ctx.call("auto", want and 1 or 0)
	ctx.auto = ok and want
	hud.setAuto(ctx.auto)
	if msg and msg ~= "" then
		hud.toast(msg, ok and "info" or "bad")
	end
end
function ctx.setClipMode(on)
	ctx.clipMode = on
	hud.root.Visible = not on
end

local function strikeOnce(isAuto)
	local now = os.clock()
	if now - lastStrike < 0.13 or not hrp() then
		return
	end
	hud.activity()
	if mode == "none" then
		if now - (ctx.noneT or 0) > 4 then
			ctx.noneT = now
			hud.toast("Press 1 for your blade or 2 for Kung Fu", "info")
		end
		return
	end
	if player:GetAttribute("blocking") then
		return -- no strikes while you hold a block
	end
	lastStrike = now
	R.Train:FireServer(mode, isAuto == true or nil)
	local style = Util.byId(Config.styles, player:GetAttribute("style") or "wanderer")
	-- Kung Fu cycles the style's five moves; a blade cycles its fighting style's slashes (Config.FIGHT)
	local moves = mode == "fist" and style.moves or Util.fight({ sword = player:GetAttribute("sword") }, "blade").moves
	moveI = moveI % #moves + 1
	local name, anim = moves[moveI][1], moves[moveI][2]
	Vfx.strike(player, mode, anim, name, ctx.lastCombo or 0, false)
	ctx.petsJoin(player)
end
ctx.strikeOnce = strikeOnce

-- one of the striker's pets joins in on every hit
function ctx.petsJoin(who: Player)
	local c = who.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	if root then
		Pets.attack(who, (root.CFrame * CFrame.new(0, 0.4, -4.8)).Position, function(pos)
			Vfx.burst(pos, C(255, 236, 150), C(255, 255, 255), 5, 14, 0.55)
		end)
	end
end

local lastStar = 0
local function throwStar()
	if (player:GetAttribute("star") or 0) < 1 then
		hud.toast("Buy Throwing Stars in the SHOP (Skills tab) first", "info")
		return
	end
	if os.clock() - lastStar > 0.85 and hrp() then
		lastStar = os.clock()
		R.Train:FireServer("star")
	end
end

-- ===== block (PVP): hold G, the gamepad's left trigger, or the BLOCK button
local blockHeld = false
local function setBlock(on: boolean)
	if on == blockHeld then
		return
	end
	blockHeld = on
	R.Block:FireServer(on)
end
ctx.setBlock = setBlock
hud.block.MouseButton1Down:Connect(function()
	setBlock(true)
end)
hud.block.MouseButton1Up:Connect(function()
	setBlock(false)
end)
hud.block.MouseLeave:Connect(function()
	setBlock(false)
end)
-- the server ends a block after a few seconds; let go so the next press starts a fresh one
player:GetAttributeChangedSignal("blocking"):Connect(function()
	local on = player:GetAttribute("blocking") == true
	hud.setBlocking(on)
	if not on then
		blockHeld = false
	end
end)

-- ===== input
local freshJump = false
UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
		freshJump = true
	end
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 and not panels.anyOpen() then
		-- one click, one strike. Holding only repeats with the Auto Clicker pass.
		holding = true
		strikeOnce(false)
	elseif input.UserInputType == Enum.UserInputType.Keyboard then
		if input.KeyCode == Enum.KeyCode.One then
			ctx.setMode("blade", true)
		elseif input.KeyCode == Enum.KeyCode.Two then
			ctx.setMode("fist", true)
		elseif input.KeyCode == Enum.KeyCode.Q then
			ctx.setMode(mode == "blade" and "fist" or "blade")
		elseif input.KeyCode == Enum.KeyCode.F then
			holding = true
			strikeOnce(false)
		elseif input.KeyCode == Enum.KeyCode.E then
			throwStar()
		elseif input.KeyCode == Enum.KeyCode.G then
			setBlock(true)
		end
	elseif input.KeyCode == Enum.KeyCode.ButtonL2 then
		setBlock(true)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.G or input.KeyCode == Enum.KeyCode.ButtonL2 then
		setBlock(false)
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.F then
		holding = false
	end
end)
hud.strike.MouseButton1Down:Connect(function()
	holding = true
	strikeOnce(false)
end)
hud.strike.MouseButton1Up:Connect(function()
	holding = false
end)
hud.strike.MouseLeave:Connect(function()
	holding = false
end)

RunService.RenderStepped:Connect(function()
	if ctx.demoBusy then
		return
	end
	if holding and Util.has(ctx.state, "autoswing") then
		if os.clock() - lastStrike >= 0.15 then
			strikeOnce(false)
		end
	elseif ctx.auto and os.clock() - lastStrike >= 0.24 then
		strikeOnce(true)
	end
end)

-- ===== Sky Jump: extra jumps in the air (level from the "jumps" attribute)
local jumpsUsed, lastJump, lastNoJump = 0, 0, 0
-- small counter above the hotbar: air jumps left, shown only while you are in the air
local jumpLabel
do
	local gui = Instance.new("ScreenGui")
	gui.Name = "JumpCount"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 40
	gui.Parent = player:WaitForChild("PlayerGui")
	jumpLabel = Instance.new("TextLabel")
	jumpLabel.BackgroundTransparency = 1
	jumpLabel.AnchorPoint = Vector2.new(0.5, 1)
	jumpLabel.Position = UDim2.new(0.5, 0, 1, -122)
	jumpLabel.Size = UDim2.fromOffset(300, 28)
	jumpLabel.Font = Enum.Font.GothamBold
	jumpLabel.TextSize = 22
	jumpLabel.TextColor3 = Color3.new(1, 1, 1)
	jumpLabel.TextStrokeTransparency = 0.25
	jumpLabel.Visible = false
	jumpLabel.Parent = gui
end
local function showJumps(inAir: boolean)
	local total = (player:GetAttribute("jumps") or 1) - 1
	jumpLabel.Visible = inAir and total > 0
	jumpLabel.Text = "Air jumps: " .. math.max(total - jumpsUsed, 0) .. " / " .. total
end
-- after an air jump part of gravity is cancelled until you land, so double jumps hang like low gravity
local floatForce
local function setFloat(on: boolean)
	local root = hrp()
	if not root then
		return
	end
	if not floatForce or floatForce.Parent ~= root then
		local att = Instance.new("Attachment")
		att.Name = "FloatAtt"
		att.Parent = root
		floatForce = Instance.new("VectorForce")
		floatForce.Name = "Float"
		floatForce.Attachment0 = att
		floatForce.RelativeTo = Enum.ActuatorRelativeTo.World
		floatForce.ApplyAtCenterOfMass = true
		floatForce.Enabled = false
		floatForce.Parent = root
	end
	if on then
		floatForce.Force = Vector3.new(0, root.AssemblyMass * workspace.Gravity * Config.AIR_JUMP.float, 0)
	end
	floatForce.Enabled = on
end
local function hookChar(char)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then
		return
	end
	hum.StateChanged:Connect(function(_, new)
		if new == Enum.HumanoidStateType.Landed or new == Enum.HumanoidStateType.Running then
			jumpsUsed = 0
			setFloat(false)
			showJumps(false)
		elseif new == Enum.HumanoidStateType.Freefall or new == Enum.HumanoidStateType.Jumping then
			showJumps(true)
		end
	end)
end
player.CharacterAdded:Connect(hookChar)
if player.Character then
	task.spawn(hookChar, player.Character)
end
local airJump
UserInputService.JumpRequest:Connect(function()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = hrp()
	if not hum or not root then
		return
	end
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local state = hum:GetState()
	local inAir = state == Enum.HumanoidStateType.Freefall or state == Enum.HumanoidStateType.Jumping
	if not inAir then
		lastJump = os.clock()
		freshJump = false
		return
	end
	if (freshJump or touch) and airJump(root) then
		freshJump = false
	elseif (freshJump or touch) and state == Enum.HumanoidStateType.Freefall and (player:GetAttribute("jumps") or 1) <= 1 and os.clock() - lastJump > 0.25 and os.clock() - lastNoJump > 2.5 then
		-- pressed jump in the air without the Sky Jump skill
		lastNoJump = os.clock()
		freshJump = false
		hud.toast("Double jump not unlocked", "info")
	end
end)
if RunService:IsStudio() then
	-- test hook: lets an automated walker use the very same air jump
	player:GetAttributeChangedSignal("TestAirJump"):Connect(function()
		local root = hrp()
		if root then
			airJump(root)
		end
	end)
end
airJump = function(root)
	if os.clock() - lastJump > 0.25 and jumpsUsed < (player:GetAttribute("jumps") or 1) - 1 then
		jumpsUsed += 1
		showJumps(true)
		lastJump = os.clock()
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(v.X, Config.AIR_JUMP.speed, v.Z)
		setFloat(true)
		task.spawn(Vfx.play, player.Character, Anims.airflip)
		R.AirJump:FireServer()
		Vfx.ring(CFrame.new(root.Position - Vector3.new(0, 3, 0)), C(255, 255, 255), 2, 9, 0.35, 0.2)
		Vfx.burst(root.Position - Vector3.new(0, 3, 0), C(200, 240, 255), C(255, 255, 255), 8, 10, 0.9)
		return true
	end
	return false
end

-- ===== one-way platforms: clouds and gate islands only turn solid once your feet are above them, so you can
-- jump up through one from underneath instead of hitting your head. Each client decides this for its own
-- character (which it simulates), so it never affects anyone else.
RunService.Heartbeat:Connect(function()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum then
		return
	end
	-- a long fall from the upper islands tops out at a steady speed, so you never punch through the ground
	local vel = root.AssemblyLinearVelocity
	if vel.Y < -240 then
		root.AssemblyLinearVelocity = Vector3.new(vel.X, -240, vel.Z)
	end
	local feet = root.Position.Y - root.Size.Y / 2 - hum.HipHeight
	for _, part in CollectionService:GetTagged("OneWay") do
		-- a vanished cloud (fully transparent) stays passable
		local solid = part.Transparency < 1 and feet > part.Position.Y + (part:GetAttribute("TopOff") or 0) - 1
		if part.CanCollide ~= solid then
			part.CanCollide = solid
		end
	end
end)

-- ===== walk-up pads: step on one to open its window (or its chest)
task.spawn(function()
	local current
	while true do
		task.wait(0.15)
		local root = hrp()
		local on
		if root and not ctx.demoBusy then
			for _, pad in CollectionService:GetTagged("Pad") do
				local d = root.Position - pad.Position
				if math.abs(d.Y) < 7 and (d.X * d.X + d.Z * d.Z) < (pad.Size.Y / 2) ^ 2 then
					on = pad
					break
				end
			end
		end
		if on ~= current then
			current = on
			if on then
				ctx.open(on:GetAttribute("Open"))
			end
		end
	end
end)

-- chest signs show their timers
task.spawn(function()
	while true do
		task.wait(1)
		local d = ctx.state
		for _, sign in CollectionService:GetTagged("ChestSign") do
			local chest = Config.chestById[sign:GetAttribute("Chest")]
			local bb = sign:FindFirstChildOfClass("BillboardGui")
			local labels = bb and bb:GetChildren()
			if chest and labels and labels[2] then
				local wait = (d.chests[chest.id] or 0) + Util.chestEvery(d, chest) - ctx.now()
				labels[2].Text = wait > 0 and Util.time(wait) or "READY! Step on the pad"
				labels[2].TextColor3 = wait > 0 and C(255, 255, 255) or C(150, 255, 150)
			end
		end
	end
end)

-- ===== remotes
local warmed = false
R.Sync.OnClientEvent:Connect(function(data, serverTime)
	ctx.state = data
	if serverTime then
		clockOffset = serverTime - os.time()
		hud.setClock(serverTime)
	end
	for _, fn in syncHandlers do
		fn(data)
	end
	panels.refreshVisible()
	-- once the first data arrives, build the big lists (pets, blades, belts...) quietly in the background so
	-- opening them later is instant instead of a short hitch
	if not warmed then
		warmed = true
		task.delay(4, panels.warm)
	end
end)
R.Notify.OnClientEvent:Connect(function(text, kind)
	hud.toast(text, kind)
end)
local lastFull = 0
R.Combo.OnClientEvent:Connect(function(count, frac, flow, gain, kind, ringMult, moveName, full)
	ctx.lastCombo = count
	hud.updateCombo(count, frac, flow, gain, kind, ringMult, moveName)
	if kind == "blade" then
		if full and os.clock() - lastFull > 1.5 then
			lastFull = os.clock()
			hud.pop("might", "BELT FULL!")
		elseif not full then
			hud.pop("might", "+" .. Util.fmt(gain))
		end
	else
		hud.pop("chi", "+" .. Util.fmt(gain))
		Pets.chiSpark(player, C(120, 240, 255))
	end
end)
R.Hatch.OnClientEvent:Connect(function(petId, uid, source, evo, n)
	task.spawn(panels.hatch, petId, uid, source, evo, n)
end)
R.Fx.OnClientEvent:Connect(function(kind, a, b, c, d, e)
	if kind == "airflip" then
		if a ~= player and a.Character then
			task.spawn(Vfx.play, a.Character, Anims.airflip)
		end
	elseif kind == "strike" then
		if a ~= player then
			Vfx.strike(a, b, c, d, e, false)
			ctx.petsJoin(a)
		end
	elseif kind == "star" then
		Vfx.star(a, b)
		if a == player then
			hud.pop("might", "+" .. Util.fmt(c))
		end
	elseif kind == "sell" then
		hud.pop("coins", "+" .. Util.fmt(a))
		hud.pop("coins", "SOLD!")
		Vfx.sell(player)
	elseif kind == "rankup" then
		Vfx.rankUp(a, b, c)
		if a == player then
			hud.bigText("RANK UP!  " .. string.upper(b), Ui.GOLD)
		end
	elseif kind == "element" then
		local el = Config.elements[b]
		Vfx.rankUp(a, el.name, 1, el)
		if a == player then
			hud.bigText(string.upper(el.name) .. " MASTERED!", el.c1)
		end
	elseif kind == "arrive" then
		local isl = Config.islands[a]
		Vfx.sound("rbxasset://sounds/unsheath.wav", 0.4, 0.8)
		if not b then
			hud.islandBanner(isl)
		else
			-- the name banner follows once the unlock text and the reward message have cleared
			task.delay(3.4, hud.islandBanner, isl)
			-- first time on this island: a proper unlock moment
			hud.bigText("NEW ISLAND UNLOCKED!", isl.accent:Lerp(C(255, 255, 255), 0.3), true)
			if (c or 0) > 0 then
				hud.pop("gems", "+" .. Util.fmt(c))
			end
			local root = hrp()
			if root then
				Vfx.revealBurst(root.Position + Vector3.new(0, 2, 0), isl.accent)
				Vfx.ring(CFrame.new(root.Position - Vector3.new(0, 2.8, 0)), isl.accent, 2, 30, 0.8, 0.3)
			end
			for i = 0, 2 do
				task.delay(i * 0.5, function()
					Pets.hop(player)
				end)
			end
		end
	elseif kind == "orb" then
		Vfx.revealBurst(a, c)
		hud.pop(d == "coins" and "coins" or "chi", "+" .. Util.fmt(b))
		if e then
			Pets.hop(player)
		end
	elseif kind == "bombbeep" then
		-- an exploding cloud counting down: a = where, b = pitch (rises as the beeps speed up)
		local root = hrp()
		if root and (root.Position - a).Magnitude < 140 then
			Vfx.sound("rbxasset://sounds/electronicpingshort.wav", 0.7, b)
		end
	elseif kind == "bombblast" then
		local root = hrp()
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if root and hum then
			local dist = (root.Position - a).Magnitude
			if dist < 150 then
				Vfx.sound("rbxasset://sounds/impact_explosion_03.mp3", 0.8)
			end
			if dist < Config.BOMB_RADIUS then
				-- caught in the blast: thrown outwards, launched up or slammed down, at random
				local flat = Vector3.new(root.Position.X - a.X, 0, root.Position.Z - a.Z)
				local ang = math.random() * math.pi * 2
				local side = flat.Magnitude > 1 and flat.Unit or Vector3.new(math.cos(ang), 0, math.sin(ang))
				local roll = math.random(3)
				local v = roll == 1 and side * 85 + Vector3.new(0, 35, 0) or roll == 2 and side * 15 + Vector3.new(0, 120, 0) or side * 30 + Vector3.new(0, -110, 0)
				hum:ChangeState(Enum.HumanoidStateType.Freefall)
				root.AssemblyLinearVelocity = v
				Vfx.shake(1.2, 0.4)
				hud.toast("BOOM! Jump off the red clouds fast", "bad")
			end
		end
	elseif kind == "hill" then
		hud.pop("chi", "+" .. Util.fmt(a))
	elseif kind == "welcome" then
		hud.welcomeBack(a, b)
	elseif kind == "petlevel" then
		hud.toast("Pet level up!", "good")
		Pets.hop(player)
	elseif kind == "chest" then
		local root = hrp()
		if root then
			Vfx.revealBurst(root.Position + Vector3.new(0, 2, 0), Config.chestById[a].col)
		end
	elseif kind == "autooff" then
		ctx.auto = false
		hud.setAuto(false)
		hud.toast("Auto-train time ran out. Spin the wheel or use a code for more!", "info")
	elseif kind == "bossSlam" or kind == "bossSpawn" then
		Vfx.bossSlam(b, Config.elements[Config.islands[a].element])
	elseif kind == "bossHit" then
		Vfx.burst(a, C(255, 240, 150), C(255, 120, 80), 10, 26, 1.3)
		hud.pop("might", "HIT x" .. tostring(b))
	elseif kind == "bossDeath" then
		Vfx.revealBurst(b + Vector3.new(0, 14, 0), C(255, 220, 120))
		Vfx.shake(1.5, 0.6)
	elseif kind == "tradeDone" then
		hud.bigText("TRADE COMPLETE!", C(150, 255, 150))
	elseif kind == "duelAsk" then
		panels.ask(a .. " challenges you to a duel!", function()
			local ok, msg = ctx.call("duel_accept", b)
			if not ok then
				hud.toast(msg, "bad")
			end
		end, function()
			ctx.call("duel_decline")
		end)
	elseif kind == "duelStart" then
		hud.duelStart(a, b, c, d)
	elseif kind == "duelHp" then
		hud.duelHp(a, b)
		if c then
			Vfx.burst(c + Vector3.new(0, 1, 0), C(255, 120, 120), C(255, 255, 255), 10, 20, 1.1)
		end
	elseif kind == "duelEnd" then
		hud.duelEnd(a)
	elseif kind == "pvpHit" then
		-- a: where, b: damage, c: tag (BLOCKED, GUARD BREAK!, FINISHER!), d: true when you were the one hit
		local col = d and C(255, 90, 90) or (c == "BLOCKED" and C(150, 200, 255)) or C(255, 236, 120)
		Vfx.textAt(a + Vector3.new(0, 2, 0), "-" .. tostring(b), col, c == "FINISHER!" and 34 or 28)
		if c then
			Vfx.textAt(a + Vector3.new(0, 4, 0), c, c == "BLOCKED" and C(150, 200, 255) or C(255, 170, 70), 22)
		end
		if c == "BLOCKED" then
			Vfx.burst(a + Vector3.new(0, 1, 0), C(150, 210, 255), C(255, 255, 255), 8, 18, 0.9)
		end
		if d then
			Vfx.shake(c == "GUARD BREAK!" and 0.9 or 0.4, 0.2)
		end
	elseif kind == "knock" then
		local root = hrp()
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if root and hum then
			hum:ChangeState(Enum.HumanoidStateType.Freefall)
			root.AssemblyLinearVelocity = a
		end
	elseif kind == "guard" then
		hud.toast(("Guard dropped. Block again in %.1fs"):format(b), "info")
	end
end)

player.Chatted:Connect(function(msg)
	if string.lower(msg) == "/clip" then
		ctx.setClipMode(not ctx.clipMode)
	end
end)

Gear.start()
Pets.start()

-- ===== camera helpers for /demo
local camera = workspace.CurrentCamera
local skipHint
local function cinematic(fn)
	if ctx.demoBusy then
		return
	end
	ctx.demoBusy = true
	ctx.cineSkip = false
	if not skipHint then
		local gui = Instance.new("ScreenGui")
		gui.Name = "SkipHint"
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 50
		gui.Parent = player:WaitForChild("PlayerGui")
		skipHint = Instance.new("TextLabel")
		skipHint.BackgroundTransparency = 1
		skipHint.AnchorPoint = Vector2.new(0.5, 1)
		skipHint.Position = UDim2.new(0.5, 0, 1, -18)
		skipHint.Size = UDim2.fromOffset(360, 24)
		skipHint.Font = Enum.Font.GothamBold
		skipHint.TextSize = 16
		skipHint.TextColor3 = Color3.new(1, 1, 1)
		skipHint.TextStrokeTransparency = 0.4
		skipHint.TextTransparency = 0.2
		skipHint.Text = "Double-tap any key to skip"
		skipHint.Parent = gui
	end
	skipHint.Visible = true
	camera.CameraType = Enum.CameraType.Scriptable
	local ok, err = pcall(fn)
	if not ok then
		warn("demo error", err)
	end
	camera.CameraType = Enum.CameraType.Custom
	ctx.demoBusy = false
	skipHint.Visible = false
	if ctx.cineSkip then
		ctx.setClipMode(false)
	end
end

-- orbit the player for `secs`, easing radius / height / angle
local function orbit(secs, r0, r1, h0, h1, a0, a1, focus, token)
	local t0 = os.clock()
	while true do
		local u = (os.clock() - t0) / secs
		local root = hrp()
		if u >= 1 or not root or ctx.cineSkip or (token and token ~= ctx.camToken) then
			break
		end
		local s = u * u * (3 - 2 * u)
		local ang = a0 + (a1 - a0) * s
		local r = r0 + (r1 - r0) * s
		local h = h0 + (h1 - h0) * s
		local center = root.Position + (focus or Vector3.new(0, 1.5, 0))
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.lookAt(center + Vector3.new(math.sin(ang) * r, h, math.cos(ang) * r), center)
		RunService.RenderStepped:Wait()
	end
end

local function autoStrikeFor(secs, m1, m2)
	task.spawn(function()
		local t0 = os.clock()
		local flip = false
		while os.clock() - t0 < secs and not ctx.cineSkip do
			if m2 then
				flip = not flip
			end
			ctx.setMode(flip and m2 or m1)
			strikeOnce(false)
			task.wait(0.17)
		end
	end)
end

local function flyover(secs, r0, r1, h0, h1)
	local root = hrp()
	if not root then
		return
	end
	local c = root.Position
	local t0 = os.clock()
	while os.clock() - t0 < secs and not ctx.cineSkip do
		local u = (os.clock() - t0) / secs
		local ang = 0.5 + u * 1.6
		local r = r0 + (r1 - r0) * u
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.lookAt(c + Vector3.new(math.sin(ang) * r, h0 + (h1 - h0) * u, math.cos(ang) * r), c + Vector3.new(0, 5, 0))
		RunService.RenderStepped:Wait()
	end
end

local UI_DEMOS = { karma = "karma", wheel = "wheel", boards = "boards", pass = "store", skills = "shop", clothes = "shop", element = "altar", chest = "rewards" }

R.Demo.OnClientEvent:Connect(function(what, args)
	task.spawn(function()
		args = args or {}
		task.wait(0.4)
		if what == "sword" or what == "belt" or what == "star" then
			cinematic(function()
				ctx.setClipMode(true)
				ctx.setMode("blade")
				autoStrikeFor(9, "blade")
				if what == "star" then
					task.spawn(function()
						for _ = 1, 8 do
							throwStar()
							task.wait(1)
						end
					end)
				end
				orbit(3, 11, 9, 3, 2, 0.2, 1.4)
				orbit(3, 7, 5, 1.5, 1, 1.4, 2.8, Vector3.new(0, 1, 0))
				orbit(3, 4.5, 4, 2, 1.4, 2.8, 3.6)
				ctx.setClipMode(false)
			end)
		elseif what == "fist" or what == "style" then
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
					Vfx.play(player.Character, Anims.triumph)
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
		elseif what == "island" or what == "orbs" then
			cinematic(function()
				ctx.setClipMode(true)
				flyover(9, 260, 110, 90, 20)
				ctx.setClipMode(false)
			end)
		elseif what == "boss" then
			cinematic(function()
				ctx.setClipMode(true)
				task.wait(1)
				autoStrikeFor(8, "blade", "fist")
				flyover(9, 120, 60, 40, 14)
				ctx.setClipMode(false)
			end)
		elseif what == "climb" then
			cinematic(function()
				ctx.setClipMode(true)
				flyover(8, 150, 90, 60, 30)
				ctx.setClipMode(false)
			end)
		elseif what == "rank" then
			cinematic(function()
				ctx.setClipMode(true)
				orbit(5, 18, 7, 3, 1.5, 0, 2.6)
				ctx.setClipMode(false)
			end)
		elseif what == "sell" then
			cinematic(function()
				orbit(4, 14, 8, 4, 2, 0, 1.8)
			end)
		elseif what == "combo" then
			ctx.demoBusy = true
			autoStrikeFor(10, "blade", "fist")
			task.wait(10.5)
			ctx.demoBusy = false
		elseif what == "duel" then
			task.wait(3.4)
			autoStrikeFor(14, "blade", "fist")
		elseif what == "trade" then
			panels.trade.demoSession({
				type = "session", partner = "Hana", wait = 3,
				mine = { items = { { kind = "pet", id = 1, petId = "kirin", evo = 1, lvl = 12 }, { kind = "pet", id = 2, petId = "kitsu", evo = 0, lvl = 4 } }, gems = 250, locked = true, confirmed = false, value = 4200 },
				theirs = { items = { { kind = "pet", id = 3, petId = "phoenix", evo = 0, lvl = 20 } }, gems = 0, locked = true, confirmed = false, value = 3500 },
			})
			task.wait(7)
			panels.trade.close()
		elseif what == "evolve" or what == "clone" or what == "hatch" then
			-- the server already fired the reveal
		elseif what == "ui" then
			local name = string.lower(tostring(args[1] or "shop"))
			ctx.open(panels[name] and name or "shop")
			task.wait(6)
			if panels[name] and panels[name].close then
				panels[name].close()
			end
		elseif UI_DEMOS[what] then
			ctx.open(UI_DEMOS[what], (what == "skills" or what == "clothes") and what or nil)
		elseif what == "clip" then
			ctx.setClipMode(not ctx.clipMode)
		elseif what == "cam" then
			local n = {}
			for v in string.gmatch(tostring(args[1] or ""), "[^,]+") do
				table.insert(n, tonumber(v))
			end
			-- "/demo cam dist,height,angle,secs[,blade|fist]" holds an orbit camera (and strikes if a mode is given);
			-- a new "/demo cam" replaces the one running and "/demo cam off" ends it
			local dist, height, ang, secs = n[1] or 12, n[2] or 3, n[3] or 0.6, n[4] or 8
			local strikeMode = string.match(tostring(args[1] or ""), "(blade)$") or string.match(tostring(args[1] or ""), "(fist)$")
			ctx.camToken = (ctx.camToken or 0) + 1
			local token = ctx.camToken
			if args[1] ~= "off" then
				task.wait(0.1)
				cinematic(function()
					ctx.setClipMode(true)
					if strikeMode then
						autoStrikeFor(secs, strikeMode)
					end
					orbit(secs, dist, dist, height, height, ang, ang + secs * 0.08, nil, token)
					ctx.setClipMode(false)
				end)
			end
		elseif what == "intro" then
			hud.islandBanner(Config.islands[1])
		end
	end)
end)

hud.setAuto(false)

-- ===== background music: free Roblox-made tracks, looped as a playlist, follows the Sound setting
task.spawn(function()
	local list = { 9043656661, 1836039989, 9043656044, 106588436672968, 1847032373, 83697719339009, 113554213644551, 1848298444, 9043796484 }
	local music = Instance.new("Sound")
	music.Name = "BgMusic"
	music.Volume = 0.18 * Vfx.musicVol
	music.Parent = game:GetService("SoundService")
	local i = 0
	while true do
		if Vfx.soundOn then
			i = i % #list + 1
			music.SoundId = "rbxassetid://" .. list[i]
			music:Play()
			local ended = false
			local c = music.Ended:Connect(function() ended = true end)
			local t = os.clock()
			while not ended and os.clock() - t < 240 and Vfx.soundOn do
				music.Volume = 0.18 * Vfx.musicVol
				task.wait(0.2)
			end
			c:Disconnect()
			music:Stop()
		else
			task.wait(2)
		end
	end
end)
