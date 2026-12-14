Config = {}

-- Language file in locales/ (e.g. 'en').
Config.Locale = 'en'

-- Chat command that opens the busking menu (start, or stop when performing).
Config.Command = 'busk'

-- How passers-by tip:
--   'auto'   ox_target or qb-target when started, otherwise a key prompt
--   'target' always use ox_target / qb-target (falls back to the key if neither runs)
--   'key'    always use the key prompt
Config.Interaction = 'auto'

-- Key prompt control (38 = E by default) and the distance a tipper must be within, in metres.
Config.TipKey = 38
Config.TipDistance = 2.5

-- Where players can perform. One performer per spot.
-- label: a key from locales/ (translated) or plain text; coords: centre of the spot;
-- radius: how far from the centre a performer may stand (metres).
Config.Spots = {
    { label = 'spot_legion',   coords = vector3(195.2, -933.8, 30.7),    radius = 6.0, blip = true },
    { label = 'spot_vespucci', coords = vector3(-1224.7, -1529.4, 4.3),  radius = 6.0, blip = true },
    { label = 'spot_delperro', coords = vector3(-1640.0, -1006.0, 13.0), radius = 6.0, blip = true },
    { label = 'spot_vinewood', coords = vector3(300.0, 180.0, 104.0),    radius = 6.0, blip = true },
}

-- Map blips for the spots (only spots with blip = true).
Config.Blip = { sprite = 136, colour = 5, scale = 0.7 }

-- Performances. label: a locale key or plain text.
-- Two kinds:
--   anim + prop: a fixed animation and an instrument attached by the script. Looks the same
--                for every player and on male and female characters. Silent: players perform
--                on voice chat or roleplay it.
--   scenario:    a base-game scenario (e.g. 'WORLD_HUMAN_MUSICIAN' plays music). The game picks
--                its own instrument and idle moves, can differ between players and does not
--                play on every character model, so it is not the default for instruments.
Config.Performances = {
    {
        id = 'guitar', label = 'perf_guitar',
        anim = { dict = 'amb@world_human_musician@guitar@male@idle_a', clip = 'idle_b' },
        prop = {
            model = 'prop_acc_guitar_01',
            bone = 24818,                          -- upper spine
            offset = vector3(-0.1, 0.31, 0.1),
            rotation = vector3(0.0, 20.0, 150.0),
        },
    },
    { id = 'statue', label = 'perf_statue', scenario = 'WORLD_HUMAN_HUMAN_STATUE' },
}

-- Tip amounts a passer-by can choose (cash). The client only sends which option was picked;
-- the server looks up the amount here, so these are the only amounts that can ever be paid.
Config.TipOptions = { 5, 10, 20, 50 }

-- Seconds a player must wait between tips (to any performer).
Config.TipCooldown = 20

-- Most a single performer can receive from players per real hour (0 = no limit).
Config.MaxPlayerTipsPerHour = 1000

-- Small tips from passing locals while performing. Paid by the server, capped per character per day.
Config.NpcTips = {
    enabled = true,
    interval = 90,      -- seconds between rolls
    chance = 0.5,       -- chance of a tip on each roll (0.0 - 1.0)
    min = 2,
    max = 15,
    dailyCap = 300,     -- most a character can earn from local tips per day (server date)
}

-- Print rejected requests (cheating attempts, spam) to the server console.
Config.LogSuspicious = true

-- Check halyard.gg for a newer version on start (prints one line, never blocks).
Config.VersionCheck = true

-- Print extra detail to the console.
Config.Debug = false
