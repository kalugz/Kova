-- Kova — Hyprland 0.57+ (Lua) entry point
-- Material 3 Expressive + Pure Frosted / Solid Engine (Quickshell + Matugen v4)

require("modules.env")
require("modules.monitors")
require("modules.autostart")
require("modules.appearance")
require("modules.input")
require("modules.binds")
require("modules.rules")
pcall(require, "modules.user_binds")
pcall(require, "modules.user_rules")

