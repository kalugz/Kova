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

-- Ensure ~/.local/bin is on PATH ahead of /usr/bin so user overrides take precedence
-- while AUR /usr/bin installs work seamlessly as fallback.
do
    local home = os.getenv("HOME") or ""
    if home ~= "" then
        local local_bin = home .. "/.local/bin"
        local cur_path = os.getenv("PATH") or "/usr/local/bin:/usr/bin:/bin"
        if not ((":" .. cur_path .. ":"):find(":" .. local_bin .. ":", 1, true)) then
            hl.env("PATH", local_bin .. ":" .. cur_path)
        end
    end
end

-- Ensure Flatpak exported .desktop entries and icons resolve in Quickshell/Qt/GTK
-- even on display managers/OpenRC sessions that do not source /etc/profile.d/flatpak.sh
do
    local home = os.getenv("HOME") or ""
    local cur = os.getenv("XDG_DATA_DIRS")
    if not cur or cur == "" then
        cur = "/usr/local/share:/usr/share"
    end
    local extras = {
        home ~= "" and (home .. "/.local/share/flatpak/exports/share") or nil,
        "/var/lib/flatpak/exports/share",
    }
    local changed = false
    for _, dir in ipairs(extras) do
        if dir and not ((":" .. cur .. ":"):find(":" .. dir .. ":", 1, true)) then
            cur = dir .. ":" .. cur
            changed = true
        end
    end
    if changed then
        hl.env("XDG_DATA_DIRS", cur)
    end
end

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
