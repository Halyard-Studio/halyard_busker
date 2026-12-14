-- Minimal locale helper shared by client and server.
-- Usage: L('not_enough_money', 250)  -> "You need $250."

Locales = Locales or {}

function L(key, ...)
    local lang = Locales[Config.Locale] or Locales.en or {}
    local text = lang[key] or (Locales.en and Locales.en[key])
    if not text then
        return ('[missing locale: %s]'):format(key)
    end
    if select('#', ...) > 0 then
        return text:format(...)
    end
    return text
end
