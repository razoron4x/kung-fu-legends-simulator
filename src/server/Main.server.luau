local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local R = require(Shared.Remotes)

local World = require(script.Parent.World)
local Game = require(script.Parent.Game)
local Data = require(script.Parent.Data)
require(script.Parent.Trade)
local Events = require(script.Parent.Events)

World.build()
Events.start()

-- portals: touching a gate sends you to that island if your rank allows
local last: { [Player]: number } = {}
for _, gate in workspace.World:GetDescendants() do
	if gate:IsA("BasePart") and gate.Name == "Gate" then
		gate.CanTouch = true
		gate.Touched:Connect(function(hit)
			local p = Players:GetPlayerFromCharacter(hit.Parent)
			if not p or (last[p] and os.clock() - last[p] < 3) then
				return
			end
			last[p] = os.clock()
			local ok, msg = Game.teleport(p, gate:GetAttribute("To"))
			if not ok then
				Game.notify(p, msg, "bad")
			end
		end)
	end
end

Players.PlayerAdded:Connect(function(p)
	Game.join(p)
end)
Players.PlayerRemoving:Connect(function(p)
	last[p] = nil
	Game.leave(p)
end)
for _, p in Players:GetPlayers() do
	task.spawn(Game.join, p)
end

-- ===== /demo commands (creator or Studio only). Each one sets the stage and tells the client to film it.
local function isAdmin(p: Player)
	return RunService:IsStudio() or p.UserId == game.CreatorId
end

local function pickFrom(list, arg, fallback)
	if arg then
		local n = tonumber(arg)
		if n and list[n] then
			return list[n]
		end
		for _, v in list do
			if v.id == arg then
				return v
			end
		end
	end
	return list[fallback or #list]
end

local demos = {}
function demos.sword(p, d, arg)
	local s = pickFrom(Config.swords, arg)
	d.swords[s.id] = true
	d.sword = s.id
	return { s.id }
end
function demos.fist(p, d, arg)
	local s = pickFrom(Config.styles, arg)
	d.styles[s.id] = true
	d.style = s.id
	return { s.id }
end
function demos.aura(p, d, arg)
	local s = pickFrom(Config.auras, arg)
	d.auras[s.id] = true
	d.aura = s.id
	return { s.id }
end
function demos.pet(p, d, arg)
	local pet = pickFrom(Config.pets, arg)
	local uid = Game.addPet(d, pet.id)
	d.equipped = { uid }
	return { pet.id }
end
function demos.pets(p, d)
	d.equipped = {}
	for _, pet in Config.pets do
		table.insert(d.equipped, Game.addPet(d, pet.id))
		if #d.equipped >= Util.petSlots(d) then
			break
		end
	end
	return {}
end
function demos.island(p, d, arg)
	local n = math.clamp(tonumber(arg) or 1, 1, #Config.islands)
	d.rank = math.max(d.rank, Config.islands[n].rank)
	Game.teleport(p, n, true)
	return { n }
end
function demos.rank(p, d)
	local nr = math.min(#Config.ranks, d.rank + 1)
	d.rank = nr
	R.Fx:FireAllClients("rankup", p, Config.ranks[nr].name, nr)
	return { nr }
end
function demos.hatch(p, d, arg)
	local egg = Config.eggById[arg or "meadow"] or Config.eggs[1]
	Game.hatch(p, d, egg)
	return {}
end
function demos.boss(p, d, arg)
	local n = tonumber(arg) or 1
	d.rank = math.max(d.rank, Config.islands[n].rank)
	Game.teleport(p, n, true)
	Events.spawnBoss(n)
	return { n }
end
function demos.orbs(p, d, arg)
	local n = tonumber(arg) or 1
	Game.teleport(p, n, true)
	Events.orbs(n)
	return { n }
end
function demos.max(p, d)
	d.coins, d.chi, d.mastery = 1e12, 1e12, math.max(d.mastery, 1e7)
	return {}
end
function demos.combo(p, d) return {} end
function demos.trade(p, d) return {} end
function demos.ui(p, d, arg) return { arg } end
function demos.clip(p, d) return {} end
function demos.intro(p, d) return {} end

local function handle(p: Player, msg: string)
	local args = string.split(msg, " ")
	if string.lower(args[1] or "") ~= "/demo" then
		return
	end
	if not isAdmin(p) then
		return
	end
	local what = string.lower(args[2] or "")
	local fn = demos[what]
	local d = Data.get(p)
	if not fn or not d then
		Game.notify(p, "/demo sword|fist|aura|pet|pets|island|rank|hatch|boss|orbs|combo|trade|ui|clip|intro|max [arg]", "info")
		return
	end
	local out = fn(p, d, args[3])
	Game.sync(p)
	R.Demo:FireClient(p, what, out)
end

-- Studio automation hook: setting Workspace attribute DemoCmd runs a /demo command as the first player
if RunService:IsStudio() then
	workspace:GetAttributeChangedSignal("DemoCmd"):Connect(function()
		local p = Players:GetPlayers()[1]
		local cmd = workspace:GetAttribute("DemoCmd")
		if p and cmd and cmd ~= "" then
			handle(p, cmd)
		end
	end)
end

Players.PlayerAdded:Connect(function(p)
	p.Chatted:Connect(function(m)
		handle(p, m)
	end)
end)
for _, p in Players:GetPlayers() do
	p.Chatted:Connect(function(m)
		handle(p, m)
	end)
end
