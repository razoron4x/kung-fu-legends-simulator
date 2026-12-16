# Icon plan for the v34 islands update

Nothing below has been generated yet. It waits for Aaron's yes.

## Goal
One square icon per new item, in the same glossy, chunky simulator style as the current icons. Each rarity step looks clearly richer than the one before:
- Rarity 7: glow and sparkles.
- Rarity 8: adds a halo ring and light rays.
- Rarity 9 (new top tier): gold and white god-rays, floating petals and a radiant frame.

## Reference
The current rarity 7 icons, Dragon God of Legends and Void Emperor, attached to every request so the style matches.

## Items (34 icons)
| Group | Items | Count |
|---|---|---|
| Pets | Golden Lotus Koi, Dawn Crane, Void Lotus Panda, Sunfire Qilin, Eclipse Nine-Tail, Heavenly Sun Phoenix, Eternal Sun Emperor Dragon | 7 |
| Swords | Dawnpetal Katana, Golden Lotus Glaive, Voidpetal Nodachi, Phoenix Plume Blade, Heavenly Lotus Staffblade, Eclipse Crown Odachi, Sun Throne Cleaver, Blade of the Eternal Sun | 8 |
| Styles | Dawn Lotus Palm, Void Serpent Coil, Golden Crane Heaven Dance, Phoenix Emperor Fist, Eclipse Monk Mastery, Eternal Sun Heaven Kung Fu | 6 |
| Auras | Voidflame Mantle, Golden Lotus Corona, Wings of Heaven | 3 |
| Egg and chests | Lotus Sun Egg, Sun Lotus Treasury, Golden Lotus Daily Chest, Sky Chest 6 | 4 |
| Star | Sun Lotus Star | 1 |
| Belts and elements (one Gemini sheet) | Dawn, Golden Lotus, Sunfire, Heavenly and Eternal Sun sashes, plus the Void and Solar element orbs | 1 sheet, 7 icons |

## Tools and cost
- **ChatGPT (your Premium plan): 27 images**, one per prompt. This is included in your subscription, so there is no extra charge. It runs about 8 images an hour, so it takes 3 to 4 hours.
- **Gemini: 1 image**, a 4x2 sheet with the reference attached. I cut it into 7 icons with code.
- **Higgsfield: 0 credits** in this plan. I would use it only if a ChatGPT result is not good enough, and I would ask you first.
- **Budget cap: $0 extra.**

## Prompt template (ChatGPT)
> Roblox simulator game item icon, square 1024x1024, transparent background, single centered subject: {ITEM} — {DESCRIPTION}. Glossy chunky 3D cartoon render, thick soft outline, strong rim light, saturated colors {C1} and {C2}. Rarity {R} frame effect: {TIER FX}. Match the style of the attached reference icon. No text, no letters, no watermark, no border box.

Each item's {DESCRIPTION} comes from its shape and colors in Config.luau. For example, the Eternal Sun Emperor Dragon prompt reads:
> "coiled serpentine dragon with a golden sun crown, white-gold scales, flaming mane"

## Process
1. Make one icon, the Eternal Sun Emperor Dragon, and check it with you.
2. Do the rest one at a time, with no automatic retries.
3. Make the Gemini sheet last.
4. Store the art locally in `assets/art/icons`. Nothing is uploaded to Roblox without your OK.
