-- Monitor configuration: auto-loads ~/.config/hypr/monitors.lua (nwg-displays),
-- falling back to automatic preferred mode if not present.

local ok = pcall(require, "monitors")
if not ok then
    hl.monitor({
        output   = "",
        mode     = "preferred",
        position = "auto",
        scale    = "auto",
    })
end
