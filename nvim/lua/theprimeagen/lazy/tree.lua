-- Not in Prime's config: a sidebar of the project's files. netrw stays for
-- <leader>pv and for opening a folder.
return {
    "nvim-tree/nvim-tree.lua",
    cmd = { "NvimTreeToggle", "NvimTreeOpen", "NvimTreeFindFile" },
    keys = {
        { "<leader>e", "<cmd>NvimTreeToggle<CR>", desc = "Files sidebar" },
        { "<F6>", "<cmd>stopinsert<CR><cmd>NvimTreeToggle<CR>", mode = { "n", "i" }, desc = "Toggle files sidebar" },
    },
    version = "*",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    config = function()
        require("theprimeagen.tree_cursor")
        require("nvim-tree").setup({
            hijack_netrw = false,
            hijack_directories = { enable = false },
            view = { width = 32 },
            update_focused_file = { enable = true },
        })

        -- Mouse clicks can carry Insert mode into the read-only tree.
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
