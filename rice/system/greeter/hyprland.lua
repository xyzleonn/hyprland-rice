-- Small Hyprland that only shows the login screen. Started by greetd.
RICE_SETTINGS = "/var/lib/rice-greeter/settings.json"
local s = require("settings")
require("monitors")

hl.config({
    animations = { enabled = false },
    misc = {
        disable_hyprland_logo      = true,
        disable_splash_rendering   = true,
        force_default_wallpaper    = 0,
        background_color           = "rgb(000000)",
        disable_watchdog_warning   = true,
    },
    ecosystem = { no_update_news = true, no_donation_nag = true },
    input = { kb_layout = s.layout, kb_variant = s.variant, accel_profile = s.flatMouse and "flat" or "adaptive", sensitivity = s.sensitivity },
    -- same switch as in ~/.config/hypr/hyprland.lua for an invisible cursor
    cursor = { no_hardware_cursors = 2 },
})
hl.on("hyprland.start", function()
    hl.exec_cmd("qs -p /etc/greetd/rice; echo $? > \"$HOME/result\"; hyprctl dispatch 'hl.dsp.exit()'")
end)
