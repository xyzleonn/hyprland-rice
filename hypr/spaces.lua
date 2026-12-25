-- Every monitor has its own workspaces 1 to 10. Hyprland numbers them all in one row, so:
-- main monitor 1-5 and 11-15, second 6-10 and 16-20, third 21-30 and so on.
-- (1-5 and 6-10 were there first, saved modes and rules still use them.)
-- The same in quickshell/Spaces.qml.
local s = require("settings")
local M = {}

function M.id(slot, n)
    if slot == 1 then return n <= 5 and n or n + 5 end
    if slot == 2 then return n <= 5 and n + 5 or n + 10 end
    return (slot - 1) * 10 + n
end

-- Names of the monitors, the main one first, then as in the settings, then what else is connected.
function M.monitors()
    local names, seen = {}, {}
    local function add(name)
        if type(name) == "string" and name ~= "" and not seen[name] then seen[name] = true names[#names + 1] = name end
    end
    local known, there = {}, {}
    for _, m in ipairs(s.monitors) do known[#known + 1] = m.name end
    local ok, list = pcall(hl.get_monitors)
    for _, m in ipairs(ok and list or {}) do there[#there + 1] = m end
    table.sort(there, function(a, b) return a.id < b.id end)
    for _, m in ipairs(there) do known[#known + 1] = m.name end
    for _, name in ipairs(known) do if name == s.primary then add(name) end end
    for _, name in ipairs(known) do add(name) end
    return names
end

function M.rules()
    local names = M.monitors()
    if #names < 2 then return end
    for slot, name in ipairs(names) do
        for n = 1, 10 do
            hl.workspace_rule({ workspace = tostring(M.id(slot, n)), monitor = name, default = n == 1 })
        end
    end
end

-- Workspace n of the monitor in use
function M.here(n)
    local mon = hl.get_active_monitor()
    for slot, name in ipairs(M.monitors()) do
        if mon and mon.name == name then return M.id(slot, n) end
    end
    return n
end

return M
