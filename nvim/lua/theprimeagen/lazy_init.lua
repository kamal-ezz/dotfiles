local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable",
    lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
    spec = "theprimeagen.lazy",
    defaults = { lazy = true },
    change_detection = { notify = false },
    -- No plugin here needs LuaRocks, and without Lua 5.1 installed lazy.nvim
    -- reports a failed rocks build for plenary on every install.
    rocks = { enabled = false },
})
