-- Shared helpers: number formatting and every multiplier, computed identically on server and client so the
-- UI can show the exact numbers the server will pay out.
local Config = require(script.Parent.Config)

local Util = {}

local SUFFIX = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }
function Util.fmt(n: number): string
	if n == math.huge then
		return "INF"
	end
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

function Util.time(secs: number): string
	secs = math.max(0, math.floor(secs))
	if secs >= 3600 then
		return ("%dh %02dm"):format(secs // 3600, secs % 3600 // 60)
	end
	return ("%d:%02d"):format(secs // 60, secs % 60)
end

function Util.byId(list, id)
	for _, v in list do
		if v.id == id then
			return v
		end
	end
	return nil
end

-- ===== passes / premium (flags are filled in by the server into data.flags)
function Util.has(data, flag: string): boolean
	return data.flags ~= nil and data.flags[flag] == true
end

-- ===== elements
function Util.elementSum(data, field: string): number
	local n = 0
	for id in data.elements do
		n += Config.elements[id] and Config.elements[id][field] or 0
	end
	return n
end
function Util.elementMult(data): number
	local m = 1
	for id in data.elements do
		m *= Config.elements[id] and Config.elements[id].mult or 1
	end
	return m
end
function Util.elementCount(data): number
	local n = 0
	for _ in data.elements do
		n += 1
	end
	return n
end
function Util.hasElementPerk(data, field: string): boolean
	for id in data.elements do
		if Config.elements[id] and Config.elements[id][field] then
			return true
		end
	end
	return false
end

-- 0 = none matched, up to 3 when blade, style and aura share an element (Elemental Harmony)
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

-- ===== pets
function Util.petPower(pet): number
	local def = Config.petById[pet.id]
	if not def then
		return 0
	end
	return def.boost * Config.EVOS[pet.evo or 0].mult * (1 + ((pet.lvl or 1) - 1) * 0.02)
end
function Util.petBoost(data): number
	local total = 0
	for _, uid in data.equipped do
		for _, p in data.pets do
			if p.uid == uid then
				total += Util.petPower(p)
			end
		end
	end
	if Util.hasElementPerk(data, "petMult") then
		total *= 2
	end
	return total
end
function Util.petSlots(data): number
	local n = Config.PET_SLOTS + Util.elementSum(data, "slots")
	if Util.has(data, "premium") then
		n += Config.PREMIUM.slots
	end
	if Util.has(data, "petslots") then
		n += 2
	end
	if Util.has(data, "petslots2") then
		n += 3
	end
	return n
end
function Util.petStorage(data): number
	return Config.PET_STORAGE + Util.elementSum(data, "storage")
end

-- ===== the global multiplier: rank, elements, pets, aura, harmony, premium. Applies to Might per swing,
-- Chi per strike and belt capacity.
function Util.G(data): number
	local m = Config.ranks[data.rank].mult * Util.elementMult(data) * (1 + Util.petBoost(data))
	local au = data.aura and Util.byId(Config.auras, data.aura)
	if au then
		m *= 1 + au.bonus
	end
	m *= 1 + Util.harmony(data) * 0.2
	if Util.has(data, "premium") then
		m *= Config.PREMIUM.mult
	end
	m *= 1 + Util.friendBoost(data)
	return m
end

-- ===== daily quests. data.quests = { { id, base, claimed } } for the day data.questDay.
function Util.questDef(id: string)
	return Util.byId(Config.quests, id)
end
function Util.questProgress(data, q): (number, number)
	local def = Util.questDef(q.id)
	if not def then
		return 0, 1
	end
	return math.clamp(((data.stats and data.stats[def.stat]) or 0) - (q.base or 0), 0, def.goal), def.goal
end
-- the bonus for finishing all of today's quests: which day of the 7 day track it is, and whether it is ready
function Util.questBonusState(data, nowSecs: number)
	local today = nowSecs // 86400
	local claimedToday = (data.questLast or 0) == today
	local chain = ((data.questLast or 0) == today - 1 or claimedToday) and (data.questStreak or 0) or 0
	local nextStreak = claimedToday and chain or chain + 1
	local all = (data.questDay or 0) == today and #(data.quests or {}) > 0
	for _, q in data.quests or {} do
		local p, g = Util.questProgress(data, q)
		if p < g then
			all = false
		end
	end
	return {
		streak = chain, day = (nextStreak - 1) % #Config.questBonus + 1,
		claimed = claimedToday, ready = all and not claimedToday,
	}
end

-- Friend Boost: the server sets data.friendsOn to the number of Roblox friends in the same server
function Util.friendBoost(data): number
	return math.min(tonumber(data.friendsOn) or 0, Config.FRIEND_MAX) * Config.FRIEND_BOOST
end

function Util.cap(data): number
	if Util.has(data, "infbelt") then
		return math.huge
	end
	local belt = Util.byId(Config.belts, data.belt)
	return math.floor((belt and belt.cap or 250) * Util.G(data))
end

-- per-strike multiplier on top of G: training ring, combo (0..1 doubles), Dual Flow
function Util.strikeMult(data, ringMult: number?, combo: number?, flow: boolean?): number
	local ring = ringMult or 1
	if ring > 1 and data.kskills.serenity then
		ring *= 2
	end
	local m = ring * (1 + (combo or 0))
	if flow then
		m *= 1.5
	end
	return m
end

function Util.mightGain(data, ringMult, combo, flow): number
	local sw = Util.byId(Config.swords, data.sword)
	return (sw and sw.might or 1) * Util.G(data) * Util.strikeMult(data, ringMult, combo, flow) * Config.PROGRESSION
end

function Util.styleLevel(data, styleId: string): number
	local xp = data.styleXp[styleId] or 0
	local lvl = 0
	while lvl < Config.STYLE_MASTERY_MAX and xp >= Config.masteryNeed(lvl + 1) do
		lvl += 1
	end
	return lvl
end

function Util.masteryTotal(data): number
	local n = 0
	for id in data.styleXp do
		n += Util.styleLevel(data, id)
	end
	return n
end
-- an earned aura's requirement: nil when it is a bought aura, else met?, text
function Util.auraEarned(data, def)
	if def.rank then
		return data.rank >= def.rank, "Reach rank " .. def.rank .. " (" .. Config.ranks[def.rank].name .. ")"
	elseif def.mastery then
		return Util.masteryTotal(data) >= def.mastery, "Earn " .. def.mastery .. " Kung Fu mastery levels (you have " .. Util.masteryTotal(data) .. ")"
	end
	return nil
end

function Util.chiGain(data, ringMult, combo, flow): number
	local st = Util.byId(Config.styles, data.style)
	local m = (st and st.chi or 1) * Util.G(data) * Util.strikeMult(data, ringMult, combo, flow) * Config.PROGRESSION
	m *= 1 + Util.styleLevel(data, data.style) * 0.1
	if data.kskills.harmony then
		m *= 2
	end
	if Util.has(data, "x2chi") then
		m *= 2
	end
	if (data.boosts.chi or 0) > os.time() then
		m *= 2
	end
	return m
end

function Util.starGain(data, ringMult): number
	local star = Config.stars[data.star or 0]
	return star and Util.mightGain(data, ringMult, 0, false) * star.share or 0
end

-- Coins per point of Might sold
function Util.sellMult(data): number
	local m = 1
	if Util.hasElementPerk(data, "sellMult") then
		m *= 2
	end
	if data.kskills.greed then
		m *= 2
	end
	if Util.has(data, "x2coins") then
		m *= 2
	end
	if (data.boosts.coins or 0) > os.time() then
		m *= 2
	end
	return m
end

-- "income": what one plain strike is worth right now; chests, wheel and orbs scale from it
function Util.income(data): number
	return Util.mightGain(data, 1, 0, false) * Util.sellMult(data)
end
function Util.chiIncome(data): number
	return Util.chiGain(data, 1, 0, false)
end

-- ===== prices
function Util.swordPrice(data, def): number
	return math.floor(def.price * (1 - Util.elementSum(data, "swordDiscount")))
end
function Util.rankPrice(data, rankIndex: number): number
	local r = Config.ranks[rankIndex]
	if not r then
		return math.huge
	end
	local cut = Util.elementSum(data, "rankDiscount") + Util.elementCount(data) * Config.ELEMENT_RANK_CUT
	return math.floor(r.cost * (1 - math.min(0.35, cut)))
end
function Util.clonePrice(data, pet): number
	local def = Config.petById[pet.id]
	return math.floor(Config.cloneCost(def, pet.evo or 0) * (1 - Util.elementSum(data, "cloneDiscount")))
end
function Util.chestEvery(data, chest): number
	return math.floor(chest.every * (1 - Util.elementSum(data, "chestSpeed")))
end
function Util.maxCps(data): number
	return Config.MAX_CPS + Util.elementSum(data, "cps")
end

-- daily rewards calendar: which day comes next, whether it can be claimed now, and whether a missed day
-- broke the streak (lost = the day a restore would bring back)
function Util.dailyState(data, nowSecs: number)
	local today = nowSecs // 86400
	local day, last = data.dailyDay or 0, data.dailyLast or 0
	local nextDay = day % #Config.daily + 1
	if last == today then
		return { next = nextDay, canClaim = false, broken = false }
	elseif day == 0 or last == today - 1 or nextDay == 1 then
		return { next = nextDay, canClaim = true, broken = false }
	end
	return { next = 1, canClaim = true, broken = true, lost = nextDay }
end

function Util.petName(pet): string
	local def = Config.petById[pet.id]
	local evo = Config.EVOS[pet.evo or 0]
	return (evo.name ~= "" and (evo.name .. " ") or "") .. (def and def.name or "?")
end

return Util
