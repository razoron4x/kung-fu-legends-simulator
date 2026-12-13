# Store page and Robux items

Everything needed to set up the Kung Fu Legends Simulator page on a Roblox account.

## Description (set on the Creator Dashboard, 2026-12-12)

```
⚔️ SWING. TRAIN. BECOME A KUNG FU LEGEND! ⚔️

Start as a rookie and punch, kick and slash your way to the top of the sky!

🥋 TRAIN your Might and Chi and learn wild Kung Fu styles
🗡️ COLLECT epic blades and giant scythes
🎽 RANK UP through 25 belts
👘 UNLOCK 16 outfits, from Student Gi to Void Emperor
🏝️ CLIMB 5 sky islands: Lantern Meadow, Volcano Dojo, Ice Mountain Temple, Thunder Tower and Shadow Demon Palace
☁️ JUMP across exploding clouds with multi-jumps
🐉 HATCH pets and hunt for ultra rare Mythics
✨ AWAKEN 15 glowing auras
🥊 DUEL other players in the arena
🎁 GRAB daily rewards

👍 Like and ⭐ favorite for more updates!
```

Content questions: no 16+ content, no 18+ content. Genre: Action.

## Thumbnails (1920x1080, in `assets/thumbs`), in page order

1. t0_main_roblox_banner
2. t7_unlock_epic_outfits
3. t8_awaken_your_aura
4. t3_climb_the_sky
5. t4_hatch_legendary
6. t5_train_chi_split
7. t6_hatch_mythic
8. s2_glacier_knight_cloud_climb
9. s1_void_emperor_demon_aura
10. s3_shadow_demon_palace

Icon: `assets/icon/Kung Fu Legends - Icon v2 Soul Warden (512).png`.

## Game passes

The ids in `src/shared/Config.luau` belong to the account that created them. On a new account each one is made again and its new id goes into Config.

| Config id | Name | Robux | Description |
|---|---|---|---|
| x2coins | x2 Coins | 299 | Double Coins when selling, forever. |
| x2chi | x2 Chi | 299 | Double Chi from Kung Fu, forever. |
| autoswing | Auto Clicker | 249 | Hold to strike, or switch on AUTO and train hands-free. Never runs out. |
| infbelt | Infinite Belt | 799 | Your belt never fills up. Sell whenever you like. |
| petslots | +2 Pet Slots | 399 | Equip two more pets. |
| petslots2 | +3 More Pet Slots | 699 | Equip three more pets on top of everything else. |
| clones | x3 Pet Clones | 1499 | Every clone makes three pets. |
| islands | Permanent Islands | 499 | Keep your islands when you rank up. |
| vip | VIP | 349 | x1.2 everything, +1 pet slot and +1 daily wheel spin, forever. |

## Developer products

| Config id | Name | Robux | Description |
|---|---|---|---|
| gems_s | 400 Gems | 49 | 400 Gems for clones, the Old Master and auras. |
| gems_l | 2,500 Gems | 249 | 2,500 Gems for clones, the Old Master and auras. |
| chi_pack | Chi Pack | 99 | A big burst of Chi that scales with your power. |
| coin_pack | Coin Pack | 99 | A big pile of Coins that scales with your power. |
| pet_pack | Launch Pet Pack | 399 | Three exclusive launch pets. |
| starter_pack | Starter Pack | 149 | 600 Gems, a pile of Coins and Chi, 30 min Auto-Train and a Kitsu Kit. |
| gems_xl | 10,000 Gems | 799 | The best value Gems. |
| legend_pack | Legend Pack | 999 | 6,000 Gems, huge Coins and Chi, 2 hours Auto-Train, a Dawn Phoenix and a Cloud Dragonling. |
| streak_restore | Restore Daily Streak | 39 | Puts your daily reward streak back. |
| skin_oni_warlord | Oni Warlord Skin | 299 | Dark red armour, a horned oni mask and rising embers. |
| skin_void_emperor | Void Emperor Skin | 499 | Black and violet armour, a floating crown and void lightning. |

Pass and product pictures are the matching `pass_*` and `product_*` icons.

## Image assets

`assets/ids.json` lists 287 image ids used by the game (`src/shared/ArtIds.luau` is the in-game copy). They were uploaded by the first account. If they do not load in a game owned by another account, upload the source PNGs again and replace the ids in both files.
