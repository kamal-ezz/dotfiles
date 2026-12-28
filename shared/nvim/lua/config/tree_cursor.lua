local group = vim.api.nvim_create_augroup("TreeCursor", { clear = true })
local previous

local function highlight()
  local base = require("catppuccin.palettes").get_palette().base
  vim.api.nvim_set_hl(0, "TreeHiddenCursor", { bg = base, blend = 100 })
end

local function update()
  if vim.bo.filetype == "NvimTree" then
    if not previous then
      previous = vim.o.guicursor
      vim.o.guicursor = previous .. ",n-v-ve-o:TreeHiddenCursor"
    end
  elseif previous then
    vim.o.guicursor = previous
    previous = nil
  end
end

vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = highlight })
vim.api.nvim_create_autocmd({ "WinEnter", "BufEnter", "FileType" }, { group = group, callback = update })
highlight()
update()
return true
