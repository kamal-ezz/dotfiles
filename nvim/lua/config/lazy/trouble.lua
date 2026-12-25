return {
    "folke/trouble.nvim",
    cmd = "Trouble",
    opts = {},
    keys = {
        { "<leader>tt", "<cmd>Trouble diagnostics toggle<CR>", desc = "Problems list" },
        { "]t", function() require("trouble").next({ skip_groups = true, jump = true }) end,
            desc = "Next in problems list" },
        { "[t", function() require("trouble").previous({ skip_groups = true, jump = true }) end,
            desc = "Previous in problems list" },
    },
}
