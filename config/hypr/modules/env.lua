-- Environment variables (Wayland, Qt6, GTK, Firefox, cursors)

if not pcall(require, "modules.user_cursor") then
    hl.env("XCURSOR_THEME", "Vimix-cursors")
    hl.env("XCURSOR_SIZE", "24")
    hl.env("HYPRCURSOR_THEME", "Vimix-cursors")
    hl.env("HYPRCURSOR_SIZE", "24")
end

hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")

hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")

hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-- Auto-detect GPU vendor via /sys/class/drm (0x10de = NVIDIA, 0x1002 = AMD, 0x8086 = Intel)
local has_nvidia, has_igpu = false, false
local p = io.popen("cat /sys/class/drm/card*/device/vendor 2>/dev/null")
if p then
    local vendors = (p:read("*a") or ""):lower()
    p:close()
    has_nvidia = vendors:find("0x10de", 1, true) ~= nil
    has_igpu = (vendors:find("0x1002", 1, true) ~= nil) or (vendors:find("0x8086", 1, true) ~= nil)
end

if has_nvidia then
    -- Hardware video acceleration via libva-nvidia-driver
    hl.env("NVD_BACKEND", "direct")
    if not has_igpu then
        -- Dedicated NVIDIA GPU (avoid forcing dGPU on hybrid Optimus laptops)
        hl.env("LIBVA_DRIVER_NAME", "nvidia")
        hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
    end
end
