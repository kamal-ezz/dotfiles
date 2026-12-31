local mp = require('mp')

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
