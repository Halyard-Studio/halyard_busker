# halyard_busker

Free street-performing script by Halyard Studio. A player stands at a busking spot, starts a performance (guitar or living statue), and passers-by tip in cash. Locals tip a little too, up to a daily cap.

Works on **ESX, QBCore and Qbox** through `halyard_core`. Tipping uses **ox_target** or **qb-target** when either is running, otherwise an **E** prompt.

**Support, updates and early access to our next releases:** join the Halyard Discord: https://discord.gg/VAVjmGSmPR

HALYARD IS NOT APPROVED, SPONSORED, OR ENDORSED BY ROCKSTAR GAMES.

## How it plays

1. Go to a busking spot (marked on the map) and type `/busk`.
2. Pick a performance. Your character starts playing (Guitar is silent: perform on voice chat or roleplay it).
3. Anyone nearby can tip: look at you with their target, or stand close and press **E**, then pick an amount.
4. Walk, sprint or jump, or type `/busk` again, to stop. Getting hurt, drawing a weapon or getting into a vehicle also ends it. You can't perform in or on a vehicle, or with a weapon in hand. (X and Ctrl are left to your framework's hands-up and crouch.)

## Why it is safe

- The client only sends *which* tip option was picked. The server looks up the amount in `Config.TipOptions`, so no other amount can ever be paid.
- The server re-checks every tip: the performer is really performing, both players are within `Config.TipDistance`, the tipper has the cash, and the cooldown has passed.
- The cooldown starts before money moves, so spamming the event cannot double a tip. If paying the performer fails, the tipper is refunded.
- Local tips are capped per character per day and stored in KVP, so a restart does not reset the cap.
- Rejected requests (unknown option, tipping yourself, bad arguments) are printed to the console when `Config.LogSuspicious = true`.

## Performance

No loops run every frame unless the player is standing within tipping distance of a performer. With nobody performing, the client checks every 1.5 s and the server every 10 s. Target: 0.00–0.01 ms idle (measured by the tester before release).

## Config

Everything is in `config.lua` with comments; all text is in `locales/en.lua`, including spot and performance names (config refers to them by key, e.g. `spot_legion`; plain text works too).

| Setting | What it does | Default |
| --- | --- | --- |
| `Config.Command` | Command that opens the busking menu | `'busk'` |
| `Config.Interaction` | `'auto'`, `'target'` or `'key'` | `'auto'` |
| `Config.TipKey` / `Config.TipDistance` | Prompt key and tipping distance (m) | `38` (E) / `2.5` |
| `Config.Spots` | Busking spots: label, coords, radius, blip | 4 spots |
| `Config.Performances` | Performances: a fixed animation + prop, or a base-game scenario | Guitar (animation + guitar), Living statue (scenario) |
| `Config.TipOptions` | Tip amounts players can choose | 5, 10, 20, 50 |
| `Config.TipCooldown` | Seconds between tips per player | `20` |
| `Config.MaxPlayerTipsPerHour` | Most a performer can receive from players per hour (0 = no limit) | `1000` |
| `Config.NpcTips` | Local tips: interval, chance, min, max, daily cap | 90 s, 50%, $2–15, $300/day |
| `Config.VersionCheck` | One-line update check against halyard.gg | `true` |

## Known issues

- **QBCore, Living statue + X:** pressing X (hands-up) during the Living statue performance ends it, but the legs can stay in the statue pose until X is pressed again. Press X again to recover. Guitar is not affected. Fix planned for 1.1.

## Common issues

- **"halyard_core is not started"**: `ensure halyard_core` must come before `ensure halyard_busker`.
- **No tip option on the target**: start ox_target / qb-target before halyard_busker, or set `Config.Interaction = 'key'`.
- **The performance stops straight away** ("doesn't work with your character"): some custom ped models can't play that animation or scenario. Pick another one in `Config.Performances`.
- **Qbox: no sound from scenario performances**: the default Qbox recipe mutes scenario sounds (`qbx_smallresources/qbx_ignore/config.lua`, `ambience = true`). Set `ambience = false` if you switch Guitar back to the music scenario.
- **halyard_busker stopped after `restart halyard_core`**: needs halyard_core 0.2.2 or later; otherwise run `ensure halyard_busker`.
- **Spot is in the wrong place**: edit its `coords` in `config.lua`. Use any coords command to read your position.
- **Living statue moves now and then**: that is the base-game statue scenario's own idle; the performance carries on.
- **Anything else**: ask in our Discord #support: https://discord.gg/VAVjmGSmPR

## Changelog

See `CHANGELOG.md`.
