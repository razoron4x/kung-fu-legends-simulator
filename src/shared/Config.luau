-- Kung Fu Legends Simulator: all game data in one place.
-- Loop: swing a blade for Might (held up to your belt's cap), sell Might for Coins, spend Coins on blades,
-- belts, skills and ranks. Train Kung Fu for Chi, spend Chi on styles, pet eggs and auras. Ranking up
-- multiplies everything and resets blades, belts and island access.
local C = Color3.fromRGB
local Config = {}

Config.TITLE = "Kung Fu Legends Simulator"
Config.VERSION = "Launch drop"
Config.SAVE_KEY = "KungFuLegends_v2"
Config.MAX_CPS = 7 -- server cap on strikes per second per player
Config.RELOCK_ISLANDS = true -- ranking up sends you back to the first island (Permanent Islands pass skips this)
Config.GROUP_ID = 0 -- set to the Roblox group id to enable the group chest and the group reward.
-- While it is 0 there is no group: the Group Chest becomes an ordinary Bonus Daily Chest and every
-- JOIN GROUP button and group chat tip is hidden. Setting the id turns all of it back on.
Config.GROUP_REWARD = { gems = 500, coinScale = 600, chiScale = 600 } -- one time, for joining the group
Config.LIKE_GOAL = "1K" -- shown in game: "a new code drops at <goal> likes"
Config.SUPPORT_CHAT_EVERY = 480 -- seconds between the like / favorite / group reminders in chat

-- ===== elements. Claimed at the Altar of Elements once your rank is high enough; perks are permanent.
Config.elements = {
	wind = { name = "Wind", c1 = C(150, 255, 200), c2 = C(235, 255, 245), rank = 3, mult = 2, swordDiscount = 0.1, perks = { "x2 everything", "Blades 10% cheaper" } },
	fire = { name = "Fire", c1 = C(255, 120, 40), c2 = C(255, 214, 80), rank = 5, mult = 3, slots = 1, rankDiscount = 0.1, chestSpeed = 0.25, perks = { "x3 everything", "+1 pet slot", "Ranks 10% cheaper", "Chests 25% faster" } },
	water = { name = "Water", c1 = C(60, 170, 255), c2 = C(170, 245, 255), rank = 7, mult = 3, hatchEvo = 1, cloneDiscount = 0.25, perks = { "x3 everything", "Hatched pets start Radiant", "Cloning 25% cheaper" } },
	earth = { name = "Earth", c1 = C(120, 200, 80), c2 = C(220, 190, 110), rank = 10, mult = 4, slots = 1, storage = 15, perks = { "x4 everything", "+1 pet slot", "+15 pet storage" } },
	lightning = { name = "Storm", c1 = C(190, 130, 255), c2 = C(255, 255, 140), rank = 13, mult = 5, cps = 2, doubleHatch = true, perks = { "x5 everything", "Strike 25% faster", "Hatch two of every pet" } },
	spirit = { name = "Spirit", c1 = C(255, 110, 200), c2 = C(255, 235, 170), rank = 16, mult = 5, slots = 1, petMult = 2, sellMult = 2, storage = 25, perks = { "x5 everything", "+1 pet slot", "x2 pet power", "x2 Coins when selling" } },
	cosmic = { name = "Cosmic", c1 = C(140, 120, 255), c2 = C(140, 255, 245), rank = 19, mult = 6, slots = 1, storage = 30, cloneDiscount = 0.25, chestSpeed = 0.2, perks = { "x6 everything", "+1 pet slot", "+30 pet storage", "Cloning 25% cheaper", "Chests 20% faster" } },
	-- v34: two late elements for the Golden Lotus Heaven era
	void = { name = "Void", c1 = C(90, 40, 170), c2 = C(255, 80, 170), rank = 21, mult = 4, cps = 1, storage = 40, swordDiscount = 0.1, perks = { "x4 everything", "Strike faster", "+40 pet storage", "Blades 10% cheaper" } },
	solar = { name = "Solar", c1 = C(255, 196, 60), c2 = C(255, 250, 215), rank = 24, mult = 5, storage = 40, chestSpeed = 0.15, rankDiscount = 0.05, perks = { "x5 everything", "+40 pet storage", "Chests 15% faster", "Ranks 5% cheaper" } },
}
Config.elementOrder = { "wind", "fire", "water", "earth", "lightning", "spirit", "cosmic", "void", "solar" }
Config.ELEMENT_RANK_CUT = 0.03 -- each claimed element makes ranks this much cheaper

Config.rarity = {
	{ name = "Common", color = C(214, 222, 240) },
	{ name = "Uncommon", color = C(92, 232, 110) },
	{ name = "Rare", color = C(64, 170, 255) },
	{ name = "Epic", color = C(196, 92, 255) },
	{ name = "Legendary", color = C(255, 196, 44) },
	{ name = "Mythic", color = C(255, 70, 110) },
	{ name = "Ultra Mythic", color = C(80, 255, 235) },
	{ name = "Divine", color = C(255, 120, 245) },
	{ name = "Transcendent", color = C(255, 214, 90) }, -- v34: Golden Lotus Heaven's top tier
}

-- ===== ranks: bought with Coins. mult multiplies Might, Chi and belt capacity.
local RANK_NAMES = {
	"Initiate", "Novice", "Disciple", "Adept", "Striker", "Warrior", "Shadowhand", "Blade Dancer", "Stormfist", "Sage",
	"Master", "Grandmaster", "Elder", "Mythic", "Ascendant", "Celestial", "Demon Slayer", "Dragon Lord", "Immortal",
	"Kung Fu God", "Eternal Dragon", "Void Emperor", "Supreme Sensei", "Titan of Chi", "Legend of Legends",
}
Config.ranks = {}
for i, name in RANK_NAMES do
	-- from the 3rd temple on, progression slows: every rank past 3 costs 1.4x more than the one before the 7.5x base curve
	-- (income stacks rank, pets, training and aura multipliers, so rank-ups need steeper scaling)
	-- v34: past rank 8 each rank costs a further 1.5x more and its multiplier grows only 1.05x
	-- (elements, pets and auras carry late power; sim target ~2.7h island 5->6, ~4.5h island 6->7)
	Config.ranks[i] = {
		name = name,
		cost = i == 1 and 0 or math.floor(750000 * 7.5 ^ (i - 2) * (i > 3 and 1.4 ^ (i - 3) or 1) * (i > 8 and 1.5 ^ (i - 8) or 1)),
		mult = i == 1 and 1 or math.floor(1.6 ^ (math.min(i, 8) - 1) * 1.05 ^ math.max(0, i - 8) * 10 + 0.5) / 10,
	}
end

-- ===== islands: a tower of floating islands joined by parkour climbs. ring = training ring multiplier.
-- v26: the islands are stacked straight up over the first one; the climbing clouds ring the tower (World.skyPaths).
-- Fall off and you drop back down towards the first island.
Config.islands = {
	{ id = 1, name = "Lantern Meadow", rank = 1, jumps = 1, ring = 1.5, element = "wind", accent = C(255, 120, 90), pos = Vector3.new(-38, 300, 12), blurb = "Where every path begins." },
	{ id = 2, name = "Volcano Dojo", rank = 2, jumps = 2, ring = 3, element = "fire", accent = C(255, 140, 40), pos = Vector3.new(-38, 490, 12), blurb = "Anvils that never cool." },
	{ id = 3, name = "Ice Mountain Temple", rank = 3, jumps = 3, ring = 6, element = "water", accent = C(110, 200, 255), pos = Vector3.new(-38, 720, 12), blurb = "Silent bells, patient monks." },
	{ id = 4, name = "Thunder Tower", rank = 5, jumps = 4, ring = 12, element = "lightning", accent = C(210, 160, 255), pos = Vector3.new(-38, 1332, 12), blurb = "Storms circle the tower." },
	{ id = 5, name = "Shadow Demon Palace", rank = 7, jumps = 5, ring = 25, element = "spirit", accent = C(255, 90, 200), pos = Vector3.new(-38, 2337, 12), blurb = "Where demons kneel." },
	{ id = 6, name = "Moonwell Sanctum", rank = 10, jumps = 6, ring = 50, element = "cosmic", accent = C(170, 120, 255), pos = Vector3.new(-38, 3845, 12), blurb = "Where starlight pools in ancient stone." },
	-- v34: 1.5x the Moonwell climb again (2262 studs up), x7 Jump
	{ id = 7, name = "Golden Lotus Heaven", rank = 13, jumps = 7, ring = 100, element = "solar", accent = C(255, 200, 70), pos = Vector3.new(-38, 6107, 12), blurb = "The sun's own garden, above every cloud." },
}
Config.SAFE_RADIUS = 50 -- the plaza in the middle of every island is a safe zone; the rest is open for sparring
for _, isl in Config.islands do
	isl.r = isl.id == 1 and 190 or 105 -- island radius; the first island is the big hub
	isl.mult = isl.ring
end
-- the home island is not a plain circle: extra land bulges out of the main disc. { angle, distance, radius }
Config.islands[1].lobes = {
	{ math.pi, 210, 125 }, -- the waterfall mountain
	{ math.pi / 2, 150, 95 }, -- behind the Temple of Legends
	{ 3.95, 150, 80 },
	{ 4.71, 165, 85 },
	{ 0.95, 150, 75 },
}
Config.SECRET_RING = 4 -- the hidden training spot behind the waterfall
-- boss arena: a platform beside the home island, reached by the pads in the plaza or over the bridge
Config.ARENAS = {
	low = { name = "Guardian Isle", angle = 2.4, dist = 300, r = 56, pad = 3.05, col = C(255, 120, 90) },
	high = { name = "Warlord Isle", angle = 5.25, dist = 305, r = 62, pad = 5.3, col = C(200, 40, 70) },
}
Config.BOSS_HIGH_RANK = 5 -- the Demon Warlord only takes damage from this rank up, and its slam drops anyone weaker

-- ===== blades: seven or eight per island (see SWORD_COUNTS). might = Might per swing, price in Coins.
local SWORDS = {
	-- island 1: bamboo, wood, grass
	{ "bokken", "Training Bokken", "earth", 3.4, 0.34, C(196, 150, 96), C(255, 220, 160), 0 },
	{ "bonk_log", "Bonk Bonk Bonk Log", "earth", 3.4, 0.95, C(170, 112, 62), C(255, 214, 130), 0, true }, -- goofy log bat with a face
	{ "bamboo_blade", "Bamboo Cutter", "earth", 3.6, 0.36, C(150, 200, 90), C(210, 255, 150), 0.02 },
	{ "grassreed", "Grassblade Reed Sword", "wind", 4.0, 0.26, C(110, 220, 120), C(190, 255, 200), 0.08 },
	{ "ironwind", "Ironwind Katana", "wind", 4.2, 0.32, C(200, 214, 230), C(160, 255, 210), 0.05 },
	{ "lantern_blade", "Lantern Festival Blade", "wind", 4.3, 0.34, C(255, 120, 90), C(255, 226, 130), 0.04 },
	{ "jadeserpent", "Jade Serpent Dao", "earth", 4.4, 0.7, C(60, 170, 110), C(150, 255, 190), 0.1 },
	-- island 2: fire, lava
	{ "emberfang", "Emberfang Tanto", "fire", 2.9, 0.46, C(70, 40, 40), C(255, 110, 40), 0.03 },
	{ "cinder", "Cinder Wakizashi", "fire", 3.6, 0.36, C(110, 60, 50), C(255, 150, 60), 0.05 },
	{ "lavafang", "Lavafang Cleaver", "fire", 4.0, 0.9, C(60, 36, 36), C(255, 90, 20), 0.02 },
	{ "obsidian_fang", "Obsidian Fang", "fire", 4.6, 0.5, C(24, 20, 30), C(255, 70, 30), 0.08 },
	{ "forgeheart", "Forgeheart Greatsword", "fire", 5.2, 0.66, C(150, 150, 160), C(255, 170, 60), 0 },
	{ "sunfall", "Sunfall Blade", "fire", 4.8, 0.62, C(255, 214, 110), C(255, 150, 40), 0.04 },
	{ "magma_king", "Magma King's Edge", "fire", 5.6, 0.74, C(40, 26, 30), C(255, 200, 60), 0.06 },
	-- island 3: ice, water
	{ "frostthorn", "Frostthorn Saber", "water", 4.2, 0.4, C(190, 230, 255), C(90, 200, 255), 0.07 },
	{ "tidecutter", "Tidecutter", "water", 4.4, 0.5, C(60, 130, 220), C(150, 240, 255), 0.1 },
	{ "glacier", "Glacier Greatblade", "water", 5.4, 0.8, C(170, 220, 250), C(220, 250, 255), 0 },
	{ "aurora_rapier", "Aurora Rapier", "water", 5.0, 0.22, C(150, 255, 220), C(200, 150, 255), 0 },
	{ "snowpetal", "Snowpetal Katana", "water", 4.6, 0.3, C(250, 250, 255), C(255, 180, 220), 0.06 },
	{ "permafrost", "Permafrost Executioner", "water", 5.8, 0.95, C(120, 190, 240), C(240, 255, 255), 0.02 },
	{ "moonshard", "Moonshard Nodachi", "spirit", 5.6, 0.36, C(210, 200, 255), C(255, 130, 220), 0.06 },
	{ "diamond_edge", "Diamond Edge Katana", "water", 5.0, 0.44, C(200, 250, 255), C(255, 255, 255), 0.05 },
	-- island 4: electro, storm
	{ "electro_edge", "Electro Edge", "lightning", 4.6, 0.4, C(60, 60, 110), C(255, 255, 110), 0.03 },
	{ "stormcaller", "Stormcaller Odachi", "lightning", 5.4, 0.42, C(90, 80, 140), C(230, 190, 255), 0.05 },
	{ "thunderfang", "Thunderfang", "lightning", 4.8, 0.76, C(50, 50, 80), C(140, 220, 255), 0.08 },
	{ "plasma_katana", "Plasma Katana", "lightning", 5.0, 0.32, C(40, 30, 70), C(255, 110, 240), 0.05 },
	{ "quantum_saber", "Quantum Saber", "spirit", 5.2, 0.34, C(30, 30, 50), C(90, 255, 230), 0 },
	{ "tempest_glaive", "Tempest Glaive", "wind", 6.2, 0.6, C(200, 220, 240), C(150, 230, 255), 0.07 },
	{ "skysplitter", "Skysplitter", "wind", 6.0, 0.5, C(230, 240, 255), C(160, 255, 240), 0.04 },
	{ "dragonedge", "Dragon Emperor's Edge", "lightning", 6.4, 0.7, C(255, 224, 120), C(120, 220, 255), 0.05 },
	-- island 5: shadow, demon, sorcerer, angelic
	{ "shadowfang", "Shadowfang Kris", "spirit", 4.4, 0.5, C(30, 22, 50), C(170, 90, 255), 0.14 },
	{ "voidreaver", "Void Reaver", "spirit", 5.8, 0.55, C(30, 20, 60), C(190, 90, 255), 0.09 },
	{ "sorcerer_staffblade", "Archsorcerer Staffblade", "spirit", 6.2, 0.36, C(70, 40, 120), C(120, 255, 200), 0 },
	{ "demon_king", "Demon King's Soulrender", "fire", 6.2, 0.9, C(50, 10, 20), C(255, 40, 60), 0.07 },
	{ "eclipse_scythe", "Eclipse Scytheblade", "spirit", 6.4, 0.62, C(20, 16, 34), C(255, 150, 60), 0.16 },
	{ "angelic", "Seraph's Halo Blade", "wind", 6.0, 0.5, C(255, 255, 250), C(255, 230, 140), 0.03 },
	{ "legend", "Blade of Legends", "lightning", 6.8, 0.8, C(255, 240, 200), C(255, 120, 220), 0.06 },
	-- island 6: moonwell, starlight, cosmic
	{ "moonwell_katana", "Moonwell Crescent", "cosmic", 5.6, 0.44, C(110, 95, 200), C(140, 255, 245), 0.12 },
	{ "starfall_rapier", "Starfall Rapier", "cosmic", 6.0, 0.26, C(90, 140, 240), C(220, 245, 255), 0 },
	{ "lunar_glaive", "Lunar Blossom Glaive", "spirit", 6.4, 0.56, C(170, 90, 210), C(255, 160, 230), 0.08 },
	{ "nebula_cleaver", "Nebula Breaker", "cosmic", 6.2, 0.88, C(70, 40, 140), C(255, 120, 230), 0.04 },
	{ "comet_scythe", "Comet Reaper Scythe", "lightning", 6.6, 0.6, C(40, 50, 120), C(130, 245, 255), 0.16 },
	{ "astral_staffblade", "Astral Lotus Staffblade", "cosmic", 6.6, 0.4, C(120, 90, 220), C(160, 255, 220), 0 },
	{ "celestial_halo", "Celestial Dawnblade", "wind", 6.6, 0.54, C(240, 245, 255), C(140, 255, 245), 0.04 },
	{ "cosmic_eternity", "Cosmic Eternity Blade", "cosmic", 7.2, 0.84, C(80, 60, 190), C(140, 255, 245), 0.06 },
	-- island 7: golden lotus, dawn, sun
	{ "dawnpetal", "Dawnpetal Katana", "solar", 6.0, 0.4, C(255, 236, 210), C(255, 170, 200), 0.1 },
	{ "lotus_glaive", "Golden Lotus Glaive", "solar", 6.6, 0.6, C(255, 214, 110), C(255, 250, 220), 0.05 },
	{ "voidpetal", "Voidpetal Nodachi", "void", 6.8, 0.4, C(60, 30, 110), C(255, 90, 180), 0.12 },
	{ "phoenix_plume", "Phoenix Plume Blade", "fire", 6.4, 0.7, C(255, 150, 60), C(255, 240, 150), 0.14 },
	{ "heaven_staffblade", "Heavenly Lotus Staffblade", "solar", 7.0, 0.42, C(255, 250, 235), C(255, 200, 80), 0 },
	{ "eclipse_crown", "Eclipse Crown Odachi", "void", 7.2, 0.56, C(30, 18, 50), C(255, 200, 90), 0.06 },
	{ "sunthrone", "Sun Throne Cleaver", "solar", 6.8, 0.95, C(255, 200, 60), C(255, 255, 230), 0.03 },
	{ "eternal_sun", "Blade of the Eternal Sun", "solar", 7.8, 0.9, C(255, 220, 110), C(255, 255, 255), 0.07 },
}
local function sig2(n)
	if n < 100 then
		return math.floor(n + 0.5)
	end
	local p = 10 ^ (math.floor(math.log10(n)) - 1)
	return math.floor(n / p + 0.5) * p
end
local N_BELTS = 35
-- which island sells entry i of a ladder split into the given counts, and where it sits on that island (0..1)
local function ladderSpot(counts, i)
	local seen = 0
	for island, n in counts do
		if i <= seen + n then
			return island, (i - seen) / n
		end
		seen += n
	end
	return #counts, 1
end
-- rarity (1 Common .. 8 Divine) rises with the island; the second half of each island is a tier up and
-- the very last item of a ladder is Divine. Drives the icon backgrounds in the shop.
local function ladderRarity(island, frac, last)
	-- v34: Golden Lotus Heaven (island 7) reaches Divine in its second half and its very last item is Transcendent
	if last then
		return island >= 7 and 9 or 8
	end
	return math.min(island >= 7 and 8 or 7, island + (frac > 0.5 and 1 or 0))
end
-- the belt you must own before buying entry i of a ladder n long: keeps blades and Kung Fu in step with belts
local function beltNeed(i, n, slack, island)
	return math.clamp(math.floor(i / n * N_BELTS + 0.5) - slack, 1, island * 5)
end
Config.LATE_SWORD = 1.6 -- v34: extra price step per blade on islands 6 and 7
local SWORD_COUNTS = { 7, 7, 8, 8, 7, 8, 8 }
local SWORD_STEP = 2.4 ^ (29 / 36) -- keep the existing 5-island step so swords 1..37 hold their stats and island 6 scales above them
Config.swords = {}
for i, s in SWORDS do
	local might = sig2(SWORD_STEP ^ (i - 1))
	local island, frac = ladderSpot(SWORD_COUNTS, i)
	Config.swords[i] = {
		id = s[1], name = s[2], element = s[3], len = s[4], w = s[5], col = s[6], glow = s[7], curve = s[8], goofy = s[9], index = i,
		island = island, tier = island, rarity = ladderRarity(island, frac, i == #SWORDS), needBelt = beltNeed(i, #SWORDS, 1, island), might = might, mult = might,
		-- blades from the 3rd temple on (entry 15 up) cost 1.22x more with each step, so they keep pace with the multipliers
		price = i == 1 and 0 or sig2(might * 300 * 1.30 ^ i * (i > 14 and 1.22 ^ (i - 14) or 1) * (i > 37 and Config.LATE_SWORD ^ (i - 37) or 1)),
	}
end

-- ===== PVP: open sparring and duels. Your gear sets your HP and how hard you hit, but only a little:
-- a brand new player takes about 10 hits from another new player, and 3 to 5 from a maxed account.
-- power (0..1) comes from how far up each ladder you are, so the next island over is only slightly stronger.
Config.PVP = {
	BASE_HP = 100, -- a new player
	BONUS_HP = 60, -- added at max belt and rank (so 160 HP at the top)
	BASE_DMG = 10, -- a balanced blade hit from a new player
	DMG_SCALE = 1.8, -- a maxed account hits 1 + 1.8 = 2.8x as hard (28 with a balanced blade)
	RANK_TOP = 15, -- ranks past this add no more PVP power
	WRATH = 1.2, -- the Wrath karma skill against players
	BLOCK_CUT = 0.25, -- a block lets this share of a hit from the front through
	BLOCK_MAX = 3, -- seconds you can hold a block
	BLOCK_COOLDOWN = 1.5, -- after letting go (or running out)
	GUARD_BREAK_COOLDOWN = 2.5, -- after a heavy blow breaks your guard
	GUARD_BREAK_CUT = 0.6, -- share of a guard-breaking hit that goes through the block
	STAR_DMG = 0.6, -- a throwing star in a duel, as a share of a balanced hit
}
-- fighting styles. Every blade has one (picked from its shape); Kung Fu is its own style.
-- dmg = hit multiplier, rate = seconds between hits that can hurt a player, reach in studs.
-- moves = the blade's slashes in order (the last one is the finisher), speed = animation speed.
Config.FIGHT = {
	balanced = { name = "Balanced", desc = "Steady hits at a steady pace.", dmg = 1, rate = 0.55, reach = 10, speed = 1, col = C(150, 220, 255),
		moves = { { "Rising Cut", "slashR" }, { "Crosswind", "slashL" }, { "Heaven Splitter", "overhead" } } },
	swift = { name = "Swift", desc = "Light, fast cuts. The quickest hits in the game.", dmg = 0.8, rate = 0.38, reach = 9, speed = 1.3, col = C(140, 255, 190),
		moves = { { "Flicker Cut", "slashR" }, { "Back Flicker", "slashL" }, { "Needle Rush", "slashR" }, { "Wind Step", "slashL" } } },
	heavy = { name = "Heavy", desc = "Slow, crushing blows. Knocks foes back and breaks their guard.", dmg = 1.3, rate = 0.85, reach = 10, speed = 0.8, col = C(255, 150, 90),
		knock = 55, guardBreak = true,
		moves = { { "Crushing Arc", "overhead" }, { "Iron Sweep", "slashR" }, { "Earthbreaker", "overhead" } } },
	reach = { name = "Long Reach", desc = "Long sweeping arcs that hit from further away.", dmg = 1.05, rate = 0.65, reach = 14, speed = 0.9, col = C(210, 170, 255),
		moves = { { "Reaping Arc", "slashL" }, { "Moon Reach", "slashR" }, { "Skyline Cleave", "overhead" } } },
	kungfu = { name = "Kung Fu", desc = "Quick strikes. Every 5th strike is a finisher that hits hard and breaks guards.", dmg = 0.85, rate = 0.5, reach = 9, speed = 1, col = C(255, 220, 110),
		finisher = 1.8, knock = 40 },
}
local FIGHT_WORDS = {
	{ "heavy", { "Cleaver", "Greatsword", "Greatblade", "Executioner", "Breaker", "Log", "Soulrender", "Blade of Legends" } },
	{ "reach", { "Nodachi", "Odachi", "Glaive", "Scythe", "Staffblade", "Reaver" } },
	{ "swift", { "Tanto", "Rapier", "Kris", "Wakizashi", "Saber", "Reed", "Fang" } },
}
for _, sw in Config.swords do
	local fight
	for _, group in FIGHT_WORDS do
		for _, word in group[2] do
			if not fight and string.find(sw.name, word, 1, true) then
				fight = group[1]
			end
		end
	end
	sw.fight = fight or (sw.w >= 0.75 and "heavy") or (sw.w <= 0.3 and "swift") or "balanced"
end

-- ===== belts: five per island. cap = how much Might you can carry before selling. price in Coins.
local BELTS = {
	{ "white", "White Sash", C(245, 245, 245) }, { "yellow", "Yellow Sash", C(255, 220, 70) }, { "green", "Green Sash", C(90, 210, 100) },
	{ "orange", "Orange Sash", C(255, 150, 50) }, { "bamboo_master", "Bamboo Master Sash", C(150, 220, 120) },
	{ "ember", "Ember Sash", C(255, 110, 60) }, { "red", "Red Sash", C(230, 50, 60) }, { "magma", "Magma Sash", C(160, 40, 30) },
	{ "forge", "Forge Sash", C(120, 120, 130) }, { "flame_master", "Flame Master Sash", C(255, 190, 60) },
	{ "frost", "Frost Sash", C(190, 235, 255) }, { "blue", "Blue Sash", C(60, 130, 255) }, { "glacier", "Glacier Sash", C(120, 200, 255) },
	{ "snow_monk", "Snow Monk Sash", C(250, 250, 255) }, { "ice_master", "Ice Master Sash", C(90, 230, 240) },
	{ "storm", "Storm Sash", C(120, 110, 190) }, { "purple", "Purple Sash", C(170, 90, 255) }, { "thunder", "Thunder Sash", C(255, 240, 110) },
	{ "tempest", "Tempest Sash", C(90, 80, 150) }, { "storm_master", "Storm Master Sash", C(210, 170, 255) },
	{ "shadow", "Shadow Sash", C(60, 50, 90) }, { "black", "Black Sash", C(30, 30, 36) }, { "demon", "Demon Sash", C(200, 30, 50) },
	{ "void", "Void Sash", C(90, 40, 160) }, { "legend", "Legend Sash", C(255, 214, 90) },
	{ "moonwell", "Moonwell Sash", C(150, 130, 245) }, { "starlight", "Starlight Sash", C(130, 245, 255) }, { "nebula", "Nebula Sash", C(220, 110, 245) },
	{ "astral", "Astral Sash", C(100, 170, 255) }, { "cosmic_master", "Cosmic Master Sash", C(180, 255, 230) },
	{ "dawn", "Dawn Sash", C(255, 214, 190) }, { "golden_lotus", "Golden Lotus Sash", C(255, 210, 90) }, { "sunfire", "Sunfire Sash", C(255, 150, 40) },
	{ "heavenly", "Heavenly Sash", C(255, 250, 230) }, { "eternal_sun", "Eternal Sun Master Sash", C(255, 230, 120) },
}
Config.LATE_BELT = 1.3 -- v34: extra price step per belt on islands 6 and 7
Config.belts = {}
for i, b in BELTS do
	local cap = sig2(250 * 2.98 ^ (i - 1))
	local late = i > 25 and Config.LATE_BELT ^ (i - 25) or 1
	Config.belts[i] = { id = b[1], name = b[2], col = b[3], index = i, island = math.ceil(i / 5), rarity = ladderRarity(math.ceil(i / 5), ((i - 1) % 5 + 1) / 5, i == #BELTS), cap = cap, price = i == 1 and 0 or sig2(cap * 2 * 1.36 ^ i * late) }
end

-- ===== throwing stars: a ranged strike (key E) worth a share of your blade's Might. price in Coins.
Config.stars = {
	{ id = "paper", name = "Paper Star", island = 1, share = 0.6, price = 12000, col = C(250, 250, 250) },
	{ id = "iron", name = "Iron Star", island = 2, share = 0.9, price = 2.5e7, col = C(170, 180, 200) },
	{ id = "frost", name = "Frost Star", island = 3, share = 1.3, price = 1.2e10, col = C(150, 230, 255) },
	{ id = "storm", name = "Storm Star", island = 4, share = 1.8, price = 5e12, col = C(255, 240, 120) },
	{ id = "shadow", name = "Shadow Star", island = 5, share = 2.5, price = 2e15, col = C(170, 90, 255) },
	{ id = "cosmic", name = "Cosmic Star", island = 6, share = 3.5, price = 1e20, col = C(140, 255, 245) },
	{ id = "sun", name = "Sun Lotus Star", island = 7, share = 5, price = 1e25, col = C(255, 210, 80) },
}

-- ===== skills (Coins). level 1 is what you start with.
Config.skills = {
	jump = { name = "Sky Jump", desc = "Extra jumps in the air. Needed for the higher climbs.", max = 8, price = function(level) return ({ 75000, 1e9, 3e12, 1e17, 1e27, 1e33, 1e40 })[level - 1] end,
		-- x6 is unlocked on Shadow Demon Palace to climb to Moonwell Sanctum; x7 is unlocked on Moonwell Sanctum for the
		-- climb to Golden Lotus Heaven; x8 is the top reward on Golden Lotus Heaven
		needIsland = { [6] = 5, [7] = 6, [8] = 7 }, label = function(level) return "x" .. level .. " Jump" end },
	speed = { name = "Wind Step", desc = "Run faster.", max = 6, price = function(level) return ({ 50000, 5e6, 1e9, 2e11, 8e13 })[level - 1] end, label = function(level) return "+" .. (level - 1) * 10 .. "% Speed" end },
}

-- ===== Kung Fu styles. The first island teaches the belts in order, then the masters; later islands teach
-- the themed styles. chi = Chi per strike, price in Chi. Moves map to Anims.luau clips. Last field = island.
local STYLES = {
	{ "wanderer", "White Belt Kung Fu", "earth", { { "Jab", "jab" }, { "Cross", "cross" }, { "Hook", "hook" } }, 1 },
	{ "yellow_belt", "Yellow Belt Kung Fu", "earth", { { "Quick Jab", "jab" }, { "Front Kick", "kick" }, { "Hook", "hook" } }, 1 },
	{ "red_belt", "Red Belt Kung Fu", "fire", { { "Power Cross", "cross" }, { "Low Sweep", "sweep" }, { "Rising Fist", "uppercut" } }, 1 },
	{ "black_belt", "Black Belt Kung Fu", "spirit", { { "Snap Kick", "kick" }, { "Iron Palm", "palm" }, { "Spin Kick", "spinkick" } }, 1 },
	{ "kungfu_master", "Kung Fu Master", "wind", { { "Master Jab", "jab" }, { "Whirl Kick", "spinkick" }, { "Open Palm", "palm" } }, 1 },
	{ "dojo_specialist", "Dojo Specialist", "earth", { { "Board Breaker", "cross" }, { "Brick Chop", "rake" }, { "Dojo Slam", "slam" } }, 1 },
	{ "secret_assassin", "Secret Assassin Master", "spirit", { { "Silent Rake", "rake" }, { "Shadow Kick", "spinkick" }, { "Vanishing Palm", "palm" } }, 1 },
	{ "bamboo_staff", "Bamboo Whisper Kung Fu", "wind", { { "Reed Snap", "jab" }, { "Bending Stalk", "sweep" }, { "Leaf Kick", "kick" } }, 2 },
	{ "wood_fist", "Iron Oak Fist", "earth", { { "Root Punch", "cross" }, { "Trunk Breaker", "uppercut" }, { "Oak Slam", "slam" } }, 2 },
	{ "tiger", "Ember Tiger Claw", "fire", { { "Claw Rake", "rake" }, { "Pounce", "uppercut" }, { "Roar Burst", "slam" } }, 2 },
	{ "drunken", "Drunken Ember Master", "fire", { { "Sway Palm", "palm" }, { "Stumble Kick", "kick" }, { "Flask Splash", "sweep" } }, 2 },
	{ "phoenix_wing", "Phoenix Wing Kung Fu", "fire", { { "Wing Slash", "rake" }, { "Ash Kick", "kick" }, { "Rebirth Burst", "slam" } }, 2 },
	{ "lava_dragon", "Lava Dragon Fist", "fire", { { "Magma Fang", "uppercut" }, { "Tail Whip", "spinkick" }, { "Eruption", "slam" } }, 2 },
	{ "ice_palm", "Frozen Lotus Palm", "water", { { "Petal Palm", "palm" }, { "Frost Sweep", "sweep" }, { "Bloom Burst", "slam" } }, 3 },
	{ "crane", "Snow Crane Style", "water", { { "Wing Sweep", "sweep" }, { "Beak Strike", "jab" }, { "Sky Kick", "spinkick" } }, 3 },
	{ "glacier_bear", "Glacier Bear Stance", "water", { { "Bear Paw", "palm" }, { "Avalanche", "cross" }, { "Icebreaker", "slam" } }, 3 },
	{ "tidal_serpent", "Tidal Serpent Flow", "water", { { "Coil Jab", "jab" }, { "Riptide Sweep", "sweep" }, { "Serpent Rise", "uppercut" } }, 3 },
	{ "diamond_body", "Diamond Body Kung Fu", "water", { { "Prism Jab", "jab" }, { "Facet Hook", "hook" }, { "Shatter Drop", "slam" } }, 3 },
	{ "electro_fist", "Electro Fury Kung Fu", "lightning", { { "Chain Snap", "jab" }, { "Volt Cross", "cross" }, { "Static Barrage", "rake" } }, 4 },
	{ "thunder", "Thunder God Palm", "lightning", { { "Thunder Palm", "palm" }, { "Flip Kick", "spinkick" }, { "Sky Hammer", "slam" } }, 4 },
	{ "storm_monkey", "Storm Monkey Kung Fu", "lightning", { { "Spark Swipe", "rake" }, { "Vine Kick", "spinkick" }, { "Thunder Drum", "slam" } }, 4 },
	{ "sky_dragon", "Sky Dragon Ascension", "wind", { { "Dragon Claw", "rake" }, { "Cloud Kick", "kick" }, { "Heaven Rise", "uppercut" } }, 4 },
	{ "quantum_fist", "Quantum Blink Kung Fu", "spirit", { { "Blink Jab", "jab" }, { "Phase Kick", "kick" }, { "Paradox Palm", "palm" } }, 4 },
	{ "shadow_step", "Shadow Ninja Mastery", "spirit", { { "Shade Rake", "rake" }, { "Wraith Kick", "spinkick" }, { "Eclipse", "slam" } }, 5 },
	{ "void_mantis", "Void Mantis Style", "spirit", { { "Mantis Hook", "hook" }, { "Void Slice", "rake" }, { "Null Palm", "palm" } }, 5 },
	{ "supermaster", "Supermaster Elite Kung Fu", "wind", { { "Hundred Fists", "cross" }, { "Heaven Kick", "spinkick" }, { "Master's Palm", "palm" } }, 5 },
	{ "demon_king_sorcerer", "Demon King Sorcerer Master Kung Fu", "fire", { { "Demon Fang", "uppercut" }, { "Hex Whirl", "spinkick" }, { "King's Wrath", "slam" } }, 5 },
	{ "celestial_emperor", "Celestial Emperor Kung Fu", "lightning", { { "Star Fist", "cross" }, { "Comet Kick", "spinkick" }, { "Emperor's Decree", "slam" } }, 5 },
	{ "moonwell_palm", "Moonwell Ripple Palm", "cosmic", { { "Ripple Palm", "palm" }, { "Tide Sweep", "sweep" }, { "Moon Burst", "slam" } }, 6 },
	{ "starlight_crane", "Starlight Crane Dance", "cosmic", { { "Star Jab", "jab" }, { "Comet Spin", "spinkick" }, { "Skyward Kick", "kick" } }, 6 },
	{ "nebula_fist", "Nebula Vortex Fist", "spirit", { { "Vortex Cross", "cross" }, { "Orbit Hook", "hook" }, { "Nova Uppercut", "uppercut" } }, 6 },
	{ "astral_mantis", "Astral Mantis Style", "cosmic", { { "Astral Rake", "rake" }, { "Crescent Kick", "spinkick" }, { "Void Palm", "palm" } }, 6 },
	{ "lunar_dragon", "Lunar Dragon Ascension", "lightning", { { "Moon Claw", "rake" }, { "Meteor Knee", "uppercut" }, { "Dragon Slam", "slam" } }, 6 },
	{ "cosmic_sovereign", "Cosmic Sovereign Kung Fu", "cosmic", { { "Galaxy Fist", "cross" }, { "Infinity Kick", "spinkick" }, { "Cosmic Decree", "slam" } }, 6 },
	-- v34: Golden Lotus Heaven
	{ "dawn_lotus", "Dawn Lotus Palm", "solar", { { "Sunrise Palm", "palm" }, { "Petal Sweep", "sweep" }, { "Bloom Strike", "uppercut" } }, 7 },
	{ "void_serpent", "Void Serpent Coil", "void", { { "Fang Jab", "jab" }, { "Coil Hook", "hook" }, { "Abyss Bite", "rake" } }, 7 },
	{ "golden_crane", "Golden Crane Heaven Dance", "solar", { { "Gilded Wing", "sweep" }, { "Halo Kick", "spinkick" }, { "Sky Talon", "kick" } }, 7 },
	{ "phoenix_emperor", "Phoenix Emperor Fist", "fire", { { "Flame Crown", "cross" }, { "Rebirth Knee", "uppercut" }, { "Sunfall", "slam" } }, 7 },
	{ "eclipse_monk", "Eclipse Monk Mastery", "void", { { "Shadow Sun Palm", "palm" }, { "Corona Kick", "spinkick" }, { "Total Eclipse", "slam" } }, 7 },
	{ "eternal_sun", "Eternal Sun Heaven Kung Fu", "solar", { { "Thousand Suns", "cross" }, { "Heaven Wheel", "spinkick" }, { "Sun God's Verdict", "slam" } }, 7 },
}
-- two extra attacks are mixed into every style (so each has five that rotate on every click), and each
-- style gets its own aura colours and strike effect
local EXTRA_MOVES = {
	{ "Elbow Smash", "elbow" }, { "Rising Knee", "knee" }, { "Spinning Backfist", "backfist" }, { "Axe Kick", "axekick" },
	{ "Chain Punch", "doublepunch" }, { "Knife Hand", "chop" }, { "Crane Kick", "crane" }, { "Flying Kick", "flykick" },
	{ "Tornado Kick", "tornado" }, { "Flip Kick", "backflip" }, { "Hammer Fist", "hammer" }, { "Windmill Fists", "windmill" },
}
local STYLE_FX = { "ring", "crescent", "burst", "pillar", "spikes", "twin", "spiral" }
local STYLE_COLS = {
	{ C(240, 240, 255), C(170, 190, 255) }, { C(255, 226, 90), C(255, 250, 200) }, { C(255, 80, 70), C(255, 190, 110) },
	{ C(90, 70, 130), C(220, 200, 255) }, { C(120, 255, 200), C(255, 255, 255) }, { C(205, 150, 90), C(255, 226, 170) },
	{ C(150, 60, 200), C(40, 30, 60) }, { C(140, 220, 90), C(230, 255, 170) }, { C(140, 100, 60), C(120, 200, 90) },
	{ C(255, 140, 40), C(255, 230, 120) }, { C(255, 120, 150), C(255, 220, 120) }, { C(255, 70, 20), C(255, 210, 60) },
	{ C(170, 235, 255), C(255, 190, 235) }, { C(235, 250, 255), C(120, 190, 255) }, { C(150, 255, 250), C(255, 255, 255) },
	{ C(255, 240, 80), C(120, 180, 255) }, { C(190, 150, 255), C(255, 250, 150) }, { C(90, 255, 220), C(200, 90, 255) },
	{ C(110, 60, 190), C(30, 20, 50) }, { C(255, 215, 90), C(255, 255, 255) }, { C(220, 30, 60), C(120, 40, 200) },
	{ C(140, 120, 255), C(140, 255, 245) }, { C(220, 110, 245), C(160, 255, 240) }, { C(100, 160, 255), C(255, 230, 160) },
}
-- v34: island 7 styles get their own colours (kept apart so the older styles keep theirs)
local LATE_STYLE_COLS = {
	dawn_lotus = { C(255, 220, 160), C(255, 150, 190) }, void_serpent = { C(70, 30, 130), C(255, 80, 170) },
	golden_crane = { C(255, 215, 80), C(255, 255, 235) }, phoenix_emperor = { C(255, 110, 40), C(255, 230, 120) },
	eclipse_monk = { C(40, 20, 60), C(255, 200, 90) }, eternal_sun = { C(255, 235, 140), C(255, 255, 255) },
	-- island 6 styles had been borrowing the old palette; give them the Moonwell's own colours too
	moonwell_palm = { C(160, 140, 255), C(200, 255, 250) }, starlight_crane = { C(130, 230, 255), C(255, 255, 255) },
	nebula_fist = { C(220, 90, 240), C(255, 190, 250) }, astral_mantis = { C(100, 160, 255), C(190, 255, 230) },
	lunar_dragon = { C(200, 200, 255), C(130, 245, 255) }, cosmic_sovereign = { C(255, 120, 245), C(140, 255, 245) },
}
-- v34: island 6 and 7 styles each get a signature strike effect (see Vfx styleFx) instead of the shared cycle
local LATE_STYLE_FX = {
	moonwell_palm = "moon", starlight_crane = "starfall", nebula_fist = "vortex", astral_mantis = "mantis",
	lunar_dragon = "dragon", cosmic_sovereign = "nova",
	dawn_lotus = "lotus", void_serpent = "serpent", golden_crane = "crane", phoenix_emperor = "phoenix",
	eclipse_monk = "eclipse", eternal_sun = "sun",
}
Config.styles = {}
Config.LATE_STYLE = 1.3
local STYLE_STEP = 2.1 ^ (20 / 27) -- keep the existing 5-island step so styles 1..28 hold their stats and island 6 scales above them
local styleCounts = {}
for _, s in STYLES do
	styleCounts[s[5]] = (styleCounts[s[5]] or 0) + 1
end
for i, s in STYLES do
	local base = s[4]
	local e1, e2 = EXTRA_MOVES[(i * 2 - 2) % #EXTRA_MOVES + 1], EXTRA_MOVES[(i * 2 + 4) % #EXTRA_MOVES + 1]
	s[4] = { base[1], e1, base[2], e2, base[3] } -- the last move is the finisher
	local chi = sig2(STYLE_STEP ^ (i - 1))
	local _, frac = ladderSpot(styleCounts, i)
	local cols = LATE_STYLE_COLS[s[1]] or STYLE_COLS[(i - 1) % #STYLE_COLS + 1]
	-- v34: island 6 and 7 styles add LATE_STYLE per step on top (entry 29 up)
	local late = i > 28 and Config.LATE_STYLE ^ (i - 28) or 1
	Config.styles[i] = {
		id = s[1], name = s[2], element = s[3], moves = s[4], index = i, island = s[5], tier = s[5],
		rarity = ladderRarity(s[5], frac, i == #STYLES), needBelt = beltNeed(i, #STYLES, 2, s[5]),
		c1 = cols[1], c2 = cols[2], fx = LATE_STYLE_FX[s[1]] or STYLE_FX[(i - 1) % #STYLE_FX + 1],
		chi = chi, mult = chi, price = i == 1 and 0 or sig2(chi * 180 * 1.45 ^ i * late),
	}
end
Config.STYLE_MASTERY_MAX = 10 -- each mastery level: +10% Chi with that style
function Config.masteryNeed(level: number): number
	return math.floor(400 * 2.5 ^ (level - 1))
end

-- ===== auras. cur = currency, bonus = +% to everything, tier drives particle intensity.
Config.auras = {
	{ id = "lotus", name = "Lotus Glow", element = "spirit", price = 5000, cur = "chi", tier = 1, bonus = 0.1 },
	{ id = "gale", name = "Meadow Gale", element = "wind", price = 80000, cur = "chi", tier = 1, bonus = 0.2 },
	-- listed weakest to strongest, so each aura in the shop is a step up from the one before it in both bonus
	-- and looks. Entries with rank / mastery are earned, never bought: rank = reach that rank, mastery = total
	-- Kung Fu mastery levels across all styles.
	{ id = "resolve", name = "Veteran's Resolve", element = "earth", tier = 2, bonus = 0.3, rank = 5 },
	{ id = "ember", name = "Ember Veil", element = "fire", price = 3e6, cur = "chi", tier = 2, bonus = 0.35 },
	{ id = "tidal", name = "Frost Mantle", element = "water", price = 4e8, cur = "chi", tier = 3, bonus = 0.5 },
	{ id = "stone", name = "Diamond Halo", element = "earth", price = 300, cur = "gems", tier = 3, bonus = 0.75 },
	{ id = "thousand", name = "Thousand Fists", element = "wind", tier = 3, bonus = 0.8, mastery = 10 },
	{ id = "storm", name = "Electro Crown", element = "lightning", price = 6e10, cur = "chi", tier = 4, bonus = 1 },
	{ id = "starfall", name = "Quantum Radiance", element = "spirit", price = 1500, cur = "gems", tier = 4, bonus = 1.5 },
	{ id = "grandmaster", name = "Grandmaster's Flame", element = "fire", tier = 4, bonus = 1.6, rank = 15 },
	{ id = "angelic", name = "Angelic Grace", element = "wind", price = 150, cur = "souls", tier = 5, bonus = 2, path = "light" },
	{ id = "demon", name = "Demon King's Fury", element = "fire", price = 150, cur = "souls", tier = 5, bonus = 2, path = "dark" },
	{ id = "sage", name = "Sage of All Styles", element = "water", tier = 5, bonus = 2.5, mastery = 40 },
	{ id = "dragonsoul", name = "Dragon Soul", element = "lightning", price = 8e12, cur = "chi", tier = 5, bonus = 3 },
	{ id = "moonwell", name = "Moonwell Halo", element = "cosmic", price = 2e14, cur = "chi", tier = 5, bonus = 3.5 },
	{ id = "legend", name = "Legend's Radiance", element = "spirit", tier = 5, bonus = 4, rank = 25 },
	-- v34: Golden Lotus Heaven era
	{ id = "voidflame", name = "Voidflame Mantle", element = "void", price = 5e17, cur = "chi", tier = 5, bonus = 4.5 },
	{ id = "sunlotus", name = "Golden Lotus Corona", element = "solar", price = 2e20, cur = "chi", tier = 5, bonus = 6 },
	{ id = "heaven_wings", name = "Wings of Heaven", element = "solar", price = 1200, cur = "souls", tier = 5, bonus = 8 },
}

-- ===== skins: full outfits (built in client/Skins.luau). Looks only, no stats. product = sold for Robux.
Config.skins = {
	-- Sold on the CLOTHES tab of each island's shop: every island stocks rarer clothes than the one below it,
	-- and you must have reached the island to buy from it. cur = coins, chi or souls.
	{ id = "student_gi", name = "Student Gi", island = 1, rarity = 1, cur = "coins", price = 1500, desc = "A clean white training gi with a black sash and hand wraps." },
	{ id = "bamboo_wanderer", name = "Bamboo Wanderer", island = 1, rarity = 2, cur = "coins", price = 30000, desc = "Forest-green travelling clothes under a straw hat, with drifting leaves." },
	{ id = "lotus_dancer", name = "Lotus Dancer", island = 1, rarity = 2, cur = "chi", price = 25000, desc = "Pink silk robes, prayer beads and falling petals." },
	{ id = "shadow_ninja", name = "Shadow Ninja", island = 2, rarity = 3, cur = "coins", price = 4e6, desc = "Black gi and hood with a red scarf that streams behind you." },
	{ id = "crimson_ronin", name = "Crimson Ronin", island = 2, rarity = 3, cur = "coins", price = 2.5e7, desc = "Red lacquer armour under a wide straw hat." },
	{ id = "ember_monk", name = "Ember Monk", island = 2, rarity = 3, cur = "chi", price = 5e6, desc = "Burnt-orange robes, a shoulder guard and rising embers." },
	{ id = "glacier_knight", name = "Glacier Knight", island = 3, rarity = 4, cur = "coins", price = 1.5e10, desc = "Ice-blue plate armour, a crested helm and crystal shoulders." },
	{ id = "frost_monk", name = "Frost Monk", island = 3, rarity = 4, cur = "chi", price = 6e8, desc = "White and ice-blue robes with crystal shoulders and falling frost." },
	{ id = "storm_samurai", name = "Storm Samurai", island = 4, rarity = 5, cur = "coins", price = 2e13, desc = "Indigo armour, gold crest and crackling sparks." },
	{ id = "jade_dragon", name = "Jade Dragon Master", island = 4, rarity = 5, cur = "chi", price = 8e10, desc = "Jade robes, gold scales and dragon horns." },
	{ id = "celestial_sage", name = "Celestial Sage", island = 4, rarity = 5, cur = "souls", price = 120, desc = "White and gold robes, a floating halo and drifting stars." },
	{ id = "night_phantom", name = "Night Phantom", island = 5, rarity = 6, cur = "coins", price = 2e16, desc = "Black spiked armour, a long hooded cape and glowing green runes." },
	{ id = "moonfire_sorcerer", name = "Moonfire Sorcerer", island = 5, rarity = 6, cur = "chi", price = 1e13, desc = "Violet and flame robes, a floating crown and circling moonfire." },
	{ id = "soul_warden", name = "Soul Warden", island = 5, rarity = 6, cur = "souls", price = 300, desc = "Teal spirit armour with wings, a halo and orbiting soul shards." },
	{ id = "oni_warlord", name = "Oni Warlord", island = 1, rarity = 6, product = "skin_oni_warlord", desc = "Dark red armour, a horned oni mask and rising embers." },
	{ id = "void_emperor", name = "Void Emperor", island = 1, rarity = 7, product = "skin_void_emperor", desc = "Black and violet armour, a floating crown and void lightning." },
	-- v35 Season Pass outfits: earned on the season track, never sold
	{ id = "winter_wanderer", name = "Winter Wanderer", island = 1, rarity = 5, season = 1, desc = "A snow-white travelling coat, fur-trimmed straw hat, jade scarf and drifting snow." },
	{ id = "frostjade_emperor", name = "Frostjade Emperor", island = 1, rarity = 7, season = 1, desc = "Jade and ice armour, dragon horns, a frost cape and orbiting ice shards." },
}

-- ===== pets: small helpers. boost adds to your pet multiplier (Might and Chi). shape drives the model.
Config.pets = {
	{ id = "mochi", name = "Mochi Bun", rarity = 1, boost = 0.1, shape = "bunny", c1 = C(255, 240, 245), c2 = C(255, 170, 200) },
	{ id = "leaf_sprout", name = "Leaf Sprout", rarity = 1, boost = 0.12, shape = "bunny", c1 = C(150, 230, 120), c2 = C(60, 170, 80) },
	{ id = "kitsu", name = "Kitsu Kit", rarity = 1, boost = 0.2, shape = "fox", c1 = C(255, 160, 80), c2 = C(255, 245, 230) },
	{ id = "tanuki", name = "Tanuki Tum", rarity = 2, boost = 0.5, shape = "tanuki", c1 = C(150, 110, 80), c2 = C(60, 44, 40) },
	{ id = "lava_pup", name = "Lava Pup", rarity = 2, boost = 0.6, shape = "fox", c1 = C(70, 40, 40), c2 = C(255, 130, 40) },
	{ id = "hoot", name = "Moon Hoot", rarity = 2, boost = 0.8, shape = "owl", c1 = C(180, 170, 230), c2 = C(255, 240, 190) },
	{ id = "frost_penguin", name = "Frost Penguin", rarity = 2, boost = 1, shape = "owl", c1 = C(60, 90, 150), c2 = C(240, 250, 255) },
	{ id = "bamboo", name = "Bamboo Bao", rarity = 3, boost = 1.5, shape = "panda", c1 = C(250, 250, 250), c2 = C(40, 40, 50) },
	{ id = "wisp", name = "Spirit Wisp", rarity = 3, boost = 2.5, shape = "wisp", c1 = C(130, 255, 235), c2 = C(255, 255, 255) },
	{ id = "storm_cat", name = "Storm Cat", rarity = 3, boost = 3, shape = "fox", c1 = C(110, 100, 180), c2 = C(255, 240, 110) },
	{ id = "shadow_wolf", name = "Shadow Wolf", rarity = 3, boost = 6, shape = "fox", c1 = C(40, 34, 60), c2 = C(170, 90, 255) },
	{ id = "kirin", name = "Ember Kirin", rarity = 4, boost = 5, shape = "kirin", c1 = C(255, 130, 70), c2 = C(255, 220, 130) },
	{ id = "dragonling", name = "Cloud Dragonling", rarity = 4, boost = 8, shape = "dragon", c1 = C(90, 220, 170), c2 = C(255, 230, 120) },
	{ id = "diamond_turtle", name = "Diamond Turtle", rarity = 4, boost = 9, shape = "tanuki", c1 = C(170, 240, 255), c2 = C(255, 255, 255) },
	{ id = "demon_imp", name = "Demon Imp", rarity = 4, boost = 14, shape = "dragon", c1 = C(150, 30, 50), c2 = C(40, 20, 30) },
	{ id = "phoenix", name = "Dawn Phoenix", rarity = 5, boost = 12, shape = "bird", c1 = C(255, 90, 50), c2 = C(255, 220, 90) },
	{ id = "starfox", name = "Nine-Tail Starfox", rarity = 5, boost = 20, shape = "fox9", c1 = C(210, 190, 255), c2 = C(255, 120, 220) },
	{ id = "angel_dove", name = "Angel Dove", rarity = 5, boost = 35, shape = "bird", c1 = C(255, 255, 255), c2 = C(255, 226, 130) },
	{ id = "demon_dragon", name = "Demon Dragon King", rarity = 5, boost = 50, shape = "dragon", c1 = C(40, 20, 40), c2 = C(255, 50, 70) },
	-- Mythic: first seen in the Thunder Egg (very rare), easier to find in the Shadow Egg
	{ id = "storm_qilin", name = "Storm Emperor Qilin", rarity = 6, boost = 90, shape = "kirin", c1 = C(90, 80, 200), c2 = C(255, 250, 130) },
	{ id = "void_tiger", name = "Void Emperor Tiger", rarity = 6, boost = 150, shape = "fox", c1 = C(40, 20, 80), c2 = C(255, 70, 110) },
	{ id = "eclipse_phoenix", name = "Eclipse Phoenix", rarity = 6, boost = 220, shape = "bird", c1 = C(30, 20, 50), c2 = C(255, 150, 60) },
	-- Ultra Mythic: Shadow Egg only, tiny odds
	{ id = "dragon_god", name = "Dragon God of Legends", rarity = 7, boost = 600, shape = "dragon", c1 = C(255, 215, 90), c2 = C(80, 255, 235) },
	{ id = "chi_spirit", name = "Eternal Chi Spirit", rarity = 7, boost = 1000, shape = "wisp", c1 = C(80, 255, 235), c2 = C(255, 255, 255) },
	-- Island 6 (Cosmic Egg) + Divine top rarity
	{ id = "moon_bunny", name = "Moonwell Hopper", rarity = 5, boost = 120, shape = "bunny", c1 = C(190, 175, 255), c2 = C(140, 255, 245) },
	{ id = "spore_owl", name = "Luminous Moon Owl", rarity = 5, boost = 180, shape = "owl", c1 = C(130, 95, 220), c2 = C(255, 130, 230) },
	{ id = "astral_fox", name = "Astral Nine-Tail", rarity = 6, boost = 350, shape = "fox9", c1 = C(100, 140, 255), c2 = C(140, 255, 245) },
	{ id = "nebula_kirin", name = "Nebula Qilin", rarity = 7, boost = 1400, shape = "kirin", c1 = C(150, 70, 220), c2 = C(255, 180, 255) },
	{ id = "starlight_phoenix", name = "Starlight Phoenix", rarity = 7, boost = 2200, shape = "bird", c1 = C(70, 180, 255), c2 = C(255, 235, 140) },
	{ id = "cosmic_dragon", name = "Cosmic Sovereign Dragon", rarity = 8, boost = 6000, shape = "dragon", c1 = C(255, 120, 245), c2 = C(140, 255, 245) },
	{ id = "moonwell_spirit", name = "Moonwell Celestial Spirit", rarity = 8, boost = 9000, shape = "wisp", c1 = C(255, 220, 110), c2 = C(255, 120, 245) },
	-- v34: Island 7 (Lotus Sun Egg) + Transcendent top rarity
	{ id = "lotus_koi", name = "Golden Lotus Koi", rarity = 6, boost = 700, shape = "koi", c1 = C(255, 200, 80), c2 = C(255, 250, 230) },
	{ id = "dawn_crane", name = "Dawn Crane", rarity = 6, boost = 1000, shape = "crane", c1 = C(255, 240, 225), c2 = C(255, 150, 120) },
	{ id = "void_panda", name = "Void Lotus Panda", rarity = 7, boost = 3000, shape = "panda", c1 = C(60, 30, 110), c2 = C(255, 100, 190) },
	{ id = "sun_kirin", name = "Sunfire Qilin", rarity = 7, boost = 4500, shape = "kirin", c1 = C(255, 170, 40), c2 = C(255, 250, 200) },
	{ id = "eclipse_fox", name = "Eclipse Nine-Tail", rarity = 8, boost = 15000, shape = "fox9", c1 = C(30, 18, 50), c2 = C(255, 200, 80) },
	{ id = "heaven_phoenix", name = "Heavenly Sun Phoenix", rarity = 8, boost = 24000, shape = "bird", c1 = C(255, 220, 90), c2 = C(255, 255, 255) },
	{ id = "sun_emperor_dragon", name = "Eternal Sun Emperor Dragon", rarity = 9, boost = 80000, shape = "dragon", c1 = C(255, 205, 60), c2 = C(255, 255, 240) },
	-- Celestial Egg only
	{ id = "star_bunny", name = "Stardust Bun", rarity = 3, boost = 2, shape = "bunny", c1 = C(190, 170, 255), c2 = C(255, 240, 160) },
	{ id = "comet_fox", name = "Comet Fox", rarity = 4, boost = 4, shape = "fox", c1 = C(90, 150, 255), c2 = C(255, 255, 255) },
	{ id = "nebula_owl", name = "Nebula Owl", rarity = 4, boost = 6, shape = "owl", c1 = C(120, 60, 200), c2 = C(255, 130, 220) },
	{ id = "celestial_dragon", name = "Celestial Dragon", rarity = 5, boost = 15, shape = "dragon", c1 = C(150, 120, 255), c2 = C(255, 235, 140) },
	{ id = "galaxy_kirin", name = "Galaxy Kirin", rarity = 5, boost = 30, shape = "kirin", c1 = C(60, 40, 140), c2 = C(140, 255, 250) },
	-- v35 Season Pass pets: never in an egg. islandBoost = their power on each island (the highest island you
	-- have discovered counts), so a season pet stays useful the whole way up. boost = the top value, for sorting.
	{ id = "snow_lantern_fox", name = "Snow Lantern Fox", rarity = 5, boost = 1200, islandBoost = { 1, 6, 10, 30, 120, 400, 1200 }, season = 1, shape = "fox", c1 = C(240, 248, 255), c2 = C(90, 220, 170) },
	{ id = "frostjade_owl", name = "Frostjade Owl", rarity = 6, boost = 1800, islandBoost = { 1.5, 8, 15, 45, 160, 600, 1800 }, season = 1, shape = "owl", c1 = C(160, 230, 255), c2 = C(40, 170, 120) },
	{ id = "winter_jade_dragon", name = "Winter Jade Dragon", rarity = 7, boost = 6000, islandBoost = { 4, 20, 40, 120, 400, 1800, 6000 }, season = 1, shape = "dragon", c1 = C(60, 200, 150), c2 = C(225, 245, 255) },
}
Config.petById = {}
for _, p in Config.pets do
	Config.petById[p.id] = p
end
Config.PET_SLOTS = 3 -- +1 per slot element, +1 Premium, +2 with the pass (free players top out at 6)
Config.PET_STORAGE = 30
Config.PET_MAX_LEVEL = 50 -- each level: +2% of the pet's boost
Config.EVOS = { [0] = { name = "", mult = 1 }, { name = "Radiant", mult = 2, col = C(255, 240, 150) }, { name = "Ascended", mult = 5, col = C(150, 255, 240) }, { name = "Eternal", mult = 12, col = C(255, 140, 240) } }
Config.EVOLVE_COUNT = 3 -- same pets of the same form needed to evolve one
function Config.petXpNeed(level: number): number
	return math.floor(75 * level ^ 1.85)
end
function Config.cloneCost(def, evo: number): number
	return math.floor(({ 20, 60, 200, 700, 2500, 9000, 40000, 160000, 700000 })[def.rarity] * 3 ^ evo)
end

-- ===== eggs: bought with Chi at each island's hatchery. Odds are shown in the shop.
Config.eggs = {
	{ id = "meadow", name = "Meadow Egg", price = 5000, currency = "chi", island = 1, color = C(255, 214, 140), pool = { mochi = 45, leaf_sprout = 30, kitsu = 18, tanuki = 6, bamboo = 1 } },
	{ id = "forge", name = "Volcano Egg", price = 600000, currency = "chi", island = 2, color = C(255, 130, 70), pool = { kitsu = 35, lava_pup = 35, tanuki = 18, kirin = 10, phoenix = 2 } },
	{ id = "frost", name = "Ice Egg", price = 8e7, currency = "chi", island = 3, color = C(150, 220, 255), pool = { hoot = 40, frost_penguin = 30, bamboo = 18, wisp = 10, diamond_turtle = 2 } },
	{ id = "storm", name = "Thunder Egg", price = 1.2e10, currency = "chi", island = 4, color = C(210, 170, 255), pool = { wisp = 38, storm_cat = 32, dragonling = 20, starfox = 8, angel_dove = 1.6, storm_qilin = 0.4 } },
	-- premium egg on the home island, priced in Chi between the Ice and Thunder eggs; never handed out as a "best egg" reward
	{ id = "celestial", name = "Celestial Egg", price = 1.5e9, currency = "chi", island = 1, premium = true, color = C(150, 120, 255), pool = { star_bunny = 40, comet_fox = 24, wisp = 14, nebula_owl = 13, celestial_dragon = 5, starfox = 3, galaxy_kirin = 1 } },
	{ id = "shadow", name = "Shadow Egg", price = 1.5e12, currency = "chi", island = 5, color = C(120, 70, 190), pool = { shadow_wolf = 34, dragonling = 24, demon_imp = 20, demon_dragon = 12, angel_dove = 6, void_tiger = 2.5, eclipse_phoenix = 1.2, dragon_god = 0.25, chi_spirit = 0.05 } },
	{ id = "cosmic", name = "Cosmic Egg", price = 2.5e14, currency = "chi", island = 6, color = C(140, 110, 255), pool = { moon_bunny = 36, spore_owl = 26, astral_fox = 18, void_tiger = 10, nebula_kirin = 6, starlight_phoenix = 3.2, cosmic_dragon = 0.7, moonwell_spirit = 0.1 } },
	{ id = "lotus", name = "Lotus Sun Egg", price = 5e18, currency = "chi", island = 7, color = C(255, 205, 80), pool = { lotus_koi = 38, dawn_crane = 28, astral_fox = 14, void_panda = 10, sun_kirin = 6.5, eclipse_fox = 2.5, heaven_phoenix = 0.9, sun_emperor_dragon = 0.1 } },
}
Config.eggById = {}
for _, e in Config.eggs do
	Config.eggById[e.id] = e
end

-- ===== chests: step on the pad. every = seconds between claims. scale multiplies your per-strike income.
Config.chests = {
	{ id = "daily", name = "Daily Chest", island = 1, every = 86400, coins = 400, chi = 150, gems = 15, streak = true, col = C(255, 210, 80) },
	{ id = "group", name = "Group Chest", island = 1, every = 21600, coins = 300, chi = 300, gems = 10, group = true, col = C(90, 200, 255) },
	{ id = "forge", name = "Forge Strongbox", island = 2, every = 10800, coins = 900, gems = 10, col = C(255, 120, 60) },
	{ id = "frost", name = "Monk's Chi Chest", island = 3, every = 21600, chi = 1200, gems = 15, col = C(140, 220, 255) },
	{ id = "storm", name = "Stormvault", island = 4, every = 21600, coins = 1200, chi = 600, gems = 40, col = C(200, 150, 255) },
	{ id = "light", name = "Chest of Light", island = 4, every = 21600, karma = 60, path = "light", col = C(255, 250, 200) },
	{ id = "dark", name = "Chest of Shadows", island = 4, every = 21600, karma = 60, path = "dark", col = C(120, 40, 80) },
	{ id = "sanctum", name = "Sanctum Hoard", island = 5, every = 10800, coins = 2000, chi = 2000, gems = 60, souls = 5, col = C(255, 90, 200) },
	{ id = "moonwell", name = "Cosmic Vault", island = 6, every = 10800, coins = 3500, chi = 3500, gems = 90, souls = 10, col = C(140, 255, 245) },
	-- one daily chest on every upper island, worth more the higher you climb
	{ id = "daily2", name = "Volcano Daily Chest", island = 2, every = 86400, coins = 2500, chi = 1500, gems = 40, col = C(255, 170, 60) },
	{ id = "daily3", name = "Ice Temple Daily Chest", island = 3, every = 86400, coins = 3500, chi = 3500, gems = 60, col = C(170, 235, 255) },
	{ id = "daily4", name = "Thunder Daily Chest", island = 4, every = 86400, coins = 5000, chi = 5000, gems = 90, souls = 3, col = C(255, 240, 120) },
	{ id = "daily5", name = "Shadow Daily Chest", island = 5, every = 86400, coins = 7000, chi = 7000, gems = 130, souls = 8, col = C(170, 90, 255) },
	{ id = "daily6", name = "Moonwell Daily Chest", island = 6, every = 86400, coins = 10000, chi = 10000, gems = 180, souls = 15, col = C(160, 120, 255) },
	-- daily chests on the rest island halfway up each sky climb (sky = the climb that starts on that island)
	{ id = "sky1", name = "Sky Chest", island = 1, sky = 1, every = 86400, coins = 1500, chi = 1500, gems = 30, col = C(255, 255, 255) },
	{ id = "sky2", name = "Sky Chest", island = 2, sky = 2, every = 86400, coins = 3000, chi = 3000, gems = 50, col = C(255, 255, 255) },
	{ id = "sky3", name = "Sky Chest", island = 3, sky = 3, every = 86400, coins = 5000, chi = 5000, gems = 80, souls = 3, col = C(255, 255, 255) },
	{ id = "sky4", name = "Sky Chest", island = 4, sky = 4, every = 86400, coins = 8000, chi = 8000, gems = 120, souls = 6, col = C(255, 255, 255) },
	{ id = "sky5", name = "Sky Chest", island = 5, sky = 5, every = 86400, coins = 12000, chi = 12000, gems = 180, souls = 10, col = C(255, 255, 255) },
	-- v34: Golden Lotus Heaven, and the rest island on the climb up to it
	{ id = "sunvault", name = "Sun Lotus Treasury", island = 7, every = 10800, coins = 5000, chi = 5000, gems = 130, souls = 15, col = C(255, 210, 80) },
	{ id = "daily7", name = "Golden Lotus Daily Chest", island = 7, every = 86400, coins = 14000, chi = 14000, gems = 250, souls = 22, col = C(255, 220, 110) },
	{ id = "sky6", name = "Sky Chest", island = 6, sky = 6, every = 86400, coins = 17000, chi = 17000, gems = 240, souls = 14, col = C(255, 255, 255) },
}
if Config.GROUP_ID == 0 then
	-- no group yet: same pad and save slot ("group"), but a plain daily chest anyone can open
	local c = Config.chests[2]
	c.name, c.every, c.group = "Bonus Daily Chest", 86400, nil
	c.coins, c.chi, c.gems = 400, 400, 20
end
Config.chestById = {}
for _, c in Config.chests do
	Config.chestById[c.id] = c
end

-- ===== fortune wheel: one free spin a day (+1 with Premium). w = weight.
Config.wheel = {
	{ id = "auto", name = "15 min Auto-Train", w = 22, auto = 900, col = C(90, 200, 255) },
	{ id = "coins", name = "15 min x2 Coins", w = 20, boost = "coins", secs = 900, col = C(255, 210, 60) },
	{ id = "chi", name = "15 min x2 Chi", w = 20, boost = "chi", secs = 900, col = C(60, 220, 200) },
	{ id = "autosell", name = "15 min Auto-Sell", w = 16, boost = "autosell", secs = 900, col = C(120, 230, 110) },
	{ id = "gems", name = "50 Gems", w = 14, gems = 50, col = C(190, 110, 255) },
	{ id = "bigchi", name = "Chi Jackpot", w = 5, chiScale = 3000, col = C(255, 130, 200) },
	{ id = "biggems", name = "250 Gems", w = 2, gems = 250, col = C(255, 90, 90) },
	{ id = "souls", name = "10 Souls", w = 1, souls = 10, col = C(240, 240, 255) },
}

-- ===== karma: pick one path at the Karma Shrine. Karma comes from duels, bosses and the two karma chests.
Config.karma = {
	light = {
		name = "Path of Light", col = C(255, 244, 190),
		skills = {
			{ id = "serenity", name = "Serenity", desc = "Training rings give x2.", karma = 50, souls = 10 },
			{ id = "blessing", name = "Blessing", desc = "+25% boss and chest rewards.", karma = 150, souls = 30 },
			{ id = "harmony", name = "Inner Harmony", desc = "x2 Chi from Kung Fu.", karma = 400, souls = 80 },
		},
	},
	dark = {
		name = "Path of Shadow", col = C(200, 70, 120),
		skills = {
			{ id = "wrath", name = "Wrath", desc = "x2 damage on bosses, +20% damage against players.", karma = 50, souls = 10 },
			{ id = "reaper", name = "Soul Reaper", desc = "x2 Souls from every source.", karma = 150, souls = 30 },
			{ id = "greed", name = "Demon's Greed", desc = "x2 Coins when selling.", karma = 400, souls = 80 },
		},
	},
}

-- ===== Master's trades (Gems)
Config.trades = {
	{ id = "t_auto", name = "30 min Auto-Train", gems = 60, auto = 1800 },
	{ id = "t_coins", name = "30 min x2 Coins", gems = 80, boost = "coins", secs = 1800 },
	{ id = "t_chi", name = "30 min x2 Chi", gems = 80, boost = "chi", secs = 1800 },
	{ id = "t_sell", name = "30 min Auto-Sell", gems = 50, boost = "autosell", secs = 1800 },
	{ id = "t_spin", name = "Extra wheel spin", gems = 100, spin = 1 },
	{ id = "t_souls", name = "5 Souls", gems = 200, souls = 5 },
}

-- ===== store (Robux). Ids stay 0 until the game is published and the products are created.
Config.passes = {
	{ id = "x2coins", name = "x2 Coins", desc = "Double Coins when selling, forever.", robux = 299, passId = 2121419096 },
	{ id = "x2chi", name = "x2 Chi", desc = "Double Chi from Kung Fu, forever.", robux = 299, passId = 2121784964 },
	{ id = "autoswing", name = "Auto Clicker", desc = "Hold to strike, or switch on AUTO and train hands-free. Never runs out.", robux = 249, passId = 2120536900 },
	{ id = "infbelt", name = "Infinite Belt", desc = "Your belt never fills up. Sell whenever you like.", robux = 799, passId = 2120591222 },
	{ id = "petslots", name = "+2 Pet Slots", desc = "Equip two more pets.", robux = 399, passId = 2120500990 },
	{ id = "petslots2", name = "+3 More Pet Slots", desc = "Equip three more pets on top of everything else.", robux = 699, passId = 2121263152 },
	{ id = "clones", name = "x3 Pet Clones", desc = "Every clone makes three pets.", robux = 1499, passId = 2120363131 },
	{ id = "islands", name = "Permanent Islands", desc = "Keep your islands when you rank up.", robux = 499, passId = 2121377106 },
	{ id = "vip", name = "VIP", desc = "x1.2 everything, +1 pet slot and +1 daily wheel spin, forever. Same perks as Roblox Premium.", robux = 349, passId = 2121652919 },
	-- v35: placeholder id (0) until Aaron creates the pass on Roblox; the store says "opens at launch" until then
	{ id = "lucky", name = "Lucky Hatch", desc = "x2 chance for the rare pets in every egg, forever. Stacks with Lucky Potions.", robux = 399, passId = 2126550598 },
}
Config.products = {
	{ id = "gems_s", name = "400 Gems", robux = 49, productId = 3744652342, gems = 400 },
	{ id = "gems_l", name = "2,500 Gems", robux = 249, productId = 3744652580, gems = 2500 },
	{ id = "chi_pack", name = "Chi Pack", robux = 99, productId = 3744652657, chiScale = 20000 },
	{ id = "coin_pack", name = "Coin Pack", robux = 99, productId = 3744653933, coinScale = 20000 },
	{ id = "pet_pack", name = "Launch Pet Pack", robux = 399, productId = 3744654035, pets = { "kirin", "wisp", "starfox" }, limited = true, desc = "Three exclusive launch pets." },
	{ id = "starter_pack", name = "Starter Pack", robux = 149, productId = 3744654126, gems = 600, chiScale = 5000, coinScale = 5000, auto = 1800, pets = { "kitsu" }, desc = "600 Gems, a pile of Coins and Chi, 30 min Auto-Train and a Kitsu Kit." },
	{ id = "gems_xl", name = "10,000 Gems", robux = 799, productId = 3744654227, gems = 10000, desc = "The best value Gems." },
	{ id = "legend_pack", name = "Legend Pack", robux = 999, productId = 3744654320, gems = 6000, chiScale = 60000, coinScale = 60000, auto = 7200, pets = { "phoenix", "dragonling" }, desc = "6,000 Gems, huge Coins and Chi, 2 hours Auto-Train, a Dawn Phoenix and a Cloud Dragonling." },
	{ id = "streak_restore", name = "Restore Daily Streak", robux = 39, productId = 3744654531, restore = true, hidden = true },
	{ id = "skin_oni_warlord", name = "Oni Warlord Skin", robux = 299, productId = 3744654609, skin = "oni_warlord", hidden = true },
	{ id = "skin_void_emperor", name = "Void Emperor Skin", robux = 499, productId = 3744654698, skin = "void_emperor", hidden = true },
	-- v35: placeholder ids (0) until Aaron creates the products on Roblox
	{ id = "lucky_potion", name = "Lucky Potion", robux = 49, productId = 3746654461, boost = "luck", secs = 1800, desc = "30 min of x2 chance for the rare pets in every egg. Stacks with the Lucky Hatch pass." },
	{ id = "power_hour", name = "Power Hour", robux = 99, productId = 3746654622, boosts = { coins = 3600, chi = 3600 }, desc = "1 hour of x2 Coins AND x2 Chi at the same time." },
	-- season pass products (shown in the SEASON window). The pass is a product, not a game pass, because it
	-- has to be bought again each season.
	{ id = "season_premium", name = "Season Pass", robux = 399, productId = 3746654014, seasonPremium = true, hidden = true },
	{ id = "season_plus", name = "Season Pass + 10 Tiers", robux = 899, productId = 3746654141, seasonPremium = true, seasonTiers = 10, hidden = true },
	{ id = "season_tiers5", name = "+5 Season Tiers", robux = 149, productId = 3746654321, seasonTiers = 5, hidden = true },
}
-- ===== v35 Season Pass: a free track and a premium track (bought per season with the season_premium product).
-- Season XP comes from play (strikes, selling, hatching, boss hits, time trained, capped per day) and from Daily
-- Quests (not capped). Every tierXp fills a tier; after the last tier every tierXp more fills a bonus chest.
-- New season: bump id, set starts/ends (unix seconds, UTC) and write new rewards. Old progress resets by itself.
Config.SEASON = {
	id = 1,
	name = "Season 1: Winter Jade",
	starts = 1797379200, -- 16 Dec 2026 00:00 UTC
	ends = 1801440000, -- 1 Feb 2027 00:00 UTC
	tierXp = 1500,
	dayCap = 2500, -- play XP per day (quests are on top)
	questXp = 150, -- each claimed daily quest
	bonusXp = 300, -- the daily quest streak bonus
	-- stat in data.stats -> every `per` of it gives `xp`
	play = {
		strikes = { per = 25, xp = 1 },
		sold = { per = 1, xp = 10 },
		hatched = { per = 1, xp = 15 },
		bossHits = { per = 1, xp = 3 },
		time = { per = 15, xp = 1 },
	},
	extra = { free = { gems = 100 }, premium = { gems = 300, eggBest = true } },
	-- one entry per tier. Rewards use the same keys as every other reward table (see Game.grant).
	rewards = {
		{ free = { gems = 100 }, premium = { gems = 250, boost = "chi", secs = 1800 } },
		{ free = { chiScale = 1500 }, premium = { auto = 1800, coinScale = 3000 } },
		{ free = { spin = 1 }, premium = { gems = 400 } },
		{ free = { gems = 150 }, premium = { boost = "luck", secs = 1800, souls = 5 } },
		{ free = { eggBest = true }, premium = { eggBest = true, eggCount = 3, gems = 300 } },
		{ free = { coinScale = 2000 }, premium = { souls = 10, spin = 1 } },
		{ free = { auto = 900 }, premium = { gems = 500 } },
		{ free = { gems = 200 }, premium = { spin = 2, boost = "coins", secs = 3600 } },
		{ free = { souls = 5 }, premium = { chiScale = 8000, gems = 300 } },
		{ free = { gems = 250, boost = "chi", secs = 1800 }, premium = { pets = { "frostjade_owl" }, gems = 500 } },
		{ free = { chiScale = 3000 }, premium = { auto = 3600 } },
		{ free = { spin = 1 }, premium = { gems = 600 } },
		{ free = { gems = 250 }, premium = { boost = "luck", secs = 3600, eggBest = true } },
		{ free = { eggBest = true }, premium = { souls = 15 } },
		{ free = { coinScale = 4000, auto = 900 }, premium = { gems = 800, spin = 2 } },
		{ free = { gems = 300 }, premium = { coinScale = 12000, chiScale = 12000 } },
		{ free = { souls = 5 }, premium = { eggBest = true, eggCount = 3 } },
		{ free = { spin = 1, boost = "coins", secs = 1800 }, premium = { gems = 900 } },
		{ free = { gems = 300 }, premium = { auto = 5400, souls = 10 } },
		{ free = { skin = "winter_wanderer", gems = 300 }, premium = { gems = 1200, boost = "luck", secs = 3600 } },
		{ free = { chiScale = 6000 }, premium = { spin = 3 } },
		{ free = { gems = 350 }, premium = { souls = 20 } },
		{ free = { eggBest = true, eggCount = 2 }, premium = { gems = 1200 } },
		{ free = { auto = 1800 }, premium = { eggBest = true, eggCount = 5 } },
		{ free = { gems = 400, souls = 5 }, premium = { skin = "frostjade_emperor", gems = 1000 } },
		{ free = { coinScale = 8000 }, premium = { coinScale = 25000, chiScale = 25000 } },
		{ free = { spin = 2 }, premium = { gems = 1500, souls = 20 } },
		{ free = { gems = 500 }, premium = { boost = "luck", secs = 7200, spin = 3 } },
		{ free = { eggBest = true, eggCount = 3, souls = 10 }, premium = { gems = 2500 } },
		{ free = { pets = { "snow_lantern_fox" }, gems = 1000 }, premium = { pets = { "winter_jade_dragon" }, gems = 3000, souls = 30 } },
	},
}
Config.LUCK_RARE_WEIGHT = 10 -- egg pool entries lighter than this count as "rare" for Lucky Hatch and Lucky Potions

-- ===== daily rewards: a seven day calendar, free every day. Miss a day and it starts again from day 1,
-- unless the streak is restored (Robux). Day 7 loops back to day 1.
Config.daily = {
	{ gems = 150, chiScale = 400, text = "150 Gems + Chi" },
	{ auto = 1800, coinScale = 600, text = "30 min Auto-Train + Coins" },
	{ gems = 400, boost = "chi", secs = 1800, text = "400 Gems + 30 min x2 Chi" },
	{ spin = 2, chiScale = 2000, text = "2 wheel spins + big Chi" },
	{ gems = 800, eggBest = true, text = "800 Gems + your best egg" },
	{ gems = 600, souls = 10, boost = "coins", secs = 3600, text = "600 Gems, 10 Souls, 1 hour x2 Coins" },
	{ gems = 2500, spin = 2, pets = { "kirin" }, text = "2,500 Gems, 2 spins and an Epic Ember Kirin" },
}
-- ===== daily quests: three a day picked from this pool. Each one pays on its own; finishing all three claims the
-- streak bonus. Doing them on days in a row climbs the 7 day bonus track (it loops after day 7, the streak keeps
-- counting). Progress is counted from the player's stats at the moment the day's quests were rolled.
Config.QUESTS_PER_DAY = 3
Config.quests = {
	{ id = "strikes", stat = "strikes", goal = 1000, text = "Strike 1,000 times", reward = { gems = 60, chiScale = 300 } },
	{ id = "sold", stat = "sold", goal = 12, text = "Sell your belt 12 times", reward = { gems = 60, coinScale = 300 } },
	{ id = "hatched", stat = "hatched", goal = 6, text = "Hatch 6 pets", reward = { gems = 80, chiScale = 200 } },
	{ id = "boss", stat = "bossHits", goal = 30, text = "Hit a boss 30 times", reward = { gems = 80, souls = 2 } },
	{ id = "time", stat = "time", goal = 1500, text = "Train for 25 minutes", reward = { gems = 60, auto = 600 } },}
Config.questBonus = {
	{ gems = 200, boost = "chi", secs = 900, text = "200 Gems + 15 min x2 Chi" },
	{ gems = 300, auto = 1200, text = "300 Gems + 20 min Auto-Train" },
	{ gems = 400, spin = 1, text = "400 Gems + 1 wheel spin" },
	{ gems = 500, souls = 5, boost = "coins", secs = 1800, text = "500 Gems, 5 Souls, 30 min x2 Coins" },
	{ gems = 700, eggBest = true, text = "700 Gems + your best egg" },
	{ gems = 900, spin = 2, text = "900 Gems + 2 wheel spins" },
	{ gems = 2000, souls = 15, eggBest = true, eggCount = 3, boost = "chi", secs = 3600, text = "2,000 Gems, 15 Souls, 3 best eggs, 1 hour x2 Chi" },
}
Config.PREMIUM = { mult = 1.2, slots = 1, spins = 1 }
-- Friend Boost: +10% Might, Chi and belt size for each Roblox friend in the same server, up to 5 friends (+50%)
Config.FRIEND_BOOST = 0.1
Config.FRIEND_MAX = 5

-- ===== promo codes (one per TikTok, see docs/PROMO.md)
Config.codes = {
	-- beginner boost, about 5 to 7 minutes of early play: enough Coins for the first Sky Jump (30K) plus a
	-- better blade, enough Chi for a few Kung Fu styles, a free Meadow Egg and 100 Gems
	START100 = { coins = 35000, chi = 6000, gems = 100, egg = "meadow" },
	-- five times the START100 reward (Aaron, Dec 13 2026)
	START500 = { coins = 175000, chi = 30000, gems = 500, egg = "meadow", eggCount = 5 },
	-- three times the START100 reward
	SECRET2929 = { coins = 105000, chi = 18000, gems = 300, egg = "meadow", eggCount = 3 },
	NINJA100 = { chi = 1000 },
	SWORDDROP = { coins = 5000 },
	KUNGFUCHI = { chi = 15000 },
	FIRSTEGG = { egg = "meadow" },
	DOJOLAUNCH = { chi = 5000, gems = 500 },
	AUTOTRAIN = { auto = 900 },
	SOULS5 = { souls = 5 },
	SOULS20 = { souls = 20 },
	-- the first three reels
	-- same reward as START100, once per player each
	ASSASSIN = { coins = 35000, chi = 6000, gems = 100, egg = "meadow" },
	BONKLOG = { coins = 35000, chi = 6000, gems = 100, egg = "meadow" },
	CELESTIAL = { coins = 35000, chi = 6000, gems = 100, egg = "meadow" },
}

-- ===== leaderboards (stat key in data.stats, title)
Config.boards = {
	{ "might", "Most Might" }, { "coins", "Most Coins Earned" }, { "chi", "Most Chi" }, { "rank", "Highest Rank" },
	{ "bossHits", "Top Boss Hits" }, { "bossKills", "Boss Slayers" }, { "duels", "Duel Wins" }, { "clones", "Pet Clones" },
	{ "hatched", "Eggs Hatched" }, { "evolves", "Pets Evolved" }, { "jump", "Highest Jump" }, { "strikes", "Most Strikes" },
	{ "karma", "Karma" }, { "time", "Time Trained" },
}

-- ===== events
Config.ORB_EVERY = 240 -- orb shower
Config.BOSS_EVERY = 300
Config.RUN_SPEED = 27 -- beginner speed buff: well above the Roblox default of 16
Config.AIR_JUMP = { speed = 58, float = 0.35 } -- air jumps rise 13.2 studs and hang: 35% of gravity is cancelled until you land
-- v34 bomb clouds: in 0.7s a player who runs off and jumps twice is about 28 studs from the centre, so a 26-stud
-- blast is just escapable with two quick jumps, and anyone who hesitates is thrown
Config.BOMB_FUSE = 0.7
Config.BOMB_RADIUS = 26
Config.AMBIENT_ORBS = 11 -- Chi and Coin orbs lying around each island
Config.HILL_ISLAND = 3 -- King of the Hill zone: stand on it for passive Chi
-- v34: overall progression is 20% slower. Might and Chi per strike (and so Coins from selling, and every
-- chest, wheel, boss and quest reward that scales from income) and earned Gems are multiplied by this.
-- Robux purchases and codes always pay in full.
Config.PROGRESSION = 0.8
Config.PETXP_ISLAND = 4 -- pet training ground: x4 pet XP
Config.PET_TRAINERS = { [4] = 4, [7] = 6 } -- island -> pet XP multiplier of its training ground (v34: x6 on Golden Lotus Heaven)

-- v34: earned Gems follow Config.PROGRESSION too (chests, wheel, daily calendar, quests, the group reward).
-- Codes, dev products and Gem prices are left alone. Shown texts are rewritten so they match what is paid.
do
	local function commas(n: number): string
		local s = tostring(n)
		while true do
			local k
			s, k = string.gsub(s, "^(%d+)(%d%d%d)", "%1,%2")
			if k == 0 then
				return s
			end
		end
	end
	local function cut(r, textKey: string?)
		if r.gems then
			local old = r.gems
			r.gems = math.max(1, math.floor(old * Config.PROGRESSION / 5 + 0.5) * 5) -- keep round numbers
			if textKey and r[textKey] then
				r[textKey] = string.gsub(r[textKey], commas(old) .. " Gems", commas(r.gems) .. " Gems", 1)
			end
		end
	end
	for _, c in Config.chests do
		c.gems = c.gems and math.max(1, math.floor(c.gems * Config.PROGRESSION + 0.5)) or nil
	end
	for _, w in Config.wheel do
		cut(w, "name")
	end
	for _, r in Config.daily do
		cut(r, "text")
	end
	for _, r in Config.questBonus do
		cut(r, "text")
	end
	for _, q in Config.quests do
		cut(q.reward)
	end
	cut(Config.GROUP_REWARD)
end

return Config
