Config = {}

-- 'auto' picks the first framework that is started: Qbox, then QBCore, then ESX.
-- Force one with 'qbox', 'qb' or 'esx' if a server runs compatibility layers.
Config.Framework = 'auto'

-- Language file in locales/ (e.g. 'en').
Config.Locale = 'en'

-- Notifications: 'auto' uses ox_lib when it is started, otherwise the framework's own.
-- Force with 'ox', 'framework', or 'halyard' for the teal Halyard toasts.
Config.Notify = 'auto'

-- How long a Halyard toast stays on screen, in milliseconds.
Config.NotifyDuration = 5000

-- Print bridge decisions to the console (framework detected, failed money calls).
Config.Debug = false

-- Inventory: 'auto' picks ox_inventory, then qs-inventory, then the framework's own (qb/ps/ESX).
-- Force with 'ox', 'qs' or 'framework'.
Config.Inventory = 'auto'
