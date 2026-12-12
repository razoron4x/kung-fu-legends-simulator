-- Shared helpers: number formatting, multipliers (computed identically on server and client so the HUD
-- can show the exact numbers the server will pay out), remotes.
local Config = require(script.Parent.Config)

local Util = {}

local SUFFIX = { "", "K", "M", "B", "T", "Qa", "Qi" }
function Util.fmt(n: number): string
	n = math.floor(n or 0)
	if n < 10000 then
		return (tostring(n):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
	end
	local i = 1
	local v = n
	while v >= 1000 and i < #SUFFIX do
		v /= 1000
		i += 1
	end
	local s = string.format(v >= 100 and "%.0f" or v >= 10 and "%.1f" or "%.2f", v)
	if s:find("%.") then
		s = s:gsub("0+$", ""):gsub("%.$", "")
	end
	return s .. SUFFIX[i]
end

function Util.rankIndexFor(mastery: number): number
	local idx = 1
	for i, r in Config.ranks do
		if mastery >= r.need then
			idx = i
		end
	end
	return idx
end

function Util.byId(list, id)
	for _, v in list do
		if v.id == id then
			return v
		end
	end
	return nil
end

-- 0 = none matched, up to 3 when blade, style and aura share an element
function Util.harmony(data): number
	local sw = Util.byId(Config.swords, data.sword)
	local st = Util.byId(Config.styles, data.style)
	local au = data.aura and Util.byId(Config.auras, data.aura)
	local n = 0
	if sw and st and sw.element == st.element then
		n += 1
	end
	if au and sw and au.element == sw.element then
		n += 1
	end
	if au and st and au.element == st.element then
		n += 1
	end
	return n
end

function Util.petBoost(data): number
	local total = 0
	for _, uid in data.equipped do
		for _, p in data.pets do
			if p.uid == uid then
				total += (Config.petById[p.id] and Config.petById[p.id].boost or 0)
			end
		end
	end
	return total
end

function Util.petSlots(data): number
	return math.min(6, Config.PET_SLOTS + math.floor(data.rebirths / 2))
end

function Util.rebirthMult(data): number
	return 1 + data.rebirths * 0.5
end

-- Multiplier from everything except the weapon itself. combo: 0..1 (fills as you chain strikes),
-- flow: true if you alternated blade/fist in the last second (Dual Flow, improvement #3)
function Util.common(data, islandMult: number, combo: number, flow: boolean): number
	local m = Util.rebirthMult(data) * (islandMult or 1)
	m *= 1 + (1 * (combo or 0))
	if flow then
		m *= 1.5
	end
	m *= 1 + Util.harmony(data) * 0.2
	local au = data.aura and Util.byId(Config.auras, data.aura)
	if au then
		m *= 1 + au.bonus
	end
	return m
end

function Util.coinGain(data, islandMult, combo, flow): number
	local sw = Util.byId(Config.swords, data.sword)
	return (sw and sw.mult or 1) * Util.common(data, islandMult, combo, flow)
end

function Util.chiGain(data, islandMult, combo, flow): number
	local st = Util.byId(Config.styles, data.style)
	return (st and st.mult or 1) * Util.common(data, islandMult, combo, flow) * (1 + Util.petBoost(data)) * 0.6
end

return Util

