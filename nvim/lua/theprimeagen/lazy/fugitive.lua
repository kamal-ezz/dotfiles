return {
    "tpope/vim-fugitive",
    cmd = { "Git", "G", "Gedit", "Gvdiffsplit", "Gdiffsplit", "Gwrite", "Gread" },
    keys = { { "<leader>gs", desc = "Git status" } },
    config = function()
        vim.keymap.set("n", "<leader>gs", vim.cmd.Git, { desc = "Status" })

        local ThePrimeagen_Fugitive = vim.api.nvim_create_augroup("ThePrimeagen_Fugitive", {})

        local autocmd = vim.api.nvim_create_autocmd
        autocmd("BufWinEnter", {
            group = ThePrimeagen_Fugitive,
            pattern = "*",
            callback = function()
                if vim.bo.ft ~= "fugitive" then
                    return
                end

                local bufnr = vim.api.nvim_get_current_buf()
                local function map(lhs, rhs, desc)
                    vim.keymap.set("n", lhs, rhs, {buffer = bufnr, remap = false, desc = desc})
                end
                map("<leader>gp", function()
                    vim.cmd.Git('push')
                end, "Push")

                map("<leader>gP", function()
                    vim.cmd.Git({'pull',  '--rebase'})
                end, "Pull with rebase")

                -- NOTE: It allows me to easily set the branch i am pushing and any tracking
                -- needed if i did not set the branch up correctly
                map("<leader>gu", ":Git push -u origin ", "Push to a named branch")
            end,
        })

        -- Prime maps these everywhere; outside a diff, gu is Vim's lowercase.
        local function diffget(key, side, desc)
            vim.keymap.set("n", key, function()
                return vim.wo.diff and "<cmd>diffget //" .. side .. "<CR>" or key
            end, { expr = true, desc = desc })
        end
        diffget("gu", 2, "Lowercase; in a diff, take the left side")
        diffget("gh", 3, "Select mode; in a diff, take the right side")
    end
}
