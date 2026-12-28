local mp = require('mp')

local utils = require('mp.utils')
local state = mp.command_native({'expand-path', '~~state/viewing.json'})
local file

local function read()
  local f = io.open(state)
  if not f then return {recent = {}, marks = {}} end
  local data = utils.parse_json(f:read('*a'))
  f:close()
  if not data or not data.recent or not data.marks then
    mp.osd_message('Cannot read viewing history')
    return
  end
  return data
end

local function write(data)
  local tmp = state .. '.' .. mp.get_property('pid')
  local f = io.open(tmp, 'w')
  if f then
    local ok = f:write(utils.format_json(data))
    if f:close() and ok and os.rename(tmp, state) then return true end
    os.remove(tmp)
  end
  mp.osd_message('Cannot save viewing history')
end

local function progress(position)
  if not file or not mp.get_property_native('save-watch-history') then return end
  local data = read()
  if not data then return end
  for i, item in ipairs(data.recent) do
    if item.path == file then table.remove(data.recent, i); break end
  end
  if position then
    table.insert(data.recent, 1, {path = file, time = position, duration = mp.get_property_number('duration')})
    data.recent[51] = nil
  end
  write(data)
end

local minimum = 5
local path

local function finished()
  local duration = mp.get_property_number('duration') or 0
  local position = mp.get_property_number('time-pos')
  return duration > 0 and position and duration - position < math.min(15, duration * 0.05)
end

local function forget()
  progress(nil)
  if path then mp.commandv('delete-watch-later-config', path) end
end

local function save()
  local track = mp.get_property_native('current-tracks/video')
  if not track or track.image or track.albumart then return end
  if not mp.get_property_native('seekable') then return end
  if (mp.get_property_number('time-pos') or 0) < minimum then return end
  if finished() then return forget() end
  progress(mp.get_property_number('time-pos'))
  mp.command('no-osd write-watch-later-config')
end

local function announce()
  mp.unregister_event(announce)
  local position = mp.get_property_number('time-pos') or 0
  if position >= minimum and tonumber(mp.get_property('start'))
      and not mp.get_property_native('option-info/start/set-from-commandline') then
    position = position - 3
    mp.commandv('seek', position, 'absolute+exact')
    mp.osd_message('Resumed at ' .. mp.format_time(position, position >= 3600 and '%H:%M:%S' or '%M:%S'), 3)
  end
end

mp.register_event('file-loaded', function()
  path = mp.get_property('path')
  file = nil
  if path and path ~= '-' and not path:find('^%a[%w+.-]*://') then
    file = mp.command_native({'normalize-path', path})
  end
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

local function clock(seconds)
  return mp.format_time(seconds, seconds >= 3600 and '%H:%M:%S' or '%M:%S')
end

local function menu(kind, title, items)
  if #items == 0 then return mp.osd_message(title .. ' · No entries') end
  local data = {type = kind, title = title, items = items, callback = {'resume', kind}}
  if kind == 'marks' then data.footnote = 'Enter to seek · Del to remove' end
  mp.commandv('script-message-to', 'uosc', 'open-menu', utils.format_json(data))
end

local function on_select(kind, action)
  mp.register_script_message(kind, function(json)
    local event = utils.parse_json(json)
    if event.type == 'activate' then
      mp.commandv('script-message-to', 'uosc', 'close-menu', kind)
      action(event.value)
    elseif kind == 'marks' and event.type == 'key' and event.id == 'del' and event.selected_item then
      mp.commandv('script-message-to', 'uosc', 'close-menu', kind)
      action(event.selected_item.value, true)
    end
  end)
end

mp.add_key_binding(nil, 'continue', function()
  local data = read()
  if not data then return end
  local items = {}
  for _, item in ipairs(data.recent) do
    if item.path ~= file and utils.file_info(item.path) then
      local _, name = utils.split_path(item.path)
      local hint = clock(item.time)
      if item.duration and item.duration > 0 then
        hint = string.format('%s · %.0f%%', hint, 100 * item.time / item.duration)
      end
      table.insert(items, {title = name, hint = hint, value = item.path})
    end
  end
  menu('continue', 'Continue watching', items)
end)

on_select('continue', function(value)
  mp.commandv('loadfile', value, 'replace')
end)

mp.add_key_binding(nil, 'add', function()
  local time = mp.get_property_number('time-pos')
  if not file or not time or not mp.get_property_native('seekable') then
    return mp.osd_message('Open a seekable local file first')
  end
  local data = read()
  if not data then return end
  for _, mark in ipairs(data.marks) do
    if mark.path == file and math.abs(mark.time - time) < 0.5 then
      return mp.osd_message('Already bookmarked')
    end
  end
  table.insert(data.marks, {path = file, time = time, text = mp.get_property('sub-text', ''):gsub('%s+', ' ')})
  if write(data) then mp.osd_message('Bookmarked ' .. clock(time)) end
end)

mp.add_key_binding(nil, 'bookmarks', function()
  local data = read()
  if not data then return end
  local items = {}
  for _, mark in ipairs(data.marks) do
    if mark.path == file then
      table.insert(items, {title = clock(mark.time), hint = mark.text, value = mark})
    end
  end
  table.sort(items, function(a, b) return a.value.time < b.value.time end)
  menu('marks', 'Bookmarks', items)
end)

on_select('marks', function(mark, remove)
  if mark.path ~= file then return end
  if not remove then return mp.commandv('seek', mark.time, 'absolute+exact') end
  local data = read()
  if not data then return end
  for i, entry in ipairs(data.marks) do
    if entry.path == file and entry.time == mark.time then
      table.remove(data.marks, i)
      if write(data) then mp.osd_message('Bookmark removed') end
      return
    end
  end
end)

local timer, deadline
mp.add_key_binding(nil, 'sleep', function()
  local items = {}
  if timer then
    table.insert(items, {title = 'Cancel timer', hint = clock(math.max(0, deadline - mp.get_time())) .. ' left', value = 0})
  end
  for _, minutes in ipairs({15, 30, 45, 60, 90, 120}) do
    table.insert(items, {title = minutes .. ' minutes', value = minutes})
  end
  menu('sleep', 'Sleep timer', items)
end)

on_select('sleep', function(minutes)
  if timer then timer:kill(); timer = nil end
  if minutes == 0 then return mp.osd_message('Timer cancelled') end
  deadline = mp.get_time() + minutes * 60
  timer = mp.add_timeout(minutes * 60, function()
    timer = nil
    mp.set_property_native('pause', true)
    mp.osd_message('Sleep timer · Paused')
  end)
  mp.osd_message('Pausing in ' .. minutes .. ' minutes')
end)

mp.add_key_binding(nil, 'copy', function()
  local text = mp.get_property('sub-text', '')
  if text == '' then return mp.osd_message('No text subtitle visible') end
  local ok = mp.set_property('clipboard/text', text)
  mp.osd_message(ok and 'Subtitle copied' or 'Clipboard unavailable')
end)
