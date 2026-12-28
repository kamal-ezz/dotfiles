vim.opt.nu = true

vim.opt.tabstop = 2
vim.opt.softtabstop = 2
vim.opt.shiftwidth = 2
vim.opt.expandtab = true

vim.opt.smartindent = true

vim.opt.wrap = false

vim.opt.swapfile = true
vim.opt.backup = false
vim.opt.undofile = true
vim.opt.clipboard:append("unnamedplus")

vim.opt.diffopt:remove("linematch:40")

vim.opt.hlsearch = false
vim.opt.incsearch = true

vim.opt.termguicolors = true

vim.opt.scrolloff = 8
vim.opt.cmdheight = 0
vim.opt.signcolumn = "yes"
vim.opt.isfname:append("@-@")

vim.opt.updatetime = 50

vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.relativenumber = true

vim.api.nvim_create_autocmd({ "InsertEnter", "InsertLeave", "WinEnter", "WinLeave", "BufWinEnter" }, {
  group = vim.api.nvim_create_augroup("RelativeNumbers", { clear = true }),
  callback = function(event)
    vim.wo.relativenumber = vim.wo.number and vim.bo.buftype == ""
      and event.event ~= "InsertEnter" and event.event ~= "WinLeave"
      and vim.fn.mode():sub(1, 1) ~= "i"
  end,
})
