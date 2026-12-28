return {
  "nvim-tree/nvim-tree.lua",
  cmd = { "NvimTreeToggle", "NvimTreeOpen", "NvimTreeFindFile" },
  keys = {
    { "<leader>e", "<cmd>NvimTreeToggle<CR>", desc = "Files sidebar" },
    { "<F6>", "<cmd>stopinsert<CR><cmd>NvimTreeToggle<CR>", mode = { "n", "i" }, desc = "Toggle files sidebar" },
  },
  version = "*",
  dependencies = { "nvim-tree/nvim-web-devicons" },
  init = function()
    vim.api.nvim_create_autocmd("VimEnter", {
      group = vim.api.nvim_create_augroup("OpenTree", { clear = true }),
      nested = true,
      callback = function()
        local empty = vim.api.nvim_buf_get_name(0) == "" and vim.bo.buftype == "" and not vim.bo.modified
          and vim.api.nvim_buf_line_count(0) == 1 and vim.fn.getline(1) == ""
        if vim.fn.argc() == 0 and empty and #vim.api.nvim_list_uis() > 0 then
          vim.cmd("NvimTreeOpen")
        end
      end,
    })
  end,
  config = function()
    require("config.tree_cursor")
    require("nvim-tree").setup({
      hijack_netrw = false,
      hijack_directories = { enable = false },
      view = { width = 32 },
      update_focused_file = { enable = true },
      renderer = { icons = { glyphs = { git = { unstaged = "●" } } } },
    })

    vim.api.nvim_create_autocmd({ "WinEnter", "BufEnter", "InsertEnter" }, {
      group = vim.api.nvim_create_augroup("TreeNavigation", { clear = true }),
      callback = function(event)
        if vim.bo[event.buf].filetype == "NvimTree" then
          vim.cmd.stopinsert()
        end
      end,
    })
  end,
}
