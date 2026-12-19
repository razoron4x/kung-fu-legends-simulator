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
require(script.Parent.Combat)
require(script.Parent.Social)
require(script.Parent.Friends)
local Events = require(script.Parent.Events)
local Boards = require(script.Parent.Boards)

World.build()
Events.start()
Boards.start()

Players.PlayerAdded:Connect(function(p)
	Game.join(p)
end)
Players.PlayerRemoving:Connect(function(p)
	Game.leave(p)
end)
for _, p in Players:GetPlayers() do
	task.spawn(Game.join, p)
end

-- ===== /demo commands (creator or Studio only). Each one sets the stage for one feature and tells the
-- client to film it.
local function isAdmin(p: Player)
	-- test commands only work inside Roblox Studio; in the live game nobody can run them
	return RunService:IsStudio()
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

local function findAll(d)
	for id in Config.islands do
		d.found[tostring(id)] = true
	end
end

local demos = {}
function demos.sword(p, d, arg)
	local s = pickFrom(Config.swords, arg)
	d.swords[s.id] = true
	d.sword = s.id
	return { s.id }
end
function demos.belt(p, d, arg)
	local s = pickFrom(Config.belts, arg)
	d.belts[s.id] = true
	d.belt = s.id
	return { s.id }
end
function demos.star(p, d, arg)
	d.star = math.clamp(tonumber(arg) or #Config.stars, 1, #Config.stars)
	return { d.star }
end
function demos.fist(p, d, arg)
	local s = pickFrom(Config.styles, arg)
	d.styles[s.id] = true
	d.style = s.id
	return { s.id }
end
demos.style = demos.fist
function demos.aura(p, d, arg)
	if arg == "none" then
		d.aura = nil
		return { "none" }
	end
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
	for i = #Config.pets, 1, -1 do
		table.insert(d.equipped, Game.addPet(d, Config.pets[i].id, (i % 4)))
		if #d.equipped >= Util.petSlots(d) then
			break
		end
	end
	return {}
end
function demos.evolve(p, d, arg)
	local pet = pickFrom(Config.pets, arg, 3)
	local uid
	for _ = 1, Config.EVOLVE_COUNT do
		uid = Game.addPet(d, pet.id)
	end
	Game.actions.evolve(p, d, uid)
	return { pet.id }
end
function demos.clone(p, d)
	d.gems += 5000
	if #d.pets == 0 then
		Game.addPet(d, "kitsu")
	end
	Game.actions.clone(p, d, d.pets[#d.pets].uid)
	return {}
end
function demos.island(p, d, arg)
	local n = math.clamp(tonumber(arg) or 1, 1, #Config.islands)
	d.rank = math.max(d.rank, Config.islands[n].rank)
	findAll(d)
	Game.teleport(p, n, true)
	return { n }
end
function demos.climb(p, d, arg)
	local n = math.clamp(tonumber(arg) or 1, 1, #Config.islands - 1)
	local a, b = Config.islands[n], Config.islands[n + 1]
	d.rank = math.max(d.rank, b.rank)
	d.skills.jump = math.max(d.skills.jump, b.jumps)
	findAll(d)
	Game.teleport(p, n, true)
	local dir = Vector3.new(1, 0, 0) -- the Sky Path gate stands on the east rim
	local c = p.Character
	if c then
		c:PivotTo(CFrame.lookAt(a.pos + dir * (a.r - 26) + Vector3.new(0, 5, 0), a.pos + dir * 200 + Vector3.new(0, 5, 0)))
	end
	return { n }
end
function demos.rank(p, d)
	local nr = math.min(#Config.ranks, d.rank + 1)
	d.rank = nr
	R.Fx:FireAllClients("rankup", p, Config.ranks[nr].name, nr)
	return { nr }
end
function demos.element(p, d, arg)
	local id = Config.elements[arg or ""] and arg or nil
	if not id then
		for _, e in Config.elementOrder do
			if not d.elements[e] then
				id = e
				break
			end
		end
	end
	if id then
		d.elements[id] = true
		R.Fx:FireAllClients("element", p, id)
	end
	return { id }
end
function demos.hatch(p, d, arg)
	local egg = Config.eggById[arg or "meadow"] or Config.eggs[1]
	Game.hatch(p, d, egg)
	return {}
end
function demos.boss(p, d, arg)
	if arg == "high" or arg == "low" then
		Events.spawnBoss(arg)
		Game.actions.arena_tp(p, d, arg == "high" and 2 or 0)
		return { 1 }
	end
	local n = math.clamp(tonumber(arg) or d.island, 1, #Config.islands)
	findAll(d)
	d.rank = math.max(d.rank, Config.islands[n].rank)
	Game.teleport(p, n, true)
	Events.spawnBoss(n)
	return { n }
end
function demos.orbs(p, d, arg)
	local n = math.clamp(tonumber(arg) or d.island, 1, #Config.islands)
	Events.orbs(n)
	return { n }
end
function demos.sell(p, d)
	d.might = Util.cap(d)
	Game.sell(p, d)
	return {}
end
function demos.chest(p, d, arg)
	local chest = Config.chestById[arg or "daily"] or Config.chests[1]
	d.chests[chest.id] = 0
	d.island = chest.island
	if chest.path then
		d.path = chest.path
	end
	local _, msg = Game.actions.chest(p, d, chest.id)
	Game.notify(p, tostring(msg), "good")
	return { chest.id }
end
function demos.wheel(p, d)
	d.extraSpins += 3
	return {}
end
function demos.karma(p, d, arg)
	d.path = arg == "dark" and "dark" or "light"
	d.karma += 500
	d.souls += 200
	return { d.path }
end
function demos.duel(p, d)
	Game.actions.duel_npc(p, d)
	return {}
end
function demos.skills(p, d)
	d.skills.jump, d.skills.speed = Config.skills.jump.max, Config.skills.speed.max
	Game.applyHumanoid(p)
	return {}
end
function demos.pass(p, d, arg)
	if arg then
		d.testFlags[arg] = not d.testFlags[arg]
		Game.refreshFlags(p, d)
	end
	return { arg }
end
function demos.auto(p, d)
	d.auto += 900
	return {}
end
function demos.max(p, d)
	d.coins, d.chi, d.gems, d.souls = 1e15, 1e15, 100000, 5000
	d.skills.jump = Config.skills.jump.max
	findAll(d)
	return {}
end
function demos.skin(p, d, arg)
	if arg == "none" then
		d.skin = nil
		return { "none" }
	end
	local s = pickFrom(Config.skins, arg)
	d.skins[s.id] = true
	d.skin = s.id
	return { s.id }
end
function demos.clothes(p, d) return {} end
function demos.coins(p, d, arg)
	d.coins = tonumber(arg) or 1e18
	return { d.coins }
end
function demos.reset(p, d)
	local fresh = Data.reset(p)
	Game.refreshFlags(p, fresh)
	Game.teleport(p, 1, true)
	return {}
end
function demos.away(p, d, arg)
	Game.offline(p, d, (tonumber(arg) or 90) * 60)
	return {}
end
function demos.combo(p, d) return {} end
function demos.trade(p, d) return {} end
function demos.boards(p, d) return {} end
function demos.ui(p, d, arg) return { arg } end
function demos.clip(p, d) return {} end
function demos.intro(p, d) return {} end
-- /demo cam dist,height,angle,secs : hold the camera on the player (for looking at gear and effects)
function demos.cam(p, d, arg) return { arg } end

local LIST = "/demo sword|belt|star|fist|aura|pet|pets|evolve|clone|island|climb|rank|element|hatch|boss|orbs|sell|chest|wheel|karma|duel|skills|pass|auto|boards|trade|combo|ui|clip|cam|away|intro|max|reset [arg]"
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
		Game.notify(p, LIST, "info")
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
	-- Studio test readout: what the first player owns, for checking that purchases grant their items
	local dump = Instance.new("BindableFunction")
	dump.Name = "DemoDump"
	dump.OnInvoke = function()
		local p = Players:GetPlayers()[1]
		local d = p and Data.get(p)
		if not d then
			return "no data"
		end
		local flags, skins, pets = {}, {}, 0
		for k, v in d.flags or {} do
			if v then
				table.insert(flags, k)
			end
		end
		for k in d.skins or {} do
			table.insert(skins, k)
		end
		for _ in d.pets or {} do
			pets += 1
		end
		table.sort(flags)
		table.sort(skins)
		return string.format("gems=%s coins=%s chi=%s auto=%s pets=%d skin=%s skins=[%s] dailyLast=%s flags=[%s]", tostring(d.gems), tostring(d.coins), tostring(d.chi), tostring(d.auto), pets, tostring(d.skin), table.concat(skins, ","), tostring(d.dailyLast), table.concat(flags, ","))
	end
	dump.Parent = game:GetService("ServerStorage")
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
