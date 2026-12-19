-- Remotes are created on the server and awaited by the client.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local EVENTS = { "Train", "Fx", "Sync", "Notify", "Demo", "TradeSync", "Combo", "Hatch", "AirJump", "Block" }
local FUNCS = { "Do" }

local folder
if RunService:IsServer() then
	folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for _, n in EVENTS do
		Instance.new("RemoteEvent", folder).Name = n
	end
	for _, n in FUNCS do
		Instance.new("RemoteFunction", folder).Name = n
	end
	folder.Parent = ReplicatedStorage
else
	folder = ReplicatedStorage:WaitForChild("Remotes")
end

local R = {}
for _, n in EVENTS do
	R[n] = folder:WaitForChild(n)
end
for _, n in FUNCS do
	R[n] = folder:WaitForChild(n)
end
return R
