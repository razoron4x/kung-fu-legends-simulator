-- PVP fighting: open sparring outside the safe plazas, blocking, and the damage rules duels share.
-- Damage and HP come from your gear (Util.pvpDamage / Util.pvpHp): enough to matter, never a one-shot.
-- Each blade has a fighting style (Config.FIGHT): Swift hits fast, Heavy knocks back and breaks guards,
-- Long Reach hits from further away, Kung Fu ends every 5-strike chain with a finisher.
-- Block (hold G or the BLOCK button): a hit from the front only lets a quarter through, for up to 3 seconds.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local R = require(ReplicatedStorage.Shared.Remotes)
local Game = require(script.Parent.Game)
local World = require(script.Parent.World)

local P = Config.PVP
local Combat = {}

-- ===== blocking
local function setGuard(player: Player, on: boolean)
	local st = Game.state[player]
	if not st then
		return
	end
	local c = player.Character
	local old = c and c:FindFirstChild("GuardBubble")
	if old then
		old:Destroy()
	end
	if on then
		st.block = os.clock()
		local hrp = Game.root(player)
		if hrp then
			-- a see-through shield bubble everyone can see
			local b = Instance.new("Part")
			b.Name = "GuardBubble"
			b.Shape = Enum.PartType.Ball
			b.Size = Vector3.one * 7.5
			b.Material = Enum.Material.ForceField
			b.Color = Color3.fromRGB(120, 200, 255)
			b.CanCollide, b.CanQuery, b.CanTouch, b.Massless = false, false, false, true
			b.CastShadow = false
			b.CFrame = hrp.CFrame
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = b, hrp
			w.Parent = b
			b.Parent = c
		end
	else
		st.block = nil
	end
	player:SetAttribute("blocking", on)
	Game.applyHumanoid(player) -- speed: blocking halves it
end

function Combat.blocking(player): boolean
	local st = typeof(player) == "Instance" and Game.state[player]
	return st ~= nil and st ~= false and st.block ~= nil
end

-- where blocking is allowed: anywhere you can be hit (outside the safe plazas and boss isles), or in a duel
local function canFight(player: Player): boolean
	local st = Game.state[player]
	if st and st.duel then
		return true
	end
	local h = Game.root(player)
	return h ~= nil and not World.safeAt(h.Position) and not World.arenaAt(h.Position)
end

R.Block.OnServerEvent:Connect(function(player: Player, on: any)
	local st = Game.state[player]
	if not st then
		return
	end
	if on == true then
		if st.block or os.clock() < (st.blockCd or 0) or not canFight(player) then
			return
		end
		setGuard(player, true)
		local started = st.block
		task.delay(P.BLOCK_MAX, function()
			if Game.state[player] == st and st.block == started then
				setGuard(player, false)
				st.blockCd = os.clock() + P.BLOCK_COOLDOWN
				R.Fx:FireClient(player, "guard", "tired", P.BLOCK_COOLDOWN)
			end
		end)
	elseif st.block then
		setGuard(player, false)
		st.blockCd = os.clock() + P.BLOCK_COOLDOWN
	end
end)

-- a new character never starts in a block
local function watch(player: Player)
	player.CharacterAdded:Connect(function()
		local st = Game.state[player]
		if st then
			st.block = nil
		end
		player:SetAttribute("blocking", false)
	end)
end
Players.PlayerAdded:Connect(watch)
for _, p in Players:GetPlayers() do
	watch(p)
end

-- ===== hits
-- One hit from attacker data d onto victim (a Player, or "npc" for the Training Rival). fromPos is where the
-- attacker stands. Returns the damage after blocks, whether it was blocked, whether the guard broke.
function Combat.resolve(d, kind: string, finisher: boolean?, victim, fromPos: Vector3): (number, boolean, boolean)
	local f = Util.fight(d, kind)
	local dmg = Util.pvpDamage(d, kind, finisher)
	if d.kskills and d.kskills.wrath then
		dmg = math.floor(dmg * P.WRATH + 0.5)
	end
	local blocked, broke = false, false
	if victim ~= "npc" and Combat.blocking(victim) then
		local vh = Game.root(victim)
		local toAtt = vh and (fromPos - vh.Position) * Vector3.new(1, 0, 1)
		-- only hits from the front half are blocked: get behind someone to get through
		if vh and (toAtt.Magnitude < 0.5 or vh.CFrame.LookVector:Dot(toAtt.Unit) > -0.1) then
			blocked = true
			if kind == "star" then
				dmg = 0
			elseif f.guardBreak or (finisher and f.finisher) then
				broke = true
				dmg = math.floor(dmg * P.GUARD_BREAK_CUT + 0.5)
				setGuard(victim, false)
				Game.state[victim].blockCd = os.clock() + P.GUARD_BREAK_COOLDOWN
			else
				dmg = math.max(1, math.floor(dmg * P.BLOCK_CUT + 0.5))
			end
		end
	end
	return dmg, blocked, broke
end

-- damage numbers for both fighters, and the knockback from Heavy blades and Kung Fu finishers
function Combat.feedback(attacker, victim, at: Vector3, dmg: number, blocked: boolean, broke: boolean, d, kind: string, finisher: boolean?, fromPos: Vector3)
	local f = kind ~= "star" and Util.fight(d, kind) or nil
	local tag = broke and "GUARD BREAK!" or blocked and "BLOCKED" or (finisher and f and f.finisher) and "FINISHER!" or nil
	if attacker ~= "npc" and attacker.Parent then
		R.Fx:FireClient(attacker, "pvpHit", at, dmg, tag, false)
	end
	if victim ~= "npc" and victim.Parent then
		R.Fx:FireClient(victim, "pvpHit", at, dmg, tag, true)
		local knock = f and f.knock and (kind == "blade" or finisher) and (not blocked or broke)
		if knock then
			local away = (at - fromPos) * Vector3.new(1, 0, 1)
			away = away.Magnitude > 0.1 and away.Unit or Vector3.zAxis
			R.Fx:FireClient(victim, "knock", away * f.knock + Vector3.new(0, 22, 0))
		end
	end
end

-- PVP hits are limited by your fighting style's pace (fast clicking still trains, it just does not hurt more)
function Combat.ready(player: Player, d, kind: string): boolean
	local st = Game.state[player]
	if not st or st.block then
		return false
	end
	if kind == "star" then
		return true -- stars have their own 0.8s cooldown
	end
	return os.clock() - (st.pvpT or 0) >= Util.fight(d, kind).rate
end

function Combat.used(player: Player)
	local st = Game.state[player]
	if st then
		st.pvpT = os.clock()
	end
end

-- ===== open sparring: outside the safe plazas a strike hurts players standing in front of you
table.insert(Game.hooks.strike, function(player, d, kind, isAuto, finisher)
	local st = Game.state[player]
	if isAuto or kind == "star" or not st or st.duel or not Combat.ready(player, d, kind) then
		return
	end
	local h = Game.root(player)
	if not h or World.safeAt(h.Position) or World.arenaAt(h.Position) then
		return
	end
	local f = Util.fight(d, kind)
	local hitAny = false
	for _, other in Players:GetPlayers() do
		local oh = other ~= player and Game.root(other)
		local hum = oh and oh.Parent:FindFirstChildOfClass("Humanoid")
		local ost = Game.state[other]
		if oh and hum and hum.Health > 0 and ost and not ost.duel and not World.safeAt(oh.Position) and not World.arenaAt(oh.Position) then
			local off = oh.Position - h.Position
			local flat = off * Vector3.new(1, 0, 1)
			if off.Magnitude < f.reach and flat.Magnitude > 0.1 and h.CFrame.LookVector:Dot(flat.Unit) > 0.2 then
				hitAny = true
				local dmg, blocked, broke = Combat.resolve(d, kind, finisher, other, h.Position)
				hum:TakeDamage(dmg)
				Combat.feedback(player, other, oh.Position, dmg, blocked, broke, d, kind, finisher, h.Position)
				if hum.Health <= 0 then
					Game.notify(player, "You knocked out " .. other.DisplayName .. "!", "good")
					Game.notify(other, player.DisplayName .. " knocked you out. The plaza in the middle of each island is safe.", "info")
				end
			end
		end
	end
	if hitAny then
		Combat.used(player)
	end
end)

return Combat
