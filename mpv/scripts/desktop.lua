local mp = require('mp')
local utils = require('mp.utils')

-- Keep volume global across files. Respect an explicit --volume.
local volume_file = mp.command_native({'expand-path', '~~state/volume'})
local file = io.open(volume_file)
if file then
    local volume = file:read('*n')
    file:close()
    if volume and not mp.get_property_native('option-info/volume/set-from-commandline') then
        mp.set_property_number('volume', volume)
    end
end
local initial = mp.get_property_number('volume')
mp.register_event('shutdown', function()
    local volume = mp.get_property_number('volume')
    if not volume or volume == initial then return end
    local out = io.open(volume_file, 'w')
    if out then out:write(tostring(volume)); out:close() end
end)

local function hypr(...)
    local result = mp.command_native({name = 'subprocess', capture_stdout = true,
        args = {'hyprctl', ...}})
    if result.status == 0 then return result.stdout end
end

local function find(kind, key, value)
    for _, item in ipairs(utils.parse_json(hypr(kind, '-j') or '') or {}) do
        if item[key] == value then return item end
    end
end

local previous
mp.add_key_binding(nil, 'pip', function()
    local window = find('clients', 'pid', mp.get_property_number('pid'))
    if not window then return mp.osd_message('Picture-in-picture needs Hyprland') end
    if window.fullscreen ~= 0 then return mp.osd_message('Exit fullscreen first') end
    local commands = {}
    local function dispatch(action, args)
        commands[#commands + 1] = string.format('dispatch hl.dsp.window.%s({window="address:%s",%s})',
            action, window.address, args or '')
    end
    local function place(x, y, w, h)
        dispatch('resize', string.format('x=%d,y=%d,relative=false', w, h))
        dispatch('move', string.format('x=%d,y=%d,relative=false', x, y))
    end

    if previous and previous.address == window.address then
        if window.pinned ~= previous.pinned then dispatch('pin') end
        if window.floating ~= previous.floating then dispatch('float', 'action="toggle"') end
        if previous.floating then place(previous.at[1], previous.at[2], previous.size[1], previous.size[2]) end
        previous = nil
    else
        local monitor = find('monitors', 'id', window.monitor)
        if not monitor then return end
        local width, height = monitor.width, monitor.height
        if monitor.transform % 2 == 1 then width, height = height, width end
        local aspect = mp.get_property_number('video-params/aspect', 16/9)
        local w = math.floor(math.min(480, 360 * aspect))
        local h = math.floor(w / aspect + 0.5)
        if not window.floating then dispatch('float', 'action="toggle"') end
        place(monitor.x + math.floor(width / monitor.scale) - w - 16,
              monitor.y + math.floor(height / monitor.scale) - h - 16, w, h)
        if not window.pinned then dispatch('pin') end
        previous = window
    end
    if not hypr('--batch', table.concat(commands, '; ')) then mp.osd_message('Could not change window layout') end
end)
