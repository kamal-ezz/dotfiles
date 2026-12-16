-- Saved playlists, in uosc's menus.
--
-- script-binding playlists/save: "Save as…", a prompt for a name; Enter saves
--   the playlist as <name>.m3u, replacing a saved playlist of that name.
-- script-binding playlists/open: the saved playlists, newest first. Enter
--   plays one in place of the playlist, Shift+Enter (or the + button) adds it
--   to the playlist, Del (or the bin) moves it to the trash.
--
-- They're kept in ~/Videos/Playlists; script-opts/playlists.conf can set
-- another folder with directory=<path>.

local mp = require('mp')
local utils = require('mp.utils')

local options = {directory = '~/Videos/Playlists'}
require('mp.options').read_options(options, 'playlists')

local script = mp.get_script_name()
local SAVE, OPEN = 'playlists-save', 'playlists-open'

local function uosc(...)
	mp.commandv('script-message-to', 'uosc', ...)
end

local function folder()
	return mp.command_native({'expand-path', options.directory})
end

local function is_url(path)
	return path:find('^%a[%w+.-]*://') ~= nil
end

-- The playlist, with paths made absolute: mpv keeps them as they were given.
local function playlist()
	local cwd = mp.get_property('working-directory', '')
	local entries = {}
	for _, item in ipairs(mp.get_property_native('playlist', {})) do
		local path = item.filename
		if not is_url(path) and path:sub(1, 1) ~= '/' then
			path = utils.join_path(cwd, path)
		end
		entries[#entries + 1] = {path = path, title = item.title}
	end
	return entries
end

-- Saved playlists, newest first: {name, path, count}.
local function saved()
	local dir = folder()
	local list = {}
	for _, file in ipairs(utils.readdir(dir, 'files') or {}) do
		local name = file:match('^(.+)%.m3u8?$')
		if name then
			local path = utils.join_path(dir, file)
			local count = 0
			local handle = io.open(path)
			if handle then
				for line in handle:lines() do
					if line:find('%S') and not line:find('^#') then count = count + 1 end
				end
				handle:close()
			end
			local info = utils.file_info(path)
			list[#list + 1] = {name = name, path = path, count = count, mtime = info and info.mtime or 0}
		end
	end
	table.sort(list, function(a, b) return a.mtime > b.mtime end)
	return list
end

local function count_hint(count)
	return count == 1 and '1 file' or count .. ' files'
end

-- Saving

local function save(name)
	name = name:gsub('/', '-'):match('^%s*(.-)%s*$')
	if name == '' then return false end
	local entries = playlist()
	if #entries == 0 then
		mp.osd_message('The playlist is empty')
		return true
	end
	local dir = folder()
	mp.command_native({name = 'subprocess', args = {'mkdir', '-p', dir}, playback_only = false})
	local path = utils.join_path(dir, name .. '.m3u')
	local handle, err = io.open(path, 'w')
	if not handle then
		mp.osd_message('Couldn\'t save the playlist: ' .. err)
		return true
	end
	handle:write('#EXTM3U\n')
	for _, entry in ipairs(entries) do
		if entry.title then handle:write('#EXTINF:-1,', entry.title, '\n') end
		handle:write(entry.path, '\n')
	end
	handle:close()
	mp.osd_message(string.format('Saved "%s" (%s)', name, count_hint(#entries)))
	return true
end

-- A name to start from: the playing file's folder, or a stream's title.
local function suggested_name()
	local path = mp.get_property('path')
	if not path then return '' end
	if is_url(path) then return mp.get_property('media-title', '') end
	if path:sub(1, 1) ~= '/' then path = utils.join_path(mp.get_property('working-directory', ''), path) end
	local dir = utils.split_path(path)
	return dir:gsub('/+$', ''):match('[^/]+$') or ''
end

local function open_save()
	local count = mp.get_property_number('playlist-count', 0)
	if count == 0 then
		mp.osd_message('The playlist is empty')
		return
	end
	uosc('open-menu', utils.format_json({
		type = SAVE,
		title = 'Playlist name',
		-- No items: Enter saves what's typed, and can't replace a playlist by accident.
		items = {},
		search_style = 'palette',
		search_debounce = 'submit',
		search_suggestion = suggested_name(),
		on_search = 'callback',
		callback = {script, 'save-event'},
		footnote = string.format('Enter saves %s in %s', count_hint(count), options.directory),
	}))
end

mp.register_script_message('save-event', function(json)
	local event = utils.parse_json(json)
	if event and event.type == 'search' and save(event.query or '') then
		uosc('close-menu', SAVE)
	end
end)

-- Opening

local function open_data()
	local items = {}
	for _, entry in ipairs(saved()) do
		items[#items + 1] = {title = entry.name, hint = count_hint(entry.count), value = entry.path}
	end
	if #items == 0 then
		items[1] = {title = 'No saved playlists', hint = options.directory, selectable = false, muted = true, italic = true}
	end
	return {
		type = OPEN,
		title = 'Saved playlists',
		items = items,
		item_actions = {
			{name = 'add', icon = 'playlist_add', label = 'Add to playlist (shift+enter/click)'},
			{name = 'delete', icon = 'delete', label = 'Move to trash (del)'},
		},
		callback = {script, 'open-event'},
		footnote = 'Enter plays · shift+enter adds to the playlist · del moves to trash',
	}
end

local function open_saved()
	uosc('open-menu', utils.format_json(open_data()))
end

local function delete(path)
	local result = mp.command_native({name = 'subprocess', args = {'gio', 'trash', '--', path},
		playback_only = false, capture_stderr = true})
	if result.status ~= 0 then os.remove(path) end
	uosc('update-menu', utils.format_json(open_data()))
end

mp.register_script_message('open-event', function(json)
	local event = utils.parse_json(json)
	if not event then return end
	if event.type == 'activate' then
		if event.action == 'delete' then
			delete(event.value)
		elseif event.action == 'add' or event.shift then
			mp.commandv('loadlist', event.value, 'append-play')
			mp.osd_message('Added to the playlist')
			uosc('close-menu', OPEN)
		else
			mp.commandv('loadlist', event.value, 'replace')
			uosc('close-menu', OPEN)
		end
	elseif event.type == 'key' and event.id == 'del' and event.selected_item then
		delete(event.selected_item.value)
	end
end)

mp.add_key_binding(nil, 'save', open_save)
mp.add_key_binding(nil, 'open', open_saved)
