require("theprimeagen.set")
require("theprimeagen.remap")
require("theprimeagen.lazy_init")
require("theprimeagen.languages")

local augroup = vim.api.nvim_create_augroup
local ThePrimeagenGroup = augroup('ThePrimeagen', {})

local autocmd = vim.api.nvim_create_autocmd
local yank_group = augroup('HighlightYank', {})

function R(name)
    require("plenary.reload").reload_module(name)
end

vim.filetype.add({
    extension = {
        templ = 'templ',
    }
})

autocmd('TextYankPost', {
    group = yank_group,
    pattern = '*',
    callback = function()
        (vim.hl.hl_op or vim.hl.on_yank)({
            higroup = 'IncSearch',
            timeout = 40,
        })
    end,
})

autocmd('LspAttach', {
    group = ThePrimeagenGroup,
    callback = function(e)
        local function map(mode, lhs, rhs, desc)
            vim.keymap.set(mode, lhs, rhs, { buffer = e.buf, desc = desc })
        end
        map("n", "gd", function() vim.lsp.buf.definition() end, "Go to definition")
        map("n", "<F2>", vim.lsp.buf.rename, "Rename symbol")
        map("n", "<S-F12>", vim.lsp.buf.references, "Find references")
        map({ "n", "x" }, "<C-.>", vim.lsp.buf.code_action, "Quick fix")
        map("n", "K", function() vim.lsp.buf.hover() end, "Show documentation")
        map("n", "<leader>vws", function() vim.lsp.buf.workspace_symbol() end, "Find symbol in workspace")
        map("n", "<leader>vd", function() vim.diagnostic.open_float() end, "Show problem on this line")
        map("n", "<leader>vca", function() vim.lsp.buf.code_action() end, "Code actions")
        map("n", "<leader>vrr", function() vim.lsp.buf.references() end, "List references")
        map("n", "<leader>vrn", function() vim.lsp.buf.rename() end, "Rename symbol")
        map("i", "<C-h>", function() vim.lsp.buf.signature_help() end, "Show function arguments")
        -- Prime maps [d to the next diagnostic and ]d to the previous one, with
        -- calls Neovim has deprecated; its own [d and ]d (previous, next) stay.
    end
})

vim.g.netrw_browse_split = 0
vim.g.netrw_banner = 0
vim.g.netrw_winsize = 25
