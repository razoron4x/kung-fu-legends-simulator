-- Chi Ascendant: all game data in one place (ranks, islands, blades, kung fu styles, pets, auras, eggs, codes).
-- Numbers are tuned so a click-trainer feels fast early and slow late. Every price is shown to the player.
local C = Color3.fromRGB
local Config = {}

Config.TITLE = "Chi Ascendant"
Config.SAVE_KEY = "ChiAscendant_v1"
Config.MAX_CPS = 7 -- server cap on strikes per second per player

-- Six elements. Matching sword + style + aura gives Elemental Harmony (improvement #1).
Config.elements = {
	fire = { name = "Fire", c1 = C(255, 120, 40), c2 = C(255, 214, 80) },
	water = { name = "Water", c1 = C(60, 170, 255), c2 = C(170, 245, 255) },
	wind = { name = "Wind", c1 = C(150, 255, 200), c2 = C(235, 255, 245) },
	earth = { name = "Earth", c1 = C(120, 200, 80), c2 = C(220, 190, 110) },
	lightning = { name = "Storm", c1 = C(190, 130, 255), c2 = C(255, 255, 140) },
	spirit = { name = "Spirit", c1 = C(255, 110, 200), c2 = C(255, 235, 170) },
}

Config.rarity = {
	{ name = "Common", color = C(214, 222, 240) },
	{ name = "Uncommon", color = C(92, 232, 110) },
	{ name = "Rare", color = C(64, 170, 255) },
	{ name = "Epic", color = C(196, 92, 255) },
	{ name = "Legendary", color = C(255, 196, 44) },
}

-- Ranks: Mastery needed. Rank-up costs Chi too (so both paths matter).
Config.ranks = {
	{ name = "Initiate", need = 0, chi = 0 },
	{ name = "Blade Novice", need = 60, chi = 20 },
	{ name = "Disciple", need = 300, chi = 150 },
	{ name = "Adept", need = 1200, chi = 900 },
	{ name = "Warden", need = 4500, chi = 5000 },
	{ name = "Sentinel", need = 16000, chi = 28000 },
	{ name = "Master", need = 55000, chi = 150000 },
	{ name = "Grand Master", need = 180000, chi = 800000 },
	{ name = "Sage", need = 600000, chi = 4.5e6 },
	{ name = "Ascendant", need = 2e6, chi = 25e6 },
	{ name = "Dragon Sage", need = 7e6, chi = 140e6 },
	{ name = "Immortal", need = 25e6, chi = 800e6 },
}
Config.REBIRTH_RANK = 9 -- must be at least this rank index (Sage)

-- Islands unlock by rank. mult scales coins, chi and mastery gained while standing on that island's ring.
Config.islands = {
	{ id = 1, name = "Lantern Meadow", rank = 1, mult = 1, element = "wind", sky = C(255, 196, 150), ground = C(112, 190, 96), accent = C(255, 120, 90), pos = Vector3.new(0, 300, 0), blurb = "Where every path begins." },
	{ id = 2, name = "Ember Forge", rank = 3, mult = 3, element = "fire", sky = C(255, 140, 90), ground = C(96, 70, 64), accent = C(255, 140, 40), pos = Vector3.new(420, 380, -120), blurb = "Anvils that never cool." },
	{ id = 3, name = "Frostbell Monastery", rank = 5, mult = 8, element = "water", sky = C(170, 215, 255), ground = C(214, 236, 250), accent = C(110, 200, 255), pos = Vector3.new(760, 470, 260), blurb = "Silent bells, patient monks." },
	{ id = 4, name = "Tempest Spire", rank = 7, mult = 20, element = "lightning", sky = C(130, 110, 200), ground = C(70, 70, 100), accent = C(210, 160, 255), pos = Vector3.new(540, 580, 700), blurb = "Storms circle the tower." },
	{ id = 5, name = "Jade Canopy", rank = 9, mult = 55, element = "earth", sky = C(160, 235, 180), ground = C(60, 150, 100), accent = C(110, 255, 160), pos = Vector3.new(-60, 690, 900), blurb = "A forest in the clouds." },
	{ id = 6, name = "Moonwell Sanctum", rank = 11, mult = 150, element = "spirit", sky = C(150, 140, 235), ground = C(90, 80, 150), accent = C(255, 130, 220), pos = Vector3.new(-620, 800, 640), blurb = "Where spirits come to drink." },
	{ id = 7, name = "Sunfall Citadel", rank = 12, mult = 400, element = "fire", sky = C(255, 214, 120), ground = C(220, 170, 70), accent = C(255, 230, 120), pos = Vector3.new(-800, 930, 60), blurb = "The last light before the stars." },
}

-- Blades: coin multiplier, price in coins.
Config.swords = {
	{ id = "bokken", name = "Training Bokken", element = "earth", mult = 1, price = 0, tier = 1, len = 3.4, w = 0.34, col = C(196, 150, 96), glow = C(255, 220, 160) },
	{ id = "ironwind", name = "Ironwind Katana", element = "wind", mult = 2, price = 400, tier = 1, len = 4.0, w = 0.32, col = C(200, 214, 230), glow = C(160, 255, 210), curve = 0.05 },
	{ id = "emberfang", name = "Emberfang Tanto", element = "fire", mult = 4, price = 3000, tier = 2, len = 2.7, w = 0.46, col = C(70, 40, 40), glow = C(255, 110, 40), curve = 0.03 },
	{ id = "frostthorn", name = "Frostthorn Saber", element = "water", mult = 8, price = 20000, tier = 2, len = 4.2, w = 0.4, col = C(190, 230, 255), glow = C(90, 200, 255), curve = 0.07 },
	{ id = "stormcaller", name = "Stormcaller Odachi", element = "lightning", mult = 16, price = 120000, tier = 3, len = 5.4, w = 0.42, col = C(90, 80, 140), glow = C(230, 190, 255), curve = 0.05 },
	{ id = "jadeserpent", name = "Jade Serpent Dao", element = "earth", mult = 32, price = 700000, tier = 3, len = 4.4, w = 0.7, col = C(60, 170, 110), glow = C(150, 255, 190), curve = 0.1 },
	{ id = "moonshard", name = "Moonshard Nodachi", element = "spirit", mult = 64, price = 4e6, tier = 4, len = 5.6, w = 0.36, col = C(210, 200, 255), glow = C(255, 130, 220), curve = 0.06 },
	{ id = "sunfall", name = "Sunfall Blade", element = "fire", mult = 128, price = 25e6, tier = 4, len = 4.8, w = 0.62, col = C(255, 214, 110), glow = C(255, 150, 40), curve = 0.04 },
	{ id = "voidreaver", name = "Void Reaver", element = "spirit", mult = 256, price = 150e6, tier = 5, len = 5.8, w = 0.55, col = C(30, 20, 60), glow = C(190, 90, 255), curve = 0.09 },
	{ id = "dragonedge", name = "Dragon Emperor's Edge", element = "lightning", mult = 512, price = 900e6, tier = 5, len = 6.4, w = 0.7, col = C(255, 224, 120), glow = C(120, 220, 255), curve = 0.05 },
}

-- Kung Fu styles: chi multiplier, price in chi, three moves (each maps to an animation in Anims.luau).
Config.styles = {
	{ id = "wanderer", name = "Wanderer's Fist", element = "earth", mult = 1, price = 0, tier = 1, moves = { { "Jab", "jab" }, { "Cross", "cross" }, { "Hook", "hook" } } },
	{ id = "crane", name = "Crane Stance", element = "wind", mult = 2, price = 300, tier = 1, moves = { { "Wing Sweep", "sweep" }, { "Beak Strike", "jab" }, { "Sky Kick", "kick" } } },
	{ id = "tiger", name = "Tiger Claw", element = "fire", mult = 4, price = 2500, tier = 2, moves = { { "Claw Rake", "rake" }, { "Pounce", "uppercut" }, { "Roar Burst", "slam" } } },
	{ id = "drunken", name = "Drunken Palm", element = "water", mult = 8, price = 15000, tier = 2, moves = { { "Sway Palm", "palm" }, { "Stumble Kick", "kick" }, { "Flask Splash", "sweep" } } },
	{ id = "thunder", name = "Thunder Monkey", element = "lightning", mult = 16, price = 90000, tier = 3, moves = { { "Chain Snap", "jab" }, { "Flip Kick", "spinkick" }, { "Static Barrage", "rake" } } },
	{ id = "mantis", name = "Mantis Cascade", element = "earth", mult = 32, price = 500000, tier = 3, moves = { { "Scythe Cut", "sweep" }, { "Twin Palm", "palm" }, { "Quake Drop", "slam" } } },
	{ id = "lotus", name = "Phantom Lotus", element = "spirit", mult = 64, price = 3e6, tier = 4, moves = { { "Petal Palm", "palm" }, { "Wraith Kick", "spinkick" }, { "Bloom Burst", "slam" } } },
	{ id = "dragon", name = "Heavenly Dragon", element = "fire", mult = 128, price = 20e6, tier = 5, moves = { { "Dragon Fang", "uppercut" }, { "Tail Whip", "spinkick" }, { "Heaven's Roar", "slam" } } },
}

-- Auras (bought with Chi). tier drives particle intensity.
Config.auras = {
	{ id = "lotus", name = "Lotus Glow", element = "spirit", price = 500, tier = 1, bonus = 0.05 },
	{ id = "ember", name = "Ember Veil", element = "fire", price = 6000, tier = 2, bonus = 0.1 },
	{ id = "tidal", name = "Tidal Mantle", element = "water", price = 40000, tier = 2, bonus = 0.15 },
	{ id = "gale", name = "Gale Spiral", element = "wind", price = 250000, tier = 3, bonus = 0.25 },
	{ id = "stone", name = "Stoneheart Halo", element = "earth", price = 1.5e6, tier = 3, bonus = 0.35 },
	{ id = "storm", name = "Stormcrown", element = "lightning", price = 12e6, tier = 4, bonus = 0.5 },
	{ id = "starfall", name = "Starfall Radiance", element = "spirit", price = 90e6, tier = 4, bonus = 0.75 },
	{ id = "dragonsoul", name = "Dragon Soul", element = "fire", price = 700e6, tier = 5, bonus = 1.25 },
}

-- Pets: small helpers that boost Chi gain. shape drives the procedural model (see PetModel.luau).
Config.pets = {
	{ id = "mochi", name = "Mochi Bun", rarity = 1, boost = 0.05, shape = "bunny", c1 = C(255, 240, 245), c2 = C(255, 170, 200) },
	{ id = "kitsu", name = "Kitsu Kit", rarity = 1, boost = 0.07, shape = "fox", c1 = C(255, 160, 80), c2 = C(255, 245, 230) },
	{ id = "tanuki", name = "Tanuki Tum", rarity = 2, boost = 0.12, shape = "tanuki", c1 = C(150, 110, 80), c2 = C(60, 44, 40) },
	{ id = "hoot", name = "Moon Hoot", rarity = 2, boost = 0.15, shape = "owl", c1 = C(180, 170, 230), c2 = C(255, 240, 190) },
	{ id = "bamboo", name = "Bamboo Bao", rarity = 3, boost = 0.25, shape = "panda", c1 = C(250, 250, 250), c2 = C(40, 40, 50) },
	{ id = "wisp", name = "Spirit Wisp", rarity = 3, boost = 0.32, shape = "wisp", c1 = C(130, 255, 235), c2 = C(255, 255, 255) },
	{ id = "dragonling", name = "Cloud Dragonling", rarity = 4, boost = 0.55, shape = "dragon", c1 = C(90, 220, 170), c2 = C(255, 230, 120) },
	{ id = "kirin", name = "Ember Kirin", rarity = 4, boost = 0.7, shape = "kirin", c1 = C(255, 130, 70), c2 = C(255, 220, 130) },
	{ id = "phoenix", name = "Dawn Phoenix", rarity = 5, boost = 1.2, shape = "bird", c1 = C(255, 90, 50), c2 = C(255, 220, 90) },
	{ id = "starfox", name = "Nine-Tail Starfox", rarity = 5, boost = 1.6, shape = "fox9", c1 = C(210, 190, 255), c2 = C(255, 120, 220) },
}
Config.petById = {}
for _, p in Config.pets do
	Config.petById[p.id] = p
end
Config.PET_SLOTS = 3 -- +1 every 2 rebirths, max 6

-- Eggs: weights over pet ids. Odds are shown in the shop.
Config.eggs = {
	{ id = "meadow", name = "Meadow Egg", price = 800, currency = "coins", island = 1, color = C(255, 214, 140), pool = { mochi = 55, kitsu = 35, tanuki = 9, bamboo = 1 } },
	{ id = "forge", name = "Forge Egg", price = 40000, currency = "coins", island = 2, color = C(255, 130, 70), pool = { kitsu = 30, tanuki = 38, hoot = 20, kirin = 9, phoenix = 3 } },
	{ id = "frost", name = "Frostbell Egg", price = 2e6, currency = "coins", island = 3, color = C(150, 220, 255), pool = { hoot = 35, bamboo = 33, wisp = 20, dragonling = 9, starfox = 3 } },
	{ id = "celestial", name = "Celestial Egg", price = 120e6, currency = "chi", island = 5, color = C(220, 160, 255), pool = { wisp = 30, dragonling = 35, kirin = 22, phoenix = 8, starfox = 5 } },
}
Config.eggById = {}
for _, e in Config.eggs do
	Config.eggById[e.id] = e
end

-- Pet fusion (improvement #6): 3 of the same pet become one random pet of the next rarity.
Config.FUSE_COUNT = 3

-- Promo codes (one per TikTok, see docs/PROMO.md). reward = { coins, chi, egg }
Config.codes = {
	NINJA100 = { coins = 5000, chi = 500 },
	SWORDDROP = { coins = 25000 },
	KUNGFUCHI = { chi = 4000 },
	FIRSTEGG = { egg = "meadow" },
	DOJOLAUNCH = { coins = 15000, chi = 2000, egg = "meadow" },
}

-- Chi orbs rain (improvement #5) and guardian bosses (improvement #4)
Config.ORB_EVERY = 240
Config.BOSS_EVERY = 300

return Config
