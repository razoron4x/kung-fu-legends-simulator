# Feature checklist status (Kung Fu Legends Simulator)

Updated 2026-12-12 against the build in `src/`. Mechanics only; every name, world and piece of art is our own.

Status words: DONE = built and exercised in a Studio play session. PARTIAL = built in part, the gap is named. LATER = not built.
Scope for this first drop was set by Aaron: 5 islands with parkour climbs, 5 rarities.

Cloud climbs: jump-tested in Studio by a scripted character that walks and jumps with the real Humanoid (first jump lifts the feet 8.8 studs, each air jump 9.7). All 68 steps of the 4 climbs pass first try, and each gate step fails with one Sky Jump too few (best attempt 3.8 studs short). Clouds and gate islands are one-way platforms (`OneWay` tag, handled in `Main.client`). Not yet played by a person. Player-vs-player duels and two-player trades need a second player. Global leaderboards need a published place (they fall back to in-server boards in Studio). Passes and products are defined but cannot be bought until their ids exist.

## A. Core loop
- A1 DONE. Blade swings give Might (click, hold, F, on-screen STRIKE). `Game` Train handler, `Util.mightGain`.
- A2 DONE. Might is the power score. `Game`, `Hud`.
- A3 DONE. Yellow SELL ring on every island turns Might into Coins; boosts and one element perk multiply it. `World.sellAt`, `Game.sell`, `Util.sellMult`.
- A4 DONE. Coins buy blades, belts, skills, ranks, throwing stars. `Game` actions.
- A5 DONE at 20 ranks (not 62). Rank up resets Might, Coins, blades, belts, stars and island access; keeps Chi, Karma, pets, Gems, Souls. `Game.actions.rankup`.
- A6 DONE. 25 belts; a belt is the Might cap you can hold before selling. `Config.belts`, `Util.cap`.
- A7 PARTIAL. Sky Jump and Wind Step skills (6 levels each). No invisibility skill. `Config.skills`.
- A8 DONE. Air jumps up to x6 from the Sky Jump skill. `Main.client`.
- A9 DONE. Timed auto-train from codes, wheel and the Old Master. `Game.actions.auto`.
- A10 DONE. Offline gains: a fifth of the Chi income for the time away (2 minutes to 8 hours), shown on a welcome-back card (`Game.offline`, `/demo away <minutes>`).

## B. Worlds, bosses, chests
- B1 DONE. 5 islands in a tower: Lantern Meadow, Ember Forge, and three more. Each needs a rank and a Sky Jump level; ranking up relocks them. `World.buildIsland`, `Game` zone loop.
- B2 DONE. Every island has a shop pagoda. `World.pavilion`.
- B3 DONE. 8 chests with timers; one element makes them 25% faster. `Config.chests`, `Game.actions.chest`.
- B4 DONE. 5 eggs, one per island, bought with Chi. `Config.eggs`, `Game.hatch`.
- B5 PARTIAL. Training ring multiplier per island, King of the Hill Chi zone (island 3), Pet XP zone (island 4). No karma-gated training zones. `World.zoneAt`.
- B6 DONE. Spirit Guardian boss with a Boss Hits board. `Events`.
- B7 PARTIAL. Four cloud types (normal, moving, vanishing, ash), rest islands, gates and signs. No jump pads; a Travel menu replaces portals. `World.skyPaths`.
- B8 DONE. Altar of Elements. `World` stations, `Panels.altar`.
- B9 PARTIAL. Group chest exists but stays locked until `Config.GROUP_ID` is set.
- B10 PARTIAL. One Karma Shrine with a Light and a Dark skill list, not two separate shops. `Panels.karma`.
- B11 DONE. The Old Master trades for Gems. `Config.trades`.

## C. Gear, elements, auras
- C1 DONE. 30 blades tiered by island; reset on rank up. `Config.swords`, `Gear.buildSword`.
- C2 DONE. 5 throwing stars (E key). `Config.stars`, `Vfx.star`.
- C3 to C11 PARTIAL. 6 elements instead of 9 (Wind, Fire, Water, Earth, Storm, Spirit). Between them they carry the same perk types: global multiplier, cheaper blades, pet slot, cheaper ranks, faster chests, hatched pets start evolved, cheaper cloning, pet storage, faster strikes, double hatch, pet multiplier, sell multiplier. `Config.elements`, `Util`.
- C12 PARTIAL. Rank discounts come from element perks and a harmony bonus for holding several elements. `Util.harmony`, `Util.rankPrice`.
- C13 PARTIAL. 10 auras, rebuilt in `Aura.luau` (ground circle, energy mist, a signature piece each: wings, crown, dragon, atom rings). No skins. `Config.auras`, `Gear.applyAura`.

## D. Pets
- D1 DONE. `Game.hatch`. D2 DONE at 5 rarities. D3 DONE (`Util.petBoost`).
- D4 DONE. 2 slots and 30 storage to start; elements and a pass raise them. `Util.petSlots`, `Util.petStorage`.
- D5 DONE. Three evolved forms (Radiant, Ascended, Eternal), 3 duplicates per step. `Game.actions.evolve`.
- D6 DONE. Cloning Altar, cost scales with tier and form. `Game.actions.clone`, `Config.cloneCost`.
- D7 PARTIAL. Clones pass is defined; not buyable until its id exists.
- D8 DONE. Pet XP zone and pet levels to 50. D9 PARTIAL. Pet pack product defined, id missing. D10 DONE (board).

## E. Progression, codes, events
- E1 DONE (islands pass defined). E2 DONE. One path at a time, Light or Dark. E3 DONE. Gems and Souls.
- E4 DONE. 8 codes. `Config.codes`. E5 DONE. Fortune Wheel, one free spin a day. `Panels.wheel`.
- E6 PARTIAL. Premium gives an extra spin; other premium perks are not built.
- E7 LATER. E8 DONE. 14 boards. `Boards`.

## F. Social, monetization
- F1 DONE against the Training Rival; player-vs-player written, untested. `Social`.
- F2 DONE. F3 DONE as written; needs a second player to test. `Trade`.
- F4 to F7 PARTIAL. 6 passes and 5 products defined and shown in the Store; buying needs ids from a published game. F8 PARTIAL (see B9).

## G. UI and HUD
- G1 DONE. G2 DONE. G3 DONE (Blades, Belts, Skills with stars, Ranks; passes live in Store). G4 DONE.
- G5 DONE. Island banner, gate signs, a rank-gate message, and a "NEW ISLAND UNLOCKED" moment with a Gem bonus the first time (`Game` arrive, `Main.client`). G6 DONE (Travel). G7 DONE. G8 DONE.
- Icons are drawn from shapes for now. `src/shared/Icons.luau` maps each icon to an image id; the generated art swaps in once it is uploaded.

## H. Aaron's additions
- H1 DONE. 15 Kung Fu styles give Chi at different rates, three moves each. H2 DONE. 10 mastery levels.
- H3 DONE. H4 PARTIAL. Auras are bought, not tied to rank or mastery.
- H5 DONE. Pets collect orbs, add boss damage and dart in to hit the target on every strike.
- H6 DONE. Lock, 5 second wait, confirm. H7 DONE. 34 /demo commands; every one was run once in the follow-up pass with a clean console.

## I. Numbers from transcripts
- I1 DONE. I2 DONE (6-step tutorial, orbs, first egg 2,000 Chi). I3 DONE. I4 DONE. I5 DONE.
- I6 PARTIAL. Elements need a rank; mastering one does not reset rank progress.
- I7 DONE (Water: hatched pets start Radiant). I8 DONE. I9 DONE. I10 DONE. I11 DONE. I12 DONE with our own layout.

## Added in the big upgrades pass
- Blade swings draw a crescent slash (`Vfx.crescent`); Kung Fu hits draw a flash, shock rings and streaks (`Vfx.impact`). Every 10th combo hit is heavier.
- The blade is slung on the back while fighting with fists (`Gear.sheath`).
- Pets dart in and hit the target on every strike (`Pets.attack`).
- `/demo cam dist,height,angle,secs` holds an orbit camera for screenshots; `/demo aura none` clears the aura.

## Added in the follow-up pass
- Welcome-back card with offline Chi (`hud.welcomeBack`, `/demo away 90`).
- `/demo cam ...,blade|fist` strikes while the camera holds; a new `/demo cam` replaces the running one and `/demo cam off` ends it.
- The sword only goes back on the back after 0.6 s of fists alone, so mixed combos do not flick it.
- Short rows with both a price and a button put the price beside the button (Old Master window).
- Not tested yet: a real two-player trade, a player-versus-player duel, global leaderboards outside Studio, and offline gains across a real leave and rejoin (only through `/demo away`).

## Added in the effects and icons pass
- Starter auras: Lotus Glow (drifting petals, flower over the head), Meadow Gale (swirling leaves, 4 ribbons), Ember Veil (flame ring, rising sparks). Every aura sends a soft wave out from the feet.
- Every 10th blade hit throws a slash wave ahead; every 10th Kung Fu hit raises a pillar of light and ground spikes (`Vfx.pillar`, `Vfx.spikes`).
- Uploaded icon art is wired in through `Icons` (backed by `ArtIds`): currencies, six menu buttons, the rank badge, and sword, style, aura and egg pictures in the windows. Anything without an uploaded picture keeps its drawn icon. Pets keep their 3D previews.
- Cloud climbs 1 to 4 were climbed with real key presses (hold W, tap Space): each reached the next island. Climb 4 took two tries after one fall at a moving cloud.

## Added in the review overhaul pass
- HUD: new Kung Fu, Auras, Rewards and Might icons, gloss on buttons and stat bars, small hint that hides while playing and returns after 90 idle seconds. Seen on screen.
- Hotbar: slots 1 (blade) and 2 (Kung Fu) with item pictures; pressing the active slot puts it away. AUTO and AURA ON/OFF buttons. Key toggle and aura toggle tested.
- SELL NOW button when the belt is full; second press confirms, teleports to the first island's SELL ring and sells. Server action tested; the button's new position was not re-viewed.
- 21 Kung Fu styles (White, Yellow, Red, Black Belt, Kung Fu Master, Dojo Specialist, Secret Assassin Master first), 25 ranks, Bonk Bonk Bonk Log sword (builds without errors, not seen clearly on screen), clearer island names, x2 Jump for 30K Coins.
- World: first island radius 170, Temple of Legends with Sunrise and Moonlight towers, taller lamps, richer mountains, pond garden with bridge, Old Master detail, solid props. Seen on screen. Sky climbs not re-run after the island move.
- Safe zones: plaza within 50 studs of each island centre is safe; elsewhere a strike damages a player in front of you. Zone tag seen; player-vs-player damage not tested (needs two players).

## Added in the leftovers pass
- Boss: armoured guardian (helmet, horns, pauldrons, giant blade, cape, shard halo). Seen on screen on island 1.
- Upper islands: 6-tier showpiece tower with gate and lamps, 3-tier shop. Island 2 seen from above; islands 3 to 5 not viewed. Mountains that would overlap a tower or shop are skipped, so island 2 has one mountain.
- Walk-through scan: non-colliding opaque parts near ground are thin trim, signs and small decoration backed by solid parts.
- Climb 1 re-run with real key presses after the island move: all 16 platforms, 0 falls (test character had x6 Jump). Climbs 2 to 4 not re-run.
- SELL NOW button: clicked on screen, confirm state shown, second click teleported to the ring and sold (might 72 to 0, coins 0 to 72).
- Known: the /demo boss camera on island 1 now sits inside the Sunrise Tower roof.
