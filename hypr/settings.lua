-- Reads ~/.config/rice/settings.json, which the settings window writes.
-- Missing or broken file: the defaults below.
local s = {
    rounding = 14, gaps = 5, border = 2, blur = true, animations = true, opacity = 75,
    monitors = {}, primary = "", vrr = false,
    layout = "us", variant = "", repeatDelay = 250, repeatRate = 40,
    sensitivity = 0, flatMouse = true,
    terminal = "foot", browser = "firefox", files = "luciole",
    animSpeed = 100, font = "JetBrainsMono Nerd Font", cursorTheme = "", cursorSize = 24,
    binds = {},       -- description -> other keys, "" switches it off
    customBinds = {}, -- { name, keys, cmd }
    windowRules = {}, -- { class, float, workspace, opacity }
    autostart = {},   -- { name, cmd, on, workspace, place, hidden }, see scripts/modes
    dropdowns = {},   -- { name, cmd, class, keys }
    borderStyle = "gradient", windowShadow = "soft", dimInactive = 0, windowAnim = "pop", spaceAnim = "slidefade",
    xp = false, pixel = false, -- come from the theme only
}

local function decode(text)
    local pos, value = 1, nil
    local function skip() pos = text:find("%S", pos) or #text + 1 end
    local function fail() error("settings.json: unexpected text at " .. pos) end
    local escapes = { b = "\b", f = "\f", n = "\n", r = "\r", t = "\t" }
    local function str()
        local out = {}
        pos = pos + 1
        while true do
            local a, b, chunk, stop = text:find('^([^"\\]*)(["\\])', pos)
            if not a then fail() end
            out[#out + 1] = chunk
            pos = b + 1
            if stop == '"' then return table.concat(out) end
            local e = text:sub(pos, pos)
            if e == "u" then
                out[#out + 1] = utf8.char(tonumber(text:sub(pos + 1, pos + 4), 16))
                pos = pos + 5
            else
                out[#out + 1] = escapes[e] or e
                pos = pos + 1
            end
        end
    end
    local function list(close, item)
        local out = {}
        pos = pos + 1
        skip()
        if text:sub(pos, pos) == close then pos = pos + 1 return out end
        while true do
            item(out)
            skip()
            local c = text:sub(pos, pos)
            pos = pos + 1
            if c == close then return out elseif c ~= "," then fail() end
        end
    end
    function value()
        skip()
        local c = text:sub(pos, pos)
        if c == '"' then return str() end
        if c == "[" then return list("]", function(o) o[#o + 1] = value() end) end
        if c == "{" then
            return list("}", function(o)
                skip()
                if text:sub(pos, pos) ~= '"' then fail() end
                local k = str()
                skip()
                if text:sub(pos, pos) ~= ":" then fail() end
                pos = pos + 1
                o[k] = value()
            end)
        end
        for word, v in pairs({ ["true"] = true, ["false"] = false }) do
            if text:sub(pos, pos + #word - 1) == word then pos = pos + #word return v end
        end
        if text:sub(pos, pos + 3) == "null" then pos = pos + 4 return nil end
        local a, b = text:find("^-?%d+%.?%d*[eE]?[+-]?%d*", pos)
        if not a then fail() end
        pos = b + 1
        local n = tonumber(text:sub(a, b))
        return math.tointeger(n) or n
    end
    return value()
end

local function read(path)
    local file = io.open(path)
    if not file then return {} end
    local ok, data = pcall(decode, file:read("a"))
    file:close()
    return ok and type(data) == "table" and data or {}
end

local rice = os.getenv("HOME") .. "/.config/rice/"
local data = read(RICE_SETTINGS or rice .. "settings.json")
for k, default in pairs(s) do
    if k ~= "xp" and k ~= "pixel" and type(data[k]) == type(default) then s[k] = data[k] end
end
-- A theme lies on top, see scripts/look.
if type(data.theme) == "string" and data.theme:find("^[%w_-]+$") then
    local theme = read(rice .. "themes/" .. data.theme .. ".json")
    local look = theme.settings
    s.xp = theme.xp == true -- window frames, see hyprland.lua
    s.pixel = theme.style == "pixel"
    if type(look) == "table" then
        for _, k in ipairs({ "rounding", "gaps", "border", "opacity", "blur", "font" }) do
            if type(look[k]) == type(s[k]) then s[k] = look[k] end
        end
    end
end
return s
