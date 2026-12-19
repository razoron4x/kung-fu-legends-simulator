-- Duels: challenge a player (or the Training Rival when you are alone). Both fighters go to the arena with
-- their PVP HP (100 for a new player, up to 160 with the best belt and rank); every strike that lands in range
-- takes HP, using the same damage, fighting styles and blocking as open sparring (see Combat). Winner earns Souls and Karma.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local R = require(ReplicatedStorage.Shared.Remotes)
local Data = require(script.Parent.Data)
local Game = require(script.Parent.Game)
local World = require(script.Parent.World)
local Combat = require(script.Parent.Combat)

local Social = {}
local pending: { [Player]: { from: Player, t: number } } = {}
local C = Color3.fromRGB

local function root(p)
	return typeof(p) == "Instance" and p:IsA("Player") and Game.root(p) or nil
end

local function nameOf(f): string
	return f == "npc" and "Training Rival" or f.DisplayName
end

local function buildRival(pos: Vector3)
	local m = Instance.new("Model")
	m.Name = "TrainingRival"
	local function part(size, off, color, shape, mat)
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery = true, false, false
		p.Size, p.Color, p.Material = size, color, mat or Enum.Material.SmoothPlastic
		p.Shape = shape or Enum.PartType.Block
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.CFrame = CFrame.new(pos + off)
		p.Parent = m
		return p
	end
	local body = part(Vector3.new(3, 3.4, 1.8), Vector3.new(0, 0, 0), C(40, 44, 70))
	part(Vector3.new(3.2, 0.6, 2), Vector3.new(0, -0.4, 0), C(240, 70, 80))
	part(Vector3.one * 2.4, Vector3.new(0, 2.8, 0), C(255, 214, 170), Enum.PartType.Ball)
	part(Vector3.new(2.5, 0.7, 2.5), Vector3.new(0, 3.2, 0), C(240, 70, 80))
	part(Vector3.new(1.1, 3.2, 1.1), Vector3.new(-2.1, 0, 0), C(40, 44, 70))
	part(Vector3.new(1.1, 3.2, 1.1), Vector3.new(2.1, 0, 0), C(40, 44, 70))
	part(Vector3.new(1.2, 3, 1.2), Vector3.new(-0.8, -3.1, 0), C(30, 32, 50))
	part(Vector3.new(1.2, 3, 1.2), Vector3.new(0.8, -3.1, 0), C(30, 32, 50))
	part(Vector3.new(0.4, 5, 0.5), Vector3.new(2.3, 2.4, -1), C(220, 230, 245), nil, Enum.Material.Neon)
	m.PrimaryPart = body
	m.Parent = workspace
	return m
end

local function send(s, ...)
	for _, f in { s.a, s.b } do
		if f ~= "npc" and f.Parent then
			R.Fx:FireClient(f, ...)
		end
	end
end

local function finish(s, winner)
	if s.done then
		return
	end
	s.done = true
	local loser = winner == s.a and s.b or s.a
	send(s, "duelEnd", nameOf(winner), winner ~= "npc" and winner.UserId or 0)
	if winner ~= "npc" and winner.Parent then
		local d = Data.get(winner)
		if d then
			local souls = Game.addSouls(d, loser == "npc" and 1 or 3)
			Game.addKarma(winner, d, loser == "npc" and 2 or 5)
			if loser ~= "npc" then
				Game.stat(d, "duels", 1)
			end
			Game.notify(winner, ("You won the duel! +%d Souls"):format(souls), "good")
		end
	end
	if s.rival then
		s.rival:Destroy()
	end
	task.delay(2.5, function()
		for _, f in { s.a, s.b } do
			if f ~= "npc" and f.Parent then
				local st = Game.state[f]
				if st then
					st.duel = nil
				end
				local d = Data.get(f)
				Game.teleport(f, d and d.island or 1, true)
				Game.sync(f)
			end
		end
	end)
end

local function start(a: Player, b)
	local s = { a = a, b = b, hp = {}, max = {}, live = false, t0 = os.clock() }
	-- each fighter brings their own PVP HP; the Training Rival matches yours
	local da = Data.get(a)
	local hpA = da and Util.pvpHp(da) or Config.PVP.BASE_HP
	local db = b ~= "npc" and Data.get(b)
	local hpB = b == "npc" and hpA or (db and Util.pvpHp(db) or Config.PVP.BASE_HP)
	s.hp[a], s.hp[b] = hpA, hpB
	s.max[a], s.max[b] = hpA, hpB
	local spots = World.duelSpots
	for i, f in { a, b } do
		if f == "npc" then
			s.rival = buildRival(spots[i])
			s.rivalPos = spots[i]
		else
			Game.state[f].duel = s
			local c = f.Character
			if c then
				c:PivotTo(CFrame.lookAt(spots[i], spots[3 - i]))
			end
		end
	end
	send(s, "duelStart", nameOf(a), nameOf(b), hpA, hpB)
	task.delay(3.2, function()
		s.live = true
	end)
	-- loop: rival AI, ring-out, time limit
	task.spawn(function()
		local lastHit = os.clock()
		while not s.done do
			task.wait(0.25)
			for _, f in { s.a, s.b } do
				if f ~= "npc" then
					local h = root(f)
					if not f.Parent or not h then
						finish(s, f == s.a and s.b or s.a)
					elseif (h.Position - World.duelCenter).Magnitude > 60 then
						f.Character:PivotTo(CFrame.new(World.duelCenter + Vector3.new(0, 5, 0)))
					end
				end
			end
			if s.rival and s.live and not s.done then
				local h = root(s.a)
				if h then
					local to = (h.Position - s.rivalPos) * Vector3.new(1, 0, 1)
					if to.Magnitude > 6 then
						s.rivalPos += to.Unit * 2.2
					end
					s.rival:PivotTo(CFrame.lookAt(s.rivalPos, s.rivalPos + (to.Magnitude > 0.1 and to.Unit or Vector3.zAxis)))
					if to.Magnitude < 11 and os.clock() - lastHit > 1.1 then
						lastHit = os.clock()
						-- about 14 hits to beat you; a block from the front takes most of it
						local dmg = math.floor(s.max[s.a] * 0.07 + 0.5)
						if Combat.blocking(s.a) then
							local toRival = (s.rivalPos - h.Position) * Vector3.new(1, 0, 1)
							if toRival.Magnitude < 0.5 or h.CFrame.LookVector:Dot(toRival.Unit) > -0.1 then
								dmg = math.max(1, math.floor(dmg * Config.PVP.BLOCK_CUT + 0.5))
							end
						end
						s.hp[s.a] = math.max(0, s.hp[s.a] - dmg)
						send(s, "duelHp", s.hp[s.a], s.hp[s.b], h.Position)
						if s.hp[s.a] <= 0 then
							finish(s, "npc")
						end
					end
				end
			end
			if os.clock() - s.t0 > 90 and not s.done then
				finish(s, s.hp[s.a] >= s.hp[s.b] and s.a or s.b)
			end
		end
	end)
end

-- strikes during a duel: same damage, styles and blocking as open sparring, no need to face your foe
table.insert(Game.hooks.strike, function(player, d, kind, isAuto, finisher)
	local st = Game.state[player]
	local s = st and st.duel
	if isAuto or not s or not s.live or s.done or not Combat.ready(player, d, kind) then
		return
	end
	local foe = s.a == player and s.b or s.a
	local h = Game.root(player)
	local fpos = foe == "npc" and s.rivalPos or (Game.root(foe) and Game.root(foe).Position)
	if not h or not fpos then
		return
	end
	local reach = kind == "star" and 45 or Util.fight(d, kind).reach + 1
	if (h.Position - fpos).Magnitude > reach then
		return
	end
	Combat.used(player)
	local dmg, blocked, broke = Combat.resolve(d, kind, finisher, foe, h.Position)
	s.hp[foe] = math.max(0, s.hp[foe] - dmg)
	send(s, "duelHp", s.hp[s.a], s.hp[s.b], fpos)
	Combat.feedback(player, foe, fpos, dmg, blocked, broke, d, kind, finisher, h.Position)
	if s.hp[foe] <= 0 then
		finish(s, player)
	end
end)

local A = Game.actions

function A.duel_request(player, d, userId)
	local target = Players:GetPlayerByUserId(tonumber(userId) or 0)
	if not target or target == player then
		return false, "Player not found"
	end
	if Game.state[player].duel or (Game.state[target] and Game.state[target].duel) then
		return false, "Someone is already duelling"
	end
	pending[target] = { from = player, t = os.clock() }
	R.Fx:FireClient(target, "duelAsk", player.DisplayName, player.UserId)
	return true, "Challenge sent to " .. target.DisplayName
end

function A.duel_accept(player, d, userId)
	local p = pending[player]
	if not p or p.from.UserId ~= tonumber(userId) or os.clock() - p.t > 45 or not p.from.Parent then
		return false, "Challenge expired"
	end
	pending[player] = nil
	if Game.state[player].duel or Game.state[p.from].duel then
		return false, "Busy"
	end
	start(p.from, player)
	return true, ""
end

function A.duel_decline(player)
	local p = pending[player]
	pending[player] = nil
	if p and p.from.Parent then
		Game.notify(p.from, player.DisplayName .. " declined the duel", "bad")
	end
	return true, ""
end

function A.duel_npc(player)
	if Game.state[player].duel then
		return false, "Already duelling"
	end
	start(player, "npc")
	return true, ""
end

Players.PlayerRemoving:Connect(function(p)
	pending[p] = nil
end)

return Social
