local mp = require('mp')

local minimum = 5
local path

local function finished()
  local duration = mp.get_property_number('duration') or 0
  local position = mp.get_property_number('time-pos')
  return duration > 0 and position and duration - position < math.min(15, duration * 0.05)
end

local function forget()
  if path then mp.commandv('delete-watch-later-config', path) end
end

local function save()
  local track = mp.get_property_native('current-tracks/video')
  if not track or track.image or track.albumart then return end
  if not mp.get_property_native('seekable') then return end
  if (mp.get_property_number('time-pos') or 0) < minimum then return end
  if finished() then return forget() end
  mp.command('no-osd write-watch-later-config')
end

local function announce()
  mp.unregister_event(announce)
  local position = mp.get_property_number('time-pos') or 0
  if position >= minimum then
    mp.osd_message('Resumed at ' .. mp.format_time(position, position >= 3600 and '%H:%M:%S' or '%M:%S'), 3)
  end
end

mp.register_event('file-loaded', function()
  path = mp.get_property('path')
  mp.unregister_event(announce)
  mp.register_event('playback-restart', announce)
end)

mp.register_event('end-file', function(event)
  if event.reason == 'eof' then forget() end
end)

mp.observe_property('eof-reached', 'bool', function(_, ended)
  if ended then
    forget()
    mp.set_property_native('file-local-options/save-position-on-quit', false)
  end
end)

mp.add_hook('on_unload', 50, save)
mp.observe_property('pause', 'bool', function(_, paused) if paused then save() end end)
