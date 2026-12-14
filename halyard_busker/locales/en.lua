Locales = Locales or {}

Locales.en = {
    -- Menus
    menu_title          = 'Busking',
    menu_subtitle       = '%s',
    menu_stop           = 'Stop performing',
    tip_title           = 'Tip the performer',
    tip_subtitle        = 'Cash',
    tip_option          = 'Tip $%s',
    target_tip          = 'Tip the performer',
    help_tip            = '~INPUT_PICKUP~ Tip the performer',
    blip_name           = 'Busking spot',

    -- Performer
    not_at_spot         = 'Find a busking spot to perform (marked on the map).',
    spot_taken          = 'Someone is already performing here.',
    started             = 'You started performing. Passers-by can tip you.',
    stopped             = 'You stopped performing.',
    moved_away          = 'You left your spot, so the performance ended.',
    not_in_vehicle      = 'You can\'t perform in or on a vehicle.',
    cant_perform_now    = 'You can\'t start a performance right now.',
    cant_perform        = 'The performance couldn\'t start. Try again, or pick another performance.',
    weapon_out          = 'Put your weapon away first.',
    hurt                = 'You got hurt, so the performance ended.',
    tip_received        = '+$%s tip from %s',
    npc_tip             = '+$%s from a passing local',
    npc_cap_reached     = 'The locals have tipped all they will today.',
    a_stranger          = 'a stranger',

    -- Tipper
    tip_sent            = 'You tipped $%s.',
    tip_cooldown        = 'Wait %s seconds before tipping again.',
    tip_too_far         = 'Get closer to the performer.',
    tip_not_performing  = 'They are not performing any more.',
    tip_not_enough      = 'You need $%s in cash.',
    tip_performer_full  = 'This performer cannot take more tips right now.',
    tip_failed          = 'The tip did not go through. Your money was returned.',
    tip_in_vehicle      = 'Get out of the vehicle to tip.',

    -- Names used in config.lua (translate here; config can also use plain text)
    perf_guitar         = 'Guitar',
    perf_statue         = 'Living statue',
    spot_legion         = 'Legion Square',
    spot_vespucci       = 'Vespucci Beach',
    spot_delperro       = 'Del Perro Pier',
    spot_vinewood       = 'Vinewood Boulevard',

    -- Console
    started_console     = 'started (v%s)',
    core_missing        = 'halyard_core is not started. Start it before halyard_busker.',
    suspicious          = 'rejected %s from %s [%s]: %s',
    update_available    = 'update available: v%s (you have v%s). Download it from the same place you got this resource.',
}
