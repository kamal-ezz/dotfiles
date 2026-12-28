local function close_tab(buffer)
  buffer = buffer or vim.api.nvim_get_current_buf()
  if vim.bo[buffer].modified then
    local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buffer), ":t")
    local choice = vim.fn.confirm("Save changes to " .. (name ~= "" and name or "this file") .. "?", "&Yes\n&No\n&Cancel")
    if choice == 1 then
      local saved, message = pcall(vim.api.nvim_buf_call, buffer, vim.cmd.write)
      if not saved then
        return vim.notify(message, vim.log.levels.ERROR)
      end
    elseif choice ~= 2 then
      return
    end
  end

  local others = vim.tbl_filter(function(other)
    return other ~= buffer and vim.bo[other].buflisted
  end, vim.api.nvim_list_bufs())
  table.sort(others, function(a, b)
    return vim.fn.getbufinfo(a)[1].lastused > vim.fn.getbufinfo(b)[1].lastused
  end)
  local replacement = others[1] or vim.api.nvim_create_buf(true, false)
  for _, window in ipairs(vim.fn.win_findbuf(buffer)) do
    vim.api.nvim_win_set_buf(window, replacement)
  end
  if vim.api.nvim_buf_is_valid(buffer) then
    vim.api.nvim_buf_delete(buffer, { force = true })
  end
end

local function click_close(buffer)
  vim.schedule(function()
    close_tab(buffer)
    require("bufferline.ui").refresh()
  end)
end

return {
  "akinsho/bufferline.nvim",
  version = "*",
  event = "VeryLazy",
  dependencies = { "nvim-tree/nvim-web-devicons" },
  keys = {
    { "L", "<cmd>BufferLineCycleNext<CR>", desc = "Next tab" },
    { "H", "<cmd>BufferLineCyclePrev<CR>", desc = "Previous tab" },
    { "<leader>w", function()
      if vim.bo.buflisted then close_tab() end
    end, desc = "Close tab" },
  },
  config = function()
    require("bufferline").setup({
      highlights = require("catppuccin.special.bufferline").get_theme(),
      options = {
        close_command = click_close,
        right_mouse_command = false,
        middle_mouse_command = click_close,
        diagnostics = "nvim_lsp",
        offsets = { { filetype = "NvimTree", text = "Files", separator = true } },
      },
    })
  end,
}
