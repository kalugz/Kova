-- Konfiguracja monitorów: automatycznie wczytuje ~/.config/hypr/monitors.lua z nwg-displays,
-- a jeśli go brak, używa domyślnego trybu preferred.

local ok = pcall(require, "monitors")
if not ok then
    hl.monitor({
        output   = "",
        mode     = "preferred",
        position = "auto",
        scale    = "auto",
    })
end
