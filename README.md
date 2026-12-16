# Halyard Busker (free, open source)

Street performing for FiveM roleplay servers. A player stands at a busking spot, starts a performance (guitar or living statue), and passers-by tip in cash. Locals tip a little too, up to a daily cap.

- **Frameworks:** ESX, QBCore and Qbox, detected automatically through `halyard_core` (included).
- **Interaction:** ox_target or qb-target when running, otherwise an **E** prompt.
- **No SQL, no items.**
- **Performance:** 0.00 ms idle on resmon. Per-frame work only runs while a player stands within tipping distance of a performer.

## Server-checked tips

The client only sends *which* tip option was picked. The server looks up the amount in `Config.TipOptions`, checks that the performer is really performing, that both players are in range, that the tipper has the cash and that the cooldown has passed. The cooldown starts before money moves, so spamming the event can't double a tip, and a failed payout refunds the tipper. Local tips are capped per character per day and survive restarts.

## Install

1. Download **[halyard_busker_1.0.5.zip](https://github.com/Halyard-Studio/halyard_busker/releases/latest)** from Releases and put the `halyard_core` and `halyard_busker` folders in your `resources` folder, for example `resources/[halyard]/`.
2. In `server.cfg`, after your framework and target:
   ```
   ensure halyard_core
   ensure halyard_busker
   ```
3. Restart the server. Go to Legion Square (marked on the map) and type `/busk`.

Full guide: [halyard_busker/INSTALL.md](halyard_busker/INSTALL.md) · Config and common issues: [halyard_busker/README.md](halyard_busker/README.md)

## How it's made

Halyard is designed and directed by our team. We build with AI-assisted development (the code is AI-written), and every release is tested in-game by a human tester on ESX, QBCore and Qbox before it ships.

## Support

Issues and pull requests are welcome here. You can also ask in our Discord: https://discord.gg/VAVjmGSmPR

HALYARD IS NOT APPROVED, SPONSORED, OR ENDORSED BY ROCKSTAR GAMES.

## License

MIT, see [LICENSE](LICENSE).
