-- Tells the shared localization runtime (Locale.lua) which table Grand Radar's files use and where the language
-- choice is saved. Read defensively: the first lookups run before the saved variables are there.
local ADDON, ns = ...

GrandRadar = GrandRadar or {}
local GR = GrandRadar

ns.LocaleHost = GR
ns.LocaleStore = {
  -- The saved choice, or nil when there is none yet.
  get = function()
    local db = GrandRadarDB
    return type(db) == "table" and type(db.opts) == "table" and db.opts.language or nil
  end,
  -- Saves the choice; the default ("auto") is not saved.
  set = function(code) GR.DB().opts.language = code ~= "auto" and code or nil end,
}
