-- Not in Prime's config: after a key that starts others, such as Space, a board
-- of what can follow. It shows each mapping's desc.
return {
    "folke/which-key.nvim",
    event = "VeryLazy",
    cmd = "WhichKey",
    version = "*",
    config = function()
        local which_key = require("which-key")

        which_key.setup({ delay = 400 })

        which_key.add({
            { "<leader>d", group = "debug and delete" },
            { "<leader>g", group = "git" },
            { "<leader>h", group = "git change under the cursor", mode = { "n", "v" } },
            { "<leader>l", group = "Lua" },
            { "<leader>p", group = "project files" },
            { "<leader>pw", group = "search for word" },
            { "<leader>pW", group = "search for WORD" },
            { "<leader>t", group = "tests, problems" },
            { "<leader>v", group = "code, help" },
            { "<leader>vc", group = "code action" },
            { "<leader>vr", group = "references, rename" },
            { "<leader>vw", group = "workspace" },
            { "<leader>z", group = "zen mode" },
            { "<leader>zi", group = "language server" },
        })

        vim.keymap.set("n", "<leader>?", "<cmd>WhichKey<CR>", { desc = "Show all keys" })
    end
}
