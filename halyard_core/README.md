# halyard_core

Shared base for every Halyard resource. One bridge, three frameworks: **ESX**, **QBCore** and **Qbox** (auto-detected). General code only; never client-specific features.

Status: **v0.2.3** (framework bridge, config, locales, teal notifications and menus; tested on ESX, QBCore and Qbox with halyard_busker, 17 Nov 2026). 0.2.2: after `restart halyard_core`, Halyard resources that depend on it are started again automatically (0.2.1 tried this but missed them; fixed by watching them stop while core is still running, with up to 3 start attempts). 0.2.3: client export `IsDowned()` (dead or bleeding out, per framework).

## Use from another resource

`fxmanifest.lua`:
```lua
dependency 'halyard_core'
```

Server:
```lua
if exports.halyard_core:RemoveMoney(source, 'cash', 250, 'fishing-licence') then
    exports.halyard_core:Notify(source, 'Licence bought', 'success')
else
    exports.halyard_core:Notify(source, 'You need $250.', 'error')
end
```

Client:
```lua
local job = exports.halyard_core:GetJob()
if job and job.name == 'police' and job.onDuty then ... end
```

Menu (client, inside a thread or event handler, because it waits for the player):
```lua
local choice = exports.halyard_core:ShowMenu({
    title = 'Bait & Tackle',
    subtitle = 'Legion Square',
    items = {
        { id = 'rod',  label = 'Fishing rod', detail = '$25' },
        { id = 'bait', label = 'Bait', description = 'Pack of 10', detail = '$5' },
        { id = 'sell', label = 'Sell fish', disabled = true },
    },
})
if choice == 'rod' then
    TriggerServerEvent('my_shop:buy', 'rod')
end
```

A menu runs on the player's machine, so treat its answer as a request: the server still checks the price, the stock and the player's money.

## Server exports

| Export | Returns |
| --- | --- |
| `GetFramework()` | `'esx'`, `'qb'`, `'qbox'` or `nil` |
| `GetIdentifier(src)` | ESX identifier / citizenid |
| `GetJob(src)` | `{ name, label, grade, gradeLabel, onDuty }` |
| `GetMoney(src, 'cash'\|'bank')` | number |
| `AddMoney(src, account, amount, reason?)` | boolean |
| `RemoveMoney(src, account, amount, reason?)` | boolean (false if not enough money) |
| `Notify(src, message, 'success'\|'error'\|'inform')` | – |

Amounts must be positive whole numbers; anything else is rejected. Never trust an amount sent from the client: work it out on the server.

## Client exports

| Export | Returns |
| --- | --- |
| `GetFramework()` | `'esx'`, `'qb'`, `'qbox'` or `nil` |
| `GetJob()` | `{ name, label, grade, gradeLabel, onDuty }` or `nil` |
| `Notify(message, kind)` | – |
| `ShowMenu({ title, subtitle?, items })` | the chosen item's `id` (or its position if it has none), `nil` if closed |
| `Confirm({ title?, message?, confirmLabel?, cancelLabel? })` or `Confirm('Sell it?')` | boolean |
| `CloseMenu()` | – |

Menu items: `{ id?, label, description?, detail?, disabled? }`. `detail` is the short text on the right, such as a price. Only one menu is open at a time; opening another cancels the first. A menu also closes if the resource that opened it stops.

## Notifications

`Config.Notify` chooses who draws them: `'auto'` (ox_lib when started, otherwise the framework), `'ox'`, `'framework'` or `'halyard'` (our teal toasts). With no framework running, the toast is used. Colours for all Halyard UI live at the top of `html/style.css`.

## Start order

```
ensure ox_lib          # optional, used for notifications when present
ensure es_extended     # or qb-core / qbx_core
ensure halyard_core
ensure <halyard resources>
```

## To verify on the test server (tester)

- [ ] Starts with no errors and prints the detected framework on ESX, QBCore and Qbox
- [ ] Money add/remove works for cash and bank on each; RemoveMoney refuses when short
- [ ] Notifications show with and without ox_lib, and with `Config.Notify = 'halyard'`
- [ ] Menu opens, works by mouse and by keyboard, and skips disabled items
- [ ] Esc closes the menu and control returns to the game straight away
- [ ] Restarting the resource that opened a menu closes it and frees the cursor
- [ ] Restarting halyard_core with a menu open frees the cursor
- [ ] Toasts sit clear of the menu and the HUD at 1080p and 1440p
