# halyard_busker: install guide

Halyard Studio · version 1.0.5 · free release

## Requirements

- A recent FiveM server artifact with OneSync on (default on current artifacts)
- One framework: **ESX**, **QBCore** or **Qbox** (detected automatically)
- `halyard_core` (included in the download)
- Optional: ox_target or qb-target, ox_lib (for notifications)
- `halyard_core` **0.2.3 or later** (included)

## Install

1. Unzip and drop the `halyard_core` and `halyard_busker` folders into your `resources` folder (e.g. `resources/[halyard]/`).
2. In `server.cfg`, start them **after** your framework and target:
   ```
   ensure ox_lib          # optional (QBCore works without it)
   ensure qbx_core        # or qb-core / es_extended
   ensure ox_target       # optional
   ensure halyard_core
   ensure halyard_busker
   ```
3. Restart the server (a full restart, not `refresh`, the first time).

No SQL and no items needed.

## Check it works

1. Join, go to Legion Square (marked on the map) and type `/busk`. Pick **Guitar**.
2. You should start playing and see "You started performing."
3. With a second player: stand next to the performer, use the target (or press **E**: the prompt appears only when no target resource runs), tip $20. The tipper loses $20 cash, the performer gains $20.
4. Server console shows `[halyard_busker] started (v1.0.5)` with no red errors.
5. Optional, performance: press **F8**, type `resmon 1`. halyard_busker should show 0.02 ms or less while idle. (The normal FiveM client blocks resmon: launch FiveM with `+set moo 31337` first.)

## Restarting

`restart halyard_busker` is safe with players online. After `restart halyard_core`, halyard_busker starts again by itself; if the console says it could not, type `ensure halyard_busker`.

## Troubleshooting

See **Common issues** in `README.md`. Anything else: send the console error to hello@halyard.gg or our Discord #support: https://discord.gg/VAVjmGSmPR

## Updates

New versions, fixes and our next free releases are announced first in the Halyard Discord: https://discord.gg/VAVjmGSmPR
