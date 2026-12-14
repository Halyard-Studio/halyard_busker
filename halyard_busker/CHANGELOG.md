# Changelog

## 1.0.5 (first public release, 27 Nov 2026)

Final check passed on 23 Nov (QBCore and ESX: hands-up, crouch, drawing a weapon and a two-player tip regression).

From the short 1.0.4 check (19 Nov; QBCore combat fix confirmed):

- **Fixed (ESX, Qbox):** drawing a weapon (or pointing with B on Qbox) ended the performance but left the guitar or statue pose playing, with the weapon in hand. Busker now always stops its own guitar animation, and leaves the statue pose whenever it is still the one playing.
- **Fixed (QBCore):** the first X (hands-up) didn't end the performance. Hands-up is now detected and ends it at once, keeping QBCore's hands-up animation intact.
- **Fixed:** stopping in the first moment (e.g. Ctrl right after the start) showed the red "couldn't start" text; it now shows the normal "You stopped performing."

**Known issue (low, QBCore):** pressing X (hands-up) during the Living statue performance ends it, but the legs can stay in the statue pose until X is pressed again. Workaround: press X again. Guitar is not affected. To be fixed in 1.1.

## 1.0.4 (in testing, superseded by 1.0.5)

From the 1.0.3 retest (19 Nov 2026: pass with minor issues; quick stop, core restart, last stand and the Vespucci spot all confirmed on ESX, QBCore and Qbox):

- **Fixed (medium, QBCore):** stopping with X or Ctrl left QBCore's hands-up / crouch half-on, so the player couldn't punch, aim or fire. X and Ctrl no longer stop a performance (stop keys: W/A/S/D, sprint, jump, cover, or `/busk`), and busker now stops only its own animation; when another script's animation takes over, busker leaves it alone.
- **Changed:** a weapon in hand now refuses the start with "Put your weapon away first." instead of holstering it (holstering clashed with qb-weapons and ox_inventory). Drawing a weapon mid-performance ends it.
- Clearer message when a performance can't start ("The performance couldn't start. Try again, or pick another performance.").

## 1.0.3 (in testing, superseded by 1.0.4)

Small extras from the 1.0.1 retest report (on top of 1.0.2):

- Starting while bleeding out (last stand) is now refused with "You can't start a performance right now." instead of starting and failing (needs halyard_core 0.2.3).
- ~~Any weapon in hand is put away when a performance starts~~ (replaced in 1.0.4 by a clear refusal).
- Vespucci Beach spot moved out of the Muscle Beach gym to the boardwalk by the beach shops (tester's coordinates).

## 1.0.2 (in testing, superseded by 1.0.3)

Fixes from the 1.0.1 retest (ESX, QBCore, Qbox; 18 Nov 2026: pass with issues, 7 of 8 fixed):

- **Fixed (high):** stopping a performance within its first second left the player "performing" on the server: they kept earning local and player tips (even while dead), the spot stayed taken and `/busk` did nothing. Stops are never dropped now (the 1 s spam guard applies to starting only), a stale server record is cleared when the player starts again, and the client tells the server to stop if the two ever disagree (checked every 3 s).
- **Fixed:** `restart halyard_core` still left halyard_busker stopped. Needs halyard_core 0.2.2, which notes Halyard resources as they stop just before core does, then starts them again (up to 3 tries) and says so in the console.

## 1.0.1 (in testing, superseded by 1.0.2)

Fixes from the first full test (ESX, QBCore, Qbox; 17 Nov 2026):

- **Fixed (critical):** `/busk` in or on a vehicle made the player invisible and bullet-proof. Starting is now refused in, on or while entering a vehicle (client and server), and a performance ends if the player gets into one. Tipping from a vehicle is refused too.
- **Fixed:** Guitar did nothing on female characters but still earned tips. Guitar now uses a fixed animation and a guitar attached by the script, so it looks the same on every character and for every viewer (no more random bongos). If any performance fails to play, it is stopped at once and earns nothing.
- **Fixed:** walking, jumping, crouching or pressing X now ends a performance, as the README says. Getting hurt or knocked over ends it too.
- **Fixed:** pointing (B) and other gestures can no longer break a performance; they end it cleanly, and starting is refused mid-gesture. No prop is left on the player afterwards.
- **Fixed:** instruments no longer pile up on the ground; the script deletes its own prop.
- **Fixed:** a tip refused by the hourly limit no longer starts the 20 s cooldown.
- **Fixed:** `restart halyard_core` no longer leaves halyard_busker stopped (needs halyard_core 0.2.1).
- GTA's idle camera no longer pans away from a performer.
- Spot and performance names can now be translated in `locales/` (config uses locale keys; plain text still works).
- Guitar is silent by design (no music files are bundled); the old scenario guitar can be switched back on in `config.lua`.

## 1.0.0 (test build, not released)

- First version: busking spots with blips, guitar and living-statue performances, player tips (fixed options, server-checked), local tips with a daily cap, ox_target / qb-target / key prompt, version check.
