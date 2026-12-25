-- Title bars of the kawaii XP theme on the windows of all apps. They come from a plugin, see rice/hyprbars.
-- A plugin only fits the Hyprland it was built for: without a matching file there are just no bars.
local home = os.getenv("HOME") or ""
local note = home .. "/.local/state/rice/hyprbars"

local function read(path)
    local file = io.open(path)
    if not file then return nil end
    local text = file:read("a")
    file:close()
    return text
end
local function write(text)
    local file = io.open(note, "w")
    if file then file:write(text) file:close() end
end

-- A plugin that crashes takes Hyprland down with it. When the last start did not
-- live for 20 seconds with the bars, this session goes without them.
local function safe(session)
    local what, whose = (read(note) or ""):match("^(%a+) (%S+)")
    if whose == session then return what ~= "skip" end
    if what == "try" then write("skip " .. session) return false end
    write("try " .. session)
    hl.exec_cmd("sleep 20; grep -qx 'try " .. session .. "' '" .. note .. "' && echo 'ok " .. session .. "' > '" .. note .. "'")
    return true
end

return function(bar, behind, ink, close)
    local session = os.getenv("HYPRLAND_INSTANCE_SIGNATURE") or ""
    local built = home .. "/.local/share/rice/hyprbars/" .. (session:match("^%x+") or "none") .. ".so"
    local file = io.open(built)
    if not file then return false end
    file:close()
    if not safe(session) then return false end

    hl.plugin.load(built)
    local bars = hl.plugin.hyprbars
    if not bars then return false end -- loading reads the config once more, then it is there

    hl.config({ plugin = { hyprbars = {
        xp = true, bar_height = 30, bar_color = bar, xp_inactive_color = behind,
        ["col.text"] = ink, bar_text_font = "FantasqueSansM Nerd Font", bar_text_size = 15, bar_text_weight = "bold",
        bar_text_align = "left", bar_padding = 6, bar_button_padding = 5,
    } } })
    bars.add_button({ icon = "close", bg_color = close, fg_color = ink, size = 21, action = "" })
    bars.add_button({ icon = "maximize", bg_color = bar, fg_color = ink, size = 21, action = "" })
    -- The windows of the shell draw their own bar.
    hl.window_rule({ name = "own-bar", match = { class = "^rice-shell$" }, ["hyprbars:no_bar"] = true })
    -- Menus and messages of X11 apps such as Steam count as windows, too.
    hl.window_rule({ name = "no-bar-on-menus", match = { xwayland = true, float = true, title = "^(|notificationtoasts.*)$" }, ["hyprbars:no_bar"] = true })
    return true
end
