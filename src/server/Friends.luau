-- Friend Boost: every Roblox friend in the same server gives +FRIEND_BOOST to Might, Chi and belt size, up to
-- FRIEND_MAX friends. The count lives on the player's data (friendsOn, recounted on every join) so Util.G sees it
-- on the server and the client alike, and as a "friends" attribute for the HUD pill.
local Players = game:GetService("Players")

local Data = require(script.Parent.Data)
local Game = require(script.Parent.Game)

local Friends = {}
local links: { [Player]: { [Player]: boolean } } = {}

local function isFriend(a: Player, b: Player): boolean
	local ok, res = pcall(function()
		return a:IsFriendsWith(b.UserId)
	end)
	return ok and res == true
end

local function recount(p: Player)
	local n = 0
	for other in links[p] or {} do
		if other.Parent then
			n += 1
		end
	end
	p:SetAttribute("friends", n)
	local d = Data.get(p)
	if d and d.friendsOn ~= n then
		d.friendsOn = n
		Game.sync(p)
	end
end

local function added(p: Player)
	links[p] = links[p] or {}
	for _, other in Players:GetPlayers() do
		if other ~= p and isFriend(p, other) then
			links[p][other] = true
			links[other] = links[other] or {}
			links[other][p] = true
			recount(other)
		end
	end
	-- the profile may still be loading; count again once it is there
	for _ = 1, 20 do
		if Data.get(p) or not p.Parent then
			break
		end
		task.wait(0.5)
	end
	recount(p)
end

local function removing(p: Player)
	for other in links[p] or {} do
		if links[other] then
			links[other][p] = nil
			recount(other)
		end
	end
	links[p] = nil
end

Players.PlayerAdded:Connect(added)
Players.PlayerRemoving:Connect(removing)
for _, p in Players:GetPlayers() do
	task.spawn(added, p)
end

function Friends.count(p: Player): number
	return p:GetAttribute("friends") or 0
end

return Friends
