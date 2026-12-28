-- Monitor configuration: auto-loads ~/.config/hypr/monitors.lua (Kova Display Studio / nwg-displays),
-- falling back to automatic preferred mode if not present, plus optional workspace-to-monitor rules.

local ok = pcall(require, "monitors")
if not ok then
    hl.monitor({
        output   = "",
        mode     = "preferred",
        position = "auto",
        scale    = "auto",
    })
end

pcall(require, "modules.user_workspaces")
