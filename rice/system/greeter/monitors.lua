-- Monitor layout from the settings window, left to right, centered on each other.
local s = require("settings")

hl.monitor({ output = "", mode = "highrr", position = "auto", scale = 1 })

local list, top = {}, 0
for _, m in ipairs(s.monitors) do
    local w, h = tostring(m.mode):match("^(%d+)x(%d+)@")
    if m.name and w then
        local scale, rotation = tonumber(m.scale) or 1, math.tointeger(m.rotation) or 0
        w, h = math.floor(w / scale + 0.5), math.floor(h / scale + 0.5)
        if rotation % 2 == 1 then w, h = h, w end -- portrait swaps width and height
        list[#list + 1] = { name = m.name, mode = m.mode, scale = scale, rotation = rotation, w = w, h = h }
        top = math.max(top, h)
    end
end

local x = 0
for _, m in ipairs(list) do
    hl.monitor({ output = m.name, mode = m.mode, scale = m.scale, transform = m.rotation,
                 position = x .. "x" .. (top - m.h) // 2 })
    x = x + m.w
end

-- 1 to 5 on the main monitor, 6 to 10 on the next one
if #list >= 2 then
    local main, other = list[1].name, nil
    for _, m in ipairs(list) do if m.name == s.primary then main = m.name end end
    for _, m in ipairs(list) do if m.name ~= main and not other then other = m.name end end
    for i = 1, 10 do
        hl.workspace_rule({ workspace = tostring(i), monitor = i <= 5 and main or other, default = i == 1 or i == 6 })
    end
end
