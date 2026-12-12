# TikTok promo-code plan

One code per video. Each video shows one feature, and the code is the reason to open the game right after watching.

## How a code works in the game
Codes live in `Config.codes` in `src/shared/Config.luau`. Players type them in REWARDS. Each player can use a code once.
A code can give Chi, Coins, Gems, Souls, an egg, or auto-train time. Add `ends = os.time({ year = 2027, month = 1, day = 31 })` to make one expire.

```lua
STORMBLADE = { chi = 5000, gems = 100, ends = os.time({ year = 2027, month = 1, day = 31 }) },
```

## Rules for every video
1. One feature per video, filmed with its `/demo` command so the shot is repeatable (`/demo boss`, `/demo aura`, `/demo pets`, `/demo climb`, `/demo trade`).
2. The code is on screen for the last 2 to 3 seconds and pinned in the first comment.
3. The code name matches the video, so we can tell which video brought players in (count redemptions per code).
4. Codes from videos expire after 7 to 14 days. "Expires Friday" in the caption gives a reason to play now.
5. Rewards help a new player in the first ten minutes and do not skip the game: a first egg, 15 minutes of auto-train, enough Chi for one style.

## First ten videos
| # | Video | Demo command | Code | Reward |
|---|-------|--------------|------|--------|
| 1 | First look at the islands | `/demo island 1` | DOJOLAUNCH | 5,000 Chi, 500 Gems |
| 2 | Hatching the first pet | `/demo hatch` | FIRSTEGG | Meadow Egg |
| 3 | Blade showcase, weakest to strongest | `/demo sword` | SWORDDROP | 5,000 Coins |
| 4 | Kung Fu styles and their moves | `/demo fist` | KUNGFUCHI | 15,000 Chi |
| 5 | Aura glow-up | `/demo aura` | new code | Chi for the first aura |
| 6 | Cloud climb to the next island | `/demo climb 1` | new code | 15 min auto-train |
| 7 | Boss fight | `/demo boss` | SOULS5 | 5 Souls |
| 8 | Pet evolution | `/demo evolve` | new code | Meadow Egg and Gems |
| 9 | Trading with a friend | `/demo trade` | new code | 250 Gems |
| 10 | Rank up moment | `/demo rank` | AUTOTRAIN | 15 min auto-train |

Codes already in the game: NINJA100, SWORDDROP, KUNGFUCHI, FIRSTEGG, DOJOLAUNCH, AUTOTRAIN, SOULS5, SOULS20.

## Before the first video
- The game has to be published; that needs Aaron's OK.
- No clips are recorded until Aaron has checked the game himself.
- Recording captures game audio only, never the mic.
