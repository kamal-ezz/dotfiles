vim.g.mapleader = " "
vim.keymap.set("n", "<leader>pv", vim.cmd.Ex, { desc = "Browse this folder" })

vim.keymap.set("v", "J", ":m '>+1<CR>gv=gv", { desc = "Move lines down" })
vim.keymap.set("v", "K", ":m '<-2<CR>gv=gv", { desc = "Move lines up" })

vim.keymap.set("n", "<leader>tf", "<cmd>PlenaryBustedFile %<CR>", { desc = "Run this Lua test file" })

vim.keymap.set("n", "J", "mzJ`z", { desc = "Join the next line" })
vim.keymap.set("n", "<C-d>", "<C-d>zz", { desc = "Half a page down" })
vim.keymap.set("n", "<C-u>", "<C-u>zz", { desc = "Half a page up" })
vim.keymap.set("n", "n", "nzzzv", { desc = "Next match" })
vim.keymap.set("n", "N", "Nzzzv", { desc = "Previous match" })
vim.keymap.set("n", "=ap", "ma=ap'a", { desc = "Indent paragraph" })
vim.keymap.set("n", "<leader>zig", "<cmd>lsp restart<cr>", { desc = "Restart language server" })

vim.keymap.set("n", "<leader>lt", function()
    vim.cmd [[ PlenaryBustedFile % ]]
end, { desc = "Run this Lua test file" })

vim.keymap.set("x", "<leader>p", [["_dP]], { desc = "Paste over, keep what was copied" })

vim.keymap.set({ "n", "v" }, "<leader>y", [["+y]], { desc = "Copy to clipboard" })
vim.keymap.set("n", "<leader>Y", [["+Y]], { desc = "Copy to clipboard, to end of line" })

vim.keymap.set("n", "<leader>dd", [["_d]], { desc = "Delete without copying" })
vim.keymap.set("x", "<leader>d", [["_d]], { desc = "Delete without copying" })

vim.keymap.set("i", "<C-c>", "<Esc>", { desc = "Leave insert mode" })

vim.keymap.set("n", "Q", "<nop>", { desc = "Off" })

vim.keymap.set("n", "<C-k>", "<cmd>cnext<CR>zz", { desc = "Next quickfix item" })
vim.keymap.set("n", "<C-j>", "<cmd>cprev<CR>zz", { desc = "Previous quickfix item" })
vim.keymap.set("n", "<leader>k", "<cmd>lnext<CR>zz", { desc = "Next location list item" })
vim.keymap.set("n", "<leader>j", "<cmd>lprev<CR>zz", { desc = "Previous location list item" })

vim.keymap.set("n", "<leader>s", [[:%s/\<<C-r><C-w>\>/<C-r><C-w>/gI<Left><Left><Left>]], { desc = "Replace word in file" })
vim.keymap.set("n", "<leader>x", function()
    vim.cmd("!chmod +x -- " .. vim.fn.shellescape(vim.api.nvim_buf_get_name(0), 1))
end, { silent = true, desc = "Make file executable" })

vim.keymap.set("n", "<leader><leader>", function()
    if vim.bo.filetype == "lua" or vim.bo.filetype == "vim" then
        vim.cmd("so")
    end
end, { desc = "Run this Lua or Vim file" })

vim.keymap.set({ "n", "i" }, "<C-s>", "<cmd>update<CR>", { desc = "Save file" })

local terminal
local function toggle_terminal()
    if terminal and vim.api.nvim_buf_is_valid(terminal) then
        local win = vim.fn.bufwinid(terminal)
        if win ~= -1 then
            if vim.fn.winnr("$") > 1 then
                vim.api.nvim_win_hide(win)
            else
                vim.cmd.enew()
            end
            return
        end
        vim.cmd("botright 12split")
        vim.api.nvim_win_set_buf(0, terminal)
    else
        vim.cmd("botright 12new")
        terminal = vim.api.nvim_get_current_buf()
        vim.bo.bufhidden = "hide"
        vim.bo.buflisted = false
        vim.api.nvim_create_autocmd("TermClose", {
            buffer = terminal,
            once = true,
            callback = function(event)
                if terminal == event.buf then terminal = nil end
                vim.schedule(function()
                    if vim.api.nvim_buf_is_valid(event.buf) then
                        vim.api.nvim_buf_delete(event.buf, { force = true })
                    end
                end)
            end,
        })
        vim.fn.jobstart(vim.o.shell, { term = true })
        vim.keymap.set("t", "<F7>", toggle_terminal, { buffer = terminal, desc = "Hide terminal" })
        vim.keymap.set("t", "<C-`>", toggle_terminal, { buffer = terminal, desc = "Hide terminal" })
        vim.keymap.set("t", "<Esc><Esc>", [[<C-\><C-n>]], { buffer = terminal, desc = "Terminal normal mode" })
    end
    vim.wo.number = false
    vim.wo.relativenumber = false
    vim.cmd.startinsert()
end

for _, key in ipairs({ "<leader>pt", "<C-`>", "<F7>" }) do
    vim.keymap.set("n", key, toggle_terminal, { desc = "Toggle terminal" })
end
