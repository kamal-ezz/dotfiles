vim.opt.nu = true

vim.opt.tabstop = 4
vim.opt.softtabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true

vim.opt.smartindent = true

vim.opt.wrap = false

vim.opt.swapfile = true
vim.opt.backup = false
-- Undo history goes in Neovim's default ~/.local/state/nvim/undo, not
-- Prime's ~/.vim/undodir.
vim.opt.undofile = true

-- With linematch a merge conflict is several changes, so gu and gh
-- (fugitive.lua) would leave some of its markers behind.
vim.opt.diffopt:remove("linematch:40")

vim.opt.hlsearch = false
vim.opt.incsearch = true

vim.opt.termguicolors = true

vim.opt.scrolloff = 8
vim.opt.signcolumn = "yes"
vim.opt.isfname:append("@-@")

vim.opt.updatetime = 50

vim.opt.colorcolumn = "80"
