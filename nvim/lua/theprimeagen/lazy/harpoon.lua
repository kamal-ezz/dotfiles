return {
    "ThePrimeagen/harpoon",
    branch = "harpoon2",
    dependencies = { "nvim-lua/plenary.nvim" },
    config = function() require("harpoon"):setup() end,
    keys = {
        { "<leader>A", function() require("harpoon"):list():prepend() end, desc = "Pin file first" },
        { "<leader>a", function() require("harpoon"):list():add() end, desc = "Pin file" },
        { "<C-e>", function()
            local harpoon = require("harpoon")
            harpoon.ui:toggle_quick_menu(harpoon:list())
        end, desc = "Pinned files" },
        { "<M-1>", function() require("harpoon"):list():select(1) end, desc = "Go to pinned file 1" },
        { "<M-2>", function() require("harpoon"):list():select(2) end, desc = "Go to pinned file 2" },
        { "<M-3>", function() require("harpoon"):list():select(3) end, desc = "Go to pinned file 3" },
        { "<M-4>", function() require("harpoon"):list():select(4) end, desc = "Go to pinned file 4" },
    },
}
