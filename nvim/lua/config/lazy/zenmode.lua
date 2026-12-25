return {
    "folke/zen-mode.nvim",
    cmd = "ZenMode",
    keys = {
        { "<leader>zz", function()
            require("zen-mode").toggle({ window = { width = 90, options = { number = true } } })
        end, desc = "Zen mode" },
        { "<leader>zZ", function()
            require("zen-mode").toggle({ window = { width = 80, options = {
                number = false, relativenumber = false, colorcolumn = "",
            } } })
        end, desc = "Zen mode without line numbers" },
    },
}
