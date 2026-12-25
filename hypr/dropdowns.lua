-- Apps that drop in over everything, { name, cmd, class, keys } in the settings.
-- Each lives on its own special workspace and keeps running while hidden.
local s = require("settings")
local wide, high = 0.7, 0.7
local late = {} -- class -> { workspace, until }, for programs that hand over to a running copy
local fetching = {}

local function slug(name) return (name:lower():gsub("[^%w]+", "-")) end
local function size(mon)
    local w, h = mon.width / mon.scale, mon.height / mon.scale
    if mon.transform % 2 == 1 then w, h = h, w end
    return math.floor(w * wide), math.floor(h * high)
end
local function take(w, place)
    local at, mon = "address:" .. w.address, hl.get_active_monitor()
    fetching[place] = true
    hl.dispatch(hl.dsp.window.move({ workspace = "special:" .. place, window = at, follow = false }))
    fetching[place] = nil
    hl.dispatch(hl.dsp.window.float({ action = "enable", window = at }))
    if mon then
        local x, y = size(mon)
        hl.dispatch(hl.dsp.window.resize({ x = x, y = y, window = at }))
    end
    hl.dispatch(hl.dsp.window.center({ window = at }))
end
local function home(w) return w.workspace and w.workspace.addressable_name or "" end

local list = {}
for _, d in ipairs(s.dropdowns) do
    if type(d) == "table" and type(d.name) == "string" and type(d.cmd) == "string" and d.cmd ~= "" then
        local place, class = "drop-" .. slug(d.name), type(d.class) == "string" and d.class:lower() or ""
        list["special:" .. place] = { cmd = d.cmd, class = class, place = place }
        local function toggle()
            local open, other = false, nil
            for _, w in ipairs(hl.get_windows()) do
                if home(w) == "special:" .. place then open = true
                elseif class ~= "" and (w.class or ""):lower() == class then other = other or w end
            end
            if not open and other then take(other, place) end -- it runs already, somewhere else
            hl.dispatch(hl.dsp.workspace.toggle_special(place))
        end
        if type(d.keys) == "string" and d.keys ~= "" then pcall(hl.bind, d.keys, toggle, { description = "Own: " .. d.name }) end
    end
end

hl.on("workspace.created", function(ws)
    local d = list[ws.addressable_name]
    if not d or fetching[d.place] or not ws.is_empty then return end
    if d.class ~= "" then late[d.class] = { place = d.place, till = os.time() + 20 } end
    hl.exec_cmd(d.cmd, { workspace = "special:" .. d.place .. " silent", float = true, center = true, size = { "monitor_w*" .. wide, "monitor_h*" .. high } })
end)
hl.on("window.open", function(w)
    local class = (w.class or ""):lower()
    local wait = late[class]
    if not wait then return end
    late[class] = nil
    if os.time() <= wait.till and home(w) ~= "special:" .. wait.place then take(w, wait.place) end
end)
