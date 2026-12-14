-- Minimal locale helper shared by client and server (same pattern as halyard_core).
-- Usage: L('tip_sent', 20) -> "You tipped $20."

Locales = Locales or {}

local function lookup(key)
    local lang = Locales[Config.Locale] or Locales.en or {}
    return lang[key] or (Locales.en and Locales.en[key])
end

function L(key, ...)
    local text = lookup(key)
    if not text then
        return ('[missing locale: %s]'):format(key)
    end
    if select('#', ...) > 0 then
        return text:format(...)
    end
    return text
end

-- For names set in config.lua (spots, performances): a locale key is translated,
-- plain text is shown as written.
function LT(text)
    return lookup(text) or text
end
