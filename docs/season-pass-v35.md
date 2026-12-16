# v35: Season Pass and new monetization

Built on top of v34 (branch `v34-islands-update`). Nothing has been created on Roblox yet. Every new pass and product uses id `0` until Aaron makes it. With id 0 the game says "The store opens when the game launches", so nothing breaks before then.

## What's new

### Season Pass ("Season 1: Winter Jade")
- **30 tiers.** Each tier has a free reward and a premium reward. Tiers 10, 20, 25 and 30 hold the exclusive rewards.
- **Season XP** fills the tiers. Each tier needs 1,500 XP, so all 30 take 45,000 XP.
  - Playing gives XP: 1 per 25 strikes, 10 per belt sale, 15 per hatch, 3 per boss hit and 1 per 15 seconds trained. Play XP is capped at 2,500 a day.
  - Daily Quests give XP on top of the cap: 150 for each quest and 300 for the streak bonus.
  - A hardcore player finishes in about 14 days. Someone who plays an hour a day and does their quests finishes in about 3.5 weeks. The season runs about 6.5 weeks.
- **Premium** costs 399 R$ per season. It is a developer product, not a game pass, because players buy it again every season. **Pass + 10 Tiers** costs 899 R$, and **+5 Tiers** costs 149 R$.
- **After tier 30**, every extra 1,500 XP fills a bonus chest: 100 Gems on the free track, or 300 Gems plus your best egg with Premium.
- **Exclusive rewards** (never in eggs or shops):
  - Free tier 20: **Winter Wanderer** outfit
  - Free tier 30: **Snow Lantern Fox** pet
  - Premium tier 10: **Frostjade Owl** pet
  - Premium tier 25: **Frostjade Emperor** outfit
  - Premium tier 30: **Winter Jade Dragon** pet
- **Season pets grow as you climb.** Their power depends on the highest island the owner has discovered, so they stay useful from island 1 to island 7. The Winter Jade Dragon goes from +400% on island 1 to +600,000% on island 7, about the level of a Lotus Sun Egg Ultra Mythic.
- **Where players see it:** an always-on **SEASON T#** button under the rank bar (it turns green with a "!" when a reward is waiting), a Season Pass row at the top of the STORE, and the outfits in the CLOTHES tab.
- **Dates:** the season runs from 16 Dec 2026 to 1 Feb 2027 (UTC). It is set as `Config.SEASON.starts` / `ends`.
- **Next season:** bump `Config.SEASON.id`, set new dates and write a new `rewards` list. Everyone's progress resets on its own.

### Lucky Hatch (game pass, 399 R$)
Doubles the chance of rare pets in every egg, forever. "Rare" means any pool entry with a weight under 10, for example Bamboo Bao in the Meadow Egg or Dawn Phoenix in the Volcano Egg.

### Lucky Potion (product, 49 R$)
30 minutes of the same x2 rare-pet luck. It stacks with the pass, so both together give x3. A purple **x2 LUCK** timer shows under the rank bar. Premium Season tiers 4, 13, 20 and 28 also give potions.

### Power Hour (product, 99 R$)
1 hour of x2 Coins and x2 Chi together.

## What Aaron needs to create on Roblox
Creator Hub → Kung Fu Legends → Monetization. Then paste each new id into `src/shared/Config.luau`, replacing the `0`.

| Type | Name on Roblox | Price | Config entry to fill |
|---|---|---|---|
| Game pass | Lucky Hatch | 399 R$ | `Config.passes` → `lucky` → `passId` |
| Developer product | Season Pass (Season 1) | 399 R$ | `Config.products` → `season_premium` → `productId` |
| Developer product | Season Pass + 10 Tiers | 899 R$ | `season_plus` → `productId` |
| Developer product | +5 Season Tiers | 149 R$ | `season_tiers5` → `productId` |
| Developer product | Lucky Potion (30 min) | 49 R$ | `lucky_potion` → `productId` |
| Developer product | Power Hour (1 hour) | 99 R$ | `power_hour` → `productId` |

The season products can be reused next season. Only the in-game season id changes, so the same product ids keep working.

## Testing in Studio
- `SENSEIMAX` (owner only) now also turns on this season's Premium track.
- XP starts counting as soon as you strike, sell, hatch or claim a quest. The SEASON button shows your tier.

## Icon briefs (AI art, made in Dreamina on the PC)
The style matches the existing set: a glossy, chunky 3D cartoon game icon, square, with a transparent background, a single centred subject, a thick soft outline and strong rim light. No text. Save each with the file name shown, and the game picks it up once it is in `ArtIds`.

1. **pass_lucky: Lucky Hatch.** A cracked golden pet egg bursting with light. A four-leaf clover made of green jade floats in front of it, with gold sparkles and two tiny rainbow stars. Colours: gold, jade green, white glow.
2. **product_lucky_potion: Lucky Potion.** A round glass potion flask with a cork, filled with swirling glowing green liquid. A small gold clover charm hangs on a red string around the neck, and sparkles rise out of it. Colours: emerald green, gold, red string.
3. **product_power_hour: Power Hour.** A gold hourglass with the sand glowing. On its left is a stack of gold coins, and on its right a teal Chi orb with a swirl symbol. Lightning sparks surround it. Colours: gold, teal, white.
4. **product_season_premium: Season Pass emblem.** A jade-green and ice-blue shield crest crowned with a small golden dragon. A snowflake sits in the middle, with frost crystals on the edges and gold trim. This is the season's logo, shown in the store row and the SEASON window. Colours: jade green, ice blue, gold.
5. **pet_snow_lantern_fox: Snow Lantern Fox** (Legendary). A fluffy white fox with jade-green ear tips and tail tip, holding a small glowing paper lantern in its mouth, with snowflakes around it. Colours: snow white, jade green, warm lantern glow.
6. **pet_frostjade_owl: Frostjade Owl** (Mythic). A round ice-blue owl with jade-green wing feathers and frost-crystal brows. Its eyes glow cyan, and a faint halo of snowflakes circles it. Colours: ice blue, jade green, cyan glow.
7. **pet_winter_jade_dragon: Winter Jade Dragon** (Ultra Mythic, the season's top prize). A coiled serpentine jade dragon with white-ice horns and a frosty mane. Ice crystals grow along its spine, a glowing frost breath swirls around it, and it has the rarity 7 glow and sparkles. Colours: jade green, white ice, cyan glow.
8. **skin_winter_wanderer: Winter Wanderer outfit** (Legendary). A chibi ninja in a snow-white travelling coat with a fur-trimmed straw kasa hat, a long jade-green scarf blowing to one side and drifting snow. Front three-quarter view, matching the other skin icons.
9. **skin_frostjade_emperor: Frostjade Emperor outfit** (Ultra Mythic). A chibi warrior in jade and ice armour with gold trim, dragon horns, a small crown and a long pale-blue frost cape. Ice shards orbit them, with the rarity 7 glow. Front three-quarter view.

The same art can be the 512x512 image Aaron uploads for the Roblox pass and products: use 1 for Lucky Hatch, 4 for the season products, 2 for Lucky Potion and 3 for Power Hour.
